--[[
	EchoPulse Recruitment Tracker (ERT) - Logic Subsystem
	Author: Gemini / AI
]]

EchoPulseTracker = {}
EchoPulseTracker.records = {} -- Temporary real-time recruiter ads: {name, guid, class, message, time, channel}
EchoPulseTracker.elapsed = 0

local frame

-- Helper trim function
local function trim(s)
	return (s:gsub("^%s*(.-)%s*$", "%1"))
end

-- Checks if a value can be safely read/compared (WoW 12.0 / Forever 16001 secret values)
local function IsReadableValue(v)
	if v == nil then return false end
	if issecretvalue and issecretvalue(v) then return false end
	if canaccessvalue and not canaccessvalue(v) then return false end
	return true
end

-- Extracts keywords from the comma-separated config string
local function GetKeywordsTable()
	local t = {}
	local raw = EP_characterConfig and EP_characterConfig.trackerKeywords or "recru, reclu, recrui, recluta"
	for kw in string.gmatch(raw, "[^,]+") do
		kw = trim(kw):lower()
		if kw ~= "" then
			table.insert(t, kw)
		end
	end
	return t
end

-- Checks if the message matches any configured keyword
local function MatchesKeywords(msg, keywords)
	local lowerMsg = msg:lower()
	for _, kw in ipairs(keywords) do
		if string.find(lowerMsg, kw, 1, true) then
			return true
		end
	end
	return false
end

-- Helper to look up a known guild for a recruiter inside guildHistory
local function FindGuildByRecruiter(shortName)
	if not shortName or not EP_characterConfig or not EP_characterConfig.guildHistory then
		return nil
	end
	local bestGuild, bestTime = nil, 0
	for gName, data in pairs(EP_characterConfig.guildHistory) do
		if data.recruiters and data.recruiters[shortName] then
			local seen = data.recruiters[shortName].lastSeen or 0
			if seen >= bestTime then
				bestTime = seen
				bestGuild = gName
			end
		end
	end
	return bestGuild
end

-- Words that should never be treated as a guild name before "recluta" / "recruiting"
local IGNORED_GUILD_WORDS = {
	["guild"] = true, ["hermandad"] = true, ["hola"] = true, ["buenas"] = true,
	["buscamos"] = true, ["somos"] = true, ["se"] = true, ["nos"] = true,
	["we"] = true, ["are"] = true, ["lf"] = true, ["lfm"] = true, ["permanent"] = true,
	["recruiting"] = true, ["reclutamiento"] = true, ["reclutando"] = true,
	["es"] = true, ["en"] = true, ["latam"] = true, ["esp"] = true, ["eu"] = true, ["na"] = true,
}

-- Extracts guild name from message (<...>, [...], "GUILD RECLUTA", or cached recruiter)
local function DetectGuildName(msg, shortSender)
	local guild = string.match(msg, "<([^>]+)>")
	if not guild then
		guild = string.match(msg, "%[([^%]]+)%]")
		-- Filter out tag-only brackets like [ES/LATAM] or [Hyjal 12/13]
		if guild then
			local gl = guild:lower()
			if string.find(gl, "/") or string.find(gl, "hyjal") or string.find(gl, "latam")
				or string.find(gl, "^es$") or string.find(gl, "^en$") or string.find(gl, "boss") then
				guild = nil
			end
		end
	end

	-- Pattern: "¡BERSERKERS RECLUTA!" or "NOMBRE recluta"
	if not guild then
		local candidate = string.match(msg, "[¡!]?%s*([%a%d][%a%d%s']%a*)%s+[Rr][Ee][Cc][Ll][Uu][Tt]")
		if candidate then
			candidate = trim(candidate)
			if #candidate >= 3 and #candidate <= 28 and not IGNORED_GUILD_WORDS[candidate:lower()] then
				guild = candidate
			end
		end
	end

	-- Pattern: "NOMBRE is recruiting"
	if not guild then
		local candidate = string.match(msg, "^([%a%d][%a%d%s']%a*)%s+[Ii][Ss]%s+[Rr][Ee][Cc][Rr][Uu][Ii][Tt]")
		if candidate then
			candidate = trim(candidate)
			if #candidate >= 3 and #candidate <= 28 and not IGNORED_GUILD_WORDS[candidate:lower()] then
				guild = candidate
			end
		end
	end

	-- Fallback: reuse previously known guild for this recruiter
	if not guild and shortSender then
		guild = FindGuildByRecruiter(shortSender)
	end

	return guild
end

-- Heuristic real-language detector for message text (ES / EN)
-- WoW's event 'lang' parameter only reports faction tongue (Common/Orcish), not ES vs EN.
local function DetectMessageLanguage(msg, fallbackLang)
	if not IsReadableValue(msg) or type(msg) ~= "string" then
		return fallbackLang
	end
	local lower = msg:lower()

	-- Strong Spanish characters
	if string.find(lower, "ñ") or string.find(lower, "á") or string.find(lower, "é")
		or string.find(lower, "í") or string.find(lower, "ó") or string.find(lower, "ú")
		or string.find(lower, "¿") or string.find(lower, "¡") then
		return "ES"
	end

	local esScore, enScore = 0, 0
	local esWords = { "hermandad", "recluta", "reclutando", "buscamos", "para", "nuestro", "nuestra", "somos", "horario", "servidor", "latino", "español", "espanol", "horda", "alianza", "banda", "progresion", "buen rollo" }
	local enWords = { "guild", "recruiting", "recruit", "looking for", "we are", "raiding", "schedule", "progression", "friendly", "community", "horde", "alliance", "spanish", "english", "roster", "core", "social" }

	for _, w in ipairs(esWords) do
		if string.find(lower, w, 1, true) then esScore = esScore + 1 end
	end
	for _, w in ipairs(enWords) do
		if string.find(lower, w, 1, true) then enScore = enScore + 1 end
	end

	if esScore > enScore and esScore > 0 then return "ES" end
	if enScore > esScore and enScore > 0 then return "EN" end
	return fallbackLang
end

-- Known global channels commonly used in WoW Classic / Forever
-- Localized official LFG channel avoids duplicate LookingForGroup / BuscarGrupo confusion.
local IS_SPANISH_LOCALE = (GetLocale and (GetLocale() == "esES" or GetLocale() == "esMX"))
EchoPulseTracker.GLOBAL_CHANNEL_SUGGESTIONS = {
	IS_SPANISH_LOCALE and "BuscarGrupo" or "LookingForGroup",
	"World",
	"Global",
	"Mundo",
	"Reclutamiento",
}

-- Classifies whether a channel is global (not tied to a single zone/city)
function EchoPulseTracker:IsGlobalChannel(channelName, zoneID)
	if not channelName or type(channelName) ~= "string" then
		return false
	end
	local lower = channelName:lower()

	-- Known zone/city-bound channels (EN & ES)
	if string.find(lower, "^general")
		or string.find(lower, "^localdefense")
		or string.find(lower, "^defensalocal")
		or string.find(lower, "^trade")
		or string.find(lower, "^comercio")
		or string.find(lower, "^guildrecruitment")
		or string.find(lower, "^reclutamiento de hermandad") then
		return false
	end

	-- Known global channels (EN & ES)
	if string.find(lower, "lookingforgroup")
		or string.find(lower, "buscargrupo")
		or lower == "world"
		or lower == "mundo"
		or lower == "global"
		or lower == "lfg"
		or lower == "reclutamiento"
		or lower == "recruitment" then
		return true
	end

	-- Custom player channels or channels reported with zoneID == 0
	if zoneID == 0 then
		return true
	end

	return false
end

-- Reads currently joined channels from WoW API
function EchoPulseTracker:GetJoinedChannels()
	local result = {}
	if not GetChannelList then return result end

	local list = { GetChannelList() }
	for i = 1, #list, 3 do
		local id = list[i]
		local name = list[i + 1]
		local disabled = list[i + 2]
		if id and IsReadableValue(name) and type(name) == "string" then
			local zoneID = nil
			if C_ChatInfo and C_ChatInfo.GetChannelInfoFromIdentifier then
				local info = C_ChatInfo.GetChannelInfoFromIdentifier(id)
				if info and info.zoneChannelID ~= nil then
					zoneID = info.zoneChannelID
				end
			end
			local isGlobal = self:IsGlobalChannel(name, zoneID)
			table.insert(result, {
				id = id,
				name = name,
				disabled = disabled and true or false,
				isGlobal = isGlobal,
			})
		end
	end
	return result
end

-- Checks if the player is currently joined to a channel by name (case-insensitive, with LFG ES/EN alias)
function EchoPulseTracker:IsChannelJoined(channelName)
	if not channelName then return false end
	local target = channelName:lower()
	local isLFGAlias = (target == "lookingforgroup" or target == "buscargrupo")
	local joined = self:GetJoinedChannels()
	for _, ch in ipairs(joined) do
		if ch.name then
			local low = ch.name:lower()
			if low == target or (isLFGAlias and (low == "lookingforgroup" or low == "buscargrupo")) then
				return true, ch.id
			end
		end
	end
	return false, nil
end

-- Safely joins a global channel (uses permanent join so it persists across relogs)
function EchoPulseTracker:JoinChannel(channelName)
	if not channelName or channelName == "" then return false end
	if C_ChatInfo and C_ChatInfo.InChatMessagingLockdown and C_ChatInfo.InChatMessagingLockdown() then
		if DEFAULT_CHAT_FRAME then
			DEFAULT_CHAT_FRAME:AddMessage("|cffff3333[EchoPulse]|r No se puede entrar al canal ahora (bloqueo de chat activo).")
		end
		return false
	end

	-- Warn if the player is already at WoW's 10-channel hard limit
	if not self:IsChannelJoined(channelName) and #self:GetJoinedChannels() >= 10 then
		if DEFAULT_CHAT_FRAME then
			DEFAULT_CHAT_FRAME:AddMessage("|cffff9900[EchoPulse]|r " .. (ECHOPULSE_CHANNELS_LIMIT_MSG or "Límite de 10 canales alcanzado. Abre 'Mis Canales' y sal de alguno para liberar espacio."))
		end
		return false
	end

	local joinFn = JoinPermanentChannel or JoinChannelByName or JoinTemporaryChannel
	if not joinFn then return false end

	local ok, err = pcall(joinFn, channelName)
	if not ok then
		if DEFAULT_CHAT_FRAME then
			DEFAULT_CHAT_FRAME:AddMessage("|cffff3333[EchoPulse]|r Error al unirse a " .. channelName .. ": " .. tostring(err))
		end
		return false
	end

	-- Ensure the channel is shown in the default chat frame if available
	if ChatFrame_AddChannel and DEFAULT_CHAT_FRAME then
		pcall(ChatFrame_AddChannel, DEFAULT_CHAT_FRAME, channelName)
	end

	if DEFAULT_CHAT_FRAME then
		DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00[EchoPulse]|r Intentando unirte al canal: |cff00ffff" .. channelName .. "|r")
	end
	return true
end

-- Safely leaves a channel by name
function EchoPulseTracker:LeaveChannel(channelName)
	if not channelName or channelName == "" then return false end
	if not LeaveChannelByName then return false end

	local ok, err = pcall(LeaveChannelByName, channelName)
	if not ok then
		if DEFAULT_CHAT_FRAME then
			DEFAULT_CHAT_FRAME:AddMessage("|cffff3333[EchoPulse]|r Error al salir de " .. channelName .. ": " .. tostring(err))
		end
		return false
	end
	return true
end

-- Prints a report of joined channels and missing global suggestions
function EchoPulseTracker:ReportChannels()
	local joined = self:GetJoinedChannels()
	local joinedMap = {}

	if DEFAULT_CHAT_FRAME then
		DEFAULT_CHAT_FRAME:AddMessage("|cffffd700[EchoPulse]|r Canales activos detectados:", 1, 1, 1)
		if #joined == 0 then
			DEFAULT_CHAT_FRAME:AddMessage("  (No estás unido a ningún canal numerado.)", 0.8, 0.8, 0.8)
		else
			for _, ch in ipairs(joined) do
				joinedMap[ch.name:lower()] = true
				local tag = ch.isGlobal and "|cff00ff00[GLOBAL]|r" or "|cffaaaaaa[ZONA]|r"
				local state = ch.disabled and " |cffff4444(deshabilitado)|r" or ""
				DEFAULT_CHAT_FRAME:AddMessage(string.format("  /%d %s %s%s", ch.id, tag, ch.name, state), 1, 1, 1)
			end
		end

		local missing = {}
		for _, sug in ipairs(self.GLOBAL_CHANNEL_SUGGESTIONS) do
			if not joinedMap[sug:lower()] then
				table.insert(missing, sug)
			end
		end

		if #missing > 0 then
			DEFAULT_CHAT_FRAME:AddMessage("|cffffd700[EchoPulse]|r Canales globales sugeridos no unidos:", 1, 1, 1)
			for _, sug in ipairs(missing) do
				DEFAULT_CHAT_FRAME:AddMessage(string.format("  |cff00ffff/join %s|r", sug), 1, 1, 1)
			end
		else
			DEFAULT_CHAT_FRAME:AddMessage("|cff00ff00[EchoPulse]|r Estás unido a todos los canales globales sugeridos.", 1, 1, 1)
		end
	end
end

-- Main initialization of the tracker logic
function EchoPulseTracker:Init()
	if frame then return end

	frame = CreateFrame("Frame")
	frame:RegisterEvent("CHAT_MSG_CHANNEL")
	frame:RegisterEvent("CHAT_MSG_YELL")
	frame:RegisterEvent("CHAT_MSG_SAY")
	frame:RegisterEvent("CHAT_MSG_GUILD")
	frame:RegisterEvent("CHAT_MSG_PARTY")
	frame:RegisterEvent("CHAT_MSG_PARTY_LEADER")
	frame:RegisterEvent("CHAT_MSG_RAID")
	frame:RegisterEvent("CHAT_MSG_RAID_LEADER")
	frame:RegisterEvent("CHAT_MSG_INSTANCE_CHAT")

	frame:SetScript("OnEvent", function(self, event, ...)
		EchoPulseTracker:OnChatEvent(event, ...)
	end)

	frame:SetScript("OnUpdate", function(self, elapsed)
		EchoPulseTracker.elapsed = EchoPulseTracker.elapsed + elapsed
		if EchoPulseTracker.elapsed >= 1 then
			EchoPulseTracker.elapsed = 0
			EchoPulseTracker:PurgeActiveRecords()
		end
	end)

	-- Restore UI state if it was open
	if EP_characterConfig and EP_characterConfig.trackerOpen then
		C_Timer.After(1, function()
			if EP_characterConfig and EP_characterConfig.trackerOpen and EchoPulseTracker.ShowWindow then
				EchoPulseTracker:ShowWindow()
			end
		end)
	end
end

-- On-demand /who lookup (triggered manually by user via Alt+Click to comply with WoW anti-spam)
local pendingWhoName
local whoFrame

function EchoPulseTracker:LookupGuildByWho(fullOrShortName)
	if not fullOrShortName or fullOrShortName == "" then return end
	if not C_FriendList or not C_FriendList.SendWho then
		if DEFAULT_CHAT_FRAME then
			DEFAULT_CHAT_FRAME:AddMessage("|cffff9900[EchoPulse]|r La API /who no está disponible en este cliente.")
		end
		return
	end

	local shortName = strsplit("-", fullOrShortName)
	pendingWhoName = shortName

	if not whoFrame then
		whoFrame = CreateFrame("Frame")
		whoFrame:SetScript("OnEvent", function(self, event)
			if event ~= "WHO_LIST_UPDATE" or not pendingWhoName then return end
			local target = pendingWhoName
			pendingWhoName = nil
			self:UnregisterEvent("WHO_LIST_UPDATE")

			local num = C_FriendList.GetNumWhoResults and C_FriendList.GetNumWhoResults() or 0
			local foundGuild, foundClass
			for i = 1, num do
				local info = C_FriendList.GetWhoInfo(i)
				if info and info.fullName then
					local infoShort = strsplit("-", info.fullName)
					if infoShort:lower() == target:lower() then
						if info.fullGuildName and info.fullGuildName ~= "" then
							foundGuild = info.fullGuildName
						end
						if info.filename then
							foundClass = info.filename
						end
						break
					end
				end
			end

			if foundGuild then
				local now = time()
				local lastMsg = ""
				local lastLang = nil
				for _, rec in ipairs(EchoPulseTracker.records) do
					if strsplit("-", rec.name):lower() == target:lower() then
						rec.guild = foundGuild
						if foundClass then rec.class = foundClass end
						lastMsg = rec.message or ""
						lastLang = rec.lang
					end
				end

				if EP_characterConfig then
					EP_characterConfig.guildHistory = EP_characterConfig.guildHistory or {}
					if not EP_characterConfig.guildHistory[foundGuild] then
						EP_characterConfig.guildHistory[foundGuild] = {
							lastSeen = now,
							lastMessage = lastMsg,
							lang = lastLang,
							recruiters = {}
						}
					end
					EP_characterConfig.guildHistory[foundGuild].recruiters[target] = {
						class = foundClass,
						lastSeen = now
					}
				end

				if DEFAULT_CHAT_FRAME then
					DEFAULT_CHAT_FRAME:AddMessage(string.format("|cff00ff00[EchoPulse]|r Hermandad de %s detectada: |cff00ffff<%s>|r", target, foundGuild))
				end
				if EchoPulseTracker.RefreshUI then
					EchoPulseTracker:RefreshUI()
				end
			else
				if DEFAULT_CHAT_FRAME then
					DEFAULT_CHAT_FRAME:AddMessage(string.format("|cffffcc00[EchoPulse]|r No se encontró hermandad para %s (puede no tener guild o estar offline).", target))
				end
			end
		end)
	end

	whoFrame:RegisterEvent("WHO_LIST_UPDATE")
	if C_FriendList.SetWhoToUi then
		C_FriendList.SetWhoToUi(false)
	end
	pcall(C_FriendList.SendWho, 'n-"' .. shortName .. '"')
	if DEFAULT_CHAT_FRAME then
		DEFAULT_CHAT_FRAME:AddMessage(string.format("|cffffd12e[EchoPulse]|r Consultando hermandad de %s (/who)...", shortName))
	end
end

-- Process incoming chat messages
function EchoPulseTracker:OnChatEvent(event, msg, sender, lang, channelName, target, flags, zoneID, channelIndex, channelBaseName, ...)
	if not EP_characterConfig then return end
	if not IsReadableValue(msg) or not IsReadableValue(sender) then return end
	if type(msg) ~= "string" or type(sender) ~= "string" or sender == "" then return end

	if not IsReadableValue(lang) then lang = nil end
	if not IsReadableValue(channelName) then channelName = nil end
	if not IsReadableValue(channelBaseName) then channelBaseName = nil end

	-- Avoid tracking player's own advertisements if configured
	if EP_characterConfig.trackerExcludeSelf ~= false then
		local playerName = UnitName("player")
		local cleanSender = strsplit("-", sender)
		if cleanSender == playerName then return end
	end

	-- Check keywords
	local keywords = GetKeywordsTable()
	if not MatchesKeywords(msg, keywords) then return end

	-- Extract Sender GUID reliably across different expansion API versions
	local senderGUID
	for i = 1, select("#", ...) do
		local val = select(i, ...)
		if IsReadableValue(val) and type(val) == "string" and string.find(val, "^Player%-") then
			senderGUID = val
			break
		end
	end

	-- Resolve class
	local classFile
	if senderGUID then
		local _, class = GetPlayerInfoByGUID(senderGUID)
		classFile = class
	end

	local now = time()
	local cleanSender = strsplit("-", sender)
	local guildName = DetectGuildName(msg, cleanSender)
	local detectedLang = DetectMessageLanguage(msg, lang)

	-- 1. Insert or update active list
	local found = false
	for _, rec in ipairs(EchoPulseTracker.records) do
		if rec.name == sender then
			rec.message = msg
			rec.time = now
			rec.channel = channelBaseName or channelName or event
			rec.lang = detectedLang
			if classFile then rec.class = classFile end
			rec.guild = guildName -- Always overwrite with detected guildName (even if nil)
			found = true
			break
		end
	end

	if not found then
		table.insert(EchoPulseTracker.records, {
			name = sender,
			guid = senderGUID,
			class = classFile,
			message = msg,
			time = now,
			channel = channelBaseName or channelName or event,
			guild = guildName,
			lang = detectedLang
		})
	end

	-- 2. Insert or update persistent guild history
	if guildName then
		if not EP_characterConfig.guildHistory then
			EP_characterConfig.guildHistory = {}
		end

		if not EP_characterConfig.guildHistory[guildName] then
			EP_characterConfig.guildHistory[guildName] = {
				lastSeen = now,
				lastMessage = msg,
				lang = detectedLang,
				recruiters = {}
			}
		else
			EP_characterConfig.guildHistory[guildName].lastSeen = now
			EP_characterConfig.guildHistory[guildName].lastMessage = msg
			EP_characterConfig.guildHistory[guildName].lang = detectedLang
		end

		-- Record recruiter info
		local shortName = strsplit("-", sender)
		EP_characterConfig.guildHistory[guildName].recruiters[shortName] = {
			class = classFile,
			lastSeen = now
		}
	end

	-- 3. Refresh UI view
	if EchoPulseTracker.RefreshUI then
		EchoPulseTracker:RefreshUI()
	end
end

-- Periodically filters out stale active listings
function EchoPulseTracker:PurgeActiveRecords()
	local now = time()
	local timeout = EP_characterConfig and EP_characterConfig.trackerTimeout or 150
	local changed = false

	for i = #EchoPulseTracker.records, 1, -1 do
		local rec = EchoPulseTracker.records[i]
		if now - rec.time > timeout then
			table.remove(EchoPulseTracker.records, i)
			changed = true
		end
	end

	if changed and EchoPulseTracker.RefreshUI then
		EchoPulseTracker:RefreshUI()
	end
end

-- Clears all current real-time active advertisements
function EchoPulseTracker:ClearActive()
	EchoPulseTracker.records = {}
	if EchoPulseTracker.RefreshUI then
		EchoPulseTracker:RefreshUI()
	end
end

-- Clears persistent guild history (optionally keeping followed guilds)
function EchoPulseTracker:ClearHistory(onlyNonFollowed)
	if EP_characterConfig and EP_characterConfig.guildHistory then
		if onlyNonFollowed then
			for gName, data in pairs(EP_characterConfig.guildHistory) do
				if not data.followed then
					EP_characterConfig.guildHistory[gName] = nil
				end
			end
		else
			EP_characterConfig.guildHistory = {}
		end
	end
	if EchoPulseTracker.RefreshUI then
		EchoPulseTracker:RefreshUI()
	end
end

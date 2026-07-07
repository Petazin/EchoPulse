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

-- Extracts guild name from message (looks for text in <> or [])
local function DetectGuildName(msg)
	local guild = string.match(msg, "<([^>]+)>")
	if not guild then
		guild = string.match(msg, "%[([^%]]+)%]")
	end
	return guild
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

-- Process incoming chat messages
function EchoPulseTracker:OnChatEvent(event, msg, sender, lang, channelName, target, flags, zoneID, channelIndex, channelBaseName, ...)
	if not EP_characterConfig then return end
	if not msg or not sender or sender == "" then return end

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
		if type(val) == "string" and string.find(val, "^Player%-") then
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
	local guildName = DetectGuildName(msg)

	-- 1. Insert or update active list
	local found = false
	for _, rec in ipairs(EchoPulseTracker.records) do
		if rec.name == sender then
			rec.message = msg
			rec.time = now
			rec.channel = channelBaseName or channelName or event
			rec.lang = lang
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
			lang = lang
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
				lang = lang,
				recruiters = {}
			}
		else
			EP_characterConfig.guildHistory[guildName].lastSeen = now
			EP_characterConfig.guildHistory[guildName].lastMessage = msg
			EP_characterConfig.guildHistory[guildName].lang = lang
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

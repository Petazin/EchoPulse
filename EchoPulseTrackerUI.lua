--[[
	EchoPulse Recruitment Tracker (ERT) - User Interface
	Author: Gemini / AI
]]

local trackerFrame
local currentTab = "active" -- "active" or "history"
local rowPool = {}
local activeRows = {}
local searchFilter = ""

-- Helper for class colors
local function GetClassColorString(className)
	if className and RAID_CLASS_COLORS[className] then
		local color = RAID_CLASS_COLORS[className]
		return string.format("ff%02x%02x%02x", color.r * 255, color.g * 255, color.b * 255)
	end
	return "ffffff00" -- Default golden yellow
end

-- Helper to format time ago
local function FormatTimeAgo(recordTime)
	local diff = time() - recordTime
	if diff < 0 then diff = 0 end
	if diff < 60 then
		return string.format("%ds", diff)
	else
		local m = math.floor(diff / 60)
		local s = diff % 60
		return string.format("%dm %ds", m, s)
	end
end

-- Helper to format date/time
local function FormatDateTime(timestamp)
	return date("%H:%M:%S", timestamp)
end

-- Helper to abbreviate chat languages for UI columns
local function AbbreviateLanguage(lang)
	if not lang or lang == "" then return "Chat" end
	lang = lang:lower()
	if string.find(lang, "spanish") or string.find(lang, "español") or string.find(lang, "es") then return "ES" end
	if string.find(lang, "english") or string.find(lang, "inglés") or string.find(lang, "en") then return "EN" end
	if string.find(lang, "french") or string.find(lang, "francés") or string.find(lang, "fr") then return "FR" end
	if string.find(lang, "german") or string.find(lang, "alemán") or string.find(lang, "de") then return "DE" end
	if string.find(lang, "portuguese") or string.find(lang, "portugués") or string.find(lang, "pt") then return "PT" end
	if string.find(lang, "russian") or string.find(lang, "ruso") or string.find(lang, "ru") then return "RU" end
	return string.sub(lang, 1, 3):upper()
end

-- Save frame position to configuration
local function SavePosition()
	if not trackerFrame then return end
	local point, _, relativePoint, xOfs, yOfs = trackerFrame:GetPoint()
	local width, height = trackerFrame:GetSize()
	if not EP_characterConfig then return end
	EP_characterConfig.trackerPosition = {
		point = point,
		relativePoint = relativePoint,
		xOfs = xOfs,
		yOfs = yOfs,
		width = width,
		height = height
	}
end

-- Restore frame position from configuration
local function RestorePosition()
	if not trackerFrame then return end
	if EP_characterConfig and EP_characterConfig.trackerPosition then
		local pos = EP_characterConfig.trackerPosition
		trackerFrame:ClearAllPoints()
		trackerFrame:SetPoint(pos.point or "CENTER", UIParent, pos.relativePoint or "CENTER", pos.xOfs or 0, pos.yOfs or 0)
		trackerFrame:SetSize(pos.width or 480, pos.height or 420)
	else
		trackerFrame:ClearAllPoints()
		trackerFrame:SetPoint("CENTER", UIParent, "CENTER", 200, 100)
		trackerFrame:SetSize(480, 420)
	end
end

-- Toggle window visibility
function EchoPulseTracker:ToggleWindow()
	if not trackerFrame then
		EchoPulseTracker:CreateUI()
	end
	if trackerFrame:IsShown() then
		trackerFrame:Hide()
	else
		trackerFrame:Show()
	end
end

-- Explicitly show the window
function EchoPulseTracker:ShowWindow()
	if not trackerFrame then
		EchoPulseTracker:CreateUI()
	end
	trackerFrame:Show()
end

-- Explicitly hide the window
function EchoPulseTracker:HideWindow()
	if trackerFrame then
		trackerFrame:Hide()
	end
end

-- Truncates string to fit a visual limit
local function TruncateString(str, limit)
	if not str then return "" end
	if strlen(str) > limit then
		return string.sub(str, 1, limit - 3) .. "..."
	end
	return str
end

-- Refreshes the active view inside the list
function EchoPulseTracker:RefreshUI()
	if not trackerFrame or not trackerFrame:IsShown() then return end

	-- Recycle active rows back into the pool
	for _, row in ipairs(activeRows) do
		row:Hide()
		table.insert(rowPool, row)
	end
	activeRows = {}

	local scrollChild = trackerFrame.scrollChild
	local yOffset = 0
	local filter = searchFilter:lower()

	if currentTab == "active" then
		-- Render active advertisements
		local list = {}
		for _, rec in ipairs(EchoPulseTracker.records) do
			local matches = true
			if filter ~= "" then
				matches = string.find(rec.name:lower(), filter, 1, true) or string.find(rec.message:lower(), filter, 1, true)
			end
			if matches then
				table.insert(list, rec)
			end
		end

		-- Sort: most recent first
		table.sort(list, function(a, b) return a.time > b.time end)

		if #list == 0 then
			trackerFrame.emptyLabel:SetText(ECHOPULSE_TRACKER_WARN_EMPTY or "No hay reclutamientos activos...")
			trackerFrame.emptyLabel:Show()
		else
			trackerFrame.emptyLabel:Hide()
		end

		local totalWidth = scrollChild:GetWidth() or 420
		if totalWidth < 100 then totalWidth = 420 end
		local colPJ = math.floor(totalWidth * 0.18)
		local colGuild = math.floor(totalWidth * 0.22)

		for i, rec in ipairs(list) do
			local row = table.remove(rowPool)
			if not row then
				row = EchoPulseTracker:CreateRowFrame(scrollChild)
			end
			row:SetParent(scrollChild)
			row:SetPoint("TOPLEFT", 0, yOffset)
			row:SetPoint("TOPRIGHT", 0, yOffset)
			row:Show()

			-- Populate values
			row.record = rec
			row.tab = "active"

			local isFollowed = false
			if rec.guild and EP_characterConfig and EP_characterConfig.guildHistory and EP_characterConfig.guildHistory[rec.guild] then
				isFollowed = EP_characterConfig.guildHistory[rec.guild].followed
			end

			-- Dynamic columns layout
			row.senderText:SetWidth(colPJ)
			row.guildText:ClearAllPoints()
			row.guildText:SetPoint("LEFT", row.senderText, "RIGHT", 5, 0)
			row.guildText:SetWidth(colGuild)

			row.channelText:ClearAllPoints()
			row.channelText:SetPoint("LEFT", row.guildText, "RIGHT", 5, 0)

			row.timeText:ClearAllPoints()
			row.timeText:SetPoint("RIGHT", -5, 0)

			row.messageText:ClearAllPoints()
			row.messageText:SetPoint("LEFT", row.channelText, "RIGHT", 5, 0)
			row.messageText:SetPoint("RIGHT", row.timeText, "LEFT", -5, 0)

			-- Fill data
			local colorStr = GetClassColorString(rec.class)
			row.senderText:SetText(string.format("|c%s%s|r", colorStr, strsplit("-", rec.name)))
			row.timeText:SetText(FormatTimeAgo(rec.time))
			row.channelText:SetText(AbbreviateLanguage(rec.lang))

			if rec.guild then
				if isFollowed then
					row.guildText:SetText(string.format("|cffffd700* <%s>|r", rec.guild))
				else
					row.guildText:SetText(string.format("|cff00ffff<%s>|r", rec.guild))
				end
			else
				row.guildText:SetText("|cff888888<Sin Guild>|r")
			end

			if isFollowed then
				row.messageText:SetText(string.format("|cffffd700%s|r", rec.message))
				row.messageText:SetTextColor(1, 0.82, 0)
			else
				row.messageText:SetText(rec.message)
				row.messageText:SetTextColor(0.9, 0.9, 0.9)
			end

			yOffset = yOffset - 38
			table.insert(activeRows, row)
		end
	else
		-- Render persistent guild history
		local list = {}
		if EP_characterConfig and EP_characterConfig.guildHistory then
			for gName, data in pairs(EP_characterConfig.guildHistory) do
				local matches = true
				if filter ~= "" then
					matches = string.find(gName:lower(), filter, 1, true) or string.find(data.lastMessage:lower(), filter, 1, true)
				end
				if matches then
					table.insert(list, {
						guild = gName,
						lastSeen = data.lastSeen,
						lastMessage = data.lastMessage,
						recruiters = data.recruiters,
						lang = data.lang,
						followed = data.followed or false
					})
				end
			end
		end

		-- Sort: followed guilds first, then most recent first
		table.sort(list, function(a, b)
			if a.followed ~= b.followed then
				return a.followed
			end
			return a.lastSeen > b.lastSeen
		end)

		if #list == 0 then
			trackerFrame.emptyLabel:SetText(ECHOPULSE_TRACKER_WARN_EMPTY_HIST or "El historial está vacío.")
			trackerFrame.emptyLabel:Show()
		else
			trackerFrame.emptyLabel:Hide()
		end

		local totalWidth = scrollChild:GetWidth() or 420
		if totalWidth < 100 then totalWidth = 420 end
		local colPJ = math.floor(totalWidth * 0.18)
		local colGuild = math.floor(totalWidth * 0.22)

		for i, data in ipairs(list) do
			local row = table.remove(rowPool)
			if not row then
				row = EchoPulseTracker:CreateRowFrame(scrollChild)
			end
			row:SetParent(scrollChild)
			row:SetPoint("TOPLEFT", 0, yOffset)
			row:SetPoint("TOPRIGHT", 0, yOffset)
			row:Show()

			-- Populate values
			row.record = data
			row.tab = "history"

			-- Dynamic columns layout
			row.senderText:SetWidth(colPJ)
			row.guildText:ClearAllPoints()
			row.guildText:SetPoint("LEFT", row.senderText, "RIGHT", 5, 0)
			row.guildText:SetWidth(colGuild)

			row.channelText:ClearAllPoints()
			row.channelText:SetPoint("LEFT", row.guildText, "RIGHT", 5, 0)

			row.timeText:ClearAllPoints()
			row.timeText:SetPoint("RIGHT", -5, 0)

			row.messageText:ClearAllPoints()
			row.messageText:SetPoint("LEFT", row.channelText, "RIGHT", 5, 0)
			row.messageText:SetPoint("RIGHT", row.timeText, "LEFT", -5, 0)

			-- Fill data
			row.channelText:SetText(AbbreviateLanguage(data.lang))
			row.timeText:SetText(FormatDateTime(data.lastSeen))

			-- Find most recent recruiter
			local bestRecruiter = "Desconocido"
			local bestClass
			local bestTime = 0
			for rName, rData in pairs(data.recruiters) do
				if rData.lastSeen > bestTime then
					bestTime = rData.lastSeen
					bestRecruiter = rName
					bestClass = rData.class
				end
			end
			local colorStr = GetClassColorString(bestClass)
			row.senderText:SetText(string.format("|c%s%s|r", colorStr, bestRecruiter))

			if data.followed then
				row.guildText:SetText(string.format("|cffffd700* <%s>|r", data.guild))
				row.messageText:SetText(string.format("|cffffd700%s|r", data.lastMessage))
				row.messageText:SetTextColor(1, 0.82, 0)
			else
				row.guildText:SetText(string.format("|cff00ffff<%s>|r", data.guild))
				row.messageText:SetText(data.lastMessage)
				row.messageText:SetTextColor(0.9, 0.9, 0.9)
			end

			yOffset = yOffset - 38
			table.insert(activeRows, row)
		end
	end

	scrollChild:SetHeight(math.abs(yOffset))
end

-- Creates an individual row frame
function EchoPulseTracker:CreateRowFrame(parent)
	local row = CreateFrame("Button", nil, parent)
	row:SetHeight(34)

	-- Visual highlight background on hover (modern flat row)
	row.bg = row:CreateTexture(nil, "BACKGROUND")
	row.bg:SetAllPoints()
	row.bg:SetColorTexture(0.14, 0.17, 0.24, 0.85)
	row.bg:Hide()

	row.divider = row:CreateTexture(nil, "BORDER")
	row.divider:SetColorTexture(0.20, 0.24, 0.32, 0.55)
	row.divider:SetHeight(1)
	row.divider:SetPoint("BOTTOMLEFT", 4, 0)
	row.divider:SetPoint("BOTTOMRIGHT", -4, 0)

	-- Sender (Character Name)
	row.senderText = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	row.senderText:SetPoint("LEFT", 5, 0)
	row.senderText:SetJustifyH("LEFT")
	row.senderText:SetWordWrap(false)

	-- Guild Name
	row.guildText = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	row.guildText:SetJustifyH("LEFT")
	row.guildText:SetWordWrap(false)

	-- Language (Chat / Lang)
	row.channelText = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	row.channelText:SetWidth(40)
	row.channelText:SetJustifyH("CENTER")
	row.channelText:SetTextColor(0.5, 0.9, 0.5)
	row.channelText:SetWordWrap(false)

	-- Message text preview (up to two lines)
	row.messageText = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	row.messageText:SetJustifyH("LEFT")
	row.messageText:SetHeight(24) -- Space for exactly 2 lines
	row.messageText:SetWordWrap(true)

	-- Time ago or Timestamp
	row.timeText = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	row.timeText:SetPoint("RIGHT", -5, 0)
	row.timeText:SetWidth(60)
	row.timeText:SetJustifyH("RIGHT")
	row.timeText:SetTextColor(0.7, 0.7, 0.7)
	row.timeText:SetWordWrap(false)

	-- Interaction Scripts
	row:SetScript("OnEnter", function(self)
		self.bg:Show()
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		
		if self.tab == "active" then
			local isFollowed = false
			if self.record.guild and EP_characterConfig and EP_characterConfig.guildHistory and EP_characterConfig.guildHistory[self.record.guild] then
				isFollowed = EP_characterConfig.guildHistory[self.record.guild].followed
			end

			if isFollowed then
				GameTooltip:AddLine("* " .. self.record.name, 1, 0.82, 0)
				GameTooltip:AddLine(string.format("[%s] - %s", self.record.channel or "Chat", FormatTimeAgo(self.record.time)), 0.5, 0.9, 0.5)
				GameTooltip:AddLine(" ")
				GameTooltip:AddLine("|cffffd700Hermandad bajo seguimiento:|r <" .. self.record.guild .. ">", 1, 0.82, 0)
			else
				GameTooltip:AddLine(self.record.name, 1, 1, 1)
				GameTooltip:AddLine(string.format("[%s] - %s", self.record.channel or "Chat", FormatTimeAgo(self.record.time)), 0.5, 0.9, 0.5)
			end
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine(self.record.message, 0.9, 0.9, 0.9, true)
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine("|cff00ff00Clic Izq:|r Susurrar  |cffffd12eAlt + Clic:|r Buscar Guild (/who)  |cffff4444Clic Der:|r Descartar", 0.6, 0.6, 0.6)
		else
			local label = self.record.followed and ("* < " .. self.record.guild .. " >") or ("< " .. self.record.guild .. " >")
			local r, g, b = self.record.followed and 1 or 0, self.record.followed and 0.82 or 1, self.record.followed and 0 or 1
			GameTooltip:AddLine(label, r, g, b)
			GameTooltip:AddLine(string.format("Último mensaje: %s", FormatDateTime(self.record.lastSeen)), 0.6, 0.6, 0.6)
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine(self.record.lastMessage, 0.9, 0.9, 0.9, true)
			GameTooltip:AddLine(" ")

			-- List recruiters
			GameTooltip:AddLine(ECHOPULSE_TRACKER_RECRUITERS_TOOLTIP or "Reclutadores conocidos:\n", 1, 0.82, 0)
			for rName, rData in pairs(self.record.recruiters) do
				local colorStr = GetClassColorString(rData.class)
				GameTooltip:AddLine(string.format("  |c%s%s|r (%s)", colorStr, rName, FormatTimeAgo(rData.lastSeen)), 0.8, 0.8, 0.8)
			end
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine("|cff00ff00Clic Izq:|r Susurrar |cff00ff00Shift + Clic Izq:|r Seguir |cffff0000Clic Der:|r Borrar", 0.6, 0.6, 0.6)
		end
		
		GameTooltip:Show()
	end)

	row:SetScript("OnLeave", function(self)
		self.bg:Hide()
		GameTooltip:Hide()
	end)

	row:SetScript("OnClick", function(self, button)
		if button == "LeftButton" then
			if self.tab == "active" and IsAltKeyDown() and EchoPulseTracker.LookupGuildByWho then
				EchoPulseTracker:LookupGuildByWho(self.record.name)
				return
			end
			if self.tab == "history" and IsShiftKeyDown() then
				if EP_characterConfig and EP_characterConfig.guildHistory and EP_characterConfig.guildHistory[self.record.guild] then
					local data = EP_characterConfig.guildHistory[self.record.guild]
					data.followed = not data.followed
					EchoPulseTracker:RefreshUI()
					-- Refresh tooltip dynamically if it's currently showing this row
					if GameTooltip:GetOwner() == self then
						self:GetScript("OnEnter")(self)
					end
				end
				return
			end

			local targetName
			if self.tab == "active" then
				targetName = self.record.name
			else
				-- Find the most recent recruiter
				local bestName
				local bestTime = 0
				for rName, rData in pairs(self.record.recruiters) do
					if rData.lastSeen > bestTime then
						bestTime = rData.lastSeen
						bestName = rName
					end
				end
				targetName = bestName
			end

			if targetName then
				local openChat = (ChatFrameUtil and ChatFrameUtil.OpenChat) or ChatFrame_OpenChat
				if openChat then
					openChat("/w " .. targetName .. " ", SELECTED_CHAT_FRAME)
				end
			end
		elseif button == "RightButton" then
			if self.tab == "active" then
				-- Remove from active records
				for i, rec in ipairs(EchoPulseTracker.records) do
					if rec.name == self.record.name then
						table.remove(EchoPulseTracker.records, i)
						break
					end
				end
			else
				-- Remove from persistent guild history
				if EP_characterConfig and EP_characterConfig.guildHistory then
					EP_characterConfig.guildHistory[self.record.guild] = nil
				end
			end
			
			GameTooltip:Hide()
			EchoPulseTracker:RefreshUI()
		end
	end)

	row:RegisterForClicks("LeftButtonUp", "RightButtonUp")

	return row
end

-- Flat styling helper matching EchoPulseMainFrame
local function ApplyTrackerFlatBackdrop(f, bg, border, edgeSize)
	if not f.SetBackdrop then return end
	f:SetBackdrop({
		bgFile = "Interface\\Buttons\\WHITE8x8",
		edgeFile = "Interface\\Buttons\\WHITE8x8",
		edgeSize = edgeSize or 1,
		insets = { left = 0, right = 0, top = 0, bottom = 0 },
	})
	if bg then f:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1) end
	if border then f:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1) end
end

local function CreateTrackerFlatButton(parent, width, height, text)
	local btn = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	btn:SetSize(width, height)
	ApplyTrackerFlatBackdrop(btn, { 0.15, 0.18, 0.25, 1 }, { 0.22, 0.26, 0.34, 1 }, 1)

	btn.label = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	btn.label:SetPoint("CENTER", 0, 0)
	btn.label:SetText(text or "")

	btn:SetScript("OnEnter", function(self)
		if self.active then return end
		self:SetBackdropColor(0.21, 0.26, 0.36, 1)
		self:SetBackdropBorderColor(0.92, 0.72, 0.16, 0.65)
	end)
	btn:SetScript("OnLeave", function(self)
		if self.active then return end
		self:SetBackdropColor(0.15, 0.18, 0.25, 1)
		self:SetBackdropBorderColor(0.22, 0.26, 0.34, 1)
	end)
	return btn
end

-- Create the main User Interface frame
function EchoPulseTracker:CreateUI()
	if trackerFrame then return end

	-- Main Window Frame (Modern Dark Slate + Gold Accent)
	trackerFrame = CreateFrame("Frame", "EchoPulseTrackerFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	trackerFrame:SetSize(640, 440)
	trackerFrame:SetFrameStrata("HIGH")
	trackerFrame:SetToplevel(true)
	trackerFrame:SetClampedToScreen(true)
	trackerFrame:EnableMouse(true)
	trackerFrame:SetMovable(true)
	trackerFrame:RegisterForDrag("LeftButton")

	ApplyTrackerFlatBackdrop(trackerFrame, { 0.06, 0.07, 0.10, 0.96 }, { 0.22, 0.26, 0.34, 1 }, 1)

	-- Drag handlers
	trackerFrame:SetScript("OnDragStart", function(self) self:StartMoving() end)
	trackerFrame:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		SavePosition()
	end)

	-- OnShow/OnHide event listeners for persistency
	trackerFrame:SetScript("OnShow", function()
		if EP_characterConfig then EP_characterConfig.trackerOpen = true end
		EchoPulseTracker:RefreshUI()
	end)
	trackerFrame:SetScript("OnHide", function()
		if EP_characterConfig then EP_characterConfig.trackerOpen = false end
	end)

	-- Header bar
	local header = CreateFrame("Frame", nil, trackerFrame, BackdropTemplateMixin and "BackdropTemplate" or nil)
	header:SetHeight(42)
	header:SetPoint("TOPLEFT", 0, 0)
	header:SetPoint("TOPRIGHT", 0, 0)
	ApplyTrackerFlatBackdrop(header, { 0.09, 0.11, 0.15, 1 }, { 0.22, 0.26, 0.34, 1 }, 1)

	local accentLine = header:CreateTexture(nil, "OVERLAY")
	accentLine:SetColorTexture(1.00, 0.82, 0.18, 0.9)
	accentLine:SetHeight(2)
	accentLine:SetPoint("BOTTOMLEFT", 0, 0)
	accentLine:SetPoint("BOTTOMRIGHT", 0, 0)

	local title = header:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	title:SetPoint("LEFT", 16, 0)
	title:SetText("|cffffd12eEchoPulse|r  |cff8892a0" .. (ECHOPULSE_TRACKER_TITLE or "Rastreador de Reclutamiento") .. "|r")

	-- Close Button [×]
	local closeBtn = CreateTrackerFlatButton(header, 26, 26, "×")
	closeBtn:SetPoint("RIGHT", -10, 0)
	closeBtn:SetBackdropColor(0.22, 0.14, 0.16, 1)
	closeBtn.label:SetTextColor(1, 0.85, 0.85)
	closeBtn:SetScript("OnClick", function() trackerFrame:Hide() end)

	-- Tab 1: Active recruiters button
	local tabActive = CreateTrackerFlatButton(trackerFrame, 120, 28, ECHOPULSE_TRACKER_TAB_ACTIVE or "Activos")
	tabActive:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 14, -10)

	-- Tab 2: Guild history button
	local tabHistory = CreateTrackerFlatButton(trackerFrame, 136, 28, ECHOPULSE_TRACKER_TAB_HISTORY or "Historial Guilds")
	tabHistory:SetPoint("LEFT", tabActive, "RIGHT", 8, 0)

	-- Refresh Tab highlight states
	local function UpdateTabColors()
		if currentTab == "active" then
			tabActive.active = true
			tabActive:SetBackdropColor(0.14, 0.17, 0.24, 1)
			tabActive:SetBackdropBorderColor(0.92, 0.72, 0.16, 1)
			tabActive.label:SetTextColor(1, 0.82, 0.18)

			tabHistory.active = false
			tabHistory:SetBackdropColor(0.12, 0.15, 0.21, 0.8)
			tabHistory:SetBackdropBorderColor(0.22, 0.26, 0.34, 0.9)
			tabHistory.label:SetTextColor(0.62, 0.67, 0.75)
		else
			tabHistory.active = true
			tabHistory:SetBackdropColor(0.14, 0.17, 0.24, 1)
			tabHistory:SetBackdropBorderColor(0.92, 0.72, 0.16, 1)
			tabHistory.label:SetTextColor(1, 0.82, 0.18)

			tabActive.active = false
			tabActive:SetBackdropColor(0.12, 0.15, 0.21, 0.8)
			tabActive:SetBackdropBorderColor(0.22, 0.26, 0.34, 0.9)
			tabActive.label:SetTextColor(0.62, 0.67, 0.75)
		end
	end

	tabActive:SetScript("OnClick", function()
		currentTab = "active"
		UpdateTabColors()
		EchoPulseTracker:RefreshUI()
	end)

	tabHistory:SetScript("OnClick", function()
		currentTab = "history"
		UpdateTabColors()
		EchoPulseTracker:RefreshUI()
	end)

	UpdateTabColors()

	-- Modern Search Box (aligned right next to tabs)
	local searchBox = CreateFrame("EditBox", nil, trackerFrame, BackdropTemplateMixin and "BackdropTemplate" or nil)
	searchBox:SetSize(200, 26)
	searchBox:SetPoint("RIGHT", trackerFrame, "RIGHT", -14, 0)
	searchBox:SetPoint("TOP", tabActive, "TOP", 0, -1)
	searchBox:SetAutoFocus(false)
	searchBox:SetFontObject("GameFontHighlightSmall")
	searchBox:SetTextInsets(8, 8, 0, 0)
	ApplyTrackerFlatBackdrop(searchBox, { 0.05, 0.06, 0.09, 1 }, { 0.22, 0.26, 0.34, 1 }, 1)
	searchBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	searchBox:SetScript("OnEditFocusGained", function(self)
		self:SetBackdropBorderColor(0.92, 0.72, 0.16, 1)
	end)
	searchBox:SetScript("OnEditFocusLost", function(self)
		self:SetBackdropBorderColor(0.22, 0.26, 0.34, 1)
	end)
	searchBox:SetScript("OnTextChanged", function(self)
		searchFilter = self:GetText()
		EchoPulseTracker:RefreshUI()
	end)

	local filterLabel = trackerFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	filterLabel:SetPoint("RIGHT", searchBox, "LEFT", -8, 0)
	filterLabel:SetTextColor(0.62, 0.67, 0.75)
	filterLabel:SetText(ECHOPULSE_TRACKER_FILTER_LABEL or "Filtrar:")

	-- Column Header Strip
	local colHeader = CreateFrame("Frame", nil, trackerFrame, BackdropTemplateMixin and "BackdropTemplate" or nil)
	colHeader:SetHeight(24)
	colHeader:SetPoint("TOPLEFT", tabActive, "BOTTOMLEFT", 0, -10)
	colHeader:SetPoint("RIGHT", trackerFrame, "RIGHT", -14, 0)
	ApplyTrackerFlatBackdrop(colHeader, { 0.08, 0.10, 0.14, 1 }, { 0.22, 0.26, 0.34, 1 }, 1)

	local hInfo = colHeader:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	hInfo:SetPoint("LEFT", 10, 0)
	hInfo:SetTextColor(1, 0.82, 0.18)
	hInfo:SetText("PJ  /  HERMANDAD  /  IDIOMA  /  ANUNCIO")

	local hTime = colHeader:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
	hTime:SetPoint("RIGHT", -24, 0)
	hTime:SetTextColor(1, 0.82, 0.18)
	hTime:SetText("TIEMPO")

	-- ScrollFrame container
	local scrollFrame = CreateFrame("ScrollFrame", "EchoPulseTrackerScrollFrame", trackerFrame, "UIPanelScrollFrameTemplate")
	scrollFrame:SetPoint("TOPLEFT", colHeader, "BOTTOMLEFT", 0, -6)
	scrollFrame:SetPoint("BOTTOMRIGHT", -28, 46)

	local scrollChild = CreateFrame("Frame", "EchoPulseTrackerScrollChild", scrollFrame)
	scrollChild:SetSize(580, 1)
	scrollChild:SetPoint("TOPLEFT")
	scrollFrame:SetScrollChild(scrollChild)
	trackerFrame.scrollChild = scrollChild

	-- Window Resizing configuration
	trackerFrame:SetResizable(true)
	if trackerFrame.SetResizeBounds then
		trackerFrame:SetResizeBounds(480, 320, 960, 740)
	else
		trackerFrame:SetMinResize(480, 320)
		trackerFrame:SetMaxResize(960, 740)
	end

	trackerFrame:SetScript("OnSizeChanged", function(self, width, height)
		scrollChild:SetWidth(math.max(400, width - 52))
		EchoPulseTracker:RefreshUI()
	end)

	-- Resize handle in bottom right corner
	local resizeButton = CreateFrame("Button", nil, trackerFrame)
	resizeButton:SetSize(16, 16)
	resizeButton:SetPoint("BOTTOMRIGHT", -3, 3)

	local normalTex = resizeButton:CreateTexture()
	normalTex:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	normalTex:SetAllPoints()
	resizeButton:SetNormalTexture(normalTex)

	local highlightTex = resizeButton:CreateTexture()
	highlightTex:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	highlightTex:SetAllPoints()
	resizeButton:SetHighlightTexture(highlightTex)

	resizeButton:SetScript("OnMouseDown", function() trackerFrame:StartSizing("BOTTOMRIGHT") end)
	resizeButton:SetScript("OnMouseUp", function()
		trackerFrame:StopMovingOrSizing()
		SavePosition()
		EchoPulseTracker:RefreshUI()
	end)

	-- Empty state label warning
	local emptyLabel = trackerFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	emptyLabel:SetPoint("CENTER", scrollFrame, "CENTER", 0, 0)
	emptyLabel:SetTextColor(0.55, 0.60, 0.68)
	trackerFrame.emptyLabel = emptyLabel

	-- Footer buttons
	local clearBtn = CreateTrackerFlatButton(trackerFrame, 108, 26, ECHOPULSE_TRACKER_CLEAN or "Limpiar")
	clearBtn:SetPoint("BOTTOMLEFT", 14, 12)
	clearBtn:SetScript("OnClick", function()
		if currentTab == "active" then
			EchoPulseTracker:ClearActive()
		else
			StaticPopup_Show("ECHOPULSE_CONFIRM_CLEAN_HISTORY")
		end
	end)

	local channelsBtn = CreateTrackerFlatButton(trackerFrame, 118, 26, ECHOPULSE_CHANNELS_BTN or "Canales")
	channelsBtn:SetPoint("LEFT", clearBtn, "RIGHT", 8, 0)
	channelsBtn:SetScript("OnClick", function()
		if EchoPulse_ShowMainWindow then
			EchoPulse_ShowMainWindow("channels")
		elseif EchoPulseTracker.ToggleChannelsWindow then
			EchoPulseTracker:ToggleChannelsWindow()
		end
	end)

	local configBtn = CreateTrackerFlatButton(trackerFrame, 128, 26, "Configuración")
	configBtn:SetPoint("LEFT", channelsBtn, "RIGHT", 8, 0)
	configBtn:SetScript("OnClick", function()
		if EchoPulse_ShowMainWindow then
			EchoPulse_ShowMainWindow("messages")
		end
	end)

	RestorePosition()
end

-- Global Channels Quick-Join Window
local channelsFrame
local channelRows = {}
local currentChannelsTab = "global" -- "global" or "joined"

function EchoPulseTracker:RefreshChannelsUI()
	if not channelsFrame or not channelsFrame:IsShown() then return end

	local joined = self:GetJoinedChannels()
	table.sort(joined, function(a, b) return (a.id or 0) < (b.id or 0) end)

	local joinedMap = {}
	for _, ch in ipairs(joined) do
		if ch.name then
			joinedMap[ch.name:lower()] = ch.id
		end
	end

	-- Update counter X / 10
	if channelsFrame.countText then
		local count = #joined
		local color = count >= 10 and "ffff3333" or (count >= 8 and "ffffcc00" or "ff00ff00")
		channelsFrame.countText:SetText(string.format("|c%s%d / 10|r", color, count))
	end

	-- Update tab highlights
	if channelsFrame.UpdateTabColors then
		channelsFrame.UpdateTabColors()
	end

	-- Hide previous rows
	for _, row in ipairs(channelRows) do
		row:Hide()
	end

	local yOffset = -64
	local rowCount = 0

	local function GetOrCreateRow(index)
		local row = channelRows[index]
		if not row then
			row = CreateFrame("Frame", nil, channelsFrame)
			row:SetSize(316, 26)

			row.nameText = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
			row.nameText:SetPoint("LEFT", 6, 0)
			row.nameText:SetWidth(160)
			row.nameText:SetJustifyH("LEFT")
			row.nameText:SetWordWrap(false)

			row.statusText = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
			row.statusText:SetPoint("LEFT", row.nameText, "RIGHT", 4, 0)
			row.statusText:SetWidth(70)
			row.statusText:SetJustifyH("CENTER")

			row.actionBtn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
			row.actionBtn:SetSize(68, 22)
			row.actionBtn:SetPoint("RIGHT", -4, 0)

			channelRows[index] = row
		end
		return row
	end

	if currentChannelsTab == "global" then
		if channelsFrame.emptyText then channelsFrame.emptyText:Hide() end
		for i, chName in ipairs(self.GLOBAL_CHANNEL_SUGGESTIONS) do
			local row = GetOrCreateRow(i)
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", channelsFrame, "TOPLEFT", 12, yOffset)
			row:Show()

			local channelId = joinedMap[chName:lower()]
			row.nameText:SetText("|cff00ffff" .. chName .. "|r")

			if channelId then
				row.statusText:SetText("|cff00ff00/" .. channelId .. " Unido|r")
				row.actionBtn:SetText(ECHOPULSE_CHANNELS_LEAVE or "Salir")
				row.actionBtn:SetScript("OnClick", function()
					EchoPulseTracker:LeaveChannel(chName)
					C_Timer.After(0.5, function() EchoPulseTracker:RefreshChannelsUI() end)
				end)
			else
				row.statusText:SetText("|cff888888" .. (ECHOPULSE_CHANNELS_NOT_JOINED or "No unido") .. "|r")
				row.actionBtn:SetText(ECHOPULSE_CHANNELS_JOIN or "Entrar")
				row.actionBtn:SetScript("OnClick", function()
					EchoPulseTracker:JoinChannel(chName)
					C_Timer.After(0.5, function() EchoPulseTracker:RefreshChannelsUI() end)
				end)
			end

			yOffset = yOffset - 28
			rowCount = rowCount + 1
		end
	else
		if #joined == 0 then
			if channelsFrame.emptyText then
				channelsFrame.emptyText:SetText(ECHOPULSE_CHANNELS_EMPTY or "No estás unido a ningún canal.")
				channelsFrame.emptyText:Show()
			end
			yOffset = yOffset - 28
		else
			if channelsFrame.emptyText then channelsFrame.emptyText:Hide() end
			for i, ch in ipairs(joined) do
				local row = GetOrCreateRow(i)
				row:ClearAllPoints()
				row:SetPoint("TOPLEFT", channelsFrame, "TOPLEFT", 12, yOffset)
				row:Show()

				local nameColor = ch.isGlobal and "|cff00ffff" or "|cffffffff"
				row.nameText:SetText(string.format("|cffffd700/%d|r %s%s|r", ch.id, nameColor, ch.name))

				local tag = ch.isGlobal and "|cff00ff00[GLOBAL]|r" or "|cffaaaaaa[ZONA]|r"
				row.statusText:SetText(tag)

				row.actionBtn:SetText(ECHOPULSE_CHANNELS_LEAVE or "Salir")
				local chName = ch.name
				row.actionBtn:SetScript("OnClick", function()
					EchoPulseTracker:LeaveChannel(chName)
					C_Timer.After(0.5, function() EchoPulseTracker:RefreshChannelsUI() end)
				end)

				yOffset = yOffset - 28
				rowCount = rowCount + 1
			end
		end
	end

	channelsFrame:SetHeight(math.max(160, math.abs(yOffset) + 46))
end

function EchoPulseTracker:CreateChannelsUI()
	if channelsFrame then return end

	channelsFrame = CreateFrame("Frame", "EchoPulseChannelsFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	channelsFrame:SetSize(340, 260)
	channelsFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	channelsFrame:SetFrameStrata("DIALOG")
	channelsFrame:SetToplevel(true)
	channelsFrame:SetClampedToScreen(true)
	channelsFrame:EnableMouse(true)
	channelsFrame:SetMovable(true)
	channelsFrame:RegisterForDrag("LeftButton")

	channelsFrame:SetBackdrop({
		bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
		edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
		tile = true, tileSize = 32, edgeSize = 16,
		insets = { left = 4, right = 4, top = 4, bottom = 4 }
	})
	channelsFrame:SetBackdropColor(0, 0, 0, 0.92)

	channelsFrame:SetScript("OnDragStart", function(self) self:StartMoving() end)
	channelsFrame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
	channelsFrame:SetScript("OnShow", function() EchoPulseTracker:RefreshChannelsUI() end)

	local title = channelsFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	title:SetPoint("TOPLEFT", 14, -14)
	title:SetText(ECHOPULSE_CHANNELS_TITLE or "Gestión de Canales")

	local countText = channelsFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	countText:SetPoint("TOPRIGHT", -34, -14)
	countText:SetText("0 / 10")
	channelsFrame.countText = countText

	local closeBtn = CreateFrame("Button", nil, channelsFrame, "UIPanelCloseButton")
	closeBtn:SetPoint("TOPRIGHT", -2, -2)
	closeBtn:SetScript("OnClick", function() channelsFrame:Hide() end)

	-- Tab 1: Suggested Global Channels
	local tabGlobal = CreateFrame("Button", nil, channelsFrame, "UIPanelButtonTemplate")
	tabGlobal:SetSize(110, 22)
	tabGlobal:SetPoint("TOPLEFT", 12, -36)
	tabGlobal:SetText(ECHOPULSE_CHANNELS_TAB_GLOBAL or "Globales")

	-- Tab 2: All Joined Channels
	local tabJoined = CreateFrame("Button", nil, channelsFrame, "UIPanelButtonTemplate")
	tabJoined:SetSize(110, 22)
	tabJoined:SetPoint("LEFT", tabGlobal, "RIGHT", 6, 0)
	tabJoined:SetText(ECHOPULSE_CHANNELS_TAB_JOINED or "Mis Canales")

	local function UpdateTabColors()
		local fsG = tabGlobal:GetFontString()
		local fsJ = tabJoined:GetFontString()
		if fsG and fsJ then
			if currentChannelsTab == "global" then
				fsG:SetTextColor(0, 1, 0)
				fsJ:SetTextColor(1, 0.82, 0)
			else
				fsG:SetTextColor(1, 0.82, 0)
				fsJ:SetTextColor(0, 1, 0)
			end
		end
	end
	channelsFrame.UpdateTabColors = UpdateTabColors

	tabGlobal:SetScript("OnClick", function()
		currentChannelsTab = "global"
		EchoPulseTracker:RefreshChannelsUI()
	end)

	tabJoined:SetScript("OnClick", function()
		currentChannelsTab = "joined"
		EchoPulseTracker:RefreshChannelsUI()
	end)

	local emptyText = channelsFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	emptyText:SetPoint("TOP", channelsFrame, "TOP", 0, -76)
	emptyText:SetTextColor(0.6, 0.6, 0.6)
	emptyText:Hide()
	channelsFrame.emptyText = emptyText

	local refreshBtn = CreateFrame("Button", nil, channelsFrame, "UIPanelButtonTemplate")
	refreshBtn:SetSize(100, 22)
	refreshBtn:SetPoint("BOTTOM", 0, 12)
	refreshBtn:SetText(ECHOPULSE_CHANNELS_REFRESH or "Actualizar")
	refreshBtn:SetScript("OnClick", function()
		EchoPulseTracker:RefreshChannelsUI()
	end)

	channelsFrame:Hide()
end

function EchoPulseTracker:ToggleChannelsWindow()
	if not channelsFrame then
		self:CreateChannelsUI()
	end
	if channelsFrame:IsShown() then
		channelsFrame:Hide()
	else
		channelsFrame:Show()
		self:RefreshChannelsUI()
	end
end

-- Create Minimap Button
function EchoPulseTracker:CreateMinimapButton()
	if EchoPulseMinimapButton then return end

	local btn = CreateFrame("Button", "EchoPulseMinimapButton", Minimap)
	btn:SetSize(31, 31)
	btn:SetFrameStrata("MEDIUM")
	btn:SetFixedFrameStrata(true)
	btn:SetFrameLevel(8)
	btn:SetFixedFrameLevel(true)
	btn:SetToplevel(true)
	btn:SetClampedToScreen(true)
	btn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

	-- 1. Background (grey backing)
	local background = btn:CreateTexture(nil, "BACKGROUND")
	background:SetSize(20, 20)
	background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
	background:SetPoint("TOPLEFT", btn, "TOPLEFT", 7, -5)

	-- 2. Icon (chat icon) in ARTWORK layer
	local icon = btn:CreateTexture(nil, "ARTWORK")
	icon:SetSize(17, 17)
	icon:SetTexture("interface/icons/ui_chat")
	icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 7, -6)
	btn.icon = icon

	-- 3. Border ring overlay
	local border = btn:CreateTexture(nil, "OVERLAY")
	border:SetSize(53, 53)
	border:SetPoint("TOPLEFT")
	border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

	-- Position calculation
	local function UpdatePosition()
		local angle = EP_characterConfig and EP_characterConfig.minimapAngle or 150
		local radius = 80
		local x = math.cos(math.rad(angle)) * radius
		local y = math.sin(math.rad(angle)) * radius
		btn:ClearAllPoints()
		btn:SetPoint("CENTER", Minimap, "CENTER", x, y)
	end

	-- Drag scripts
	btn:RegisterForDrag("LeftButton")
	btn:SetScript("OnDragStart", function(self)
		self:LockHighlight()
		self:SetScript("OnUpdate", function(self)
			local mx, my = GetCursorPosition()
			local scale = Minimap:GetEffectiveScale()
			local cx, cy = Minimap:GetCenter()
			local dx = (mx / scale) - cx
			local dy = (my / scale) - cy
			local angle = math.deg(math.atan2(dy, dx))
			if angle < 0 then angle = angle + 360 end
			if EP_characterConfig then
				EP_characterConfig.minimapAngle = angle
			end
			UpdatePosition()
		end)
	end)

	btn:SetScript("OnDragStop", function(self)
		self:SetScript("OnUpdate", nil)
		self:UnlockHighlight()
	end)

	-- Interaction scripts
	btn:SetScript("OnClick", function(self, button)
		if button == "LeftButton" then
			if IsShiftKeyDown() then
				-- Toggle window on History tab
				if not trackerFrame or not trackerFrame:IsShown() then
					currentTab = "history"
					EchoPulseTracker:ShowWindow()
				elseif currentTab == "history" then
					EchoPulseTracker:HideWindow()
				else
					currentTab = "history"
					EchoPulseTracker:RefreshUI()
				end
			else
				-- Toggle window on Active tab
				if not trackerFrame or not trackerFrame:IsShown() then
					currentTab = "active"
					EchoPulseTracker:ShowWindow()
				elseif currentTab == "active" then
					EchoPulseTracker:HideWindow()
				else
					currentTab = "active"
					EchoPulseTracker:RefreshUI()
				end
			end
		elseif button == "RightButton" then
			if EchoPulse_ToggleMainWindow then
				EchoPulse_ToggleMainWindow("messages")
			elseif EchoPulse_Category then
				Settings.OpenToCategory(EchoPulse_Category:GetID())
			else
				InterfaceOptionsFrame_OpenToCategory("EchoPulse")
			end
		end
	end)

	btn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:AddLine("EchoPulse", 1, 0.82, 0)
		GameTooltip:AddLine("|cff00ff00Clic Izquierdo:|r Abrir Activos", 0.9, 0.9, 0.9)
		GameTooltip:AddLine("|cff00ff00Shift + Clic Izq:|r Abrir Historial", 0.9, 0.9, 0.9)
		GameTooltip:AddLine("|cff00ff00Clic Derecho:|r Opciones del Addon", 0.9, 0.9, 0.9)
		GameTooltip:AddLine("|cff00ff00Arrastrar:|r Mover botón", 0.9, 0.9, 0.9)
		GameTooltip:Show()
	end)

	btn:SetScript("OnLeave", function(self)
		GameTooltip:Hide()
	end)

	btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")

	-- Initial display and visibility
	UpdatePosition()
	if EP_characterConfig and EP_characterConfig.showMinimapButton == false then
		btn:Hide()
	else
		btn:Show()
	end
end

-- Native WoW Static Popup Dialog for History Clearing Confirmation
StaticPopupDialogs["ECHOPULSE_CONFIRM_CLEAN_HISTORY"] = {
	text = ECHOPULSE_CONFIRM_CLEAN_HIST_TEXT or "¿Qué deseas limpiar del Historial de Hermandades?",
	button1 = ECHOPULSE_CONFIRM_CLEAN_NON_FAV or "Solo No Favoritos",
	button2 = ECHOPULSE_CONFIRM_CLEAN_ALL or "Limpiar Todo",
	button3 = ECHOPULSE_CONFIRM_CANCEL or "Cancelar",
	OnButton1 = function()
		EchoPulseTracker:ClearHistory(true)
	end,
	OnButton2 = function()
		EchoPulseTracker:ClearHistory(false)
	end,
	timeout = 0,
	whileDead = true,
	hideOnEscape = true,
	preferredIndex = 3,
}


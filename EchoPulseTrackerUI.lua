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

	-- Visual highlight background on hover
	row.bg = row:CreateTexture(nil, "BACKGROUND")
	row.bg:SetAllPoints()
	row.bg:SetColorTexture(1, 1, 1, 0.05)
	row.bg:Hide()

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
			GameTooltip:AddLine("|cff00ff00Clic Izquierdo:|r Susurrar |cff00ff00Clic Derecho:|r Descartar", 0.6, 0.6, 0.6)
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
				ChatFrame_OpenChat("/w " .. targetName .. " ", SELECTED_CHAT_FRAME)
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

-- Create the main User Interface frame
function EchoPulseTracker:CreateUI()
	if trackerFrame then return end

	-- Main Window Frame
	trackerFrame = CreateFrame("Frame", "EchoPulseTrackerFrame", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	trackerFrame:SetSize(480, 420)
	trackerFrame:SetFrameStrata("HIGH")
	trackerFrame:SetToplevel(true)
	trackerFrame:SetClampedToScreen(true)
	trackerFrame:EnableMouse(true)
	trackerFrame:SetMovable(true)
	trackerFrame:RegisterForDrag("LeftButton")

	-- Backdrop Settings
	trackerFrame:SetBackdrop({
		bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
		edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
		tile = true, tileSize = 32, edgeSize = 16,
		insets = { left = 4, right = 4, top = 4, bottom = 4 }
	})
	trackerFrame:SetBackdropColor(0, 0, 0, 0.85)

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



	-- Title text
	local title = trackerFrame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	title:SetPoint("TOPLEFT", 12, -12)
	title:SetText(ECHOPULSE_TRACKER_TITLE or "Rastreador de Reclutamiento")

	-- Close Button [X]
	local closeBtn = CreateFrame("Button", nil, trackerFrame, "UIPanelCloseButton")
	closeBtn:SetPoint("TOPRIGHT", -2, -2)
	closeBtn:SetScript("OnClick", function() trackerFrame:Hide() end)

	-- Tab 1: Active recruiters button
	local tabActive = CreateFrame("Button", nil, trackerFrame, "UIPanelButtonTemplate")
	tabActive:SetSize(100, 22)
	tabActive:SetPoint("TOPLEFT", 12, -32)
	tabActive:SetText(ECHOPULSE_TRACKER_TAB_ACTIVE or "Activos")
	
	-- Tab 2: Guild history button
	local tabHistory = CreateFrame("Button", nil, trackerFrame, "UIPanelButtonTemplate")
	tabHistory:SetSize(120, 22)
	tabHistory:SetPoint("LEFT", tabActive, "RIGHT", 5, 0)
	tabHistory:SetText(ECHOPULSE_TRACKER_TAB_HISTORY or "Historial Guilds")

	-- Refresh Tab highlight states
	local function UpdateTabColors()
		local fsActive = tabActive:GetFontString()
		local fsHistory = tabHistory:GetFontString()
		if fsActive and fsHistory then
			if currentTab == "active" then
				fsActive:SetTextColor(0, 1, 0) -- Green highlighted
				fsHistory:SetTextColor(1, 0.82, 0)
			else
				fsActive:SetTextColor(1, 0.82, 0)
				fsHistory:SetTextColor(0, 1, 0)
			end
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

	-- Search / Text filter bar
	local filterLabel = trackerFrame:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
	filterLabel:SetPoint("TOPLEFT", tabActive, "BOTTOMLEFT", 0, -10)
	filterLabel:SetText(ECHOPULSE_TRACKER_FILTER_LABEL or "Filtrar por texto:")

	local searchBox = CreateFrame("EditBox", nil, trackerFrame, "InputBoxTemplate")
	searchBox:SetSize(160, 18)
	searchBox:SetPoint("LEFT", filterLabel, "RIGHT", 8, 0)
	searchBox:SetAutoFocus(false)
	searchBox:SetScript("OnTextChanged", function(self)
		searchFilter = self:GetText()
		EchoPulseTracker:RefreshUI()
	end)

	-- ScrollFrame container
	local scrollFrame = CreateFrame("ScrollFrame", "EchoPulseTrackerScrollFrame", trackerFrame, "UIPanelScrollFrameTemplate")
	scrollFrame:SetPoint("TOPLEFT", filterLabel, "BOTTOMLEFT", 0, -10)
	scrollFrame:SetPoint("BOTTOMRIGHT", -28, 40)

	local scrollChild = CreateFrame("Frame", "EchoPulseTrackerScrollChild", scrollFrame)
	scrollChild:SetSize(420, 1)
	scrollChild:SetPoint("TOPLEFT")
	scrollFrame:SetScrollChild(scrollChild)
	trackerFrame.scrollChild = scrollChild

	-- Window Resizing configuration
	trackerFrame:SetResizable(true)
	if trackerFrame.SetResizeBounds then
		trackerFrame:SetResizeBounds(460, 300, 900, 700)
	else
		trackerFrame:SetMinResize(460, 300)
		trackerFrame:SetMaxResize(900, 700)
	end

	trackerFrame:SetScript("OnSizeChanged", function(self, width, height)
		scrollFrame:SetSize(width - 40, height - 100)
		scrollChild:SetWidth(width - 60)
		EchoPulseTracker:RefreshUI()
	end)

	-- Resize handle in bottom right corner
	local resizeButton = CreateFrame("Button", nil, trackerFrame)
	resizeButton:SetSize(16, 16)
	resizeButton:SetPoint("BOTTOMRIGHT", -4, 4)
	
	local normalTex = resizeButton:CreateTexture()
	normalTex:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	normalTex:SetAllPoints()
	resizeButton:SetNormalTexture(normalTex)
	
	local highlightTex = resizeButton:CreateTexture()
	highlightTex:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	highlightTex:SetAllPoints()
	resizeButton:SetHighlightTexture(highlightTex)
	
	resizeButton:SetScript("OnMouseDown", function(self, button)
		trackerFrame:StartSizing("BOTTOMRIGHT")
	end)
	
	resizeButton:SetScript("OnMouseUp", function(self, button)
		trackerFrame:StopMovingOrSizing()
		SavePosition()
		EchoPulseTracker:RefreshUI()
	end)

	-- Empty state label warning
	local emptyLabel = trackerFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
	emptyLabel:SetPoint("CENTER", scrollFrame, "CENTER", 0, 0)
	emptyLabel:SetTextColor(0.6, 0.6, 0.6)
	trackerFrame.emptyLabel = emptyLabel

	-- Clear Button (Active or History depending on tab)
	local clearBtn = CreateFrame("Button", nil, trackerFrame, "UIPanelButtonTemplate")
	clearBtn:SetSize(120, 22)
	clearBtn:SetPoint("BOTTOMLEFT", 12, 10)
	clearBtn:SetText(ECHOPULSE_TRACKER_CLEAN or "Limpiar")
	clearBtn:SetScript("OnClick", function()
		if currentTab == "active" then
			EchoPulseTracker:ClearActive()
		else
			StaticPopup_Show("ECHOPULSE_CONFIRM_CLEAN_HISTORY")
		end
	end)

	RestorePosition()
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
			if EchoPulse_Category then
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


--[[
	EchoPulse - Modern Standalone Configuration Window
	Author: Gemini / AI
]]

local GetAddOnMetadata = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata

local mainFrame
local activeTab = "messages" -- "messages", "tracker", "channels"
local channelsSubTab = "global" -- "global" or "joined"
local tabButtons = {}
local tabPanels = {}
local msgRows = {}
local chanRows = {}

-- Color Palette (Dark Slate + Gold Accent)
local COL_BG          = { 0.06, 0.07, 0.10, 0.96 }
local COL_HEADER      = { 0.09, 0.11, 0.15, 1.00 }
local COL_CARD        = { 0.10, 0.12, 0.17, 0.95 }
local COL_ROW         = { 0.12, 0.14, 0.20, 0.85 }
local COL_ROW_ALT     = { 0.10, 0.12, 0.17, 0.85 }
local COL_BORDER      = { 0.22, 0.26, 0.34, 1.00 }
local COL_BORDER_GOLD = { 0.92, 0.72, 0.16, 0.85 }
local COL_BTN         = { 0.15, 0.18, 0.25, 1.00 }
local COL_BTN_HOVER   = { 0.21, 0.26, 0.36, 1.00 }
local COL_GREEN       = { 0.18, 0.72, 0.38, 1.00 }
local COL_RED         = { 0.78, 0.24, 0.24, 1.00 }
local COL_GOLD        = { 1.00, 0.82, 0.18, 1.00 }
local COL_MUTED       = { 0.62, 0.67, 0.75, 1.00 }
local COL_CYAN        = { 0.35, 0.85, 0.98, 1.00 }

local function ApplyFlatBackdrop(frame, bgColor, borderColor, edgeSize)
	if not frame.SetBackdrop then return end
	frame:SetBackdrop({
		bgFile = "Interface\\Buttons\\WHITE8x8",
		edgeFile = "Interface\\Buttons\\WHITE8x8",
		edgeSize = edgeSize or 1,
		insets = { left = 0, right = 0, top = 0, bottom = 0 },
	})
	if bgColor then
		frame:SetBackdropColor(bgColor[1], bgColor[2], bgColor[3], bgColor[4] or 1)
	end
	if borderColor then
		frame:SetBackdropBorderColor(borderColor[1], borderColor[2], borderColor[3], borderColor[4] or 1)
	end
end

local function CreateFlatFrame(name, parent, bgColor, borderColor)
	local f = CreateFrame("Frame", name, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	ApplyFlatBackdrop(f, bgColor or COL_CARD, borderColor or COL_BORDER, 1)
	return f
end

local function CreateFlatButton(parent, width, height, text, bgColor, textColor)
	local btn = CreateFrame("Button", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	btn:SetSize(width, height)
	btn.baseBg = bgColor or COL_BTN
	ApplyFlatBackdrop(btn, btn.baseBg, COL_BORDER, 1)

	btn.label = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	btn.label:SetPoint("CENTER", 0, 0)
	btn.label:SetText(text or "")
	if textColor then
		btn.label:SetTextColor(textColor[1], textColor[2], textColor[3], 1)
	end

	btn:SetScript("OnEnter", function(self)
		if self.active then return end
		self:SetBackdropColor(
			math.min(1, self.baseBg[1] + 0.08),
			math.min(1, self.baseBg[2] + 0.08),
			math.min(1, self.baseBg[3] + 0.08),
			1
		)
		self:SetBackdropBorderColor(COL_BORDER_GOLD[1], COL_BORDER_GOLD[2], COL_BORDER_GOLD[3], 0.65)
	end)
	btn:SetScript("OnLeave", function(self)
		if self.active then return end
		self:SetBackdropColor(self.baseBg[1], self.baseBg[2], self.baseBg[3], self.baseBg[4] or 1)
		self:SetBackdropBorderColor(COL_BORDER[1], COL_BORDER[2], COL_BORDER[3], 1)
	end)

	function btn:SetLabelText(t, color)
		self.label:SetText(t or "")
		if color then
			self.label:SetTextColor(color[1], color[2], color[3], 1)
		end
	end

	function btn:SetBaseColor(c, border)
		self.baseBg = c
		self:SetBackdropColor(c[1], c[2], c[3], c[4] or 1)
		if border then
			self:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1)
		end
	end

	return btn
end

local function CreateFlatEditBox(parent, width, height)
	local box = CreateFrame("EditBox", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	box:SetSize(width, height)
	box:SetAutoFocus(false)
	box:SetFontObject("GameFontHighlightSmall")
	box:SetTextInsets(6, 6, 0, 0)
	ApplyFlatBackdrop(box, { 0.05, 0.06, 0.09, 1 }, COL_BORDER, 1)

	box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	box:SetScript("OnEditFocusGained", function(self)
		self:SetBackdropBorderColor(COL_BORDER_GOLD[1], COL_BORDER_GOLD[2], COL_BORDER_GOLD[3], 1)
	end)
	box:SetScript("OnEditFocusLost", function(self)
		self:SetBackdropBorderColor(COL_BORDER[1], COL_BORDER[2], COL_BORDER[3], 1)
	end)

	return box
end

local function CreateCheckRow(parent, labelText, tooltipText)
	local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	cb:SetSize(24, 24)

	cb.label = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	cb.label:SetPoint("LEFT", cb, "RIGHT", 4, 0)
	cb.label:SetText(labelText or "")
	cb.label:SetJustifyH("LEFT")

	if tooltipText then
		cb:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:SetText(tooltipText, nil, nil, nil, nil, true)
			GameTooltip:Show()
		end)
		cb:SetScript("OnLeave", function() GameTooltip:Hide() end)
	end

	return cb
end

local function SaveMainPos()
	if not mainFrame or not EP_characterConfig then return end
	local point, _, relativePoint, xOfs, yOfs = mainFrame:GetPoint()
	EP_characterConfig.mainWindowPos = {
		point = point,
		relativePoint = relativePoint,
		xOfs = xOfs,
		yOfs = yOfs,
	}
end

local function RestoreMainPos()
	if not mainFrame then return end
	mainFrame:ClearAllPoints()
	local pos = EP_characterConfig and EP_characterConfig.mainWindowPos
	if pos then
		mainFrame:SetPoint(pos.point or "CENTER", UIParent, pos.relativePoint or "CENTER", pos.xOfs or 0, pos.yOfs or 0)
	else
		mainFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
	end
end

local function UpdateStatusHeader()
	if not mainFrame then return end
	local active = EchoPulse_IsActive and EchoPulse_IsActive() or false
	if active then
		mainFrame.statusText:SetText("|cff2ecc71* ACTIVO|r")
		mainFrame.toggleBtn:SetBaseColor({ 0.45, 0.14, 0.14, 1 }, { 0.85, 0.28, 0.28, 1 })
		mainFrame.toggleBtn:SetLabelText("Detener", { 1, 0.92, 0.92 })
	else
		mainFrame.statusText:SetText("|cff8892a0DETENIDO|r")
		mainFrame.toggleBtn:SetBaseColor({ 0.11, 0.40, 0.22, 1 }, { 0.22, 0.78, 0.42, 1 })
		mainFrame.toggleBtn:SetLabelText("Activar", { 0.92, 1, 0.94 })
	end
end

local function UpdateTabStyles()
	for key, btn in pairs(tabButtons) do
		if key == activeTab then
			btn.active = true
			btn:SetBackdropColor(0.14, 0.17, 0.24, 1)
			btn:SetBackdropBorderColor(COL_BORDER_GOLD[1], COL_BORDER_GOLD[2], COL_BORDER_GOLD[3], 1)
			btn.label:SetTextColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 1)
		else
			btn.active = false
			btn:SetBackdropColor(COL_BTN[1], COL_BTN[2], COL_BTN[3], 0.7)
			btn:SetBackdropBorderColor(COL_BORDER[1], COL_BORDER[2], COL_BORDER[3], 0.8)
			btn.label:SetTextColor(COL_MUTED[1], COL_MUTED[2], COL_MUTED[3], 1)
		end
	end
	for key, pnl in pairs(tabPanels) do
		if key == activeTab then pnl:Show() else pnl:Hide() end
	end
end

-- ===========================================
-- Multi-Channel Picker Popup
-- ===========================================
local pickerFrame
local pickerRows = {}
local pickerEntry
local pickerOnSave

local function FormatChannelsSummary(entry)
	local list = EchoPulse_GetEntryChannels and EchoPulse_GetEntryChannels(entry) or {}
	if #list == 0 then
		return "|cff8892a0Elegir...|r", "Sin canales seleccionados"
	elseif #list == 1 then
		return "|cff59d9fa" .. list[1] .. "|r", list[1]
	else
		local short = string.format("|cff59d9fa%d canales|r", #list)
		return short, table.concat(list, ", ")
	end
end

local function OpenChannelPicker(entry, onSave)
	pickerEntry = entry
	pickerOnSave = onSave

	if not pickerFrame then
		pickerFrame = CreateFlatFrame("EchoPulseChannelPickerFrame", UIParent, COL_BG, COL_BORDER_GOLD)
		pickerFrame:SetSize(320, 380)
		pickerFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
		pickerFrame:SetFrameStrata("DIALOG")
		pickerFrame:SetToplevel(true)
		pickerFrame:SetClampedToScreen(true)
		pickerFrame:EnableMouse(true)
		pickerFrame:SetMovable(true)
		pickerFrame:RegisterForDrag("LeftButton")
		pickerFrame:SetScript("OnDragStart", function(self) self:StartMoving() end)
		pickerFrame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
		table.insert(UISpecialFrames, "EchoPulseChannelPickerFrame")

		local hdr = CreateFlatFrame(nil, pickerFrame, COL_HEADER, COL_BORDER)
		hdr:SetHeight(36)
		hdr:SetPoint("TOPLEFT", 0, 0)
		hdr:SetPoint("TOPRIGHT", 0, 0)

		local t = hdr:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		t:SetPoint("LEFT", 12, 0)
		t:SetText("|cffffd12eSeleccionar Canales|r")

		local closeB = CreateFlatButton(hdr, 24, 24, "×", { 0.22, 0.14, 0.16, 1 }, { 1, 0.85, 0.85 })
		closeB:SetPoint("RIGHT", -6, 0)
		closeB:SetScript("OnClick", function() pickerFrame:Hide() end)

		pickerFrame.scrollChild = CreateFrame("Frame", nil, pickerFrame)
		pickerFrame.scrollChild:SetPoint("TOPLEFT", hdr, "BOTTOMLEFT", 10, -8)
		pickerFrame.scrollChild:SetPoint("BOTTOMRIGHT", -10, 46)

		local allGlobBtn = CreateFlatButton(pickerFrame, 108, 26, "Todos Globales", COL_BTN, COL_CYAN)
		allGlobBtn:SetPoint("BOTTOMLEFT", 10, 12)
		pickerFrame.allGlobBtn = allGlobBtn

		local clearBtn = CreateFlatButton(pickerFrame, 76, 26, "Ninguno", COL_BTN, COL_MUTED)
		clearBtn:SetPoint("LEFT", allGlobBtn, "RIGHT", 6, 0)
		pickerFrame.clearBtn = clearBtn

		local doneBtn = CreateFlatButton(pickerFrame, 84, 26, "Listo", { 0.11, 0.40, 0.22, 1 }, { 0.92, 1, 0.94 })
		doneBtn:SetPoint("BOTTOMRIGHT", -10, 12)
		doneBtn:SetScript("OnClick", function() pickerFrame:Hide() end)
	end

	-- Build current selected map
	local selected = {}
	for _, ch in ipairs(EchoPulse_GetEntryChannels and EchoPulse_GetEntryChannels(entry) or {}) do
		selected[ch:lower()] = ch
	end

	local function Commit()
		local arr = {}
		for _, val in pairs(selected) do
			table.insert(arr, val)
		end
		table.sort(arr, function(a, b) return a:lower() < b:lower() end)
		pickerEntry.channels = arr
		pickerEntry.channel = table.concat(arr, ", ")
		if pickerOnSave then pickerOnSave() end
	end

	-- Build options list: basic + currently joined channels
	local options = {
		{ value = "say",   label = "Decir (say)",      badge = "BASE" },
		{ value = "yell",  label = "Gritar (yell)",    badge = "BASE" },
		{ value = "guild", label = "Hermandad (guild)", badge = "BASE" },
		{ value = "party", label = "Grupo (party)",    badge = "BASE" },
		{ value = "raid",  label = "Banda (raid)",     badge = "BASE" },
	}
	if EchoPulseTracker and EchoPulseTracker.GetJoinedChannels then
		local joined = EchoPulseTracker:GetJoinedChannels()
		table.sort(joined, function(a, b) return (a.id or 0) < (b.id or 0) end)
		for _, ch in ipairs(joined) do
			table.insert(options, {
				value = ch.name,
				label = string.format("/%d %s", ch.id, ch.name),
				badge = ch.isGlobal and "GLOBAL" or "ZONA",
				isGlobal = ch.isGlobal,
			})
		end
	end

	for _, r in ipairs(pickerRows) do r:Hide() end

	local y = 0
	for i, opt in ipairs(options) do
		local row = pickerRows[i]
		if not row then
			row = CreateFlatFrame(nil, pickerFrame.scrollChild, COL_ROW, COL_BORDER)
			row:SetHeight(24)

			row.cb = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
			row.cb:SetSize(20, 20)
			row.cb:SetPoint("LEFT", 4, 0)

			row.txt = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			row.txt:SetPoint("LEFT", row.cb, "RIGHT", 4, 0)
			row.txt:SetJustifyH("LEFT")

			row.badge = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			row.badge:SetPoint("RIGHT", -8, 0)

			pickerRows[i] = row
		end

		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", pickerFrame.scrollChild, "TOPLEFT", 0, y)
		row:SetPoint("TOPRIGHT", pickerFrame.scrollChild, "TOPRIGHT", 0, y)
		row:Show()

		local key = opt.value:lower()
		row.txt:SetText(opt.label)
		if opt.badge == "GLOBAL" then
			row.badge:SetText("|cff2ecc71[GLOBAL]|r")
		elseif opt.badge == "ZONA" then
			row.badge:SetText("|cff8892a0[ZONA]|r")
		else
			row.badge:SetText("|cffffd12e[BASE]|r")
		end

		row.cb:SetScript("OnClick", nil)
		row.cb:SetChecked(selected[key] ~= nil)
		row.cb:SetScript("OnClick", function(self)
			if self:GetChecked() then
				selected[key] = opt.value
			else
				selected[key] = nil
			end
			Commit()
		end)

		y = y - 26
	end

	pickerFrame:SetHeight(math.max(240, math.abs(y) + 98))

	pickerFrame.allGlobBtn:SetScript("OnClick", function()
		for _, opt in ipairs(options) do
			if opt.isGlobal then
				selected[opt.value:lower()] = opt.value
			end
		end
		Commit()
		OpenChannelPicker(entry, onSave)
	end)

	pickerFrame.clearBtn:SetScript("OnClick", function()
		selected = {}
		Commit()
		OpenChannelPicker(entry, onSave)
	end)

	pickerFrame:Show()
end

-- ===========================================
-- Tab 1: Messages
-- ===========================================
local function RefreshMessageRows()
	if not mainFrame or not mainFrame.msgContent then return end
	if not EP_characterConfig or not EP_characterConfig.entries then return end

	for _, r in pairs(msgRows) do r:Hide() end

	local content = mainFrame.msgContent
	local yOffset = 0
	for i, entry in ipairs(EP_characterConfig.entries) do
		local row = msgRows[i]
		if not row then
			row = CreateFlatFrame(nil, content, (i % 2 == 0) and COL_ROW_ALT or COL_ROW, COL_BORDER)
			row:SetHeight(38)

			row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
			row.check:SetSize(24, 24)
			row.check:SetPoint("LEFT", 8, 0)

			row.chanBtn = CreateFlatButton(row, 96, 24, "say", { 0.07, 0.10, 0.15, 1 }, COL_CYAN)
			row.chanBtn:SetPoint("LEFT", 38, 0)

			row.msg = CreateFlatEditBox(row, 330, 24)
			row.msg:SetPoint("LEFT", 142, 0)
			row.msg:SetPoint("RIGHT", -202, 0)

			row.charCount = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			row.charCount:SetPoint("LEFT", row.msg, "RIGHT", 6, 0)
			row.charCount:SetWidth(34)
			row.charCount:SetJustifyH("CENTER")

			row.cityCheck = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
			row.cityCheck:SetSize(22, 22)
			row.cityCheck:SetPoint("RIGHT", -122, 0)
			row.cityCheck:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:SetText(ECHOPULSE_TIP_CITY or "Solo en ciudad capital.", nil, nil, nil, nil, true)
				GameTooltip:Show()
			end)
			row.cityCheck:SetScript("OnLeave", function() GameTooltip:Hide() end)

			row.rate = CreateFlatEditBox(row, 46, 24)
			row.rate:SetPoint("RIGHT", -60, 0)
			row.rate:SetNumeric(true)
			row.rate:SetJustifyH("CENTER")

			row.del = CreateFlatButton(row, 42, 24, "×", { 0.36, 0.13, 0.13, 1 }, { 1, 0.85, 0.85 })
			row.del:SetPoint("RIGHT", -8, 0)

			msgRows[i] = row
		end

		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", content, "TOPLEFT", 0, yOffset)
		row:SetPoint("TOPRIGHT", content, "TOPRIGHT", 0, yOffset)
		row:Show()

		row.check:SetScript("OnClick", nil)
		row.check:SetChecked(entry.enabled)
		row.check:SetScript("OnClick", function(self) entry.enabled = self:GetChecked() end)

		local summary, fullList = FormatChannelsSummary(entry)
		row.chanBtn:SetLabelText(summary)
		row.chanBtn:SetScript("OnClick", function()
			OpenChannelPicker(entry, RefreshMessageRows)
		end)
		row.chanBtn:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine("Canales seleccionados:", 1, 0.82, 0)
			GameTooltip:AddLine(fullList, 0.9, 0.9, 0.9, true)
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine("|cff00ff00Clic para marcar múltiples canales|r", 0.6, 0.6, 0.6)
			GameTooltip:Show()
		end)
		row.chanBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

		local function UpdateCount(box)
			local rem = 255 - (box:GetNumLetters() or 0)
			row.charCount:SetText(tostring(rem))
			if rem < 0 then
				row.charCount:SetTextColor(1, 0.25, 0.25)
			elseif rem <= 20 then
				row.charCount:SetTextColor(1, 0.65, 0.2)
			else
				row.charCount:SetTextColor(COL_MUTED[1], COL_MUTED[2], COL_MUTED[3])
			end
		end

		row.msg:SetScript("OnTextChanged", nil)
		row.msg:SetText(entry.message or "")
		UpdateCount(row.msg)
		row.msg:SetScript("OnTextChanged", function(self, isUser)
			if isUser then entry.message = self:GetText() end
			UpdateCount(self)
		end)

		row.cityCheck:SetScript("OnClick", nil)
		row.cityCheck:SetChecked(entry.cityOnly)
		row.cityCheck:SetScript("OnClick", function(self) entry.cityOnly = self:GetChecked() end)

		row.rate:SetScript("OnTextChanged", nil)
		row.rate:SetText(tostring(entry.rate or 60))
		row.rate:SetScript("OnTextChanged", function(self, isUser)
			if isUser then
				local r = tonumber(self:GetText()) or 10
				if r < 10 then r = 10 end
				entry.rate = r
			end
		end)

		local idx = i
		row.del:SetScript("OnClick", function()
			table.remove(EP_characterConfig.entries, idx)
			RefreshMessageRows()
		end)

		yOffset = yOffset - 44
	end

	content:SetHeight(math.max(100, math.abs(yOffset) + 12))
end

local function BuildMessagesTab(parent)
	-- Column headers
	local header = CreateFlatFrame(nil, parent, { 0.08, 0.10, 0.14, 1 }, COL_BORDER)
	header:SetHeight(26)
	header:SetPoint("TOPLEFT", 0, 0)
	header:SetPoint("TOPRIGHT", 0, 0)

	local function ColText(text, rel, x, just, w)
		local fs = header:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
		fs:SetTextColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 1)
		fs:SetText(text)
		if w then fs:SetWidth(w) end
		if just then fs:SetJustifyH(just) end
		if rel == "LEFT" then
			fs:SetPoint("LEFT", x, 0)
		else
			fs:SetPoint("RIGHT", x, 0)
		end
		return fs
	end

	ColText("ON", "LEFT", 12, "LEFT")
	ColText(ECHOPULSE_COL_CHAN or "CANAL", "LEFT", 42, "LEFT")
	ColText(ECHOPULSE_COL_MSG or "MENSAJE", "LEFT", 136, "LEFT")
	ColText(ECHOPULSE_COL_CITY or "CIUDAD", "RIGHT", -114, "CENTER", 50)
	ColText(ECHOPULSE_COL_RATE or "FREQ (s)", "RIGHT", -56, "CENTER", 56)

	local scrollFrame = CreateFrame("ScrollFrame", "EchoPulseModernScrollFrame", parent, "UIPanelScrollFrameTemplate")
	scrollFrame:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -6)
	scrollFrame:SetPoint("BOTTOMRIGHT", -24, 44)

	local content = CreateFrame("Frame", "EchoPulseModernScrollContent", scrollFrame)
	content:SetSize(700, 120)
	content:SetPoint("TOPLEFT")
	scrollFrame:SetScrollChild(content)
	mainFrame.msgContent = content

	scrollFrame:SetScript("OnSizeChanged", function(self, w)
		if w and w > 0 then
			content:SetWidth(w - 4)
		end
	end)

	local addBtn = CreateFlatButton(parent, 150, 30, "+ " .. (ECHOPULSE_ADD or "Añadir Entrada"), { 0.12, 0.30, 0.45, 1 }, { 0.92, 0.97, 1 })
	addBtn:SetPoint("BOTTOMLEFT", 0, 2)
	addBtn:SetScript("OnClick", function()
		table.insert(EP_characterConfig.entries, {
			enabled = true,
			message = "Nuevo mensaje",
			channel = "say",
			rate = 60,
			cityOnly = false,
		})
		RefreshMessageRows()
	end)

	local hint = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	hint:SetPoint("LEFT", addBtn, "RIGHT", 14, 0)
	hint:SetTextColor(COL_MUTED[1], COL_MUTED[2], COL_MUTED[3], 1)
	hint:SetText("Límite de WoW: 255 caracteres por mensaje. Mínimo 10s entre envíos.")
end

-- ===========================================
-- Tab 2: Smart Rules & Tracker Settings
-- ===========================================
local function BuildTrackerTab(parent)
	-- Card 1: Smart Pauses & Humanization
	local card1 = CreateFlatFrame(nil, parent, COL_CARD, COL_BORDER)
	card1:SetHeight(148)
	card1:SetPoint("TOPLEFT", 0, 0)
	card1:SetPoint("TOPRIGHT", 0, 0)

	local c1Title = card1:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	c1Title:SetPoint("TOPLEFT", 16, -14)
	c1Title:SetTextColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 1)
	c1Title:SetText("Pausas Inteligentes y Humanización (Anti-Spam)")

	local combatCb = CreateCheckRow(card1, ECHOPULSE_OPT_COMBAT or "Pausar en Combate", ECHOPULSE_TIP_COMBAT)
	combatCb:SetPoint("TOPLEFT", 16, -44)
	combatCb:SetScript("OnClick", function(self) EP_characterConfig.smartPauseCombat = self:GetChecked() end)

	local instCb = CreateCheckRow(card1, ECHOPULSE_OPT_INSTANCE or "Pausar en Instancias", ECHOPULSE_TIP_INSTANCE)
	instCb:SetPoint("TOPLEFT", 360, -44)
	instCb:SetScript("OnClick", function(self) EP_characterConfig.smartPauseInstance = self:GetChecked() end)

	local afkCb = CreateCheckRow(card1, ECHOPULSE_OPT_AFK or "Pausar Ausente (AFK)", ECHOPULSE_TIP_AFK)
	afkCb:SetPoint("TOPLEFT", 16, -84)
	afkCb:SetScript("OnClick", function(self) EP_characterConfig.smartPauseAFK = self:GetChecked() end)

	local rngCb = CreateCheckRow(card1, ECHOPULSE_OPT_RNG or "Humanizar (RNG)", ECHOPULSE_TIP_RNG)
	rngCb:SetPoint("TOPLEFT", 360, -84)

	local rngVarLabel = card1:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	rngVarLabel:SetPoint("LEFT", rngCb.label, "RIGHT", 24, 0)
	rngVarLabel:SetTextColor(COL_MUTED[1], COL_MUTED[2], COL_MUTED[3], 1)
	rngVarLabel:SetText("Varianza (s):")

	local rngVarBox = CreateFlatEditBox(card1, 46, 24)
	rngVarBox:SetPoint("LEFT", rngVarLabel, "RIGHT", 8, 0)
	rngVarBox:SetNumeric(true)
	rngVarBox:SetMaxLetters(2)
	rngVarBox:SetJustifyH("CENTER")
	rngVarBox:SetScript("OnTextChanged", function(self, isUser)
		if isUser then
			local v = tonumber(self:GetText()) or 0
			if v > 60 then v = 60; self:SetText("60") end
			EP_characterConfig.smartRNGVariance = v
		end
	end)

	local function UpdateRNG()
		local on = rngCb:GetChecked()
		EP_characterConfig.smartRNG = on
		if on then
			rngVarBox:Enable(); rngVarBox:SetAlpha(1)
		else
			rngVarBox:Disable(); rngVarBox:SetAlpha(0.45)
		end
	end
	rngCb:SetScript("OnClick", UpdateRNG)

	-- Card 2: Recruitment Tracker Config
	local card2 = CreateFlatFrame(nil, parent, COL_CARD, COL_BORDER)
	card2:SetHeight(186)
	card2:SetPoint("TOPLEFT", card1, "BOTTOMLEFT", 0, -14)
	card2:SetPoint("TOPRIGHT", card1, "BOTTOMRIGHT", 0, -14)

	local c2Title = card2:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	c2Title:SetPoint("TOPLEFT", 16, -14)
	c2Title:SetTextColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 1)
	c2Title:SetText("Rastreador de Reclutamiento")

	local kwLabel = card2:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	kwLabel:SetPoint("TOPLEFT", 16, -46)
	kwLabel:SetTextColor(COL_MUTED[1], COL_MUTED[2], COL_MUTED[3], 1)
	kwLabel:SetText(ECHOPULSE_TRACKER_KEYWORDS or "Palabras Clave (separadas por comas):")

	local kwBox = CreateFlatEditBox(card2, 460, 26)
	kwBox:SetPoint("TOPLEFT", 16, -66)
	kwBox:SetScript("OnTextChanged", function(self, isUser)
		if isUser then EP_characterConfig.trackerKeywords = self:GetText() end
	end)

	local expLabel = card2:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	expLabel:SetPoint("TOPLEFT", 500, -46)
	expLabel:SetTextColor(COL_MUTED[1], COL_MUTED[2], COL_MUTED[3], 1)
	expLabel:SetText("Expiración (seg):")

	local expBox = CreateFlatEditBox(card2, 76, 26)
	expBox:SetPoint("TOPLEFT", 500, -66)
	expBox:SetNumeric(true)
	expBox:SetJustifyH("CENTER")
	expBox:SetScript("OnTextChanged", function(self, isUser)
		if isUser then EP_characterConfig.trackerTimeout = tonumber(self:GetText()) or 150 end
	end)

	local miniCb = CreateCheckRow(card2, ECHOPULSE_OPT_MINIMAP or "Mostrar Icono en Minimapa", ECHOPULSE_TIP_MINIMAP)
	miniCb:SetPoint("TOPLEFT", 16, -110)
	miniCb:SetScript("OnClick", function(self)
		local val = self:GetChecked()
		EP_characterConfig.showMinimapButton = val
		if EchoPulseMinimapButton then
			if val then EchoPulseMinimapButton:Show() else EchoPulseMinimapButton:Hide() end
		end
	end)

	local selfCb = CreateCheckRow(card2, ECHOPULSE_OPT_EXCLUDE_SELF or "Excluir mi Reclutamiento", ECHOPULSE_TIP_EXCLUDE_SELF)
	selfCb:SetPoint("TOPLEFT", 360, -110)
	selfCb:SetScript("OnClick", function(self)
		EP_characterConfig.trackerExcludeSelf = self:GetChecked()
	end)

	local openTrackerBtn = CreateFlatButton(card2, 220, 30, ECHOPULSE_TRACKER_BTN or "Abrir Ventana del Rastreador", { 0.14, 0.28, 0.42, 1 }, { 0.92, 0.97, 1 })
	openTrackerBtn:SetPoint("BOTTOMLEFT", 16, 14)
	openTrackerBtn:SetScript("OnClick", function()
		if EchoPulseTracker and EchoPulseTracker.ToggleWindow then
			EchoPulseTracker:ToggleWindow()
		end
	end)

	parent.refresh = function()
		if not EP_characterConfig then return end
		combatCb:SetChecked(EP_characterConfig.smartPauseCombat)
		instCb:SetChecked(EP_characterConfig.smartPauseInstance)
		afkCb:SetChecked(EP_characterConfig.smartPauseAFK)
		rngCb:SetChecked(EP_characterConfig.smartRNG)
		rngVarBox:SetText(tostring(EP_characterConfig.smartRNGVariance or 5))
		UpdateRNG()
		kwBox:SetText(EP_characterConfig.trackerKeywords or "recru, reclu, recrui, recluta")
		expBox:SetText(tostring(EP_characterConfig.trackerTimeout or 150))
		miniCb:SetChecked(EP_characterConfig.showMinimapButton ~= false)
		selfCb:SetChecked(EP_characterConfig.trackerExcludeSelf ~= false)
	end
end

-- ===========================================
-- Tab 3: Channel Manager
-- ===========================================
local function RefreshChannelsTab()
	if not mainFrame or not mainFrame.chanListFrame then return end
	if not EchoPulseTracker or not EchoPulseTracker.GetJoinedChannels then return end

	local joined = EchoPulseTracker:GetJoinedChannels()
	table.sort(joined, function(a, b) return (a.id or 0) < (b.id or 0) end)

	local joinedMap = {}
	for _, ch in ipairs(joined) do
		if ch.name then
			local low = ch.name:lower()
			joinedMap[low] = ch.id
			if low == "lookingforgroup" or low == "buscargrupo" then
				joinedMap["lookingforgroup"] = ch.id
				joinedMap["buscargrupo"] = ch.id
			end
		end
	end

	-- Update counter X / 10
	local count = #joined
	local cColor = count >= 10 and "ffff4444" or (count >= 8 and "ffffcc00" or "ff2ecc71")
	mainFrame.chanCountText:SetText(string.format("Capacidad de canales: |c%s%d / 10|r", cColor, count))

	-- Update subtab styles
	if channelsSubTab == "global" then
		mainFrame.subGlobalBtn:SetBaseColor({ 0.16, 0.24, 0.34, 1 }, COL_BORDER_GOLD)
		mainFrame.subGlobalBtn.label:SetTextColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 1)
		mainFrame.subJoinedBtn:SetBaseColor(COL_BTN, COL_BORDER)
		mainFrame.subJoinedBtn.label:SetTextColor(COL_MUTED[1], COL_MUTED[2], COL_MUTED[3], 1)
	else
		mainFrame.subJoinedBtn:SetBaseColor({ 0.16, 0.24, 0.34, 1 }, COL_BORDER_GOLD)
		mainFrame.subJoinedBtn.label:SetTextColor(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 1)
		mainFrame.subGlobalBtn:SetBaseColor(COL_BTN, COL_BORDER)
		mainFrame.subGlobalBtn.label:SetTextColor(COL_MUTED[1], COL_MUTED[2], COL_MUTED[3], 1)
	end

	for _, r in ipairs(chanRows) do r:Hide() end

	local listParent = mainFrame.chanListFrame
	local yOffset = 0

	local function GetRow(i)
		local row = chanRows[i]
		if not row then
			row = CreateFlatFrame(nil, listParent, (i % 2 == 0) and COL_ROW_ALT or COL_ROW, COL_BORDER)
			row:SetHeight(32)

			row.nameText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
			row.nameText:SetPoint("LEFT", 12, 0)
			row.nameText:SetWidth(260)
			row.nameText:SetJustifyH("LEFT")

			row.badgeText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
			row.badgeText:SetPoint("LEFT", 290, 0)
			row.badgeText:SetWidth(140)
			row.badgeText:SetJustifyH("CENTER")

			row.btn = CreateFlatButton(row, 84, 22, "Entrar", COL_BTN)
			row.btn:SetPoint("RIGHT", -10, 0)

			chanRows[i] = row
		end
		return row
	end

	if channelsSubTab == "global" then
		mainFrame.chanEmptyText:Hide()
		for i, chName in ipairs(EchoPulseTracker.GLOBAL_CHANNEL_SUGGESTIONS) do
			local row = GetRow(i)
			row:ClearAllPoints()
			row:SetPoint("TOPLEFT", listParent, "TOPLEFT", 0, yOffset)
			row:SetPoint("TOPRIGHT", listParent, "TOPRIGHT", 0, yOffset)
			row:Show()

			local chId = joinedMap[chName:lower()]
			row.nameText:SetText("|cff59d9fa" .. chName .. "|r")
			if chId then
				row.badgeText:SetText("|cff2ecc71/" .. chId .. "  UNIDO|r")
				row.btn:SetBaseColor({ 0.36, 0.13, 0.13, 1 }, { 0.72, 0.24, 0.24, 1 })
				row.btn:SetLabelText(ECHOPULSE_CHANNELS_LEAVE or "Salir", { 1, 0.9, 0.9 })
				row.btn:SetScript("OnClick", function()
					EchoPulseTracker:LeaveChannel(chName)
					C_Timer.After(0.5, RefreshChannelsTab)
				end)
			else
				row.badgeText:SetText("|cff8892a0No unido|r")
				row.btn:SetBaseColor({ 0.11, 0.36, 0.22, 1 }, { 0.22, 0.72, 0.42, 1 })
				row.btn:SetLabelText(ECHOPULSE_CHANNELS_JOIN or "Entrar", { 0.9, 1, 0.94 })
				row.btn:SetScript("OnClick", function()
					EchoPulseTracker:JoinChannel(chName)
					C_Timer.After(0.5, RefreshChannelsTab)
				end)
			end
			yOffset = yOffset - 36
		end
	else
		if #joined == 0 then
			mainFrame.chanEmptyText:Show()
		else
			mainFrame.chanEmptyText:Hide()
			for i, ch in ipairs(joined) do
				local row = GetRow(i)
				row:ClearAllPoints()
				row:SetPoint("TOPLEFT", listParent, "TOPLEFT", 0, yOffset)
				row:SetPoint("TOPRIGHT", listParent, "TOPRIGHT", 0, yOffset)
				row:Show()

				local nameColor = ch.isGlobal and "|cff59d9fa" or "|cffffffff"
				row.nameText:SetText(string.format("|cffffd12e/%d|r  %s%s|r", ch.id, nameColor, ch.name))
				row.badgeText:SetText(ch.isGlobal and "|cff2ecc71[GLOBAL]|r" or "|cff9aa3b2[ZONA]|r")

				row.btn:SetBaseColor({ 0.36, 0.13, 0.13, 1 }, { 0.72, 0.24, 0.24, 1 })
				row.btn:SetLabelText(ECHOPULSE_CHANNELS_LEAVE or "Salir", { 1, 0.9, 0.9 })
				local nameToLeave = ch.name
				row.btn:SetScript("OnClick", function()
					EchoPulseTracker:LeaveChannel(nameToLeave)
					C_Timer.After(0.5, RefreshChannelsTab)
				end)
				yOffset = yOffset - 36
			end
		end
	end
end

local function BuildChannelsTab(parent)
	local topBar = CreateFlatFrame(nil, parent, COL_CARD, COL_BORDER)
	topBar:SetHeight(42)
	topBar:SetPoint("TOPLEFT", 0, 0)
	topBar:SetPoint("TOPRIGHT", 0, 0)

	local subGlobal = CreateFlatButton(topBar, 140, 26, ECHOPULSE_CHANNELS_TAB_GLOBAL or "Globales", COL_BTN)
	subGlobal:SetPoint("LEFT", 10, 0)
	subGlobal:SetScript("OnClick", function()
		channelsSubTab = "global"
		RefreshChannelsTab()
	end)
	mainFrame.subGlobalBtn = subGlobal

	local subJoined = CreateFlatButton(topBar, 140, 26, ECHOPULSE_CHANNELS_TAB_JOINED or "Mis Canales", COL_BTN)
	subJoined:SetPoint("LEFT", subGlobal, "RIGHT", 8, 0)
	subJoined:SetScript("OnClick", function()
		channelsSubTab = "joined"
		RefreshChannelsTab()
	end)
	mainFrame.subJoinedBtn = subJoined

	local countText = topBar:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	countText:SetPoint("RIGHT", -110, 0)
	countText:SetText("0 / 10")
	mainFrame.chanCountText = countText

	local refreshBtn = CreateFlatButton(topBar, 88, 26, ECHOPULSE_CHANNELS_REFRESH or "Actualizar", COL_BTN)
	refreshBtn:SetPoint("RIGHT", -10, 0)
	refreshBtn:SetScript("OnClick", RefreshChannelsTab)

	local listFrame = CreateFrame("Frame", nil, parent)
	listFrame:SetPoint("TOPLEFT", topBar, "BOTTOMLEFT", 0, -10)
	listFrame:SetPoint("BOTTOMRIGHT", 0, 0)
	mainFrame.chanListFrame = listFrame

	local emptyText = listFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	emptyText:SetPoint("TOP", listFrame, "TOP", 0, -24)
	emptyText:SetTextColor(COL_MUTED[1], COL_MUTED[2], COL_MUTED[3], 1)
	emptyText:SetText(ECHOPULSE_CHANNELS_EMPTY or "No estás unido a ningún canal.")
	emptyText:Hide()
	mainFrame.chanEmptyText = emptyText

	parent.refresh = RefreshChannelsTab
end

-- ===========================================
-- Main Frame Creation & Public API
-- ===========================================
function EchoPulse_CreateModernConfigUI()
	if mainFrame then return end

	local version = GetAddOnMetadata and GetAddOnMetadata("EchoPulse", "Version") or "2.4.1"

	mainFrame = CreateFlatFrame("EchoPulseMainFrame", UIParent, COL_BG, COL_BORDER)
	mainFrame:SetSize(780, 520)
	mainFrame:SetFrameStrata("HIGH")
	mainFrame:SetToplevel(true)
	mainFrame:SetClampedToScreen(true)
	mainFrame:EnableMouse(true)
	mainFrame:SetMovable(true)
	mainFrame:RegisterForDrag("LeftButton")
	mainFrame:SetScript("OnDragStart", function(self) self:StartMoving() end)
	mainFrame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); SaveMainPos() end)

	-- Allow ESC to close
	table.insert(UISpecialFrames, "EchoPulseMainFrame")

	-- Header bar
	local header = CreateFlatFrame(nil, mainFrame, COL_HEADER, COL_BORDER)
	header:SetHeight(48)
	header:SetPoint("TOPLEFT", 0, 0)
	header:SetPoint("TOPRIGHT", 0, 0)

	local accentLine = header:CreateTexture(nil, "OVERLAY")
	accentLine:SetColorTexture(COL_GOLD[1], COL_GOLD[2], COL_GOLD[3], 0.9)
	accentLine:SetHeight(2)
	accentLine:SetPoint("BOTTOMLEFT", 0, 0)
	accentLine:SetPoint("BOTTOMRIGHT", 0, 0)

	local title = header:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	title:SetPoint("LEFT", 18, 0)
	title:SetText("|cffffd12eEchoPulse|r  |cff8892a0v" .. version .. "|r")

	local closeBtn = CreateFlatButton(header, 28, 28, "×", { 0.22, 0.14, 0.16, 1 }, { 1, 0.85, 0.85 })
	closeBtn:SetPoint("RIGHT", -12, 0)
	closeBtn:SetScript("OnClick", function() mainFrame:Hide() end)

	local toggleBtn = CreateFlatButton(header, 92, 28, "Activar", COL_GREEN)
	toggleBtn:SetPoint("RIGHT", closeBtn, "LEFT", -10, 0)
	toggleBtn:SetScript("OnClick", function()
		if EchoPulse_IsActive and EchoPulse_IsActive() then
			EchoPulse_Off()
		else
			EchoPulse_On()
		end
		UpdateStatusHeader()
	end)
	mainFrame.toggleBtn = toggleBtn

	local statusText = header:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	statusText:SetPoint("RIGHT", toggleBtn, "LEFT", -12, 0)
	mainFrame.statusText = statusText

	-- Tab Bar
	local tabBar = CreateFrame("Frame", nil, mainFrame)
	tabBar:SetHeight(32)
	tabBar:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 16, -12)
	tabBar:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", -16, -12)

	local defs = {
		{ key = "messages", label = "Mensajes" },
		{ key = "tracker",  label = "Reglas y Rastreador" },
		{ key = "channels", label = "Canales" },
	}
	local prevBtn
	for _, d in ipairs(defs) do
		local b = CreateFlatButton(tabBar, 160, 30, d.label, COL_BTN)
		if not prevBtn then
			b:SetPoint("LEFT", 0, 0)
		else
			b:SetPoint("LEFT", prevBtn, "RIGHT", 8, 0)
		end
		b:SetScript("OnClick", function()
			activeTab = d.key
			UpdateTabStyles()
			if d.key == "messages" then RefreshMessageRows()
			elseif d.key == "tracker" and tabPanels.tracker.refresh then tabPanels.tracker.refresh()
			elseif d.key == "channels" then RefreshChannelsTab() end
		end)
		tabButtons[d.key] = b
		prevBtn = b
	end

	-- Content area
	local contentArea = CreateFrame("Frame", nil, mainFrame)
	contentArea:SetPoint("TOPLEFT", tabBar, "BOTTOMLEFT", 0, -12)
	contentArea:SetPoint("BOTTOMRIGHT", -16, 16)

	for _, key in ipairs({ "messages", "tracker", "channels" }) do
		local pnl = CreateFrame("Frame", nil, contentArea)
		pnl:SetAllPoints()
		pnl:Hide()
		tabPanels[key] = pnl
	end

	BuildMessagesTab(tabPanels.messages)
	BuildTrackerTab(tabPanels.tracker)
	BuildChannelsTab(tabPanels.channels)

	mainFrame:SetScript("OnShow", function()
		UpdateStatusHeader()
		UpdateTabStyles()
		RefreshMessageRows()
		if tabPanels.tracker.refresh then tabPanels.tracker.refresh() end
		RefreshChannelsTab()
	end)

	mainFrame.refreshToggle = UpdateStatusHeader
	mainFrame.refreshMessages = RefreshMessageRows
	mainFrame.refreshChannels = RefreshChannelsTab

	RestoreMainPos()
	mainFrame:Hide()

	-- Lightweight stub in Blizzard Settings panel with launcher button
	local stub = CreateFrame("Frame", "EchoPulseOptionsPanel", UIParent)
	stub.name = "EchoPulse"

	local sTitle = stub:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
	sTitle:SetPoint("TOPLEFT", 20, -20)
	sTitle:SetText("|cffffd12eEchoPulse|r  v" .. version)

	local sDesc = stub:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	sDesc:SetPoint("TOPLEFT", sTitle, "BOTTOMLEFT", 0, -10)
	sDesc:SetText("EchoPulse ahora utiliza una ventana independiente con diseño moderno.")

	local openBtn = CreateFrame("Button", nil, stub, "UIPanelButtonTemplate")
	openBtn:SetSize(220, 32)
	openBtn:SetPoint("TOPLEFT", sDesc, "BOTTOMLEFT", 0, -18)
	openBtn:SetText("Abrir Ventana de EchoPulse")
	openBtn:SetScript("OnClick", function()
		EchoPulse_ShowMainWindow("messages")
	end)

	stub.refreshToggle = UpdateStatusHeader

	if Settings and Settings.RegisterAddOnCategory then
		local category = Settings.RegisterCanvasLayoutCategory(stub, stub.name)
		Settings.RegisterAddOnCategory(category)
		EchoPulse_Category = category
	else
		InterfaceOptions_AddCategory(stub)
	end
end

function EchoPulse_ShowMainWindow(tabKey)
	if not mainFrame then
		EchoPulse_CreateModernConfigUI()
	end
	if tabKey and tabPanels[tabKey] then
		activeTab = tabKey
	end
	mainFrame:Show()
	UpdateTabStyles()
	UpdateStatusHeader()
	if activeTab == "messages" then RefreshMessageRows()
	elseif activeTab == "tracker" and tabPanels.tracker.refresh then tabPanels.tracker.refresh()
	elseif activeTab == "channels" then RefreshChannelsTab() end
end

function EchoPulse_ToggleMainWindow(tabKey)
	if not mainFrame then
		EchoPulse_CreateModernConfigUI()
	end
	if mainFrame:IsShown() and (not tabKey or activeTab == tabKey) then
		mainFrame:Hide()
	else
		EchoPulse_ShowMainWindow(tabKey)
	end
end

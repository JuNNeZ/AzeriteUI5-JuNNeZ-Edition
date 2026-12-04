local Addon, ns = ...
local API = ns.API
local stockAssets = "Interface\\AddOns\\" .. Addon .. "\\Assets\\"
local nativeBackdrop = "UI-HUD-CoolDownManager-Bar-BG"
local artPath = stockAssets .. "PersonalResourceDisplay\\"

-- Also read by Tools/Build-PersonalResourceDisplayArt.py. The center tile
-- spans the native status bar and the end lips form its chamfered aperture.
local atlasSize, tileHeight = 512, 64
local aperture = { 56, 20, 456, 44 }
local lipColumns = { 8, 24 }
local railArt = {
	nameplate = { row = 0, left = 9, right = 9, top = 3, bottom = 3, lip = 5, fill = "nameplate-fill" },
	crystal = { row = 1, left = 9, right = 8, top = 5, bottom = 6, lip = 4, fill = "health-fill" },
	split = { row = 2, left = 5, right = 5, top = 3, bottom = 3, lip = 3, fill = "tracked-fill" },
	focus = { row = 3, left = 6, right = 6, top = 4, bottom = 4, lip = 4, fill = "health-fill" },
	power = { row = 4, left = 5, right = 5, top = 2, bottom = 2, lip = 3, fill = "power-fill" },
	crystalPower = { row = 5, left = 2, right = 2, top = 1, bottom = 1, lip = 2, fill = "power-fill" }
}

-- Blizzard owns the Edit Mode position, fill and prediction values in every skin.
local styles = {
	nameplate = { healthScale = .67, powerScale = .32, powerInset = 10, join = 2 },
	crystal = { powerScale = .31, powerInset = 13 },
	split = { healthScale = .70, powerScale = .70 },
	focus = { widthScale = .82, powerScale = .33, powerInset = 5, join = 2 }
}
local splitGap = 12
local ornamentCells = { wing = 0, crystal = 1, splitEnd = 2, splitCenter = 3, stud = 4, bridge = 5 }
local terminalSizes = {
	wing = { 24, 3, 3 },
	crystal = { 29, 8, 8 },
	splitEnd = { 12, 3, 3 }
}

local function HasRestriction(widget, method)
	if (not method) then return false end
	local ok, restricted = API.SafeCall("PersonalResourceDisplay.FrameRestriction", method, widget)
	return not ok or (issecretvalue and issecretvalue(restricted)) or restricted
end

local function CanPlace(inCombat, ...)
	for i = 1, select("#", ...) do
		local widget = select(i, ...)
		if (widget and (HasRestriction(widget, widget.IsAnchoringRestricted)
			or (inCombat and HasRestriction(widget, widget.IsProtected)))) then
			return false
		end
	end
	return true
end

local function SetRailTexture(texture, left, right, top, bottom)
	texture:SetTexture(artPath .. "rails.tga")
	texture:SetTexCoord(left / atlasSize, right / atlasSize, top / atlasSize, bottom / atlasSize)
	texture:SetTexelSnappingBias(0)
	texture:SetSnapToPixelGrid(false)
end

local function AddCasing(bar, rail)
	local left, top, right, bottom = unpack(aperture)
	local rowOffset = rail.row * tileHeight
	top, bottom = top + rowOffset, bottom + rowOffset
	local u = { left - 2*rail.left, left, right, right + 2*rail.right }
	local v = { top - 2*rail.top, top, bottom, bottom + 2*rail.bottom }
	local columns = {
		{ "LEFT", "LEFT", -rail.left, 0 },
		{ "LEFT", "RIGHT", 0, 0 },
		{ "RIGHT", "RIGHT", 0, rail.right }
	}
	local rows = {
		{ "TOP", "TOP", rail.top, 0 },
		{ "TOP", "BOTTOM", 0, 0 },
		{ "BOTTOM", "BOTTOM", 0, -rail.bottom }
	}
	for row, vertical in ipairs(rows) do
		for column, horizontal in ipairs(columns) do
			local piece = bar:CreateTexture(nil, "BACKGROUND", nil, -2)
			piece:SetPoint("TOPLEFT", bar, vertical[1] .. horizontal[1], horizontal[3], vertical[3])
			piece:SetPoint("BOTTOMRIGHT", bar, vertical[2] .. horizontal[2], horizontal[4], vertical[4])
			SetRailTexture(piece, u[column], u[column + 1], v[row], v[row + 1])
		end
	end
	-- These end plates sit above fill and prediction, and below bar text.
	for i, side in ipairs({ "LEFT", "RIGHT" }) do
		local lip = bar:CreateTexture(nil, "OVERLAY", nil, -1)
		lip:SetPoint("TOPLEFT", bar, "TOP" .. side, i == 2 and -rail.lip or 0, 0)
		lip:SetPoint("BOTTOMRIGHT", bar, "BOTTOM" .. side, i == 1 and rail.lip or 0, 0)
		local x = lipColumns[i]
		SetRailTexture(lip, x, x + 2*rail.lip, top, bottom)
	end
end

local function SkinBar(bar, rail, keepNativeFill)
	for _, region in ipairs({ bar:GetRegions() }) do
		if (region.GetAtlas and region:GetAtlas() == nativeBackdrop) then
			region:SetAlpha(0)
		end
	end

	AddCasing(bar, rail)
	-- Preserve the texture object used by Blizzard's absorb and cost anchors.
	if (not keepNativeFill) then
		local fill = bar:GetStatusBarTexture()
		fill:SetTexture(artPath .. rail.fill .. ".tga")
		fill:SetTexCoord(0, 1, 0, 1)
	end
end

local function MirrorPredictionAnchor(region)
	local point, anchor, edge, offset = region:GetPointByName("TOPLEFT")
	if (issecretvalue and (issecretvalue(point) or issecretvalue(anchor) or issecretvalue(edge) or issecretvalue(offset))) then
		-- Blizzard will show the region again on the next readable update.
		region:Hide()
		if (region.overlay) then region.overlay:Hide() end
		return
	end
	if (not anchor) then return end
	local side = edge == "TOPRIGHT" and "LEFT" or edge == "TOPLEFT" and "RIGHT"
	if (not side) then return end
	region:ClearAllPoints()
	region:SetPoint("TOPRIGHT", anchor, "TOP" .. side, -(offset or 0), 0)
	region:SetPoint("BOTTOMRIGHT", anchor, "BOTTOM" .. side, -(offset or 0), 0)
end

local function ReverseSplitHealth(frame, health)
	if (not health.SetReverseFill) then return end
	health:SetReverseFill(true)

	-- The native prediction code supplies the widths and relative anchors.
	-- Reflect the layout anchors only, without handling any unit amounts.
	local predictions = { health.myHealPrediction, health.otherHealPrediction,
		health.myHealAbsorb, health.myHealAbsorbLeftShadow, health.myHealAbsorbRightShadow, health.totalAbsorb }
	local function MirrorPredictions()
		local inCombat = InCombatLockdown()
		for _, region in pairs(predictions) do
			if (region.GetPointByName and CanPlace(inCombat, region)) then
				MirrorPredictionAnchor(region)
			end
		end
	end
	local function MirrorHealthEnds()
		local inCombat = InCombatLockdown()
		local absorb = health.overAbsorbGlow
		local healAbsorb = health.overHealAbsorbGlow
		local loss = frame.HealthBarsContainer.TempMaxHealthLoss
		if (absorb and CanPlace(inCombat, absorb)) then
			absorb:ClearAllPoints()
			absorb:SetPoint("TOPRIGHT", health, "TOPLEFT", 4, 1)
			absorb:SetPoint("BOTTOMRIGHT", health, "BOTTOMLEFT", 4, -1)
			absorb:SetTexCoord(1, 0, 0, 1)
		end
		if (healAbsorb and CanPlace(inCombat, healAbsorb)) then
			healAbsorb:ClearAllPoints()
			healAbsorb:SetPoint("TOPLEFT", health, "TOPRIGHT", -2, 1)
			healAbsorb:SetPoint("BOTTOMLEFT", health, "BOTTOMRIGHT", -2, -1)
			healAbsorb:SetTexCoord(1, 0, 0, 1)
		end
		if (loss and loss.SetFillStyle and Enum and Enum.StatusBarFillStyle and CanPlace(inCombat, loss)) then
			loss:SetFillStyle(Enum.StatusBarFillStyle.Standard)
		end
	end
	if (health.myHealAbsorbLeftShadow) then health.myHealAbsorbLeftShadow:SetTexCoord(1, 0, 0, 1) end
	if (health.myHealAbsorbRightShadow) then health.myHealAbsorbRightShadow:SetTexCoord(0, 1, 0, 1) end
	if (frame.UpdateHealthPrediction) then hooksecurefunc(frame, "UpdateHealthPrediction", MirrorPredictions) end
	if (frame.SetupHealthBar) then hooksecurefunc(frame, "SetupHealthBar", MirrorHealthEnds) end
	MirrorHealthEnds()
	MirrorPredictions()
end

local function Ornament(parent, art, width, height, mirror)
	local texture = parent:CreateTexture(nil, "OVERLAY", nil, 1)
	texture:SetTexture(artPath .. "ornaments.tga")
	texture:SetSize(width, height)
	local cell = ornamentCells[art]
	local left, right = (cell*64 + 1)/512, (cell*64 + 63)/512
	texture:SetTexCoord(mirror and right or left, mirror and left or right, 1/64, 63/64)
	texture:SetTexelSnappingBias(0)
	texture:SetSnapToPixelGrid(false)
	return texture
end

local function MountTerminal(texture, art, bar, side)
	local opposite = side == "LEFT" and "RIGHT" or "LEFT"
	local _, top, bottom = unpack(terminalSizes[art])
	texture:ClearAllPoints()
	texture:SetPoint("TOP" .. opposite, bar, "TOP" .. side, 0, top)
	texture:SetPoint("BOTTOM" .. opposite, bar, "BOTTOM" .. side, 0, -bottom)
end

local function AddTerminal(parent, art, bar, side, mirror)
	local texture = Ornament(parent, art, terminalSizes[art][1], 0, mirror)
	MountTerminal(texture, art, bar, side)
	return texture
end

local function AddOrnaments(frame, health, power, key)
	if (key == "nameplate") then
		AddTerminal(health, "wing", health, "LEFT")
		AddTerminal(health, "wing", health, "RIGHT", true)
	elseif (key == "crystal") then
		for _, point in ipairs({ "TOPLEFT", "TOP", "TOPRIGHT" }) do
			local offset = point == "TOPLEFT" and 33 or point == "TOPRIGHT" and -33 or 0
			Ornament(health, "stud", 9, 10):SetPoint("CENTER", health, point, offset, 5)
		end
		AddTerminal(health, "crystal", health, "RIGHT")
	elseif (key == "split") then
		local left = AddTerminal(frame, "splitEnd", health, "LEFT")
		local right = AddTerminal(frame, "splitEnd", power, "RIGHT", true)
		-- Let the clasp cover the two steel ends. Its width is exactly the
		-- gap between the native fills, so it never covers their apertures.
		local overlay = CreateFrame("Frame", nil, frame)
		overlay:SetAllPoints(frame)
		overlay:SetFrameLevel(math.max(health:GetFrameLevel(), power:GetFrameLevel()) + 1)
		local bridge = Ornament(overlay, "bridge", splitGap, 0)
		bridge:SetPoint("TOP", frame, "TOP", 0, railArt.split.top)
		bridge:SetDrawLayer("BACKGROUND")
		bridge:Hide()
		local divider = Ornament(overlay, "splitCenter", splitGap, 22)
		divider:Hide()
		return { bridge = bridge, divider = divider, left = left, right = right }
	end
end

local function AddLayout(events, frame, key, style, join)
	local health = frame.HealthBarsContainer
	local power = frame.PowerBar
	local alternate = frame.AlternatePowerBar
	local class = frame.ClassFrameContainer
	local nativeHealthHeight, nativePowerHeight

	local function Layout()
		local inCombat = InCombatLockdown()
		if (not CanPlace(inCombat, frame, health, power, alternate, class)) then
			if (inCombat) then events:RegisterEvent("PLAYER_REGEN_ENABLED") end
			return
		end
		local width = frame:GetWidth()
		local healthHeight, powerHeight = health:GetHeight(), power:GetHeight()
		local alternateShown, classShown = alternate:IsShown(), class:IsShown()
		if (issecretvalue and (issecretvalue(width) or issecretvalue(healthHeight) or issecretvalue(powerHeight)
			or issecretvalue(alternateShown) or issecretvalue(classShown))) then
			if (inCombat) then events:RegisterEvent("PLAYER_REGEN_ENABLED") end
			return
		end
		if (width <= 0 or healthHeight <= 0 or powerHeight <= 0) then return end
		local alternateHeight = alternateShown and alternate:GetHeight() or 0
		local classHeight = classShown and frame:HasClassInfo() and class:GetHeight() or nil
		local classOffset = class.yOffset or 0
		local padding = frame:GetBarPadding()
		if (issecretvalue and (issecretvalue(alternateHeight) or issecretvalue(classHeight)
			or issecretvalue(classOffset) or issecretvalue(padding))) then
			if (inCombat) then events:RegisterEvent("PLAYER_REGEN_ENABLED") end
			return
		end
		events:UnregisterEvent("PLAYER_REGEN_ENABLED")

		local showHealth, showPower = not frame.hideHealth, not frame.hidePower
		local both = showHealth and showPower
		local split = key == "split" and both and width > splitGap
		local barWidth = split and (width - splitGap) / 2 or width * (style.widthScale or 1)
		health:SetWidth(barWidth)
		power:SetWidth(both and style.powerInset and math.max(1, barWidth - 2 * style.powerInset) or barWidth)
		if (style.healthScale) then
			nativeHealthHeight = nativeHealthHeight or healthHeight
			local height = both and nativeHealthHeight * style.healthScale or nativeHealthHeight
			if (healthHeight ~= height) then health:SetHeight(height) end
			healthHeight = height
		end
		if (style.powerScale) then
			nativePowerHeight = nativePowerHeight or powerHeight
			local height = both and math.min(nativePowerHeight, math.max(4, nativePowerHeight * style.powerScale)) or nativePowerHeight
			if (powerHeight ~= height) then power:SetHeight(height) end
			powerHeight = height
		end
		health:ClearAllPoints()
		power:ClearAllPoints()
		local height = showHealth and healthHeight or 0
		local classBetween = key == "crystal" and both and classHeight
		if (split) then
			height = math.max(healthHeight, powerHeight)
			health:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -(height - healthHeight) / 2)
			power:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -(height - powerHeight) / 2)
		else
			health:SetPoint("TOP", frame)
			if (classBetween) then
				local offset = height + padding - classOffset
				class:ClearAllPoints()
				class:SetPoint("TOP", frame, "TOP", 0, -offset)
				height = offset + classHeight
			end
			local gap = math.max(0, padding - (style.join or 0))
			local offset = showPower and height > 0 and height + gap or 0
			power:SetPoint("TOP", frame, "TOP", 0, -offset)
			if (showPower) then height = offset + powerHeight end
		end
		if (join) then
			join.bridge:SetHeight(height + railArt.split.top + railArt.split.bottom)
			join.bridge:SetShown(split)
			join.divider:ClearAllPoints()
			join.divider:SetPoint("CENTER", frame, "TOP", 0, -height / 2)
			join.divider:SetShown(split)
			-- A single visible rail still has two brass ends.
			MountTerminal(join.left, "splitEnd", showHealth and health or power, "LEFT")
			MountTerminal(join.right, "splitEnd", showPower and power or health, "RIGHT")
			join.left:SetShown(showHealth or showPower)
			join.right:SetShown(showHealth or showPower)
		end

		if (alternateShown) then
			local offset = height > 0 and height + padding or 0
			alternate:ClearAllPoints()
			alternate:SetPoint("TOP", frame, "TOP", 0, -offset)
			height = offset + alternateHeight
		end
		if (classHeight and not classBetween) then
			local offset = (height > 0 and height + padding or 0) - classOffset
			class:ClearAllPoints()
			class:SetPoint("TOP", frame, "TOP", 0, -offset)
			height = offset + classHeight
		end
		frame:SetHeight(math.max(height, frame:GetMinimumFrameHeight()))
	end

	-- A spec or form change can run both native layout paths and show or hide
	-- additional bars. Reconcile once, after all of those updates finish.
	local queued
	local function QueueLayout()
		if (queued) then return end
		queued = true
		C_Timer.After(0, function()
			queued = nil
			Layout()
		end)
	end
	hooksecurefunc(frame, "UpdateBarWidth", QueueLayout)
	hooksecurefunc(frame, "UpdateFrameHeight", QueueLayout)
	if (style.healthScale and frame.SetHealthBarHeight) then
		hooksecurefunc(frame, "SetHealthBarHeight", function(_, height)
			nativeHealthHeight = height
		end)
	end
	if (style.powerScale and frame.SetPowerBarHeight) then
		hooksecurefunc(frame, "SetPowerBarHeight", function(_, height)
			nativePowerHeight = height
		end)
	end
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	QueueLayout()
	return QueueLayout
end

local function AddHealthPercent(events, health)
	local nativeText = {}
	for _, text in pairs({ health.TextString, health.LeftText, health.RightText }) do
		nativeText[text] = text:GetAlpha()
	end
	local percent = health:CreateFontString(nil, "OVERLAY")
	percent:SetPoint("CENTER", health)
	percent:SetFontObject(API.GetFont(14, true))
	local usingOverlay = false
	local function UpdatePercent()
		local ok, value = API.SafeCall("PersonalResourceDisplay.HealthPercent", UnitHealthPercent, "player", false, CurveConstants.ScaleTo100)
		-- A secret percent can be passed directly to the owned widget.
		local rendered = ok and API.SafeCall("PersonalResourceDisplay.PercentText", percent.SetFormattedText, percent, "%.0f%%", value)
		if (not rendered) then percent:SetText("") end
		if (usingOverlay ~= rendered) then
			usingOverlay = rendered
			for text, originalAlpha in pairs(nativeText) do
				text:SetAlpha(rendered and 0 or originalAlpha)
			end
		end
	end
	events:RegisterUnitEvent("UNIT_HEALTH", "player")
	events:RegisterUnitEvent("UNIT_MAXHEALTH", "player")
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	return UpdatePercent
end

local events = CreateFrame("Frame")
local function OnReady(self, event, addon)
	if (event == "ADDON_LOADED" and addon ~= "Blizzard_PersonalResourceDisplay") then return end
	if (event == "ADDON_LOADED" and not IsLoggedIn()) then return end
	local char = ns.db and ns.db.char
	local key = char and char.personalResourceSkin
	local style = styles[key]
	if (not style) then self:UnregisterAllEvents(); return end
	local frame = _G.PersonalResourceDisplayFrame
	local health = frame and frame.HealthBarsContainer and frame.HealthBarsContainer.healthBar
	local power = frame and frame.PowerBar
	if (not (health and power)) then return end
	local inCombat = InCombatLockdown()
	if (not CanPlace(inCombat, frame, health, power, frame.AlternatePowerBar)) then
		if (inCombat) then self:RegisterEvent("PLAYER_REGEN_ENABLED") end
		return
	end
	self:UnregisterAllEvents()
	local resourceRail = key == "split" and railArt.split or key == "crystal" and railArt.crystalPower or railArt.power
	SkinBar(health, railArt[key])
	SkinBar(power, resourceRail)
	if (key == "split") then ReverseSplitHealth(frame, health) end
	-- First-show setup caches the alternate bar's original atlas. Its class
	-- mixin can then vary the fill art as the resource or form changes.
	if (frame.AlternatePowerBar) then SkinBar(frame.AlternatePowerBar, resourceRail, true) end
	local join = AddOrnaments(frame, health, power, key)
	local layout, update
	if (frame.UpdateBarWidth and frame.UpdateFrameHeight and frame.AlternatePowerBar and frame.ClassFrameContainer) then
		layout = AddLayout(self, frame, key, style, join)
	end
	if (key == "focus" and UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100) then
		update = AddHealthPercent(self, health)
		update()
	end
	self:SetScript("OnEvent", function(self, event)
		if (update and event ~= "PLAYER_REGEN_ENABLED") then update() end
		if (layout and (event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_REGEN_ENABLED")) then
			layout()
		end
	end)
end
events:SetScript("OnEvent", OnReady)
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("ADDON_LOADED")

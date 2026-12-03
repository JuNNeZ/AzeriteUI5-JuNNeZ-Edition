local Addon, ns = ...
local API = ns.API
local stockAssets = "Interface\\AddOns\\" .. Addon .. "\\Assets\\"
local nativeBackdrop = "UI-HUD-CoolDownManager-Bar-BG"

-- Blizzard owns the Edit Mode position, fill and prediction values in every skin.
local styles = {
	nameplate = { art = "nameplate_backdrop", x = 5, y = 3 },
	miniature = { art = "cast_back_spiked", x = 8, y = 5, themed = true,
		crop = { 13/256, 238/256, 8/128, 108/128 } },
	focus = { art = "cast_back_outline", x = 3, y = 2,
		crop = { 28/256, 223/256, 35/128, 91/128 } }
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

local function SkinBar(bar, style, keepNativeFill)
	for _, region in ipairs({ bar:GetRegions() }) do
		if (region.GetAtlas and region:GetAtlas() == nativeBackdrop) then
			region:SetAlpha(0)
		end
	end

	local background = bar:CreateTexture(nil, "BACKGROUND", nil, -2)
	background:SetColorTexture(.025, .027, .03, .95)
	background:SetAllPoints(bar)

	local casing = bar:CreateTexture(nil, "BACKGROUND", nil, -1)
	casing:SetPoint("TOPLEFT", bar, "TOPLEFT", -style.x, style.y)
	casing:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", style.x, -style.y)
	casing:SetTexture(style.themed and API.GetMedia(style.art) or stockAssets .. style.art .. ".tga")
	if (style.crop) then casing:SetTexCoord(unpack(style.crop)) end
	-- Preserve the texture object used by Blizzard's absorb and cost anchors.
	if (not keepNativeFill) then
		bar:GetStatusBarTexture():SetTexture(stockAssets .. "cast_bar.tga")
	end
end

local function AddSplitLayout(events, frame)
	local health = frame.HealthBarsContainer
	local power = frame.PowerBar
	local alternate = frame.AlternatePowerBar
	local class = frame.ClassFrameContainer
	local gap = 6
	local divider = frame:CreateTexture(nil, "OVERLAY")
	divider:SetTexture(stockAssets .. "point_diamond.tga")
	divider:SetSize(8, 8)
	divider:Hide()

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
		if (width <= gap or healthHeight <= 0 or powerHeight <= 0) then return end
		local alternateHeight = alternateShown and alternate:GetHeight() or 0
		local classHeight = classShown and frame:HasClassInfo() and class:GetHeight() or nil
		if (issecretvalue and (issecretvalue(alternateHeight) or issecretvalue(classHeight))) then
			if (inCombat) then events:RegisterEvent("PLAYER_REGEN_ENABLED") end
			return
		end
		events:UnregisterEvent("PLAYER_REGEN_ENABLED")

		local showHealth, showPower = not frame.hideHealth, not frame.hidePower
		local split = showHealth and showPower
		local barWidth = split and (width - gap) / 2 or width
		health:SetWidth(barWidth)
		power:SetWidth(barWidth)
		health:ClearAllPoints()
		power:ClearAllPoints()
		health:SetPoint(split and "TOPLEFT" or "TOP", frame)
		power:SetPoint(split and "TOPRIGHT" or "TOP", frame)

		local height = math.max(showHealth and healthHeight or 0, showPower and powerHeight or 0)
		local padding = frame:GetBarPadding()
		divider:ClearAllPoints()
		divider:SetPoint("TOP", frame, "TOP", 0, -(height - 8) / 2)
		divider:SetShown(split)

		if (alternateShown) then
			local offset = height > 0 and height + padding or 0
			alternate:ClearAllPoints()
			alternate:SetPoint("TOP", frame, "TOP", 0, -offset)
			height = offset + alternateHeight
		end
		if (classHeight) then
			local offset = (height > 0 and height + padding or 0) - (class.yOffset or 0)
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
	events:RegisterEvent("PLAYER_ENTERING_WORLD")
	events:SetScript("OnEvent", function(self, event)
		if (event == "PLAYER_REGEN_ENABLED") then self:UnregisterEvent(event) end
		QueueLayout()
	end)
	QueueLayout()
end

local function AddHealthPercent(events, health)
	local nativeText = {}
	for _, text in pairs({ health.TextString, health.LeftText, health.RightText }) do
		nativeText[text] = text:GetAlpha()
	end
	local percent = health:CreateFontString(nil, "OVERLAY")
	percent:SetPoint("CENTER", health)
	percent:SetFontObject(API.GetFont(12, true))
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
	local style = key == "split" and styles.focus or styles[key]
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
	local resourceStyle = (key == "focus" or key == "split") and styles.focus or styles.nameplate
	SkinBar(health, style)
	SkinBar(power, resourceStyle)
	-- First-show setup caches the alternate bar's original atlas. Its class
	-- mixin can then vary the fill art as the resource or form changes.
	if (frame.AlternatePowerBar) then SkinBar(frame.AlternatePowerBar, resourceStyle, true) end
	if (key == "split" and frame.UpdateBarWidth and frame.UpdateFrameHeight and frame.AlternatePowerBar and frame.ClassFrameContainer) then
		AddSplitLayout(self, frame)
	elseif (key == "focus" and UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100) then
		local update = AddHealthPercent(self, health)
		self:SetScript("OnEvent", update)
		update()
	end
end
events:SetScript("OnEvent", OnReady)
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("ADDON_LOADED")

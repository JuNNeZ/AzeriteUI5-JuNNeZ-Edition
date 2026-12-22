-- Winter Veil follows the realm calendar (local clock as fallback), with a
-- per-character, per-season opt-out and a per-character "keep still" choice.
local _, ns = ...
local WinterVeil = ns:NewModule("WinterVeil", "LibMoreEvents-1.0")
ns.WinterVeil = WinterVeil

local Effects = ns.WinterVeilEffects
local frames = {}
local windows = setmetatable({}, { __mode = "k" })
local styles = {
	[ns.Prefix .. "Player"] = true,
	[ns.Prefix .. "PlayerAlternate"] = true,
	[ns.Prefix .. "PlayerParty"] = true
}

-- The event runs on realm time (API.GetCalendarDate in Core/API/Time.lua); a
-- player in another time zone would otherwise see it start and end hours off.
local Today = function()
	local api = ns.API
	if (api and api.GetCalendarDate) then return api.GetCalendarDate() end
	local now = date("*t")
	return now.year, now.month, now.day
end

WinterVeil.GetSeasonYear = function(self)
	local year, month, day = Today()
	if (month == 12 and day >= 16) then return year end
	if (month == 1 and day <= 2) then return year-1 end
end

WinterVeil.IsFeastDay = function(self)
	local _, month, day = Today()
	return month == 12 and day == 25
end

WinterVeil.IsHidden = function(self)
	local year = self:GetSeasonYear()
	local char = ns.db and ns.db.char
	return year ~= nil and char ~= nil and char.winterVeilHiddenYear == year
end

WinterVeil.IsVisible = function(self)
	return self:IsEnabled() and self:GetSeasonYear() ~= nil and not self:IsHidden()
end

-- The choice is stored at once; in combat the decorations follow when it
-- ends (PLAYER_REGEN_ENABLED refreshes).
WinterVeil.SetHidden = function(self, hidden)
	local year = self:GetSeasonYear()
	local char = ns.db and ns.db.char
	if (not char or not year) then return false end
	char.winterVeilHiddenYear = hidden and year or nil
	self:Refresh()
	return true
end

WinterVeil.IsStill = function(self)
	local char = ns.db and ns.db.char
	return char ~= nil and char.winterVeilStill == true
end

-- Keep the holly, lanterns, sigil and lights, without any motion.
WinterVeil.SetStill = function(self, still)
	local char = ns.db and ns.db.char
	if (not char) then return false end
	char.winterVeilStill = still and true or nil
	self:Refresh()
	return true
end

WinterVeil.IsAnimated = function(self)
	return self:IsVisible() and not self:IsStill()
end

local NewOverlay = function(anchor)
	local overlay = CreateFrame("Frame", nil, anchor)
	overlay:SetAllPoints(anchor)
	overlay:EnableMouse(false)
	return overlay
end

local UpdateSigil = function(power, visible, animate)
	if (not power) then return end
	local texture = power.WinterVeilSigil
	local width, height
	if (visible) then width, height = Effects.Size(power) end
	if (width) then
		local parent = power.Value and power.Value:GetParent() or power
		if (not texture) then
			texture = Effects.Sprite(parent, "frost-sigil", "OVERLAY", -7)
			texture:SetBlendMode("ADD")
			texture:SetVertexColor(.72, .89, 1)
			texture.Pulse = Effects.CreatePulse(texture)
			-- The middle of the pulse, for the still decorations.
			texture:SetAlpha(.29)
			power.WinterVeilSigil = texture
		end
		if (texture.Width ~= width or texture.Height ~= height) then
			texture.Width, texture.Height = width, height
			-- The painting fills the canvas since the thresholded export; this
			-- size and centre shift keep the approved on-screen sigil.
			local size = math.min(width, height)*.4635
			local y = height*.015 + size*.0104
			if (height >= width*.5) then y = y-20 end
			texture:SetSize(size, size)
			texture:ClearAllPoints()
			texture:SetPoint("CENTER", power, "CENTER", size*.0026, y)
		end
	end
	if (texture) then
		texture:SetShown(width ~= nil)
		texture.Pulse:SetEnabled(width ~= nil and animate)
	end
end

local UpdateGlobe = function(orb, visible)
	if (not orb) then return end
	local globe = orb.WinterVeilGlobe
	local width, height
	if (visible) then width, height = Effects.Size(orb) end
	if (width) then
		if (not globe) then globe = Effects.CreateGlobe(orb); orb.WinterVeilGlobe = globe end
		globe:Update(width, height)
	end
	if (globe) then
		globe.Frame:SetShown(width ~= nil)
		globe:SetEnabled(width ~= nil)
	end
end

-- The player frame's string lights blink bulb by bulb, each at its own pace (main player frame only;
-- Player.lua shows its lights only where the theme allows them).
local UpdateTwinkle = function(frame, animate)
	for _, entry in ipairs({ { frame.Power, "crystal" }, { frame.ManaOrb, "orb" } }) do
		local holder, key = entry[1], entry[2]
		local lights = holder and holder.WinterVeil
		local twinkle = holder and holder.WinterVeilTwinkle
		local show = animate and lights ~= nil and lights:IsShown() == true
		if (show and not twinkle) then
			twinkle = Effects.CreateTwinkle(lights, key)
			holder.WinterVeilTwinkle = twinkle
		end
		local width, height
		if (show) then width, height = Effects.Size(lights) end
		if (twinkle) then
			if (width) then twinkle:Place(width, height) end
			twinkle:SetShown(show and width ~= nil)
		end
	end
end

local FitTooltip = function(overlay, anchor)
	local tooltips = ns:GetModule("Tooltips", true)
	local left, top, right, bottom
	if (tooltips and tooltips.GetPaintedCorners) then
		left, top, right, bottom = tooltips:GetPaintedCorners(anchor)
	end
	left, top, right, bottom = left or -3, top or 3, right or 3, bottom or -3
	if (overlay.Left == left and overlay.Top == top and overlay.Right == right and overlay.Bottom == bottom) then return end
	overlay.Left, overlay.Top, overlay.Right, overlay.Bottom = left, top, right, bottom

	-- The mounting point is a solid brass pixel at (16.9,21.6) on the 128px
	-- holly texture. Reflect each corner outwards around that point.
	local size = Effects.TooltipHolly
	local x, y = size*16.9/128, size*21.6/128
	overlay.TopHolly:ClearAllPoints()
	overlay.TopHolly:SetPoint("TOPLEFT", anchor, "TOPLEFT", left-size+x, top+y)
	overlay.BottomHolly:ClearAllPoints()
	overlay.BottomHolly:SetPoint("TOPLEFT", anchor, "BOTTOMRIGHT", right-x, bottom+size-y)

	-- The loop is 1.85/64 down from the top of the lantern. Its painted
	-- half-width plus its sweep at 4 degrees is less than 10px.
	local lantern = Effects.TooltipLantern
	overlay.LanternTexture:ClearAllPoints()
	overlay.LanternTexture:SetPoint("TOP", anchor, "TOPLEFT", left-10, top-5+lantern*1.85/64)
end

WinterVeil.DecorateWindow = function(self, anchor, tooltip, embedded)
	if (InCombatLockdown() or not anchor or not anchor.CreateTexture) then return end
	if (anchor.IsForbidden and anchor:IsForbidden()) then return end
	if (issecretvalue and (issecretvalue(embedded) or issecretvalue(anchor.IsEmbedded))) then return end
	local overlay = windows[anchor]
	if (overlay and embedded ~= nil) then overlay.Embedded = embedded end
	local visible = self:IsVisible() and not embedded and not (overlay and overlay.Embedded) and not anchor.IsEmbedded
	if (visible and not overlay) then
		overlay = NewOverlay(anchor)
		local size = tooltip and Effects.TooltipHolly or Effects.WindowHolly
		local top = Effects.Sprite(overlay, "holly", "OVERLAY", 7)
		top:SetSize(size, size)
		local bottom = Effects.Sprite(overlay, "holly", "OVERLAY", 7)
		bottom:SetSize(size, size)
		if (tooltip) then
			top:SetTexCoord(1, 0, 0, 1)
			bottom:SetTexCoord(0, 1, 1, 0)
			overlay.TopHolly, overlay.BottomHolly = top, bottom
		else
			-- Same painted corner as the earlier 56px full-alpha export at (-3,3).
			top:SetPoint("TOPLEFT", anchor, "TOPLEFT", 2.8, -4.8)
			bottom:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", -2.8, 4.8)
			bottom:SetRotation(math.pi)
		end
		overlay.Lantern, overlay.LanternTexture = Effects.AddLantern(overlay, anchor, tooltip)
		if (not tooltip) then Effects.AddMenuFrost(overlay, anchor) end
		windows[anchor] = overlay
	end
	if (overlay) then
		if (visible and overlay.TopHolly) then FitTooltip(overlay, anchor) end
		overlay:SetFrameLevel(anchor:GetFrameLevel()+10)
		overlay:SetShown(visible)
		overlay.Lantern:SetEnabled(visible and not self:IsStill())
	end
end

WinterVeil.RefreshWindows = function(self)
	local kit = ns.OptionsKit
	local panel = kit and kit.Panel
	local visible = self:IsVisible()
	local animate = visible and not self:IsStill()
	if (visible and not self.optionsHeader and panel and panel.header and panel.logo and panel.frame) then
		self.optionsHeader = Effects.CreateOptionsHeader(panel.header, panel.logo, panel.frame)
		self.optionsSnow = Effects.CreateOptionsSnow(panel.frame)
	end
	if (self.optionsHeader) then
		self.optionsHeader:SetShown(visible, animate)
		self.optionsSnow:SetShown(visible, animate)
	end

	local seen = {}
	for _, name in ipairs({ "GameMenuFrame", ns.Prefix .. "FramePanel",
		"DropDownList1", "DropDownList2", "DropDownList3" }) do
		local anchor = _G[name]
		if (anchor) then self:DecorateWindow(anchor, false); seen[anchor] = true end
	end
	for _, name in ipairs({ "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2",
		"ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2", "FriendsTooltip", "QuickKeybindTooltip" }) do
		local anchor = _G[name]
		if (anchor) then self:DecorateWindow(anchor, true); seen[anchor] = true end
	end
	local host = ns.Seasons and ns.Seasons:GetMenuHost()
	if (host) then self:DecorateWindow(host, false); seen[host] = true end
	for anchor in pairs(windows) do
		if (not seen[anchor]) then self:DecorateWindow(anchor, true) end
	end
end

-- Retail's Blizzard_Menu dropdowns, through our own host frame (Core/Seasons.lua).
WinterVeil.DecorateMenuHost = function(self, host)
	self:DecorateWindow(host, false)
end

WinterVeil.SetupHooks = function(self)
	if (not self.backdropHook and type(SharedTooltip_SetBackdropStyle) == "function") then
		self.backdropHook = true
		hooksecurefunc("SharedTooltip_SetBackdropStyle", function(tooltip, _, embedded)
			if (issecretvalue and issecretvalue(embedded)) then return end
			self:DecorateWindow(tooltip, true, embedded and true or false)
		end)
	end
	local kit = ns.OptionsKit
	for _, name in ipairs({ "Panel", "FramePanel" }) do
		local panel = kit and kit[name]
		if (panel and type(panel.Open) == "function" and not self["hooked" .. name]) then
			self["hooked" .. name] = true
			hooksecurefunc(panel, "Open", function()
				if (not InCombatLockdown()) then self:RefreshWindows() end
			end)
		end
	end
end

WinterVeil.Refresh = function(self)
	if (InCombatLockdown()) then return false end
	local visible = self:IsVisible()
	local animate = visible and not self:IsStill()
	for frame in pairs(frames) do
		if (frame.UpdateWinterVeil) then frame:UpdateWinterVeil(visible) end
		UpdateSigil(frame.Power, visible, animate)
		-- The snow globe and the minimap are all motion; still means none.
		UpdateGlobe(frame.ManaOrb, animate)
		UpdateTwinkle(frame, animate)
	end
	local minimap = ns:GetModule("Minimap", true)
	local anchor = minimap and minimap:IsEnabled() and minimap.frame
	local width, height
	if (animate and anchor) then width, height = Effects.Size(anchor) end
	if (width and not self.minimapOverlay) then
		local overlay = NewOverlay(anchor)
		overlay:SetFrameLevel(anchor:GetFrameLevel()+10)
		self.minimapOverlay = overlay
		self.minimapEffects = Effects.CreateMinimap(anchor, overlay)
	end
	if (self.minimapOverlay) then
		local show = width ~= nil
		if (show) then self.minimapEffects:Update(width, height) end
		self.minimapOverlay:SetShown(show)
		self.minimapEffects:SetEnabled(show)
	end
	if (visible) then self:SetupHooks() end
	if (visible or self.optionsHeader or next(windows)) then self:RefreshWindows() end
	return true
end

WinterVeil.OnEnable = function(self)
	self:RegisterEvent("PLAYER_ENTERING_WORLD", "Refresh")
	self:RegisterEvent("PLAYER_REGEN_ENABLED", "Refresh")
	self:RegisterEvent("ADDON_LOADED", "Refresh")
	-- The shared seasonal clock (Core/Seasons.lua).
	if (ns.Seasons) then ns.Seasons:Register(self) end
	self:Refresh()
end

WinterVeil.OnDisable = function(self)
	if (ns.Seasons) then ns.Seasons:Unregister(self) end
	self:Refresh()
end

ns.oUF:RegisterInitCallback(function(frame)
	if (styles[frame.style] and not frame.isNamePlate) then
		frames[frame] = true
		if (WinterVeil:IsVisible()) then WinterVeil:Refresh() end
	end
end)

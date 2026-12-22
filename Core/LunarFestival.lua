local addon, ns = ...
local Lunar = ns:NewModule("LunarFestival", "LibMoreEvents-1.0")
ns.LunarFestival = Lunar

local art = "Interface\\AddOns\\" .. addon .. "\\Assets\\LunarFestival\\"
local players = setmetatable({}, { __mode = "k" })
local windows = setmetatable({}, { __mode = "k" })
local follower
local styles = {
	[ns.Prefix .. "Player"] = true,
	[ns.Prefix .. "PlayerAlternate"] = true,
	[ns.Prefix .. "PlayerParty"] = true
}

local function Secret(value)
	return issecretvalue and issecretvalue(value)
end

local function Number(value)
	return not Secret(value) and type(value) == "number"
end

-- The realm-time windows on Wowhead (event 327), with Forever corroborated
-- by its client Holidays table. Unlisted years stay dormant.
function Lunar:GetSeasonYear()
	local year, month, day, hour, minute = ns.API.GetCalendarDate(true)
	if (year ~= 2027 or month ~= 2 or not Number(day) or not Number(hour) or not Number(minute)) then return end
	local startDay, endDay = 5, 19
	if (ns.IsForever) then startDay, endDay = 2, 16 end
	local now = day * 1440 + hour * 60 + minute
	if (now >= startDay * 1440 + 600 and now < endDay * 1440 + 600) then return year end
end

function Lunar:IsHidden()
	local year, char = self:GetSeasonYear(), ns.db and ns.db.char
	return year ~= nil and char ~= nil and char.lunarFestivalHiddenYear == year
end

function Lunar:IsStill()
	local char = ns.db and ns.db.char
	return char ~= nil and char.lunarFestivalStill == true
end

function Lunar:SetHidden(hidden)
	local year, char = self:GetSeasonYear(), ns.db and ns.db.char
	if (not year or not char) then return end
	char.lunarFestivalHiddenYear = hidden and year or nil
	self:Refresh()
end

function Lunar:SetStill(still)
	local char = ns.db and ns.db.char
	if (not char) then return end
	char.lunarFestivalStill = still and true or nil
	self:Refresh()
end

local function Texture(parent, name, layer, sublevel)
	local texture = parent:CreateTexture(nil, layer or "OVERLAY", nil, sublevel or 1)
	texture:SetTexture(art .. name .. ".tga")
	return texture
end

local colors = { "lantern-red", "lantern-amber", "lantern", "lantern-red", "lantern-amber" }
local twoPi = 2 * math.pi
local optionsPanelName = ns.Prefix .. "OptionsPanel"
local smallWindows = { "DropDownList1", "DropDownList2", "DropDownList3", "GameTooltip",
	"ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefShoppingTooltip1",
	"ItemRefShoppingTooltip2", "FriendsTooltip", "QuickKeybindTooltip" }

local function Place(texture, parent, x, y, width, height)
	texture:ClearAllPoints()
	texture:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
	texture:SetSize(width, height)
end

local function BuildChain(parent, count)
	local chain = { brass = Texture(parent, "brass-chain"), lights = {} }
	for index = 1, count do
		local lamp = Texture(parent, colors[index], nil, 2)
		local glow = Texture(parent, "lantern-glow", nil, 3)
		glow:SetAlpha(.44)
		chain.lights[index] = { lamp, glow }
	end
	return chain
end

local function PlaceChain(chain, parent, x, y, width, sag, size)
	local w, h = width * 256 / 232, sag * 64 / 19
	Place(chain.brass, parent, x - w * 12 / 256, y - h * 8 / 64, w, h)
	for index, pair in ipairs(chain.lights) do
		local t = index / (#chain.lights + 1)
		local s = size * (index % 2 == 0 and .9 or 1)
		local left, top = x + width * t - s / 2, y + 4 * sag * t * (1 - t) - s * 12 / 128
		Place(pair[1], parent, left, top, s, s)
		Place(pair[2], parent, left, top, s, s)
	end
end

-- Position an addon-owned sibling using public geometry. Blizzard windows,
-- their scripts and their child lists are untouched.
local function Follow(anchor, record, animate, phase)
	local panel = record.panel
	if (record.suppressed or (Secret(record.embedded) or record.embedded) or Secret(anchor.IsEmbedded) or anchor.IsEmbedded
		or (anchor.IsForbidden and anchor:IsForbidden())) then
		if (panel) then panel:Hide() end
		return
	end
	local shown = anchor:IsVisible()
	if (Secret(shown) or not shown) then
		if (panel) then panel:Hide() end
		return
	end
	local x, y, w, h = anchor:GetRect()
	local strata, level = anchor:GetFrameStrata(), anchor:GetFrameLevel()
	local scale, uiScale = anchor:GetEffectiveScale(), UIParent:GetEffectiveScale()
	local alpha = anchor:GetEffectiveAlpha()
	if (not Number(x) or not Number(y) or not Number(w) or not Number(h) or w <= 0 or h <= 0
		or Secret(strata) or type(strata) ~= "string" or not Number(level)
		or not Number(scale) or not Number(uiScale) or uiScale <= 0 or not Number(alpha) or alpha <= 0) then
		if (panel) then panel:Hide() end
		return
	end
	if (not panel) then
		if (InCombatLockdown()) then return end
		panel = CreateFrame("Frame", nil, UIParent)
		panel:EnableMouse(false)
		record.panel = panel
		if (record.kind ~= "minimap") then
			record.top = Texture(panel, "silk-corner")
			record.bottom = Texture(panel, "silk-corner")
			record.bottom:SetTexCoord(1, 0, 1, 0)
		end
		if (record.kind == "options" or record.kind == "game" or record.kind == "minimap") then
			record.chain = BuildChain(panel, record.kind == "options" and 5 or 3)
		end
	end
	local ratio = scale / uiScale
	w, h = w * ratio, h * ratio
	if (record.x ~= x or record.y ~= y or record.w ~= w or record.h ~= h or record.ratio ~= ratio) then
		record.x, record.y, record.w, record.h, record.ratio = x, y, w, h, ratio
		panel:ClearAllPoints()
		panel:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x * ratio, y * ratio)
		panel:SetSize(w, h)
		if (record.top) then
			local s = math.min((record.kind == "small" and 24 or 33) * ratio, h * .62, w * .3)
			Place(record.top, panel, -2 * ratio, -2 * ratio, s, s)
			Place(record.bottom, panel, w - s + 2 * ratio, h - s + 2 * ratio, s, s)
		end
		if (record.chain) then
			if (record.kind == "minimap") then
				PlaceChain(record.chain, panel, w * .17, h * .86, w * .66, h * .1, math.min(28 * ratio, w * .22))
			elseif (record.kind == "options") then
				PlaceChain(record.chain, panel, w * .42, 0, w * .54, 13 * ratio, 37 * ratio)
			else
				PlaceChain(record.chain, panel, w * .54, 0, w * .43, 7 * ratio, 27 * ratio)
			end
		end
	end
	if (record.strata ~= strata or record.level ~= level) then
		record.strata, record.level = strata, level
		panel:SetFrameStrata(strata)
		panel:SetFrameLevel(level + 2)
	end
	if (record.alpha ~= alpha) then
		record.alpha = alpha
		panel:SetAlpha(alpha)
	end
	panel:Show()
	if (record.chain) then
		for index, pair in ipairs(record.chain.lights) do
			local alpha = animate and record.kind ~= "game" and .44 + .4 * math.cos(phase + index * 1.31) or .44
			pair[2]:SetAlpha(alpha)
		end
	end
end

local function Track(anchor, kind, embedded)
	if (not anchor or not anchor.GetRect) then return end
	local record = windows[anchor]
	if (not record) then
		record = { kind = kind }
		windows[anchor] = record
	end
	if (embedded ~= nil) then record.embedded = embedded end
end

-- Case rectangles match the approved complete assemblies. Compact mounts keep
-- alternative casings and wide power strips clear of their values.
local function UpdateResource(texture, resource, theme, orb, visible)
	local case = resource and resource.Case
	local anchor = case or resource
	if (not visible or not anchor) then
		if (texture) then texture:Hide() end
		return texture
	end
	local width, height = anchor:GetWidth(), anchor:GetHeight()
	if (not Number(width) or not Number(height) or width <= 0 or height <= 0) then
		if (texture) then texture:Hide() end
		return texture
	end
	local parent = case and case:GetParent() or resource
	texture = texture or Texture(parent, "lantern", "ARTWORK", 7)
	local fitted = case and (theme == "hunter" or theme == "azerite")
		and (orb and height / width > .8 or not orb and height / width > .35)
	if (fitted) then
		local name = theme .. (orb and "-orb" or "-crystal")
		texture:SetTexture(art .. name .. ".tga")
		local sx, sy = width / (orb and 188 or 198), height / (orb and 188 or 98)
		Place(texture, case, (orb and -26 or 8) * sx, (orb and 66 or -29) * sy, 256 * sx, 128 * sy)
	else
		texture:SetTexture(art .. "lantern.tga")
		local size = math.min(23, width * .15)
		Place(texture, anchor, width * .72 - size / 2, height - size * .48, size, size)
	end
	local shown = not case or case:IsShown()
	texture:SetShown(not Secret(shown) and shown == true)
	return texture
end

local function UpdateLegacy(record, power, visible)
	local width = visible and power and power:GetWidth()
	if (not Number(width) or width <= 0) then
		if (record) then record.panel:Hide() end
		return record
	end
	if (not record) then
		local panel = CreateFrame("Frame", nil, power)
		panel:EnableMouse(false)
		panel:SetPoint("TOPLEFT", power, "BOTTOMLEFT", 0, 0)
		panel:SetSize(1, 1)
		record = { panel = panel, chain = BuildChain(panel, 5) }
	end
	if (record.width ~= width) then
		record.width = width
		PlaceChain(record.chain, record.panel, 0, 2, width, 8, math.min(25, width / 10))
	end
	record.panel:Show()
	return record
end

local function DiscoverWindows()
	local kit = ns.OptionsKit
	local panel = kit and kit.Panel
	Track(panel and panel.frame, "options")
	Track(_G[optionsPanelName], "options")
	Track(_G.GameMenuFrame, "game")
	local minimap = ns:GetModule("Minimap", true)
	local map = minimap and minimap:IsEnabled() and minimap.frame
	Track(map, "minimap")
	for anchor, record in pairs(windows) do
		if (record.kind == "minimap") then record.suppressed = anchor ~= map end
	end
	for _, name in ipairs(smallWindows) do
		Track(_G[name], "small")
	end
	Track(ns.Seasons:GetMenuHost(), "small")
end

function Lunar:DecorateMenuHost(host)
	if (follower and follower:IsShown()) then Track(host, "small") end
end

local function UpdateWindows(self, elapsed)
	self.elapsed = (self.elapsed or 0) + elapsed
	if (self.elapsed < .05) then return end
	local delta = self.elapsed
	self.elapsed = 0
	self.discovery = (self.discovery or 0) + delta
	if (self.discovery >= .25) then
		self.discovery = 0
		DiscoverWindows()
	end
	local animate = not Lunar:IsStill()
	local phase = animate and GetTime() * twoPi / 8
	for anchor, record in pairs(windows) do Follow(anchor, record, animate, phase) end
end

local function CreateFollower()
	local frame = CreateFrame("Frame")
	frame:SetScript("OnUpdate", UpdateWindows)
	frame:SetScript("OnEvent", function(self)
		self:UnregisterEvent("PLAYER_REGEN_ENABLED")
		Lunar:Refresh()
	end)
	return frame
end

function Lunar:Refresh()
	local year = self:IsEnabled() and self:GetSeasonYear() or nil
	local visible = year ~= nil and not self:IsHidden()
	if (visible and not follower and not InCombatLockdown()) then follower = CreateFollower() end
	if (follower) then
		follower:SetShown(visible)
		if (visible) then
			DiscoverWindows()
			UpdateWindows(follower, .05)
		else
			for _, record in pairs(windows) do
				if (record.panel) then record.panel:Hide() end
			end
		end
	end
	if (InCombatLockdown()) then
		if (follower) then follower:RegisterEvent("PLAYER_REGEN_ENABLED") end
		return
	end
	local theme = ns.ThemeEffects and ns.ThemeEffects:GetTheme() or "azerite"
	for frame, textures in pairs(players) do
		textures.crystal = UpdateResource(textures.crystal, frame.Power, theme, false, visible and theme ~= "legacy")
		textures.orb = UpdateResource(textures.orb, frame.ManaOrb, theme, true, visible and theme ~= "legacy")
		textures.strip = UpdateLegacy(textures.strip, frame.Power, visible and theme == "legacy")
	end
	if (self.displayedYear ~= year) then
		self.displayedYear = year
		local panel = ns.OptionsKit and ns.OptionsKit.Panel
		if (panel and panel.RefreshValues) then panel:RefreshValues() end
	end
	if (visible and not self.tooltipHook and type(SharedTooltip_SetBackdropStyle) == "function") then
		self.tooltipHook = true
		hooksecurefunc("SharedTooltip_SetBackdropStyle", function(tooltip, _, embedded)
			if (follower:IsShown()) then Track(tooltip, "small", Secret(embedded) or embedded == true) end
		end)
	end
end

function Lunar:OnEnable()
	self:RegisterEvent("PLAYER_ENTERING_WORLD", "Refresh")
	self:RegisterEvent("PLAYER_REGEN_ENABLED", "Refresh")
	self:RegisterEvent("ADDON_LOADED", "Refresh")
	ns.Seasons:Register(self)
	self:Refresh()
end

function Lunar:OnDisable()
	ns.Seasons:Unregister(self)
	self:Refresh()
end

ns.oUF:RegisterInitCallback(function(frame)
	if (styles[frame.style] and not frame.isNamePlate) then
		players[frame] = {}
		if (Lunar:IsEnabled() and Lunar:GetSeasonYear()) then Lunar:Refresh() end
	end
end)

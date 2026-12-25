-- Love is in the Air: rose vines on the crystal and the orb, a rose crown and a petal
-- shower on the minimap, garlands and letters on the windows, and the older hearts for
-- combat and target. The art and its placing are the approved previews
-- (Tools/Render-LoveFestivalOrganicPreview.py). While the Lunar Festival is also up, its
-- silk and lanterns keep the upper edge of the windows and Love takes the lower.
local addon, ns = ...
local Love = ns:NewModule("LoveFestival", "LibMoreEvents-1.0")
ns.LoveFestival = Love

local assets = "Interface\\AddOns\\" .. addon .. "\\Assets\\"
local art = assets .. "LoveFestival\\"
local units = setmetatable({}, { __mode = "k" })
local windows = setmetatable({}, { __mode = "k" })
local follower
-- true: has a crystal and an orb to decorate. false: only hearts.
local styles = {
	[ns.Prefix .. "Player"] = true,
	[ns.Prefix .. "PlayerAlternate"] = true,
	[ns.Prefix .. "PlayerParty"] = true,
	[ns.Prefix .. "Target"] = false
}

local function Secret(value)
	return issecretvalue and issecretvalue(value)
end

local function Number(value)
	return not Secret(value) and type(value) == "number"
end

-- Realm time, from each client's own Holidays table (events 423 and 335, read
-- 2026-12-25). Forever has the same five days every year; Retail lists its years one by one.
function Love:GetSeasonYear()
	local year, month, day, hour, minute = ns.API.GetCalendarDate(true)
	if (not Number(year) or not Number(month) or not Number(day) or not Number(hour) or not Number(minute)) then return end
	if (month ~= 2) then return end
	local now = day * 1440 + hour * 60 + minute
	if (ns.IsForever) then
		if (now >= 11 * 1440 + 360 and now < 16 * 1440 + 360) then return year end
	elseif (year == 2027 and now >= 8 * 1440 + 600 and now < 22 * 1440 + 600) then
		return year
	end
end

function Love:IsHidden()
	local year, char = self:GetSeasonYear(), ns.db and ns.db.char
	return year ~= nil and char ~= nil and char.loveFestivalHiddenYear == year
end

function Love:IsVisible()
	return self:IsEnabled() and self:GetSeasonYear() ~= nil and not self:IsHidden()
end

-- The hearts are older than the rest and came every February. In a year Retail's dates
-- are not known for, they still do.
function Love:HasHearts()
	if (not self:IsEnabled()) then return false end
	local year = ns.API.GetCalendarDate()
	if (ns.IsForever or year == 2027) then return self:IsVisible() end
	return ns.API.IsLoveFestival() and true or false
end

function Love:IsStill()
	local char = ns.db and ns.db.char
	return char ~= nil and char.loveFestivalStill == true
end

function Love:SetHidden(hidden)
	local year, char = self:GetSeasonYear(), ns.db and ns.db.char
	if (not year or not char) then return end
	char.loveFestivalHiddenYear = hidden and year or nil
	self:Refresh()
end

function Love:SetStill(still)
	local char = ns.db and ns.db.char
	if (not char) then return end
	char.loveFestivalStill = still and true or nil
	self:Refresh()
end

local function HasLunar()
	local lunar = ns.LunarFestival
	return lunar ~= nil and lunar:IsEnabled() and lunar:GetSeasonYear() ~= nil and not lunar:IsHidden()
end

local function Texture(parent, name, layer, sublevel)
	local texture = parent:CreateTexture(nil, layer or "OVERLAY", nil, sublevel or 1)
	texture:SetTexture(art .. name .. ".tga")
	return texture
end

local function Place(texture, parent, x, y, width, height)
	texture:ClearAllPoints()
	texture:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
	texture:SetSize(width, height or width)
end

local function Mirror(texture)
	texture:SetTexCoord(1, 0, 0, 1)
	return texture
end

-- The petal shower
---------------------------------------------------------------------
-- As the snow on the same minimap: a shower that ends, then a pause. Measures are
-- fractions of the map, so a map of any size shows the same shower.
local PETALS, SHOWER = 12, 9.6
local PAUSE_LOW, PAUSE_HIGH = 75, 130
local LANES = { -47, 19, -12, 39, -33, 5, 47, -21, 28, -41, 12, 34 }

local function BuildPetals(record, panel)
	local mask = panel:CreateMaskTexture()
	mask:SetAllPoints(panel)
	mask:SetTexture(assets .. "minimap-mask-opaque.tga", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	record.petals = {}
	for index = 1, PETALS do
		local petal = Texture(panel, "rose-petal", "ARTWORK", 0)
		petal:AddMaskTexture(mask)
		petal:SetAlpha(0)
		record.petals[index] = petal
	end
end

local function StopShower(record)
	if (not record.shower) then return end
	record.shower = nil
	for _, petal in ipairs(record.petals) do petal:SetAlpha(0) end
end

local function UpdateShower(record, panel, animate, now)
	if (not animate) then
		record.next = nil
		return StopShower(record)
	end
	if (not record.shower) then
		record.next = record.next or now + 2
		if (now < record.next) then return end
		record.shower = now
	end
	local time = now - record.shower
	if (time >= SHOWER) then
		record.next = now + math.random(PAUSE_LOW, PAUSE_HIGH)
		return StopShower(record)
	end
	local unit = record.w / 116
	for index, petal in ipairs(record.petals) do
		local i = index - 1
		local age, duration = time - i * .27, 4.5 + (i % 5) * .52
		if (age <= 0 or age >= duration) then
			petal:SetAlpha(0)
		else
			local progress = age / duration
			local x = LANES[index] + (i % 3 == 0 and -1 or 1) * (8 + i % 4) * progress + (3 + i % 5) * math.sin(math.pi * progress)
			local size = (11 + (i * 7) % 8) * unit
			petal:SetSize(size, size)
			petal:SetPoint("CENTER", panel, "CENTER", x * unit, (70 - 140 * progress) * record.h / 116)
			petal:SetRotation(math.rad((i % 2 * 2 - 1) * 112 * progress))
			petal:SetAlpha((.64 + .11 * (i % 3)) * math.min(1, age / .45, (duration - age) / .64))
		end
	end
end

-- Windows
---------------------------------------------------------------------
local optionsPanelName = ns.Prefix .. "OptionsPanel"
local smallWindows = { "DropDownList1", "DropDownList2", "DropDownList3", "GameTooltip",
	"ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefShoppingTooltip1",
	"ItemRefShoppingTooltip2", "FriendsTooltip", "QuickKeybindTooltip" }

local function Build(record, panel)
	if (record.kind == "minimap") then
		record.crown = Texture(panel, "minimap-crown")
		return BuildPetals(record, panel)
	end
	record.top = Texture(panel, "floral-corner")
	record.bottom = Texture(panel, "floral-corner")
	record.bottom:SetTexCoord(1, 0, 1, 0)
	if (record.kind == "small") then return end
	record.garland = Texture(panel, "rose-garland", nil, 2)
	record.letter = Texture(panel, "sealed-letter", nil, 3)
	if (record.kind == "options") then
		record.letter2 = Mirror(Texture(panel, "sealed-letter", nil, 3))
		record.seal = Texture(panel, "wax-seal", nil, 4)
	end
end

local function Arrange(record, panel, w, h, r, lunar)
	if (record.kind == "minimap") then
		return Place(record.crown, panel, -22 / 116 * w, -30 / 116 * h, 160 / 116 * w, 160 / 116 * h)
	end
	-- The corners belong to the Lunar silk while both are up.
	record.top:SetShown(not lunar)
	record.bottom:SetShown(not lunar)
	local first = record.kind == "options" and 48 or record.kind == "game" and 43 or 28
	local size = math.min(first * r, h * .62, w * .3)
	Place(record.top, panel, -5 * r, -5 * r, size)
	if (record.kind == "options") then size = math.min(58 * r, h * .62, w * .3) end
	Place(record.bottom, panel, w - size + 5 * r, h - size + 5 * r, size)
	if (record.kind == "options") then
		record.seal:SetShown(not lunar)
		if (lunar) then
			-- Hung on the lower edge, just below the footer's text.
			local x, y = w * .54 - 154 * r, h - 10 * r
			Place(record.garland, panel, x, y, 308 * r, 72 * r)
			Place(record.letter, panel, x + 67 * r, y + 20 * r, 39 * r)
			Place(record.letter2, panel, x + 215 * r, y + 22 * r, 36 * r)
		else
			-- Between the title and the version, and above the search field (58 down).
			local x = (w + 180 * r) / 2 - 164 * r
			Place(record.garland, panel, x, -18 * r, 329 * r, 71 * r)
			Place(record.letter, panel, x + 84 * r, 22 * r, 35 * r)
			Place(record.letter2, panel, x + 230 * r, 22 * r, 35 * r)
			Place(record.seal, panel, x + 143 * r, 10 * r, 44 * r)
		end
	elseif (record.kind == "game") then
		-- The letter hangs below the last button.
		Place(record.letter, panel, w - 58 * r, h - 12 * r, 53 * r)
		if (lunar) then
			Place(record.garland, panel, w - 96 * r, h - 2 * r, 90 * r, 38 * r)
		else
			Place(record.garland, panel, w * .47, -11 * r, w * .52, w * .52 * .38)
		end
	end
end

local function HideWindow(record)
	if (record.petals) then StopShower(record) end
	if (record.panel) then record.panel:Hide() end
end

-- An addon-owned sibling follows each window by its public geometry. Blizzard's windows,
-- their scripts and their child lists are untouched (as Core/LunarFestival.lua).
local function Follow(anchor, record, animate, lunar, now)
	local panel = record.panel
	if (record.suppressed or (Secret(record.embedded) or record.embedded) or Secret(anchor.IsEmbedded) or anchor.IsEmbedded
		or (anchor.IsForbidden and anchor:IsForbidden())) then
		return HideWindow(record)
	end
	local shown = anchor:IsVisible()
	if (Secret(shown) or not shown) then return HideWindow(record) end
	local x, y, w, h = anchor:GetRect()
	local strata, level = anchor:GetFrameStrata(), anchor:GetFrameLevel()
	local scale, uiScale = anchor:GetEffectiveScale(), UIParent:GetEffectiveScale()
	local alpha = anchor:GetEffectiveAlpha()
	if (not Number(x) or not Number(y) or not Number(w) or not Number(h) or w <= 0 or h <= 0
		or Secret(strata) or type(strata) ~= "string" or not Number(level)
		or not Number(scale) or not Number(uiScale) or uiScale <= 0 or not Number(alpha) or alpha <= 0) then
		return HideWindow(record)
	end
	if (not panel) then
		if (InCombatLockdown()) then return end
		panel = CreateFrame("Frame", nil, UIParent)
		panel:EnableMouse(false)
		record.panel = panel
		Build(record, panel)
	end
	local ratio = scale / uiScale
	w, h = w * ratio, h * ratio
	if (record.x ~= x or record.y ~= y or record.w ~= w or record.h ~= h or record.ratio ~= ratio or record.lunar ~= lunar) then
		record.x, record.y, record.w, record.h, record.ratio, record.lunar = x, y, w, h, ratio, lunar
		panel:ClearAllPoints()
		panel:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", x * ratio, y * ratio)
		panel:SetSize(w, h)
		Arrange(record, panel, w, h, ratio, lunar)
	end
	if (record.strata ~= strata or record.level ~= level) then
		record.strata, record.level = strata, level
		panel:SetFrameStrata(strata)
		-- The options window's metal casing is 50 above it, and the roses lie on that.
		panel:SetFrameLevel(level + (record.kind == "options" and 51 or 2))
	end
	if (record.alpha ~= alpha) then
		record.alpha = alpha
		panel:SetAlpha(alpha)
	end
	panel:Show()
	if (record.petals) then UpdateShower(record, panel, animate, now) end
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
	for _, name in ipairs(smallWindows) do Track(_G[name], "small") end
	Track(ns.Seasons:GetMenuHost(), "small")
end

function Love:DecorateMenuHost(host)
	if (follower and follower:IsShown()) then Track(host, "small") end
end

local function UpdateWindows(self, elapsed)
	local now = GetTime()
	local animate = not Love:IsStill()
	-- The falling petals move every frame; the rest is looked at twenty times a second.
	self.elapsed = (self.elapsed or 0) + elapsed
	if (self.elapsed < .05) then
		for _, record in pairs(windows) do
			if (record.shower and record.panel:IsShown()) then UpdateShower(record, record.panel, animate, now) end
		end
		return
	end
	self.discovery = (self.discovery or .25) + self.elapsed
	self.elapsed = 0
	if (self.discovery >= .25) then
		self.discovery = 0
		self.lunar = HasLunar()
		DiscoverWindows()
	end
	for anchor, record in pairs(windows) do Follow(anchor, record, animate, self.lunar, now) end
end

local function CreateFollower()
	local frame = CreateFrame("Frame")
	frame:SetScript("OnUpdate", UpdateWindows)
	frame:SetScript("OnEvent", function(self)
		self:UnregisterEvent("PLAYER_REGEN_ENABLED")
		Love:Refresh()
	end)
	return frame
end

-- The player's crystal, orb and Legacy frame
---------------------------------------------------------------------
-- The vines are fitted to the AzeriteUI and Hunter casings. The other class casings get a
-- small wax seal, on the other side from Lunar's lantern.
local function UpdateResource(texture, resource, theme, orb, visible)
	local case = resource and resource.Case
	local anchor = case or resource
	local width = visible and anchor and anchor:GetWidth()
	local height = visible and anchor and anchor:GetHeight()
	if (not Number(width) or not Number(height) or width <= 0 or height <= 0) then
		if (texture) then texture:Hide() end
		return texture
	end
	-- One step below the Lunar lights, which share the casing.
	texture = texture or Texture(case and case:GetParent() or resource, "wax-seal", "ARTWORK", 6)
	local fitted = case and (theme == "hunter" or theme == "azerite")
		and (orb and height / width > .8 or not orb and height / width > .35)
	if (fitted) then
		texture:SetTexture(art .. theme .. (orb and "-orb" or "-crystal") .. ".tga")
		local sx, sy = width / (orb and 188 or 198), height / (orb and 188 or 98)
		Place(texture, case, (orb and -34 or 4) * sx, (orb and 7 or -117) * sy, 256 * sx, 256 * sy)
	else
		texture:SetTexture(art .. "wax-seal.tga")
		local size = math.min(23, width * .15)
		Place(texture, anchor, width * .28 - size / 2, height - size * .6, size)
	end
	local shown = not case or case:IsShown()
	texture:SetShown(not Secret(shown) and shown == true)
	return texture
end

-- Legacy's plain frame, 316 by 86 in the preview: roses along the top right, a corner below.
local function UpdateLegacy(record, frame, visible)
	local width = visible and frame:GetWidth()
	if (not Number(width) or width <= 0) then
		if (record) then record.panel:Hide() end
		return record
	end
	if (not record) then
		local panel = CreateFrame("Frame", nil, frame)
		panel:EnableMouse(false)
		panel:SetAllPoints(frame)
		record = { panel = panel, garland = Texture(panel, "rose-garland"), corner = Texture(panel, "floral-corner") }
		record.corner:SetTexCoord(1, 0, 1, 0)
	end
	if (record.width ~= width) then
		record.width = width
		local unit = width / 316
		Place(record.garland, record.panel, 145 * unit, -8 * unit, 174 * unit, 36 * unit)
		record.corner:ClearAllPoints()
		record.corner:SetPoint("BOTTOMRIGHT", record.panel, "BOTTOMRIGHT", 5 * unit, 0)
		record.corner:SetSize(30 * unit, 30 * unit)
	end
	record.panel:SetFrameLevel(frame:GetFrameLevel() + 10)
	record.panel:Show()
	return record
end

function Love:Refresh()
	local visible = self:IsVisible()
	local year = self:IsEnabled() and self:GetSeasonYear() or nil
	if (visible and not follower and not InCombatLockdown()) then follower = CreateFollower() end
	if (follower) then
		follower:SetShown(visible)
		if (visible) then
			follower.discovery = nil
			UpdateWindows(follower, .05)
		else
			for _, record in pairs(windows) do HideWindow(record) end
		end
	end
	if (InCombatLockdown()) then
		if (follower) then follower:RegisterEvent("PLAYER_REGEN_ENABLED") end
		return
	end
	local theme = ns.ThemeEffects and ns.ThemeEffects:GetTheme() or "azerite"
	local hearts = self:HasHearts()
	for frame, made in pairs(units) do
		if (made.resources) then
			made.crystal = UpdateResource(made.crystal, frame.Power, theme, false, visible and theme ~= "legacy")
			made.orb = UpdateResource(made.orb, frame.ManaOrb, theme, true, visible and theme ~= "legacy")
			made.legacy = UpdateLegacy(made.legacy, frame, visible and theme == "legacy")
		end
		if (frame.UpdateLoveFestival) then frame:UpdateLoveFestival(hearts) end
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

function Love:OnEnable()
	self:RegisterEvent("PLAYER_ENTERING_WORLD", "Refresh")
	self:RegisterEvent("PLAYER_REGEN_ENABLED", "Refresh")
	self:RegisterEvent("ADDON_LOADED", "Refresh")
	ns.Seasons:Register(self)
	self:Refresh()
end

function Love:OnDisable()
	ns.Seasons:Unregister(self)
	self:Refresh()
end

ns.oUF:RegisterInitCallback(function(frame)
	local resources = styles[frame.style]
	if (resources ~= nil and not frame.isNamePlate) then
		units[frame] = { resources = resources }
		if (Love:IsEnabled() and Love:GetSeasonYear()) then Love:Refresh() end
	end
end)

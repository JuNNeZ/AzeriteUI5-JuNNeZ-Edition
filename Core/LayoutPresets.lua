-- Layout slots measured in a 1920 x 1080 reference viewport. Preset positions and
-- recommended settings are overlays. The player's profile remains the Standard layout.
local _, ns = ...
local API = ns.API
local Layout = ns:NewModule("LayoutPresets", "LibMoreEvents-1.0")
ns.LayoutPresets = Layout

-- GLOBALS: C_SpecializationInfo, C_Timer, GetNumSpecializations, GetPhysicalScreenSize
-- GLOBALS: GetSpecialization, GetSpecializationInfo, InCombatLockdown, UIParent, UnitClass
local SpecAPI = C_SpecializationInfo
local GetSpec = SpecAPI and SpecAPI.GetSpecialization or GetSpecialization
local GetSpecInfo = SpecAPI and SpecAPI.GetSpecializationInfo or GetSpecializationInfo
local GetSpecCount = SpecAPI and SpecAPI.GetNumSpecializations or GetNumSpecializations
local min, floor = math.min, math.floor

local BASE_UI_HEIGHT = 768
local positions = {
	standard = {},
	tank = {
		PlayerFrame = { 426, 831, 414, 120 }, TargetFrame = { 1086, 831, 444, 90 },
		ToTFrame = { 1242, 936, 132, 30 }, PartyFrames = { 459, 324, 156, 453 },
		EnemyCasts = { 1392, 513, 384, 258 }, Minimap = { 1641, 24, 240, 234 },
		PlayerCastBarFrame = { 855, 780, 210, 39 }, PlayerClassPowerFrame = { 891, 855, 138, 84 },
		["ActionBars.bar1"] = { 726, 966, 468, 60 }
	},
	healer = {
		PlayerFrame = { 138, 792, 330, 117 }, TargetFrame = { 1452, 792, 315, 132 },
		PartyFrames = { 549, 735, 822, 120 }, RaidFrame5 = { 549, 735, 822, 120 },
		RaidFrame25 = { 666, 696, 588, 216 }, RaidFrame40 = { 486, 696, 948, 216 },
		Minimap = { 1641, 24, 240, 234 }, PlayerCastBarFrame = { 855, 648, 210, 39 },
		PlayerClassPowerFrame = { 891, 921, 138, 42 }, ["ActionBars.bar1"] = { 726, 966, 468, 60 }
	},
	arena = {
		PlayerFrame = { 414, 816, 363, 126 }, TargetFrame = { 1143, 816, 363, 126 },
		RaidFrame5 = { 489, 414, 180, 336 }, ArenaFrames = { 1251, 414, 180, 336 },
		FocusFrame = { 831, 837, 258, 90 }, PlayerCastBarFrame = { 846, 789, 228, 33 },
		PlayerClassPowerFrame = { 891, 753, 138, 30 }, ["ActionBars.bar1"] = { 726, 966, 468, 60 }
	},
	explorer = {
		PlayerFrame = { 390, 918, 324, 120 }, TargetFrame = { 1206, 915, 324, 120 },
		Minimap = { 1641, 24, 240, 234 }, PlayerCastBarFrame = { 855, 843, 210, 42 },
		PlayerClassPowerFrame = { 885, 903, 150, 54 }, ["ActionBars.bar1"] = { 744, 966, 432, 60 }
	}
}

local horizontal = { point = "LEFT", xOffset = 14, yOffset = 0, unitsPerColumn = 5, maxColumns = 1, columnSpacing = 0, columnAnchorPoint = "TOP" }
local vertical = { point = "TOP", xOffset = 0, yOffset = -12, unitsPerColumn = 5, maxColumns = 1, columnSpacing = 0, columnAnchorPoint = "LEFT" }
local healerParty = ns:Merge({ useInParties = true, useInRaid5 = false, useInRaid10 = false, useInRaid25 = false, useInRaid40 = false }, horizontal)
local healerRaid5 = ns:Merge({ useInParties = false, useInRaid5 = true, useInRaid10 = false, useInRaid25 = false, useInRaid40 = false }, horizontal)
local arenaAllies = ns:Merge({ showPlayerInParty = false, showPlayerInRaid = false }, vertical)
local raid25 = { point = "TOP", xOffset = 0, yOffset = -12, unitsPerColumn = 5, maxColumns = 5, columnSpacing = 12, columnAnchorPoint = "LEFT",
	useInParties = false, useInRaid5 = false, useInRaid10 = true, useInRaid25 = true, useInRaid40 = false }
local raid40 = { point = "TOP", xOffset = 0, yOffset = -12, unitsPerColumn = 5, maxColumns = 8, columnSpacing = 12, columnAnchorPoint = "LEFT",
	useInParties = false, useInRaid5 = false, useInRaid10 = false, useInRaid25 = false, useInRaid40 = true }
local headers = {
	tank = { PartyFrames = vertical },
	healer = { PartyFrames = healerParty, RaidFrame5 = healerRaid5, RaidFrame25 = raid25, RaidFrame40 = raid40 },
	arena = { RaidFrame5 = arenaAllies, ArenaFrames = vertical }
}

local recommended = {
	tank = {
		EnemyCasts = { enabled = true, mode = "all", maxRows = 3, width = 270, growUp = false, showSpellTarget = true },
		NamePlates = { tankTargetNames = true, threatRole = "auto" }
	},
	healer = {
		PartyFrames = { showAuras = true, showPriorityDebuff = true, partyAuraGlowDispellableDebuffs = true, partyAuraDebuffSize = 34 },
		RaidFrame25 = { showPriorityDebuff = true, glowDispellableDebuffs = true },
		RaidFrame40 = { showPriorityDebuff = true, glowDispellableDebuffs = true }
	},
	arena = { EnemyCasts = { enabled = false }, Minimap = { hideInArena = true } },
	explorer = { ExplorerMode = {
		enabled = true, fadeActionBars = true, fadePlayerFrame = true, fadeChatFrames = true,
		fadeTracker = false, fadeInCombat = false, fadeWithHostileTarget = false, fadeInVehicles = false
	} }
}

local GetStorage = function()
	local char = ns.db and ns.db.char
	if (not char) then return end
	if (type(char.layoutPresets) ~= "table") then char.layoutPresets = {} end
	return char.layoutPresets
end

local NormalizePreset = function(key)
	return positions[key] and key or "standard"
end

local ModuleKey = function(key)
	if (key == "PlayerFrameAlternate" or key == "PlayerFrameParty") then return "PlayerFrame" end
	return key
end

local ActivePreset = function(self)
	if (ns.LegacyHUD and ns.LegacyHUD:IsActive()) then return "standard" end
	return self.active or "standard"
end

local Snap = function(value)
	return value < 0 and -floor(.5 - value) or floor(.5 + value)
end

-- Returns physical rectangles. The three 16:9 sizes use the full screen. On
-- other aspect ratios, center a 16:9 reference viewport within the usable screen.
Layout.GetPixelSlot = function(self, preset, key, width, height)
	local slot = positions[NormalizePreset(preset)][ModuleKey(key)]
	if (not slot or type(width) ~= "number" or type(height) ~= "number" or width <= 0 or height <= 0) then return end
	local factor = min(width / 1920, height / 1080)
	local originX, originY = (width - 1920 * factor) / 2, (height - 1080 * factor) / 2
	local left, top = Snap(originX + slot[1] * factor), Snap(originY + slot[2] * factor)
	return left, top, Snap(originX + (slot[1] + slot[3]) * factor) - left,
		Snap(originY + (slot[2] + slot[4]) * factor) - top
end

Layout.GetCharacter = function(self)
	return GetStorage()
end

local GetPresetStorage = function(self, create)
	local key = ActivePreset(self)
	if (key == "standard" or not ns.db) then return end
	local storage = GetStorage()
	if (not storage) then return end
	local profile = ns.db:GetCurrentProfile()
	if (create) then
		storage.profiles = storage.profiles or {}
		storage.profiles[profile] = storage.profiles[profile] or {}
		storage.profiles[profile][key] = storage.profiles[profile][key] or { positions = {}, links = {} }
	end
	return storage.profiles and storage.profiles[profile] and storage.profiles[profile][key]
end

Layout.GetLinks = function(self, create)
	if (ActivePreset(self) == "standard") then return end
	local storage = GetPresetStorage(self, create)
	return storage and storage.links, true
end

Layout.GetPosition = function(self, key, config, frame)
	local active = ActivePreset(self)
	if (not config or not frame or not positions[active][ModuleKey(key)] or not GetPhysicalScreenSize) then return config end
	local screenW, screenH = GetPhysicalScreenSize()
	local x, y, w, h = self:GetPixelSlot(active, key, screenW, screenH)
	if (not x or w < 1 or h < 1) then return config end
	local frameW, frameH = frame:GetSize()
	if (type(frameW) ~= "number" or type(frameH) ~= "number" or frameW <= 0 or frameH <= 0) then return config end
	local effective = UIParent:GetEffectiveScale()
	if (effective <= 0) then return config end
	local unitsPerPixel = BASE_UI_HEIGHT / (screenH * effective)
	local saved = GetPresetStorage(self)
	saved = saved and saved.positions and saved.positions[key]
	if (saved) then
		local base = API.GetBaseEffectiveScale()
		return { saved[1], Snap(saved[2] * base / unitsPerPixel) * unitsPerPixel,
			Snap(saved[3] * base / unitsPerPixel) * unitsPerPixel, scale = saved.scale * base, preset = true }
	end
	-- Preserve native art proportions. The leading edge is snapped on the real
	-- pixel grid, while the actual mover is fitted uniformly inside its slot.
	local pixelsPerUnit = min(w / frameW, h / frameH)
	if (active == "healer" and (key == "PartyFrames" or key == "RaidFrame5" or key == "RaidFrame25" or key == "RaidFrame40")) then
		x = x + Snap((w - frameW * pixelsPerUnit) / 2)
	elseif (active == "arena" and (key == "RaidFrame5" or key == "ArenaFrames")) then
		-- Both teams use mirrored slots. Distribute an odd spare pixel in opposite
		-- directions so the actual fitted frames stay mirrored too.
		local unused = w - Snap(frameW * pixelsPerUnit)
		local left = floor(unused / 2)
		x = x + (key == "RaidFrame5" and left or unused - left)
	end
	return { "TOPLEFT", x * unitsPerPixel, -y * unitsPerPixel, scale = pixelsPerUnit * unitsPerPixel, preset = true }
end

Layout.SavePosition = function(self, key, config, frame, point, x, y, scale)
	local shown = self:GetPosition(key, config, frame)
	if (not shown or not shown.preset) then return false end
	local storage = GetPresetStorage(self, true)
	local base = API.GetBaseEffectiveScale()
	storage.positions[key] = { point or shown[1], (x or shown[2]) / base, (y or shown[3]) / base,
		scale = (scale or shown.scale) / base }
	return true
end

local MergeView = function(base, overrides)
	if (not overrides) then return base end
	return setmetatable({}, { __index = function(_, key)
		local value = overrides[key]
		if (value ~= nil) then return value end
		return base[key]
	end })
end

Layout.GetHeaderProfile = function(self, name, profile)
	local active = headers[ActivePreset(self)]
	return MergeView(profile, active and active[name])
end

local barLayout = { layout = "grid", breakpoint = 12, growth = "horizontal", growthHorizontal = "RIGHT", growthVertical = "UP" }
Layout.GetBarLayout = function(self, key, profile)
	if (key == "ActionBars.bar1" and self:IsCustom()) then return MergeView(profile, barLayout) end
	return profile
end

Layout.GetSettings = function(self, name, profile)
	local rules = recommended[ActivePreset(self)]
	if (not rules or not rules[name]) then return profile end
	local storage = GetStorage()
	if (not storage or storage.useSettings == false) then return profile end
	local preset = GetPresetStorage(self)
	local overrides = preset and preset.settings and preset.settings[name]
	return MergeView(MergeView(profile, rules[name]), overrides)
end

Layout.SaveSetting = function(self, name, key, value)
	local rules = recommended[ActivePreset(self)]
	if (not rules or not rules[name] or rules[name][key] == nil or GetStorage().useSettings == false) then return false end
	local preset = GetPresetStorage(self, true)
	preset.settings = preset.settings or {}
	preset.settings[name] = preset.settings[name] or {}
	preset.settings[name][key] = value
	return true
end

Layout.GetCurrentSpec = function(self)
	local index = GetSpec and GetSpec()
	if (type(index) ~= "number" or index <= 0 or not GetSpecInfo) then return end
	local id, name = GetSpecInfo(index)
	if (type(id) == "number" and id > 0) then return id, name end
end

Layout.GetSpecializations = function(self)
	local list = {}
	if (not GetSpecInfo) then return list end
	local count = GetSpecCount and GetSpecCount()
	if (not count and SpecAPI and SpecAPI.GetNumSpecializationsForClassID and UnitClass) then
		local _, _, classID = UnitClass("player")
		if (classID) then count = SpecAPI.GetNumSpecializationsForClassID(classID) end
	end
	for index = 1, (count or 0) do
		local id, name = GetSpecInfo(index)
		if (id and id > 0 and name) then list[#list + 1] = { id, name } end
	end
	if (#list == 0) then
		local id, name = self:GetCurrentSpec()
		if (id and name) then list[1] = { id, name } end
	end
	return list
end

Layout.GetSelection = function(self)
	local storage = GetStorage()
	if (not storage) then return "standard" end
	if (storage.auto) then
		local id = self:GetCurrentSpec()
		if (id and storage.overrideSpec == id) then return NormalizePreset(storage.manual) end
		if (id) then return NormalizePreset(storage.specs and storage.specs[id]) end
		return self.active or "standard"
	end
	return NormalizePreset(storage.manual)
end

Layout.Select = function(self, key)
	local storage = GetStorage()
	storage.manual = NormalizePreset(key)
	storage.overrideSpec = storage.auto and self:GetCurrentSpec() or nil
	self:Apply()
end

Layout.SetAuto = function(self, enabled)
	local storage = GetStorage()
	storage.auto = enabled and true or nil
	storage.overrideSpec = nil
	self:Apply()
end

Layout.SetSpec = function(self, id, key)
	local storage = GetStorage()
	storage.specs = storage.specs or {}
	storage.specs[id] = NormalizePreset(key)
	if (storage.overrideSpec == id) then storage.overrideSpec = nil end
	self:Apply()
end

Layout.SetUseSettings = function(self, enabled)
	local storage = GetStorage()
	if (enabled) then storage.useSettings = nil else storage.useSettings = false end
	self:Apply(true)
end

Layout.ResetActivePositions = function(self)
	if (InCombatLockdown()) then return end
	local storage = GetPresetStorage(self)
	if (storage) then storage.positions = {}; storage.links = {} end
	self:Apply(true)
end

Layout.IsCustom = function(self)
	return ActivePreset(self) ~= "standard"
end

Layout.ControlsMover = function(self, key)
	return positions[ActivePreset(self)][ModuleKey(key)] ~= nil
end

Layout.HasMoverAdjustment = function(self, key)
	local storage = GetPresetStorage(self)
	return storage and storage.positions[key] ~= nil
end

Layout.ResetMover = function(self, key)
	if (InCombatLockdown() or not self:ControlsMover(key)) then return false end
	local storage = GetPresetStorage(self)
	if (storage) then storage.positions[key] = nil end
	self:Apply(true)
	return true
end

-- The manager resizes only the live Standard movers. Keep the saved Standard
-- coordinates current for the movers temporarily displayed by a preset too.
Layout.RescaleStandard = function(self, key, config, factor)
	if (not self:ControlsMover(key) or not config or type(factor) ~= "number") then return end
	config[2], config[3], config.scale = config[2] * factor, config[3] * factor, config.scale * factor
end

local roundedFrames = setmetatable({}, { __mode = "k" })
Layout.UpdatePixelSnapping = function(self, frame, enabled)
	local original = roundedFrames[frame]
	if ((not enabled and original == nil) or (enabled and original ~= nil)) then return end
	if (not frame.GetRoundLayoutToNearestPixel or not frame.SetRoundLayoutToNearestPixel or InCombatLockdown()) then return end
	if (enabled) then
		original = frame:GetRoundLayoutToNearestPixel()
		roundedFrames[frame] = original
		if (not original) then frame:SetRoundLayoutToNearestPixel(true) end
	else
		if (not original) then frame:SetRoundLayoutToNearestPixel(false) end
		roundedFrames[frame] = nil
	end
end

Layout.IsHealer = function(self)
	return ActivePreset(self) == "healer"
end

local refreshOrder = { "PlayerFrame", "PlayerFrameAlternate", "PlayerFrameParty", "TargetFrame", "ToTFrame",
	"PlayerCastBarFrame", "PlayerClassPowerFrame", "FocusFrame", "PartyFrames", "RaidFrame5", "RaidFrame25",
	"RaidFrame40", "ArenaFrames", "EnemyCasts", "Minimap", "ActionBars", "NamePlates", "ExplorerMode" }

Layout.Apply = function(self, force)
	local storage = GetStorage()
	if (storage and storage.auto and storage.overrideSpec) then
		local spec = self:GetCurrentSpec()
		if (spec and storage.overrideSpec ~= spec) then storage.overrideSpec = nil end
	end
	if (InCombatLockdown()) then
		self.pending = true
		return
	end
	self.pending = nil
	local previous = self.active or "standard"
	local key = self:GetSelection()
	if (ns.LegacyHUD and ns.LegacyHUD:IsActive()) then key = "standard" end
	if (key == previous and (not force or key == "standard")) then return end
	self.active = key
	local manager = ns:GetModule("MovableFramesManager", true)
	if (manager and manager.ScheduleSettle) then manager:ScheduleSettle() end

	for _, name in ipairs(refreshOrder) do
		local moverKey = name == "ActionBars" and "ActionBars.bar1" or ModuleKey(name)
		local moves = positions[key][moverKey] or positions[previous][moverKey]
		local oldSettings, newSettings = recommended[previous], recommended[key]
		local settings = (oldSettings and oldSettings[name]) or (newSettings and newSettings[name])
		local oldHeader, newHeader = headers[previous], headers[key]
		local header = (oldHeader and oldHeader[name]) or (newHeader and newHeader[name])
		if (moves or settings or header) then
			local module = ns:GetModule(name, true)
			if (module and module:IsEnabled()) then
				if (module.RefreshLayoutPreset) then
					module:RefreshLayoutPreset()
				elseif ((settings or header) and module.UpdateSettings) then
					module:UpdateSettings()
				else
					if (moves and module.UpdateAnchor) then module:UpdateAnchor() end
					if (moves and module.UpdatePositionAndScale) then module:UpdatePositionAndScale() end
				end
			end
		end
	end
	if (ns.MoverGhosts) then ns.MoverGhosts:RefreshAll() end
end

Layout.ScheduleApply = function(self)
	if (self.scheduled) then return end
	self.scheduled = true
	C_Timer.After(0, function()
		self.scheduled = nil
		self:Apply(true)
	end)
end

Layout.OnEvent = function(self, event, unit)
	if (event == "PLAYER_SPECIALIZATION_CHANGED") then
		if (unit and unit ~= "player") then return end
	elseif (event == "PLAYER_REGEN_ENABLED" and not self.pending) then
		return
	end
	self:ScheduleApply()
end

Layout.OnEnable = function(self)
	for _, event in ipairs({ "PLAYER_ENTERING_WORLD", "DISPLAY_SIZE_CHANGED", "UI_SCALE_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_SPECIALIZATION_CHANGED" }) do
		if (API.IsEventAvailable(event)) then self:RegisterEvent(event, "OnEvent") end
	end
	ns.RegisterCallback(self, "MFM_UIScaleChanged", "ScheduleApply")
	for _, event in ipairs({ "OnProfileChanged", "OnProfileCopied", "OnProfileReset" }) do
		ns.db.RegisterCallback(self, event, "ScheduleApply")
	end
	self:ScheduleApply()
end

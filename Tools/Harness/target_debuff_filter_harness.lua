--[[
	Target debuff filter: All / Smart / Mine (FixLog 2026-12-18).

	Smart follows Blizzard's own target frame (TargetFrameAuraContainer:ShouldShowAuraAsDebuff,
	12.x): your debuffs, the ones flagged nameplateShowAll, and everything not cast by a player;
	plus other players' debuffs of a kind you can apply (canApplyAura) and their crowd control.

	Part A loads the real AuraFilters.lua and runs TargetAuraFilter (the scanning path) in each mode.
	Part B loads the real PlayerAuraContainers.lua against a fake CustomAuraContainer that validates
	candidate filters as Blizzard_CustomAuraContainer.lua does, and decides group membership the way
	AuraContainerUtil.DoesAuraPassCandidateFilters does. It checks the filter strings and frame counts
	per mode, that the Smart groups never put one debuff in two groups, that the visible set matches
	Part A, and that a client refusing "!PLAYER" falls back to All rather than hiding debuffs.

	Usage, from the addon root:
	  lua Tools/Harness/target_debuff_filter_harness.lua .
	  lua Tools/Harness/target_debuff_filter_harness.lua . <PlayerAuraContainers.lua copy> [AuraFilters.lua copy]

	Cannot cover: whether the client's real auras carry these flags, the layout, taint, or combat.
	Those are owed in game.
]]
local root = arg and arg[1] or "."
local containerPath = arg and arg[2] or (root .. "/Components/UnitFrames/Auras/PlayerAuraContainers.lua")
local filtersPath = arg and arg[3] or (root .. "/Components/UnitFrames/Auras/AuraFilters.lua")

local checks, failures = 0, 0
local function check(ok, label, detail)
	checks = checks + 1
	if (not ok) then
		failures = failures + 1
		print("FAIL " .. label .. (detail ~= nil and (": " .. tostring(detail)) or ""))
	end
end

-- Secret values raise on comparison, arithmetic and concatenation, as in the client.
local function raise(what) return function() error(what .. " a secret value", 2) end end
local secretMeta = {
	__eq = raise("compared"), __lt = raise("compared"), __le = raise("compared"),
	__concat = raise("concatenated"), __add = raise("arithmetic on"), __len = raise("took the length of"),
}
local function secret(v) return setmetatable({ value = v }, secretMeta) end
issecretvalue = function(v) return getmetatable(v) == secretMeta end

--------------------------------------------------------------------------------
-- The debuffs on a hostile NPC target
--------------------------------------------------------------------------------
local NOW = 1000
GetTime = function() return NOW end
UnitCanAttack = function() return true end

-- tokens: what IsAuraFilteredOutByInstanceID matches besides HARMFUL.
local DEBUFFS = {
	{ name = "mine", tokens = { PLAYER = true }, isFromPlayerOrPlayerPet = true, canApplyAura = true },
	{ name = "mine, flagged", tokens = { PLAYER = true }, isFromPlayerOrPlayerPet = true, canApplyAura = true, nameplateShowAll = true },
	{ name = "flagged, other player", tokens = {}, isFromPlayerOrPlayerPet = true, canApplyAura = false, nameplateShowAll = true },
	{ name = "boss/NPC cast", tokens = {}, isFromPlayerOrPlayerPet = false, canApplyAura = false },
	{ name = "similar (another player's, castable by you)", tokens = {}, isFromPlayerOrPlayerPet = true, canApplyAura = true },
	{ name = "other player's crowd control", tokens = { CROWD_CONTROL = true }, isFromPlayerOrPlayerPet = true, canApplyAura = false },
	{ name = "similar crowd control", tokens = { CROWD_CONTROL = true }, isFromPlayerOrPlayerPet = true, canApplyAura = true },
	{ name = "other player's unrelated", tokens = {}, isFromPlayerOrPlayerPet = true, canApplyAura = false },
}
local EXPECTED = {
	ALL = { true, true, true, true, true, true, true, true },
	SMART = { true, true, true, true, true, true, true, false },
	MINE = { true, true, false, false, false, false, false, false },
}

local AURAS = {}
for index, debuff in ipairs(DEBUFFS) do AURAS[index] = debuff end
C_UnitAuras = {
	IsAuraFilteredOutByInstanceID = function(_, auraInstanceID, filter)
		local aura = AURAS[auraInstanceID]
		if (not aura) then return true end
		for component in filter:gmatch("[^|]+") do
			local negated = component:sub(1, 1) == "!"
			local token = negated and component:sub(2) or component
			local has
			if (token == "HELPFUL") then has = false
			elseif (token == "HARMFUL") then has = true
			else has = aura.tokens[token] == true end
			if (has == negated) then return true end
		end
		return false
	end,
	GetAuraApplicationDisplayCount = function() return "" end,
}

local function AuraData(index, override)
	local debuff = DEBUFFS[index]
	local data = {
		auraInstanceID = index, isHarmfulAura = true, isHarmful = true, name = debuff.name,
		spellId = 1000 + index, duration = 20, expirationTime = NOW + 19, applications = 0,
		isFromPlayerOrPlayerPet = debuff.isFromPlayerOrPlayerPet, canApplyAura = debuff.canApplyAura,
		nameplateShowAll = debuff.nameplateShowAll or false, isBossAura = false,
	}
	for k, v in pairs(override or {}) do data[k] = v end
	return data
end

--------------------------------------------------------------------------------
-- Part A: the scanning filter
--------------------------------------------------------------------------------
do
	local profile = {}
	local targetModule = { db = { profile = profile } }
	local ns = { IsRetail = true, API = { TryCall = pcall }, AuraData = { Spells = {}, Hidden = {}, Priority = {} } }
	ns.GetModule = function(_, name) if (name == "TargetFrame") then return targetModule end end
	assert(loadfile(filtersPath))("AzeriteUI", ns)
	local TargetAuraFilter = assert(ns.AuraFilters.TargetAuraFilter, "TargetAuraFilter missing")

	local function Shows(data)
		local ok, result = pcall(TargetAuraFilter, {}, "target", data)
		if (not ok) then return "error: " .. tostring(result) end
		return result and true or false
	end

	for _, mode in ipairs({ "ALL", "SMART", "MINE" }) do
		profile.debuffFilter = mode
		for index, debuff in ipairs(DEBUFFS) do
			local shown = Shows(AuraData(index))
			check(shown == EXPECTED[mode][index], "A " .. mode .. " " .. debuff.name, shown)
		end
	end

	-- A missing or unknown value is All.
	profile.debuffFilter = nil
	check(Shows(AuraData(8)) == true, "A nil mode shows everyone's debuffs")
	profile.debuffFilter = "BOGUS"
	check(Shows(AuraData(8)) == true, "A unknown mode shows everyone's debuffs")

	-- Smart with an unreadable source flag shows the debuff and does not raise.
	profile.debuffFilter = "SMART"
	local shown = Shows(AuraData(8, { isFromPlayerOrPlayerPet = secret(true) }))
	check(shown == true, "A SMART secret isFromPlayerOrPlayerPet fails open", shown)
	shown = Shows(AuraData(8, { nameplateShowAll = secret(false), canApplyAura = secret(false) }))
	check(shown == false, "A SMART secret flags still hide an unrelated player debuff", shown)

	-- Buffs are untouched by the debuff mode.
	profile.debuffFilter = "MINE"
	shown = Shows(AuraData(8, { isHarmfulAura = false, isHarmful = false, duration = 30 }))
	check(shown == true, "A MINE leaves buffs alone", shown)
end

--------------------------------------------------------------------------------
-- Part B: the native container
--------------------------------------------------------------------------------
local Region = {}
Region.__index = Region
local function NewRegion(kind, parent)
	return setmetatable({ __kind = kind, __parent = parent, __shown = true, __level = 0 }, Region)
end
for _, name in ipairs({ "EnableMouse", "SetMouseMotionEnabled", "SetMouseClickEnabled", "SetPoint", "ClearAllPoints",
	"SetAllPoints", "SetClipsChildren", "SetTexture", "AddMaskTexture", "SetDesaturated", "SetVertexColor",
	"SetFontObject", "SetTextColor", "SetJustifyH", "SetWordWrap", "SetFixedColor", "SetBackdropBorderColor",
	"SetDrawEdge", "SetDrawBling", "SetDrawSwipe", "SetSwipeColor", "SetHideCountdownNumbers",
	"SetCountdownAbbrevThreshold", "SetAlpha", "SetScript" }) do
	Region[name] = function() end
end
function Region:SetFrameLevel(level) self.__level = level end
function Region:GetFrameLevel() return self.__level or 0 end
function Region:SetSize(width, height) self.__width, self.__height = width, height end
function Region:GetWidth() return self.__width or 0 end
function Region:GetParent() return self.__parent end
function Region:SetShown(shown) self.__shown = shown and true or false end
function Region:Show() self.__shown = true end
function Region:Hide() self.__shown = false end
function Region:GetNumRegions() return 0 end
function Region:GetRegions() end
function Region:CreateTexture() return NewRegion("Texture", self) end
function Region:CreateMaskTexture() return NewRegion("MaskTexture", self) end
function Region:CreateFontString() return NewRegion("FontString", self) end

AuraContainerSortMethod = { Default = 0, UnitFrameDebuff = 2, ExpirationOnly = 5 }
AuraContainerSortDirection = { Normal = 0, Reverse = 1 }
AnchorUtil = { FlowDirection = { Left = -1, Right = 1, Up = 1, Down = -1 } }
C_XMLUtil = { GetTemplateInfo = function(name) if (name == "CustomAuraContainerTemplate") then return {} end end }
local negationSupported = true
AuraUtil = { IsValidFilterString = function(filter)
	if (filter:find("!", 1, true) and not negationSupported) then return false end
	return true
end }
function Mixin(object, ...)
	for i = 1, select("#", ...) do
		for k, v in pairs((select(i, ...))) do object[k] = v end
	end
	return object
end
function CreateFromMixins(...) return Mixin({}, ...) end
function RegisterStateDriver() end
function InCombatLockdown() return false end
Enum = {}

-- Blizzard_CustomAuraContainer.lua ValidateCandidateFilters, the boolean fields.
local BOOLEAN_FIELDS = { isFromPlayerOrPlayerPet = true, isRoleAura = true, isPriorityAura = true, isStealable = true,
	nameplateShowAll = true, nameplateShowPersonal = true, canApplyAura = true, isBossAura = true, isBossOrRoleAura = true }
local TABLE_FIELDS = { includeSpellIDs = true, excludeSpellIDs = true, includeDispelTypes = true, excludeDispelTypes = true }
local function ValidateCandidateFilters(filters)
	if (filters == nil) then return end
	for field, value in pairs(filters) do
		if (BOOLEAN_FIELDS[field]) then
			assert(type(value) == "boolean", field .. " must be a boolean or nil.")
		elseif (TABLE_FIELDS[field]) then
			assert(type(value) == "table", field .. " must be a table or nil")
		elseif (field == "maxDuration") then
			assert(type(value) == "number" and value >= 0, "maxDuration")
		else
			error("unknown candidate filter " .. tostring(field))
		end
	end
end

local AuraContainer = setmetatable({}, { __index = Region })
AuraContainer.__index = AuraContainer
function AuraContainer:SetUnit(unit) self.__unit = unit end
function AuraContainer:SetEnabled(enabled) self.__on = enabled end
function AuraContainer:UpdateAllAuras() end
function AuraContainer:SetFlowLayoutAnchorPoint() end
function AuraContainer:SetFlowLayoutGrowthDirection() end
function AuraContainer:SetFlowLayoutMaximumLineSize() end
function AuraContainer:AddAuraGroup(key, filter, options)
	assert(not self.__groups[key], "aura group already exists with this key.")
	assert(AuraUtil.IsValidFilterString(filter), "invalid filter string " .. filter)
	ValidateCandidateFilters(options and options.candidateFilters)
	self.__groups[key] = { filter = filter, candidateFilters = options and options.candidateFilters }
	self.__order[#self.__order + 1] = key
	self.__maxCounts[key] = options and options.maxFrameCount or 0
end
local function RequireGroup(self, key)
	return assert(self.__groups[key], "aura group was not found with this key: " .. tostring(key))
end
function AuraContainer:SetAuraGroupLayout(key) RequireGroup(self, key) end
function AuraContainer:SetAuraGroupFilterString(key, filter)
	assert(AuraUtil.IsValidFilterString(filter), "invalid filter string " .. filter)
	RequireGroup(self, key).filter = filter
end
function AuraContainer:SetAuraGroupCandidateFilters(key, filters)
	ValidateCandidateFilters(filters)
	RequireGroup(self, key).candidateFilters = filters
end
function AuraContainer:SetAuraGroupMaxFrameCount(key, count) RequireGroup(self, key); self.__maxCounts[key] = count end
function AuraContainer:GetAuraGroupFrameCount(key) RequireGroup(self, key); return 0 end
function AuraContainer:GetAuraGroupFrame() end

function CreateFrame(kind, _, parent)
	if (kind == "AuraContainer") then
		local container = setmetatable(NewRegion(kind, parent), AuraContainer)
		container.__groups, container.__order, container.__maxCounts = {}, {}, {}
		return container
	end
	return NewRegion(kind or "Frame", parent)
end

local function LoadContainers()
	local ns = {
		IsRetail = true,
		Colors = { quest = { red = { 1, 0, 0 }, orange = { 1, .5, 0 }, yellow = { 1, 1, 0 } },
			offwhite = { 1, 1, 1 }, verydarkgray = { .1, .1, .1 }, title = { 1, .8, 0 } },
		API = {
			GetFont = function() return {} end,
			GetMedia = function(name) return name end,
			IsSafeBool = function(value) return type(value) == "boolean" end,
			TryCall = function(func, ...) return pcall(func, ...) end
		},
		AuraData = { Spells = {}, Hidden = {} },
		AuraStyles = { CreateTextureBorder = function(button)
			local border = NewRegion("Frame", button)
			border.__AzeriteUI_BorderPieces = {}
			return border
		end }
	}
	assert(loadfile(containerPath))("AzeriteUI5_JuNNeZ_Edition", ns)
	return ns.PlayerAuraContainers
end

-- AuraContainerUtil.DoesAuraPassCandidateFilters plus the filter string, for one group.
local function GroupTakes(group, data)
	if (C_UnitAuras.IsAuraFilteredOutByInstanceID("target", data.auraInstanceID, group.filter)) then
		return false
	end
	local filters = group.candidateFilters
	if (not filters) then return true end
	for field in pairs(BOOLEAN_FIELDS) do
		if (filters[field] ~= nil and data[field] ~= filters[field]) then
			return false
		end
	end
	return true
end

local function Visible(container, data)
	local takers = {}
	for _, key in ipairs(container.__order) do
		local group = container.__groups[key]
		if (group.filter:find("HARMFUL", 1, true) and (container.__maxCounts[key] or 0) > 0 and GroupTakes(group, data)) then
			takers[#takers + 1] = key
		end
	end
	return takers
end

local function TargetConfig(mode)
	return { size = 36, spacingX = 4, spacingY = 4, initialAnchor = "TOPRIGHT", growthX = "LEFT", growthY = "DOWN",
		maxBuffs = 8, maxDebuffs = 8, debuffFilter = mode }
end

local function NewTarget(api)
	local display = api.CreateForUnit(NewRegion("Frame"), "target", {
		width = 200, height = 80, size = 36, spacingX = 4, spacingY = 4, initialAnchor = "TOPRIGHT",
		growthX = "LEFT", growthY = "DOWN", maxBuffs = 8, maxDebuffs = 8, smartDebuffs = true
	})
	display:SetSize(200, 80)
	return display
end

do
	negationSupported = true
	local api = LoadContainers()
	local display = NewTarget(api)
	local container = display.container
	local smartKeys = { "AzeriteHarmfulShowAll", "AzeriteHarmfulNPC", "AzeriteHarmfulSimilar", "AzeriteHarmfulCC" }
	for _, key in ipairs(smartKeys) do
		check(container.__groups[key] ~= nil, "B target has group " .. key)
	end
	-- Every key the container registers is exported for /azdebug aurasnapshot.
	local exported = {}
	for _, key in ipairs(api.GroupKeys) do exported[key] = true end
	for _, key in ipairs(container.__order) do
		check(exported[key], "B GroupKeys exports " .. key)
	end

	for _, mode in ipairs({ "ALL", "SMART", "MINE" }) do
		display:Configure(TargetConfig(mode))
		local base = container.__groups.AzeriteHarmful.filter
		check(base == (mode == "ALL" and "HARMFUL" or "HARMFUL|PLAYER"), "B " .. mode .. " base filter", base)
		for _, key in ipairs(smartKeys) do
			local expected = mode == "SMART" and 8 or 0
			check(container.__maxCounts[key] == expected, "B " .. mode .. " " .. key .. " count", container.__maxCounts[key])
		end
		for index, debuff in ipairs(DEBUFFS) do
			local takers = Visible(container, AuraData(index))
			check(#takers <= 1, "B " .. mode .. " " .. debuff.name .. " in one group at most", table.concat(takers, ","))
			check((#takers == 1) == EXPECTED[mode][index], "B " .. mode .. " " .. debuff.name .. " visible",
				#takers == 1)
		end
	end

	-- A player row (no smartDebuffs) keeps one harmful group showing everything.
	local player = api.Create(NewRegion("Frame"), {
		width = 300, height = 80, size = 36, spacingX = 4, spacingY = 4, initialAnchor = "BOTTOMLEFT",
		growthX = "RIGHT", growthY = "UP", maxBuffs = 16, maxDebuffs = 16
	})
	local playerContainer = player.playerContainer
	check(playerContainer.__groups.AzeriteHarmfulNPC == nil, "B player row has no smart groups")
	player:Configure({ size = 36, spacingX = 4, spacingY = 4, initialAnchor = "BOTTOMLEFT", growthX = "RIGHT",
		growthY = "UP", maxBuffs = 16, maxDebuffs = 16, debuffFilter = "SMART" })
	check(playerContainer.__groups.AzeriteHarmful.filter == "HARMFUL", "B player row ignores SMART",
		playerContainer.__groups.AzeriteHarmful.filter)
end

-- A client that refuses "!PLAYER": no smart groups, and SMART shows everything instead of only yours.
do
	negationSupported = false
	local api = LoadContainers()
	local display = NewTarget(api)
	local container = display.container
	check(container.__groups.AzeriteHarmfulNPC == nil, "B no-negation client adds no smart groups")
	display:Configure(TargetConfig("SMART"))
	check(container.__groups.AzeriteHarmful.filter == "HARMFUL", "B no-negation SMART falls back to ALL",
		container.__groups.AzeriteHarmful.filter)
	display:Configure(TargetConfig("MINE"))
	check(container.__groups.AzeriteHarmful.filter == "HARMFUL|PLAYER", "B no-negation MINE still works",
		container.__groups.AzeriteHarmful.filter)
	negationSupported = true
end

print(("Target debuff filter: %d checks, %d failures (offline only)"):format(checks, failures))
if (failures > 0) then os.exit(1) end

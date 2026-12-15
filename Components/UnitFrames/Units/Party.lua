--[[

	The MIT License (MIT)

	Copyright (c) 2026 Lars Norberg
	Copyright (c) 2026 Jonas "JuNNeZ" Andersen (JuNNeZ Edition modifications)

	Permission is hereby granted, free of charge, to any person obtaining a copy
	of this software and associated documentation files (the "Software"), to deal
	in the Software without restriction, including without limitation the rights
	to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
	copies of the Software, and to permit persons to whom the Software is
	furnished to do so, subject to the following conditions:

	The above copyright notice and this permission notice shall be included in all
	copies or substantial portions of the Software.

	THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
	IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
	FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
	AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
	LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
	OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
	SOFTWARE.

--]]
local _, ns = ...
local oUF = ns.oUF

local PartyFrameMod = ns:NewModule("PartyFrames", ns.UnitFrameModule, "LibMoreEvents-1.0", "AceHook-3.0")
local L = LibStub("AceLocale-3.0"):GetLocale((...))
local API = ns.API

-- Lua API
local ipairs = ipairs
local math_abs = math.abs
local math_ceil = math.ceil
local math_floor = math.floor
local math_max = math.max
local math_min = math.min
local math_pi = math_pi
local next = next
local select = select
local string_gsub = string.gsub
local string_match = string.match
local string_upper = string.upper
local table_concat = table.concat
local table_insert = table.insert
local table_sort = table.sort
local type = type
local unpack = unpack

-- GLOBALS: InCombatLockdown, RegisterAttributeDriver, UnregisterAttributeDriver
-- GLOBALS: UnitGroupRolesAssigned, UnitGUID, UnitIsUnit, SetPortraitTexture
-- GLOBALS: GetNumGroupMembers, GetRaidRosterInfo, UnitInRaid, IsInRaid
-- GLOBALS: GetTime, C_Timer, UIParent, LibStub

-- Addon API
local Colors = ns.Colors
local GetMedia = ns.API.GetMedia
local GetFont = ns.API.GetFont

local Units = {}
local PetUnits = {} -- party pet buttons (PartyPet.xml), styled by PartyPet_Style
local PARTY_PET_TEMPLATE = "AzeriteUI5JuNNeZPartyPetTemplate"
local PARTY_BUTTON_TEMPLATE = "SecureUnitButtonTemplate, SecureHandlerStateTemplate, SecureHandlerEnterLeaveTemplate, PingableUnitFrameTemplate, " .. PARTY_PET_TEMPLATE
local TESTMODE --= true
local PARTY_GROUP_BY = "GROUP"
local PARTY_GROUPING_ORDER = "1,2,3,4,5,6,7,8"
local defaults = { profile = ns:Merge({

	enabled = true,

	useInParties = true, -- show in non-raid parties
	useInRaid5 = false, -- show in raid groups of 1-5 players
	useInRaid10 = false, -- show in raid groups of 6-10 players
	useInRaid25 = false, -- show in raid groups of 11-25 players
	useInRaid40 = false, -- show in raid groups of 26-40 players

	showAuras = true,
	showPriorityDebuff = true,
	bossDebuffsDispellableOnly = false, -- the big icon shows boss debuffs only when you can remove them
	showRaidTargetIcons = true,
	showMythicPlusRating = false,
	showPartyPets = false, -- a small health bar for each member's pet, under its owner
	partyPetPosition = "BOTTOM", -- BOTTOM, TOP, LEFT, RIGHT of the owner's frame
	partyPetOffsetX = 0, -- added to the side's own 2px gap
	partyPetOffsetY = 0,
	partyPetHiddenClasses = {}, -- [classFile] = true: no pet button for owners of that class
	showPlayerInParty = false,
	showPlayerInRaid = false,
	useRangeIndicator = false,
	rangeIndicatorRange = 40, -- fade distance in yards, 40 uses the game's own group check
	usePortraitSpecIcons = false,
	useClassColors = true,
	useBlizzardHealthColors = false,
	useClassColorOnMouseoverOnly = false,
	AuraSize = 30,
	AurasMaxCols = 0, -- auras per row, 0 = as many as the layout's aura box fits
	AurasSpacingX = 4,
	AurasSpacingY = 4,
	AurasGrowthX = "RIGHT",
	AurasGrowthY = "DOWN",
	AurasInitialAnchor = "TOPLEFT",
	partyAuraDebuffScale = 100,
	partyAuraRowGap = 6,
	partyAuraCompact = false,
	partyAuraUseStockBehavior = true,
	partyAuraShowDispellableDebuffs = true,
	partyAuraOnlyDispellableDebuffs = false,
	partyAuraShowBossAndImportantDebuffs = true,
	partyAuraShowOtherDebuffs = true,
	partyAuraShowHelpfulExternals = true,
	partyAuraShowHelpfulRaidBuffs = true,
	partyAuraShowHelpfulShortBuffs = true,
	partyAuraGlowDispellableDebuffs = true,

	point = "LEFT", -- anchor point of unitframe, group members within column grow opposite
	xOffset = 0, -- horizontal offset within the same column
	yOffset = 0, -- vertical offset within the same column

	sortBy = "GROUP", -- GROUP, CLASS, ROLE, NAME - see Components/UnitFrames/GroupSorting.lua
	sortDir = "ASC", -- ASC, DESC

	unitsPerColumn = 5, -- maximum units per column
	maxColumns = 1, -- should be 5/unitsPerColumn
	columnSpacing = 0, -- spacing between columns
	columnAnchorPoint = "TOP" -- anchor point of column, columns grow opposite

}, ns.MovableModulePrototype.defaults) }

local validHeaderPoints = {
	TOP = true,
	BOTTOM = true,
	LEFT = true,
	RIGHT = true,
	TOPLEFT = true,
	TOPRIGHT = true,
	BOTTOMLEFT = true,
	BOTTOMRIGHT = true
}

local GetSanitizedHeaderProfile = function(profile)
	local db = profile or defaults.profile
	if (ns.LayoutPresets) then db = ns.LayoutPresets:GetHeaderProfile("PartyFrames", db) end
	local fallback = defaults.profile

	return {
		point = (type(db.point) == "string" and validHeaderPoints[db.point] and db.point) or fallback.point or "LEFT",
		xOffset = (type(db.xOffset) == "number" and db.xOffset) or fallback.xOffset or 0,
		yOffset = (type(db.yOffset) == "number" and db.yOffset) or fallback.yOffset or 0,
		unitsPerColumn = (type(db.unitsPerColumn) == "number" and db.unitsPerColumn > 0 and db.unitsPerColumn) or fallback.unitsPerColumn or 5,
		maxColumns = (type(db.maxColumns) == "number" and db.maxColumns > 0 and db.maxColumns) or fallback.maxColumns or 1,
		columnSpacing = (type(db.columnSpacing) == "number" and db.columnSpacing) or fallback.columnSpacing or 0,
		columnAnchorPoint = (type(db.columnAnchorPoint) == "string" and validHeaderPoints[db.columnAnchorPoint] and db.columnAnchorPoint) or fallback.columnAnchorPoint or "TOP"
	}
end

-- 5.3.89 and earlier had one showPlayer covering both contexts. Split it in place
-- rather than bumping SETTINGS_VERSION, which resets every profile wholesale.
-- The key is gone from the defaults, so a profile only carries it if the player
-- once changed it away from the old default.
local MigrateShowPlayer = function(profile)
	if (profile and profile.showPlayer ~= nil) then
		profile.showPlayerInParty = profile.showPlayer
		profile.showPlayerInRaid = profile.showPlayer
		profile.showPlayer = nil
	end
end

local GetActiveGroupFilter = function()
	local defaultFilter = PARTY_GROUPING_ORDER
	if (not IsInRaid() or GetNumGroupMembers() <= 0) then
		return defaultFilter
	end

	local playerRaidIndex = UnitInRaid("player")
	if (not playerRaidIndex) then
		return defaultFilter
	end

	local _, _, subgroup = GetRaidRosterInfo(playerRaidIndex)
	if (type(subgroup) == "number" and subgroup >= 1 and subgroup <= 8) then
		return tostring(subgroup)
	end

	return defaultFilter
end

-- Blizzard's secure group header only honours its showPlayer attribute while it is
-- drawing party tokens. Inside a raid it walks raid1-40 instead, and nothing in that
-- branch can drop a single unit, which is why hiding yourself worked in a party but
-- never in the raid sizes these frames can be set to appear in. The header's name list
-- is the one remaining way to hand it an explicit set of units to draw.
local GetSubgroupNameListWithoutPlayer = function(profile)
	if (not IsInRaid()) then return end

	local numMembers = GetNumGroupMembers()
	if (not ns.API.IsSafeNumber(numMembers) or numMembers < 1) then return end

	local playerIndex, playerSubgroup
	for i = 1, numMembers do
		if (ns.API.SafeUnitIsUnit("raid"..i, "player")) then
			local _, _, subgroup = GetRaidRosterInfo(i)
			playerIndex = i
			-- Same fallback as GetActiveGroupFilter. Instanced PvP has been known to
			-- report an unusable subgroup, and there the whole raid is the group anyway.
			if (ns.API.IsSafeNumber(subgroup) and subgroup >= 1 and subgroup <= 8) then
				playerSubgroup = subgroup
			end
			break
		end
	end

	if (not playerIndex) then return end

	local entries = {}
	for i = 1, numMembers do
		if (i ~= playerIndex) then
			local name, _, subgroup = GetRaidRosterInfo(i)
			if (ns.API.IsSafeString(name) and (not playerSubgroup or (ns.API.IsSafeNumber(subgroup) and subgroup == playerSubgroup))) then
				-- rosterName is kept separate from the name the sorter reads: this one
				-- carries the realm suffix, which is what the header matches against.
				table_insert(entries, { unit = "raid"..i, index = i, rosterName = name })
			end
		end
	end

	-- Always built ascending. The header's own sortDir reverses it from here, and
	-- reversing twice would cancel out.
	entries = ns.GroupSorting.SortEntries(entries, ns.GroupSorting.SanitizeMode(profile and profile.sortBy), "ASC")

	local names = {}
	for _, entry in ipairs(entries) do
		table_insert(names, entry.rosterName)
	end

	-- An empty string still sends the header down the name list branch, which is what
	-- we want when nobody but the player is left in the group: draw nothing.
	return table_concat(names, ",")
end

-- The header reads its name list only while neither a group nor a role filter is set,
-- so the two have to be written together or the frames keep drawing the old set.
local ApplyGroupFilterAttributes = function(header, profile)
	local nameList
	if (not TESTMODE and profile and profile.showPlayerInRaid == false) then
		nameList = GetSubgroupNameListWithoutPlayer(profile)
	end

	-- Write the attribute being turned on before the one being turned off. Every
	-- SetAttribute reruns SecureGroupHeader_Update, and a moment with neither set
	-- makes the header fall back to "1,2,3,4,5,6,7,8" and draw the first five members
	-- of the whole raid for that pass. With both set the group filter wins, which is
	-- the set already on screen.
	if (nameList) then
		header:SetAttribute("nameList", nameList)
		-- The name list branch honours no grouping at all, so the sort order has to
		-- ride on the list itself. NAMELIST is the sort method that reads it back.
		-- GroupSorting.ApplyToHeader owns this attribute in every other case, and it
		-- always runs ahead of this call.
		header:SetAttribute("sortMethod", "NAMELIST")
		header:SetAttribute("groupFilter", nil)
	else
		header:SetAttribute("groupFilter", GetActiveGroupFilter())
		header:SetAttribute("nameList", nil)
	end
end

-- Generate module defaults on the fly
-- to recalculate default values relying on
-- changing factors like user interface scale.
PartyFrameMod.GenerateDefaults = function(self)
	defaults.profile.savedPosition = {
		scale = ns.API.GetEffectiveScale(),
		[1] = "TOPLEFT",
		[2] = 50 * ns.API.GetEffectiveScale(),
		[3] = -42 * ns.API.GetEffectiveScale()
	}
	return defaults
end

-- Utility Functions
--------------------------------------------
-- Simplify the tagging process a little.
local prefix = function(msg)
	return string_gsub(msg, "*", ns.Prefix)
end

local GetPartyAuraProfile = function()
	return PartyFrameMod.presetSettings or PartyFrameMod.db and PartyFrameMod.db.profile or defaults.profile
end

local GetPartyAuraSetting = function(profile, key, fallback)
	if (profile and profile[key] ~= nil) then
		return profile[key]
	end
	return fallback
end

-- The same clamp PartyPostUpdateButton applies to the scanning element's debuffs.
local GetPartyDebuffScale = function(profile)
	local scale = 1
	if (profile and type(profile.partyAuraDebuffScale) == "number") then
		scale = profile.partyAuraDebuffScale / 100
	end
	if (scale < .5) then
		scale = .5
	elseif (scale > 2) then
		scale = 2
	end
	return scale
end

-- Retain old relative sizing until the player chooses an independent debuff size.
local GetPartyDebuffSize = function(profile, buffSize)
	local size = profile and profile.partyAuraDebuffSize
	if (type(size) ~= "number") then
		size = buffSize * GetPartyDebuffScale(profile)
	end
	return math_floor(math_max(9, math_min(84, size)) + .5)
end

-- The native aura row cannot run PartyAuraFilter, which reads aura data in Lua that
-- the client withholds during combat. It is built from categories the client sorts
-- instead (CreateForGroupUnit in PlayerAuraContainers.lua), and the party options
-- switch those on and off here. Stock behavior shows every category. The two "short"
-- limits are the scanning filter's: under 61 seconds helpful, 301 seconds harmful.
local PARTY_SHORT_HELPFUL_DURATION = 60
local PARTY_SHORT_HARMFUL_DURATION = 301

local GetPartyNativeAuraOptions = function(profile)
	local stock = GetPartyAuraSetting(profile, "partyAuraUseStockBehavior", true) and true or false
	local Show = function(key)
		return stock or (GetPartyAuraSetting(profile, key, true) and true or false)
	end
	local onlyDispellable = (not stock) and (GetPartyAuraSetting(profile, "partyAuraOnlyDispellableDebuffs", false) and true or false)
	local showRaidBuffs = Show("partyAuraShowHelpfulRaidBuffs")
	local showShortBuffs = Show("partyAuraShowHelpfulShortBuffs")

	return {
		-- Your own castable buffs, HoTs included, drawn ahead of everything else. With
		-- "Show Helpful Raid Buffs" on and "Show Short Helpful Buffs" off the group
		-- leaves out your RAID_IN_COMBAT auras, the flag that puts your HoTs on raid
		-- frames ("Combine with Player & Helpful to return self-cast HoTs", while RAID
		-- alone is any buff you can apply, AuraUtil.AuraFilters): Fortitude-style raid
		-- buffs stay, Renewing Mist-style upkeep goes (FixLog 2026-11-13). Short alone
		-- caps the group at 60 seconds; both on take all of yours.
		showOwn = showRaidBuffs or showShortBuffs,
		ownMaxDuration = (showShortBuffs and not showRaidBuffs) and PARTY_SHORT_HELPFUL_DURATION or nil,
		ownSkipRaidInCombat = (showRaidBuffs and not showShortBuffs) and true or false,
		-- "Only Show Dispellable Debuffs" leaves the narrowing to Blizzard's own
		-- dispellable-only mode, which files your dispellable non-boss debuffs as
		-- Debuff, not Dispel (AuraUtil.ProcessAura, NonBossRaidDebuff), so they come
		-- through the "other" group there. Each switch still has the last word: with
		-- Show Dispellable Debuffs off the row carries no dispellables in either mode,
		-- and the centre priority icon keeps showing them (Neil, FixLog 2026-11-13).
		showDispel = Show("partyAuraShowDispellableDebuffs"),
		showBoss = Show("partyAuraShowBossAndImportantDebuffs"),
		showOther = (onlyDispellable and Show("partyAuraShowDispellableDebuffs")) or ((not onlyDispellable) and Show("partyAuraShowOtherDebuffs")),
		otherMaxDuration = (not stock and not onlyDispellable) and PARTY_SHORT_HARMFUL_DURATION or nil,
		onlyDispellable = onlyDispellable,
		showExternal = Show("partyAuraShowHelpfulExternals"),
		showRaid = showRaidBuffs
	}
end

local GetPartyAuraLayoutValue = function(profile, key, fallback)
	local value = GetPartyAuraSetting(profile, key, fallback)
	return (value ~= nil) and value or fallback
end

local GetPartyAuraPerRow = function(config, profile)
	local cols = GetPartyAuraSetting(profile, "AurasMaxCols", 0)
	if (type(cols) == "number" and cols >= 1) then
		return math_floor(cols + .5)
	end
	local size = (config and config.AuraSize) or 30
	local spacing = (config and config.AuraSpacing) or 4
	local frameWidth = config and config.AurasSize and config.AurasSize[1]
	if (type(frameWidth) ~= "number" or frameWidth <= 0) then
		return 3
	end
	local denom = size + spacing
	if (denom <= 0) then
		return 3
	end
	return math_max(1, math_floor(((frameWidth + spacing) / denom) + .5))
end

local CreateHealthColors = function(useBlizzardColors)
	local colors = {}
	for key, value in pairs(ns.Colors) do
		colors[key] = value
	end

	local source = useBlizzardColors and oUF.colors or ns.Colors
	colors.health = useBlizzardColors and source.health or ns.Colors.green
	colors.class = source.class
	colors.reaction = source.reaction

	return colors
end

local ApplyHealthColorMode = function(frame, profile)
	if (not frame or not frame.Health) then
		return
	end

	local health = frame.Health
	local useClassColors = not (profile and profile.useClassColors == false)
	local onlyOnMouseover = useClassColors and profile and profile.useClassColorOnMouseoverOnly
	local showClassColors = useClassColors and ((not onlyOnMouseover) or frame.__AzeriteUI_HealthColorMouseOver)
	local useBlizzardColors = useClassColors and profile and profile.useBlizzardHealthColors

	frame.colors = CreateHealthColors(useBlizzardColors)
	health.colorClass = showClassColors and true or false
	health.colorClassPet = showClassColors and true or false
	health.colorReaction = showClassColors and true or false
	health.colorHealth = true

	if (health.ForceUpdate) then
		health:ForceUpdate()
	end
end

local UpdateMouseoverHealthColor = function(frame, profile, isMouseOver)
	frame.__AzeriteUI_HealthColorMouseOver = isMouseOver and true or false
	ApplyHealthColorMode(frame, profile)
end

-- Where a pet sits on its owner: { pet point, owner point, x, y } before the user's
-- offsets. Left and right line up with the owner's health bar row.
local PARTY_PET_POINTS = {
	BOTTOM = { "TOP", "BOTTOM", 0, -2 },
	TOP = { "BOTTOM", "TOP", 0, 2 },
	LEFT = { "BOTTOMRIGHT", "BOTTOMLEFT", -2, 4 },
	RIGHT = { "BOTTOMLEFT", "BOTTOMRIGHT", 2, 4 },
}

local GetPartyPetPosition = function(profile)
	local position = profile and profile.partyPetPosition
	return PARTY_PET_POINTS[position] and position or "BOTTOM"
end

local GetPartyPetOffsets = function(profile)
	local x = profile and profile.partyPetOffsetX
	local y = profile and profile.partyPetOffsetY
	return (type(x) == "number") and x or 0, (type(y) == "number") and y or 0
end

-- Moves a pet button on its owner. Secure: out of combat only (callers check).
local PlacePartyPet = function(pet, profile)
	local owner = pet:GetParent()
	local points = PARTY_PET_POINTS[GetPartyPetPosition(profile)]
	local x, y = GetPartyPetOffsets(profile)
	pet:ClearAllPoints()
	pet:SetPoint(points[1], owner, points[2], points[3] + x, points[4] + y)
end

-- True when the owner's class is switched off. An unknown, missing or secret class
-- never hides a pet.
local IsPartyPetOwnerHidden = function(pet, profile)
	local hidden = profile and profile.partyPetHiddenClasses
	if (type(hidden) ~= "table") or (not next(hidden)) then
		return false
	end
	local owner = pet:GetParent()
	local unit = owner and (owner.unit or (owner.GetAttribute and owner:GetAttribute("unit")))
	if (type(unit) ~= "string") then
		return false
	end
	local _, class = UnitClass(unit)
	if (type(class) ~= "string") or ((type(issecretvalue) == "function") and issecretvalue(class)) then
		return false
	end
	return hidden[class] == true
end

-- The /lock pet mover's arithmetic, in UIParent units from its bottom left. `scale`
-- turns party units into UIParent units (the owner's effective scale over UIParent's).
local PARTY_PET_FRACTIONS = {
	TOP = { .5, 1 }, BOTTOM = { .5, 0 }, BOTTOMLEFT = { 0, 0 }, BOTTOMRIGHT = { 1, 0 }
}
local PARTY_PET_OFFSET_LIMIT = 150 -- the /az sliders' range

-- Bottom left of a pet at offset 0, on an owner at left, bottom, width, height.
local GetPartyPetBaseRect = function(profile, left, bottom, width, height, petWidth, petHeight, scale)
	local points = PARTY_PET_POINTS[GetPartyPetPosition(profile)]
	local petFraction, ownerFraction = PARTY_PET_FRACTIONS[points[1]], PARTY_PET_FRACTIONS[points[2]]
	local x = left + width * ownerFraction[1] + points[3] * scale
	local y = bottom + height * ownerFraction[2] + points[4] * scale
	return x - petWidth * petFraction[1], y - petHeight * petFraction[2]
end

-- The offsets that put a pet's bottom left at left, bottom: whole party units, within
-- the sliders' range.
local GetPartyPetOffsetsAt = function(left, bottom, baseLeft, baseBottom, scale)
	local convert = function(distance)
		local value = math_floor(distance / scale + .5)
		return math_max(-PARTY_PET_OFFSET_LIMIT, math_min(PARTY_PET_OFFSET_LIMIT, value))
	end
	return convert(left - baseLeft), convert(bottom - baseBottom)
end

local ApplyPartyAuraLayout = function(frame)
	if (not frame or not frame.Auras) then
		return
	end

	local config = ns.GetConfig("PartyFrames")
	local profile = GetPartyAuraProfile()
	local auras = frame.Auras
	local auraSize = GetPartyAuraLayoutValue(profile, "AuraSize", config.AuraSize or 30)
	local harmfulSize = GetPartyDebuffSize(profile, auraSize)
	if (profile and type(profile.partyAuraDebuffSize) ~= "number") then
		profile.partyAuraDebuffSize = harmfulSize
	end
	local spacingX = GetPartyAuraLayoutValue(profile, "AurasSpacingX", config.AurasSpacingX or config.AuraSpacing or 4)
	local spacingY = GetPartyAuraLayoutValue(profile, "AurasSpacingY", config.AurasSpacingY or config.AuraSpacing or 4)
	local rowGap = GetPartyAuraLayoutValue(profile, "partyAuraRowGap", 6)
	rowGap = type(rowGap) == "number" and math_max(0, math_min(160, rowGap)) or 6
	local growthX = GetPartyAuraLayoutValue(profile, "AurasGrowthX", config.AurasGrowthX or "RIGHT")
	local growthY = GetPartyAuraLayoutValue(profile, "AurasGrowthY", config.AurasGrowthY or "DOWN")
	local growsDown = growthY == "DOWN"
	local startEdge = growsDown and "TOP" or "BOTTOM"
	local initialAnchor = startEdge .. (growthX == "LEFT" and "RIGHT" or "LEFT")
	local frameEdge = growsDown and "BOTTOM" or "TOP"
	local frameGap = growsDown and -config.AurasFrameGap or config.AurasFrameGap
	-- An aura row on the pet's side starts past the pet row while pets are on, whether
	-- or not this member has a pet, so the row does not jump on a summon.
	local partyProfile = PartyFrameMod and PartyFrameMod.db and PartyFrameMod.db.profile
	if (frame.PartyPet and partyProfile and partyProfile.showPartyPets) then
		local petSide = GetPartyPetPosition(partyProfile)
		local _, petY = GetPartyPetOffsets(partyProfile)
		local rowHeight = config.PartyPetRowHeight or 28
		if (growsDown and petSide == "BOTTOM") then
			frameGap = frameGap - rowHeight - math_max(0, -petY)
		elseif ((not growsDown) and petSide == "TOP") then
			frameGap = frameGap + rowHeight + math_max(0, petY)
		end
	end
	local perRow = GetPartyAuraPerRow(config, profile)
	local numTotal = config.AurasNumTotal or 6
	local rows = math_max(1, math_ceil(numTotal / perRow))
	local buffWidth = perRow * auraSize + (perRow - 1) * spacingX
	local compact = GetPartyAuraSetting(profile, "partyAuraCompact", false) == true
	local lineSize = math_max(auraSize, harmfulSize)
	local width = compact and (perRow * lineSize + (perRow - 1) * spacingX) or buffWidth
	local height = compact and (2 * rows * (lineSize + spacingY) - spacingY)
		or (rows * (auraSize + harmfulSize + 2 * spacingY))

	auras:SetSize(width, height)
	auras:ClearAllPoints()
	auras:SetPoint(startEdge, frame, frameEdge, 0, frameGap)
	auras.size = auraSize
	auras.spacing = config.AuraSpacing or 4
	auras.numTotal = numTotal
	auras.initialAnchor = initialAnchor
	auras.spacingX = spacingX
	auras.spacingY = spacingY
	auras.growthX = growthX
	auras.growthY = growthY
	auras.maxCols = perRow
	auras.partyBuffSize = auraSize
	auras.partyDebuffSize = harmfulSize
	auras.partyAuraRowGap = rowGap
	auras.partyAuraCompactWidth = compact and width or nil
	auras["spacing-x"] = spacingX
	auras["spacing-y"] = spacingY
	auras["growth-x"] = growthX
	auras["growth-y"] = growthY

	for _, key in ipairs({ "NativeAuras", "NativeDebuffs" }) do
		local native = frame[key]
		if (native) then
			local harmful = key == "NativeDebuffs"
			local size = harmful and harmfulSize or auraSize
			local combined = compact and not harmful
			local nativeWidth = combined and width or (perRow * size + (perRow - 1) * spacingX)
			local nativeHeight = combined and height or (rows * size + (rows - 1) * spacingY)
			native:SetSize(nativeWidth, nativeHeight)
			native:ClearAllPoints()
			if (harmful) then
				-- Start after one buff row. Extra room for wrapped buffs is adjustable.
				local offset = auraSize + rowGap
				native:SetPoint(initialAnchor, frame.NativeAuras, initialAnchor, 0, growsDown and -offset or offset)
			else
				native:SetPoint(startEdge, frame, frameEdge, 0, frameGap)
			end
			local nativeOptions = GetPartyNativeAuraOptions(profile)
			-- Both displays stay available while auras are on. Switch their groups
			-- through the native config so neither display needs a Show/Hide in combat.
			if (harmful == compact) then
				nativeOptions.showDispel = false
				nativeOptions.showBoss = false
				nativeOptions.showOther = false
			end
			nativeOptions.size = auraSize
			nativeOptions.harmfulSize = harmfulSize
			nativeOptions.spacingX = spacingX
			nativeOptions.spacingY = spacingY
			nativeOptions.initialAnchor = initialAnchor
			nativeOptions.growthX = growthX
			nativeOptions.growthY = growthY
			nativeOptions.maxAuras = numTotal
			native:Configure(ns.PlayerAuraContainers.BuildGroupFrameConfig(nativeOptions))
		end
	end
end

-- Match the native flow's available width when scanning is the fallback.
local PartyAura_SetCompactPosition = function(element, to)
	local width = element.partyAuraCompactWidth + 1
	local spacingX, spacingY = element.spacingX, element.spacingY
	local xSign = element.growthX == "LEFT" and -1 or 1
	local ySign = element.growthY == "DOWN" and -1 or 1
	local x, y, rowHeight = 0, 0, 0
	for i = 1, to do
		local button = element[i]
		if (button and button:IsShown()) then
			local size = button.isHarmful and element.partyDebuffSize or element.partyBuffSize
			if (x > 0 and x + size > width) then
				x, y, rowHeight = 0, y + rowHeight + spacingY, 0
			end
			button:SetScale(1)
			button:SetSize(size, size)
			button:ClearAllPoints()
			button:SetPoint(element.initialAnchor, element, element.initialAnchor, x * xSign, y * ySign)
			x = x + size + spacingX
			rowHeight = math_max(rowHeight, size)
		end
	end
end

-- Scanning fallback: reserve separate rows even when the chosen sort interleaves
-- buffs and debuffs. Only addon-owned, non-secure aura buttons are positioned here.
local PartyAura_SetPosition = function(element, from, to)
	if (element.partyAuraCompactWidth) then
		return PartyAura_SetCompactPosition(element, to)
	end
	local buffs = 0
	for i = 1, to do
		local button = element[i]
		if (button and button:IsShown() and not button.isHarmful) then buffs = buffs + 1 end
	end
	local cols = element.maxCols or 3
	local buffSize, debuffSize = element.partyBuffSize, element.partyDebuffSize
	local spacingX, spacingY = element.spacingX or 4, element.spacingY or 4
	local buffRows = math_ceil(buffs / cols)
	local debuffOffset = buffRows > 0 and (buffRows * buffSize + (buffRows - 1) * spacingY + (element.partyAuraRowGap or 6)) or 0
	local helpful, harmful = 0, 0
	local xSign = element.growthX == "LEFT" and -1 or 1
	local ySign = element.growthY == "DOWN" and -1 or 1
	for i = 1, to do
		local button = element[i]
		if (button and button:IsShown()) then
			local isHarmful = button.isHarmful
			local index = isHarmful and harmful or helpful
			local size = isHarmful and debuffSize or buffSize
			local offset = isHarmful and debuffOffset or 0
			button:SetScale(1)
			button:SetSize(size, size)
			button:ClearAllPoints()
			button:SetPoint(element.initialAnchor, element, element.initialAnchor,
				(index % cols) * (size + spacingX) * xSign,
				(offset + math_floor(index / cols) * (size + spacingY)) * ySign)
			if (isHarmful) then harmful = harmful + 1 else helpful = helpful + 1 end
		end
	end
end

-- The game's own filter decides what is dispellable (API.GetPlayerDispellableDebuff),
-- and the colour may be secret, so it only ever goes to SetVertexColor. The old
-- per-spec table and secret dispel names left the glow dark in combat (FixLog
-- 2026-10-16); testing that colour with `if (r)` would raise on a secret (FixLog
-- 2026-10-20), so API.UpdateDispelHighlight decides on the aura ID alone.
local AuraHighlight_Update = function(self, event, unit, ...)
	if (unit and unit ~= self.unit) then return end

	local element = self.AuraHighlight
	if (not element) then
		return
	end

	local profile = GetPartyAuraProfile()
	if (not GetPartyAuraSetting(profile, "partyAuraGlowDispellableDebuffs", true)) then
		element:Hide()
		return
	end

	if (not self.unit) then
		element:Hide()
		return
	end
	API.UpdateDispelHighlight(element, self.unit, .95)
end

local HasPartyDisplayText = function(value)
	if (value == nil) then
		return false
	end
	if (issecretvalue and issecretvalue(value)) then
		return true
	end
	return (type(value) == "string" and value ~= "")
end

local IsPartyUnitInjured = function(frame)
	local health = frame and frame.Health
	if (not health) then
		return false
	end
	local cur = health.safeCur or health.cur
	local max = health.safeMax or health.max
	if (type(cur) == "number" and type(max) == "number" and max > 0) then
		return cur < max
	end
	local percent = health.safePercent
	return (type(percent) == "number" and percent < 100) and true or false
end

local UpdatePartyHealthTextVisibility = function(frame)
	local health = frame and frame.Health
	if (not health) then
		return
	end
	local healthValue = health.Value
	local healthPercent = health.Percent
	if (not healthValue or not healthPercent) then
		return
	end

	if (healthPercent.UpdateTag) then
		API.SafeCall("Party.HealthPercent.UpdateTag", healthPercent.UpdateTag, healthPercent)
	end

	local percentText
	local okText, text = API.TryCall(healthPercent.GetText, healthPercent)
	if (okText) then
		percentText = text
	end

	if (IsPartyUnitInjured(frame) and HasPartyDisplayText(percentText)) then
		healthValue:Hide()
		healthPercent:Show()
	else
		healthValue:Show()
		healthPercent:Hide()
	end
end

-- Sourced from FrameXML\SecureGroupHeaders.lua.
local getRelativePointAnchor = function(point)
	point = string_upper(point)
	if (point == "TOP") then
		return "BOTTOM", 0, -1
	elseif (point == "BOTTOM") then
		return "TOP", 0, 1
	elseif (point == "LEFT") then
		return "RIGHT", 1, 0
	elseif (point == "RIGHT") then
		return "LEFT", -1, 0
	elseif (point == "TOPLEFT") then
		return "BOTTOMRIGHT", 1, -1
	elseif (point == "TOPRIGHT") then
		return "BOTTOMLEFT", -1, -1
	elseif (point == "BOTTOMLEFT") then
		return "TOPRIGHT", 1, 1
	elseif (point == "BOTTOMRIGHT") then
		return "TOPLEFT", -1, 1
	end
	return "CENTER", 0, 0
end

local getOrderedHeaderChildren = function(header)
	local children = {}
	local seen = {}

	if (header and header.GetAttribute) then
		local index = 1
		while true do
			local child = header:GetAttribute("child" .. index)
			if (not child) then
				break
			end
			if (not seen[child]) then
				seen[child] = true
				table_insert(children, child)
			end
			index = index + 1
		end
	end

	if (#children == 0) then
		for i = 1, header:GetNumChildren() do
			local child = select(i, header:GetChildren())
			if (child and not seen[child] and (child.unit or (child.GetAttribute and child:GetAttribute("unit")))) then
				seen[child] = true
				table_insert(children, child)
			end
		end
	end

	table_sort(children, function(a, b)
		local aName = a:GetName() or ""
		local bName = b:GetName() or ""
		local aIndex = tonumber(string_match(aName, "(%d+)$")) or 0
		local bIndex = tonumber(string_match(bName, "(%d+)$")) or 0
		if (aIndex == bIndex) then
			return aName < bName
		end
		return aIndex < bIndex
	end)
	return children
end

-- Element Callbacks
--------------------------------------------
-- Forceupdate health prediction on health updates,
-- to assure our smoothed elements are properly aligned.
local Health_PostUpdate = function(element, unit, cur, max)
	local predict = element.__owner.HealthPrediction
	if (predict) then
		predict:ForceUpdate()
	end
	UpdatePartyHealthTextVisibility(element.__owner)
end

-- Update the health preview color on health color updates.
local Health_PostUpdateColor = function(element, unit, r, g, b)
	local preview = element.Preview
	if (preview and g) then
		preview:SetStatusBarColor(r * .7, g * .7, b * .7)
	end
end

-- This bar is only a health overlay; it has no failed/interrupted text to hold.
local CastOverlay_Hide = function(element)
	element:Hide()
end

-- Align our custom health prediction texture
-- based on the plugin's provided values.
local HealPredict_PostUpdate = function(element, unit, myIncomingHeal, otherIncomingHeal, absorb, healAbsorb, hasOverAbsorb, hasOverHealAbsorb, curHealth, maxHealth)
	if (myIncomingHeal == nil and element and element.values and element.values.GetIncomingHeals) then
		local _, playerHeal, otherHeal = element.values:GetIncomingHeals()
		local healAbsorbAmount = 0
		if (element.values.GetHealAbsorbs) then
			healAbsorbAmount = select(1, element.values:GetHealAbsorbs()) or 0
		end
		myIncomingHeal = playerHeal
		otherIncomingHeal = otherHeal
		healAbsorb = healAbsorbAmount
		curHealth = UnitHealth(unit)
		maxHealth = UnitHealthMax(unit)
	end
	myIncomingHeal = tonumber(myIncomingHeal) or 0
	otherIncomingHeal = tonumber(otherIncomingHeal) or 0
	healAbsorb = tonumber(healAbsorb) or 0
	curHealth = tonumber(curHealth) or 0
	maxHealth = tonumber(maxHealth) or 1
	if (ns.API.ShouldSkipPrediction(element, myIncomingHeal, otherIncomingHeal, absorb, healAbsorb, hasOverAbsorb, hasOverHealAbsorb, curHealth, maxHealth)) then
		return
	end

	local safeCur, safeMax = ns.API.GetSafeHealthForPrediction(element, curHealth, maxHealth)
	if (not safeCur or not safeMax) then
		ns.API.HidePrediction(element)
		return
	end
	curHealth, maxHealth = safeCur, safeMax

	local allIncomingHeal = myIncomingHeal + otherIncomingHeal
	local allNegativeHeals = healAbsorb
	local showPrediction, change

	if ((allIncomingHeal > 0) or (allNegativeHeals > 0)) and (maxHealth > 0) then
		local startPoint = curHealth/maxHealth

		-- Dev switch to test absorbs with normal healing
		--allIncomingHeal, allNegativeHeals = allNegativeHeals, allIncomingHeal

		-- Hide predictions if the change is very small, or if the unit is at max health.
		change = (allIncomingHeal - allNegativeHeals)/maxHealth
		if ((curHealth < maxHealth) and (change > (element.health.predictThreshold or .05))) then
			local endPoint = startPoint + change

			-- Crop heal prediction overflows
			if (endPoint > 1) then
				endPoint = 1
				change = endPoint - startPoint
			end

			-- Crop heal absorb overflows
			if (endPoint < 0) then
				endPoint = 0
				change = -startPoint
			end

			-- This shouldn't happen, but let's do it anyway.
			if (startPoint ~= endPoint) then
				showPrediction = true
			end
		end
	end

	if (showPrediction) then

		local preview = element.preview
		local growth = preview:GetGrowth()
		local _,max = preview:GetMinMaxValues()
		local value = preview:GetValue() / max
		local previewTexture = preview:GetStatusBarTexture()
		local previewWidth, previewHeight = preview:GetSize()
		local left, right, top, bottom = preview:GetTexCoord()
		local isFlipped = preview:IsFlippedHorizontally()

		if (growth == "RIGHT") then

			local texValue, texChange = value, change
			local rangeH

			rangeH = right - left
			texChange = change*value
			texValue = left + value*rangeH

			if (change > 0) then
				element:ClearAllPoints()
				element:SetPoint("BOTTOMLEFT", previewTexture, "BOTTOMRIGHT", 0, 0)
				element:SetSize(change*previewWidth, previewHeight)
				if (isFlipped) then
					element:SetTexCoord(texValue + texChange, texValue, top, bottom)
				else
					element:SetTexCoord(texValue, texValue + texChange, top, bottom)
				end
				element:SetVertexColor(0, .7, 0, .25)
				element:Show()

			elseif (change < 0) then
				element:ClearAllPoints()
				element:SetPoint("BOTTOMRIGHT", previewTexture, "BOTTOMRIGHT", 0, 0)
				element:SetSize((-change)*previewWidth, previewHeight)
				if (isFlipped) then
					element:SetTexCoord(texValue, texValue + texChange, top, bottom)
				else
					element:SetTexCoord(texValue + texChange, texValue, top, bottom)
				end
				element:SetVertexColor(.5, 0, 0, .75)
				element:Show()

			else
				element:Hide()
			end

		elseif (growth == "LEFT") then
			local texValue, texChange = value, change
			local rangeH

			rangeH = right - left
			texChange = change*value
			texValue = left + value*rangeH

			if (change > 0) then
				element:ClearAllPoints()
				element:SetPoint("BOTTOMRIGHT", previewTexture, "BOTTOMLEFT", 0, 0)
				element:SetSize(change*previewWidth, previewHeight)
				if (isFlipped) then
					element:SetTexCoord(texValue, texValue + texChange, top, bottom)
				else
					element:SetTexCoord(texValue + texChange, texValue, top, bottom)
				end
				element:SetVertexColor(0, .7, 0, .25)
				element:Show()

			elseif (change < 0) then
				element:ClearAllPoints()
				element:SetPoint("BOTTOMLEFT", previewTexture, "BOTTOMLEFT", 0, 0)
				element:SetSize((-change)*previewWidth, previewHeight)
				if (isFlipped) then
					element:SetTexCoord(texValue + texChange, texValue, top, bottom)
				else
					element:SetTexCoord(texValue, texValue + texChange, top, bottom)
				end
				element:SetVertexColor(.5, 0, 0, .75)
				element:Show()

			else
				element:Hide()
			end
		end
	else
		element:Hide()
	end

	if (element.absorbBar) then
		if (hasOverAbsorb and curHealth >= maxHealth) then
			absorb = UnitGetTotalAbsorbs(unit)
			if (absorb > maxHealth * .3) then
				absorb = maxHealth * .3
			end
			element.absorbBar:SetValue(absorb)
		end
	end

end

local Power_PostUpdate = function(element, unit, cur, min, max)

	local shouldShow = UnitIsConnected(unit) and not UnitIsDeadOrGhost(unit) --[[and element.displayType == Enum.PowerType.Mana]]

	if (not shouldShow or cur == 0 or max == 0) then
		element:SetAlpha(0)
	else
		element:SetAlpha(.75)
	end
end

-- Custom Group Role updater
local GroupRoleIndicator_Override = function(self, event)
	local element = self.GroupRoleIndicator

	--[[ Callback: GroupRoleIndicator:PreUpdate()
	Called before the element has been updated.

	* self - the GroupRoleIndicator element
	--]]
	if (element.PreUpdate) then
		element:PreUpdate()
	end

	local role = UnitGroupRolesAssigned(self.unit)
	-- A secret role (identity-restricted unit) hides the plate instead of indexing with it.
	if (issecretvalue and issecretvalue(role)) then
		role = nil
	end
	if (role and element[role]) then
		element.Icon:SetTexture(element[role])
		element:Show()
	else
		element:Hide()
	end

	--[[ Callback: GroupRoleIndicator:PostUpdate(role)
	Called after the element has been updated.

	* self - the GroupRoleIndicator element
	* role - the role as returned by [UnitGroupRolesAssigned](http://wowprogramming.com/docs/api/UnitGroupRolesAssigned.html)
	--]]
	if (element.PostUpdate) then
		return element:PostUpdate(role)
	end
end

local RefreshPartyNativeAuras = function(frame)
	if (not frame) then return end
	for _, key in ipairs({ "NativeAuras", "NativeDebuffs" }) do
		local display = frame[key]
		if (display and display.displayEnabled) then
			display:ForceUpdate()
		end
	end
end

local UsePartySpecPortraits = function()
	local module = PartyFrameMod
	local profile = module and module.db and module.db.profile
	return (profile and profile.usePortraitSpecIcons) and true or false
end

-- Make the portrait look better for offline or invisible units.
local Portrait_PostUpdate = function(element, unit, hasStateChanged)
	local available = element.state == true
	if (available and element.partyAuraUnitAvailable == false) then
		-- The unit token can stay the same when a visible member returns.
		RefreshPartyNativeAuras(element.__owner)
	end
	element.partyAuraUnitAvailable = available

	if (UsePartySpecPortraits() and ns.SpecIcons.ShowOnPortrait(element, unit)) then
		return
	end
	ns.SpecIcons.HideOnPortrait(element)
	if (not element.state) then
		element:ClearModel()
		if (not element.fallback2DTexture) then
			element.fallback2DTexture = element:CreateTexture()
			element.fallback2DTexture:SetDrawLayer("ARTWORK")
			element.fallback2DTexture:SetPoint("CENTER", 0, element.fallbackOffsetY)
			element.fallback2DTexture:SetSize(unpack(element.fallbackSize))
			-- The border has transparent corners; a square fallback leaks through them.
			local mask = element:CreateMaskTexture(nil, "ARTWORK")
			mask:SetAllPoints(element.fallback2DTexture)
			mask:SetTexture(GetMedia("actionbutton-mask-circular"))
			element.fallback2DTexture:AddMaskTexture(mask)
			element.fallback2DMask = mask
		end
		-- Use the addon mask as the only clip and the full source to limit zoom.
		SetPortraitTexture(element.fallback2DTexture, unit, true)
		element.fallback2DTexture:Show()
	else
		if (element.fallback2DTexture) then
			element.fallback2DTexture:Hide()
		end
		element:SetCamDistanceScale(element.distanceScale or 1)
		element:SetPortraitZoom(1)
		element:SetPosition(element.positionX or 0, element.positionY or 0, element.positionZ or 0)
		element:SetRotation(element.rotation and element.rotation*(2*math_pi)/180 or 0)
		element:ClearModel()
		element:SetUnit(unit)
		element.guid = UnitGUID(unit)
	end
	API.RefreshPortraitModelAlpha(element)
end

-- Update the border color of priority debuffs.
-- debuffType is nil when the game keeps it secret; the aura instance then gives the
-- colour through the dispel curve (values for the widget only).
local PriorityDebuff_PostUpdate = function(element, event, isVisible, name, icon, count, debuffType, duration, expirationTime, spellID, isBoss, isCustom, auraInstanceID, auraData)
	if (isVisible) then
		if (debuffType or not auraInstanceID) then
			local color = debuffType and Colors.debuff[debuffType] or Colors.debuff.none
			element.border:SetBackdropBorderColor(color[1], color[2], color[3])
		else
			element.border:SetBackdropBorderColor(API.GetDebuffTypeColor(element.__owner.unit, auraInstanceID, auraData))
		end
	end
end

-- Update targeting highlight outline
local TargetHighlight_Update = function(self, event, unit, ...)
	if (unit and unit ~= self.unit) then return end

	local element = self.TargetHighlight
	unit = unit or self.unit

	if (ns.API.SafeUnitIsUnit(unit, "target")) then
		element:SetVertexColor(unpack(element.colorTarget))
		element:Show()
	elseif (ns.API.SafeUnitIsUnit(unit, "focus")) then
		element:SetVertexColor(unpack(element.colorFocus))
		element:Show()
	else
		element:Hide()
	end
end

-- oUF sets Blizzard's own leader/guide and summon art on every update; put ours back.
local LeaderIndicator_PostUpdate = function(element)
	element:SetTexture(element.azeriteTexture)
	element:SetTexCoord(0, 1, 0, 1)
end

local SUMMON_PENDING = Enum and Enum.SummonStatus and Enum.SummonStatus.Pending or 1
local SUMMON_ACCEPTED = Enum and Enum.SummonStatus and Enum.SummonStatus.Accepted or 2

local SummonIndicator_PostUpdate = function(element, status)
	element:SetTexture(element.azeriteTexture)
	local color = (status == SUMMON_PENDING and element.colorPending)
		or (status == SUMMON_ACCEPTED and element.colorAccepted)
		or element.colorDeclined
	element:SetVertexColor(color[1], color[2], color[3])
end

-- The member's Mythic+ rating in the frame's top right corner, opposite the raid
-- marker, in the score's rarity colour. Off by default; nothing on Forever.
local MythicPlusRating_Update = function(self)
	local element = self.MythicPlusRating
	if (not element) then return end

	local profile = PartyFrameMod.db and PartyFrameMod.db.profile
	local unit = self.unit
	local score, color
	if (profile and profile.showMythicPlusRating and API.GetMythicPlusRating and unit) then
		score, color = API.GetMythicPlusRating(unit)
	end
	if (not score) then
		element:SetText("")
		element:Hide()
		return
	end

	element:SetText(string.format("%d", score))
	if (color and color.GetRGB) then
		element:SetTextColor(color:GetRGB())
	else
		element:SetTextColor(unpack(Colors.offwhite))
	end
	element:Show()
end

local UnitFrame_PostUpdate = function(self, event)
	TargetHighlight_Update(self)
	AuraHighlight_Update(self)
	UpdatePartyHealthTextVisibility(self)
	if (ns.PlayerAuraContainers and ns.PlayerAuraContainers.UpdateGroupFrameUnit) then
		ns.PlayerAuraContainers.UpdateGroupFrameUnit(self, event)
	end
	-- Full updates only (a new unit, a settings change); aura events would ask the
	-- rating again many times a second for a value that changes once per key.
	if (event) then
		MythicPlusRating_Update(self)
	end
end

local MythicPlusRating_OnEvent = function(self)
	MythicPlusRating_Update(self)
end

local UnitFrame_OnEvent = function(self, event, unit, ...)
	UnitFrame_PostUpdate(self)
end

-- Party pets: the pet button PartyPet.xml puts inside every party button. Its size,
-- anchor and unit come from the template, so nothing here is protected: the header
-- may build a button in combat. Health and name only; the owner's range fade
-- carries over, since the pet is the owner's child.
local PartyPet_Style = function(self, unit)
	local db = ns.GetConfig("PartyFrames")

	ns.UnitFrame.InitializeUnitFrame(self)
	ns.UnitFrame.RegisterGroupClicks(self)
	ns.UnitFrames[self] = true
	PetUnits[self] = true

	local health = self:CreateBar()
	health:DisableSmoothing(false)
	health:SetFrameLevel(health:GetFrameLevel() + 2)
	health:SetPoint(unpack(db.PartyPetHealthBarPosition))
	health:SetSize(unpack(db.PartyPetHealthBarSize))
	health:SetStatusBarTexture(db.HealthBarTexture)
	health:SetOrientation(db.HealthBarOrientation)
	health:SetSparkMap(db.HealthBarSparkMap)
	health.colorHealth = true
	health.colorDisconnected = true

	local backdrop = health:CreateTexture(nil, "BACKGROUND", nil, -1)
	backdrop:SetPoint(unpack(db.PartyPetHealthBackdropPosition))
	backdrop:SetSize(unpack(db.PartyPetHealthBackdropSize))
	backdrop:SetTexture(db.HealthBackdropTexture)
	backdrop:SetVertexColor(unpack(db.HealthBackdropColor))
	health.Backdrop = backdrop

	local preview = self:CreateBar(nil, health)
	preview:SetAllPoints(health)
	preview:SetFrameLevel(health:GetFrameLevel() - 1)
	preview:SetStatusBarTexture(db.HealthBarTexture)
	preview:SetOrientation(db.HealthBarOrientation)
	preview:SetSparkTexture("")
	preview:SetAlpha(0)
	preview:Hide()
	preview:DisableSmoothing(true)
	health.Preview = preview

	self.Health = health
	self.Health.Override = ns.API.UpdateHealth
	self.Health.PostUpdateColor = Health_PostUpdateColor

	local textFrame = CreateFrame("Frame", nil, health)
	textFrame:SetFrameLevel(health:GetFrameLevel() + 3)
	textFrame:SetAllPoints()

	local name = textFrame:CreateFontString(nil, "OVERLAY", nil, 1)
	name:SetPoint("CENTER", health, "CENTER", 0, 0)
	name:SetFontObject(db.PartyPetNameFont)
	name:SetTextColor(unpack(db.PartyPetNameColor))
	name:SetJustifyH("CENTER")
	name:SetJustifyV("MIDDLE")
	self:Tag(name, prefix("[*:Name(10,nil,nil,true)]"))
	self.Name = name

	-- Position, the on/off switch and the class filter. A button built in combat keeps
	-- the template's place and the header's unit watch until combat ends.
	if (InCombatLockdown()) then
		PartyFrameMod.needPetUpdate = true
		PartyFrameMod:RegisterEvent("PLAYER_REGEN_ENABLED", "OnEvent")
	else
		PartyFrameMod:UpdatePet(self)
	end
end

-- asPlayer: the player's own frame in party style (PlayerParty.lua, "Use Party Frame as
-- Player Frame"). It is not a header child, so it leaves out what only a group member
-- needs (aura row, range fade, Mythic+ rating) and stays out of this module's Units,
-- whose updates read the party profile; PlayerFrameParty drives it instead.
local style = function(self, unit, asPlayer)

	-- oUF styles the pet button inside each party button with this same style.
	if (not asPlayer) and (self:GetAttribute("unitsuffix") == "pet") then
		return PartyPet_Style(self, unit)
	end

	local db = ns.GetConfig("PartyFrames")

	-- Apply common scripts and member values.
	ns.UnitFrame.InitializeUnitFrame(self)
	ns.UnitFrame.RegisterGroupClicks(self)
	ns.UnitFrames[self] = true -- add to global registry
	if (not asPlayer) then
		Units[self] = true -- add to local registry
		-- The pet button from PartyPet.xml, if this button was built from it.
		for _, child in ipairs({ self:GetChildren() }) do
			if (child.GetAttribute and child:GetAttribute("unitsuffix") == "pet") then
				self.PartyPet = child
				break
			end
		end
		-- A new owner may be of a class whose pets are switched off.
		if (self.PartyPet) then
			self:HookScript("OnAttributeChanged", function(frame, name)
				if (name ~= "unit") then return end
				if (InCombatLockdown()) then
					PartyFrameMod.needPetUpdate = true
					PartyFrameMod:RegisterEvent("PLAYER_REGEN_ENABLED", "OnEvent")
				else
					PartyFrameMod:UpdatePet(frame.PartyPet)
				end
			end)
		end
	end

	-- Overlay for icons and text
	--------------------------------------------
	local overlay = CreateFrame("Frame", nil, self)
	overlay:SetFrameLevel(self:GetFrameLevel() + 7)
	overlay:SetAllPoints()

	self.Overlay = overlay

	-- Health
	--------------------------------------------
	local health = self:CreateBar()
	health:DisableSmoothing(false) -- Eases while /az -> Unit Frames -> Smooth health and power is on (UnitFrame.lua).
	health:SetFrameLevel(health:GetFrameLevel() + 2)
	health:SetPoint(unpack(db.HealthBarPosition))
	health:SetSize(unpack(db.HealthBarSize))
	health:SetStatusBarTexture(db.HealthBarTexture)
	health:SetOrientation(db.HealthBarOrientation)
	health:SetSparkMap(db.HealthBarSparkMap)
	health.predictThreshold = .01
	health.colorDisconnected = true
	health.colorClass = true
	health.colorClassPet = true
	health.colorReaction = true
	health.colorHealth = true

	self.Health = health
	self.Health.Override = ns.API.UpdateHealth
	self.Health.PostUpdate = Health_PostUpdate
	self.Health.PostUpdateColor = Health_PostUpdateColor
	if (not asPlayer) then
		self:HookScript("OnEnter", function(frame)
			UpdateMouseoverHealthColor(frame, PartyFrameMod.db and PartyFrameMod.db.profile or defaults.profile, true)
		end)
		self:HookScript("OnLeave", function(frame)
			UpdateMouseoverHealthColor(frame, PartyFrameMod.db and PartyFrameMod.db.profile or defaults.profile, false)
		end)
	end

	local healthOverlay = CreateFrame("Frame", nil, health)
	healthOverlay:SetFrameLevel(overlay:GetFrameLevel())
	healthOverlay:SetAllPoints()

	self.Health.Overlay = healthOverlay

	local healthBackdrop = health:CreateTexture(nil, "BACKGROUND", nil, -1)
	healthBackdrop:SetPoint(unpack(db.HealthBackdropPosition))
	healthBackdrop:SetSize(unpack(db.HealthBackdropSize))
	healthBackdrop:SetTexture(db.HealthBackdropTexture)
	healthBackdrop:SetVertexColor(unpack(db.HealthBackdropColor))

	self.Health.Backdrop = healthBackdrop

	local healthPreview = self:CreateBar(nil, health)
	healthPreview:SetAllPoints(health)
	healthPreview:SetFrameLevel(health:GetFrameLevel() - 1)
	healthPreview:SetStatusBarTexture(db.HealthBarTexture)
	healthPreview:SetOrientation(db.HealthBarOrientation)
	healthPreview:SetSparkTexture("")
		healthPreview:SetAlpha(0)
		healthPreview:Hide()
	healthPreview:DisableSmoothing(true)

	self.Health.Preview = healthPreview

	-- Health Prediction
	--------------------------------------------
	local healPredictFrame = CreateFrame("Frame", nil, health)
	healPredictFrame:SetFrameLevel(health:GetFrameLevel() + 2)

	local healPredict = healPredictFrame:CreateTexture(nil, "OVERLAY", nil, 1)
	healPredict:SetTexture(db.HealthBarTexture)
	healPredict.health = health
	healPredict.preview = healthPreview
	healPredict.maxOverflow = 1

	self.HealthPrediction = healPredict
	-- self.HealthPrediction.PostUpdate = HealPredict_PostUpdate -- Superseded in 5.7.0: Components/UnitFrames/HealthPrediction.lua draws prediction through the element's Override.
	self.HealthPrediction:SetAlpha(0)
	self.HealthPrediction:Hide()

	-- Cast Overlay
	--------------------------------------------
	local castbar = self:CreateBar()
	castbar:SetAllPoints(health)
	castbar:SetFrameLevel(self:GetFrameLevel() + 5)
	castbar:SetSparkMap(db.HealthBarSparkMap)
	castbar:SetStatusBarTexture(db.HealthBarTexture)
	ns.UnitFrame.ApplyCastOverlayColor(castbar, db.HealthCastOverlayColor) -- /az -> Unit Frames -> castbar overlay color
	castbar:DisableSmoothing(false, "castbars") -- Pushback eases while /az -> Unit Frames -> Smooth castbar pushback is on.
	castbar.requireCastTimer = true
	castbar.PostCastStop = CastOverlay_Hide
	castbar.PostCastFail = CastOverlay_Hide
	castbar.PostCastInterrupted = CastOverlay_Hide

	self.Castbar = castbar
	ns.API.CreateCastBarSpark(castbar) -- rides the fill edge for every cast (Functions.lua)

	-- Health Value
	--------------------------------------------
	local healthValue = healthOverlay:CreateFontString(nil, "OVERLAY", nil, 1)
	healthValue:SetPoint(unpack(db.HealthValuePosition))
	healthValue:SetFontObject(db.HealthValueFont)
	healthValue:SetTextColor(unpack(db.HealthValueColor))
	healthValue:SetJustifyH(db.HealthValueJustifyH)
	healthValue:SetJustifyV(db.HealthValueJustifyV)
	self:Tag(healthValue, prefix("[*:HealthCurrent(false,false,false,true)]"))

	self.Health.Value = healthValue

	-- Health Percentage
	--------------------------------------------
	local healthPerc = healthValue:GetParent():CreateFontString(nil, "OVERLAY", nil, 1)
	if (db.HealthPercentagePosition) then
		healthPerc:SetPoint(unpack(db.HealthPercentagePosition))
	else
		healthPerc:SetPoint("LEFT", healthValue, "RIGHT", 18, 0)
	end
	healthPerc:SetFontObject(db.HealthPercentageFont or db.HealthValueFont)
	local healthPercColor = db.HealthPercentageColor or db.HealthValueColor or { 1, 1, 1, 1 }
	healthPerc:SetTextColor(healthPercColor[1], healthPercColor[2], healthPercColor[3], healthPercColor[4] or 1)
	healthPerc:SetJustifyH(db.HealthPercentageJustifyH or "LEFT")
	healthPerc:SetJustifyV(db.HealthPercentageJustifyV or "MIDDLE")
	self:Tag(healthPerc, prefix("[*:HealthPercent]"))
	healthPerc:Hide()  -- Hidden by default

	self.Health.Percent = healthPerc

	-- Power
	--------------------------------------------
	local power = self:CreateBar()
	power:SetFrameLevel(health:GetFrameLevel() + 2)
	power:SetPoint(unpack(db.PowerBarPosition))
	power:SetSize(unpack(db.PowerBarSize))
	power:SetStatusBarTexture(db.PowerBarTexture)
	power:SetOrientation(db.PowerBarOrientation)
	power.frequentUpdates = true
	power.colorPower = true

	self.Power = power
	self.Power.Override = ns.API.UpdatePower
	self.Power.PostUpdate = Power_PostUpdate

	local powerBackdrop = power:CreateTexture(nil, "BACKGROUND", nil, -2)
	powerBackdrop:SetPoint(unpack(db.PowerBackdropPosition))
	powerBackdrop:SetSize(unpack(db.PowerBackdropSize))
	powerBackdrop:SetTexture(db.PowerBackdropTexture)
	powerBackdrop:SetVertexColor(unpack(db.PowerBackdropColor))

	self.Power.Backdrop = powerBackdrop

	-- Portrait
	--------------------------------------------
	local portraitFrame = CreateFrame("Frame", nil, self)
	portraitFrame:SetFrameLevel(self:GetFrameLevel())
	portraitFrame:SetAllPoints()

	local portrait = CreateFrame("PlayerModel", nil, portraitFrame)
	portrait:SetFrameLevel(portraitFrame:GetFrameLevel() + 1)
	portrait:SetPoint(unpack(db.PortraitPosition))
	portrait:SetSize(unpack(db.PortraitSize))
	portrait:SetAlpha(db.PortraitAlpha)
	portrait.distanceScale = db.PortraitDistanceScale
	portrait.positionX = db.PortraitPositionX
	portrait.positionY = db.PortraitPositionY
	portrait.positionZ = db.PortraitPositionZ
	portrait.rotation = db.PortraitRotation
	portrait.showFallback2D = db.PortraitShowFallback2D
	portrait.fallbackSize = db.PortraitFallbackSize
	portrait.fallbackOffsetY = db.PortraitFallbackOffsetY

	self.Portrait = portrait
	self.Portrait.PostUpdate = Portrait_PostUpdate
	API.AttachPortraitAlphaFix(self, portrait)

	local portraitBg = portraitFrame:CreateTexture(nil, "BACKGROUND", nil, 0)
	portraitBg:SetPoint(unpack(db.PortraitBackgroundPosition))
	portraitBg:SetSize(unpack(db.PortraitBackgroundSize))
	portraitBg:SetTexture(db.PortraitBackgroundTexture)
	portraitBg:SetVertexColor(unpack(db.PortraitBackgroundColor))

	self.Portrait.Bg = portraitBg

	local portraitOverlayFrame = CreateFrame("Frame", nil, self)
	portraitOverlayFrame:SetFrameLevel(portraitFrame:GetFrameLevel() + 2)
	portraitOverlayFrame:SetAllPoints()

	local portraitShade = portraitOverlayFrame:CreateTexture(nil, "BACKGROUND", nil, -1)
	portraitShade:SetPoint(unpack(db.PortraitShadePosition))
	portraitShade:SetSize(unpack(db.PortraitShadeSize))
	portraitShade:SetTexture(db.PortraitShadeTexture)

	self.Portrait.Shade = portraitShade

	local portraitBorder = portraitOverlayFrame:CreateTexture(nil, "BACKGROUND", nil, 0)
	portraitBorder:SetPoint(unpack(db.PortraitBorderPosition))
	portraitBorder:SetSize(unpack(db.PortraitBorderSize))
	portraitBorder:SetTexture(db.PortraitBorderTexture)
	portraitBorder:SetVertexColor(unpack(db.PortraitBorderColor))

	self.Portrait.Border = portraitBorder

	-- Priority Debuff
	--------------------------------------------
	local priorityDebuff = CreateFrame("Frame", nil, overlay)
	priorityDebuff:SetSize(40,40)
	priorityDebuff:SetPoint("CENTER", self.Health, "CENTER", 0, 0)
	priorityDebuff.forceShow = nil

	local priorityDebuffIcon = priorityDebuff:CreateTexture(nil, "BACKGROUND", nil, 1)
	priorityDebuffIcon:SetPoint("CENTER")
	priorityDebuffIcon:SetSize(priorityDebuff:GetSize())
	priorityDebuffIcon:SetMask(GetMedia("actionbutton-mask-square"))
	priorityDebuff.icon = priorityDebuffIcon

	local priorityDebuffBorder = CreateFrame("Frame", nil, priorityDebuff, ns.BackdropTemplate)
	priorityDebuffBorder:SetBackdrop({ edgeFile = GetMedia("border-aura"), edgeSize = 12 })
	priorityDebuffBorder:SetBackdropBorderColor(Colors.verydarkgray[1], Colors.verydarkgray[2], Colors.verydarkgray[3])
	priorityDebuffBorder:SetPoint("TOPLEFT", -4, 4)
	priorityDebuffBorder:SetPoint("BOTTOMRIGHT", 4, -4)
	priorityDebuffBorder:SetFrameLevel(priorityDebuff:GetFrameLevel() + 2)
	priorityDebuff.border = priorityDebuffBorder

	local priorityDebuffCount = priorityDebuff.border:CreateFontString(nil, "OVERLAY")
	priorityDebuffCount:SetFontObject(GetFont(14, true))
	priorityDebuffCount:SetTextColor(Colors.offwhite[1], Colors.offwhite[2], Colors.offwhite[3])
	priorityDebuffCount:SetPoint("BOTTOMRIGHT", priorityDebuff, "BOTTOMRIGHT", -2, 3)
	priorityDebuff.count = priorityDebuffCount

	self.PriorityDebuff = priorityDebuff
	self.PriorityDebuff.PostUpdate = PriorityDebuff_PostUpdate
	local auraContainers = ns.PlayerAuraContainers
	if (not asPlayer and auraContainers and auraContainers.CreateBossDebuffDisplay) then
		self.NativeBossDebuff = auraContainers.CreateBossDebuffDisplay(overlay, unit, priorityDebuff,
			ns.API.GetForeverDispelTypes and ns.API.GetForeverDispelTypes())
		-- Forever: the native slot shows what the player can dispel; the scan keeps boss and custom.
		priorityDebuff.nativeDispel = self.NativeBossDebuff and self.NativeBossDebuff.hasDispelSlot or nil
		if (self.NativeBossDebuff) then
			local profile = GetPartyAuraProfile()
			self.NativeBossDebuff:SetDisplayEnabled(profile.showPriorityDebuff ~= false)
			self.NativeBossDebuff:SetBossDispellableOnly(profile.bossDebuffsDispellableOnly == true)
			priorityDebuff.bossDispellableOnly = profile.bossDebuffsDispellableOnly == true or nil
		end
	end
	ns.API.CreatePrivateAuras(self, self.Health, 22, 3)

	-- Absorb Bar (Retail)
	--------------------------------------------
	if (ns.IsRetail) then
		local absorb = self:CreateBar()
		absorb:SetAllPoints(health)
		absorb:SetFrameLevel(health:GetFrameLevel() + 3)
		absorb:SetStatusBarTexture(db.HealthBarTexture)
		absorb:SetStatusBarColor(unpack(db.HealthAbsorbColor))
		absorb:SetSparkMap(db.HealthBarSparkMap)
		absorb:SetAlpha(0)
		absorb:Hide()

		local orientation
		if (db.HealthBarOrientation == "UP") then
			orientation = "DOWN"
		elseif (db.HealthBarOrientation == "DOWN") then
			orientation = "UP"
		elseif (db.HealthBarOrientation == "LEFT") then
			orientation = "RIGHT"
		else
			orientation = "LEFT"
		end
		absorb:SetOrientation(orientation)

		-- self.HealthPrediction.absorbBar = absorb -- Superseded in 5.7.0 by Components/UnitFrames/HealthPrediction.lua.
	end

	-- Readycheck
	--------------------------------------------
	local readyCheckIndicator = overlay:CreateTexture(nil, "OVERLAY", nil, 7)
	readyCheckIndicator:SetSize(unpack(db.ReadyCheckSize))
	readyCheckIndicator:SetPoint(unpack(db.ReadyCheckPosition))
	readyCheckIndicator.readyTexture = db.ReadyCheckReadyTexture
	readyCheckIndicator.notReadyTexture = db.ReadyCheckNotReadyTexture
	readyCheckIndicator.waitingTexture = db.ReadyCheckWaitingTexture

	self.ReadyCheckIndicator = readyCheckIndicator

	-- RaidTarget Indicator
	--------------------------------------------
	-- SetRaidTargetIconTexture only picks a cell out of the sprite sheet, so
	-- the sheet itself has to be set here or the element draws nothing.
	local raidTargetIndicator = overlay:CreateTexture(nil, "OVERLAY", nil, 2)
	raidTargetIndicator:SetSize(unpack(db.RaidTargetSize))
	raidTargetIndicator:SetPoint(unpack(db.RaidTargetPosition))
	raidTargetIndicator:SetTexture(db.RaidTargetTexture)

	self.RaidTargetIndicator = raidTargetIndicator

	-- Mythic+ Rating
	--------------------------------------------
	if (not asPlayer) then
		local rating = overlay:CreateFontString(nil, "OVERLAY", nil, 2)
		rating:SetFontObject(GetFont(12, true))
		rating:SetJustifyH("RIGHT")
		rating:SetPoint("TOPRIGHT", self, "TOPRIGHT", -18, -14)
		rating:Hide()

		self.MythicPlusRating = rating
	end

	-- Ressurection Indicator
	--------------------------------------------
	local resurrectIndicator = overlay:CreateTexture(nil, "OVERLAY", nil, 1)
	resurrectIndicator:SetSize(unpack(db.ResurrectIndicatorSize))
	resurrectIndicator:SetPoint(unpack(db.ResurrectIndicatorPosition))
	resurrectIndicator:SetTexture(db.ResurrectIndicatorTexture)

	self.ResurrectIndicator = resurrectIndicator

	-- Group Role
	-----------------------------------------
    local groupRoleIndicator = CreateFrame("Frame", nil, overlay)
	groupRoleIndicator:SetSize(unpack(db.GroupRoleSize))
	groupRoleIndicator:SetPoint(unpack(db.GroupRolePosition))
	groupRoleIndicator.DAMAGER = db.GroupRoleDPSTexture
	groupRoleIndicator.HEALER = db.GroupRoleHealerTexture
	groupRoleIndicator.TANK = db.GroupRoleTankTexture
	--groupRoleIndicator.NONE = groupRoleIndicator.DAMAGER -- fallback

	local groupRoleBackdrop = groupRoleIndicator:CreateTexture(nil, "BACKGROUND", nil, 1)
	groupRoleBackdrop:SetSize(unpack(db.GroupRoleBackdropSize))
	groupRoleBackdrop:SetPoint(unpack(db.GroupRoleBackdropPosition))
	groupRoleBackdrop:SetTexture(db.GroupRoleBackdropTexture)
	groupRoleBackdrop:SetVertexColor(unpack(db.GroupRoleBackdropColor))

	groupRoleIndicator.Backdrop = groupRoleBackdrop

	local groupRoleIcon = groupRoleIndicator:CreateTexture(nil, "ARTWORK", nil, 1)
	groupRoleIcon:SetSize(unpack(db.GroupRoleIconSize))
	groupRoleIcon:SetPoint(unpack(db.GroupRoleIconPositon))

	groupRoleIndicator.Icon = groupRoleIcon

    self.GroupRoleIndicator = groupRoleIndicator
	self.GroupRoleIndicator.Override = GroupRoleIndicator_Override

	-- Leader / Assistant
	--------------------------------------------
	-- On the role plate's edge, so a level above the plate's frame. The plate is a
	-- child of the overlay, so a texture on the overlay itself drew underneath it
	-- (Luciful, 2026-12-10). The holder covers the overlay: positions are unchanged.
	local leaderHolder = CreateFrame("Frame", nil, overlay)
	leaderHolder:SetAllPoints(overlay)
	leaderHolder:SetFrameLevel(groupRoleIndicator:GetFrameLevel() + 1)
	self.LeaderHolder = leaderHolder

	local leaderIndicator = leaderHolder:CreateTexture(nil, "OVERLAY", nil, 3)
	leaderIndicator:SetSize(unpack(db.LeaderIndicatorSize))
	leaderIndicator:SetPoint(unpack(db.LeaderIndicatorPosition))
	leaderIndicator.azeriteTexture = db.LeaderIndicatorTexture
	leaderIndicator:SetTexture(db.LeaderIndicatorTexture)
	leaderIndicator:Hide()

	self.LeaderIndicator = leaderIndicator
	self.LeaderIndicator.PostUpdate = LeaderIndicator_PostUpdate

	local assistantIndicator = leaderHolder:CreateTexture(nil, "OVERLAY", nil, 3)
	assistantIndicator:SetSize(unpack(db.LeaderIndicatorSize))
	assistantIndicator:SetPoint(unpack(db.LeaderIndicatorPosition))
	assistantIndicator:SetTexture(db.AssistantIndicatorTexture)
	assistantIndicator:Hide()

	self.AssistantIndicator = assistantIndicator

	-- Summon Indicator
	--------------------------------------------
	local summonIndicator = overlay:CreateTexture(nil, "OVERLAY", nil, 6)
	summonIndicator:SetSize(unpack(db.SummonIndicatorSize))
	summonIndicator:SetPoint(unpack(db.SummonIndicatorPosition))
	summonIndicator.azeriteTexture = db.SummonIndicatorTexture
	summonIndicator.colorPending = db.SummonPendingColor
	summonIndicator.colorAccepted = db.SummonAcceptedColor
	summonIndicator.colorDeclined = db.SummonDeclinedColor
	summonIndicator:Hide()

	self.SummonIndicator = summonIndicator
	self.SummonIndicator.PostUpdate = SummonIndicator_PostUpdate

	-- Phase Indicator
	--------------------------------------------
	-- No mouse: a mouse-enabled child would eat clicks (and click casts) on the
	-- unit button under it. The reason is still in the unit tooltip.
	local phaseIndicator = CreateFrame("Frame", nil, overlay)
	phaseIndicator:SetSize(unpack(db.PhaseIndicatorSize))
	phaseIndicator:SetPoint(unpack(db.PhaseIndicatorPosition))
	phaseIndicator:EnableMouse(false)
	phaseIndicator:Hide()

	local phaseIcon = phaseIndicator:CreateTexture(nil, "OVERLAY", nil, 3)
	phaseIcon:SetAllPoints()
	phaseIcon:SetTexture(db.PhaseIndicatorTexture)
	phaseIndicator.Icon = phaseIcon

	self.PhaseIndicator = phaseIndicator

	-- Threat Indicator
	--------------------------------------------
	-- Glows behind the portrait border while the member is tanking or has pulled
	-- aggro (oUF colours it from Colors.threat). Legacy blanks the texture (no
	-- portrait) and draws its own threat border from this element's Show/Hide.
	local threatIndicator = portraitOverlayFrame:CreateTexture(nil, "BACKGROUND", nil, -2)
	threatIndicator:SetPoint(unpack(db.PortraitThreatPosition))
	threatIndicator:SetSize(unpack(db.PortraitThreatSize))
	threatIndicator:SetTexture(db.PortraitThreatTexture)
	threatIndicator:Hide()

	self.ThreatIndicator = threatIndicator

	-- CombatFeedback Text
	--------------------------------------------
	local feedbackText = overlay:CreateFontString(nil, "OVERLAY")
	feedbackText:SetPoint(db.CombatFeedbackPosition[1], self[db.CombatFeedbackAnchorElement], unpack(db.CombatFeedbackPosition))
	feedbackText:SetFontObject(db.CombatFeedbackFont)
	feedbackText.feedbackFont = db.CombatFeedbackFont
	feedbackText.feedbackFontLarge = db.CombatFeedbackFontLarge
	feedbackText.feedbackFontSmall = db.CombatFeedbackFontSmall

	self.CombatFeedback = feedbackText

	-- Target Highlight
	--------------------------------------------
	local targetHighlight = healthOverlay:CreateTexture(nil, "BACKGROUND", nil, -2)
	targetHighlight:SetPoint(unpack(db.TargetHighlightPosition))
	targetHighlight:SetSize(unpack(db.TargetHighlightSize))
	targetHighlight:SetTexture(db.TargetHighlightTexture)
	targetHighlight.colorTarget = db.TargetHighlightTargetColor
	targetHighlight.colorFocus = db.TargetHighlightFocusColor

	self.TargetHighlight = targetHighlight

	local auraHighlight = healthOverlay:CreateTexture(nil, "BACKGROUND", nil, -3)
	auraHighlight:SetPoint(unpack(db.TargetHighlightPosition))
	auraHighlight:SetSize(unpack(db.TargetHighlightSize))
	auraHighlight:SetTexture(db.TargetHighlightTexture)
	auraHighlight:Hide()

	self.AuraHighlight = auraHighlight

	if (asPlayer) then
		-- The player's buffs and debuffs stay in the Auras module's rows.
		self.PostUpdate = UnitFrame_PostUpdate
		self:RegisterEvent("PLAYER_ENTERING_WORLD", UnitFrame_OnEvent, true)
		self:RegisterEvent("PLAYER_TARGET_CHANGED", UnitFrame_OnEvent, true)
		self:RegisterEvent("PLAYER_FOCUS_CHANGED", UnitFrame_OnEvent, true)
		self:RegisterEvent("UNIT_AURA", UnitFrame_OnEvent)
		return
	end

	-- Auras
	--------------------------------------------
	local auras = CreateFrame("Frame", nil, self)
	auras.disableMouse = db.AurasDisableMouse
	auras.disableCooldown = db.AurasDisableCooldown
	auras.onlyShowPlayer = db.AurasOnlyShowPlayer
	auras.showStealableBuffs = db.AurasShowStealableBuffs
	auras.tooltipAnchor = db.AurasTooltipAnchor
	auras.sortMethod = db.AurasSortMethod
	auras.sortDirection = db.AurasSortDirection
	auras.reanchorIfVisibleChanged = true
	auras.allowCombatUpdates = true
	auras.CreateButton = ns.AuraStyles.CreateButton
	auras.PostUpdateButton = ns.AuraStyles.PartyPostUpdateButton
	auras.SetPosition = PartyAura_SetPosition
	auras.PostUpdate = function(element) PartyAura_SetPosition(element, 1, element.visibleButtons or #element) end
	auras.CustomFilter = ns.AuraFilters.PartyAuraFilter -- classic
	auras.FilterAura = ns.AuraFilters.PartyAuraFilter -- retail

	if (ns:GetModule("UnitFrames").db.profile.disableAuraSorting) then
		auras.PreSetPosition = ns.AuraSorts.Alternate -- only in classic
		auras.SortAuras = ns.AuraSorts.AlternateFuncton -- only in retail
	else
		auras.PreSetPosition = ns.AuraSorts.Default -- only in classic
		auras.SortAuras = ns.AuraSorts.DefaultFunction -- only in retail
	end

	self.Auras = auras

	-- Retail 12.1 hands addon code no aura data at all while in combat (FixLog,
	-- 2026-08-18), so the scanning element above goes blank the moment a fight starts
	-- and fills again when it ends, every HoT a healer keeps on the group included.
	-- The native AuraContainer is filled by the client and keeps working, which is why
	-- the player rows and the target frame already moved to it. UpdateUnits decides
	-- which of the two draws; the scanning element stays as the fallback.
	if (ns.PlayerAuraContainers and ns.PlayerAuraContainers.CreateForGroupUnit) then
		local groups = ns.PlayerAuraContainers.GroupFrameGroup
		local harmfulGroups = { [groups.HarmfulDispel] = true, [groups.HarmfulBoss] = true, [groups.HarmfulOther] = true }
		for _, key in ipairs({ "NativeAuras", "NativeDebuffs" }) do
			self[key] = ns.PlayerAuraContainers.CreateForGroupUnit(self, unit, {
				width = db.AurasSize[1], height = db.AurasSize[2],
				size = db.AuraSize, spacing = db.AuraSpacing,
				initialAnchor = db.AurasInitialAnchor, growthX = db.AurasGrowthX, growthY = db.AurasGrowthY,
				maxAuras = db.AurasNumTotal, groupKeys = key == "NativeDebuffs" and harmfulGroups or nil,
				disableMouse = db.AurasDisableMouse, disableCooldown = db.AurasDisableCooldown,
				tooltipAnchor = db.AurasTooltipAnchor
			})
		end
	end

	ApplyPartyAuraLayout(self)

	-- Range Opacity
	-----------------------------------------------------------
	-- Matches the raid frames, which have carried this since forever. The
	-- layout has always declared OutOfRangeAlpha for party frames; only the
	-- element itself was missing. Stays disabled until the option asks for
	-- it, see UpdateUnits.
	self.Range = { outsideAlpha = db.OutOfRangeAlpha or .6 }

	-- Textures need an update when frame is displayed.
	self.PostUpdate = UnitFrame_PostUpdate

	-- Register events to handle additional texture updates.
	self:RegisterEvent("PLAYER_ENTERING_WORLD", UnitFrame_OnEvent, true)
	self:RegisterEvent("PLAYER_TARGET_CHANGED", UnitFrame_OnEvent, true)
	self:RegisterEvent("UNIT_AURA", UnitFrame_OnEvent)
	self:RegisterEvent("UNIT_CONNECTION", UnitFrame_OnEvent)
	-- UNIT_CONNECTION is unreliable on 12.x (oUF issue 818); the party events cover a disconnect.
	self:RegisterEvent("PARTY_MEMBER_ENABLE", UnitFrame_OnEvent)
	self:RegisterEvent("PARTY_MEMBER_DISABLE", UnitFrame_OnEvent)
	self:RegisterEvent("PLAYER_FLAGS_CHANGED", UnitFrame_OnEvent)
	if (self.NativeAuras) then
		-- Either range edge can trigger a native refresh. The event's
		-- isInRange payload can be secret and is deliberately unused.
		self:RegisterEvent("UNIT_IN_RANGE_UPDATE", RefreshPartyNativeAuras)
	end

	-- A rating changes when a key ends; a new member brings their own.
	self:RegisterEvent("GROUP_ROSTER_UPDATE", MythicPlusRating_OnEvent, true)
	if (ns.API.IsEventAvailable and ns.API.IsEventAvailable("CHALLENGE_MODE_COMPLETED")) then
		self:RegisterEvent("CHALLENGE_MODE_COMPLETED", MythicPlusRating_OnEvent, true)
	end

end

-- GroupHeader Template
---------------------------------------------------
local GroupHeader = {}

GroupHeader.ForAll = function(self, methodOrFunc, ...)
	for _, frame in ipairs(getOrderedHeaderChildren(self)) do
		if (type(methodOrFunc) == "string") then
			frame[methodOrFunc](frame, ...)
		else
			methodOrFunc(frame, ...)
		end
	end
end

GroupHeader.Enable = function(self)
	if (InCombatLockdown()) then return end

	self:UpdateVisibilityDriver()
	self.enabled = true
end

GroupHeader.Disable = function(self)
	if (InCombatLockdown()) then return end

	self:UpdateVisibilityDriver()
	self.enabled = false
end

GroupHeader.IsEnabled = function(self)
	return self.enabled
end

-- Blizzard's secure group header can only create and anchor its unit buttons while
-- out of combat, and the only things that retrigger it are OnShow, a roster event
-- and an attribute change. A zone-in that drops the player straight into combat -
-- which is what Skirmish Arena does - therefore leaves the header shown but empty,
-- and once combat ends nothing in Blizzard's code rebuilds it. Bumping a private
-- attribute fires OnAttributeChanged, which reruns SecureGroupHeader_Update.
GroupHeader.ForceSecureUpdate = function(self)
	if (InCombatLockdown()) then return end

	-- Only real secure group headers rebuild on attribute changes. Modules that drive
	-- their unit buttons through per-button unit drivers have no such handler, and
	-- those buttons keep working in combat anyway.
	--
	-- `oUF-headerType` rather than `initialConfigFunction`: oUF sets the former on
	-- every header it spawns, while the latter only exists where the client can
	-- compile the snippet it holds.
	if (not self:GetAttribute("oUF-headerType")) then return end

	self:SetAttribute("azeriteHeaderRefresh", GetTime())
end

GroupHeader.UpdateVisibilityDriver = function(self)
	if (InCombatLockdown()) then return end

	local driver = {}

	local profile = PartyFrameMod.db and PartyFrameMod.db.profile or defaults.profile
	local db = ns.LayoutPresets and ns.LayoutPresets:GetHeaderProfile("PartyFrames", profile) or profile
	if (db.enabled) then
		if (TESTMODE) then
			table_insert(driver, "show")
		end
		-- Unit existence rather than [group:...]. ElvUI and GW2_UI both drive their
		-- group headers this way, and it drops the dependency on how the group
		-- conditional treats instance-only groups such as a solo queued Skirmish Arena,
		-- where the player has no home party at all. The raid sizes are tested first
		-- because your own raid subgroup also answers to the party1-4 tokens.
		table_insert(driver, "[@raid26,exists]"..(db.useInRaid40 and "show" or "hide"))
		table_insert(driver, "[@raid11,exists]"..(db.useInRaid25 and "show" or "hide"))
		table_insert(driver, "[@raid6,exists]"..(db.useInRaid10 and "show" or "hide"))
		table_insert(driver, "[@raid1,exists]"..(db.useInRaid5 and "show" or "hide"))
		table_insert(driver, "[@party1,exists]"..(db.useInParties and "show" or "hide"))
	end

	table_insert(driver, "hide")

	self.visibility = table_concat(driver, ";")

	UnregisterAttributeDriver(self, "state-visibility")
	RegisterAttributeDriver(self, "state-visibility", self.visibility)

	-- Ensure grouping attributes are valid before any other SetAttribute calls,
	-- as SecureGroupHeader_Update can run on each call.
	ns.GroupSorting.ApplyToHeader(self, db.sortBy, db.sortDir)
	self:SetAttribute("showRaid", db.useInRaid5 or db.useInRaid10 or db.useInRaid25 or db.useInRaid40)
	self:SetAttribute("showParty", db.useInParties)
	if (TESTMODE) then
		self:SetAttribute("showPlayer", true)
	else
		-- Blizzard only reads this while the header draws party tokens, so it is the
		-- party half of the pair. The raid half rides on the name list instead.
		self:SetAttribute("showPlayer", db.showPlayerInParty)
	end

	-- Raid groups ignore showPlayer outright, so the filter attributes carry it there.
	ApplyGroupFilterAttributes(self, db)

end

PartyFrameMod.GetHeaderAttributes = function(self)
	local db = GetSanitizedHeaderProfile(self.db and self.db.profile or defaults.profile)

	return ns.Prefix.."Party", nil,
	-- First, so it replaces oUF's button template before any attribute that lets the
	-- header build a button: every party button then carries a pet button
	-- (PartyPet.xml). oUF's own list (oUF:SpawnHeader) followed by ours.
	"template", PARTY_BUTTON_TEMPLATE,
	"initial-width", ns.GetConfig("PartyFrames").UnitSize[1],
	"initial-height", ns.GetConfig("PartyFrames").UnitSize[2],
	-- oUF runs this on every unit button in the new button, the pet button
	-- (PartyPet.xml) included, whose parent is the party button and whose size the
	-- template sets: only the party button takes the header's size.
	"oUF-initialConfigFunction", [[
		if (not self:GetAttribute("unitsuffix")) then
			local header = self:GetParent();
			self:SetWidth(header:GetAttribute("initial-width"));
			self:SetHeight(header:GetAttribute("initial-height"));
		end
		self:SetFrameLevel(self:GetFrameLevel() + 10);
	]],

	--'https://wowprogramming.com/docs/secure_template/Group_Headers.html
	"sortMethod", "INDEX", -- INDEX, NAME -- Member sorting within each group
	"sortDir", "ASC", -- ASC, DESC
	"groupFilter", GetActiveGroupFilter(), -- Local subgroup in raids, full party filter otherwise
	"showSolo", TESTMODE or false, -- show while non-grouped
	"point", db.point, -- Unit anchoring within each column
	"xOffset", db.xOffset,
	"yOffset", db.yOffset,
	-- Spawn time defaults only. GroupSorting rewrites all four sorting attributes
	-- from the profile on the first UpdateHeader.
	"groupBy", PARTY_GROUP_BY,
	"groupingOrder", PARTY_GROUPING_ORDER,
	"unitsPerColumn", db.unitsPerColumn, -- Column setup and growth
	"maxColumns", db.maxColumns,
	"columnSpacing", db.columnSpacing,
	"columnAnchorPoint", db.columnAnchorPoint

end

PartyFrameMod.GetHeaderSize = function(self)
	local profile = self.db and self.db.profile or defaults.profile
	local db = profile or defaults.profile
	local defaultUnits = ((TESTMODE or db.showPlayerInParty) and 5 or 4)
	return self:GetCalculatedHeaderSize(defaultUnits)
end

PartyFrameMod.GetCalculatedHeaderSize = function(self, numDisplayed)
	local config = ns.GetConfig("PartyFrames")
	local db = GetSanitizedHeaderProfile(self.db and self.db.profile or defaults.profile)
	local unitButtonWidth = config.UnitSize[1]
	local unitButtonHeight = config.UnitSize[2]
	local unitsPerColumn = db.unitsPerColumn or 5
	local point = db.point or "LEFT"
	local _, xOffsetMult, yOffsetMult = getRelativePointAnchor(point)
	local xMultiplier, yMultiplier = math_abs(xOffsetMult), math_abs(yOffsetMult)
	local xOffset = db.xOffset or 0
	local yOffset = db.yOffset or 0
	local columnSpacing = db.columnSpacing or 0

	local numColumns
	if (unitsPerColumn and numDisplayed > unitsPerColumn) then
		numColumns = math_min(math_ceil(numDisplayed/unitsPerColumn), (db.maxColumns or 1))
	else
		unitsPerColumn = numDisplayed
		numColumns = 1
	end

	local columnAnchorPoint, _, colxMulti, colyMulti
	if (numColumns > 1) then
		columnAnchorPoint = db.columnAnchorPoint
		_, colxMulti, colyMulti = getRelativePointAnchor(columnAnchorPoint)
	end

	local width, height
	if (numDisplayed > 0) then
		width = xMultiplier * (unitsPerColumn - 1) * unitButtonWidth + ((unitsPerColumn - 1) * (xOffset * xOffsetMult)) + unitButtonWidth
		height = yMultiplier * (unitsPerColumn - 1) * unitButtonHeight + ((unitsPerColumn - 1) * (yOffset * yOffsetMult)) + unitButtonHeight

		if (numColumns > 1) then
			width = width + ((numColumns - 1) * math_abs(colxMulti) * (width + columnSpacing))
			height = height + ((numColumns - 1) * math_abs(colyMulti) * (height + columnSpacing))
		end
	else
		local minWidth = db.minWidth or unitButtonWidth
		local minHeight = db.minHeight or unitButtonHeight
		width = math_max(minWidth, 0.1)
		height = math_max(minHeight, 0.1)
	end

	return width, height
end

PartyFrameMod.ConfigureChildren = function(self)
	if (InCombatLockdown()) then return end

	local header = self:GetUnitFrameOrHeader()
	if (not header) then return end

	local db = GetSanitizedHeaderProfile(self.db and self.db.profile or defaults.profile)
	local config = ns.GetConfig("PartyFrames")
	local unitWidth = config.UnitSize[1]
	local unitHeight = config.UnitSize[2]
	local buttons = getOrderedHeaderChildren(header)
	local numDisplayed = #buttons

	if (numDisplayed == 0) then
		header:SetSize(self:GetHeaderSize())
		return
	end

	local point = db.point or "LEFT"
	local relativePoint, xOffsetMult, yOffsetMult = getRelativePointAnchor(point)
	local xMultiplier, yMultiplier = math_abs(xOffsetMult), math_abs(yOffsetMult)
	local xOffset = db.xOffset or 0
	local yOffset = db.yOffset or 0
	local sortDir = db.sortDir or "ASC"
	local columnSpacing = db.columnSpacing or 0
	local unitsPerColumn = db.unitsPerColumn or numDisplayed
	local numColumns
	if (unitsPerColumn and numDisplayed > unitsPerColumn) then
		numColumns = math_min(math_ceil(numDisplayed/unitsPerColumn), (db.maxColumns or 1))
	else
		unitsPerColumn = numDisplayed
		numColumns = 1
	end

	local columnAnchorPoint, columnRelPoint, colxMulti, colyMulti
	if (numColumns > 1) then
		columnAnchorPoint = db.columnAnchorPoint
		columnRelPoint, colxMulti, colyMulti = getRelativePointAnchor(columnAnchorPoint)
	end

	if (sortDir == "DESC") then
		local reversed = {}
		for i = #buttons, 1, -1 do
			table_insert(reversed, buttons[i])
		end
		buttons = reversed
	end

	local buttonNum = 0
	local columnUnitCount = 0
	local currentAnchor = header
	for _, unitButton in ipairs(buttons) do
		buttonNum = buttonNum + 1
		columnUnitCount = columnUnitCount + 1
		if (columnUnitCount > unitsPerColumn) then
			columnUnitCount = 1
		end

		if (ns.LayoutPresets) then ns.LayoutPresets:UpdatePixelSnapping(unitButton, ns.LayoutPresets:ControlsMover("PartyFrames")) end
		unitButton:SetSize(unitWidth, unitHeight)
		unitButton:ClearAllPoints()
		if (buttonNum == 1) then
			unitButton:SetPoint(point, currentAnchor, point, 0, 0)
			if (columnAnchorPoint) then
				unitButton:SetPoint(columnAnchorPoint, currentAnchor, columnAnchorPoint, 0, 0)
			end
		elseif (columnUnitCount == 1 and columnAnchorPoint) then
			local columnAnchor = buttons[buttonNum - unitsPerColumn]
			unitButton:SetPoint(columnAnchorPoint, columnAnchor, columnRelPoint, colxMulti * columnSpacing, colyMulti * columnSpacing)
		else
			unitButton:SetPoint(point, currentAnchor, relativePoint, xMultiplier * xOffset, yMultiplier * yOffset)
		end
		currentAnchor = unitButton
	end

	header:SetSize(self:GetCalculatedHeaderSize(numDisplayed))
end

PartyFrameMod.UpdateHeader = function(self)
	local header = self:GetUnitFrameOrHeader()
	if (not header) then return end
	local profile = self.db and self.db.profile or defaults.profile
	local db = GetSanitizedHeaderProfile(profile)
	local config = ns.GetConfig("PartyFrames")

	if (InCombatLockdown()) then
		self.needHeaderUpdate = true
		self:RegisterEvent("PLAYER_REGEN_ENABLED", "OnEvent")
		return
	end

	header:UpdateVisibilityDriver()
	-- Set secure grouping attributes first, as any SetAttribute call can trigger SecureGroupHeader_Update.
	header:SetAttribute("initial-width", config.UnitSize[1])
	header:SetAttribute("initial-height", config.UnitSize[2])
	ns.GroupSorting.ApplyToHeader(header, profile.sortBy, profile.sortDir)
	ApplyGroupFilterAttributes(header, profile)
	header:SetAttribute("point", db.point)
	header:SetAttribute("xOffset", db.xOffset)
	header:SetAttribute("yOffset", db.yOffset)
	header:SetAttribute("unitsPerColumn", db.unitsPerColumn)
	header:SetAttribute("maxColumns", db.maxColumns)
	header:SetAttribute("columnSpacing", db.columnSpacing)
	header:SetAttribute("columnAnchorPoint", db.columnAnchorPoint)
	header:ForceSecureUpdate()

	self:GetFrame():SetSize(self:GetHeaderSize())
	self:ConfigureChildren()

	self:UpdateAnchor() -- the general update does this too, but we need it in case nothing but this function has been called.
end

-- One pet button: its place on the owner, and a unit watch (shown while the pet
-- exists) unless pets are off or the owner's class is switched off. Secure, so out
-- of combat only; callers queue it in combat.
PartyFrameMod.UpdatePet = function(self, pet)
	if (not pet) or InCombatLockdown() then return end
	local profile = self.db and self.db.profile
	PlacePartyPet(pet, profile)
	if (profile and profile.showPartyPets) and (not IsPartyPetOwnerHidden(pet, profile)) then
		RegisterUnitWatch(pet)
	else
		UnregisterUnitWatch(pet)
		pet:Hide()
	end
end

-- Every pet button; a change in combat waits for it to end. The class filter is
-- read out of combat: a roster change in combat leaves a pet as it was until then.
PartyFrameMod.UpdatePets = function(self)
	if (InCombatLockdown()) then
		self.needPetUpdate = true
		self:RegisterEvent("PLAYER_REGEN_ENABLED", "OnEvent")
		return
	end
	self.needPetUpdate = nil
	for pet in next, PetUnits do
		self:UpdatePet(pet)
	end
	self:UpdatePetAnchor()
end

-- /lock: one mover for every pet. It follows the party frames, so it has no key (it can
-- neither be linked nor follow a layout preset), and it writes the same offsets as /az.

-- The first shown party button's rect in UIParent units, the pet's size, and the scale
-- from party units. Nobody shown (solo in /lock): the first slot at the header's top left.
local GetPartyPetReference = function(module)
	local header = module.frame
	if (not header) then return end
	local owner
	for _, button in ipairs(getOrderedHeaderChildren(header)) do
		if (button:IsShown()) then
			owner = button
			break
		end
	end
	local frame = owner or header
	local left, bottom, width, height = frame:GetRect()
	if (not left or not width or width <= 0) then return end
	if (not owner) then
		local size = ns.GetConfig("PartyFrames").UnitSize
		bottom = bottom + height - size[2]
		width, height = size[1], size[2]
	end
	local petWidth, petHeight = 84, 26 -- PartyPet.xml
	local pet = owner and owner.PartyPet or next(PetUnits)
	if (pet) then
		petWidth, petHeight = pet:GetSize()
	end
	local scale = frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
	return left * scale, bottom * scale, width * scale, height * scale, petWidth * scale, petHeight * scale, scale
end

-- Sizes the mover and sets its default (offset 0). Returns where it belongs now.
PartyFrameMod.MeasurePetAnchor = function(self)
	local anchor = self.petAnchor
	if (not anchor) then return end
	local profile = self.db and self.db.profile
	local left, bottom, width, height, petWidth, petHeight, scale = GetPartyPetReference(self)
	if (not left) then return end
	local baseLeft, baseBottom = GetPartyPetBaseRect(profile, left, bottom, width, height, petWidth, petHeight, scale)
	self.petAnchorBase = { baseLeft, baseBottom, scale }
	local anchorScale = anchor:GetScale() or 1
	anchor:SetSize(petWidth / anchorScale, petHeight / anchorScale)
	anchor:SetDefaultPosition("BOTTOMLEFT", baseLeft, baseBottom)
	local x, y = GetPartyPetOffsets(profile)
	return baseLeft + x * scale, baseBottom + y * scale
end

-- Puts a shown mover back on the pets: after /az changes, a party frame move, or a drop
-- that the sliders' range or rounding changed.
PartyFrameMod.RefreshPetAnchor = function(self)
	local anchor = self.petAnchor
	if (not anchor or not anchor:IsShown() or anchor:IsDragging()) then return end
	local left, bottom = self:MeasurePetAnchor()
	if (not left) then return end
	self.placingPetAnchor = true
	anchor:UpdatePosition("BOTTOMLEFT", left, bottom)
	self.placingPetAnchor = nil
end

-- Shown in /lock and Edit Mode only while pets are on.
PartyFrameMod.UpdatePetAnchor = function(self)
	local anchor = self.petAnchor
	if (not anchor) then return end
	local profile = self.db and self.db.profile
	local on = (profile and profile.showPartyPets) and true or false
	if (on ~= (anchor:IsEnabled() and true or false)) then
		if (on) then anchor:Enable() else anchor:Disable() end
	end
	if (on) then
		self:RefreshPetAnchor()
	end
end

-- The mover moved (dragged, reset, typed in the frame panel) or the party frames did.
PartyFrameMod.OnPetAnchorMoved = function(self, event, anchor, point, x, y)
	if (anchor == self.anchor) then
		-- The header moves in the party module's own handler; follow it a frame later.
		if (C_Timer and C_Timer.After) then
			C_Timer.After(0, function() self:RefreshPetAnchor() end)
		end
		return
	end
	if (anchor ~= self.petAnchor or self.placingPetAnchor) then return end
	local base = self.petAnchorBase
	local profile = self.db and self.db.profile
	if (not base or not profile) then return end
	local width, height = anchor:GetSize()
	local left, bottom = API.RectFromPoint(point, x, y, width, height, UIParent:GetWidth(), UIParent:GetHeight())
	if (not left) then return end
	local offsetX, offsetY = GetPartyPetOffsetsAt(left, bottom, base[1], base[2], base[3])
	if (offsetX ~= profile.partyPetOffsetX or offsetY ~= profile.partyPetOffsetY) then
		profile.partyPetOffsetX, profile.partyPetOffsetY = offsetX, offsetY
		self:UpdatePets() -- after combat, if in it
		if (not InCombatLockdown()) then
			for frame in next, Units do
				ApplyPartyAuraLayout(frame)
			end
		end
	end
	if (event == "MFM_PositionUpdated") then
		self:RefreshPetAnchor()
	end
end

PartyFrameMod.CreatePetAnchor = function(self)
	if (self.petAnchor) then return end
	local manager = ns:GetModule("MovableFramesManager", true)
	if (not manager or not manager.RequestAnchor) then return end
	local anchor = manager:RequestAnchor()
	anchor:SetScalable(false)
	anchor:SetSize(84, 26)
	anchor:SetTitle(L["Party Pets"])
	anchor.PreUpdate = function()
		local left, bottom = self:MeasurePetAnchor()
		if (left) then
			anchor:ClearAllPoints()
			anchor:SetPointBase("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left, bottom)
		end
	end
	self.petAnchor = anchor
	-- Its own key: the module's callbacks (OnAnchorEvent) are registered under self.
	local listener = {}
	local moved = function(event, ...) self:OnPetAnchorMoved(event, ...) end
	ns.RegisterCallback(listener, "MFM_PositionUpdated", moved)
	ns.RegisterCallback(listener, "MFM_Dragging", moved)
	self:UpdatePetAnchor()
end

PartyFrameMod.UpdateUnits = function(self)
	if (not self.frame) then return end
	local profile = self.presetSettings or self.db.profile
	for frame in next,Units do
		ApplyHealthColorMode(frame, self.db.profile)
		if (profile.showPriorityDebuff ~= false) then
			frame:EnableElement("PriorityDebuff")
		else
			frame:DisableElement("PriorityDebuff")
			frame.PriorityDebuff:Hide()
		end
		local bossDispellableOnly = profile.bossDebuffsDispellableOnly == true
		if (frame.NativeBossDebuff) then
			frame.NativeBossDebuff:SetDisplayEnabled(profile.showPriorityDebuff ~= false)
			if (frame.NativeBossDebuff.SetBossDispellableOnly) then
				frame.NativeBossDebuff:SetBossDispellableOnly(bossDispellableOnly)
			end
		end
		frame.PriorityDebuff.bossDispellableOnly = bossDispellableOnly or nil
		ApplyPartyAuraLayout(frame)
		local native = frame.NativeAuras
		if (profile.showAuras) then
			if (native) then
				-- Only one of the two may draw: the scanning element would duplicate the
				-- native row out of combat and show nothing during it.
				frame:DisableElement("Auras")
				-- UpdateAllElements below rescans the containers through PostUpdate
				-- (UpdateGroupFrameUnit) when the unit exists; a second scan here was
				-- half of a roster update's cost (script ran too long, FixLog 2026-12-14).
				local refreshedByElements = frame.unit and UnitExists(frame.unit)
				for _, display in ipairs({ native, frame.NativeDebuffs }) do
					display:SetDisplayEnabled(true)
					if (not refreshedByElements) then
						display:ForceUpdate()
					end
				end
			else
				frame:EnableElement("Auras")
				frame.Auras:ForceUpdate()
			end
		else
			frame:DisableElement("Auras")
			for _, key in ipairs({ "NativeAuras", "NativeDebuffs" }) do
				if (frame[key]) then frame[key]:SetDisplayEnabled(false) end
			end
		end
		if (self.db.profile.showRaidTargetIcons) then
			frame:EnableElement("RaidTargetIndicator")
		else
			frame:DisableElement("RaidTargetIndicator")
			frame.RaidTargetIndicator:Hide()
		end
		if (self.db.profile.useRangeIndicator) then
			frame:EnableElement("Range")
			ns.RangeFade.Apply(frame, self.db.profile.rangeIndicatorRange)
		else
			ns.RangeFade.Release(frame)
			frame:DisableElement("Range")
			frame:SetAlpha(1)
		end
		frame:UpdateAllElements("RefreshUnit")
		AuraHighlight_Update(frame)
	end
end

PartyFrameMod.Update = function(self)
	self:UpdateHeader()
	self:UpdatePets()
	self:UpdateUnits()
end

-- Roster events come in bursts (joining, zoning, a role check) and each one used to run
-- the whole Update inside the event: the secure header pass and every frame's refresh in
-- one script, which hit "script ran too long" (FixLog 2026-12-14). A burst now makes one
-- pass, split over two frames: header and pets, then the frames.
PartyFrameMod.QueueRosterUpdate = function(self, event)
	local full = (event ~= "PARTY_LEADER_CHANGED")
	self.queuedRosterFull = self.queuedRosterFull or full
	if (self.rosterUpdateQueued) then return end
	self.rosterUpdateQueued = true
	C_Timer.After(0, function()
		local runHeader = self.queuedRosterFull
		self.rosterUpdateQueued, self.queuedRosterFull = nil, nil
		if (runHeader) then
			self:UpdateHeader()
			self:UpdatePets()
			C_Timer.After(0, function() self:UpdateUnits() end)
		else
			self:UpdateUnits()
		end
	end)
end

-- Loading screens can leave an overlay showing a pre-zone cast.
local RefreshPartyCastOverlays = function()
	for frame in next,Units do
		if (frame.unit and frame.Castbar and frame.Castbar.ForceUpdate
			and (frame.unit == "player" or frame:IsVisible())) then
			frame.Castbar:ForceUpdate()
		end
	end
end

PartyFrameMod.OnEvent = function(self, event, ...)
	if (event == "PLAYER_ENTERING_WORLD") then
		RefreshPartyCastOverlays()
		-- Reconcile once more after the loading-screen event's API snapshot settles.
		-- This must also run when secure header layout is deferred by combat.
		if (C_Timer and C_Timer.After) then
			C_Timer.After(1, RefreshPartyCastOverlays)
		end
		if (InCombatLockdown()) then
			-- UpdateHeader is what registers the visibility driver and rebuilds the
			-- secure header, so the retry needs this flag to have anything to do.
			self.needHeaderUpdate = true
			return
		end
		self:UpdateHeader()
		self:UpdateUnits()

		-- Arena and battleground rosters are frequently still empty at this point,
		-- and no further roster event arrives once they fill in during the gate phase.
		if (C_Timer and C_Timer.After) then
			C_Timer.After(1, function()
				if (InCombatLockdown()) then
					self.needHeaderUpdate = true
					return
				end
				self:UpdateHeader()
			end)
		end
		return
	end

	if (event ~= "PLAYER_REGEN_ENABLED") then
		return
	end
	if (InCombatLockdown()) then
		return
	end

	-- Before the header branch, which returns.
	if (self.needPetUpdate) then
		self:UpdatePets()
	end

	if (self.needHeaderUpdate) then
		self.needHeaderUpdate = nil
		self:UpdateHeader()
		self:UpdateUnits()
		return
	end

	-- Roster changes that arrived during combat could not lay the header out, and
	-- they leave no flag behind when the header itself swallowed them. Rebuilding on
	-- every combat drop is a handful of attribute writes and keeps combat zone-ins
	-- from leaving an empty header behind for the rest of the instance.
	local header = self:GetUnitFrameOrHeader()
	if (header and header.ForceSecureUpdate) then
		header:ForceSecureUpdate()
		self:ConfigureChildren()
	end

	-- A native aura row switched on or off during combat only changed its alpha.
	for frame in next,Units do
		for _, key in ipairs({ "NativeAuras", "NativeDebuffs", "NativeBossDebuff" }) do
			if (frame[key]) then frame[key]:ApplyPendingShownState() end
		end
	end
end

PartyFrameMod.UpdateAnchorAndMouseForLock = function(self)
	if (InCombatLockdown()) then return end

	local manager = ns:GetModule("MovableFramesManager", true)
	local lockOpen = manager and manager:IsMFMFrameOpen()

	if (lockOpen and self.anchor and self.anchor:IsEnabled() and (not self.anchor:IsShown())) then
		self.anchor:Show()
	end
end

PartyFrameMod.DisableBlizzard = function(self)
	if (self:IsNativeGroupFrame()) then return end
	local profile = self.db and self.db.profile or defaults.profile
	if (not (profile and profile.enabled)) then
		return
	end

	-- WoW 12.0.0: Don't call oUF:DisableBlizzard - it checks for CompactPartyFrameMember which loads the buggy addon
	-- Forever uses the same secret-value engine with interface 16001.
	if (ns.HasSecretValues) then
		if (UIParent and UIParent.UnregisterEvent) then
			UIParent:UnregisterEvent("GROUP_ROSTER_UPDATE")
		end
		local quarantine = ns.WoW12BlizzardQuarantine
		if (quarantine and quarantine.ApplyCompactFrames) then
			quarantine.ApplyCompactFrames()
		else
			if (_G.CompactRaidFrameManager_SetSetting) then
				_G.CompactRaidFrameManager_SetSetting("IsShown", "0")
			end
			if (_G.PartyFrame and _G.PartyFrame.UnregisterAllEvents) then
				_G.PartyFrame:UnregisterAllEvents()
			end
			if (_G.PartyFrame and _G.PartyFrame.Hide) then
				_G.PartyFrame:Hide()
			end
			if (_G.PartyFrame and _G.PartyFrame.SetParent) then
				_G.PartyFrame:SetParent(ns.Hider)
			end
		end

		return
	end
	
	oUF:DisableBlizzard("party")
end

--- The party style for the player's own frame (PlayerParty.lua), as an oUF style.
PartyFrameMod.StylePlayer = function(frame, unit)
	return style(frame, unit, true)
end

PartyFrameMod.CreateUnitFrames = function(self)
	if (self:IsNativeGroupFrame()) then return end

	local name = "Party"

	oUF:RegisterStyle(ns.Prefix..name, style)
	oUF:SetActiveStyle(ns.Prefix..name)

	self.frame = oUF:SpawnHeader(self:GetHeaderAttributes())
	self.frame:SetSize(self:GetHeaderSize())

	-- Embed our custom methods
	for method,func in next,GroupHeader do
		self.frame[method] = func
	end

	for _, frame in ipairs({ self.frame:GetChildren() }) do
		ApplyHealthColorMode(frame, self.db and self.db.profile or defaults.profile)
	end

	-- Sometimes some elements are wrong or "get stuck" upon exiting the editmode.
	if (ns.WoW10) then
		if (not self.__hookedExitEditMode) then
			self.__hookedExitEditMode = true
			self:SecureHook(EditModeManagerFrame, "ExitEditMode", "UpdateUnits")
		end
	end

	-- Sometimes when changing group leader, only the group leader is updated,
	-- leaving other units with a lot of wrong information displayed.
	-- Should think that GROUP_ROSTER_UPDATE handled this, but it doesn't.
	-- *Only experienced this is Wrath.But adding it as a general update anyway.
	self:RegisterEvent("PARTY_LEADER_CHANGED", "QueueRosterUpdate")
	self:RegisterEvent("GROUP_ROSTER_UPDATE", "QueueRosterUpdate")

	-- Blizzard re-sorts a group header on roster and name events only, so role
	-- sorting would sit stale until the next roster change without this.
	self:RegisterEvent("PLAYER_ROLES_ASSIGNED", "QueueRosterUpdate")

	-- Sometimes offline coloring remains when a member comes back online. Why?
	-- Not sure if this is something we should force update as the health element
	-- is already registered for this event. Leaving this comment here while I decide.
end

-- Redraws every party portrait. Used when a spec resolves through inspect, which
-- happens long after the frame was first drawn.
PartyFrameMod.UpdatePortraits = function(self)
	for frame in next,Units do
		if (frame.Portrait and frame.Portrait.ForceUpdate) then
			frame.Portrait:ForceUpdate()
		end
	end
end

PartyFrameMod.UpdateSettings = function(self)
	if (self:IsNativeGroupFrame()) then return end
	MigrateShowPlayer(self.db and self.db.profile)
	local saved = self.db.profile
	local settings = ns.LayoutPresets and ns.LayoutPresets:GetSettings("PartyFrames", saved) or saved
	self.presetSettings = settings ~= saved and settings or nil

	ns.UnitFrameModule.UpdateSettings(self)

	local profile = self.db and self.db.profile
	ns.SpecIcons.Bind(self, profile and profile.usePortraitSpecIcons, "UpdatePortraits")
	self:UpdatePortraits()

	-- Once ours have replaced them, Blizzard's group frames stay hidden and inert for
	-- the rest of the session - their events are gone and nothing recorded what they
	-- were. The next load leaves them alone, so point the player at a reload instead
	-- of letting them stare at an empty screen wondering what happened.
	-- Only a toggle made during this session leaves Blizzard's frames stranded.
	-- Being disabled in the profile at login means they were never touched, so the
	-- prompt has to compare against the previous state rather than the current one.
	local enabled = (profile and profile.enabled) and true or false
	local wasEnabled = self.__blizzardFrameHandoverState
	self.__blizzardFrameHandoverState = enabled

	if (wasEnabled == true and not enabled) then
		local quarantine = ns.WoW12BlizzardQuarantine
		if (quarantine and quarantine.PromptBlizzardFrameReload) then
			quarantine.PromptBlizzardFrameReload()
		end
	end
end

PartyFrameMod.OnEnable = function(self)
	if (self:IsNativeGroupFrame()) then return self:Disable() end

	MigrateShowPlayer(self.db and self.db.profile)

	self:DisableBlizzard()
	self:CreateUnitFrames()
	self:CreateAnchor(PARTY)
	self:CreatePetAnchor()

	self:RegisterEvent("PLAYER_ENTERING_WORLD", "OnEvent")
	self:RegisterEvent("PLAYER_REGEN_ENABLED", "OnEvent")

	if (not self.__hookedMFMPartyAnchorSync) then
		local manager = ns:GetModule("MovableFramesManager", true)
		if (manager) then
			self.__hookedMFMPartyAnchorSync = true
			self:SecureHook(manager, "UpdateMovableFrameAnchors", "UpdateAnchorAndMouseForLock")
			self:SecureHook(manager, "HideMovableFrameAnchors", "UpdateAnchorAndMouseForLock")
		end
	end

	ns.MovableModulePrototype.OnEnable(self)
	self:UpdateAnchorAndMouseForLock()
end



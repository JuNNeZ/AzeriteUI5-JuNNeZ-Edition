-- The shared large-raid body (Components/UnitFrames/Units/RaidLarge.lua), offline.
--
-- Loads RaidLarge.lua under permissive stubs and checks that it builds RaidFrame25 and
-- RaidFrame40 with their own defaults, secure header attributes, header sizes and button
-- placement (both grouped layouts and the generic one). Given the old Raid25.lua and
-- Raid40.lua (git show 9292b5f:Components/UnitFrames/Units/Raid25.lua, and Raid40.lua),
-- it also loads those and compares every one of those answers, so the merge is shown
-- to change nothing except the one intended fix: Raid40
-- now takes Raid25's maxColumns fallback. It cannot show secure headers in combat.
--
-- lua Tools/Harness/raid_merge_harness.lua . [old Raid25.lua] [old Raid40.lua]

local root = arg and arg[1] or "."
local old25, old40 = arg and arg[2], arg and arg[3]

local checks, failures = 0, 0
local function check(value, label, detail)
	checks = checks + 1
	if (not value) then
		failures = failures + 1
		print("FAIL: " .. label .. (detail ~= nil and ("  (" .. tostring(detail) .. ")") or ""))
	end
end

local function DeepEqual(a, b)
	if (type(a) ~= type(b)) then return false end
	if (type(a) ~= "table") then return a == b end
	for k, v in pairs(a) do if (not DeepEqual(v, b[k])) then return false end end
	for k in pairs(b) do if (a[k] == nil) then return false end end
	return true
end

local function Copy(t)
	if (type(t) ~= "table") then return t end
	local out = {}
	for k, v in pairs(t) do out[k] = Copy(v) end
	return out
end

-- A table that answers any field with a callable stub.
local Auto
local AutoMT = {
	__index = function(t, k) local v = Auto(); rawset(t, k, v); return v end,
	__call = function() return Auto() end
}
Auto = function() return setmetatable({}, AutoMT) end

_G.InCombatLockdown = function() return false end
_G.UnitInRaid = nil
_G.UnitExists = function() return false end
_G.UnitName = function(unit) return unit end
_G.GetRaidRosterInfo = nil
_G.RAID = "Raid"
_G.CreateFrame = function() return Auto() end
_G.UIParent = Auto()
_G.hooksecurefunc = function() end
_G.LibStub = function() return Auto() end

local function NewNamespace()
	local modules = {}
	local ns = setmetatable({
		Prefix = "AzeriteUI",
		oUF = Auto(),
		Colors = Auto(),
		UnitFrameModule = {},
		MovableModulePrototype = { defaults = { enabled = true } },
		LayoutPresets = false, -- keep the permissive stub from inventing an active preset
		API = setmetatable({
			GetEffectiveScale = function() return 1 end,
			GetMedia = function() return "" end,
			GetFont = function() return {} end,
			-- Components/UnitFrames/Functions.lua's guard, reading whatever UnitIsUnit the test installs.
			SafeUnitIsUnit = function(a, b) return UnitIsUnit(a, b) == true end
		}, AutoMT),
		GetConfig = function(name)
			if (name == "RaidFrames" or name == "Raid5Frames") then return { UnitSize = { 80, 40 } } end
			return Auto()
		end
	}, AutoMT)
	ns.Merge = function(self, target, source)
		for k, v in pairs(source) do if (target[k] == nil) then target[k] = Copy(v) end end
		return target
	end
	ns.NewModule = function(self, name)
		local module = setmetatable({ GetName = function() return name end }, AutoMT)
		modules[name] = module
		return module
	end
	return ns, modules
end

local function Load(path, ns)
	local chunk, err = loadfile(path)
	if (not chunk) then error("could not load " .. path .. ": " .. tostring(err)) end
	chunk("AzeriteUI5_JuNNeZ_Edition", ns)
end

-- Header children, raid1..raidN, recording where each button is put.
local function Buttons(count)
	local header = { name = "header", points = {} }
	local buttons = {}
	for i = 1, count do
		local button = { name = "raid" .. i, points = {} }
		button.GetAttribute = function(self, key) if (key == "unit") then return self.name end end
		button.GetName = function() return string.format("UnitButton%02d", i) end
		button.SetSize = function() end
		button.ClearAllPoints = function(self) self.points = {} end
		button.SetPoint = function(self, point, relative, relativePoint, x, y)
			self.points[#self.points + 1] = table.concat({ tostring(point), relative and relative.name or "nil",
				tostring(relativePoint), string.format("%.2f", x or 0), string.format("%.2f", y or 0) }, " ")
		end
		buttons[i] = button
	end
	header.GetAttribute = function(self, key)
		local index = tonumber(key:match("^child(%d+)$"))
		return index and buttons[index] or nil
	end
	header.GetNumChildren = function() return 0 end
	header.GetChildren = function() end
	header.SetSize = function(self, w, h) self.size = string.format("%.2f x %.2f", w, h) end
	return header, buttons
end

-- Everything one module answers for one profile.
local function Answers(module, profile, count)
	module.db = { profile = profile }
	local out = {}
	out.attributes = { module:GetHeaderAttributes() }
	out.headerSize = { module:GetHeaderSize() }
	out.sizes = {}
	for n = 0, 40 do out.sizes[n] = { module:GetCalculatedHeaderSize(n) } end
	local header, buttons = Buttons(count or 23)
	module.GetUnitFrameOrHeader = function() return header end
	module:ConfigureChildren()
	out.placed = {}
	for i, button in ipairs(buttons) do out.placed[i] = table.concat(button.points, " | ") end
	out.placedHeader = header.size
	return out
end

local function Variants(defaults)
	local base = Copy(defaults.profile)
	local generic = Copy(base)
	generic.point = "BOTTOM"
	local desc = Copy(base)
	desc.sortDir = "DESC"
	local noMax = Copy(base)
	noMax.maxColumns = nil
	return { default = base, generic = generic, desc = desc, noMax = noMax }
end

--------------------------------------------------------------------------
-- The shared file on its own.
--------------------------------------------------------------------------
local ns, modules = NewNamespace()
Load(root .. "/Components/UnitFrames/UnitFrame.lua", ns)
local unitFrames = modules.UnitFrames
unitFrames.db = { profile = {} }
Load(root .. "/Components/UnitFrames/Units/RaidLarge.lua", ns)
local r25, r40 = modules.RaidFrame25, modules.RaidFrame40
check(r25 and r40, "RaidLarge.lua builds RaidFrame25 and RaidFrame40")

check(r25.layoutSpec.privateAuraSize == 16 and r40.layoutSpec.privateAuraSize == 14, "private aura size: 16 for 25, 14 for 40")
check(r25.layoutSpec.label == " (25)" and r40.layoutSpec.label == " (40)", "mover labels unchanged")
check(r25.layoutSpec.groupsAsColumns == true and r40.layoutSpec.groupsAsColumns == false, "25 lays groups as columns, 40 as rows")

local d25, d40 = r25:GenerateDefaults(), r40:GenerateDefaults()
check(d25 ~= d40 and d25.profile ~= d40.profile, "each module has its own defaults table")
check(d25.profile.useInRaid25 == true and d25.profile.useInRaid40 == false and d25.profile.point == "TOP"
	and d25.profile.maxColumns == 5 and d25.profile.columnAnchorPoint == "LEFT", "Raid25's own defaults")
check(d40.profile.useInRaid40 == true and d40.profile.useInRaid25 == false and d40.profile.point == "LEFT"
	and d40.profile.maxColumns == 8 and d40.profile.columnAnchorPoint == "TOP", "Raid40's own defaults")

local a25 = Answers(r25, Copy(d25.profile))
local a40 = Answers(r40, Copy(d40.profile))
check(a25.attributes[1] == "AzeriteUIRaid25" and a40.attributes[1] == "AzeriteUIRaid40", "secure header names unchanged")
-- Raid25 lays groups as columns, Raid40 as rows: raid6 (group 2, slot 1).
check(a25.placed[6]:match("^TOPLEFT header TOPLEFT 90%.00 %-0%.00$") ~= nil, "Raid25: group 2 is the next column", a25.placed[6])
check(a40.placed[6]:match("^TOPLEFT header TOPLEFT 0%.00 %-44%.00$") ~= nil, "Raid40: group 2 is the next row", a40.placed[6])

-- Group layout (Neil, 2026-12-11): AUTO keeps each size's own, COLUMNS / ROWS choose.
check(d25.profile.groupLayout == "AUTO" and d40.profile.groupLayout == "AUTO", "groupLayout defaults to AUTO")
local function WithLayout(module, defaults, layout)
	local profile = Copy(defaults.profile)
	profile.groupLayout = layout
	return Answers(module, profile)
end
check(DeepEqual(WithLayout(r25, d25, "COLUMNS"), a25), "Raid25 COLUMNS is its own layout")
check(DeepEqual(WithLayout(r40, d40, "ROWS"), a40), "Raid40 ROWS is its own layout")
check(DeepEqual(WithLayout(r25, d25, "BOGUS"), a25), "Raid25 ignores an unknown groupLayout")
local rows25 = WithLayout(r25, d25, "ROWS")
check(rows25.placed[6]:match("^TOPLEFT header TOPLEFT 0%.00 %-44%.00$") ~= nil, "Raid25 ROWS: group 2 is the next row", rows25.placed[6])
check(rows25.placed[2]:match("^TOPLEFT header TOPLEFT 90%.00 %-0%.00$") ~= nil, "Raid25 ROWS: slot 2 is beside slot 1", rows25.placed[2])
check(DeepEqual(rows25.headerSize, a40.headerSize), "Raid25 ROWS mover is Raid40's shape", table.concat(rows25.headerSize, "x"))
local cols40 = WithLayout(r40, d40, "COLUMNS")
check(cols40.placed[6]:match("^TOPLEFT header TOPLEFT 90%.00 %-0%.00$") ~= nil, "Raid40 COLUMNS: group 2 is the next column", cols40.placed[6])
check(DeepEqual(cols40.headerSize, a25.headerSize), "Raid40 COLUMNS mover is Raid25's shape", table.concat(cols40.headerSize, "x"))
-- The chosen layout also wins over a preset's geometry (the healer preset uses columns).
do
	local healerColumns = { point = "TOP", xOffset = 0, yOffset = -12, columnSpacing = 12, columnAnchorPoint = "LEFT" }
	ns.LayoutPresets = {
		GetHeaderProfile = function(_, _, profile) return setmetatable(Copy(healerColumns), { __index = profile }) end,
		ControlsMover = function() return false end,
		UpdatePixelSnapping = function() end
	}
	local presetRows = WithLayout(r25, d25, "ROWS")
	check(presetRows.placed[6]:match("^TOPLEFT header TOPLEFT 0%.00 %-44%.00$") ~= nil, "ROWS wins over the healer preset", presetRows.placed[6])
	local presetAuto = WithLayout(r25, d25, "AUTO")
	check(presetAuto.placed[6]:match("^TOPLEFT header TOPLEFT 92%.00 %-0%.00$") ~= nil, "AUTO keeps the healer preset's columns", presetAuto.placed[6])
	ns.LayoutPresets = false
end

-- Raid40 with no maxColumns now falls back to its default (8), as Raid25 always did.
local noMax = Copy(d40.profile)
noMax.maxColumns = nil
noMax.point = "BOTTOM"
r40.db = { profile = noMax }
local w = r40:GetCalculatedHeaderSize(40)
noMax.maxColumns = 8
local w8 = r40:GetCalculatedHeaderSize(40)
check(w == w8, "Raid40 without maxColumns uses its default 8, not 1", tostring(w) .. " vs " .. tostring(w8))

local function ReadHeaderMaxColumns(_, _, ...)
	for index = 1, select("#", ...), 2 do
		local key, value = select(index, ...)
		if (key == "maxColumns") then return value end
	end
end

for _, raid in ipairs({ { r25, d25 }, { r40, d40 } }) do
	local module, defaults = raid[1], raid[2]
	local profile = Copy(defaults.profile)
	profile.useInParties = true
	profile.useInRaid5, profile.useInRaid10, profile.useInRaid25, profile.useInRaid40 = false, false, false, false
	profile.maxColumns = 1
	module.db = { profile = profile }
	check(ReadHeaderMaxColumns(module:GetHeaderAttributes()) == 1, module:GetName() .. " keeps one column for parties only")
	local width, height = module:GetHeaderSize()
	local partyWidth, partyHeight = module:GetCalculatedHeaderSize(5)
	check(width == partyWidth and height == partyHeight, module:GetName() .. " sizes the party-only header for five units")
	profile[module == r25 and "useInRaid25" or "useInRaid40"] = nil
	check(ReadHeaderMaxColumns(module:GetHeaderAttributes()) == 8, module:GetName() .. " inherits the default for an absent raid setting")
end

-- A refresh writes the layout once, then forces a rebuild using those attributes.
Load(root .. "/Components/UnitFrames/GroupSorting.lua", ns)
_G.RegisterAttributeDriver = function() end
_G.UnregisterAttributeDriver = function() end
_G.GetTime = function() return 1 end
ns.WoW10 = false
for _, raid in ipairs({ { r25, d25 }, { r40, d40 } }) do
	local module, defaults = raid[1], raid[2]
	local header, attributes, writes = Auto(), { ["oUF-headerType"] = "group" }, {}
	header.GetChildren = function() end
	header.GetNumChildren = function() return 0 end
	header.GetAttribute = function(_, key) return attributes[key] end
	header.SetAttribute = function(_, key, value)
		attributes[key] = value
		writes[key] = (writes[key] or 0) + 1
		if (key == "azeriteHeaderRefresh") then
			check(attributes.point == defaults.profile.point and attributes.groupBy == "ASSIGNEDROLE"
				and attributes.sortDir == "DESC" and attributes.groupFilter == "2,4"
				and attributes["initial-width"] == 80 and attributes["initial-height"] == 40,
				module:GetName() .. " rebuilds with the current layout, sorting and filter")
		end
	end
	ns.oUF.SpawnHeader = function() return header end
	ns.WoW12BlizzardQuarantine = { GetRaidGroupFilter = function() return "2,4" end }
	module.db = { profile = Copy(defaults.profile) }
	module.db.profile.sortDir = "DESC"
	module.frame = false
	module.IsNativeGroupFrame = function() return false end
	module.GetUnitFrameOrHeader = function() return header end
	module:CreateUnitFrames()
	module:UpdateHeader()
	local singleWrites = true
	for _, key in ipairs({ "groupBy", "groupingOrder", "sortMethod", "sortDir", "groupFilter", "point",
		"xOffset", "yOffset", "unitsPerColumn", "maxColumns", "columnSpacing", "columnAnchorPoint" }) do
		singleWrites = singleWrites and writes[key] == 1
	end
	check(singleWrites, module:GetName() .. " writes each layout attribute once per refresh")
	check(writes.azeriteHeaderRefresh == 1, module:GetName() .. " still forces a header refresh")
end

-- Instance transitions rebuild the visibility driver with the current profile.
Load(root .. "/Components/UnitFrames/Units/Raid5.lua", ns)
local r5 = modules.RaidFrame5
ns.db = { global = {} }
ns.UnitFrame.Spawn = function() return Auto() end
r5.IsNativeGroupFrame = function() return false end
r5.GetUnitFrameOrHeader = function(self) return self.frame and self.frame.content end
r5.frame = false
r5.db = { profile = Copy(r5:GenerateDefaults().profile) }
r5:CreateUnitFrames()

local content, inCombat
_G.IsInInstance = function() return content ~= "none", content end
_G.InCombatLockdown = function() return inCombat end
for _, module in ipairs({ r5, r25, r40 }) do
	local header = module:GetUnitFrameOrHeader()
	module.UpdateUnits = function() end
	module.ConfigureChildren = function() end
	header.ForceSecureUpdate = function() end
	content = "pvp"
	unitFrames.db.profile.hideRaidFramesInBattlegrounds = nil
	module:OnEvent("PLAYER_ENTERING_WORLD")
	local ordinaryDriver = header.visibility
	check(ordinaryDriver:match("^%[@raid26,exists%]"), module:GetName() .. " defaults to ordinary visibility in battlegrounds")
	unitFrames.db.profile.hideRaidFramesInBattlegrounds = true
	inCombat = true
	module:OnEvent("PLAYER_ENTERING_WORLD")
	check(header.visibility == ordinaryDriver and module.needHeaderUpdate, module:GetName() .. " defers a protected driver change")
	inCombat = false
	module:OnEvent("PLAYER_REGEN_ENABLED")
	check(header.visibility == "hide", module:GetName() .. " hides on the combat retry in a battleground")
	for _, instance in ipairs({ "party", "raid", "arena", "none" }) do
		content = instance
		module:OnEvent("PLAYER_ENTERING_WORLD")
		check(header.visibility == ordinaryDriver, module:GetName() .. " restores ordinary visibility in " .. instance)
	end
end

-- Arena's ally column leaves the player in the separate player frame. The
-- actual Raid5 unit-driver path must use the preset on roster changes too.
local ownRaidToken, firstDriver = "raid1", nil
local oldExists, oldIsUnit, oldRegister = UnitExists, UnitIsUnit, RegisterAttributeDriver
_G.UnitExists = function(unit) return unit == "raid1" or unit == "raid2" or unit == "party1" end
_G.UnitIsUnit = function(unit, other) return unit == ownRaidToken and other == "player" end
local child = Auto()
local r5Header = r5:GetUnitFrameOrHeader()
r5Header.GetAttribute = function(_, key) if (key == "child1") then return child end end
_G.RegisterAttributeDriver = function(frame, key, driver)
	if (frame == child and key == "unit") then firstDriver = driver end
end
ns.LayoutPresets = { GetHeaderProfile = function(_, name, profile)
	if (name ~= "RaidFrame5") then return profile end
	return setmetatable({ showPlayerInParty = false, showPlayerInRaid = false }, { __index = profile })
end }
r5:Update()
check(firstDriver and firstDriver:find("[group:raid]raid2", 1, true)
	and firstDriver:find("[nogroup:raid]party1", 1, true), "Arena ally driver skips the player")
ownRaidToken = "raid2"
r5:OnEvent("GROUP_ROSTER_UPDATE")
check(firstDriver and firstDriver:find("[group:raid]raid1", 1, true), "Arena ally driver tracks a roster reorder")
ns.LayoutPresets = false
r5:Update()
check(firstDriver and firstDriver:find("[nogroup:raid]player", 1, true), "Standard ally driver restores the saved player setting")
_G.UnitExists, _G.UnitIsUnit, _G.RegisterAttributeDriver = oldExists, oldIsUnit, oldRegister

--------------------------------------------------------------------------
-- Against the old files, when given.
--------------------------------------------------------------------------
local function Compare(oldPath, newModule, name)
	local oldNs, oldModules = NewNamespace()
	Load(oldPath, oldNs)
	local old = oldModules[name]
	check(old, "the old " .. name .. " loads")
	if (not old) then return end
	local oldDefaults, newDefaults = old:GenerateDefaults(), newModule:GenerateDefaults()
	check(DeepEqual(oldDefaults, newDefaults), name .. ": defaults identical")
	for variant, profile in pairs(Variants(oldDefaults)) do
		local before = Answers(old, Copy(profile))
		local after = Answers(newModule, Copy(profile))
		local intended = (variant == "noMax" and name == "RaidFrame40")
		local differs
		for i = 1, math.max(#before.attributes, #after.attributes) do
			if (not DeepEqual(before.attributes[i], after.attributes[i])) then
				differs = string.format("#%d %s vs %s", i, tostring(before.attributes[i]), tostring(after.attributes[i]))
				break
			end
		end
		check(not differs, name .. " " .. variant .. ": header attributes identical", differs)
		check(intended or DeepEqual(before.sizes, after.sizes), name .. " " .. variant .. ": header sizes identical")
		check(intended or DeepEqual(before.headerSize, after.headerSize), name .. " " .. variant .. ": header size identical")
		local same = DeepEqual(before.placed, after.placed) and before.placedHeader == after.placedHeader
		if (intended) then
			check(true, "")
		else
			check(same, name .. " " .. variant .. ": every button placed identically",
				(before.placed[6] or "") .. " vs " .. (after.placed[6] or ""))
		end
	end
end

if (old25 and old40) then
	Compare(old25, r25, "RaidFrame25")
	Compare(old40, r40, "RaidFrame40")
else
	print("(no old files given: the comparison with Raid25.lua/Raid40.lua was skipped)")
end

-- Invite bursts keep one timer. A full roster refresh takes precedence over a leader-only redraw.
for _, module in ipairs({ r25, r40 }) do
	local timers, headers, units = {}, 0, 0
	local enabled = true
	_G.C_Timer = { After = function(delay, callback)
		timers[#timers + 1] = callback
		check(delay > 0 and delay <= .1, "roster batching has a short fixed window")
	end }
	local raid = {
		QueueRosterUpdate = module.QueueRosterUpdate,
		Update = module.Update,
		IsEnabled = function() return enabled end,
		UpdateHeader = function() headers = headers + 1 end,
		UpdateUnits = function() units = units + 1 end
	}
	raid:QueueRosterUpdate("PARTY_LEADER_CHANGED")
	raid:QueueRosterUpdate("GROUP_ROSTER_UPDATE")
	raid:QueueRosterUpdate("PLAYER_ROLES_ASSIGNED")
	check(#timers == 1 and headers == 0 and units == 0, module:GetName() .. " defers a burst once")
	timers[1]()
	check(headers == 1 and units == 1, module:GetName() .. " applies one full refresh")
	raid:QueueRosterUpdate("PARTY_LEADER_CHANGED")
	timers[2]()
	check(headers == 1 and units == 2, module:GetName() .. " leader-only change redraws units")
	raid:QueueRosterUpdate("GROUP_ROSTER_UPDATE")
	enabled = false
	timers[3]()
	check(headers == 1 and units == 2, module:GetName() .. " skips queued work while disabled")
end

print(string.format("raid merge: %d checks, %d failures", checks, failures))
os.exit(failures == 0 and 0 or 1)

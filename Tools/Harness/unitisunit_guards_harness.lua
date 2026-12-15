-- UnitIsUnit guards, the rest (FixLog 2026-12-15, after the target-highlight guards). Offline only.
--
-- UnitIsUnit is SecretWhenUnitComparisonRestricted on both clients. After the highlight fix,
-- direct calls were left in AzeriteUI (GroupSorting, GroupSpecCache x2, RangeFade, Party's
-- subgroup lookup, the debug ExecuteProbe) and in the bundled oUF (additionalpower x3,
-- alternativepower, classpower x2, masterlooterindicator, powerprediction, restingindicator,
-- runes, stagger, the [group] tag).
--
-- 1. oUF Private.unitIsUnit (new, as upstream) is cut out of private.lua and run: same token,
--    readable yes/no, secret answer, tokens the game will not compare, secret/nil tokens.
-- 2. restingindicator's Enable and masterlooterindicator's Update run on the real files
--    with secret answers: no error, the plain result.
-- 3. The [group] tag string runs with readable and secret answers.
-- 4. Source scan: every remaining UnitIsUnit in Components, Core, Options, WoW11, the debug
--    addon and Libs/oUF goes through a guard.
-- lua Tools/Harness/unitisunit_guards_harness.lua .

local root = arg[1] or "."
local checks, failures = 0, 0
local function check(value, label)
	checks = checks + 1
	if (not value) then
		failures = failures + 1
		print("FAIL: " .. label)
	end
end

local function read(path)
	local f = io.open(root .. "/" .. path, "rb")
	if (not f) then return nil end
	local s = f:read("*a")
	f:close()
	return (s:gsub("\r\n", "\n"))
end

local secretMeta = {}
local function boom() error("secret value used in Lua logic", 2) end
for _, k in ipairs({ "__lt", "__le", "__add", "__sub", "__concat", "__len", "__unm" }) do secretMeta[k] = boom end
local seen = {}
local function Secret() return setmetatable({}, secretMeta) end
local function issecretvalue(v)
	local secret = type(v) == "table" and getmetatable(v) == secretMeta
	if (secret) then seen[v] = true end
	return secret
end

local W = { same = {}, secret = false, canCompare = true }
local function UnitIsUnit(a, b)
	if (W.secret) then local s = Secret(); W.last = s; return s end
	return a == b or W.same[a .. "=" .. b] == true or W.same[b .. "=" .. a] == true
end
local C_Secrets = { CanCompareUnitTokens = function() return W.canCompare end }

---------------------------------------------------------------------------
-- 1. Private.unitIsUnit
---------------------------------------------------------------------------
local psrc = read("Libs/oUF/private.lua") or ""
local a = psrc:find("function Private.unitIsUnit", 1, true)
local b = a and psrc:find("\nend\n", a, true)
check(a and b, "Private.unitIsUnit found")
local Private = {}
if (a and b) then
	local env = setmetatable({ Private = Private, issecretvalue = issecretvalue, C_Secrets = C_Secrets,
		UnitIsUnit = function(...) return UnitIsUnit(...) end }, { __index = _G })
	local chunk = assert(loadstring(psrc:sub(a, b + 4), "private"))
	setfenv(chunk, env)
	chunk()
end
local unitIsUnit = Private.unitIsUnit
check(type(unitIsUnit) == "function", "Private.unitIsUnit defined")
if (unitIsUnit) then
	W.same = { ["vehicle=player"] = true }
	check(unitIsUnit("player", "player") == true, "same token: yes")
	check(unitIsUnit("vehicle", "player") == true, "readable yes")
	check(unitIsUnit("party1", "player") == false, "readable no")
	W.secret = true
	local ok, r = pcall(unitIsUnit, "party1", "player")
	check(ok and r == false and seen[W.last], "secret answer: checked, no")
	ok, r = pcall(unitIsUnit, "player", "player")
	check(ok and r == true, "secret answer world, same token: still yes without asking")
	W.secret = false
	W.canCompare = false
	check(unitIsUnit("vehicle", "player") == false, "tokens the game will not compare: no")
	W.canCompare = true
	local st = Secret()
	ok, r = pcall(unitIsUnit, st, "player")
	check(ok and r == false and seen[st], "secret token: checked, no")
	check(unitIsUnit(nil, "player") == false, "nil token: no")
end

---------------------------------------------------------------------------
-- 2. Two real elements
---------------------------------------------------------------------------
local function LoadElement(file, extra)
	local added = {}
	local oUF = { Private = { unitIsUnit = unitIsUnit }, AddElement = function(_, name, update, enable) added.update, added.enable = update, enable end }
	local env = { issecretvalue = issecretvalue, C_Secrets = C_Secrets, UnitIsUnit = function(...) return UnitIsUnit(...) end }
	for k, v in pairs(extra or {}) do env[k] = v end
	setmetatable(env, { __index = _G })
	local chunk = assert(loadfile(root .. "/Libs/oUF/elements/" .. file))
	setfenv(chunk, env)
	chunk("AzeriteUI", { oUF = oUF })
	return added
end

do
	local el = LoadElement("restingindicator.lua", { IsResting = function() return true end })
	check(el.enable ~= nil, "restingindicator loads")
	local frame = { RestingIndicator = { Show = function() end, Hide = function() end, IsObjectType = function() return false end },
		RegisterEvent = function(self) self.registered = true end }
	W.secret = true
	local ok, r = pcall(el.enable, frame, "party1")
	check(ok and not r and not frame.registered, "resting: secret answer for another unit: not enabled, no error")
	ok, r = pcall(el.enable, frame, "player")
	check(ok and r == true and frame.registered, "resting: the player frame still enables")
	W.secret = false
end

do
	local el = LoadElement("masterlooterindicator.lua", {
		GetLootMethod = function() return "master", 1, nil end,
		UnitInParty = function() return true end, UnitInRaid = function() return nil end,
		IsInGroup = function() return true end, IsInRaid = function() return false end,
		C_PartyInfo = { GetLootMethod = function() return 2, 1, nil end },
		Enum = { LootMethod = { Masterlooter = 2 } },
	})
	check(el.update ~= nil, "masterlooterindicator loads")
	local shown
	local frame = { unit = "party2", MasterLooterIndicator = { SetShown = function(_, v) shown = v end } }
	W.secret = true
	local ok = pcall(el.update, frame, "PARTY_LOOT_METHOD_CHANGED")
	check(ok and (shown == false or shown == nil), "master looter: secret answer: hidden, no error")
	W.secret = false
end

---------------------------------------------------------------------------
-- 3. The [group] tag
---------------------------------------------------------------------------
do
	local tsrc = read("Libs/oUF/elements/tags.lua") or ""
	local body = tsrc:match("%['group'%] = %[%[(.-)%]%]")
	check(body ~= nil, "[group] tag found")
	if (body) then
		local env = setmetatable({
			issecretvalue = issecretvalue, C_Secrets = C_Secrets,
			UnitIsUnit = function(...) return UnitIsUnit(...) end,
			IsInRaid = function() return true end, GetNumGroupMembers = function() return 3 end,
			GetRaidRosterInfo = function(i) return "n", 0, i + 4 end,
		}, { __index = _G })
		local fn = assert(loadstring("return " .. body, "group"))
		setfenv(fn, env)
		local tag = fn()
		W.same = { ["target=raid2"] = true }
		check(tag("target") == 6, "[group]: readable match gives the subgroup")
		W.secret = true
		local ok, r = pcall(tag, "target")
		check(ok and r == nil and seen[W.last], "[group]: secret answers checked, no group, no error")
		W.secret = false
		W.canCompare = false
		check(tag("target") == nil, "[group]: tokens the game will not compare: no group")
		W.canCompare = true
	end
end

---------------------------------------------------------------------------
-- 4. Source scan
---------------------------------------------------------------------------
local files = {}
local p = io.popen('find "' .. root .. '/Components" "' .. root .. '/Core" "' .. root .. '/Options" "' .. root .. '/WoW11" "' .. root .. '/AzeriteUI5_JuNNeZ_Edition_Debug" "' .. root .. '/Libs/oUF" -name "*.lua" 2>/dev/null')
if (p) then
	for line in p:lines() do files[#files + 1] = line end
	p:close()
end
check(#files > 50, "source files listed (" .. #files .. ")")
-- A call is guarded when its line also checks the answer or runs through a known guard.
local GUARDED = { "Readable%(UnitIsUnit", "local match = UnitIsUnit", "local same = ", "pcall%(UnitIsUnit", "TryCall%(UnitIsUnit" }
local bad = {}
for _, path in ipairs(files) do
	local f = io.open(path, "rb")
	local src = f and f:read("*a") or ""
	if (f) then f:close() end
	src = src:gsub("\r\n", "\n")
	local n = 0
	for line in (src .. "\n"):gmatch("([^\n]*)\n") do
		n = n + 1
		local code = line:gsub("%-%-.*$", "")
		if (code:find("[^%w%._]UnitIsUnit%(") or code:find("^UnitIsUnit%(")) then
			local ok = false
			for _, g in ipairs(GUARDED) do
				if (code:find(g)) then ok = true break end
			end
			if (not ok) then bad[#bad + 1] = path:gsub("^.-/(%u)", "%1", 1) .. ":" .. n end
		end
	end
end
check(#bad == 0, "no unguarded UnitIsUnit left" .. (#bad > 0 and (": " .. table.concat(bad, ", ")) or ""))

local E = "Libs/oUF/elements/"
for _, f in ipairs({ "additionalpower", "alternativepower", "classpower", "masterlooterindicator", "powerprediction", "restingindicator", "runes", "stagger" }) do
	local s = read(E .. f .. ".lua") or ""
	check(s:find("local unitIsUnit = oUF.Private.unitIsUnit", 1, true), f .. ": uses Private.unitIsUnit")
end
for _, spec in ipairs({
	{ "Components/UnitFrames/GroupSorting.lua", 1 }, { "Components/UnitFrames/GroupSpecCache.lua", 2 },
	{ "Components/UnitFrames/RangeFade.lua", 1 }, { "AzeriteUI5_JuNNeZ_Edition_Debug/ExecuteProbe.lua", 1 },
}) do
	local s = read(spec[1]) or ""
	local _, n = s:gsub("SafeUnitIsUnit%(", "")
	check(n >= spec[2], spec[1] .. ": SafeUnitIsUnit used")
end
check((read("Components/UnitFrames/Units/Party.lua") or ""):find('ns.API.SafeUnitIsUnit("raid"..i, "player")', 1, true), "Party subgroup lookup uses SafeUnitIsUnit")

print(string.format("UnitIsUnit guards: %d checks, %d failures (offline only)", checks, failures))
os.exit(failures == 0 and 0 or 1)

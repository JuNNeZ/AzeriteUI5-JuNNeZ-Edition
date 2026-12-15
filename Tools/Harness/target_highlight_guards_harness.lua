-- Target highlight guards (FixLog 2026-12-15, follow-up to the portrait guards). Offline only.
--
-- UnitIsUnit is SecretWhenUnitComparisonRestricted on both clients. The target/focus
-- highlight of the Arena, Boss, Focus, Party, Pet, Raid (5) and large raid frames tested
-- its answer directly. They now ask ns.API.SafeUnitIsUnit (Components/UnitFrames/Functions.lua),
-- as Target.lua and ToT.lua already did.
--
-- 1. SafeUnitIsUnit is cut out of Functions.lua and run against stubs: readable answers,
--    a secret answer (falls back to readable GUIDs, else "no"), secret GUIDs, bad tokens.
--    The stand-in's __eq raises, so any comparison of a secret fails the run. (The helper
--    gates on type() before issecretvalue, so these checks do not ask that it was called.)
-- 2. Every TargetHighlight_Update is cut out of its file and run with secret UnitIsUnit
--    answers: no error, outline hidden; with readable ones: the right tint, as before.
-- 3. No direct UnitIsUnit(unit, "target"/"focus") is left in Components/UnitFrames/Units.
-- No rendering.
-- lua Tools/Harness/target_highlight_guards_harness.lua .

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
for _, k in ipairs({ "__lt", "__le", "__add", "__sub", "__concat", "__len", "__unm", "__eq" }) do secretMeta[k] = boom end
local seen = {}
local function Secret() return setmetatable({}, secretMeta) end
local function issecretvalue(v)
	local secret = type(v) == "table" and getmetatable(v) == secretMeta
	if (secret) then seen[v] = true end
	return secret
end

-- World: which tokens are the target/focus, and whether answers come back secret.
local W = { target = nil, focus = nil, secretIsUnit = false, secretGUID = false, guids = {} }
local function UnitIsUnit(a, b)
	if (W.secretIsUnit) then
		local s = Secret(); W.lastSecret = s; return s
	end
	return (b == "target" and W.target == a) or (b == "focus" and W.focus == a) or a == b
end
local function UnitGUID(u)
	if (W.secretGUID) then
		local s = Secret(); W.lastSecretGUID = s; return s
	end
	return W.guids[u]
end

---------------------------------------------------------------------------
-- 1. SafeUnitIsUnit
---------------------------------------------------------------------------
local fsrc = read("Components/UnitFrames/Functions.lua") or ""
local a = fsrc:find("local IsSecretValue = function(value)", 1, true)
local b = a and fsrc:find("\n--[[", fsrc:find("API.SafeUnitIsUnit = ", a, true) or a, true)
check(a and b, "SafeUnitIsUnit found")
local API = {}
if (a and b) then
	local env = setmetatable({
		API = API, issecretvalue = issecretvalue,
		UnitIsUnit = function(...) return UnitIsUnit(...) end,
		UnitGUID = function(...) return UnitGUID(...) end,
	}, { __index = _G })
	API.TryCall = function(func, ...) return pcall(func, ...) end
	local chunk = assert(loadstring(fsrc:sub(a, b), "SafeUnitIsUnit"))
	setfenv(chunk, env)
	chunk()
end
local Safe = API.SafeUnitIsUnit
check(type(Safe) == "function", "SafeUnitIsUnit defined")
if (Safe) then
	W.target = "party1"
	check(Safe("party1", "target") == true, "readable: party1 is the target")
	check(Safe("party2", "target") == false, "readable: party2 is not")
	W.secretIsUnit = true
	W.guids = { party1 = "Player-1", target = "Player-1", party2 = "Player-2" }
	local ok, r = pcall(Safe, "party1", "target")
	check(ok and r == true, "secret answer: readable GUIDs decide (match)")
	ok, r = pcall(Safe, "party2", "target")
	check(ok and r == false, "secret answer: readable GUIDs decide (no match)")
	W.secretGUID = true
	ok, r = pcall(Safe, "party1", "target")
	check(ok and r == false, "secret answer and secret GUIDs: no, without comparing")
	W.secretIsUnit, W.secretGUID = false, false
	check(Safe(nil, "target") == false and Safe("", "target") == false, "missing token: no")
	local st = Secret()
	ok, r = pcall(Safe, st, "target")
	check(ok and r == false, "secret token: no, without comparing")
end

---------------------------------------------------------------------------
-- 2. Every highlight function
---------------------------------------------------------------------------
local FILES = {
	{ "Arena.lua", "focus first" },
	{ "Boss.lua", "focus first" },
	{ "Focus.lua", "focus frame" },
	{ "Party.lua", "target first" },
	{ "Pet.lua", "focus first" },
	{ "Raid5.lua", "target first" },
	{ "RaidLarge.lua", "target first" },
}

local function Texture()
	local t = { shown = false }
	function t:Show() self.shown = true end
	function t:Hide() self.shown = false end
	function t:SetVertexColor(...) self.color = { ... } end
	return t
end

local TARGET, FOCUS = { 1, 0, 0 }, { 0, 0, 1 }

for _, spec in ipairs(FILES) do
	local file = spec[1]
	local src = read("Components/UnitFrames/Units/" .. file) or ""
	local s = src:find("local TargetHighlight_Update = function", 1, true)
	-- The function ends at the first line holding only "end" at its own indentation.
	local indent = s and src:sub(src:sub(1, s):match(".*\n()") or 1, s - 1) or ""
	local e = s and src:find("\n" .. indent .. "end\n", s, true)
	check(s and e, file .. ": TargetHighlight_Update found")
	if (s and e) then
		local body = src:sub(s, e + #indent + 4)
		check(not body:find("[^%.%w]UnitIsUnit%("), file .. ": no direct UnitIsUnit in the highlight")
		local env = setmetatable({
			ns = { API = API },
			unpack = unpack,
			UnitExists = function(u) return u ~= nil end,
			UnitIsUnit = function(...) return UnitIsUnit(...) end,
			RaidMod = { db = { profile = { showTargetHighlight = true } } },
			defaults = { profile = {} },
		}, { __index = _G })
		local chunk = loadstring(body .. "\nreturn TargetHighlight_Update", file)
		check(chunk ~= nil, file .. ": highlight compiles on its own")
		if (chunk) then
			setfenv(chunk, env)
			local Update = chunk()
			local el = Texture()
			el.colorTarget, el.colorFocus = TARGET, FOCUS
			local frame = { unit = file == "Focus.lua" and "focus" or "party1", TargetHighlight = el }
			local unit = frame.unit

			W.secretIsUnit, W.secretGUID = false, false
			W.target, W.focus = unit, nil
			W.guids = {}
			local ok = pcall(Update, frame, "PLAYER_TARGET_CHANGED")
			check(ok and el.shown, file .. ": readable target shows the outline")
			if (file ~= "Focus.lua") then
				check(el.color and el.color[1] == TARGET[1] and el.color[3] == TARGET[3], file .. ": target tint")
				W.target, W.focus = nil, unit
				ok = pcall(Update, frame, "PLAYER_FOCUS_CHANGED")
				check(ok and el.shown and el.color[3] == FOCUS[3], file .. ": readable focus shows the focus tint")
			end
			W.target, W.focus = nil, nil
			ok = pcall(Update, frame, "PLAYER_TARGET_CHANGED")
			check(ok and not el.shown, file .. ": neither: hidden")

			-- Secret answers, unreadable GUIDs: no error, hidden.
			el.shown = true
			W.secretIsUnit, W.secretGUID = true, true
			ok = pcall(Update, frame, "PLAYER_TARGET_CHANGED")
			check(ok and not el.shown, file .. ": secret UnitIsUnit and GUIDs: no error, hidden")
			W.secretIsUnit, W.secretGUID = false, false
		end
	end
end

---------------------------------------------------------------------------
-- 3. Nothing left behind
---------------------------------------------------------------------------
for _, spec in ipairs(FILES) do
	local src = read("Components/UnitFrames/Units/" .. spec[1]) or ""
	local code = src:gsub("%-%-%[%[.-%]%]", ""):gsub("%-%-[^\n]*", "")
	check(not code:find('[^%.%w]UnitIsUnit%(unit, "target"%)') and not code:find('[^%.%w]UnitIsUnit%(unit, "focus"%)'),
		spec[1] .. ": no direct UnitIsUnit(unit, target/focus)")
end

print(string.format("Target highlight guards: %d checks, %d failures (offline only)", checks, failures))
os.exit(failures == 0 and 0 or 1)

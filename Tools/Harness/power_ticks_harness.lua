-- Forever energy and mana ticks (Components/UnitFrames/PowerTicks.lua; peer audit item 4,
-- Docs/Peer Audit - Check In Game First.md; FixLog 2026-12-15). Offline only.
--
-- Loads the module against stubs and drives its event logic with chosen times:
-- tick detection, a cast's cost not counted as a tick (either event order), the
-- five-second rule, secret payloads ignored, rage/no-tick classes hidden, full mana
-- hidden through the curve result handed straight to SetAlpha (a "secret" object
-- that errors on any comparison or arithmetic), enable/disable, Retail no-op.
-- Then source contracts for the wiring. No rendering, taint or real client timing.
-- lua Tools/Harness/power_ticks_harness.lua .

local root = arg[1] or "."
local checks, failures = 0, 0
local function check(value, label)
	checks = checks + 1
	if (not value) then
		failures = failures + 1
		print("FAIL: " .. label)
	end
end
local function near(a, b) return type(a) == "number" and math.abs(a - b) < 1e-6 end

local function read(path)
	local f = io.open(root .. "/" .. path, "rb")
	if (not f) then return nil end
	local s = f:read("*a")
	f:close()
	return (s:gsub("\r\n", "\n"))
end

---------------------------------------------------------------------------
-- Stubs
---------------------------------------------------------------------------
-- A stand-in for a secret value: any comparison, arithmetic or concat raises.
local secretMeta = {}
local function boom() error("secret value used in Lua logic", 2) end
secretMeta.__lt, secretMeta.__le, secretMeta.__add, secretMeta.__sub = boom, boom, boom, boom
secretMeta.__mul, secretMeta.__div, secretMeta.__concat, secretMeta.__unm = boom, boom, boom, boom
local function Secret() return setmetatable({}, secretMeta) end
-- Equality between a table and a string never reaches a metamethod in Lua 5.1, so
-- the harness also records which secrets were checked before use.
local seenSecrets = {}
local function IsSecret(v)
	local secret = type(v) == "table" and getmetatable(v) == secretMeta
	if (secret) then seenSecrets[v] = true end
	return secret
end

local world = {
	now = 0, token = "ENERGY", ptype = 3,
	costs = {}, percentResult = 1, percentCalls = 0
}

local function NewRegion(kind)
	local r = { kind = kind, shown = true, points = {}, events = {}, scripts = {}, w = 80, h = 120, level = 5 }
	function r:Show() self.shown = true end
	function r:Hide() self.shown = false end
	function r:SetShown(v) self.shown = v and true or false end
	function r:IsShown() return self.shown end
	function r:GetHeight() return self.h end
	function r:GetWidth() return self.w end
	function r:SetFrameLevel(l) self.level = l end
	function r:GetFrameLevel() return self.level end
	function r:SetAllPoints() end
	function r:EnableMouse() end
	function r:ClearAllPoints() self.points = {} end
	function r:SetPoint(...) self.points[#self.points + 1] = { ... } end
	function r:SetSize(w, h) self.sw, self.sh = w, h end
	function r:SetTexture(t) self.texture = t end
	function r:SetBlendMode(m) self.blend = m end
	function r:SetVertexColor(...) self.color = { ... } end
	function r:SetAlpha(a) self.alpha = a end
	function r:RegisterUnitEvent(e, u) self.events[e] = u end
	function r:RegisterEvent(e) self.events[e] = true end
	function r:UnregisterAllEvents() self.events = {} end
	function r:SetScript(name, fn) self.scripts[name] = fn end
	function r:CreateTexture() local t = NewRegion("Texture") t.shown = true return t end
	return r
end

local function Load(isForever)
	local ns = { IsForever = isForever }
	local env = setmetatable({
		GetTime = function() return world.now end,
		UnitPowerType = function(unit) return world.ptype, world.token end,
		issecretvalue = IsSecret,
		Enum = { PowerType = { Mana = 0, Energy = 3 }, LuaCurveType = { Step = 1 } },
		C_Spell = { GetSpellPowerCost = function(id) return world.costs[id] end },
		C_CurveUtil = { CreateCurve = function()
			local c = { points = {} }
			function c:SetType(t) self.type = t end
			function c:AddPoint(x, y) self.points[#self.points + 1] = { x, y } end
			return c
		end },
		UnitPowerPercent = function(unit, ptype, usePredicted, curve)
			world.percentCalls = world.percentCalls + 1
			world.lastCurve = curve
			return world.percentResult
		end,
		CreateFrame = function() return NewRegion("Frame") end,
		pcall = pcall, ipairs = ipairs, type = type, error = error
	}, { __index = _G })
	local chunk = assert(loadfile(root .. "/Components/UnitFrames/PowerTicks.lua"))
	setfenv(chunk, env)
	chunk("AzeriteUI", ns)
	return ns
end

---------------------------------------------------------------------------
-- Retail: nothing is created
---------------------------------------------------------------------------
do
	local ns = Load(false)
	check(ns.PowerTicks ~= nil, "module loads on Retail")
	local owner = NewRegion("Frame")
	ns.PowerTicks.Attach(owner)
	check(owner.PowerTicks == nil, "Retail: Attach creates nothing")
	ns.PowerTicks.SetEnabled(owner, true) -- must not raise
	check(true, "Retail: SetEnabled is a no-op")
end

---------------------------------------------------------------------------
-- Forever
---------------------------------------------------------------------------
local ns = Load(true)
local PT = ns.PowerTicks
local owner = NewRegion("Frame")
owner.Power = NewRegion("StatusBar")
owner.ManaOrb = NewRegion("StatusBar")
local el = PT.Attach(owner)
check(el and owner.PowerTicks == el, "Forever: Attach creates the element")
check(PT.Attach(owner) == nil and owner.PowerTicks == el, "Attach twice keeps the first element")
check(el.Spark.texture == [[Interface\CastingBar\UI-CastingBar-Spark]] and el.Spark.blend == "ADD", "spark reuses the crystal's spark art, ADD blended")
check(el.Frame.shown == false, "element starts hidden")

-- Enable as a rogue.
world.token, world.ptype = "ENERGY", 3
PT.SetEnabled(owner, true)
check(el.Frame.events.UNIT_POWER_UPDATE == "player" and el.Frame.events.UNIT_SPELLCAST_SUCCEEDED == "player", "enabled: player power and cast events")
check(el.Frame.events.UNIT_DISPLAYPOWER == "player" and el.Frame.events.PLAYER_ENTERING_WORLD, "enabled: display power and world events")
check(el.Frame.scripts.OnUpdate ~= nil and el.Frame.shown, "enabled: shown with an OnUpdate")
check(el.token == "ENERGY", "rogue ticks energy")

local OnEvent, OnUpdate = el.Frame.scripts.OnEvent, el.Frame.scripts.OnUpdate

-- No tick seen yet: nothing to show.
world.now = 1
OnUpdate(el.Frame, .016)
check(not el.Spark.shown, "no tick seen yet: spark hidden")

-- A regen update becomes a tick once nothing claims it.
world.now = 10
OnEvent(el.Frame, "UNIT_POWER_UPDATE", "player", "ENERGY")
check(el.pending == 10 and el.lastTick == nil, "power change is pending first")
world.now = 10.05
OnUpdate(el.Frame, .016)
check(el.lastTick == nil, "not committed inside the cost window")
world.now = 10.2
OnUpdate(el.Frame, .016)
check(el.lastTick == 10 and el.pending == nil, "committed as a tick after the window")
world.now = 11
OnUpdate(el.Frame, .016)
local p, key = PT.GetProgress(el, 11)
check(near(p, .5) and key == "ENERGY", "one second after a tick: halfway, energy colour")
check(el.Spark.shown and near(el.Spark.alpha, PT.COLORS.ENERGY[4]), "energy spark shown at its alpha")
local pt = el.Spark.points[1]
check(pt and pt[2] == owner.Power and pt[3] == "BOTTOM" and near(pt[5], 60), "energy spark climbs the Power Crystal (half of 120)")
check(world.percentCalls == 0, "energy never asks for the mana percent")

-- Full energy: no updates, the cycle continues.
p = PT.GetProgress(el, 10 + 2 * 7 + .5)
check(near(p, .25), "cycle carries on without updates (full energy)")

-- A cast with an energy cost: its update is not a tick (cast first).
world.costs[1752] = { { type = 3, cost = 40 } }
world.now = 20
OnEvent(el.Frame, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast-guid", 1752)
world.now = 20.02
OnEvent(el.Frame, "UNIT_POWER_UPDATE", "player", "ENERGY")
check(el.pending == nil, "cost after cast event is not pending")
world.now = 20.3
OnUpdate(el.Frame, .016)
check(el.lastTick == 10, "energy cost not taken as a tick (cast first)")

-- Update first, then the cast that caused it.
world.now = 30
OnEvent(el.Frame, "UNIT_POWER_UPDATE", "player", "ENERGY")
world.now = 30.03
OnEvent(el.Frame, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast-guid", 1752)
world.now = 30.3
OnUpdate(el.Frame, .016)
check(el.lastTick == 10 and el.pending == nil, "energy cost not taken as a tick (update first)")

-- A cast without a cost does not hide a real tick.
world.costs[2] = nil
world.now = 40
OnEvent(el.Frame, "UNIT_POWER_UPDATE", "player", "ENERGY")
OnEvent(el.Frame, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast-guid", 2)
world.now = 40.2
OnUpdate(el.Frame, .016)
check(el.lastTick == 40, "free cast leaves the tick alone")

-- Other power types and secret payloads are ignored.
world.now = 50
OnEvent(el.Frame, "UNIT_POWER_UPDATE", "player", "COMBO_POINTS")
check(el.pending == nil, "other power type ignored")
local secretToken = Secret()
local ok = pcall(OnEvent, el.Frame, "UNIT_POWER_UPDATE", "player", secretToken)
check(ok and el.pending == nil and seenSecrets[secretToken], "secret power token checked and ignored")
local secretSpell = Secret()
ok = pcall(OnEvent, el.Frame, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast-guid", secretSpell)
check(ok and seenSecrets[secretSpell], "secret spellID checked and ignored")
world.costs[99] = { { type = 3, cost = Secret() } }
ok = pcall(OnEvent, el.Frame, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast-guid", 99)
check(ok and el.lastCost ~= 50, "secret cost ignored without touching it")

-- Mana user: five-second rule and the full-mana curve.
world.token, world.ptype = "MANA", 0
OnEvent(el.Frame, "UNIT_DISPLAYPOWER", "player")
check(el.token == "MANA" and el.lastTick == nil, "form/resource change resets the cycle")
check(el.Frame.shown, "mana user keeps the element shown")
world.costs[133] = { { type = 0, cost = 30 } }
world.now = 100
OnEvent(el.Frame, "UNIT_POWER_UPDATE", "player", "MANA")
world.now = 100.2
OnUpdate(el.Frame, .016)
check(el.lastTick == 100, "mana tick detected")
world.now = 101
OnEvent(el.Frame, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast-guid", 133)
world.now = 101.01
OnEvent(el.Frame, "UNIT_POWER_UPDATE", "player", "MANA")
world.now = 103
OnUpdate(el.Frame, .016)
p, key = PT.GetProgress(el, 103)
check(near(p, .4) and key == "FIVE", "two seconds into the five-second rule: 40%, rule colour")
check(el.lastTick == 100, "mana cost not taken as a tick")
check(near(el.Spark.alpha, PT.COLORS.FIVE[4]), "five-second rule ignores the full-mana curve")
local mp = el.Spark.points[1]
check(mp and mp[2] == owner.ManaOrb, "mana spark climbs the Mana Orb")
check(mp and near(mp[5], 120 * .12 + (120 - 120 * .24) * .4), "orb spark stays inside the glass")
world.now = 106.5
p, key = PT.GetProgress(el, 106.5)
check(key == "MANA", "after five seconds: back to mana ticks")

-- Full mana: the curve result (secret) goes straight to SetAlpha.
local secretAlpha = Secret()
world.percentResult = secretAlpha
world.percentCalls = 0
ok = pcall(OnUpdate, el.Frame, .016)
check(ok, "full-mana check never compares the secret result")
check(world.percentCalls == 1 and el.Spark.alpha == secretAlpha, "curve result handed to SetAlpha unchanged")
local curve = world.lastCurve
check(curve and curve.type == 1 and #curve.points == 2 and curve.points[2][1] == 1 and curve.points[2][2] == 0, "step curve: alpha 0 at 100%")

-- Orb hidden (crystal mode): falls back to the crystal.
world.percentResult = 1
owner.ManaOrb.shown = false
OnUpdate(el.Frame, .016)
check(el.Spark.points[1] and el.Spark.points[1][2] == owner.Power, "orb hidden: spark on the crystal")
owner.ManaOrb.shown = true

-- Warrior: rage has no ticks.
world.token, world.ptype = "RAGE", 1
OnEvent(el.Frame, "UNIT_DISPLAYPOWER", "player")
check(el.token == nil and not el.Frame.shown, "rage: element hidden")
world.token, world.ptype = "ENERGY", 3

-- Disable.
PT.SetEnabled(owner, false)
check(next(el.Frame.events) == nil and el.Frame.scripts.OnUpdate == nil, "disabled: no events, no OnUpdate")
check(not el.Frame.shown and not el.Spark.shown, "disabled: hidden")
PT.SetEnabled(owner, false)
check(true, "disable twice is safe")

---------------------------------------------------------------------------
-- Source contracts
---------------------------------------------------------------------------
local mod = read("Components/UnitFrames/PowerTicks.lua") or ""
local code = mod:gsub("%-%-%[%[.-%]%]", ""):gsub("%-%-[^\n]*", "")
check(not code:find("UnitPower%(") , "module never reads UnitPower")
check(code:find("ns.IsForever", 1, true), "module gated on ns.IsForever")

local xml = read("Components/UnitFrames/UnitFrames.xml") or ""
local a, b = xml:find("PowerTicks.lua", 1, true), xml:find("Units\\Player.lua", 1, true)
check(a and b and a < b, "PowerTicks.lua loads before Units/Player.lua")

local player = read("Components/UnitFrames/Units/Player.lua") or ""
check(player:find("showPowerTicks = false", 1, true), "default off")
check(player:find("ns.PowerTicks.Attach(self)", 1, true), "player frame attaches the element")
check(player:find("ns.PowerTicks.SetEnabled(self.frame, self.db.profile.showPowerTicks)", 1, true), "Update applies the switch")

local opts = read("Options/OptionsPages/UnitFrames.lua") or ""
local optBlock = opts:match("suboptions%.args%.showPowerTicks = (%b{})")
check(optBlock and optBlock:find("not ns.IsForever", 1, true), "option hidden outside Forever")

local K1 = 'L["Show energy and mana ticks"]'
local K2 = 'L["A spark climbs the Power Crystal or Mana Orb'
for _, loc in ipairs({ "enUS", "deDE", "esES", "frFR", "itIT", "koKR", "ptBR", "ruRU", "zhCN", "zhTW" }) do
	local s = read("Locale/" .. loc .. ".lua") or ""
	check(s:find(K1, 1, true) and s:find(K2, 1, true), "locale " .. loc .. " has both strings")
end

print(string.format("Power ticks: %d checks, %d failures (offline only)", checks, failures))
os.exit(failures == 0 and 0 or 1)

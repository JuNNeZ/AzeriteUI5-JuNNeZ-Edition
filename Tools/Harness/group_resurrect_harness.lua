-- Resurrect offers and the dead class icon on group frames.
-- Loads the real Components/UnitFrames/GroupResurrect.lua and the real oUF resurrect
-- element against stubs, then replays cast and flag events in both orders. It cannot
-- say which order the live client sends them in, or how the icons look.
-- Run: lua.exe Tools/Harness/group_resurrect_harness.lua <addon root>
local root = arg[1] or '.'
local checks, failures = 0, 0
local function check(v, msg)
	checks = checks + 1
	if (not v) then failures = failures + 1; print("FAIL: " .. msg) end
end

local secretMeta = {}
for _, op in ipairs({ "__lt", "__le", "__add", "__sub", "__concat", "__index", "__call" }) do
	secretMeta[op] = function() error("used a secret value: " .. op) end
end
local SECRET = setmetatable({}, secretMeta)
issecretvalue = function(v) return rawequal(v, SECRET) end

local function Load(isForever)
	local now, timers, units, initializers, env = 100, {}, {}, {}, {}
	local watcher
	local function Widget(owner)
		local w = { shown = true, owner = owner, events = {} }
		function w:Show() self.shown = true end
		function w:Hide() self.shown = false end
		function w:SetPoint() end
		function w:SetAllPoints() end
		function w:SetTexture(t) self.texture = t end
		function w:GetTexture() return self.texture end
		function w:IsObjectType(t) return t == "Texture" end
		function w:AddMaskTexture() end
		function w:SetAtlas(a) self.atlas = a end
		function w:SetDesaturated(d) assert(type(d) == "boolean", "SetDesaturated wants a boolean"); self.desaturated = d end
		function w:SetVertexColor(r, g, b) self.color = { r, g, b } end
		function w:SetColorTexture(r, g, b) self.color = { r, g, b } end
		function w:CreateTexture() return Widget() end
		function w:CreateMaskTexture() return Widget() end
		function w:RegisterEvent(e) self.events[e] = true end
		function w:UnregisterEvent(e) self.events[e] = nil end
		function w:SetScript(_, fn) self.handler = fn; watcher = self end
		return w
	end
	local G = setmetatable({
		CreateFrame = function() return Widget() end,
		GetTime = function() return now end,
		IsInGroup = function() return true end,
		C_Timer = { After = function(d, fn) timers[#timers + 1] = { now + d, fn } end },
		C_Spell = { GetSpellName = function(id)
			return ({ [2006] = "Resurrection", [2010] = "Resurrection", [7328] = "Redemption", [139] = "Renew" })[id]
		end },
		UnitGUID = function(u) return units[u] and units[u].guid end,
		UnitClass = function(u) return "x", units[u].class end,
		UnitIsDeadOrGhost = function(u) return units[u].dead end,
		UnitIsFeignDeath = function(u) return units[u].feign or false end,
		UnitHasIncomingResurrection = function(u) return units[u].incoming or false end,
	}, { __index = _G })
	local element
	local ns = { IsForever = isForever, oUF = {
		RegisterInitCallback = function(_, fn) initializers[#initializers + 1] = fn end,
		AddElement = function(_, _, update, enable) element = { update = update, enable = enable } end } }
	for _, path in ipairs({ "/Libs/oUF/elements/resurrectindicator.lua", "/Components/UnitFrames/GroupResurrect.lua" }) do
		local chunk = assert(loadfile(root .. path))
		setfenv(chunk, G)("AzeriteUI", ns)
	end
	env.ns, env.units, env.Widget = ns, units, Widget
	function env.Frame(unit)
		local f = { unit = unit, on = true, ResurrectIndicator = Widget() }
		function f:RegisterEvent() end
		function f:IsElementEnabled() return self.on end
		element.enable(f)
		for _, fn in ipairs(initializers) do fn(f) end
		f.ResurrectIndicator:Hide()
		return f
	end
	function env.Fire(event, ...) if (watcher.events[event]) then watcher.handler(watcher, event, ...) end end
	function env.Wait(s)
		now = now + s
		for i = #timers, 1, -1 do
			if (timers[i][1] <= now) then table.remove(timers, i)[2]() end
		end
	end
	function env.Unit(token, guid, class)
		units[token] = { guid = guid, class = class or "MAGE", dead = true }
		return units[token]
	end
	function env.Incoming(token, on)
		units[token].incoming = on
		env.Fire("INCOMING_RESURRECT_CHANGED", token)
	end
	-- Payloads as in Blizzard's UnitDocumentation.lua: only INTERRUPTED has interruptedBy.
	function env.Cast(what, unit, spell, bar)
		if (what == "INTERRUPTED") then
			env.Fire("UNIT_SPELLCAST_INTERRUPTED", unit, "guid", spell, SECRET, bar)
		else
			env.Fire("UNIT_SPELLCAST_" .. what, unit, "guid", spell, bar)
		end
	end
	env.watcher = watcher
	env.Fire("PLAYER_ENTERING_WORLD")
	return env
end

local function State(f)
	local e = f.ResurrectIndicator
	if (not e.shown) then return "none" end
	return e.desaturated and e.color[1] < 1 and "offered" or "casting"
end

for _, secret in ipairs({ false, true }) do
	local spell, tag = secret and SECRET or 2010, secret and " (secret spell)" or ""
	for _, flagFirst in ipairs({ true, false }) do
		local order = tag .. (flagFirst and " flag first" or " cast first")
		local function both(a, b) if (flagFirst) then a() b() else b() a() end end

		local e = Load(true); local u, f = e.Unit("raid1", "A"), e.Frame("raid1")
		both(function() e.Incoming("raid1", true) end, function() e.Cast("START", "raid2", spell, 11) end)
		f.ResurrectIndicator:ForceUpdate()
		check(State(f) == "casting", "cast shows the stock icon" .. order)
		e.Wait(10)
		both(function() e.Incoming("raid1", false) end, function() e.Cast("SUCCEEDED", "raid2", spell, 11) end)
		check(State(f) == "offered", "finished cast is an offer" .. order)
		e.Wait(20); u.dead = false; e.Fire("UNIT_HEALTH", "raid1")
		check(State(f) == "none", "accepting clears it" .. order)
		check(not e.watcher.events.UNIT_HEALTH, "health events off again" .. order)
		u.dead = true; f.ResurrectIndicator:ForceUpdate()
		check(State(f) == "none", "a new death has no old offer" .. order)

		e = Load(true); e.Unit("raid1", "A"); f = e.Frame("raid1")
		both(function() e.Incoming("raid1", true) end, function() e.Cast("START", "raid2", spell, 11) end)
		e.Wait(3)
		both(function() e.Incoming("raid1", false) end, function() e.Cast("INTERRUPTED", "raid2", spell, 11) end)
		check(State(f) == "none", "cancelled cast is no offer" .. order)

		-- Somebody else's cast breaks at the same moment.
		e = Load(true); e.Unit("raid1", "A"); f = e.Frame("raid1")
		both(function() e.Incoming("raid1", true) end, function() e.Cast("START", "raid2", spell, 11) end)
		e.Wait(5); e.Cast("START", "raid3", spell, 12); e.Wait(5)
		both(function() e.Incoming("raid1", false) end, function() e.Cast("INTERRUPTED", "raid3", spell, 12) end)
		check(State(f) == "offered", "another player's interrupt does not cancel it" .. order)
	end
end

local e = Load(true); local u, f = e.Unit("raid1", "A"), e.Frame("raid1")
e.Unit("target", "A")
e.Incoming("raid1", true); e.Wait(10); e.Incoming("raid1", false); e.Incoming("target", false)
check(State(f) == "offered", "no cast events at all: counts as an offer")
e.Wait(59); f.ResurrectIndicator:ForceUpdate(); check(State(f) == "offered", "still offered at 59 s")
e.Wait(2); check(State(f) == "none", "runs out after 60 s")

-- Two healers on one player; the second gives up after the first finished.
e = Load(true); e.Unit("raid1", "A"); f = e.Frame("raid1")
e.Cast("START", "raid2", 2010, 11); e.Incoming("raid1", true)
e.Wait(2); e.Cast("START", "raid3", 7328, 12)
e.Wait(8); e.Cast("SUCCEEDED", "raid2", 2010, 11)
e.Wait(1); e.Incoming("raid1", false); e.Cast("INTERRUPTED", "raid3", 7328, 12)
check(State(f) == "offered", "first healer's offer survives the second cancelling")

-- The same with both casts started together, so both are tied to the player.
do
	local e = Load(true); e.Unit("raid1", "A"); local f = e.Frame("raid1")
	e.Cast("START", "raid2", 2010, 11); e.Cast("START", "raid3", 7328, 12); e.Incoming("raid1", true)
	e.Wait(9); e.Cast("SUCCEEDED", "raid2", 2010, 11)
	e.Wait(1); e.Incoming("raid1", false); e.Cast("INTERRUPTED", "raid3", 7328, 12)
	check(State(f) == "offered", "offer survives when both healers started together")
end

-- A second cast on somebody with an offer, cancelled.
e.Wait(5); e.Cast("START", "raid4", 2010, 13); e.Incoming("raid1", true)
check(State(f) == "casting", "a new cast shows as casting again")
e.Wait(1); e.Incoming("raid1", false); e.Cast("INTERRUPTED", "raid4", 2010, 13)
check(State(f) == "offered", "cancelled second cast keeps the earlier offer")

-- Tokens move with the roster; the offer follows the player.
e.units.raid5 = e.units.raid1; e.Unit("raid1", "B"); f.ResurrectIndicator:ForceUpdate()
local g = e.Frame("raid5"); g.ResurrectIndicator:ForceUpdate()
check(State(f) == "none" and State(g) == "offered", "offer follows the player, not the token")
g.on = false; g.ResurrectIndicator:Hide(); e.Incoming("raid5", true)
check(not g.ResurrectIndicator.shown, "a switched-off icon stays hidden")
check(pcall(e.Cast, "START", SECRET, SECRET, 9), "secret unit token is skipped")
e.units.raid5.guid = SECRET
check(pcall(e.Incoming, "raid5", false), "secret GUID is skipped")

-- Class icon.
local function Icon(env, class, profile, change)
	local unit = env.Unit("raid9", "Z", class)
	for k, v in pairs(change or {}) do unit[k] = v end
	local h = env.ns.GroupResurrect.CreateClassIcon(env.Widget())
	env.ns.GroupResurrect.UpdateClassIcon(h, "raid9", profile or {})
	return h
end
local function Gold(h) return h.shown and h.Ring.color[1] == 1 end
e = Load(true)
local h = Icon(e, "MAGE"); check(h.shown and not Gold(h) and h.Icon.atlas == "classicon-mage", "dead mage: icon, no gold ring")
for _, class in ipairs({ "PRIEST", "PALADIN", "SHAMAN", "DRUID" }) do check(Gold(Icon(e, class)), class .. " has the gold ring") end
check(not Icon(e, "PRIEST", nil, { dead = false }).shown, "alive: no icon")
check(not Icon(e, "HUNTER", nil, { feign = true }).shown, "feigning hunter: no icon")
check(not Icon(e, SECRET).shown, "secret class: no icon")
check(not Icon(e, "PRIEST", nil, { dead = SECRET }).shown, "secret death: no icon")
check(not Icon(e, "PRIEST", { showDeadClassIcon = false }).shown, "switched off")
check(not Icon(e, "MAGE", { deadClassIconResOnly = true }).shown, "resurrecters only: mage hidden")
check(Icon(e, "DRUID", { deadClassIconResOnly = true }).shown, "resurrecters only: druid shown")
check(not Gold(Icon(e, "MONK")) and Gold(Icon(Load(false), "MONK")), "monk only on Retail")

print(("group resurrect: %d checks, %d failures"):format(checks, failures))
os.exit(failures == 0 and 0 or 1)

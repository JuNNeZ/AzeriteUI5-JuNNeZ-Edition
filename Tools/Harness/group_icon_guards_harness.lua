-- Group icon guards (roadmap "group icon guards"; FixLog 2026-12-15). Offline only.
--
-- UnitIsGroupLeader, UnitLeadsAnyGroup, UnitIsGroupAssistant, UnitInRaid,
-- UnitGroupRolesAssigned and UnitPhaseReason are SecretWhenUnitIdentityRestricted and
-- UnitThreatSituation is SecretWhenUnitThreatStateRestricted on both clients
-- (wow-ui-source and wow-ui-source-forever API docs). The bundled oUF leader, assistant,
-- phase, group role and threat elements tested those answers directly, so a restricted
-- unit raised an error instead of hiding the icon; Party.lua and RaidLarge.lua indexed
-- their role art with the answer.
--
-- Each real element is loaded against stubs and updated with readable answers (icon
-- shown as before) and with secret ones (a stand-in that raises on any comparison,
-- arithmetic or use as a boolean through a metamethod; the harness also records that
-- each secret was checked with issecretvalue). The two role overrides are cut out of
-- Party.lua and RaidLarge.lua and run the same way. No rendering.
-- lua Tools/Harness/group_icon_guards_harness.lua .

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

-- Secret stand-in. Lua 5.1 cannot trap a plain truth test on a table, so the harness
-- also records which secrets went through issecretvalue: a value used without that
-- check counts as a failure even when Lua would not have raised.
local secretMeta = {}
local function boom() error("secret value used in Lua logic", 2) end
for _, k in ipairs({ "__lt", "__le", "__add", "__sub", "__mul", "__div", "__concat", "__len", "__unm" }) do secretMeta[k] = boom end
local seen = {}
local function Secret() return setmetatable({}, secretMeta) end
local function issecretvalue(v)
	local secret = type(v) == "table" and getmetatable(v) == secretMeta
	if (secret) then seen[v] = true end
	return secret
end

local W = {}
local function Texture()
	local t = { shown = true }
	function t:Show() self.shown = true end
	function t:Hide() self.shown = false end
	function t:IsShown() return self.shown end
	function t:SetTexture(x) self.texture = x end
	function t:SetTexCoord(...) self.coords = { ... } end
	function t:SetVertexColor(...) self.color = { ... } end
	function t:IsObjectType(kind) return kind == "Texture" end
	return t
end

local function LoadElement(file)
	local added
	local oUF = {
		Private = { unitExists = function(unit) return unit ~= nil end },
		AddElement = function(_, name, path) added = path end
	}
	local env = setmetatable({
		issecretvalue = issecretvalue,
		UnitIsGroupLeader = function() return W.leader end,
		UnitLeadsAnyGroup = function() return W.leadsAny end,
		UnitIsGroupAssistant = function() return W.assistant end,
		UnitInRaid = function() return W.inRaid end,
		UnitGroupRolesAssigned = function() return W.role end,
		UnitPhaseReason = function() return W.phase end,
		UnitIsPlayer = function() return true end,
		UnitIsConnected = function() return true end,
		UnitThreatSituation = function() return W.threat end,
		HasLFGRestrictions = function() return false end,
		IsInInstance = function() return W.inInstance end,
		PartyUtil = {},
	}, { __index = _G })
	local chunk = assert(loadfile(root .. "/Libs/oUF/elements/" .. file))
	setfenv(chunk, env)
	chunk("AzeriteUI", { oUF = oUF })
	return added
end

local function Frame(key, element)
	local color = { GetRGB = function() return 1, 0, 0 end }
	local f = { unit = "party1", colors = { threat = { [1] = color, [2] = color, [3] = color } } }
	element.__owner = f
	f[key] = element
	return f
end

local function Run(path, frame, ...)
	return pcall(path, frame, ...)
end

-- Leader ------------------------------------------------------------------
do
	local path = LoadElement("leaderindicator.lua")
	check(path ~= nil, "leader element loads")
	local el = Texture()
	local f = Frame("LeaderIndicator", el)
	W.inInstance, W.leadsAny = false, true
	check(Run(path, f, "Test") and el.shown, "leader: readable true shows the crown")
	W.leadsAny = false
	check(Run(path, f, "Test") and not el.shown, "leader: readable false hides it")
	local s = Secret(); W.leadsAny = s
	local postArg
	el.PostUpdate = function(_, isLeader) postArg = isLeader end
	check(Run(path, f, "Test") and seen[s] and not el.shown, "leader: secret checked, crown hidden")
	check(postArg == false, "leader: PostUpdate gets false, not the secret (RaidLarge tests it)")
	el.PostUpdate = nil
	W.inInstance = true; s = Secret(); W.leader = s
	check(Run(path, f, "Test") and seen[s] and not el.shown, "leader in an instance: secret checked, hidden")
	W.inInstance = false
end

-- Assistant ---------------------------------------------------------------
do
	local path = LoadElement("assistantindicator.lua")
	local el = Texture()
	local f = Frame("AssistantIndicator", el)
	W.inRaid, W.leader, W.assistant = 1, false, true
	check(Run(path, f, "Test") and el.shown, "assistant: readable assistant shows")
	W.leader = true
	check(Run(path, f, "Test") and not el.shown, "assistant: the leader gets no assistant icon")
	W.inRaid = nil; W.leader = false
	check(Run(path, f, "Test") and not el.shown, "assistant: not in a raid, hidden")
	for _, which in ipairs({ "inRaid", "leader", "assistant" }) do
		W.inRaid, W.leader, W.assistant = 1, false, true
		local s = Secret(); W[which] = s
		check(Run(path, f, "Test") and seen[s] and not el.shown, "assistant: secret " .. which .. " checked, hidden")
	end
end

-- Phase -------------------------------------------------------------------
do
	local path = LoadElement("phaseindicator.lua")
	local el = Texture()
	el.Icon = Texture()
	local f = Frame("PhaseIndicator", el)
	W.phase = 2
	check(Run(path, f, "Test", "party1") and el.shown and el.reason == 2, "phase: readable reason shows")
	W.phase = nil
	check(Run(path, f, "Test", "party1") and not el.shown, "phase: none hides")
	local s = Secret(); W.phase = s
	check(Run(path, f, "Test", "party1") and seen[s] and not el.shown and el.reason == nil, "phase: secret checked, hidden, not stored")
end

-- Group role (stock element) ----------------------------------------------
do
	local path = LoadElement("grouproleindicator.lua")
	local el = Texture()
	local f = Frame("GroupRoleIndicator", el)
	W.role = "TANK"
	check(Run(path, f, "Test") and el.shown, "role: readable TANK shows")
	W.role = "NONE"
	check(Run(path, f, "Test") and not el.shown, "role: NONE hides")
	local s = Secret(); W.role = s
	local postRole = "unset"
	el.PostUpdate = function(_, role) postRole = role end
	check(Run(path, f, "Test") and seen[s] and not el.shown, "role: secret checked, hidden")
	check(postRole == nil, "role: PostUpdate gets nil, not the secret")
end

-- Threat ------------------------------------------------------------------
do
	local path = LoadElement("threatindicator.lua")
	local el = Texture()
	local f = Frame("ThreatIndicator", el)
	W.threat = 3
	check(Run(path, f, "Test", "party1") and el.shown, "threat: readable 3 shows")
	W.threat = 0
	check(Run(path, f, "Test", "party1") and not el.shown, "threat: 0 hides")
	local s = Secret(); W.threat = s
	local postStatus = "unset"
	el.PostUpdate = function(_, unit, status) postStatus = status end
	local ok = Run(path, f, "Test", "party1")
	check(ok and seen[s] and not el.shown, "threat: secret checked, hidden (no 'status > 0' on it)")
	check(postStatus == nil, "threat: PostUpdate gets nil, not the secret")
end

-- AzeriteUI role overrides --------------------------------------------------
local function RoleOverride(path, startMarker, endMarker, label)
	local src = read(path) or ""
	local a = src:find(startMarker, 1, true)
	local b = a and src:find(endMarker, a, true)
	check(a and b, label .. ": override found")
	if (not (a and b)) then return end
	local body = src:sub(a, b - 1)
	local env = setmetatable({
		issecretvalue = issecretvalue,
		UnitGroupRolesAssigned = function() return W.role end,
		UseRaidSpecIcons = function() return false end,
		ns = { SpecIcons = { HideOnRolePlate = function() end, ShowOnRolePlate = function() return false end } },
	}, { __index = _G })
	local chunk = assert(loadstring(body .. "\nreturn GroupRoleIndicator_Override", label))
	setfenv(chunk, env)
	local Override = chunk()
	local el = Texture()
	el.Icon = Texture()
	el.TANK, el.HEALER, el.DAMAGER = "tank.tga", "healer.tga", "dps.tga"
	local f = { unit = "party1", GroupRoleIndicator = el }
	W.role = "HEALER"
	check(pcall(Override, f, "Test") and el.shown and el.Icon.texture == "healer.tga", label .. ": readable role shows its art")
	local s = Secret(); W.role = s
	local ok = pcall(Override, f, "Test")
	check(ok and seen[s] and not el.shown, label .. ": secret role checked, plate hidden")
end

RoleOverride("Components/UnitFrames/Units/Party.lua",
	"local GroupRoleIndicator_Override = function", "\nlocal RefreshPartyNativeAuras", "Party")
RoleOverride("Components/UnitFrames/Units/RaidLarge.lua",
	"local GroupRoleIndicator_Override = function", "\n\tlocal LeaderIndicator_PostUpdate", "RaidLarge")

print(string.format("Group icon guards: %d checks, %d failures (offline only)", checks, failures))
os.exit(failures == 0 and 0 or 1)

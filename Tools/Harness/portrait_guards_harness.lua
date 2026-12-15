-- Portrait guards (roadmap "Secret-value guards on portraits"; FixLog 2026-12-15). Offline only.
--
-- UnitGUID and UnitClass are SecretWhenUnitIdentityRestricted and UnitIsUnit is
-- SecretWhenUnitComparisonRestricted on both clients. The bundled oUF portrait element
-- tested UnitIsUnit's answer, compared GUIDs with ~= and concatenated the class into an
-- atlas name. The real element is loaded against stubs and driven with readable answers
-- (behaviour as before) and secret ones: a stand-in that raises on comparison, arithmetic
-- or concatenation, with every secret recorded when it goes through issecretvalue.
-- No rendering.
-- lua Tools/Harness/portrait_guards_harness.lua .

local root = arg[1] or "."
local checks, failures = 0, 0
local function check(value, label)
	checks = checks + 1
	if (not value) then
		failures = failures + 1
		print("FAIL: " .. label)
	end
end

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

local W = { guid = "Player-1", isUnit = true, canCompare = true, class = "MAGE", connected = true, visible = true }

local path
local oUF = { AddElement = function(_, name, p) path = p end }
local env = setmetatable({
	issecretvalue = issecretvalue,
	UnitGUID = function() return W.guid end,
	UnitIsUnit = function(a, b) return W.isUnit end,
	UnitIsConnected = function() return W.connected end,
	UnitIsVisible = function() return W.visible end,
	UnitClass = function() return "Mage", W.class end,
	C_Secrets = { CanCompareUnitTokens = function() return W.canCompare end },
	SetPortraitTexture = function(tex, unit) tex.portraitUnit = unit; tex.atlas = nil end,
}, { __index = _G })
local chunk = assert(loadfile(root .. "/Libs/oUF/elements/portrait.lua"))
setfenv(chunk, env)
chunk("AzeriteUI", { oUF = oUF })
check(path ~= nil, "portrait element loads")

local function Model()
	local m = { kind = "PlayerModel", setUnits = 0 }
	function m:IsObjectType(k) return k == self.kind end
	function m:SetCamDistanceScale() end
	function m:SetPortraitZoom() end
	function m:SetPosition() end
	function m:ClearModel() end
	function m:SetModel(x) self.model = x end
	function m:SetUnit(u) self.setUnits = self.setUnits + 1; self.unit = u end
	return m
end
local function Texture()
	local t = { kind = "Texture" }
	function t:IsObjectType(k) return k == self.kind end
	function t:SetAtlas(a) self.atlas = a end
	return t
end
local function Frame(element)
	local f = { unit = "party1", Portrait = element }
	element.__owner = f
	return f
end

-- Readable: as before.
local m = Model()
local f = Frame(m)
check(pcall(path, f, "UNIT_PORTRAIT_UPDATE", "party1") and m.setUnits == 1, "event sets the model")
check(pcall(path, f, "OnUpdate", "party1") and m.setUnits == 1, "OnUpdate, same GUID: no rebuild")
W.guid = "Player-2"
check(pcall(path, f, "OnUpdate", "party1") and m.setUnits == 2, "OnUpdate, new readable GUID: rebuilt")
W.visible = false
check(pcall(path, f, "OnUpdate", "party1") and m.state == false and m.model ~= nil, "unit out of sight: question mark")
W.visible = true
check(pcall(path, f, "OnUpdate", "party1") and m.state == true, "back in sight: model again")

-- Secret GUID.
local s = Secret(); W.guid = s
local ok = pcall(path, f, "OnUpdate", "party1")
check(ok and seen[s], "OnUpdate with a secret GUID: checked, never compared")
local before = m.setUnits
s = Secret(); W.guid = s
ok = pcall(path, f, "OnUpdate", "party1")
check(ok and m.setUnits == before, "secret GUID on the poll: model not rebuilt every tick")
ok = pcall(path, f, "UNIT_MODEL_CHANGED", "party1")
check(ok and m.setUnits == before + 1, "a real event still rebuilds with a secret GUID")
W.guid = "Player-3"
ok = pcall(path, f, "OnUpdate", "party1")
check(ok and m.setUnits == before + 1, "stored secret GUID: next readable poll does not compare against it")
check(m.state == true, "state stays a plain boolean for the PostUpdates")

-- Unit matching.
W.isUnit = false
check(pcall(path, f, "UNIT_PORTRAIT_UPDATE", "target") and m.setUnits == before + 1, "other unit: ignored")
W.isUnit = true
local n = m.setUnits
check(pcall(path, f, "UNIT_PORTRAIT_UPDATE", "target") and m.setUnits == n + 1, "same unit by another token: updated")
local sIs = Secret(); W.isUnit = sIs
n = m.setUnits
ok = pcall(path, f, "UNIT_PORTRAIT_UPDATE", "target")
check(ok and seen[sIs] and m.setUnits == n, "secret UnitIsUnit: checked, treated as another unit")
W.isUnit = true
W.canCompare = false
n = m.setUnits
ok = pcall(path, f, "UNIT_PORTRAIT_UPDATE", "target")
check(ok and m.setUnits == n, "tokens the game will not compare: ignored")
ok = pcall(path, f, "UNIT_PORTRAIT_UPDATE", "party1")
check(ok and m.setUnits == n + 1, "the frame's own token always matches")
W.canCompare = true

-- 2D class icon.
local t = Texture()
t.showClass = true
local tf = Frame(t)
W.class = "MAGE"
check(pcall(path, tf, "UNIT_PORTRAIT_UPDATE", "party1") and t.atlas == "classicon-MAGE", "readable class: class icon")
local sc = Secret(); W.class = sc
ok = pcall(path, tf, "UNIT_PORTRAIT_UPDATE", "party1")
check(ok and seen[sc] and t.atlas == nil and t.portraitUnit == "party1", "secret class: checked, never concatenated, portrait instead")

print(string.format("Portrait guards: %d checks, %d failures (offline only)", checks, failures))
os.exit(failures == 0 and 0 or 1)

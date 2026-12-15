-- The pet frame's power bar (Components/UnitFrames/Units/Pet.lua; roadmap "pet power bar",
-- upstream GoldpawsStuff/AzeriteUI5 #104; FixLog 2026-12-15). Offline only.
--
-- PetPower_Apply is cut out of Pet.lua and run against a stub frame: the switch enables and
-- disables oUF's Power element, the layout-only call during the style touches no element,
-- and the Forever XP bar moves under the power bar and back. Then source contracts for the
-- bar itself (secret-safe ns.API.UpdatePower, colour by power type, layout keys), the
-- default, the option and the locales. The secret handling of ns.API.UpdatePower is
-- covered by power_secret_harness.lua. No rendering.
-- lua Tools/Harness/pet_power_harness.lua .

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

local src = read("Components/UnitFrames/Units/Pet.lua") or ""
local first = src:find("\nlocal PetPower_Apply = function", 1, true)
local last = first and src:find("\nlocal UnitFrame_PostUpdate = function", first, true)
check(first and last, "PetPower_Apply found")
if (not (first and last)) then
	print(string.format("Pet power: %d checks, %d failures (offline only)", checks, failures))
	os.exit(1)
end
local block = src:sub(first, last)

---------------------------------------------------------------------------
-- Functional
---------------------------------------------------------------------------
local profile = { showPetPower = true }
local config = { PetExperienceOffset = { 0, -9 }, PetPowerGap = 2 }
local env = setmetatable({
	PetFrameMod = { db = { profile = profile } },
	ns = { GetConfig = function(name) return name == "PetFrame" and config or nil end },
	unpack = unpack
}, { __index = _G })
local chunk = assert(loadstring(block .. "\nreturn PetPower_Apply", "block"))
setfenv(chunk, env)
local Apply = chunk()

local function Region()
	local r = { shown = true, points = {} }
	function r:Show() self.shown = true end
	function r:Hide() self.shown = false end
	function r:SetShown(v) self.shown = v and true or false end
	function r:ClearAllPoints() self.points = {} end
	function r:SetPoint(...) self.points[#self.points + 1] = { ... } end
	return r
end

local function Frame(withXP)
	local f = { enabled = { Power = true }, calls = {} }
	f.Health = Region()
	f.Power = Region()
	f.Power.ForceUpdate = function() f.calls.force = (f.calls.force or 0) + 1 end
	if (withXP) then f.PetExperience = Region() end
	function f:IsElementEnabled(name) return self.enabled[name] == true end
	function f:EnableElement(name) self.enabled[name] = true; self.calls.enable = (self.calls.enable or 0) + 1 end
	function f:DisableElement(name) self.enabled[name] = false; self.calls.disable = (self.calls.disable or 0) + 1 end
	return f
end

-- Style time: layout only.
local f = Frame(true)
profile.showPetPower = false
Apply(f, true)
check(not f.calls.enable and not f.calls.disable, "style call never touches oUF elements")
check(not f.Power.shown, "style call: off hides the bar")
local p = f.PetExperience.points[1]
check(p and p[2] == f.Health and p[5] == -9, "off: XP bar directly under health")
profile.showPetPower = true
Apply(f, true)
check(f.Power.shown, "style call: on shows the bar")
p = f.PetExperience.points[1]
check(p and p[2] == f.Power and p[3] == "BOTTOM" and p[5] == -2, "on: XP bar under the power bar")

-- Settings: switch off and on.
f = Frame(true)
profile.showPetPower = false
Apply(f)
check(f.enabled.Power == false and f.calls.disable == 1 and not f.Power.shown, "off: element disabled and bar hidden")
Apply(f)
check(f.calls.disable == 1, "off twice: disabled once")
profile.showPetPower = true
Apply(f)
check(f.enabled.Power == true and f.calls.enable == 1 and f.Power.shown and f.calls.force == 1, "on: element enabled, shown, refreshed")
Apply(f)
check(f.calls.enable == 1, "on twice: enabled once")

-- Default (nil) counts as on; no XP bar is fine.
f = Frame(false)
profile.showPetPower = nil
local ok = pcall(Apply, f)
check(ok and f.Power.shown and f.enabled.Power, "unset setting means on; no XP bar needed")
-- No profile yet.
env.PetFrameMod.db = nil
ok = pcall(Apply, Frame(true))
check(ok, "no profile yet: no error")
env.PetFrameMod.db = { profile = profile }
-- No power bar: no error.
ok = pcall(Apply, { Health = Region() })
check(ok, "frame without a power bar: no error")

---------------------------------------------------------------------------
-- Source contracts
---------------------------------------------------------------------------
check(src:find("showPetPower = true", 1, true), "default on")
check(src:find("self.Power.Override = ns.API.UpdatePower", 1, true), "values go through ns.API.UpdatePower")
check(src:find("power.colorPower = true", 1, true), "coloured by power type")
check(src:find("power.frequentUpdates = true", 1, true), "frequent updates")
check(src:find("PetPower_Apply(self, true)", 1, true), "style places it layout-only")
local update = src:match("PetFrameMod%.Update = function%(self%)(.-)\nend") or ""
check(update:find("PetPower_Apply(self.frame)", 1, true), "settings refresh switches the element")
local powerPos = src:find("self.Power = power", 1, true)
local xpPos = src:find("self.PetExperience = experience", 1, true)
local applyPos = src:find("PetPower_Apply(self, true)", 1, true)
check(powerPos and xpPos and applyPos and powerPos < xpPos and xpPos < applyPos, "bar built before the XP bar, placed after it")
local style = src:match("local style = function%(self, unit%)(.-)\nend\n") or ""
check(not style:find("UnitPower(", 1, true), "style reads no power values itself")

local layout = read("Layouts/Data/PetUnitFrame.lua") or ""
check(layout:find("PetPowerSize = {", 1, true) and layout:find("PetPowerOffset = {", 1, true) and layout:find("PetPowerGap =", 1, true), "layout keys present")

local opts = read("Options/OptionsPages/UnitFrames.lua") or ""
local opt = opts:match("suboptions%.args%.showPetPower = (%b{})")
check(opt and opt:find("hidden = isdisabled", 1, true) and not opt:find("IsForever", 1, true), "option on both clients")

for _, loc in ipairs({ "enUS", "deDE", "esES", "frFR", "itIT", "koKR", "ptBR", "ruRU", "zhCN", "zhTW" }) do
	local s = read("Locale/" .. loc .. ".lua") or ""
	check(s:find('L["Show pet power"]', 1, true) and s:find('L["Shows your pet\'s mana, focus or energy as a thin bar under its health."]', 1, true), "locale " .. loc)
end

print(string.format("Pet power: %d checks, %d failures (offline only)", checks, failures))
os.exit(failures == 0 and 0 or 1)

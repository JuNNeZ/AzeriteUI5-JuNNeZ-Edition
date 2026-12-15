-- Single-Button Assistant icon in Libs/LibActionButton-1.0-GE (peer audit item 3,
-- Docs/Peer Audit - Check In Game First.md; FixLog 2026-12-15). Offline only.
--
-- Our buttons keep Blizzard's rotation frame off (its OnUpdate calls
-- C_ActionBar.ForceUpdateAction), so nothing refreshed the assistant's icon when the
-- suggestion changed. The lib now asks C_AssistedCombat.GetNextCastSpell on a timer
-- while an assistant button exists and repaints on change (as EllesmereUI does).
--
-- The block between "-- AzeriteUI: the Single-Button Assistant icon." and
-- "function UpdateButtonState" is cut out of the lib and run against stubs, so the
-- timer, the repaint and the cleanup are exercised; the rest is source contracts.
-- No rendering, taint or real client timing.
-- lua Tools/Harness/assisted_icon_harness.lua .

local root = arg[1] or "."
local path = root .. "/Libs/LibActionButton-1.0-GE/LibActionButton-1.0-GE.lua"
local checks, failures = 0, 0
local function check(value, label)
	checks = checks + 1
	if (not value) then
		failures = failures + 1
		print("FAIL: " .. label)
	end
end

local f = assert(io.open(path, "rb"))
local src = f:read("*a")
f:close()
src = src:gsub("\r\n", "\n")

local first = src:find("-- AzeriteUI: the Single-Button Assistant icon.", 1, true)
local last = first and src:find("\nfunction UpdateButtonState", first, true)
check(first and last, "assistant icon block found")
if (not (first and last)) then
	print(string.format("Assisted icon: %d checks, %d failures (offline only)", checks, failures))
	os.exit(1)
end
local block = src:sub(first, last)

---------------------------------------------------------------------------
-- Functional: run the block
---------------------------------------------------------------------------
local world = { suggestion = 101, textures = { [101] = 1001, [102] = 1002 }, assisted = { [1] = true }, cvar = "0.2", calls = 0 }

local function NewFrame()
	local frame = { shown = true }
	function frame:SetScript(name, fn) self[name] = fn end
	function frame:Show() self.shown = true end
	function frame:Hide() self.shown = false end
	function frame:IsShown() return self.shown end
	return frame
end

local lib = {}
local env = setmetatable({
	lib = lib,
	next = next, tonumber = tonumber, math = math,
	C_AssistedCombat = { GetNextCastSpell = function() world.calls = world.calls + 1 return world.suggestion end },
	C_Spell = { GetSpellTexture = function(id) return world.textures[id] end },
	IsAssistedCombatAction = function(slot) return world.assisted[slot] == true end,
	GetCVar = function() return world.cvar end,
	CreateFrame = NewFrame,
}, { __index = function(_, k) error("unexpected global " .. tostring(k), 2) end })

local chunk = assert(loadstring(block, "assisted icon block"))
setfenv(chunk, env)
chunk()
local GetAssistedIconTexture, WatchAssistedIcon = rawget(env, "GetAssistedIconTexture"), rawget(env, "WatchAssistedIcon")
check(type(GetAssistedIconTexture) == "function" and type(WatchAssistedIcon) == "function", "helpers defined")

local function NewButton(slot, ours)
	local button = { _state_type = "action", _state_action = slot, config = { actionButtonUI = ours }, slotTexture = 9001 }
	button.icon = { sets = 0 }
	function button.icon:SetTexture(t) self.texture = t self.sets = self.sets + 1 end
	function button.icon:Show() self.shown = true end
	function button:GetTexture() return self.slotTexture end
	return button
end

local sba = NewButton(1, true)
check(GetAssistedIconTexture(sba) == 1001, "assistant shows the suggested spell's icon")

local plain = NewButton(2, true)
check(GetAssistedIconTexture(plain) == 9001, "an ordinary action keeps its slot texture")

local foreign = NewButton(1, false)
check(GetAssistedIconTexture(foreign) == 9001, "a button with Blizzard's rotation frame keeps the slot texture")
WatchAssistedIcon(foreign)
check(lib.assistIconFrame == nil, "a button with Blizzard's rotation frame starts no timer")

world.suggestion = nil
check(GetAssistedIconTexture(sba) == 9001, "no suggestion falls back to the slot texture")
world.suggestion = 101

WatchAssistedIcon(plain)
check(lib.assistIconFrame == nil, "an ordinary action starts no timer")

WatchAssistedIcon(sba)
local frame = lib.assistIconFrame
check(frame and frame:IsShown() and type(frame.OnUpdate) == "function", "assistant button starts the timer")

frame.OnUpdate(frame, .1)
check(sba.icon.sets == 0, "nothing happens before the update rate")
frame.OnUpdate(frame, .15)
check(sba.icon.texture == 1001 and sba.icon.sets == 1, "first tick paints the suggestion")

local sets = sba.icon.sets
frame.OnUpdate(frame, .25)
check(sba.icon.sets == sets, "an unchanged suggestion is not repainted")

world.suggestion = 102
frame.OnUpdate(frame, .25)
check(sba.icon.texture == 1002, "a new suggestion is painted on the next tick")
check(GetAssistedIconTexture(sba) == 1002, "full updates use the cached suggestion")

world.assisted[1] = nil
frame.OnUpdate(frame, .25)
check(not frame:IsShown(), "timer stops when the last assistant button is gone")

world.assisted[1] = true
world.cvar = "0"
WatchAssistedIcon(sba)
local before = world.calls
frame.OnUpdate(frame, .05)
check(world.calls == before, "update rate never goes below 0.1 s")
frame.OnUpdate(frame, .06)
check(world.calls == before + 1, "update rate of 0 runs at 0.1 s")

---------------------------------------------------------------------------
-- Source contracts
---------------------------------------------------------------------------
check(src:find("local GetAssistedIconTexture, WatchAssistedIcon", 1, true), "helpers forward-declared as locals")
check(not block:find("local function GetAssistedIconTexture", 1, true) and not block:find("local function WatchAssistedIcon", 1, true),
	"helpers assign the forward-declared locals")
check(src:find("local texture = GetAssistedIconTexture(self)\n\tif texture then\n\t\tself:SetScript(\"OnUpdate\", Generic.OnUpdate)", 1, true),
	"full Update paints the assistant's suggestion, not the slot texture")
check(src:find("WatchAssistedIcon(self)", 1, true), "button state registers assistant buttons")
local code = src:gsub("%-%-[^\n]*", "")
check(not code:find("ForceUpdateAction", 1, true), "lib never calls C_ActionBar.ForceUpdateAction")
check(src:find("existing:SetScript(\"OnUpdate\", nil)", 1, true), "Blizzard's rotation frame stays off on our buttons")

print(string.format("Assisted icon: %d checks, %d failures (offline only)", checks, failures))
if (failures > 0) then os.exit(1) end

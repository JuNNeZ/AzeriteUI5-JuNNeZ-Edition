-- The dismount button's early landing request: once per flight, in combat too, and shown.
--
-- Loads the real Components/ActionBars/Elements/VehicleExit.lua. Clicks fire PostClick for
-- the press and the release, as RegisterForClicks("AnyUp", "AnyDown") does in the game.
--
-- Usage: lua vehicle_exit_harness.lua <addon root> [source override]

local root = arg[1]
local source = arg[2] or (root .. "/Components/ActionBars/Elements/VehicleExit.lua")

local failures, checks = 0, 0
local function check(ok, label)
	checks = checks + 1
	if (not ok) then
		failures = failures + 1
		print("FAIL: " .. label)
	end
end

local noop = function() end
local onTaxi, inCombat, possessed = false, false, false
local requests, dismissals = 0, 0
local button

local function NewTexture()
	local t = { shown = true }
	t.SetPoint, t.SetSize, t.SetTexture, t.SetAllPoints, t.SetBlendMode = noop, noop, noop, noop, noop
	t.Hide = function(self) self.shown = false end
	t.SetShown = function(self, shown)
		assert(type(shown) == "boolean", "SetShown wants a boolean")
		self.shown = shown
	end
	return t
end

LibStub = function() return { GetLocale = function() return setmetatable({}, { __index = function(_, k) return k end }) end } end
Minimap, UIParent = {}, {}
CreateFrame = function()
	button = { scripts = {} }
	for _, name in ipairs({ "SetFrameStrata", "SetFrameLevel", "SetPoint", "SetSize", "SetAttribute", "RegisterForClicks" }) do
		button[name] = noop
	end
	button.SetScript = function(self, script, func) self.scripts[script] = func end
	button.CreateTexture = NewTexture
	return button
end
RegisterStateDriver = noop
InCombatLockdown = function() return inCombat end
UnitOnTaxi = function() return onTaxi end
IsPossessBarVisible = function() return possessed end
PetCanBeDismissed = function() return possessed end
PetDismiss = function() dismissals = dismissals + 1; possessed = false end
TaxiRequestEarlyLanding = function() requests = requests + 1 end

-- A flight from 0 to 9000 yards along x, with stops at 3000 and 6000.
local now, x, ticker, takeTaxi, tip = 0, 0, nil, nil, {}
local unreachable, hopCount = {}, 3
Enum = { FlightPathState = { Current = 0, Reachable = 1, Unreachable = 2 } }
GetTime = function() return now end
GetNumRoutes = function() return hopCount end
GetTaxiMapID = function() return 1 end
TaxiGetNodeSlot = function(_, hop, source) return source and hop or hop + 1 end
TaxiNodeName = function(slot) return "Node" .. slot end
UnitPosition = function() return x, 0 end
C_TaxiMap = { GetAllTaxiNodes = function()
	local nodes = {}
	for slot = 1, 4 do
		nodes[slot] = { slotIndex = slot, state = unreachable[slot] and 2 or 1, position = (slot - 1) * 3000 }
	end
	return nodes
end }
C_Map = { GetWorldPosFromMapPos = function(_, position)
	return 0, { GetXY = function() return position, 0 end }
end }
C_Timer = { NewTicker = function(_, func)
	ticker = { Run = func, Cancel = function() ticker = nil end }
	return ticker
end }
hooksecurefunc = function(name, func) assert(name == "TakeTaxiNode"); takeTaxi = func end
GameTooltip_SetDefaultAnchor = function() tip = {} end
GameTooltip = { IsForbidden = noop, Show = noop, AddLine = function(_, text) tip[#tip + 1] = text end }
TAXI_CANCEL, TAXI_CANCEL_DESCRIPTION = "Request Stop", "Land at the next available Flight Master."

local module = { events = {}, SecureHook = noop, CreateAnchor = noop }
module.RegisterEvent = function(self, event, method) self.events[event] = method end
local ns = {
	Prefix = "AzeriteUI",
	Colors = { green = { 0, 1, 0 } },
	MovableModulePrototype = { defaults = {}, OnEnable = noop },
	Merge = function(_, t) return t end,
	NewModule = function() return module end,
	GetConfig = function()
		return {
			VehicleExitButtonPosition = {}, VehicleExitButtonSize = {},
			VehicleExitButtonTexturePosition = {}, VehicleExitButtonTextureSize = {}
		}
	end
}
assert(loadfile(source))("AzeriteUI5_JuNNeZ_Edition", ns)
module:OnEnable()

local function Click()
	button.scripts.PostClick(button, "LeftButton", true)
	button.scripts.PostClick(button, "LeftButton", false)
end
local function Fire(event)
	local method = module.events[event]
	if (method) then module[method](module, event) end
end

check(button.Glow and not button.Glow.shown, "starts unlit")

Click()
check(requests == 0 and not button.Glow.shown, "off a flight: no request, no light")

Fire("PLAYER_CONTROL_LOST")
onTaxi = true
Click()
check(requests == 1, "one click sends one request, got " .. requests)
check(button.Glow.shown, "the button lights up")
Click()
check(requests == 1, "a second click sends nothing more")

onTaxi = false
Fire("PLAYER_CONTROL_GAINED")
check(not button.Glow.shown, "landing clears the light")

Fire("PLAYER_CONTROL_LOST")
onTaxi, inCombat = true, true
Click()
check(requests == 2, "the next flight can be stopped, in combat too")

-- A new flight must start clean even if the end of the last one was missed.
Fire("PLAYER_CONTROL_LOST")
check(not button.Glow.shown, "a new flight starts unlit")

onTaxi, inCombat, possessed = false, false, true
Click()
check(dismissals == 1 and requests == 2, "dismissing a possession still works")

-- The next stop in the tooltip.
local function NextStop()
	button.scripts.OnEnter(button)
	return tip[3] and tip[3]:match("^Next stop: (.+)$")
end
local function FlyTo(target)
	while (x < target) do
		x, now = x + 50, now + 1
		if (ticker) then ticker.Run() end
	end
end
local function TakeOff()
	x = 0
	takeTaxi(4)
	Fire("PLAYER_CONTROL_LOST")
	onTaxi = true
end
local function Land()
	onTaxi = false
	Fire("PLAYER_CONTROL_GAINED")
end

onTaxi = true
check(NextStop() == nil and #tip == 2, "an unknown flight names no stop")
onTaxi = false

TakeOff()
check(NextStop() == "Node2", "takeoff: the first stop is next")
FlyTo(2900)
check(NextStop() == "Node2", "approaching a stop: still next")
FlyTo(3200)
check(NextStop() == "Node3", "past the first stop: the second is next")
FlyTo(6200)
check(NextStop() == "Node4", "past the last stop on the way: the destination is next")
Land()
check(ticker == nil and module:GetNextStop() == nil, "landing ends the tracking")

unreachable[2] = true
TakeOff()
check(NextStop() == "Node3", "an undiscovered flight master is flown past")
Land()
unreachable = {}

hopCount = 1
TakeOff()
check(NextStop() == "Node2" and ticker == nil, "a direct flight names its destination, untracked")
Land()
hopCount = 3

takeTaxi(4)
now = now + 60
Fire("PLAYER_CONTROL_LOST")
check(ticker == nil and module:GetNextStop() == nil, "a refused flight is forgotten")

print(("%d checks, %d failures"):format(checks, failures))
os.exit(failures == 0 and 0 or 1)

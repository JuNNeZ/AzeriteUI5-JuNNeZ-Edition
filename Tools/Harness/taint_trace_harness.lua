-- Run with Tools/Run-Elune.ps1 -Script Tools/Harness/taint_trace_harness.lua .
-- Uses Elune table-field taint with mocked events, timers and copy window.
local root = arg[1] or "."
local addon = "AzeriteUI5_JuNNeZ_Edition"
local globals = { MainActionBar = {}, MultiBarRight = {}, MultiBarBottomLeft = {} }
local saved = {}
local now, output = 0, nil
local checks = 0

local function check(value, label)
	debug.setstacktaint(nil)
	assert(value, label)
	checks = checks + 1
end

local function tag(object, key)
	securecall(function()
		debug.setstacktaint(addon)
		object[key] = tonumber("1")
	end)
end

local function launch(forever)
	local modules, commands, callbacks, pending, tickers, frames = {}, {}, {}, {}, {}, {}
	local env = setmetatable({
		_G = globals,
		GetTime = function() return now end,
		date = function() return string.format("T%03d", now) end,
		print = function() end,
		C_CVar = { SetCVar = function() end },
		C_Timer = {
			After = function(_, fn) pending[#pending + 1] = fn end,
			NewTicker = function(_, fn)
				local ticker = { callback = fn, Cancel = function(self) self.cancelled = true end }
				tickers[#tickers + 1] = ticker
				return ticker
			end
		},
		EventRegistry = {
			RegisterCallback = function(_, event, fn) callbacks[event] = fn end,
			UnregisterCallback = function(_, event) callbacks[event] = nil end
		},
		CreateFrame = function()
			local frame = {
				events = {},
				SetScript = function(self, _, fn) self.handle = fn end,
				RegisterEvent = function(self, event) self.events[event] = true end,
				UnregisterAllEvents = function(self) self.events = {} end
			}
			frames[#frames + 1] = frame
			return frame
		end
	}, { __index = _G })
	local ns = {
		IsForever = forever, WoW10 = true, Version = "test", ClientBuild = 71309,
		db = { global = saved }, API = { IsEventAvailable = function(event) return event ~= "UPDATE_OVERRIDE_ACTIONBAR" end },
		GetModule = function(_, name) return modules[name] end,
		NewModule = function(_, name)
			local module = {
				RegisterChatCommand = function(_, name, fn) commands[name] = fn end,
				RegisterEvent = function() end
			}
			modules[name] = module
			return module
		end
	}
	modules.BugSackClipboard = { ShowCopyText = function(_, _, text) output = text end }
	for _, path in ipairs({ "Core/API/SecretValues.lua", "Core/API/ProtectedCall.lua", "Core/TaintTrace.lua", "Core/DebugLoader.lua" }) do
		setfenv(assert(loadfile(root .. "/" .. path)), env)(addon, ns)
	end
	modules.DebugLoader:OnInitialize()
	return ns, commands, callbacks, pending, tickers, frames
end

local _, retailCommands = launch(false)
check(not retailCommands.aztaint, "recorder is scoped to Forever")
local ns, commands, callbacks, pending, tickers, frames = launch(true)
check(commands.aztaint and not saved.taintTrace and #frames == 0 and not next(callbacks), "off at startup registers no listeners or timers")
commands.aztaint("on")
local capture = assert(saved.taintTrace)
check(capture.enabled and #frames == 1 and #tickers == 1, "enabling starts and persists one observer")
check(frames[1].events.ADDON_ACTION_BLOCKED and not frames[1].events.UPDATE_OVERRIDE_ACTIONBAR, "only supported events register")
check(issecurevariable(globals.MainActionBar, "snappedToFrame"), "observation does not taint the native field")
commands.aztaint("on")
check(#tickers == 1, "repeated on is idempotent")

callbacks.WorldMapOnShow()
callbacks.WorldMapOnHide()
local grid = "MultiBarBottomLeft.showAllButtons"
local snap = "MainActionBar.snappedToFrame"
check(not capture.first[grid] and capture.history[#capture.history]:find("WorldMapOnHide (callback)", 1, true), "map checkpoints record immediately while fields are clean")
tag(globals.MultiBarBottomLeft, "showAllButtons")
check(not issecurevariable(globals.MultiBarBottomLeft, "showAllButtons"), "Elune seeded the native field")
callbacks["PlayerSpellsFrame.OpenFrame"]()
callbacks["PlayerSpellsFrame.CloseFrame"]()
check(#pending == 1 and capture.firstTransition[grid]:find("PlayerSpellsFrame.OpenFrame (callback)", 1, true), "same-frame spellbook transition is visible before the shared timer")
tag(globals.MultiBarBottomLeft, "snappedToFrame")
pending[1]()
check(capture.firstTransition["MultiBarBottomLeft.snappedToFrame"]:find("after UI callbacks", 1, true), "a delayed change is not attributed to an individual callback")
check(not capture.first["MultiBarRight.showAllButtons"], "right bar remains independent")

local send = function(event, ...) frames[1]:handle(event, ...) end
check(frames[1].events.PLAYER_LEVEL_UP and frames[1].events.SPELLS_CHANGED and frames[1].events.PLAYER_REGEN_DISABLED, "progress and combat context events register")
send("PLAYER_LEVEL_UP", 29)
now = 1
send("SPELLS_CHANGED")
check(capture.history[#capture.history]:find("SPELLS_CHANGED (event)", 1, true) and #pending == 1, "progress events are sampled without waiting a frame")
for _ = 1, 64 do ns.TaintTrace:Mark("Between fights") end
now = 2
send("PLAYER_REGEN_DISABLED")
send("ADDON_ACTION_BLOCKED", "Other", "WorldMapFrame:ClearAllPoints()")
check(capture.blocks == 0, "unrelated protected calls are ignored")
send("ADDON_ACTION_BLOCKED", addon, "StanceBar:ClearAllPointsBase()")
ns.TaintTrace:Mark("More Settings: before Edit Mode close")
tag(globals.MainActionBar, "snappedToFrame")
ns.TaintTrace:Mark("More Settings: after Edit Mode close")
check(capture.firstTransition[snap]:find("after Edit Mode close", 1, true), "addon checkpoints capture the transition separately")
send("ADDON_ACTION_BLOCKED", addon, "MainActionBar:SetPointBase()")
check(capture.blocks == 2 and capture.mainAnchorBlock.snapshot[1]:find(snap, 1, true), "first main anchor block bypasses throttling and captures synchronous state")
check(capture.mainAnchorBlock.context[#capture.mainAnchorBlock.context]:find("after Edit Mode close", 1, true), "failure pins previous context")
local combatContext = table.concat(capture.mainAnchorBlock.combatContext, "\n")
check(combatContext:find("PLAYER_LEVEL_UP (2.0s before block)", 1, true)
	and combatContext:find("SPELLS_CHANGED (1.0s before block)", 1, true)
	and combatContext:find("PLAYER_REGEN_DISABLED (0.0s before block)", 1, true), "blocks preserve level, spell and combat timing after recent history rotates")
send("ADDON_ACTION_BLOCKED", addon, "MainActionBar:SetPointBase()")
check(capture.blocks == 3 and capture.lastBlock == capture.mainAnchorBlock, "spam counted without more snapshots")
now = 5
send("ADDON_ACTION_FORBIDDEN", addon, "MultiBarRightButton1:SetShown()")
check(capture.blocks == 4 and capture.lastBlock.line:find("MultiBarRightButton1", 1, true), "subsequent protected failures are sampled")

for _ = 1, 80 do ns.TaintTrace:Mark("Other checkpoint") end
check(#capture.history == 64 and capture.first[snap] and capture.firstBlock.context[1], "history rotation preserves first evidence")
callbacks.WorldMapOnHide()
commands.aztaint("off")
local stopped = #capture.history
local lastLine = capture.history[stopped]
pending[#pending]()
tickers[1].callback()
check(#capture.history == stopped and capture.history[stopped] == lastLine, "stale callbacks after stop cannot write")
check(not capture.enabled and tickers[1].cancelled and not next(callbacks) and not next(frames[1].events), "off releases observation and keeps data")
commands.aztaint("export")
check(output:find("First matching block", 1, true) and output:find("First MainActionBar:SetPointBase block", 1, true), "export keeps the main anchor block independently after stop")
check(output:find("Most recent sampled block", 1, true) and output:find("Forever 71309", 1, true), "export includes latest sampled block and build")
check(output:find("PLAYER_LEVEL_UP (2.0s before block)", 1, true), "export includes saved level timing")

local _, _, _, _, disabledTickers = launch(true)
check(#disabledTickers == 0, "disabled capture survives reload without restarting")
commands.aztaint("on")
local firstBlock = capture.firstBlock
local _, resumed, _, _, resumedTickers = launch(true)
check(#resumedTickers == 1 and capture.firstBlock == firstBlock, "saved opt-in resumes without replacing first block")
tag(globals.MultiBarRight, "showAllButtons")
resumedTickers[1].callback()
check(capture.firstTransition["MultiBarRight.showAllButtons"]:find("periodic", 1, true), "periodic sample catches changes without an event")
resumed.aztaint("clear")
local cleared = saved.taintTrace
check(cleared ~= capture and cleared.enabled and cleared.blocks == 0 and not cleared.firstBlock
	and not next(cleared.firstTransition) and cleared.session:find("Recording cleared", 1, true)
	and cleared.first["MultiBarRight.showAllButtons"]:find("baseline", 1, true), "clear starts a fresh capture and re-reads current taint")
check(resumedTickers[1].cancelled and #resumedTickers == 2, "clear restarts the sampler once")
resumed.aztaint("off")
resumed.aztaint("clear")
check(not saved.taintTrace.enabled and saved.taintTrace.blocks == 0, "clear while off stays off")
print(string.format("Taint trace: %d checks passed (offline)", checks))

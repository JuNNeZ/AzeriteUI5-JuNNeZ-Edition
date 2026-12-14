-- Elune Lua 5.1 only. Models Lua taint through Blizzard's real micro-button alert
-- and HelpTip close code (Forever 70790 source), then the spellbook's open path:
-- MainMenuMicroButton_HideAlert is read before MultiActionBar_ShowAllGrids writes
-- every bar's showAllButtons. Widgets are stubs; no frame, render or input emulation.
-- Usage: Tools/Run-Elune.ps1 -Script Tools/Harness/micro_alert_taint_probe.lua <repo root>
local root = arg[1] or "."
local ADDON = "AzeriteUI5_JuNNeZ_Edition"

local function readFile(path)
	local file = assert(io.open(root .. "/" .. path, "rb"), "missing " .. path)
	local text = file:read("*a"):gsub("\r\n", "\n")
	file:close()
	return text
end

local function section(source, first, last)
	local start = assert(source:find(first, 1, true), "missing " .. first)
	local finish = assert(source:find(last, start + #first, true), "missing " .. last)
	return source:sub(start, finish - 1)
end

local blizzardRoot = ".research/tmp/wow-ui-source-forever/Interface/AddOns/"
local micro = readFile(blizzardRoot .. "Blizzard_MicroMenu/Mainline/MainMenuBarMicroButtons.lua")
local helpTip = readFile(blizzardRoot .. "Blizzard_SharedXML/HelpTip.lua")
local ours = readFile("Components/ActionBars/Compatibility/HideBlizzard.lua")
local tutorials = readFile("Components/Misc/Tutorials.lua")

local passed, failed = 0, 0
-- Reads fixture state without letting a probe-side read taint the script;
-- securecall restores the caller's taint afterwards.
local function Peek(fn) return securecall(fn) end
local function check(ok, label)
	if (ok) then passed = passed + 1 else failed = failed + 1; print("FAIL: " .. label) end
end

-- Stores a widget value the way the client does: outside Lua taint tracking.
local function CStore(widget, key, value)
	local taint = debug.getstacktaint()
	debug.setstacktaint(nil)
	widget[key] = value
	debug.setstacktaint(taint)
end

-- One world per case, so the old hook's taint cannot leak into the fixed case.
local function NewWorld()
	local world = {}
	local function Widget(name)
		local w = { name = name, alpha = 1, mouse = true, shown = false }
		function w:GetAlpha() return self.alpha end
		-- Widget state lives in C, not in taint-tracked Lua fields.
		function w:SetAlpha(a) CStore(self, "alpha", a) end
		function w:IsMouseEnabled() return self.mouse end
		function w:EnableMouse(on) CStore(self, "mouse", on) end
		function w:IsShown() return self.shown end
		function w:Show() self.shown = true end
		function w:EvaluateAlertVisibility() return false end
		return w
	end
	local pool = { activeObjects = {} }
	function pool:EnumerateActive() return pairs(self.activeObjects) end
	function pool:Release(frame) self.activeObjects[frame] = nil end
	local HelpTipMixin = { HideReason = { Closed = 0, Acknowledged = 1 }, ButtonStyle = { Close = 1 }, Point = { TopEdgeCenter = 1 } }
	HelpTipMixin.framePool = pool
	local TemplateMixin = {}
	local function NewTip(info)
		local frame = Widget("tip")
		for k, v in pairs(TemplateMixin) do frame[k] = v end
		frame.CloseButton, frame.OkayButton = Widget("close"), Widget("okay")
		frame.info = info
		-- Hide runs OnHide, which is Close again; the real pool then releases it.
		function frame:Hide() self.shown = false; self:Close() end
		frame:Show()
		pool.activeObjects[frame] = true
		return frame
	end
	function HelpTipMixin:Show(_, info)
		self.lastTip = NewTip(info)
		return true
	end
	function HelpTipMixin:Release(frame) pool:Release(frame) end

	local bars = {}
	for i = 1, 7 do bars[i] = { showAllButtons = 0 } end
	local env = setmetatable({
		HelpTip = HelpTipMixin,
		HelpTipTemplateMixin = TemplateMixin,
		UIParent = Widget("UIParent"),
		PlayerSpellsMicroButton = Widget("PlayerSpellsMicroButton"),
		CollectionsMicroButton = Widget("CollectionsMicroButton"),
		MicroButtonPulseStop = function() end,
		GetCVarBitfield = function() return false end,
		MultiActionBar_ShowAllGrids = function()
			for _, bar in ipairs(bars) do bar.showAllButtons = 1 end
		end
	}, { __index = _G })
	env._G = env

	local alertCode = section(micro, "local g_microButtonAlertsEnabledLocks", "local LOWEST_TALENT_FRAME_PRIORITY")
		.. section(micro, "--Alerts", "--Mixins")
	local closeCode = section(helpTip, "function HelpTip:HideAllSystem", "function HelpTip:HideAll(parent)")
		.. section(helpTip, "function HelpTipTemplateMixin:Close()", "function HelpTipTemplateMixin:OnUpdate()")
		.. section(helpTip, "function HelpTipTemplateMixin:Acknowledge()", "function HelpTipTemplateMixin:Reset()")
		.. section(helpTip, "function HelpTipTemplateMixin:MatchesSystem", "function HelpTipTemplateMixin:ClearHideReason")
	local chunk = assert(loadstring(alertCode .. closeCode, "blizzard"))
	setfenv(chunk, env)
	chunk()
	env.MainMenuMicroButton_Init()

	world.env, world.bars, world.pool = env, bars, pool
	return world
end

-- The spellbook's OnShow, cut to what matters: alert evaluation, then the grids.
-- Returns whether execution was still secure where MultiActionBar_ShowAllGrids runs.
-- Each open is isolated in securecall so one tainted case cannot taint the script.
local function OpenSpellbook(world)
	local env = world.env
	return securecall(function()
		env.MainMenuMicroButton_HideAlert(env.PlayerSpellsMicroButton)
		local secureAtGrids = issecure()
		env.MultiActionBar_ShowAllGrids()
		return secureAtGrids
	end)
end

local function ShowAlertWithHook(world, hook)
	local env = world.env
	env.MainMenuMicroButton_ShowAlert(env.PlayerSpellsMicroButton, "New abilities")
	securecall(function()
		debug.setstacktaint(ADDON)
		hook()
	end)
end

-- Case 1: no AzeriteUI hook at all. The spellbook path stays secure.
do
	local world = NewWorld()
	world.env.MainMenuMicroButton_ShowAlert(world.env.PlayerSpellsMicroButton, "New abilities")
	check(OpenSpellbook(world), "baseline: grid update runs secure")
end

check(issecure(), "probe script itself stays secure")

-- Case 2: the shipped hook (HelpTip:HideAllSystem from addon code).
local oldTainted
do
	local world = NewWorld()
	ShowAlertWithHook(world, function() world.env.HelpTip:HideAllSystem("MicroButtons") end)
	check(next(world.pool.activeObjects) == nil, "old hook: alert closed")
	oldTainted = not OpenSpellbook(world)
	check(oldTainted, "old hook: grid update runs tainted (reproduces the trace)")
end

-- Case 3: the fade block loaded from HideBlizzard.lua.
do
	local world = NewWorld()
	local fadeCode = section(ours, "-- BEGIN micro alert fade", "-- END micro alert fade")
	local chunk = assert(loadstring(fadeCode .. "\nreturn FadeMicroAlertTips", "fade"))
	setfenv(chunk, world.env)
	local fade = chunk()
	ShowAlertWithHook(world, fade)
	local tip = next(world.pool.activeObjects)
	check(tip ~= nil, "fade: Blizzard keeps the alert")
	check(Peek(function() return tip and tip.alpha == 0 and tip.mouse == false and tip.CloseButton.mouse == false end), "fade: tip invisible and click-through")
	check(tip and issecurevariable(tip, "info"), "fade: tip info untouched")
	check(OpenSpellbook(world), "fade: grid update runs secure")
	check(next(world.pool.activeObjects) == nil, "fade: Blizzard closes the alert itself")

	-- The pooled frame shown for another system gets its look back.
	world.pool.activeObjects[tip] = true
	tip.info = { system = "Other", text = "x" }
	securecall(function() debug.setstacktaint(ADDON); fade() end)
	check(Peek(function() return tip.alpha == 1 and tip.mouse == true and tip.CloseButton.mouse == true and tip.OkayButton.mouse == true end), "fade: reused frame restored")
end

-- Both tutorial callbacks can see a micro alert that Blizzard has already registered.
for _, trigger in ipairs({ "timer", "show" }) do
	local world = NewWorld()
	local module = {}
	function module:IsHooked() return false end
	function module:SecureHook(_, _, callback) self.postShow = callback end
	function module:ScheduleTimer(callback) self.timer = callback end
	local chunk = assert(loadstring(tutorials, "tutorials"))
	setfenv(chunk, world.env)
	chunk(ADDON, { NewModule = function() return module end })
	module:DisableHelpTip()

	local env = world.env
	env.MainMenuMicroButton_ShowAlert(env.PlayerSpellsMicroButton, "New abilities")
	local alert = env.HelpTip.lastTip
	env.HelpTip:Show(env.UIParent, { system = "Other", text = "Tutorial" })
	local tutorial = env.HelpTip.lastTip
	local callback = trigger == "timer" and module.timer or module.postShow
	securecall(function() debug.setstacktaint(ADDON); callback() end)
	check(world.pool.activeObjects[alert], trigger .. ": Blizzard still owns the micro alert")
	check(Peek(function() return tutorial.acknowledged and not world.pool.activeObjects[tutorial] end),
		trigger .. ": unrelated tutorial is acknowledged and closed")
	check(OpenSpellbook(world), trigger .. ": grid update runs secure after tutorial callback")
end

check(issecure(), "probe script still secure at the end")
print(string.format("micro_alert_taint_probe: %d passed, %d failed", passed, failed))
if (failed > 0) then os.exit(1) end

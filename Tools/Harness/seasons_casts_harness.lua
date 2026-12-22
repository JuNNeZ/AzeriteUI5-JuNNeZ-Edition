-- The shared seasonal clock and menu host (Core/Seasons.lua), the target castbar's cast
-- target (Units/Target.lua CastTarget_Apply) and the player castbar's interrupt flash
-- (Units/PlayerCastBar.lua CreateInterruptFlash). Offline only: stubs, no rendering, no
-- taint. Whether Blizzard_Menu accepts the post-hooks and how it looks is a live check.
-- lua Tools/Harness/seasons_casts_harness.lua .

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
	local f = assert(io.open(root .. "/" .. path, "rb"))
	local s = f:read("*a")
	f:close()
	return (s:gsub("\r\n", "\n"))
end

---------------------------------------------------------------------------
-- Secret values: any comparison, arithmetic or concatenation raises.
---------------------------------------------------------------------------
local secretMeta = {}
local function boom() error("secret value used in Lua logic", 2) end
for _, k in ipairs({ "__lt", "__le", "__add", "__sub", "__mul", "__div", "__concat", "__len", "__unm" }) do secretMeta[k] = boom end
local function Secret() return setmetatable({}, secretMeta) end
issecretvalue = function(v) return type(v) == "table" and getmetatable(v) == secretMeta end

---------------------------------------------------------------------------
-- Minimal frames
---------------------------------------------------------------------------
local function Region()
	local r = { shown = false, alpha = 1, points = {}, scripts = {} }
	function r:Show() self.shown = true end
	function r:Hide() self.shown = false end
	function r:SetShown(v) self.shown = v and true or false end
	function r:IsShown() return self.shown end
	function r:IsVisible() return self.shown end
	function r:SetAlpha(a) self.alpha = a end
	function r:SetPoint(...) self.points[#self.points + 1] = { ... } end
	function r:ClearAllPoints() self.points = {} end
	function r:SetAllPoints(target) self.points = { { "ALL", target } } end
	function r:SetSize(w, h) self.width, self.height = w, h end
	function r:SetScale(s) self.scale = s end
	function r:SetFrameStrata(s) self.strata = s end
	function r:GetFrameStrata() return self.strata or "MEDIUM" end
	function r:SetFrameLevel(l) self.level = l end
	function r:GetFrameLevel() return self.level or 1 end
	function r:EnableMouse() end
	function r:SetScript(name, fn) self.scripts[name] = fn end
	function r:CreateTexture()
		local t = Region()
		function t:SetTexture(p) self.texture = p end
		function t:SetVertexColor(...) self.color = { ... } end
		function t:SetBlendMode(m) self.blend = m end
		return t
	end
	function r:CreateAnimationGroup()
		local g = { playing = false, anims = {}, scripts = {} }
		function g:CreateAnimation(kind)
			local a = { kind = kind }
			for _, m in ipairs({ "SetFromAlpha", "SetToAlpha", "SetDuration", "SetOrder", "SetSmoothing" }) do
				a[m] = function(self, v) self[m] = v end
			end
			g.anims[#g.anims + 1] = a
			return a
		end
		function g:Play() self.playing = true end
		function g:Stop() self.playing = false end
		function g:SetScript(name, fn) self.scripts[name] = fn end
		return g
	end
	return r
end
CreateFrame = function() return Region() end

local inCombat = false
InCombatLockdown = function() return inCombat end

---------------------------------------------------------------------------
-- 1. The shared seasonal clock
---------------------------------------------------------------------------
local tickers, tickFn, cancelled = 0, nil, false
C_Timer = { NewTicker = function(interval, fn)
	assert(interval == 30)
	tickers = tickers + 1; tickFn = fn; cancelled = false
	return { Cancel = function() cancelled = true end }
end }

local hooks = {}
hooksecurefunc = function(tbl, name, fn)
	local original = rawget(tbl, name) or tbl[name]
	hooks[#hooks + 1] = { tbl = tbl, name = name }
	rawset(tbl, name, function(...) local r = original(...); fn(...); return r end)
end

local ns = {}
assert(loadfile(root .. "/Core/Seasons.lua"))("AzeriteUI5_JuNNeZ_Edition", ns)
local S = ns.Seasons
check(type(S) == "table" and S.Register and S.Unregister and S.GetMenuHost, "Seasons API")

local function NewModule(season)
	local m = { season = season, refreshes = 0, enabled = true, decorated = 0 }
	function m:GetSeasonYear() return self.season end
	function m:IsEnabled() return self.enabled end
	function m:Refresh() self.refreshes = self.refreshes + 1 end
	function m:DecorateMenuHost(host) self.decorated = self.decorated + 1; self.host = host end
	return m
end

local hallow, winter = NewModule(nil), NewModule(2026)
S:Register(hallow)
S:Register(winter)
check(tickers == 1, "two seasonal modules share one ticker")
tickFn()
check(winter.refreshes == 1 and hallow.refreshes == 0, "a tick refreshes only the module in its season")
for _ = 1, 5 do tickFn() end
check(winter.refreshes == 6 and hallow.refreshes == 0, "out of season: no refresh on later ticks")
hallow.season = 2026
tickFn()
check(hallow.refreshes == 1, "season start refreshes once")
hallow.season = nil
tickFn()
check(hallow.refreshes == 2, "season end refreshes once (hides the decorations)")
tickFn(); tickFn()
check(hallow.refreshes == 2, "then sleeps again")
local before = winter.refreshes
winter.enabled = false
tickFn()
check(winter.refreshes == before, "a disabled module is not refreshed")
winter.enabled = true
S:Register(winter)
check(tickers == 1, "registering again does not start a second ticker")
S:Unregister(hallow)
check(not cancelled, "ticker stays while a module is registered")
S:Unregister(winter)
check(cancelled, "ticker cancelled when the last module leaves")
check(not S:IsRegistered(winter), "unregistered")

-- Source contracts: both modules use the clock, none keep a ticker of their own.
for _, path in ipairs({ "Core/Halloween.lua", "Core/WinterVeil.lua" }) do
	local src = read(path)
	check(src:find("ns.Seasons:Register(self)", 1, true) and src:find("ns.Seasons:Unregister(self)", 1, true), path .. " registers with the shared clock")
	check(not src:find("NewTicker", 1, true), path .. " has no ticker of its own")
	check(src:find("DecorateMenuHost = function", 1, true), path .. " decorates the menu host")
end
local coreXML = read("Core/Core.xml")
local seasonsAt = coreXML:find('<Script file="Seasons.lua"/>', 1, true)
check(seasonsAt and seasonsAt < coreXML:find('<Script file="Halloween.lua"/>', 1, true), "Seasons.lua loads before the seasonal modules")

---------------------------------------------------------------------------
-- 2. Menu host: follows Blizzard_Menu's open root menu, writes nothing into it
---------------------------------------------------------------------------
local function NewMenuFrame()
	local writes = {}
	local frame = Region()
	frame.level, frame.strata, frame.shown = 9501, "FULLSCREEN_DIALOG", true
	function frame:GetEffectiveScale() return .9 end
	function frame:IsForbidden() return false end
	-- Every key the addon writes after this point is recorded.
	setmetatable(frame, { __newindex = function(t, k, v) writes[#writes + 1] = k; rawset(t, k, v) end })
	return frame, writes
end

local openMenu
local managerProto = {}
function managerProto:OpenMenu() end
function managerProto:OpenContextMenu() end
function managerProto:GetOpenMenu() return openMenu end
local manager = setmetatable({}, { __index = managerProto })
Menu = { GetManager = function() return manager end }

ns = {}
assert(loadfile(root .. "/Core/Seasons.lua"))("AzeriteUI5_JuNNeZ_Edition", ns)
S = ns.Seasons
hooks = {}
inCombat = true
local m = NewModule(2026)
S:Register(m)
check(S:GetMenuHost() == nil and #hooks == 0, "no host or hook is made in combat")
inCombat = false
S:Register(m)
local host = S:GetMenuHost()
check(host and #hooks == 2, "host made and both open calls post-hooked out of combat")
check(hooks[1].tbl == manager and hooks[2].tbl == manager, "hooks sit on the menu manager only")
check(not host.shown, "host hidden until a menu opens")

local menu, writes = NewMenuFrame()
openMenu = menu
manager:OpenMenu()
check(host.shown and host.points[1][1] == "ALL" and host.points[1][2] == menu, "host covers the open menu")
check(host.strata == "FULLSCREEN_DIALOG" and host.level == 9501 and host.scale == .9, "host takes the menu's strata, level and scale")
check(m.decorated == 1 and m.host == host, "seasonal module asked to decorate the host")
check(#writes == 0, "nothing written into Blizzard's menu frame")

menu.shown = false
host.scripts.OnUpdate(host)
check(not host.shown, "host hides when the menu closes")

local context = NewMenuFrame()
openMenu = context
inCombat = true
manager:OpenContextMenu()
check(host.shown and host.points[1][2] == context, "host follows a context menu, also in combat")
inCombat = false
openMenu = menu; menu.shown = true
host.scripts.OnUpdate(host)
check(not host.shown, "host hides when a different menu is the open one")

local secretMenu = NewMenuFrame()
secretMenu.level = Secret()
openMenu = secretMenu
local ok = pcall(manager.OpenMenu, manager)
check(ok and not host.shown, "secret frame level: no attach, no error")
local forbidden = NewMenuFrame()
forbidden.IsForbidden = nil
rawset(forbidden, "IsForbidden", function() return true end)
openMenu = forbidden
manager:OpenMenu()
check(not host.shown, "forbidden menu: no attach")
openMenu = nil
manager:OpenMenu()
check(not host.shown, "no open menu: host stays hidden")

Menu = nil
ns = {}
assert(loadfile(root .. "/Core/Seasons.lua"))("AzeriteUI5_JuNNeZ_Edition", ns)
ok = pcall(ns.Seasons.Register, ns.Seasons, NewModule(nil))
check(ok and ns.Seasons:GetMenuHost() == nil, "client without Blizzard_Menu: no host, no error")

---------------------------------------------------------------------------
-- 3. Target castbar: who the cast is aimed at
---------------------------------------------------------------------------
local target = read("Components/UnitFrames/Units/Target.lua")
local a = target:find("local CastTarget_Clear = function", 1, true)
local b = a and target:find("local Cast_PostStartVisual = function", a, true)
check(a and b, "cast target block found")
local block = target:sub(a, b - 1)

local function FontString()
	local fs = Region()
	function fs:SetText(t) self.text = t end
	function fs:SetTextColor(r, g, b, al) self.textColor = { r, g, b, al } end
	return fs
end
local profile = { showCastTarget = true }
local targets = { name = "Thrall", class = "SHAMAN", show = true }
local env = setmetatable({
	TargetFrameMod = { db = { profile = profile } },
	API = { TryCall = function(fn, ...) return pcall(fn, ...) end },
	issecretvalue = issecretvalue,
	UnitShouldDisplaySpellTargetName = function() return targets.show end,
	UnitSpellTargetName = function() return targets.name end,
	UnitSpellTargetClass = function() return targets.class end,
	C_ClassColor = { GetClassColor = function(class)
		return { GetRGB = function() return class == "SHAMAN" and 0 or .5, .44, .87 end }
	end },
}, { __index = _G })
local chunk = assert(loadstring(block .. "\nreturn CastTarget_Clear, CastTarget_Apply", "casttarget"))
setfenv(chunk, env)
local Clear, Apply = chunk()

local element = { TargetText = FontString() }
element.TargetText.color = { 1, 1, 1, .85 }
Apply(element, "target")
check(element.TargetText.text == "Thrall", "names the cast target")
check(element.TargetText.textColor[1] == 0 and element.TargetText.textColor[3] == .87, "class colour")
Clear(element)
check(element.TargetText.text == "", "cleared when the cast ends")

targets.name, targets.class, targets.show = Secret(), Secret(), Secret()
ok = pcall(Apply, element, "target")
check(ok and element.TargetText.text == targets.name, "secret name and class go straight to the widget")

targets.name, targets.class, targets.show = "Jaina", "MAGE", false
Apply(element, "target")
check(element.TargetText.text == "", "nothing when the game says not to show a target name")
targets.show = true
targets.name = nil
Apply(element, "target")
check(element.TargetText.text == "", "no target: empty")
targets.name = "Jaina"
profile.showCastTarget = false
Apply(element, "target")
check(element.TargetText.text == "", "switched off in /az")
profile.showCastTarget = true
env.UnitSpellTargetName = nil
ok = pcall(Apply, element, "target")
check(ok and element.TargetText.text == "", "client without UnitSpellTargetName: no error")
ok = pcall(Apply, {}, "target")
check(ok, "element without TargetText: no error")

check(target:find("self.Castbar.PostCastStart = Cast_PostStartVisual", 1, true), "cast start names the target")
check(target:find("self.Castbar.PostCastStop = Cast_PostEndVisual", 1, true)
	and target:find("self.Castbar.PostCastInterrupted = Cast_PostEndVisual", 1, true)
	and target:find("self.Castbar.PostCastFail = Cast_PostEndVisual", 1, true), "every end clears it")
check(target:find("showCastTarget = true,", 1, true), "on by default")

---------------------------------------------------------------------------
-- 4. Player castbar: interrupt flash
---------------------------------------------------------------------------
local cast = read("Components/UnitFrames/Units/PlayerCastBar.lua")
a = cast:find("local INTERRUPT_FLASH_COLOR", 1, true)
b = a and cast:find("local style = function", a, true)
check(a and b, "interrupt flash block found")
local fenv = setmetatable({
	ns = { API = { GetMedia = function(name) return "media/" .. name end } },
	unpack = unpack, CreateFrame = CreateFrame, issecretvalue = issecretvalue,
}, { __index = _G })
chunk = assert(loadstring(cast:sub(a, b - 1) .. "\nreturn CreateInterruptFlash", "flash"))
setfenv(chunk, fenv)
local CreateInterruptFlash = chunk()

local holder = Region()
local bar = Region()
bar.level, bar.strata = 5, "MEDIUM"
function bar:GetWidth() return self.w end
bar.w = 112
local flash = CreateInterruptFlash(holder, bar)
check(flash.Frame.level == 4 and flash.Frame.strata == "MEDIUM", "flash sits just under the castbar")
check(flash.Glow.texture == "media/nameplate_glow" and flash.Glow.blend == "ADD", "AzeriteUI castbar glow art")
check(not flash.Frame.shown, "hidden until an interrupt")
flash:Play()
local expected = (112 + 31.5) * 256 / 189 * 189 / 256 + 28
check(flash.Frame.shown and flash.Animation.playing, "plays on interrupt")
check(math.abs(flash.Glow.width - expected) < .01 and flash.Glow.height == 58, "glow sized from the bar like Enemy Casts")
flash.Animation.scripts.OnFinished()
check(not flash.Frame.shown, "hidden again when the fade ends")
local total = 0
for _, anim in ipairs(flash.Animation.anims) do total = total + anim.SetDuration end
check(total > .5 and total < 1.2, "fade outlasts the .5s hold but stays short")
flash:Play(); flash:Stop()
check(not flash.Frame.shown and not flash.Animation.playing, "next cast stops it")
flash:SetEnabled(false); flash:Play()
check(not flash.Frame.shown, "switched off: no flash")
flash:SetEnabled(true)
bar.w = Secret()
ok = pcall(flash.Play, flash)
check(ok and not flash.Frame.shown, "secret width: no flash, no error")

check(cast:find("if (element.InterruptFlash and element.InterruptFlash.Play) then element.InterruptFlash:Play() end", 1, true), "interrupt plays the flash")
check(cast:find("if (element.InterruptFlash) then element.InterruptFlash:Stop() end", 1, true), "a new cast stops the flash")
check(cast:find("cast.InterruptFlash = CreateInterruptFlash(self, cast)", 1, true), "flash created on the holder")
check(cast:find("interruptFlash = true", 1, true), "on by default")
local live = cast:find("-- An interrupted or failed cast stays up", 1, true) or 1
local failBlock = cast:match("local Cast_PostCastFail = function%(element, unit%)\n.-\nend\n", live) or ""
check(failBlock ~= "" and not failBlock:find("InterruptFlash", 1, true), "failed casts do not flash")

print(string.format("Seasons, cast target and interrupt flash: %d checks, %d failures (offline only)", checks, failures))
os.exit(failures == 0 and 0 or 1)

-- Run with Tools/Run-Elune.ps1 -Script Tools/Harness/winterveil_harness.lua .
local root = arg[1] or "."
local checks, created, combat = 0, 0, false
local today = { year = 2026, month = 12, day = 15 }
local clock, timers = 0, {}
GetTime = function() return clock end
local function check(value, label)
	checks = checks + 1
	assert(value, label)
end
time = os.time
date = function(format, at) assert(format == "*t"); return at and os.date(format, at) or today end
InCombatLockdown = function() return combat end
local function near(a, b) return math.abs(a-b) < 1e-9 end
local function writable() assert(not combat, "decorative mutation during combat") end
local function animationGroup()
	local group = { animations = {}, playing = false, plays = 0 }
	function group:CreateAnimation(kind)
		local animation = { kind = kind, controls = {} }
		for _, key in ipairs({"FromAlpha","ToAlpha","Duration","Order","Smoothing","StartDelay","Degrees","CurveType"}) do
			animation["Set"..key] = function(self, value) self[key] = value end
		end
		function animation:SetOrigin(...) self.origin = {...} end
		function animation:SetOffset(x, y) self.offset = { x, y } end
		function animation:SetScaleFrom(x, y) self.scaleFrom = { x, y } end
		function animation:SetScaleTo(x, y) self.scaleTo = { x, y } end
		function animation:CreateControlPoint(_, _, order)
			local control = { order = order, SetOffset = function(self,x,y) self.x,self.y=x,y end }
			self.controls[#self.controls+1] = control; return control
		end
		self.animations[#self.animations+1] = animation; return animation
	end
	function group:SetLooping(value) self.loop = value end
	function group:SetScript(event, fn) self.scripts = self.scripts or {}; self.scripts[event] = fn end
	function group:SetToFinalAlpha(value) self.finalAlpha = value end
	function group:IsPlaying() return self.playing end
	function group:Play() self.playing = true; self.plays = self.plays+1 end
	function group:Stop() self.playing = false end
	return group
end
local function region(parent)
	local r = { parent = parent, shown = true, textures = {}, children = {}, scripts = {}, groups = {}, level = 2, width = 196, height = 196 }
	function r:SetAllPoints(target) writable(); self.allPoints = target end
	function r:EnableMouse(enabled) writable(); self.mouse = enabled end
	function r:SetFrameLevel(level) writable(); self.level = level end
	function r:GetFrameLevel() return self.level end
	function r:SetFrameStrata(strata) writable(); self.strata = strata end
	function r:Hide() self:SetShown(false) end
	function r:SetSnapToPixelGrid(value) self.snap = value end
	function r:SetTexelSnappingBias(value) self.bias = value end
	function r:SetVertexOffset(index, x, y) writable(); self.corners = self.corners or {}; self.corners[index] = y end
	function r:GetCenter() if (self.center) then return self.center[1], self.center[2] end; return 1365/2, 768/2 end
	function r:GetLeft() return 0 end
	function r:GetBottom() return 0 end
	function r:Show() self:SetShown(true) end
	function r:GetEffectiveScale() return self.scale or 1 end
	function r:GetEffectiveAlpha() return 1 end
	function r:GetParent() return self.parent end
	function r:GetWidth() return self.width end
	function r:GetHeight() return self.height end
	function r:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
	function r:IsShown() return self.shown end
	function r:SetScript(event, callback) self.scripts[event] = callback end
	function r:HookScript(event, callback)
		local old = self.scripts[event]
		self.scripts[event] = function(...) if old then old(...) end; callback(...) end
	end
	function r:CreateAnimationGroup() local group = animationGroup(); self.groups[#self.groups+1] = group; return group end
	function r:SetParent(value) writable(); self.parent = value end
	function r:ClearAllPoints() writable(); self.point = nil end
	function r:SetAlpha(value) writable(); self.alpha = value end
	function r:SetShown(value)
		writable(); local changed = self.shown ~= value; self.shown = value
		local callback = self.scripts[value and "OnShow" or "OnHide"]
		if changed and callback then callback(self) end
	end
	function r:SetTexture(path) writable(); self.path = path end
	function r:GetTexture() return self.path end
	function r:GetTexCoord() return unpack(self.coords or {0,1,0,1}) end
	function r:SetTexCoord(...) writable(); self.coords = {...} end
	function r:SetBlendMode(value) writable(); self.blend = value end
	function r:SetVertexColor(...) writable(); self.vertexColor = {...} end
	function r:SetDrawLayer(layer, sublevel) writable(); self.layer,self.sublevel = layer,sublevel end
	function r:SetClipsChildren(value) writable(); self.clipsChildren = value end
	function r:CreateMaskTexture() writable(); local mask = region(self); self.mask = mask; return mask end
	function r:AddMaskTexture(mask) writable(); self.mask = mask end
	function r:SetSize(w, h) writable(); self.width, self.height = w, h end
	function r:SetHeight(h) writable(); self.height = h end
	function r:SetPoint(...) writable(); self.point = {...} end
	function r:SetRotation(angle) writable(); self.rotation = angle end
	function r:CreateTexture(_, layer, _, sublevel)
		writable(); local t = region(self); t.layer, t.sublevel = layer, sublevel
		self.textures[#self.textures+1] = t; return t
	end
	return r
end
GameTooltip, GameMenuFrame = region(), region()
GameMenuFrame.shown = false
local cursorX, cursorY = 700, 700
GetCursorPosition = function() return cursorX, cursorY end
local mouseDown, afk = false, false
IsMouseButtonDown = function() return mouseDown end
UnitIsAFK = function(unit) assert(unit == "player"); return afk end
UIParent = region()
UIParent:SetSize(1365, 768)
SharedTooltip_SetBackdropStyle = function() end
hooksecurefunc = function(object, method, fn)
	if (type(object) == "string") then object, method, fn = _G, object, method end
	local original = object[method]
	object[method] = function(...) original(...); fn(...) end
end
CreateFrame = function(kind, name, parent)
	writable(); assert((kind == "Frame" or kind == "Button") and name == nil)
	created = created + 1
	local frame = region(parent)
	parent.children[#parent.children+1] = frame
	return frame
end
local tick, cancelled
C_Timer = { NewTicker = function(interval, fn)
	assert(interval == 30); tick = fn
	return { Cancel = function() cancelled = true end }
end }
C_Timer.NewTimer = function(interval, fn)
	local timer = { interval = interval, callback = fn, Cancel = function(self) self.cancelled = true end }
	timers[#timers+1] = timer; return timer
end
local callback, module, page
local minimap = { frame = region(), enabled = true }
minimap.frame.center = { 1250, 650 }
local actionBars = { bars = {} }
function actionBars:IsEnabled() return true end
function actionBars:GetButtonShape() return self.shape or "circle" end
function minimap:IsEnabled() return self.enabled end
local ns = { Prefix = "AzeriteUI", db = { char = {}, global = {} }, oUF = {} }
ns.OptionsKit = { Panel = { Open = function(self)
	if (not self.header) then
		self.frame = region()
		self.frame:SetSize(800, 560)
		self.header = region(self.frame)
		self.logo = self.header:CreateTexture(nil, "ARTWORK")
	end
	self.frame:SetShown(true)
	self.header:SetShown(true)
end } }
function ns.oUF:RegisterInitCallback(fn) local before = callback; callback = function(...) if before then before(...) end; fn(...) end end
local options = { AddGroup = function(_, name, generate) assert(name == "Themes"); page = generate() end }
function ns:GetModule(name)
	if (name == "Minimap") then return minimap end
	if (name == "Options") then return options end
	if (name == "ActionBars") then return actionBars end
end
function ns:NewModule(name)
	assert(name == "WinterVeil" or name == "SeasonPlay")
	local new = { enabled = true, events = {} }
	if (name == "WinterVeil") then module = new end
	local module = new
	function module:IsEnabled() return self.enabled end
	function module:RegisterEvent(event, method) self.events[event] = method end
	return module
end
local function load(relative) return assert(loadfile(root .. "/" .. relative))("AzeriteUI5_JuNNeZ_Edition", ns) end
local faction, secret = "Alliance", {}
UnitFactionGroup = function(unit) assert(unit == "player"); return faction end
issecretvalue = function(value) return value == secret end
local selectHost = false
-- math.random() is a seeded Park-Miller generator: reproducible, but with no
-- short cycle that could make two showers or blinks repeat by coincidence.
local seed = 20261216
math.random = function(low, high)
	if (low == nil) then seed = (seed*16807) % 2147483647; return seed/2147483647 end
	if (high) then return low end
	assert(low == 2)
	return selectHost and 1 or 2
end

local function read(path)
	local file = assert(io.open(root .. "/" .. path, "rb"))
	local source = file:read("*a")
	file:close()
	return (source:gsub("\r\n", "\n"))
end

-- Run the real Player.lua seasonal callbacks in a minimal player fixture so
-- an opt-out must change the stock lights and the date-forced ice gate.
local playerSource = read("Components/UnitFrames/Units/Player.lua")
local iceSource = assert(playerSource:match("(local IsPlayerWinterVeil = function%(%)\n.-)\nlocal ResolvePlayerPowerDefaultColor"))
local seasonSource = assert(playerSource:match("(\tself%.WinterVeilActive = IsPlayerWinterVeil%(%).-)\n\t%-%- Love is in the Air"))
local crystalColor = assert(playerSource:match("(local UpdatePlayerCrystalColorMode = function%(power%).-)\n\n"))
local attachPlayer = assert(loadstring([[
	return function(ns, frame, manaCaseFrame, PlayerFrameMod)
		local self, power = frame, frame.Power
		local function UnitFrame_PostUpdate(owner) owner.layouts = (owner.layouts or 0) + 1 end
		local function Power_PostUpdateColor() end
]] .. iceSource .. "\n" .. crystalColor .. "\n" .. seasonSource .. [[
		return UsePlayerIceCrystal
	end
]]))()
local profile = {}
ns.API = { IsWinterVeil = function() return true end }
ns.GetConfig = function()
	return { Seasonal = {
		WinterVeilPowerSize = {197,197}, WinterVeilPowerPlace = {"CENTER", -2, 24},
		WinterVeilPowerTexture = "seasonal_winterveil_crystal",
		WinterVeilManaSize = {188,188}, WinterVeilManaPlace = {"CENTER", 0, 0},
		WinterVeilManaTexture = "seasonal_winterveil_orb"
	} }
end

-- The shared calendar helper is real; IsWinterVeil keeps its stub.
load("Core/API/Time.lua")
load("Core/Seasons.lua")
ns.API.IsWinterVeil = function() return true end
check(type(ns.API.GetCalendarDate) == "function", "shared realm calendar helper")
load("Core/SeasonContours.lua")
load("Core/SeasonEngine.lua")
load("Core/SeasonLooks.lua")
local LOOK = ns.SeasonLooks[1].Look
load("Core/WinterVeilEffects.lua")
load("Core/WinterVeil.lua")
SlashCmdList = {}
load("Core/SeasonPlay.lua")
load("Core/SeasonFireworks.lua")
local W, P = ns.WinterVeil, ns.SeasonPlay
W:OnEnable()
P:OnEnable()
local function player(style, withLights)
	local frame = { style = ns.Prefix .. style, Health = region(), Power = region(), ManaOrb = region() }
	function frame:IsElementEnabled(name) return name == "Power" end
	function frame.Power:ForceUpdate() self.forced = (self.forced or 0) + 1 end
	function frame.Power:SetStatusBarColor(...) writable(); self.barColor = {...} end
	frame.ManaOrb.width, frame.ManaOrb.height = 103, 103
	local case = region(frame.ManaOrb)
	case.level = frame.ManaOrb.level + 4
	frame.Power.Value, frame.ManaOrb.Value = region(frame.Power), region(case)
	frame.ManaOrb.Glass = region(case)
	if (withLights) then
		frame.UseIce = attachPlayer(ns, frame, case, { db = { profile = profile } })
	end
	callback(frame)
	return frame
end

local main = player("Player", true)
ns.OptionsKit.Panel:Open()
check(created == 0 and not main.Power.WinterVeilSigil and not main.Power.WinterVeil, "off-season does not allocate art")
check(#ns.OptionsKit.Panel.header.textures == 1, "off-season options header allocates only its normal logo")
check(not main.UseIce(), "installed module's visibility controls the seasonal crystal")
ns.WinterVeil = nil
check(main.UseIce(), "unavailable seasonal module falls back to API.IsWinterVeil")
ns.WinterVeil = W
check(not W:SetHidden(true), "off-season opt-out unavailable")
for _, case in ipairs({
	{12,15,nil}, {12,16,2026}, {12,31,2026}, {1,1,2025}, {1,2,2025}, {1,3,nil}
}) do
	today.month, today.day = case[1], case[2]
	check(W:GetSeasonYear() == case[3], "season boundary " .. case[1] .. "/" .. case[2])
end
-- Realm time wins over the local clock when the client provides it.
local realm
C_DateAndTime = { GetCurrentCalendarTime = function() return realm end }
today.month, today.day = 12, 15
realm = { year = 2026, month = 12, monthDay = 16 }
check(W:GetSeasonYear() == 2026, "realm calendar starts the season before the local clock")
realm = { year = 2027, month = 1, monthDay = 3 }
today.year, today.month, today.day = 2027, 1, 2
check(W:GetSeasonYear() == nil, "realm calendar ends the season")
realm = { year = 2026, month = 12, monthDay = 25 }
check(W:IsFeastDay(), "25 December is the feast day")
realm = { month = 12 }
check(not W:IsFeastDay() and W:GetSeasonYear() == 2026, "incomplete realm time falls back to the local clock (2 January 2027)")
C_DateAndTime = nil
today.year = 2026
today.month, today.day = 12, 16
tick()
check(main.UseIce() and main.layouts == 1 and main.Power.forced == 1, "date boundary refreshes native crystal once")
check(main.Power.WinterVeil.shown and main.ManaOrb.WinterVeil.shown, "date boundary provisions both original light strings")
local sigil, globe = main.Power.WinterVeilSigil, main.ManaOrb.WinterVeilGlobe
check(sigil.blend == "ADD" and sigil.sublevel == -7, "additive frost below numeric labels")
local sigilSize = math.min(main.Power.width, main.Power.height)*.4635
check(sigil.width == sigilSize and near(sigil.point[4], sigilSize*.0026)
	and near(sigil.point[5], main.Power.height*.015+sigilSize*.0104-20), "crystal uses the 20px position correction")
check(sigil.groups[1].playing and sigil.groups[1].loop == "REPEAT", "native frost pulse")
check(globe.Frame.mouse == false and globe.Frame.clipsChildren, "orb overlay clips children and stays click-through")
check(globe.Frame.level < main.ManaOrb.Glass:GetParent().level, "snow is below glass")
check(#globe.Frame.textures == 6, "six orb flakes")
check(globe.Frame.mask.path:match("orb2%.tga$"), "the orb clips to its own art")
local globeStarts = {}
local function invisibleReset(group)
	local path, appear, hold, fade, cut
	for _, animation in ipairs(group.animations) do
		if (animation.kind == "Path") then
			path = animation
		elseif (animation.kind == "Alpha") then
			if (not appear) then appear = animation
			elseif (not hold) then hold = animation
			elseif (not fade) then fade = animation
			else cut = animation end
		end
	end
	return path and appear and hold and fade and cut and group.finalAlpha
		and appear.FromAlpha == 0 and appear.StartDelay > path.StartDelay
		and fade.ToAlpha == 0 and cut.FromAlpha == 0 and cut.ToAlpha == 0 and cut.Duration >= .4
		and near(fade.StartDelay + fade.Duration, cut.StartDelay)
		and near(cut.StartDelay + cut.Duration, path.StartDelay + path.Duration)
end
for _, flake in ipairs(globe.Flakes) do
	local texture = flake.Texture
	check(texture.mask == globe.Frame.mask and #texture.groups == 1 and flake.Group.playing, "masked, animated orb flake")
	check(flake.Path.Duration >= 14 and flake.Path.Duration <= 20, "orb fall duration")
	check(flake.FadeIn.ToAlpha <= .5 and flake.Group.finalAlpha, "orb flake alpha cap")
	check(invisibleReset(flake.Group) and texture.point[5] - texture.height/2 > globe.Height/2,
		"orb snowfall starts above the glass and stays invisible before the next fall")
	globeStarts[texture.point[4]] = true
end
local function size(t) local n = 0; for _ in pairs(t) do n = n + 1 end; return n end
local count = size
check(size(globeStarts) >= 5, "orb flakes start at their own spots")
local orbFlake = globe.Flakes[1]
local orbBend, orbPlays = orbFlake.Controls[3].x, orbFlake.Group.plays
orbFlake.Group.playing = false
orbFlake.Group.scripts.OnFinished(orbFlake.Group)
check(orbFlake.Group.playing and orbFlake.Group.plays == orbPlays + 1 and orbFlake.Controls[3].x ~= orbBend,
	"a finished orb flake falls again on a new path")
combat = true
orbBend = orbFlake.Controls[3].x
orbFlake.Group.playing = false
orbFlake.Group.scripts.OnFinished(orbFlake.Group)
check(orbFlake.Group.playing and orbFlake.Controls[3].x == orbBend, "in combat a finished flake replays without layout writes")
combat = false

-- The bulbs blink in two alternating sets over the stock string lights.
local crystalTwinkle, orbTwinkle = main.Power.WinterVeilTwinkle, main.ManaOrb.WinterVeilTwinkle
check(crystalTwinkle and orbTwinkle, "both light strings twinkle")
check(#crystalTwinkle.Bulbs == 5 and #orbTwinkle.Bulbs == 6, "one glow per painted bulb")
-- The Lua bulb centres must match the build script's manifest.
local lightsManifest = read("Assets/WinterVeil/manifest-lights.json")
for key, twinkle in pairs({ crystal = crystalTwinkle, orb = orbTwinkle }) do
	local section = assert(lightsManifest:match('"' .. key .. '"%s*:%s*(%b{})'))
	local index = 0
	for x, y in section:gmatch('"centre"%s*:%s*%[%s*(%d+),%s*(%d+)%s*%]') do
		index = index + 1
		local bulb = twinkle.Bulbs[index]
		check(bulb and bulb.Centre[1] == tonumber(x) and bulb.Centre[2] == tonumber(y)
			and bulb.Texture.path:match("lights%-" .. key .. "%-" .. index .. "%.tga$"), key .. " bulb " .. index .. " matches the manifest")
	end
	check(index == #twinkle.Bulbs, key .. " manifest lists every bulb")
end
local bulb1 = crystalTwinkle.Bulbs[1]
local lightsWidth = main.Power.WinterVeil.width
check(bulb1.Texture.blend == "ADD" and bulb1.Texture.layer == "OVERLAY" and bulb1.Texture.sublevel == 1
	and bulb1.Texture.point[2] == main.Power.WinterVeil and near(bulb1.Texture.width, lightsWidth*64/256)
	and near(bulb1.Texture.point[4], (67-128)/256*lightsWidth), "additive bulb glow sits on its painted bulb")
local peaks, waits = {}, {}
for _, bulb in ipairs(crystalTwinkle.Bulbs) do
	check(bulb.Group.playing and bulb.Rise.Duration >= 1.2 and bulb.Fall.Duration >= 1.4
		and bulb.Rise.StartDelay >= .8 and bulb.Rise.ToAlpha <= .9, "slow blink")
	peaks[bulb.Rise.ToAlpha] = true
	waits[bulb.Rise.StartDelay] = true
end
check(count(peaks) >= 4 and count(waits) >= 4, "bulbs blink at their own pace")
local blinkWait = bulb1.Rise.StartDelay
bulb1.Group.playing = false
bulb1.Group.scripts.OnFinished(bulb1.Group)
check(bulb1.Group.playing and bulb1.Rise.StartDelay ~= blinkWait, "each blink rolls a new pause")

local alt, party, target = player("PlayerAlternate"), player("PlayerParty"), player("Target")
party.Power.width, party.Power.height = 300, 12
W:Refresh()
check(alt.Power.WinterVeilSigil and party.Power.WinterVeilSigil and not target.Power.WinterVeilSigil, "decoration limited to player styles")
check(not alt.Power.WinterVeilTwinkle and not party.Power.WinterVeilTwinkle, "only frames with string lights twinkle")
check(near(party.Power.WinterVeilSigil.point[5], 12*.015+12*.4635*.0104), "party strips skip the crystal correction")
local before = created
local fx = W.minimapEffects
local flurryTimer, visitTimer = fx.FlurryTimer, fx.VisitTimer
for _ = 1, 3 do tick() end
check(created == before and main.layouts == 1 and fx.FlurryTimer == flurryTimer
	and fx.VisitTimer == visitTimer, "ordinary refresh keeps frames and timers")
check(W.minimapOverlay.mouse == false and fx.Passage.mouse == false, "click-through minimap")
check(#fx.Flakes == 12 and #fx.Passage.textures == 13, "twelve flurry sprites and one faction host")
check(flurryTimer.interval == 75 and visitTimer.interval == 25, "calm opening visit and independent flurry timer")
check(fx.LastBurst == 0 and fx.Passage.scripts.OnUpdate, "the first flurry starts as soon as decorations become visible")
for i = 1, 12 do check(fx.Passage.textures[i].mask == fx.Passage.mask, "minimap flake uses the fixed round mask") end
check(fx.Passage.mask.path:match("minimap%-mask%-opaque%.tga$"), "the minimap snow clips to the minimap's opaque mask")
check(#fx.Visits.Sled == 12 and fx.Movers[3].Points == fx.Movers[1].Points and fx.Movers[3].Shift[1] == 0
	and fx.Movers[3].Shift[2] < 0 and fx.Visits.Sled[5].animations[1].StartDelay >= .6,
	"propeller snow follows the sled's route from its tail, a little lower")
check(fx.Passage.textures[6].path:match("flakes%.tga$") and fx.Passage.textures[6].width > 25, "larger snow clusters in the snowfall")
local spins, starts, durations, shapes = {}, {}, {}, {}
for index, flake in ipairs(fx.Flakes) do
	local degrees = math.deg(flake.Spin)
	spins[degrees < 0 and "ccw" or "cw"] = true
	starts[flake.StartX] = true
	durations[flake.Duration] = true
	shapes[flake.Sway] = true
	local texture = flake.Texture
	local radius = texture.width * math.sqrt(.5)
	check(texture.point[5] == flake.Extent and flake.Extent - radius > .5*196 and texture.alpha == 0,
		"flake " .. index .. " starts transparent and above the map even while rotated")
	check(math.abs(degrees) >= 20 and math.abs(degrees) <= 120 and flake.Duration >= 6
		and flake.Duration <= 10.5 and #texture.groups == 0, "rolled flake " .. index .. " has a single downward update")
end
check(spins.cw and spins.ccw and count(starts) >= 8 and count(durations) >= 8 and count(shapes) >= 8,
	"each flake gets its own spot, speed, sway and spin direction")
local function showerPrint()
	local parts = {}
	for _, flake in ipairs(fx.Flakes) do
		parts[#parts+1] = string.format("%.4f/%.4f/%.4f", flake.StartX, flake.Sway, flake.Duration)
	end
	return table.concat(parts, " ")
end
local firstShower = showerPrint()
local previous, wasVisible, onlyFell = {}, {}, true
local updateShower = assert(fx.Passage.scripts.OnUpdate)
combat = true
updateShower(fx.Passage, .05)
combat = false
for _ = 1, 420 do
	if (not fx.Passage.scripts.OnUpdate) then break end
	updateShower(fx.Passage, .05)
	for index, flake in ipairs(fx.Flakes) do
		local y = flake.Texture.point[5]
		if (previous[index] and y > previous[index]) then onlyFell = false end
		previous[index] = y
		if (flake.Texture.alpha > 0) then wasVisible[index] = true end
	end
end
check(onlyFell and count(wasVisible) == 12, "every minimap flake only moves down through a full visible shower")
for _, flake in ipairs(fx.Flakes) do
	local texture = flake.Texture
	check(texture.point[5] + texture.width * math.sqrt(.5) < -.5*196 and texture.alpha == 0,
		"each completed fall remains transparent below the minimap")
end
check(not fx.Passage.scripts.OnUpdate and fx.FlurryTimer == flurryTimer and fx.VisitTimer == visitTimer,
	"the flurry update detaches after the last flake without changing the timers")
local peek = fx.Visits.Host[1]
local rise, sink
for _, animation in ipairs(peek.animations) do
	if (animation.kind == "Translation") then
		if (animation.Order == 1) then rise = animation else sink = animation end
	end
end
check(rise and sink and rise.offset[1] == 0 and near(rise.offset[2], .37*196) and sink.offset[2] == -rise.offset[2]
	and sink.StartDelay > 2 and peek.finalAlpha and #fx.Visits.Sled[1].animations[1].controls == 7,
	"host only peeks straight up and sinks back; sled bobs across the map")
local sledControls = fx.Visits.Sled[1].animations[1].controls
local sledTexture, sledBack = fx.Movers[1].Texture, fx.Movers[2].Texture
check(sledControls[1].x == 0 and sledControls[4].x < 0 and near(sledControls[7].x, 0) and sledControls[7].y > 0
	and sledControls[4].y > sledControls[3].y and sledControls[4].y < sledControls[5].y,
	"sled flies in from the right, climbs into a turn and flies back out to the right")
local route = fx.Movers[1].Points
for k = 1, 3 do
	check(near(route[k][1], route[8-k][1]), "the route is symmetric about its turn (" .. k .. ")")
end
check(sledTexture.coords and sledTexture.coords[1] == 1 and sledTexture.coords[2] == 0 and not sledBack.coords
	and fx.Movers[2].Points == route, "inbound sled is mirrored, outbound as painted: runners lead both ways")
local function scaleOf(group)
	for _, animation in ipairs(group.animations) do
		if (animation.kind == "Scale") then return animation end
	end
end
local fold, unfold = scaleOf(fx.Visits.Sled[1]), scaleOf(fx.Visits.Sled[3])
local sledTime = fx.Visits.Sled[1].animations[1].Duration
check(fold and unfold and fold.scaleFrom[1] == 1 and fold.scaleTo[1] < .1 and fold.scaleTo[2] == 1
	and unfold.scaleFrom[1] < .1 and unfold.scaleTo[1] == 1 and fold.origin[1] == "CENTER"
	and near(fold.StartDelay + fold.Duration, sledTime/2) and near(unfold.StartDelay, sledTime/2),
	"the sled folds flat into the middle of its route and unfolds facing back")
local function fadeSpan(group)
	local total, visibleFrom, visibleTo = 0
	for _, animation in ipairs(group.animations) do
		if (animation.ToAlpha > 0 and not visibleFrom) then visibleFrom = total end
		total = total + animation.Duration
		if (animation.FromAlpha > 0 or animation.ToAlpha > 0) then visibleTo = total end
	end
	return visibleFrom, visibleTo, total
end
local inFrom, inTo = fadeSpan(fx.Visits.Sled[2])
local outFrom, outTo, outTotal = fadeSpan(fx.Visits.Sled[4])
check(inFrom == 0 and near(inTo, sledTime/2) and near(outFrom, sledTime/2) and near(outTotal, sledTime)
	and fx.Visits.Sled[2].finalAlpha and fx.Visits.Sled[4].finalAlpha, "one sled shows at a time, swapped at the turn")
local host = fx.Passage.textures[13]
check(host.path:match("winter%-host%-alliance%.tga$") and host.mask == fx.Passage.mask, "Alliance host has the round rim mask")
check(near(host.width, 196*.4013) and near(host.point[4], -.0014*196) and near(host.point[5], (-.73-.0060)*196),
	"Alliance host keeps its approved painted size and position")
selectHost = true
check(fx:Visit() == "Host" and fx.Visits.Host[1].playing and not fx.Visits.Sled[1].playing, "Alliance host visit uses only its route")
check(fx.HostX >= -.16 and fx.HostX <= .16 and near(host.point[4], (fx.HostX-.0014)*196), "each peek picks a spot along the rim")
faction = "Horde"
W:Refresh()
check(host.path:match("winter%-host%-horde%.tga$") and not fx.Visits.Host[1].playing, "faction change updates and stops the host")
check(near(host.width, 196*.4154) and near(host.point[4], (fx.HostX+.0039)*196) and near(host.point[5], (-.73-.0181)*196),
	"Horde host keeps its approved painted size and position")
check(fx:Visit() == "Host" and fx.Visits.Host[1].playing, "Horde host visit")
faction = secret
W:Refresh()
check(not host.path and fx:Visit() == "Sled" and not fx.Visits.Host[1].playing, "unreadable faction uses shared sled")
faction = "Alliance"
W:Refresh()
selectHost = false
check(fx:Visit() == "Sled", "shared sled available on Alliance")
minimap.frame.scripts.OnEnter()
check(fx.LastBurst == 0, "hover starts a flurry")
clock = 44
check(not fx:Burst(), "hover cooldown")
clock = 45
check(fx:Burst(), "hover resumes at 45 seconds")
check(showerPrint() ~= firstShower, "a new snow shower rolls new paths")
for _, flake in ipairs(fx.Flakes) do
	check(flake.Texture.point[5] == flake.Extent and flake.Texture.alpha == 0,
		"a new burst repositions each flake while the sprite is transparent")
end
clock = 120
flurryTimer.callback()
check(fx.LastBurst == 120 and fx.FlurryTimer ~= flurryTimer and fx.FlurryTimer.interval == 75,
	"scheduled flurry starts and rearms")
visitTimer.callback()
check(fx.VisitTimer ~= visitTimer and fx.VisitTimer.interval == 150, "opening visit re-arms with repeat timing")
minimap.frame.shown = false
minimap.frame.scripts.OnHide()
check(not fx.FlurryTimer and not fx.VisitTimer and not fx.Visits.Sled[1].playing and not fx.Passage.scripts.OnUpdate,
	"hidden map stops timers and animation")
minimap.frame.shown = true
clock = 170
minimap.frame.scripts.OnShow()
check(fx.FlurryTimer and fx.VisitTimer and fx.LastBurst == 170, "shown map starts a flurry and re-arms both timers")
today.month, today.day = 12, 25
minimap.frame.shown = false
minimap.frame.scripts.OnHide()
minimap.frame.shown = true
minimap.frame.scripts.OnShow()
check(fx.VisitTimer.interval == 12, "visitors come twice as often on 25 December")
today.month, today.day = 12, 16
minimap.enabled = false
W:Refresh()
check(not W.minimapOverlay.shown and not fx.Passage.shown and not fx.FlurryTimer, "disabled minimap hides overlays and cancels timers")
minimap.enabled = true
W:Refresh()
check(W.minimapOverlay.shown and fx.VisitTimer, "re-enabled minimap restores the same effects")

local panel = GameMenuFrame.children[1]
GameMenuFrame.shown = true
panel.scripts.OnShow(panel)
check(panel and panel.mouse == false and #panel.textures == 4 and panel.textures[4].path:match("frost%-rime%.tga$"),
	"game menu keeps its holly and lantern and gets crystalline rim frost")
local lantern = panel.textures[3]
check(panel.textures[2].rotation == math.pi and lantern.groups[1].playing, "rotated holly and swinging lantern")
local function swingOrigin(texture) return texture.groups[1].animations[1].origin end
local swingGroup = lantern.groups[1]
local swing = swingGroup.animations[1]
check(lantern.width == 27 and lantern.point[4] == .3 and lantern.point[5] == -40.3
	and swingOrigin(lantern)[2] == 0 and swingOrigin(lantern)[3] == 0 and #lantern.groups == 1 and #swingGroup.animations == 1,
	"lantern has one animation with steady colour")
check(swing.kind == "Rotation" and swing.Degrees == -4 and swing.Duration == 3.6
	and swing.Smoothing == "IN_OUT" and swingGroup.loop == "BOUNCE", "lantern eases through the same gentle swing in both directions")
GameMenuFrame.shown = false
local kitPanel = ns.OptionsKit.Panel
local header = kitPanel.header
local frost, headerLantern, leftHolly, rightHolly = unpack(header.textures, 2, 5)
local menuFrost = header.textures[6]
check(#header.textures == 6 and frost.shown and frost.layer == "BACKGROUND" and frost.point[2] == kitPanel.logo
	and menuFrost.path:match("frost%-rime%.tga$") and menuFrost.point[2] == kitPanel.frame,
	"header keeps its decorations and adds crystalline rim frost")
check(headerLantern.shown and headerLantern.groups[1].playing and leftHolly.shown and rightHolly.shown,
	"static header decorations show and the lantern sways")
local overlay = kitPanel.frame.children[1]
local menuScene = P:GetMenu(kitPanel.frame)
local bank, snow = menuScene.Ground.Quads[6], menuScene.Flakes[1].Texture
check(menuScene.Frame == overlay and overlay.allPoints == kitPanel.frame and overlay.mouse == false and overlay.clipsChildren
	and overlay.shown, "snow fills the options window in a passive clipped overlay")
check(#overlay.textures == 80 and P:GetMenu(GameMenuFrame).Frame.shown, "the game menu gets the same snow")
local menuTextures = #overlay.textures
local update = assert(overlay.scripts.OnUpdate)
local function depth(ledge) local sum = 0; for node = 0, ledge.Spec.Nodes do sum = sum + ledge.Depth[node] end; return sum end
local menuStart = depth(menuScene.Ground)
for _ = 1, 1500 do update(overlay, .05) end
check(menuStart > 0 and depth(menuScene.Ground) > menuStart*1.6, "the window opens with snow and collects more")
kitPanel.frame:SetSize(1080, 710)
update(overlay, .05)
check(menuScene.Ground.X[40] == 540 and overlay.scripts.OnUpdate == update, "resizing the window stretches its snow")
combat = true
update(overlay, .05)
combat = false
-- In the client the child frames receive visibility scripts with the parent.
overlay.scripts.OnHide(overlay)
header:SetShown(false)
check(not headerLantern.groups[1].playing and menuScene.Balls[1].Area == 0 and not menuScene.Hand.shown, "closing options stops the sway and empties the hand")
kitPanel:Open()
check(overlay.scripts.OnUpdate == update and headerLantern.groups[1].playing and #overlay.textures == menuTextures,
	"reopening resumes snow and sway without allocating new textures")
local panelSource = read("Options/Kit/Panel.lua")
check(not panelSource:find("UpdateWinterVeilTitles", 1, true) and #kitPanel.frame.textures == 0,
	"the rim remains decorated without adding frost to any heading")
local function checkTooltipClearance(tooltip, label, left, topEdge, right, bottomEdge)
	local textures = tooltip.children[1].textures
	local top, bottom = textures[1], textures[2]
	check(top.width == 30.1 and top.point[1] == "TOPLEFT" and top.point[2] == tooltip
		and top.point[3] == "TOPLEFT" and near(left, top.point[4]+top.width*(1-16.9/128))
		and near(topEdge, top.point[5]-top.height*21.6/128)
		and top.coords[1] == 1 and top.point[4]+top.width*(1-6.2/128) < 0,
		label .. " mirrored top bracket meets the border and the visible leaf art stays outside")
	check(bottom.point[1] == "TOPLEFT" and bottom.point[2] == tooltip
		and bottom.point[3] == "BOTTOMRIGHT" and near(right, bottom.point[4]+bottom.width*16.9/128)
		and near(bottomEdge, bottom.point[5]-bottom.height*(1-21.6/128))
		and bottom.coords[3] == 1 and bottom.point[4]+bottom.width*6.2/128 > 0,
		label .. " mirrored bottom bracket meets the border and the visible leaf art stays outside")
	local lamp = textures[3]
	local rotation = lamp.groups[1].animations[1]
	local origin = rotation.origin
	-- Painted half-width 18.8/64 and loop-to-base 63.3/64 on the thresholded lantern.
	local inkSweep = lamp.width*18.8/64 + lamp.height*63.3/64*math.sin(math.rad(math.abs(rotation.Degrees)))
	check(lamp.width == 20.7 and lamp.point[1] == "TOP" and lamp.point[2] == tooltip
		and lamp.point[3] == "TOPLEFT" and lamp.point[4] == left-10
		and near(lamp.point[5], topEdge-5+lamp.height*1.85/64)
		and origin[1] == "TOP" and origin[2] == 0 and origin[3] == 0 and lamp.point[4]+inkSweep < 0,
		label .. " the painted lantern stays left of the text throughout the swing")
end
checkTooltipClearance(GameTooltip, "fallback game tooltip", -3, 3, 3, -3)
local otherTooltip = region()
SharedTooltip_SetBackdropStyle(otherTooltip)
check(#otherTooltip.children == 1, "backdrop hook adds decorations to addon tooltip")
local originalGetModule = ns.GetModule
local skin = {}
function skin:GetPaintedCorners(tooltip)
	if (tooltip == otherTooltip) then return -3.5, 3, 3.5, -2 end
end
function ns:GetModule(name, silent)
	if (name == "Tooltips") then return skin end
	return originalGetModule(self, name, silent)
end
SharedTooltip_SetBackdropStyle(otherTooltip)
checkTooltipClearance(otherTooltip, "styled addon tooltip", -3.5, 3, 3.5, -2)
SharedTooltip_SetBackdropStyle(otherTooltip, nil, true)
W:Refresh()
check(not otherTooltip.children[1].shown, "embedded tooltip stays undecorated across refresh")
SharedTooltip_SetBackdropStyle(otherTooltip)
check(otherTooltip.children[1].shown and #otherTooltip.children == 1, "normal tooltip reuses its overlay")
before = created
SharedTooltip_SetBackdropStyle(region(), nil, secret)
check(created == before, "secret embedded flag is ignored")
-- Snow over the screen: behind the interface, passive, paused in combat.
do
	GameMenuFrame.shown = false
	check(not P.screen, "nobody away, no snow on the screen")
	afk = secret
	P:OnFlagsChanged("PLAYER_FLAGS_CHANGED", "player")
	check(not P.screen, "an unreadable away flag counts as present")
	afk = true
	P:OnFlagsChanged("PLAYER_FLAGS_CHANGED", "target")
	check(not P.screen, "somebody else's flag is ignored")
	check(P.events.PLAYER_FLAGS_CHANGED == "OnFlagsChanged", "the away flag is watched")
	P:OnFlagsChanged("PLAYER_FLAGS_CHANGED", "player")
	local snow = P.screen
	local sky = snow.Frame
	check(sky.parent == UIParent and sky.allPoints == UIParent and sky.strata == "BACKGROUND" and sky.level == 0
		and sky.mouse == false and sky.shown, "screen snow lies behind the interface and stays click-through")
	check(#snow.Flakes == 110 and #sky.textures == 110+72, "110 screen flakes and the bank along the bottom")
	local sizes = {}
	for _, flake in ipairs(snow.Flakes) do
		sizes[flake.Texture.width] = true
		check(flake.Y <= 0 and flake.Texture.alpha == 0, "every flake starts above the screen")
		check(flake.Opacity <= .82 and flake.Texture.width >= 3.5 and flake.Texture.width <= 16.5, "flake size and opacity limits")
	end
	check(size(sizes) > 60, "flakes have their own depth")
	local step = assert(sky.scripts.OnUpdate)
	local last, seen, wrapped, smooth, inside = {}, {}, 0, true, true
	for frame = 1, 60*90 do
		step(sky, 1/60)
		for index, flake in ipairs(snow.Flakes) do
			local texture, old = flake.Texture, last[index]
			if (texture.point) then
				local x, y, alpha = texture.point[4], -texture.point[5], texture.alpha
				if (alpha > 0) then seen[index] = true end
				if (alpha > flake.Opacity or alpha < 0) then inside = false end
				if (old and y < old.y) then
					wrapped = wrapped + 1
					-- It may only return to the top once it has melted away.
					if (old.alpha > .2 or y > 0) then smooth = false end
				elseif (old and math.abs(x-old.x) > 5) then
					-- A sideways wrap happens beyond the edges.
					if (old.x > -texture.width/2 and old.x < 1365+texture.width/2) then smooth = false end
				end
				last[index] = { x = x, y = y, alpha = alpha }
			end
		end
	end
	check(size(seen) == 110 and wrapped > 110 and smooth and inside, "flakes fall, melt and return without a visible jump")
	check(sky.alpha == 1, "the snowfall has faded in")
	step(sky, 5)
	check(snow.Flakes[1].Texture.point ~= nil, "a long hitch is one short step")
	-- It settles: along the bottom and on the minimap rim.
	local function total(ledge) local sum = 0; for node = 0, ledge.Spec.Nodes do sum = sum + ledge.Depth[node] end; return sum end
	local function limits(ledge)
		for node = 0, ledge.Spec.Nodes do
			if (ledge.Depth[node] < 0 or ledge.Depth[node] > ledge.Full[node] + 1e-9) then return false end
		end
		return true
	end
	local ground = snow.Ground
	check(#snow.Ledges == 2 and total(ground) > .9*20*.5*72*.7 and limits(ground), "the bank along the bottom fills to its limit")
	for index = 2, 72 do
		local a, b = ground.Quads[index-1].corners, ground.Quads[index].corners
		check(near(a[3], b[1]) and near(a[4], b[2]), "neighbouring quads share an edge " .. index)
	end
	local rim = snow.Ledges[2]
	check(near(rim.Scale, 196) and near(rim.Base[14], .59*.985*196) and rim.Base[0] < rim.Base[14], "the rim ledge follows the round border")
	-- Buttons join on a refresh, once each.
	local function button(x)
		local b = region(); b.width, b.height = 64, 64; b.center = { x, 60 }; b.OverlayFrame = region(b); return b
	end
	actionBars.bars[1] = { config = { enabled = true, numbuttons = 2 }, buttons = { button(500), button(566), button(632) } }
	actionBars.bars[2] = { config = { enabled = false, numbuttons = 1 }, buttons = { button(900) } }
	W:Refresh()
	W:Refresh()
	check(#snow.Ledges == 4 and #actionBars.bars[1].buttons[1].OverlayFrame.textures == 12
		and #actionBars.bars[1].buttons[3].OverlayFrame.textures == 0, "only the buttons in use get a ledge, once")
	local cap = snow.Ledges[2]
	check(cap.Quads[1].layer == "BORDER" and near(cap.Base[6], 33), "button snow lies on the border, under the texts")
	for _ = 1, 60*70 do step(sky, 1/60) end
	-- A still cursor takes nothing; a fast sweep over both buttons clears them.
	cursorX, cursorY = 440, 86
	for _ = 1, 30 do step(sky, 1/60) end
	local before, neighbour, bank = total(cap), total(snow.Ledges[3]), total(ground)
	for _ = 1, 30 do step(sky, 1/60) end
	check(total(cap) >= before and not (snow.Powder[1].Life > 0), "resting the cursor sweeps nothing")
	cursorX = 441
	step(sky, 1/60)
	check(total(cap) >= before, "a slow hand leaves the snow lying")
	cursorX = 620
	step(sky, 1/60)
	check(total(cap) < before*.35 and total(snow.Ledges[3]) < neighbour*.35 and limits(cap) and total(ground) >= bank-1,
		"one fast sweep clears both buttons and only them")
	local flying = 0
	for _, puff in ipairs(snow.Powder) do if (puff.Life > 0 and puff.SpeedX > 0) then flying = flying + 1 end end
	check(flying > 5 and snow.Air.shown and snow.Air.mouse == false and snow.Air.strata == "HIGH", "powder flies off with the hand")
	local swept = total(cap)
	for _ = 1, 60*100 do step(sky, 1/60) end
	check(total(cap) > swept*2 and total(cap) > .95*before and limits(cap), "the snow builds up again")
	flying = 0
	for _, puff in ipairs(snow.Powder) do if (puff.Texture.alpha > 0) then flying = flying + 1 end end
	check(flying == 0, "the powder is gone")
	-- Falling flakes are blown along by the passing cursor.
	local flake
	for _, entry in ipairs(snow.Flakes) do
		if (entry.ScreenX and entry.ScreenX > 200 and entry.ScreenX < 1100 and entry.ScreenY > 200 and entry.ScreenY < 600) then flake = entry break end
	end
	cursorX, cursorY = flake.ScreenX-30, flake.ScreenY
	step(sky, 1/60)
	flake.PushX, flake.PushY = 0, 0
	cursorX = cursorX+30
	step(sky, 1/60)
	check(flake.PushX > 50 and flake.PushX <= 420, "a passing cursor blows a flake along")
	for _ = 1, 60*4 do step(sky, 1/60) end
	check(math.abs(flake.PushX) < 1, "and it settles back into its fall")
	-- Turning the camera parks the pointer; coming back is not a sweep.
	IsMouselooking = function() return true end
	bank = total(ground)
	cursorX, cursorY = 10, 5
	step(sky, 1/60)
	cursorX = 1300
	step(sky, 1/60)
	IsMouselooking = nil
	step(sky, 1/60)
	check(total(ground) >= bank-1, "turning the camera sweeps nothing")
	cursorX = 100
	step(sky, 1/60)
	check(total(ground) < bank*.5, "a sweep along the bottom clears the bank")
	cursorX = secret
	step(sky, 1/60)
	check(true, "an unreadable cursor is ignored")
	cursorX, cursorY = 700, 700
	check(P.events.PLAYER_REGEN_DISABLED == "OnCombatStart", "combat start is watched")
	-- A snowball: hold, gather, throw, roll, break.
	local function run(seconds)
		for _ = 1, seconds*60 do if (sky.scripts.OnUpdate) then sky.scripts.OnUpdate(sky, 1/60) end end
	end
	run(90)
	local hand = snow.Hand
	cursorX, cursorY = 300, 400
	run(.1)
	check(not hand.shown, "no hand over open space, so clicks go through")
	-- Reaching down briskly leaves the snow there.
	for y = 400, 8, -8 do cursorY = y; run(1/60) end
	mouseDown = true
	run(.1)
	check(not hand.shown, "no hand while another button is already held")
	mouseDown = false
	step(sky, 1/60)
	local onBank = hand.shown
	run(.1)
	check(hand.shown and hand.mouse and hand.width == 26, "a small hand while the cursor rests on snow")
	bank = total(ground)
	mouseDown = true
	hand.scripts.OnMouseDown(hand, "LeftButton")
	for x = 300, 700, 5 do cursorX = x; step(sky, 1/60) end
	local ball
	for _, entry in ipairs(snow.Balls) do if (entry.Area > 0) then ball = entry end end
	local radius = math.sqrt(ball.Area/math.pi)
	check(ball and radius > 12 and radius <= 34 and total(ground) < bank and ball.Body.shown and ball.Shade.shown
		and hand.shown, "dragging through the bank packs a ball")
	check(near(ball.X, cursorX) and near(ball.Y, cursorY), "the ball follows the hand")
	for i = 1, 12 do cursorX = cursorX+7; cursorY = cursorY+9; step(sky, 1/60) end
	mouseDown = false
	hand.scripts.OnMouseUp(hand)
	local thrown, high = ball.SpeedX, ball.Y
	check(thrown > 200 and ball.SpeedY > 200, "letting go throws it")
	cursorX, cursorY = 100, 700
	local angle, top = ball.Angle, 0
	for _ = 1, 60*8 do
		step(sky, 1/60)
		top = math.max(top, ball.Y)
		check(ball.Area == 0 or (ball.X >= 0 and ball.X <= 1365 and ball.Y > 0 and ball.Y == ball.Y), "the ball stays on the screen")
	end
	check(top > high+20 and ball.Area == 0 and not ball.Body.shown, "it rises, falls and breaks where it lands")
	-- What it was made of ends as snow, near where it came down and along its way.
	run(3)
	local spacing = 1365/72
	-- No other snow falls while this is measured.
	local speeds = {}
	for index, entry in ipairs(snow.Flakes) do speeds[index] = entry.Speed; entry.Speed, entry.Y, entry.PushX, entry.PushY = 0, -.9, 0, 0 end
	local function levels() local t = {}; for node = 0, 72 do t[node] = ground.Depth[node] end; return t end
	local function throwAt(x, y, speedX, speedY, radius)
		for node = 0, 72 do ground.Depth[node] = ground.Full[node]*.4 end
		local was = levels()
		ball.Area, ball.X, ball.Y, ball.SpeedX, ball.SpeedY, ball.Angle, ball.Thrown, ball.Free = math.pi*radius^2, x, y, speedX, speedY, 0, true, 0
		local steps = 0
		while (ball.Area > 0 and steps < 600) do step(sky, 1/60); steps = steps+1 end
		local brokeAt, lumps, falling = ball.X, 0, 0
		for _, chunk in ipairs(snow.Chunks) do if (chunk.Area > 0) then lumps, falling = lumps+1, falling+chunk.Area end end
		run(2.5)
		local added, center = 0, 0
		for node = 0, 72 do
			local more = math.max(0, ground.Depth[node]-was[node]-ground.Full[node]*4/80)
			if (more < .5) then more = 0 end -- flakes that fell meanwhile
			added = added + more*spacing
			center = center + more*spacing*ground.X[node]
		end
		return added, center/math.max(1, added) + 1365/2, brokeAt, lumps, falling
	end
	local radius = 24
	local loose = math.pi*radius^2/.55
	local added, where, brokeAt, lumps, falling = throwAt(900, 300, 0, -200, radius)
	check(lumps >= 6 and falling > loose*.4 and falling < loose, "a burst throws up lumps and leaves part where it hit")
	check(added > loose*.75 and added < loose*1.35, string.format("the snow of the ball is all there again: %.2f", added/loose))
	check(math.abs(where-900) < 60, string.format("a straight drop leaves its mound on the spot: %.0f, %.2f", where, added/loose))
	added, where, brokeAt = throwAt(400, 250, 800, 0, radius)
	check(where > brokeAt+15 and where < brokeAt+420, string.format("a fast throw carries its snow onward: %.0f", where-brokeAt))
	local peak = 0
	throwAt(900, 200, 0, -300, 32)
	for node = 0, 72 do peak = math.max(peak, ground.Depth[node]-ground.Full[node]) end
	check(peak > 0, "a big ball leaves a mound above the natural cover")
	for node = 1, 72 do check(ground.Depth[node] >= 0 and ground.Depth[node] <= ground.Full[node]+28.01, "mounds have a limit") end
	run(6)
	for node = 1, 72 do
		check(math.abs(ground.Depth[node]-ground.Depth[node-1]) < spacing*.7+4, "a mound settles to a natural slope")
	end
	-- Against the side of the screen the lumps drop down along it.
	added, where = throwAt(1250, 260, 900, 100, 20)
	check(where > 1080, "a ball against the wall ends below the wall")
	-- On a button: part of it stays up there.
	for node = 0, cap.Spec.Nodes do cap.Depth[node] = 0 end
	local capWas = total(cap)
	throwAt(500, 260, 0, -250, 20)
	check(total(cap) > capWas+5, "a ball that breaks on a button leaves snow on it")
	for index, entry in ipairs(snow.Flakes) do entry.Speed = speeds[index] end
	-- Rolling and setting down do not break a ball.
	ball.Area, ball.X, ball.Y, ball.SpeedX, ball.SpeedY, ball.Thrown = 1200, 800, 40, 140, 0, nil
	run(5)
	check(ball.Area >= 1200 and ball.SpeedX == 0, "a rolled ball stays whole")
	-- Over a button it lands on the round body.
	ball.X, ball.Y, ball.SpeedX, ball.SpeedY = 501, 200, 0, 0
	local rested = false
	for _ = 1, 60 do
		step(sky, 1/60)
		if (math.sqrt((ball.X-500)^2 + (ball.Y-60)^2) < 33 + math.sqrt(ball.Area/math.pi) + 1) then rested = true end
		check(math.sqrt((ball.X-500)^2 + (ball.Y-60)^2) > 33 + math.sqrt(ball.Area/math.pi) - 1.5, "never inside a button")
	end
	check(rested, "it bounces on a button")
	ball.X, ball.Y, ball.SpeedX, ball.SpeedY = 900, 300, 0, -1500
	run(.4)
	check(ball.Area == 0 and not ball.Body.shown, "a hard hit breaks it")
	flying = 0
	for _, puff in ipairs(snow.Powder) do if (puff.Life > 0) then flying = flying+1 end end
	check(flying >= 5, "into powder and lumps")
	-- Two balls never overlap.
	local a, b = snow.Balls[1], snow.Balls[2]
	for i, entry in ipairs({ a, b }) do
		entry.Area, entry.X, entry.Y, entry.SpeedX, entry.SpeedY, entry.Angle = 600, 900+i*60, 40, i == 1 and 250 or -250, 0, 0
	end
	run(4)
	check(math.abs(a.X-b.X) >= math.sqrt(a.Area/math.pi) + math.sqrt(b.Area/math.pi) - .5, "balls push each other away")

	-- Back at the keyboard: everything melts slowly, then it is gone.
	local lying = total(ground)
	afk = false
	P:OnFlagsChanged("PLAYER_FLAGS_CHANGED", "player")
	check(snow.Melting and sky.shown and total(ground) == lying and not hand.shown, "coming back starts the thaw where it lies")
	cursorX, cursorY = 300, 6
	run(5)
	check(sky.shown and total(ground) < lying and total(ground) > lying*.4 and not hand.shown, "it melts slowly and takes no clicks")
	local before = a.Area
	W:Refresh()
	run(4)
	check(snow.Melting and a.Area < before, "a refresh does not restart the thaw; the balls shrink too")
	afk = true
	W:Refresh()
	lying = total(ground)
	run(5)
	check(not snow.Melting and total(ground) > lying, "away again: it snows on")
	afk = false
	W:Refresh()
	run(27)
	check(not sky.shown and not snow.Air.shown and total(ground) == 0 and total(cap) == 0 and a.Area == 0
		and not sky.scripts.OnUpdate, "after the thaw nothing is left running")
	afk = true
	W:Refresh()
	check(sky.shown and total(ground) == 0, "the next break starts from bare")
	run(20)
	P[P.events.PLAYER_REGEN_DISABLED](P)
	check(not sky.shown and not snow.Air.shown and not cap.Quads[1].shown and not rim.Quads[1].shown, "combat clears the view and every ledge")
	combat = true
	W:Refresh()
	check(not sky.shown, "a refresh in combat leaves it clear")
	combat = false
	W:Refresh()
	check(sky.shown and P.screen == snow, "still away after combat: the same scene starts again")
	-- The game menu and a fresh login bring it as well, faster.
	afk = false
	W:Refresh()
	run(27)
	check(not sky.shown, "nobody away again")
	local watch = P.menuWatch
	check(watch and watch.parent == GameMenuFrame, "our own frame follows the game menu")
	GameMenuFrame:SetShown(true)
	watch.scripts.OnShow(watch)
	run(6)
	check(sky.shown and total(ground) > 15*72*.35, "opening the game menu snows, and quickly settles")
	GameMenuFrame:SetShown(false)
	watch.scripts.OnHide(watch)
	check(snow.Melting, "closing it starts the thaw")
	run(27)
	P:OnEnterWorld("PLAYER_ENTERING_WORLD", false)
	check(not sky.shown, "a reload or a loading screen is no login")
	check(P.events.PLAYER_ENTERING_WORLD == "OnEnterWorld", "entering the world is watched")
	P:OnEnterWorld("PLAYER_ENTERING_WORLD", true)
	local timer = timers[#timers]
	check(sky.shown and near(timer.interval, 30.1), "logging in snows for thirty seconds")
	local now = clock
	clock = now + 29
	W:Refresh()
	check(not snow.Melting, "still inside the thirty seconds")
	clock = now + 30.1
	timer.callback()
	check(snow.Melting, "then it melts")
	clock = now
	run(27)
	P.loginUntil = nil
	afk = true
	W:Refresh()
	-- The menu has the same hand and ball.
	do
		local scene = P:GetMenu(kitPanel.frame)
		local tick = scene.Frame.scripts.OnUpdate
		scene.Frame.center = { 540, 355 }
		cursorX, cursorY = 400, 6
		for _ = 1, 40 do tick(scene.Frame, 1/60) end
		check(scene.Hand.shown, "the menu snow can be picked up")
		mouseDown = true
		scene.Hand.scripts.OnMouseDown(scene.Hand, "LeftButton")
		for x = 400, 700, 5 do cursorX = x; tick(scene.Frame, 1/60) end
		mouseDown = false
		for _ = 1, 3 do tick(scene.Frame, 1/60) end
		check(scene.Balls[1].Area > 100, "a release the frame never heard of still lets go")
		cursorX, cursorY = 1075, 6
		for _ = 1, 5 do tick(scene.Frame, 1/60) end
		check(not scene.Hand.shown, "the resize corner stays free")
		P:OnCombatStart()
		check(scene.Balls[1].Area == 0 and scene.Frame.shown, "combat empties the hand; the window keeps its snow")
		W:Refresh()
	end
	cursorX, cursorY = 700, 700
	-- The snowflake in the options header.
	local button = P.button
	check(button and button.shown and button.parent == ns.OptionsKit.Panel.header, "snowflake button in the options header")
	local bright = button.Flake.alpha
	check(P:IsOn(), "snow is on by default")
	button.scripts.OnClick(button)
	check(not P:IsOn() and ns.db.global.seasonPlay == "off" and not sky.shown and button.Flake.alpha < bright,
		"one click stops the snow and dims the snowflake")
	W:Refresh()
	check(not sky.shown and W.minimapOverlay.shown, "the choice holds and leaves the other decorations alone")
	button.scripts.OnClick(button)
	check(P:IsOn() and ns.db.global.seasonPlay == nil and sky.shown and button.Flake.alpha == bright,
		"another click brings it back")
	W:SetStill(true)
	check(not sky.shown and not button.shown, "keeping still also stops the screen snow")
	W:SetStill(false)
	check(sky.shown and button.shown, "motion brings both back")
end

GameMenuFrame.shown = true
W:Refresh()
-- Snow on the player frame's art, in every theme and at every level tier.
do
	local prefix = "Interface\\AddOns\\AzeriteUI5_JuNNeZ_Edition\\Assets\\"
	local function piece(parent, kind, left, bottom, width, height)
		local r = region(parent)
		r.kind, r.rect = kind, { left, bottom, width, height }
		function r:GetObjectType() return self.kind end
		function r:GetRect() return unpack(self.rect) end
		function r:GetAlpha() return self.alpha or 1 end
		function r:GetTextureFilePath() return self.path end
		function r:GetRegions() return unpack(self.textures) end
		function r:GetChildren() return unpack(self.children) end
		function r:GetTexCoord() if (self.mirror) then return 1,0,1,1,0,0,0,1 end; return 0,0,0,1,1,0,1,1 end
		r.width, r.height, r.center = width, height, { left+width/2, bottom+height/2 }
		return r
	end
	local function paint(parent, name, left, bottom, width, height)
		local t = piece(parent, "Texture", left, bottom, width, height)
		t.path = prefix .. name:gsub("/", "\\") .. ".tga"
		parent.textures[#parent.textures+1] = t
		return t
	end
	local function build(theme, tier, ornament)
		local owner = piece(nil, "Frame", 100, 50, 560, 180)
		local at = theme == "" and "" or theme .. "/"
		owner.Health = piece(owner, "Frame", 248, 77, 385, 40)
		owner.children[1] = owner.Health
		owner.Health.Backdrop = paint(owner, at .. "hp_" .. tier .. "_case" .. (theme == "Hunter" and "-fitted" or ""), 83, 2, 716, 188)
		if (ornament) then paint(owner.Health, at .. ornament .. "-hp_" .. tier .. "_case", 83, 2, 716, 188) end
		owner.Power = piece(owner, "Frame", 120, 88, 120, 140)
		owner.children[2] = owner.Power
		owner.Power.Backdrop = paint(owner.Power, "power_crystal_back", 82, 60, 196, 196)
		if (theme == "Druid") then
			paint(owner.Power, "Druid/crystal-roots-back", 120, 88, 120, 140)
			paint(owner.Power, "Druid/crystal-roots-front", 120, 88, 120, 140)
		else
			owner.Power.Case = paint(owner.Power, at .. "pw_crystal_case" .. (tier == "low" and "_low" or ""), 88, 37, 198, 98)
		end
		owner.ManaOrb = piece(owner, "Frame", 129, 77, 103, 103)
		owner.children[3] = owner.ManaOrb
		paint(owner.ManaOrb, at .. (tier == "low" and "orb_case_low" or "orb_case_hi"), 86, 34, 188, 188)
		return owner
	end
	local themes = { "", "DeathKnight", "Druid", "Hunter", "Mage", "Paladin", "Priest", "Rogue", "Shaman", "Warlock", "Warrior" }
	local ornaments = { Druid = "ornament-antler", Mage = "ornament-aluneth", Paladin = "ornament-ashbringer", Priest = "ornament-tuure",
		Rogue = "ornament-venom", Shaman = "ornament-lava", Warlock = "ornament-ulthalesh", Warrior = "ornament-wrath",
		DeathKnight = "ornament-frost", Hunter = "ornament-thasdorah" }
	for _, theme in ipairs(themes) do
		for _, tier in ipairs({ "low", "mid", "cap" }) do
			local owner = build(theme, tier, ornaments[theme])
			for _, key in ipairs({ "Health", "Power", "ManaOrb" }) do
				local label = (theme == "" and "Azerite" or theme) .. " " .. tier .. " " .. key
				local ledge = ns.SeasonEngine.NewArtLedge(owner, key, LOOK)
				ledge:Fit()
				check(ledge.Usable, label .. " finds its painted edge")
				local covered, highest = 0, -math.huge
				for node = 0, ledge.Spec.Nodes do
					if (ledge.Full[node] > 1) then covered = covered+1 end
					highest = math.max(highest, ledge.Base[node])
				end
				check(covered > ledge.Spec.Nodes*(key == "Health" and .45 or .25), label .. " holds snow: " .. covered)
				check(highest > owner[key].height*.35 and highest < 150, label .. " lies on top of the art")
				ledge:Locate(1, 0, 0)
				ledge:Grow(200)
				check(ledge:Touches(ledge.CenterX, -50) == false, label .. " cannot be taken hold of below")
			end
		end
	end
	-- A mirrored painting gives a mirrored edge.
	local plain, flipped = build("Druid", "cap"), build("Druid", "cap")
	flipped.Health.Backdrop.mirror = true
	local a, b = ns.SeasonEngine.NewArtLedge(plain, "Health", LOOK), ns.SeasonEngine.NewArtLedge(flipped, "Health", LOOK)
	a:Fit(); b:Fit()
	check(math.abs((a.X[0]+a.X[90]) + (b.X[0]+b.X[90]) - 2*2*(441-440.5)) < 12, "mirrored art mirrors its ledge")
	-- Without file paths the painting is recognised by what the client calls it.
	local dark = build("Druid", "cap")
	local ids = {}
	local function hide(t)
		function t:GetTextureFilePath() end
		function t:GetTexture() if (not self.path) then return end; local k = self.path:lower(); ids[k] = ids[k] or 9000+#k*7+k:byte(-5); return ids[k] end
	end
	for _, part in ipairs({ dark, dark.Health, dark.Power, dark.ManaOrb }) do for _, t in ipairs(part.textures) do hide(t) end end
	local probe = piece(nil, "Texture", 0, 0, 1, 1)
	hide(probe)
	ns.SeasonEngine.LearnHandles(probe, { "druid/hp_cap_case", "druid/crystal-roots-front" })
	local ledge = ns.SeasonEngine.NewArtLedge(dark, "Health", LOOK)
	ledge:Fit()
	check(ledge.Usable, "art is recognised without file paths")
	-- Hidden art and secret geometry are left alone; the Legacy HUD's box gets a flat ledge.
	dark = build("Druid", "cap")
	dark.Health.Backdrop.rect[1] = secret
	ledge = ns.SeasonEngine.NewArtLedge(dark, "Health", LOOK)
	ledge:Fit()
	check(not ledge.Usable, "secret geometry gives no ledge")
	dark.LegacyBorder = piece(dark, "Frame", 240, 70, 400, 60)
	ledge:Fit()
	check(ledge.Usable and near(ledge.Base[10], 130-3-97) and near(ledge.Base[80], ledge.Base[10]), "the Legacy box holds snow along its top")
end

-- A snowman: three balls set down on each other.
do
	W:Refresh()
	local snow = P.screen
	local sky = snow.Frame
	afk = true
	W:Refresh()
	cursorX, cursorY = 1300, 740
	local function run(seconds) for _ = 1, seconds*60 do if (sky.scripts.OnUpdate) then sky.scripts.OnUpdate(sky, 1/60) end end end
	run(1)
	local function put(ball, radius, x, y, speedX, speedY)
		ball.Area, ball.X, ball.Y, ball.SpeedX, ball.SpeedY, ball.Angle, ball.Free = math.pi*radius^2, x, y, speedX or 0, speedY or 0, 0, 0
	end
	local base, middle, head, missile = snow.Balls[1], snow.Balls[2], snow.Balls[3], snow.Balls[4]
	check(#snow.Balls == 6 and not snow.Wear.Face.shown, "six balls, nobody dressed")
	put(base, 32, 900, 32)
	run(1)
	put(middle, 24, 904, base.Y+62)
	run(1)
	check(middle.Below == base and base.Above == middle and not snow.Man, "a smaller ball set down stays on top")
	put(head, 17, 897, middle.Y+48)
	run(1.5)
	check(head.Below == middle and snow.Man == head and snow.Wear.Face.shown and snow.Wear.Hat.shown and snow.Wear.LeftArm.shown
		and snow.Hat.Worn == head, "the third makes a snowman")
	check(near(head.X, base.X) and head.Y > middle.Y and middle.Y > base.Y and snow.Wear.Face.width > 30, "standing straight, with a face that fits")
	put(snow.Balls[5], 10, 897, head.Y+30)
	run(1)
	check(not head.Above, "nothing stacks on the head")
	snow.Balls[5].Area = 0
	put(missile, 12, 780, middle.Y, 120, 120)
	run(.5)
	check(snow.Man == head, "a soft bump leaves it standing")
	put(missile, 12, 800, middle.Y+20, 900, 100)
	missile.Thrown = true
	run(.4)
	check(not snow.Man and not head.Below and not middle.Below and not snow.Wear.Face.shown and snow.Hat.Life > 0 and snow.Wear.Hat.shown,
		"a snowball knocks it over and the hat flies off")
	check(missile.Area == 0, "and breaks on it")
	run(4)
	check(snow.Hat.Y < 60 and snow.Hat.Y > 0 and snow.Hat.X > 0 and snow.Hat.X < 1365, "the hat lands")
	run(12)
	check(not snow.Wear.Hat.shown, "and is gone after a while")
	-- Built again, it melts from the head down when the player returns.
	for _, ball in ipairs(snow.Balls) do ball.Area = 0; ball.Below, ball.Above = nil, nil end
	put(base, 32, 600, 32); run(1)
	put(middle, 25, 600, base.Y+64); run(1)
	put(head, 18, 600, middle.Y+50); run(1.5)
	check(snow.Man == head, "built again")
	-- Lifting the head off takes the hat along to the ground.
	cursorX, cursorY = head.X, head.Y
	run(.2)
	check(snow.Hand.shown, "a snowman can be touched")
	mouseDown = true
	snow.Hand.scripts.OnMouseDown(snow.Hand, "LeftButton")
	run(.2)
	check(not snow.Man and middle.Below == base and snow.Hat.Life > 0, "the head comes off alone")
	mouseDown = false
	run(3)
	afk = false
	GameMenuFrame.shown = false
	W:Refresh()
	run(27)
	check(not sky.shown and not snow.Wear.Hat.shown and base.Area == 0 and not middle.Below, "the thaw leaves nothing behind")
	-- Always: no occasion needed, except that combat still clears it.
	check(P:GetMode() == "breaks", "breaks is the default")
	P:SetMode("always")
	check(sky.shown and not snow.Melting, "always snows without an occasion")
	P:OnCombatStart()
	check(not sky.shown, "combat clears it in this mode too")
	W:Refresh()
	check(sky.shown, "and it returns afterwards")
	P:SetOn(false)
	check(P:GetMode() == "off" and not sky.shown and not P:GetMenu(kitPanel.frame).Frame.shown, "off is off everywhere")
	P:SetOn(true)
	check(P:GetMode() == "always", "the snowflake returns to the mode it left")
	P:SetMode("breaks")
	GameMenuFrame.shown = true
	afk = true
	W:Refresh()
end

-- New Year: countdown, show, rockets, confetti and the party hat.
do
	local kept = { today.year, today.month, today.day }
	local played = {}
	PlaySoundFile = function(file, channel) played[#played+1] = file; check(type(file) == "number" and channel == "SFX", "sounds follow the effects volume") end
	PlaySound = function(kit, channel) played[#played+1] = -kit; check(channel == "SFX", "so do the kits") end
	local function heard(from, to) local n = 0; for _, id in ipairs(played) do if (id >= from and id <= (to or from)) then n = n+1 end end; return n end
	local function living(list) local n = 0; for _, entry in ipairs(list) do if (entry.Life > 0) then n = n+1 end end; return n end
	check(not P.fireworks, "no fireworks are made before they are needed")
	GameMenuFrame.shown, afk = false, false
	today.year, today.month, today.day, today.hour, today.min = 2026, 12, 31, 23, 57
	W:Refresh()
	check(P:IsNewYear() and P.midnightTimer.interval == 1, "looks closer from 23:57")
	-- The realm is an hour behind; this player's own clock counts.
	C_DateAndTime = { GetCurrentCalendarTime = function() return { year = 2026, month = 12, monthDay = 31, hour = 22, minute = 59 } end }
	today.min, today.sec = 58, 50
	P.midnightTimer.callback()
	check(P.midnightTimer.interval == .05 and not P.fireworks, "waits for the last minute")
	today.min, today.sec = 59, 48
	P.midnightTimer.callback()
	check(not P.fireworks, "and for the last seconds")
	today.sec = 49
	P.midnightTimer.callback()
	local show = P.fireworks
	local sky = show.Frame
	check(sky.shown and sky.mouse == false and show.Front.mouse == false and sky.strata == "BACKGROUND" and #show.Events == 10,
		"eleven seconds before midnight the countdown is set, with no menu open and nothing falling")
	check(not P:GetOccasion(), "no occasion is needed")
	local function run(seconds) for _ = 1, seconds*60 do clock = clock+1/60; if (sky.shown) then sky.scripts.OnUpdate(sky, 1/60) end end end
	run(.9)
	check(living(show.Sparks) == 0 and #played == 0, "nothing before ten")
	-- The sparks standing in a number, and the colour they share.
	local function number()
		local dots, color, low, high = 0, nil, 9999, 0
		for _, spark in ipairs(show.Sparks) do
			if (spark.Life > 0 and spark.GoalX and spark.Whole-spark.Life < spark.Hold) then
				check(math.abs(spark.X-spark.GoalX) < 30 and math.abs(spark.Y-spark.GoalY) < 30, "sparks reach their place in the number")
				dots, low, high = dots+1, math.min(low, spark.GoalX), math.max(high, spark.GoalX)
				color = table.concat(spark.Texture.vertexColor, " ", 1, 3)
			end
		end
		return dots, color, (low+high)/2, high-low
	end
	run(.5)
	local dots, color, middle, ten = number()
	check(dots > 15 and dots < 35 and math.abs(middle-1365/2) < 30 and heard(-25477) == 1, "ten hangs in the middle of the sky, with its tick")
	local colors, gold = { [color] = true }, "1 0.68 0.16"
	check(color ~= gold, "not in gold yet")
	W:Refresh()
	check(#show.Events == 9, "a refresh does not start it over")
	for left = 9, 1, -1 do
		run(1)
		dots, color = number()
		if (left > 3) then
			check(dots > 5 and color ~= gold and not colors[color], left .. " has a colour of its own")
			colors[color] = true
		else
			check(dots > 5 and color == gold, left .. " is gold")
		end
	end
	run(-.02 + .5)
	check(heard(-25477) == 10 and heard(-25478) == 0, "ten ticks")
	C_DateAndTime = nil
	today.year, today.month, today.day, today.hour, today.min, today.sec = 2027, 1, 1, 0, 0, 0
	P.midnightTimer.callback()
	check(ns.db.global.newYearSeen == 2027 and show.Showing and #show.Events > 60, "midnight starts the show once")
	run(1)
	local digits = 0
	for _, spark in ipairs(show.Sparks) do if (spark.Life > 0 and spark.GoalX) then digits = digits+1 end end
	check(digits > 50 and digits < 75 and living(show.Confetti) == 60, "the year and confetti")
	check(heard(-25478) == 1 and heard(-74702) == 1 and heard(566564) == 1, "the clock strikes, the people cheer, the bell of the Alliance tolls")
	local seen, size = {}, 0
	for _ = 1, 40 do
		run(.1)
		for _, spark in ipairs(show.Sparks) do if (spark.Life > 0 and spark.Wave) then seen[string.format("%.1f %.1f %.1f", unpack(spark.Texture.vertexColor))] = true end end
	end
	for _ in pairs(seen) do size = size+1 end
	check(size > 12 and seen["1.0 0.7 0.2"], "gold, with the other colours running through it: " .. size)
	local peak, most, highest = 0, 0, 0
	for _ = 1, 72 do
		run(1)
		peak, most = math.max(peak, living(show.Rockets)), math.max(most, living(show.Sparks))
		for _, rocket in ipairs(show.Rockets) do if (rocket.Life > 0) then highest = math.max(highest, rocket.Y) end end
	end
	check(peak >= 5 and most > 200 and most <= 480 and highest > 400 and highest < 768, "rockets rise, burst and build up to a finale")
	check(heard(566564) == 12, "twelve strokes")
	check(heard(622172, 622180) > 15 and heard(565731, 567011)-heard(566564) > 40 and heard(-74702) == 2, "whistles, booms and a last cheer")
	local events = #show.Events
	today.min = 3
	W:Refresh()
	check(#show.Events == events, "it does not start twice")
	run(45)
	check(not sky.shown and not show.Showing, "and everything goes out by itself")
	-- Somebody who comes back from combat a little late still gets it.
	ns.db.global.newYearSeen = nil
	combat = true
	W:Refresh()
	check(not sky.shown, "never in combat")
	combat = false
	W:Refresh()
	check(sky.shown and #show.Events > 60, "a late show within ten minutes")
	P:OnCombatStart()
	check(not sky.shown and #show.Events == 0 and living(show.Sparks) == 0, "combat ends it at once")
	today.min = 25
	ns.db.global.newYearSeen = nil
	W:Refresh()
	check(not sky.shown, "not at twenty-five past")
	P:SetMode("off")
	today.min = 1
	W:Refresh()
	check(not sky.shown and ns.db.global.newYearSeen == nil, "no snow, no fireworks")
	P:SetMode("breaks")
	P:OnCombatStart()
	-- Confetti lies on the ground and the cursor scatters it.
	ns.db.global.newYearSeen = 2027
	today.hour = 15
	show:Open()
	cursorX, cursorY = 200, 700
	show:Pop(700, 100, 20, 100)
	run(6)
	local lying
	for _, scrap in ipairs(show.Confetti) do if (scrap.Resting and scrap.Life > 0) then lying = scrap end end
	check(lying and lying.Y < 60, "confetti lies down")
	cursorX, cursorY = lying.X-60, lying.Y
	run(1/60)
	cursorX = lying.X
	run(1/60)
	check(not lying.Resting and lying.SpeedY > 0, "a sweep scatters it")
	run(40)
	-- The snowman's hat.
	afk = true
	clock = 5000
	W:Refresh()
	local snow = P.screen
	clock = 5060
	W:Refresh()
	check(snow.Party and living(show.Rockets) == 1, "a rocket now and then while it snows")
	local snowSky = snow.Frame
	local function snowRun(seconds) for _ = 1, seconds*60 do snowSky.scripts.OnUpdate(snowSky, 1/60) end end
	cursorX, cursorY = 1300, 740
	snowRun(1)
	for index, radius in ipairs({ 32, 24, 17 }) do
		local ball = snow.Balls[index]
		ball.Area, ball.X, ball.SpeedX, ball.SpeedY, ball.Angle, ball.Free = math.pi*radius^2, 700, 0, 0, 0, 0
		ball.Y = index == 1 and 32 or snow.Balls[index-1].Y + (index == 2 and 62 or 48)
		snowRun(1.2)
	end
	check(snow.Man and snow.Wear.Hat.path:match("snowman%-partyhat%.tga$") and snow.Wear.Hat.shown and not snow.Wear.Band.shown, "the snowman is dressed for the party")
	local missile = snow.Balls[4]
	missile.Area, missile.X, missile.Y, missile.SpeedX, missile.SpeedY, missile.Angle, missile.Thrown = 450, 600, snow.Balls[2].Y+15, 900, 100, 0, true
	local scraps = living(show.Confetti)
	snowRun(.4)
	check(not snow.Man and living(show.Confetti) >= scraps+40 and show.Frame.shown, "and his hat goes off when he is hit")
	P:OnCombatStart()
	today.year, today.month, today.day, today.hour, today.min = 2026, 12, 20, 12, 0
	W:Refresh()
	check(not P:IsNewYear() and not snow.Party, "no party on other days")
	SlashCmdList.AZERITEUINEWYEAR()
	check(show.Frame.shown and show.Showing, "the preview works on any day")
	SlashCmdList.AZERITEUINEWYEAR()
	check(not show.Frame.shown, "and stops again")
	-- /azseason: snow on demand, a ready snowman, and a test midnight that
	-- leaves the real one alone.
	afk = false
	P.forced = true
	W:Refresh()
	check(snow.Frame.shown and not snow.Melting, "snow without an occasion")
	check(snow:Build(), "a snowman is built")
	snowRun(.6)
	check(snow.Man == snow.Balls[3] and snow.Wear.Face.shown and snow.Balls[3].Y > 90, "and stands there dressed")
	P.forced = nil
	W:Refresh()
	check(snow.Melting, "and the snow stops again")
	local isTest, getDate, getLocal = ns.API.IsTestDate, ns.API.GetCalendarDate, ns.API.GetLocalDate
	ns.API.GetLocalDate = function() return { year = 2031, month = 1, day = 1, hour = 0, min = 1, sec = 0 } end
	ns.API.IsTestDate = function() return true end
	ns.API.GetCalendarDate = function(withTime) if (withTime) then return 2031, 1, 1, 0, 1 end; return 2031, 1, 1 end
	P:ForgetMidnight()
	W:Refresh()
	check(show.Showing and P.testSeen == 2031 and ns.db.global.newYearSeen == 2027, "a test midnight does not use up the real one")
	P:OnCombatStart()
	W:Refresh()
	check(not show.Showing, "and runs once per test")
	P:ForgetMidnight()
	ns.API.IsTestDate, ns.API.GetCalendarDate, ns.API.GetLocalDate = isTest, getDate, getLocal
	today.year, today.month, today.day = unpack(kept)
	today.hour, today.min, today.sec = nil, nil, nil
	GameMenuFrame.shown = true
	W:Refresh()
end

-- Every other season on the same engine: date, art on disk, play, figure, change.
do
	local real = ns.API.GetCalendarDate
	local year, month, day
	ns.API.GetCalendarDate = function(withTime) if (withTime) then return year, month, day, 12, 0 end; return year, month, day end
	local function on(y, m, d) year, month, day = y, m, d; local season = P:FindSeason(); return season and season.Key or "none" end
	local function fake(name, first, last)
		ns[name] = { IsEnabled = function() return true end, IsHidden = function(self) return self.hidden end, Refresh = function() end,
			GetSeasonYear = function() local at = month*100+day; if (at >= first and at <= last) then return year end end }
	end
	fake("Halloween", 1018, 1101)
	fake("LunarFestival", 205, 219)
	for text, key in pairs({ ["2027-1-20"] = "none", ["2027-2-6"] = "lunar", ["2027-2-14"] = "love", ["2027-2-17"] = "lunar", ["2027-2-21"] = "love",
		["2027-2-23"] = "none", ["2027-3-28"] = "none", ["2027-3-29"] = "noblegarden", ["2027-4-5"] = "noblegarden", ["2027-4-6"] = "none",
		["2028-4-17"] = "noblegarden", ["2030-4-22"] = "noblegarden", ["2027-5-2"] = "none", ["2027-5-3"] = "children", ["2027-5-10"] = "children",
		["2027-5-11"] = "none", ["2028-5-1"] = "children", ["2027-6-21"] = "midsummer", ["2027-7-5"] = "midsummer", ["2027-7-6"] = "none",
		["2027-9-11"] = "harvest", ["2027-9-19"] = "pirates", ["2027-9-20"] = "brewfest", ["2027-10-6"] = "brewfest", ["2027-10-7"] = "none",
		["2027-10-31"] = "halloween", ["2027-11-1"] = "halloween", ["2027-11-2"] = "dead", ["2027-11-4"] = "none", ["2027-11-20"] = "none",
		["2027-11-21"] = "pilgrim", ["2027-11-28"] = "pilgrim", ["2027-11-29"] = "none", ["2028-11-19"] = "pilgrim", ["2027-12-16"] = "winter" }) do
		local y, m, d = text:match("(%d+)-(%d+)-(%d+)")
		check(on(tonumber(y), tonumber(m), tonumber(d)) == key, "season on " .. text .. ": " .. on(tonumber(y), tonumber(m), tonumber(d)))
	end
	local function onDisk(name)
		local file = io.open(root .. "/Assets/" .. (name:find("\\", 1, true) and name:gsub("\\", "/") or "WinterVeil/" .. name) .. ".tga", "rb")
		if (not file) then return false end
		local head = file:read(18)
		file:close()
		-- Uncompressed, 32 bit, from the bottom up, sides a power of two.
		local width, height = head:byte(13)+head:byte(14)*256, head:byte(15)+head:byte(16)*256
		return head:byte(3) == 2 and head:byte(17) == 32 and head:byte(18) == 8 and (width == 64 or width == 128 or name:find("^flake")) and width >= height
	end
	afk, GameMenuFrame.shown = true, true
	local seen, scenes = {}, {}
	for _, at in ipairs({ { 2027,2,14 }, { 2027,2,6 }, { 2027,3,31 }, { 2027,5,5 }, { 2027,6,24 }, { 2027,9,14 }, { 2027,9,19 }, { 2027,9,25 }, { 2027,10,25 },
		{ 2027,11,2 }, { 2027,11,25 }, { 2027,12,20 } }) do
		local key = on(unpack(at))
		local season = P:FindSeason()
		local look = season.Look
		seen[key] = true
		for _, part in ipairs({ "Near", "Far", "Bank", "Ball", "Shade", "Piece", "Dust" }) do
			check(not look[part] or onDisk(look[part]), key .. ": " .. part .. " is a proper file")
		end
		for part, file in pairs(look.Figure or {}) do check(onDisk(file), key .. ": " .. part .. " is a proper file") end
		local before = P.screen
		P:Refresh()
		local scene = P.screen
		scenes[key] = scene
		check(scene and scene ~= before and scene.Frame.shown and (not before or not before.Frame.shown), key .. ": its own scene takes over")
		check(scene.Ground.Quads[1].path:find(look.Bank, 1, true) and scene.Balls[1].Body.path:find(look.Ball, 1, true), key .. ": in its own material")
		check(P:GetMenu(kitPanel.frame).Frame.shown and P:GetMenu(GameMenuFrame).Frame.shown and P.button.Flake.path:find(look.Near, 1, true), key .. ": menus and switch follow")
		local tick = scene.Frame.scripts.OnUpdate
		cursorX, cursorY = 1300, 740
		for _ = 1, 60*40 do tick(scene.Frame, 1/60) end
		local settled, visible = 0, 0
		for node = 0, 72 do settled = settled + scene.Ground.Depth[node] end
		for _, flake in ipairs(scene.Flakes) do if (flake.Texture.alpha > 0) then visible = visible+1 end end
		check(settled > 150 and visible > 15, key .. ": it falls and settles")
		-- One flake over a second: snow comes down, sparks go up.
		local flake
		for _, entry in ipairs(scene.Flakes) do if (entry.ScreenY and entry.ScreenY > 200 and entry.ScreenY < 600) then flake = entry break end end
		local from = flake.ScreenY
		for _ = 1, 30 do tick(scene.Frame, 1/60) end
		check((flake.ScreenY > from) == (look.Rises == true), key .. ": in the right direction")
		-- Only snow is stacked into somebody; the games are in season_games_harness.lua.
		check((look.Figure ~= nil) == (key == "winter") and type(look.Hint) == "string", key .. ": a snowman or a game, and what to do")
		check(scene:Build(), key .. ": three balls")
		if (look.Figure) then
		scene.Balls[1].Angle = 2
		for _ = 1, 90 do tick(scene.Frame, 1/60) end
		check(scene.Man and scene.Wear.Face.shown and scene.Wear.Hat.shown and math.abs(math.sin(scene.Balls[1].Angle/2)) < .05, key .. ": dressed and upright")
		check(scene.Wear.LeftArm.shown == (look.Figure.Arm ~= nil) and scene.Wear.Band.shown == (look.Figure.Band ~= nil)
			and scene.Wear.Buttons.shown == (look.Figure.Buttons ~= nil), key .. ": only the clothes it has")
		local missile = scene.Balls[4]
		missile.Area, missile.X, missile.Y, missile.SpeedX, missile.SpeedY, missile.Angle, missile.Thrown = 450, 560, scene.Balls[2].Y+10, 950, 60, 0, true
		for _ = 1, 40 do tick(scene.Frame, 1/60) end
		check(not scene.Man and missile.Area == 0, key .. ": and knocked over")
		end
		for _ = 1, 60*4 do tick(scene.Frame, 1/60) end
	end
	local kinds = 0
	for _ in pairs(seen) do kinds = kinds+1 end
	check(kinds == 12, "all twelve seasons: " .. kinds)
	-- Rockets belong to the Lunar Festival, and a season seen before is kept.
	on(2027, 2, 6)
	P:Refresh()
	check(P.screen == scenes.lunar, "a season that returns gets its scene back")
	P.nextRocket = nil
	clock = clock+100
	P:Refresh()
	clock = clock+100
	P:Refresh()
	check(P.fireworks.Frame.shown, "the Lunar Festival has rockets")
	P.fireworks:Clear()
	-- The module's own hide switch counts here too.
	ns.LunarFestival.hidden = true
	P:Refresh()
	check(not P.screen.Frame.shown and not P:GetMenu(kitPanel.frame).Frame.shown, "hidden decorations take the toy along")
	on(2027, 1, 20)
	P:Refresh()
	check(not P.season and not P.screen and not P.button.shown and not scenes.lunar.Frame.shown, "between seasons there is nothing")
	local count = created
	P:Refresh()
	P:UpdateScreen()
	check(created == count, "and nothing is made")
	ns.Halloween, ns.LunarFestival, ns.API.GetCalendarDate = nil, nil, real
	P:Refresh()
end

-- Still: the decorations stay, the motion goes.
check(W:SetStill(true) and W:IsStill(), "still choice stored")
check(sigil.shown and not sigil.groups[1].playing and sigil.alpha == .29, "still sigil keeps its mid-pulse glow")
check(main.Power.WinterVeil.shown and not globe.Frame.shown and not crystalTwinkle.Bulbs[1].Texture.shown
	and not crystalTwinkle.Bulbs[1].Group.playing, "still mode keeps the lights, drops snow and blinking")
check(not W.minimapOverlay.shown and not fx.FlurryTimer and not fx.VisitTimer and not fx.Passage.scripts.OnUpdate,
	"still mode keeps the minimap calm")
check(panel.shown and not lantern.groups[1].playing, "still mode keeps the holly and a hanging lantern")
check(frost.shown and headerLantern.shown and leftHolly.shown and rightHolly.shown
	and bank.shown and bank.alpha > .5 and snow.alpha == 0 and not overlay.scripts.OnUpdate
	and not headerLantern.groups[1].playing, "still mode keeps the banks and header decorations and stops motion")
local stillToggle
LibStub = function() return { GetLocale = function() return setmetatable({}, { __index = function(_, k) return k end }) end } end
ns.ThemeEffects = { GetTheme = function() return "azerite" end }
load("Options/OptionsPages/Themes.lua")
stillToggle = page.args.winterVeilStill
check(stillToggle and not stillToggle.hidden() and stillToggle.get() and stillToggle.order == 3.7
	and not stillToggle.disabled(), "Keep still toggle during the event")
local snowToggle = page.args.seasonPlay
check(snowToggle and not snowToggle.hidden() and snowToggle.disabled() and snowToggle.get() == "breaks" and snowToggle.order == 3.45,
	"screen snow toggle waits for motion")
stillToggle.set(nil, false)
check(not snowToggle.disabled(), "screen snow toggle available with motion")
snowToggle.set(nil, "off")
check(snowToggle.get() == "off" and not P.screen.Frame.shown, "Themes toggle stops the screen snow")
snowToggle.set(nil, "breaks")
check(snowToggle.get() == "breaks" and P.screen.Frame.shown, "Themes toggle starts the screen snow")
check(not W:IsStill() and globe.Frame.shown and crystalTwinkle.Bulbs[1].Group.playing and W.minimapOverlay.shown
	and lantern.groups[1].playing and sigil.groups[1].playing, "moving again")
check(overlay.shown and overlay.scripts.OnUpdate, "turning motion back on resumes the snowfall")
main.Power.width = secret
W:Refresh()
check(not sigil.shown, "secret geometry is never sized")
main.Power.width = 196

before = created
combat = true
clock = 900
check(not W:Refresh() and W:SetHidden(true) and ns.db.char.winterVeilHiddenYear == 2026
	and main.Power.WinterVeil.shown, "combat stores the opt-out at once; the art waits for combat to end")
check(W:SetHidden(false) and ns.db.char.winterVeilHiddenYear == nil, "combat opt-out can be undone")
check(not fx:Burst() and not fx:Visit(), "combat does not start new timed decorations")
SharedTooltip_SetBackdropStyle(region())
check(created == before, "combat tooltip hook creates no regions")
today.year, today.month, today.day = 2027, 1, 3
tick()
check(main.Power.WinterVeil.shown and W.minimapOverlay.shown, "midnight changes defer during combat")
combat = false
W[W.events.PLAYER_REGEN_ENABLED](W)
check(not main.Power.WinterVeil.shown and not main.UseIce() and not W.minimapOverlay.shown
	and not globe.Frame.shown and not fx.VisitTimer, "combat exit reconciles expiry")
check(not frost.shown and not overlay.shown, "expiry clears the winter menu")
today.year, today.month, today.day = 2026, 12, 31
tick()
check(W:SetHidden(true) and ns.db.char.winterVeilHiddenYear == 2026, "per-character opt-out")
check(not sigil.shown and not globe.Frame.shown and not panel.shown and not main.UseIce(), "opt-out hides all effects")
check(not sigil.groups[1].playing and not globe.Frame.textures[1].groups[1].playing, "opt-out stops looping animations")
check(not lantern.groups[1].playing, "opt-out stops the lantern swing")
check(not P.screen.Frame.shown and not P.button.shown, "opt-out clears the screen snow and its button")
check(not frost.shown and not headerLantern.shown and not leftHolly.shown and not rightHolly.shown
	and not overlay.shown and not headerLantern.groups[1].playing,
	"opt-out clears all header decorations")
profile.useWrathCrystal = true
W:Refresh()
check(main.UseIce() and not main.Power.WinterVeil.shown, "manual ice choice survives opt-out without restoring lights")
today.year, today.month, today.day = 2027, 1, 2
tick()
check(W:IsHidden() and not W:IsVisible(), "January inherits December's opt-out")
load("Core/Seasons.lua") -- a /reload starts a fresh seasonal clock
load("Core/WinterVeil.lua")
W = ns.WinterVeil
check(W:IsHidden(), "opt-out survives a fresh module load")
W:OnEnable()
local reloaded = player("Player", true)
check(reloaded.UseIce() and not reloaded.Power.WinterVeil and not reloaded.Power.WinterVeilSigil,
	"login while opted out keeps manual ice and does not create seasonal art")
-- Check the option itself against the real Themes page and new module.
LibStub = function() return { GetLocale = function() return setmetatable({}, { __index = function(_, k) return k end }) end } end
ns.ThemeEffects = { GetTheme = function() return "legacy" end }
load("Options/OptionsPages/Themes.lua")
local toggle = page.args.winterVeil
check(toggle and not toggle.hidden() and toggle.get() and toggle.order == 3.6, "Winter Veil toggle during event on Legacy")
toggle.set(nil, false)
check(not toggle.get() and W:IsVisible() and reloaded.Power.WinterVeil.shown
	and reloaded.ManaOrb.WinterVeil.shown, "Themes toggle restores art for a player who logged in opted out")
toggle.set(nil, true)
today.month, today.day = 12, 16
check(not W:IsHidden() and W:IsVisible(), "next Winter Veil restores decoration automatically")
today.month, today.day = 11, 1
check(toggle.hidden(), "toggle hidden outside Winter Veil")
module.enabled = false
W:OnDisable()
check(cancelled and not reloaded.Power.WinterVeilSigil.shown and not W.minimapEffects.VisitTimer, "module disable cancels all timers and hides effects")
local coreXML, localeXML = read("Core/Core.xml"), read("Locale/Locale.xml")
check(coreXML:find('SeasonPlay.lua"/>\n\t<Script file="SeasonFireworks.lua"/>', 1, true) and coreXML:find('Halloween.lua"/>\n\t<Script file="WinterVeilEffects.lua"/>\n\t<Script file="WinterVeil.lua"/>', 1, true), "load after Halloween")
check(localeXML:find('<Script file="WinterVeil.lua"/>', 1, true) and localeXML:find('<Script file="Seasons.lua"/>', 1, true), "locale is loaded")
check(loadfile(root .. "/Components/UnitFrames/Units/Player.lua"), "Player.lua compiles")
local label = "Hide Winter Veil decorations"
for _, language in ipairs({ "enUS", "enGB", "deDE", "esES", "frFR", "itIT", "koKR", "ptBR", "ruRU", "zhCN", "zhTW" }) do
	LibStub = nil
	assert(loadfile(root .. "/Libs/LibStub/LibStub.lua"))()
	GetLocale = function() return language end
	geterrorhandler = function() return function(message) error(message) end end
	assert(loadfile(root .. "/Libs/AceLocale-3.0/AceLocale-3.0.lua"))()
	load("Locale/WinterVeil.lua")
	load("Locale/Seasons.lua")
	local strings = LibStub("AceLocale-3.0"):GetLocale("AzeriteUI5_JuNNeZ_Edition")
	local desc = strings["Hide the seasonal decorations for this character until next Winter Veil. Available only during the event."]
	local snowName = strings["Seasonal play"]
	local snowDesc = strings["Something of the season falls and settles on your interface, in the AzeriteUI window and in the game menu. Sweep it off with the cursor, or hold the left mouse button on it to pack a ball. Throw it, or set three on top of each other."]
	check(type(snowName) == "string" and type(snowDesc) == "string" and #snowDesc > 0, "screen snow strings: " .. language)
	if (language ~= "enUS" and language ~= "enGB") then check(snowName ~= "Seasonal play", "localized snow label: " .. language) end
	check(type(desc) == "string" and #desc > 0 and #strings[label] > 0, "locale descriptions: " .. language)
	if (language ~= "enUS" and language ~= "enGB") then check(strings[label] ~= label, "localized label: " .. language) end
end

print("Winter Veil: " .. checks .. " checks passed")


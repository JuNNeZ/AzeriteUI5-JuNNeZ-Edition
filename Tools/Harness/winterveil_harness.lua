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
date = function(format) assert(format == "*t"); return today end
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
SharedTooltip_SetBackdropStyle = function() end
hooksecurefunc = function(object, method, fn)
	if (type(object) == "string") then object, method, fn = _G, object, method end
	local original = object[method]
	object[method] = function(...) original(...); fn(...) end
end
CreateFrame = function(kind, name, parent)
	writable(); assert(kind == "Frame" and name == nil)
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
function minimap:IsEnabled() return self.enabled end
local ns = { Prefix = "AzeriteUI", db = { char = {} }, oUF = {} }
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
function ns.oUF:RegisterInitCallback(fn) callback = fn end
local options = { AddGroup = function(_, name, generate) assert(name == "Themes"); page = generate() end }
function ns:GetModule(name)
	if (name == "Minimap") then return minimap end
	if (name == "Options") then return options end
end
function ns:NewModule(name)
	assert(name == "WinterVeil")
	module = { enabled = true, events = {} }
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
load("Core/WinterVeilEffects.lua")
load("Core/WinterVeil.lua")
local W = ns.WinterVeil
W:OnEnable()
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
local bank, snow = overlay.textures[1], overlay.textures[13]
check(overlay.allPoints == kitPanel.frame and overlay.mouse == false and overlay.clipsChildren,
	"snow fills the options window in a passive clipped overlay")
check(#overlay.textures == 48, "snow uses twelve banks and 36 flakes")
local initialBankHeight = bank.height
local previous, wraps, descending = {}, 0, true
local update = assert(overlay.scripts.OnUpdate)
for _ = 1, 1500 do
	update(overlay, .05)
	for index = 13, #overlay.textures do
		local flake = overlay.textures[index]
		if (flake.point) then
			local old, y = previous[index], flake.point[5]
			if (old and y > old.Y) then
				wraps = wraps + 1
				descending = descending and old.Alpha == 0 and flake.alpha == 0
			end
			previous[index] = { Y = y, Alpha = flake.alpha }
		end
	end
end
check(descending and wraps >= 108 and #snow.groups == 0,
	"every upward reposition across many falls is transparent at both ends")
check(bank.point[1] == "BOTTOM" and bank.alpha == .85 and bank.height > initialBankHeight and bank.height <= 10,
	"snow collects in a bank with capped height and opacity")
local beforeResize = snow.point[5]
kitPanel.frame:SetSize(1080, 710)
kitPanel.frame.scripts.OnSizeChanged(kitPanel.frame)
update(overlay, .05)
check(snow.point[5] <= beforeResize and bank.point[4] == 1080/24 and overlay.scripts.OnUpdate == update,
	"resizing moves the banks without rewinding the falling snow")
combat = true
update(overlay, .05)
combat = false
-- In the client the child frames receive visibility scripts with the parent.
overlay.scripts.OnHide(overlay)
header:SetShown(false)
check(not overlay.scripts.OnUpdate and not headerLantern.groups[1].playing, "closing options stops snow and sway")
kitPanel:Open()
check(overlay.scripts.OnUpdate == update and headerLantern.groups[1].playing and #overlay.textures == 48,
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
-- Still: the decorations stay, the motion goes.
check(W:SetStill(true) and W:IsStill(), "still choice stored")
check(sigil.shown and not sigil.groups[1].playing and sigil.alpha == .29, "still sigil keeps its mid-pulse glow")
check(main.Power.WinterVeil.shown and not globe.Frame.shown and not crystalTwinkle.Bulbs[1].Texture.shown
	and not crystalTwinkle.Bulbs[1].Group.playing, "still mode keeps the lights, drops snow and blinking")
check(not W.minimapOverlay.shown and not fx.FlurryTimer and not fx.VisitTimer and not fx.Passage.scripts.OnUpdate,
	"still mode keeps the minimap calm")
check(panel.shown and not lantern.groups[1].playing, "still mode keeps the holly and a hanging lantern")
check(frost.shown and headerLantern.shown and leftHolly.shown and rightHolly.shown
	and bank.shown and bank.alpha == .85 and not snow.shown and not overlay.scripts.OnUpdate
	and not headerLantern.groups[1].playing, "still mode keeps the banks and header decorations and stops motion")
local stillToggle
LibStub = function() return { GetLocale = function() return setmetatable({}, { __index = function(_, k) return k end }) end } end
ns.ThemeEffects = { GetTheme = function() return "azerite" end }
load("Options/OptionsPages/Themes.lua")
stillToggle = page.args.winterVeilStill
check(stillToggle and not stillToggle.hidden() and stillToggle.get() and stillToggle.order == 3.7
	and not stillToggle.disabled(), "Keep still toggle during the event")
stillToggle.set(nil, false)
check(not W:IsStill() and globe.Frame.shown and crystalTwinkle.Bulbs[1].Group.playing and W.minimapOverlay.shown
	and lantern.groups[1].playing and sigil.groups[1].playing, "moving again")
check(snow.shown and overlay.scripts.OnUpdate, "turning motion back on resumes the snowfall")
main.Power.width = secret
W:Refresh()
check(not sigil.shown, "secret geometry is never sized")
main.Power.width = 196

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
check(not frost.shown and not overlay.shown and not overlay.scripts.OnUpdate, "expiry clears the winter menu")
today.year, today.month, today.day = 2026, 12, 31
tick()
check(W:SetHidden(true) and ns.db.char.winterVeilHiddenYear == 2026, "per-character opt-out")
check(not sigil.shown and not globe.Frame.shown and not panel.shown and not main.UseIce(), "opt-out hides all effects")
check(not sigil.groups[1].playing and not globe.Frame.textures[1].groups[1].playing, "opt-out stops looping animations")
check(not lantern.groups[1].playing, "opt-out stops the lantern swing")
check(not frost.shown and not headerLantern.shown and not leftHolly.shown and not rightHolly.shown
	and not snow.shown and not overlay.scripts.OnUpdate and not headerLantern.groups[1].playing,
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
check(coreXML:find('Halloween.lua"/>\n\t<Script file="WinterVeilEffects.lua"/>\n\t<Script file="WinterVeil.lua"/>', 1, true), "load after Halloween")
check(localeXML:find('<Script file="WinterVeil.lua"/>', 1, true), "locale is loaded")
check(loadfile(root .. "/Components/UnitFrames/Units/Player.lua"), "Player.lua compiles")
local label = "Hide Winter Veil decorations"
for _, language in ipairs({ "enUS", "enGB", "deDE", "esES", "frFR", "itIT", "koKR", "ptBR", "ruRU", "zhCN", "zhTW" }) do
	LibStub = nil
	assert(loadfile(root .. "/Libs/LibStub/LibStub.lua"))()
	GetLocale = function() return language end
	geterrorhandler = function() return function(message) error(message) end end
	assert(loadfile(root .. "/Libs/AceLocale-3.0/AceLocale-3.0.lua"))()
	load("Locale/WinterVeil.lua")
	local strings = LibStub("AceLocale-3.0"):GetLocale("AzeriteUI5_JuNNeZ_Edition")
	local desc = strings["Hide the seasonal decorations for this character until next Winter Veil. Available only during the event."]
	check(type(desc) == "string" and #desc > 0 and #strings[label] > 0, "locale descriptions: " .. language)
	if (language ~= "enUS" and language ~= "enGB") then check(strings[label] ~= label, "localized label: " .. language) end
end

print("Winter Veil: " .. checks .. " checks passed")


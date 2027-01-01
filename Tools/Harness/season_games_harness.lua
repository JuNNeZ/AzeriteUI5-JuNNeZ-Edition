-- Plays every holiday game (Core/SeasonStage.lua, Core/SeasonGames/) on the real engine
-- with a scripted cursor. Run with Lua 5.1 or
-- Tools/Run-Elune.ps1 -Script Tools/Harness/season_games_harness.lua .
-- A second argument names a file that gets the drawn textures at a few moments.
local root, dump = arg[1] or ".", arg[2] and assert(io.open(arg[2], "w"))
local checks, combat, clock = 0, false, 0
local function check(value, label) checks = checks+1; assert(value, label) end
local WIDTH, HEIGHT = 1365, 768
local today = { year = 2027, month = 2, day = 14 }
time, unpack = os.time, unpack or table.unpack
date = function(format, at) return at and os.date(format, at) or format == "*t" and today or os.date(format) end
GetTime = function() return clock end
InCombatLockdown = function() return combat end
UnitIsAFK = function() return true end
UnitFactionGroup = function() return "Horde" end
hooksecurefunc = function(object, method, fn) local old = object[method]; object[method] = function(...) old(...); fn(...) end end
local cursorX, cursorY, down = 700, 740, false
GetCursorPosition = function() return cursorX, cursorY end
IsMouseButtonDown = function() return down end
C_Timer = { NewTimer = function() return { Cancel = function() end } end, NewTicker = function() return { Cancel = function() end } end }
SlashCmdList, GameTooltip = {}, {}
local seed = 20261223
math.random = function(low, high)
	seed = (seed*16807) % 2147483647
	local value = seed/2147483647
	if (low) then return high and low+math.floor(value*(high-low+1)) or 1+math.floor(value*low) end
	return value
end

local made = 0
local function region(parent, width, height)
	local r = { parent = parent, shown = true, scripts = {}, children = {}, textures = {}, width = width or 10, height = height or 10, level = 1, alpha = 1 }
	local function live(value, name) assert(not combat, name .. " in combat"); assert(value == value and value ~= math.huge and value ~= -math.huge, name .. " is not a number") end
	for _, name in ipairs({ "EnableMouse", "SetFrameStrata", "SetClipsChildren", "SetSnapToPixelGrid", "SetTexelSnappingBias", "SetFontObject", "SetTextColor", "SetText", "SetScript2" }) do r[name] = function() end end
	function r:SetScript(event, fn) self.scripts[event] = fn end
	function r:HookScript(event, fn) self.scripts[event] = fn end
	function r:SetAllPoints(target) self.all = target end
	function r:SetFrameLevel(level) self.level = level end
	function r:GetFrameLevel() return self.level end
	function r:GetParent() return self.parent end
	function r:SetShown(value) assert(not combat, "SetShown in combat"); value = value and true or false; local changed = self.shown ~= value; self.shown = value; local fn = changed and self.scripts[value and "OnShow" or "OnHide"]; if fn then fn(self) end end
	function r:Show() self:SetShown(true) end
	function r:Hide() self:SetShown(false) end
	function r:IsShown() return self.shown end
	function r:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
	function r:GetWidth() return self.width end
	function r:GetHeight() return self.height end
	function r:GetLeft() return 0 end
	function r:GetBottom() return 0 end
	function r:GetCenter() return (self.center or { WIDTH/2, HEIGHT/2 })[1], (self.center or { WIDTH/2, HEIGHT/2 })[2] end
	function r:GetRect() local x, y = self:GetCenter(); return x-self.width/2, y-self.height/2, self.width, self.height end
	function r:GetEffectiveScale() return 1 end
	function r:GetEffectiveAlpha() return 1 end
	function r:GetRegions() return unpack(self.textures) end
	function r:GetChildren() return unpack(self.children) end
	function r:GetObjectType() return "Texture" end
	function r:SetSize(w, h) live(w, "width"); live(h, "height"); assert(w >= 0 and h >= 0); self.width, self.height = w, h end
	function r:ClearAllPoints() self.point = nil end
	function r:SetPoint(...) local p = { ... }; if (type(p[4]) == "number") then live(p[4], "x"); live(p[5], "y") end; self.point = p end
	function r:SetAlpha(value) live(value, "alpha"); assert(value >= 0 and value <= 1.0001, "alpha"); self.alpha = value end
	function r:GetAlpha() return self.alpha end
	function r:SetRotation(angle) live(angle, "rotation"); self.rotation = angle end
	function r:SetTexCoord(...) self.coords = { ... } end
	function r:GetTexCoord() return 0, 0, 0, 1, 1, 0, 1, 1 end
	function r:SetTexture(path) self.path = path; self.solid = nil end
	function r:GetTexture() return self.path end
	function r:GetTextureFilePath() return self.path end
	function r:SetColorTexture(...) self.solid, self.path = { ... }, nil end
	function r:SetVertexColor(...) self.color = { ... } end
	function r:SetBlendMode(mode) self.blend = mode end
	function r:SetDrawLayer(layer, sub) assert(sub >= -8 and sub <= 7, "sublevel " .. sub); self.sub = sub end
	function r:SetVertexOffset(index, x, y) live(x, "corner"); live(y, "corner"); self.corners = self.corners or {}; self.corners[index] = { x, y } end
	function r:CreateTexture(_, layer, _, sub) made = made+1; local t = region(self); t.layer, t.sub = layer, sub or 0; self.textures[#self.textures+1] = t; return t end
	function r:CreateFontString() return region(self) end
	return r
end
UIParent = region(nil, WIDTH, HEIGHT)
CreateFrame = function(_, _, parent) assert(not combat, "CreateFrame in combat"); local f = region(parent); parent.children[#parent.children+1] = f; return f end

local minimap = { frame = region(UIParent, 196, 196), IsEnabled = function() return true end }
minimap.frame.center = { 1240, 655 } -- its upper rim is just out of reach
local function button(x)
	local b = region(UIParent, 56, 56); b.center = { x, 44 }; b.OverlayFrame = region(b); return b
end
local bars = { bars = { { config = { enabled = true, numbuttons = 7 }, buttons = {} } }, IsEnabled = function() return true end, GetButtonShape = function() return "circle" end }
for index = 1, 7 do bars.bars[1].buttons[index] = button(60+index*62) end
local modules, initialised = {}, nil
local ns = { Prefix = "AzeriteUI", db = { char = {}, global = { seasonPlay = "always" } },
	oUF = { RegisterInitCallback = function(_, fn) initialised = fn end } }
function ns:NewModule(name)
	local m = { events = {}, IsEnabled = function() return true end, RegisterEvent = function() end, RegisterChatCommand = function() end }
	modules[name] = m; return m
end
function ns:GetModule(name) return name == "Minimap" and minimap or name == "ActionBars" and bars or modules[name] end
LibStub = function() return { GetLocale = function() return setmetatable({}, { __index = function(_, key) assert(type(key) == "string"); return key end }) end } end
local function load(file) return assert(loadfile(root .. "/" .. file))("AzeriteUI5_JuNNeZ_Edition", ns) end
load("Core/API/Time.lua")
ns.API.GetFont = function() return {} end
local function sources()
	local list, handle = {}, assert(io.open(root .. "/Core/Core.xml"))
	for file in handle:read("*a"):gmatch('file="(Season[^"]+)"') do list[#list+1] = file:gsub("\\", "/") end
	handle:close()
	return list
end
local module = { IsEnabled = function() return true end, IsHidden = function() return false end, GetSeasonYear = function(self)
	local _, month, day = ns.API.GetCalendarDate()
	return self.When(month*100+day) and 2027 or nil
end, Refresh = function() end }
local function with(when) return setmetatable({ When = when }, { __index = module }) end
ns.WinterVeil = with(function(d) return d >= 1216 or d <= 102 end)
ns.LunarFestival = with(function(d) return d >= 206 and d <= 220 end)
ns.Halloween = with(function(d) return d >= 1018 and d <= 1031 end)
for _, file in ipairs(sources()) do load("Core/" .. file) end
local P = ns.SeasonPlay

-- A player frame whose health bar is a flat box, as in the Legacy HUD.
local frame = region(UIParent, 420, 90)
frame.style = "AzeriteUIPlayer"
frame.Health, frame.LegacyBorder = region(frame, 390, 40), region(frame, 398, 48)
frame.Health.center, frame.LegacyBorder.center, frame.center = { 330, 150 }, { 330, 150 }, { 330, 150 }
initialised(frame)

-- Playing
local scene, stage, S
local function draw(name)
	if (not dump) then return end
	dump:write("F ", name, "\n")
	for _, home in ipairs({ scene.Frame, scene.Air }) do
		local list = {}
		for index, t in ipairs(home.textures) do
			if (t.shown and t.alpha > .01 and t.point and type(t.point[4]) == "number" and (t.path or t.solid)) then list[#list+1] = { t, index } end
		end
		local rank = { BACKGROUND = 0, BORDER = 1, ARTWORK = 2, OVERLAY = 3 }
		table.sort(list, function(a, b)
			local x, y = rank[a[1].layer]*20+a[1].sub, rank[b[1].layer]*20+b[1].sub
			if (x ~= y) then return x < y end
			return a[2] < b[2]
		end)
		for _, entry in ipairs(list) do
			local t = entry[1]
			local x, y = t.point[4], t.point[5]
			if (t.point[3] == "TOPLEFT") then y = HEIGHT+y end
			local c = t.solid or t.color or { 1, 1, 1 }
			if (t.layer ~= "BORDER") then
				dump:write(string.format("%s %.1f %.1f %.1f %.1f %.3f %.3f %.3f %.3f %.3f %d %d %.1f\n", t.solid and "-" or t.path:match("Assets\\(.+)%.tga"):gsub("\\", "/"),
					x, y, t.width, t.height, t.alpha*home.alpha, t.rotation or 0, c[1], c[2], c[3], t.blend == "ADD" and 1 or 0, t.coords and t.coords[1] or 0, t.corners and t.corners[1] and t.corners[1][1] or 0))
			end
		end
	end
end
local function step(seconds, each)
	for _ = 1, math.max(1, math.floor(seconds*60+.5)) do
		clock = clock+1/60
		if (each) then each() end
		local update = scene.Frame.scripts.OnUpdate
		if (update and scene.Frame.shown) then update(scene.Frame, 1/60) end
	end
	S = stage.State
end
local function things(mark)
	local list = {}
	for _, thing in ipairs(stage.Things) do if (not thing.Gone and (thing[mark] or thing.Art == mark)) then list[#list+1] = thing end end
	return list
end
-- Presses only where the hand is: nothing else may take a click.
local function press(x, y)
	cursorX, cursorY = x, y
	step(1/30)
	check(scene.Hand.shown, stage.Key .. ": a hand over what can be taken")
	down = true
	scene.Hand.scripts.OnMouseDown(scene.Hand, "LeftButton")
end
local function release() down = false; scene.Hand.scripts.OnMouseUp(scene.Hand); step(1/60) end
local function tap(thing) press(thing.X, thing.Y); release() end
local function move(x, y, seconds)
	local fromX, fromY, passed = cursorX, cursorY, 0
	step(seconds, function() passed = math.min(1, passed+1/60/seconds); cursorX, cursorY = fromX+(x-fromX)*passed, fromY+(y-fromY)*passed end)
end
local function hurl(thing, x, y) press(thing.X, thing.Y); move(thing.X+x, thing.Y+y, .15); release() end
local function open(key, month, day)
	today = { year = 2027, month = month, day = day }
	cursorX, cursorY, down = 700, 740, false
	P:Refresh()
	check(P.season.Key == key and P.screen and P.screen.Stage, key .. ": has a game")
	scene = P.screen
	stage = scene.Stage
	check(stage.Key == key and P.hint.shown and P.hint.Left == 9, key .. ": says once what to do")
	P.hint.Left = 0
	P:Refresh()
	check(P.hint.Left == 0, key .. ": and not again")
	step(3)
end
local function close(key)
	draw(key)
	-- Left alone for minutes, everything goes on and nothing piles up.
	cursorX = 700; cursorY = 740
	local most = 0
	for _ = 1, 24 do step(5); most = math.max(most, #stage.Things) end
	check(most < 330, key .. ": " .. most .. " things at most")
	check(scene:Build(), key .. ": the big moment on demand")
	step(4); draw(key .. "-finale"); step(20)
	-- An action button always gets its click, whatever is in front of it.
	stage:Add({ Art = "love-ball", X = 122, Y = 44, Size = 60, Fixed = true, Take = "tap", OnTap = function() end, Life = 1 })
	cursorX, cursorY = 122, 44; step(.1)
	check(not scene.Hand.shown, key .. ": the action button under it stays clickable")
	cursorX, cursorY = 700, 740; step(1.2)
	-- Every painting is there, in the format the client reads.
	local seen = {}
	for _, home in ipairs({ scene.Frame, scene.Air }) do for _, t in ipairs(home.textures) do if (t.path) then seen[t.path] = true end end end
	for path in pairs(seen) do
		local file = io.open(root .. "/" .. path:match("(Assets\\.+)$"):gsub("\\", "/"), "rb")
		check(file, key .. ": " .. path)
		local head = file:read(18); file:close()
		check(head:byte(3) == 2 and head:byte(17) == 32, key .. ": format of " .. path)
	end
	-- Combat takes it away at once.
	P:OnCombatStart()
	combat = true
	check(#stage.Things == 0 and not scene.Hand.shown and not scene.Frame.shown, key .. ": gone when combat starts")
	if (scene.Frame.scripts.OnUpdate) then scene.Frame.scripts.OnUpdate(scene.Frame, 1) end
	combat = false
	-- Back again, and then the break ends: it fades within seconds and takes no clicks.
	local before = made
	P:Refresh(); step(3)
	check(#stage.Things > 0, key .. ": back after combat")
	scene:Thaw(); step(1)
	check(#stage.Things > 0 and stage.Alpha < 1, key .. ": fading")
	for _, thing in ipairs(stage.Things) do if (thing.Take and not thing.Hidden) then cursorX, cursorY = thing.X, thing.Y break end end
	step(.1)
	check(not scene.Hand.shown, key .. ": no hand while it fades")
	step(4)
	check(#stage.Things == 0, key .. ": faded")
	scene:Clear()
	check(made-before < 60, key .. ": textures are used again")
end

-- Love: twelve gifts make the bracelet; gas takes one unless it is fanned.
open("love", 2, 14)
local kept = stage:Kept()
check(#things("love-link") == 25, "love: an empty bracelet")
tap(things("OnTap")[1]); step(3)
check(kept.Charms == 1 and #things("Hung") == 1, "love: the first charm hangs")
draw("love-start")
local bad
for _ = 1, 40 do step(1); for _, letter in ipairs(things("love-letter-bad")) do bad = bad or letter.Resting and letter end; if (bad) then break end end
tap(bad)
check(#things("love-gas") == 9, "love: a green seal is gas")
cursorX, cursorY = 700, 740; step(13)
check(kept.Charms == 0 and #things("Hung") == 0, "love: gas left alone takes a charm")
kept.Charms = 1
for index = 1, 11 do
	for _ = 1, 40 do if (things("love-letter")[1] and things("love-letter")[1].Resting) then break end; step(1) end
	tap(things("love-letter")[1]); step(1.6)
end
check(kept.Charms == 12, "love: twelve"); step(5)
check(kept.Charms == 0 and kept.Round == 1 and #things("love-ball") > 15, "love: is everywhere, and a new bracelet begins")
step(12)
for _, letter in ipairs(things("love-letter-bad")) do stage:Remove(letter) end
for _ = 1, 60 do step(1); if (things("love-letter-bad")[1] and things("love-letter-bad")[1].Resting) then break end end
bad = things("love-letter-bad")[1]
hurl(bad, 200, 160); step(2)
check(bad.Gone and #things("love-gas") == 0 and kept.Charms == 0, "love: a bad letter can be thrown away unopened")
close("love")

-- Lunar: seven lights, an elder's stars, Omen, rockets.
open("lunar", 2, 10)
check(#things("Dark") == 7, "lunar: seven dark lanterns")
for _ = 1, 7 do for _, lantern in ipairs(things("Dark")) do if (not lantern.Hidden) then tap(lantern) break end end end
check(#things("Dark") == 0, "lunar: all lit"); step(3); draw("lunar-rise"); step(6)
check(#things("Star") > 20 and S.Omen and #things("Rocket") == 4, "lunar: the constellation stands and Omen wakes")
step(2); draw("lunar-omen")
local sky, omen = P:GetFireworks(), S.Omen
local function burst() sky.Frame.scripts.OnUpdate(sky.Frame, 1/60) end
for _ = 1, 40 do
	if (omen.Gone or not omen.Hits) then break end
	local best
	for _, rocket in ipairs(things("Rocket")) do if (not best or math.abs(rocket.X-omen.X) < math.abs(best.X-omen.X)) then best = rocket end end
	if (best and math.abs(best.X-omen.X) < 120) then tap(best) end
	step(1, burst)
end
check(not S.Omen and #things("lunar-coin") > 15, "lunar: three bursts drive him off and the elders pay")
step(12, burst)
check(#things("Dark") == 7 and #things("Star") == 0, "lunar: the next elder waits")
close("lunar")

-- Noblegarden
open("noblegarden", 4, 1)
check(#things("Hides") == 6 and #things("Stalk") > 46, "noblegarden: eggs behind grass")
local tuft = things("Stalk")[5]
cursorX, cursorY = tuft.X-14, tuft.Y; step(.4)
check(tuft.Lean > 6, "noblegarden: grass bends away from the hand")
kept = stage:Kept()
tap(things("Hides")[1]); step(1.2)
check(kept.Eggs == 1 and #things("InBasket") == 1, "noblegarden: a tap sends it to the basket")
draw("noblegarden-start")
local a, b = things("Hides")[1], things("Hides")[2]
for _, egg in ipairs({ a, b }) do egg.Hides, egg.Ledge = nil, nil end
a.X, a.Y, a.SpeedX, b.X, b.Y, b.SpeedX = 900, 40, 0, 960, 40, -320; a.SpeedY, b.SpeedY = 0, 0
step(.6)
check(b.Gone and not a.Gone, "noblegarden: the pushed egg cracks, the other holds")
cursorX, cursorY = 700, 740
for _ = 1, 90 do step(.5); if (things("Loot")[1]) then break end end
local duck = things("Loot")[1]
check(duck, "noblegarden: a duck found one"); draw("noblegarden-duck")
check(duck.Art == "noblegarden-duck-flight" and duck.Cell >= 0 and duck.Cell < 8,
	"noblegarden: duck flies with a real atlas frame")
local loot = duck.Loot
cursorX, cursorY = duck.X-60, duck.Y; step(1/60); move(duck.X+40, duck.Y, .08)
check(duck.Scared and loot.Take, "noblegarden: shooed, it lets go")
kept.Eggs = 9; stage.Timers.duck = clock+1e6; step(3)
tap(things("Hides")[1]); step(1.5)
check(kept.Eggs == 0 and #things("noblegarden-rabbit") == 1, "noblegarden: ten call the rabbit")
step(3); draw("noblegarden-rabbit"); close("noblegarden")

-- A turn changes the direction of the current cell, including the second row.
local atlasStage = ns.SeasonEngine.NewStage({ Air = region(UIParent) }, { Begin = function() end }, "noblegarden")
local sprite = atlasStage:Add({ Art = "noblegarden-duck-flight", Atlas = { 4, 2 }, Cell = 6, Size = 62, Angle = .1, Fixed = true })
local function paintAtlas() atlasStage:Update(1/60, WIDTH, HEIGHT, nil, nil, 0, 0) end
paintAtlas()
local texture = sprite.Texture
check(table.concat(texture.coords, ",") == "0.5,0.75,0.5,1", "duck atlas: second-row cell")
check(texture.rotation == 0 and texture.corners[1][1] ~= 0, "duck atlas: tilt keeps the cell coordinates")
atlasStage:Turn(sprite, true)
paintAtlas()
check(table.concat(texture.coords, ",") == "0.75,0.5,0.5,1", "duck atlas: mirrors only the current cell")
sprite.Cell = 1
paintAtlas()
check(table.concat(texture.coords, ",") == "0.5,0.25,0,0.5", "duck atlas: advances while mirrored")
atlasStage:Remove(sprite)
paintAtlas()
local reused = atlasStage:Add({ Art = "noblegarden-ball", Fixed = true })
check(reused.Texture == texture and table.concat(texture.coords, ",") == "0,1,0,1", "duck atlas: recycled sprite has full coordinates")
for index = 1, 4 do
	check(texture.corners[index][1] == 0 and texture.corners[index][2] == 0, "duck atlas: recycled corner reset")
end

-- Children
open("children", 5, 5)
local kite, reel = S.Kite, S.Reel
check((kite.X-reel.X)^2+(kite.Y-reel.Y)^2 <= 186^2 and #things("Star") == 5, "children: a kite on its line")
for _ = 1, 400 do
	local _, _, x, y = stage:Spot()
	check(y < HEIGHT-60 and x > 20 and x < WIDTH-20, "nothing is put against the edge of the screen")
	_, _, x, y = stage:Spot(nil, nil, 265)
	check(y < HEIGHT-265, "and there is room for the line")
end
press(reel.X, reel.Y)
kept = stage:Kept()
for _ = 1, 400 do
	local star = things("Star")[1]
	if (star) then
		local x, y = star.X-kite.X, star.Y-kite.Y
		local far = math.max(1, math.sqrt(x*x+y*y)); cursorX, cursorY = math.max(5, math.min(1360, cursorX+x/far*9)), math.max(5, math.min(760, cursorY+y/far*9))
	end
	step(1/20)
	check((kite.X-reel.X)^2+(kite.Y-reel.Y)^2 <= 186^2, "children: the line holds")
	if ((kept.Stars or 0) >= 3) then break end
end
check(kept.Stars >= 3, "children: the kite catches stars"); draw("children-fly")
release(); step(1); check(reel.Flight and not reel.Take, "children: let go, the wind has it")
step(4); check(reel.Ledge and reel.Take == true, "children: it lands somewhere else")
kept.Stars = 7
local star = things("Star")[1]; star.X, star.Y = kite.X, kite.Y; step(.2)
check(#things("children-zeppelin") == 1, "children: eight stars bring the zeppelin")
step(7); check(#things("children-balloon") > 5, "children: and balloons"); draw("children-zeppelin"); close("children")

-- Midsummer
open("midsummer", 6, 24)
check(S.Torches == 1 and S.Streak == 0, "midsummer: one torch waits")
local fire = S.Fire
cursorX, cursorY = fire.X-80, stage:Floor(fire.X)+fire.Size*.49
step(.8)
cursorX = fire.X+80
step(1/60)
check(fire.Lean > 5 and fire.Texture.corners[1][1] == fire.Lean,
	"midsummer: a fast cursor pass bends the fire even when both endpoints miss")
check(not fire.Texture.corners[2] and not fire.Texture.corners[4], "midsummer: the base stays put")
step(.9)
check(math.abs(fire.Lean) < .5, "midsummer: the flame settles after the gust")
local function follow()
	local best
	for _, torch in ipairs(things("midsummer-torch")) do
		if (not best or not torch.Flying or (best.Flying and torch.Y+torch.SpeedY*.3 < best.Y+best.SpeedY*.3)) then best = torch end
	end
	if (best) then cursorX, cursorY = best.X, best.Flying and math.max(150, math.min(320, best.Y)) or best.Y end
end
local streak, ice, most, trail = 0, false, 0, false
step(60, function()
	follow()
	streak = math.max(streak, stage.State.Streak)
	most = math.max(most, stage.State.Torches)
	if (#things("Ice") > 0) then ice = true end
	if (not trail) then
		local smoke, sparks = false, false
		for _, thing in ipairs(stage.Things) do
			if (thing.Y > 225 and thing.Update == stage.State.Drift) then
				if (thing.Art == "pirates-smoke") then smoke = true end
				if (thing.Art == "newyear-spark") then sparks = true end
			end
		end
		trail = smoke and sparks
	end
end)
check(streak >= 10 and most == 3, "midsummer: ten in a row bring the third torch, best " .. streak .. ", torches " .. most)
check(ice and S.Fire.Heat > 4, "midsummer: a warm fire draws the frost")
check(trail, "midsummer: a flying torch leaves smoke and embers")
draw("midsummer-play")
local frozen = things("Ice")[1]
if (not frozen) then step(15, follow); frozen = things("Ice")[1] end
if (frozen) then
	local torch = things("midsummer-torch")[1]
	torch.Flying, torch.Fixed, torch.X, torch.Y, torch.SpeedX, torch.SpeedY = true, nil, frozen.X, frozen.Y+60, 0, -10
	cursorX, cursorY = frozen.X, frozen.Y+50; step(.2)
	check(not frozen.Ice, "midsummer: a torch caught beside it thaws the ice")
end
cursorX, cursorY = 20, 760; step(8)
check(S.Streak == 0 and S.Torches == 1 and #things("midsummer-torch") == 1, "midsummer: dropped, one new torch")
close("midsummer")

-- Harvest
open("harvest", 9, 14)
check(S.Standing == 60, "harvest: a standing field"); step(2.6); draw("harvest-field")
local stalk = things("Stalk")[1]
cursorX, cursorY = stalk.X-200, stalk.Y; step(.1); move(stalk.X+200, stalk.Y, .2)
check(S.Standing == 60 and stalk.Swing > 5, "harvest: a quick stroke bends mature grain without cutting")
draw("harvest-sweep")
cursorX, cursorY = stalk.X-60, stalk.Y; step(.1); move(stalk.X+52, stalk.Y, .32)
check(stalk.Cut and stalk.Lands and stalk.SpeedX > 0 and #things("Chaff") > 0,
	"harvest: a slow stroke carries the cut stem and chaff along")
draw("harvest-cut")
cursorX, cursorY = stalk.X-82, stalk.Y; step(.08)
step(1.7)
check(stalk.Resting, "harvest: the cut stem settles")
cursorX, cursorY = stalk.X-65, stalk.Y; step(.1); move(stalk.X+65, stalk.Y, .15)
check(stalk.SpeedX > 25, "harvest: a quick sweep kicks a resting stem back up")
for _ = 1, 200 do
	stalk = things("Stalk")[1]
	if (not stalk) then break end
	cursorX, cursorY = stalk.X-40, stalk.Y; step(1/60); move(stalk.X+30, stalk.Y, .4)
end
step(3.5)
check(S.Standing == 0 and #things("Sheaf") == 2, "harvest: the last sheaf"); draw("harvest-sheaf")
kept = stage:Kept()
press(things("harvest-sheaf")[1].X, things("harvest-sheaf")[1].Y); step(2.2); down = false; step(6)
check(kept.Dolly == 2027 and ns.SeasonGames.IsWintering(), "harvest: the dolly goes to the minimap")
local winter = minimap.frame.children[#minimap.frame.children]
check(winter.shown and winter.level == 11, "harvest: and is there")
for _, case in ipairs({ { 2027, 12, 24, true }, { 2028, 3, 19, true }, { 2028, 3, 20, false }, { 2028, 9, 14, false }, { 2027, 9, 1, false } }) do
	today = { year = case[1], month = case[2], day = case[3] }
	P:UpdateDolly()
	check(winter.shown == case[4], "harvest: dolly on " .. case[1] .. "-" .. case[2] .. "-" .. case[3])
end
today = { year = 2027, month = 9, day = 14 }
step(8); check(S.Standing == 60, "harvest: a new field")
close("harvest")

-- Pirates
open("pirates", 9, 19)
local cannon = things("pirates-cannon")[1]
local sunk = false
for _ = 1, 60 do
	local ship = things("Ship")[1]
	if (ship and ship.Hull > 0 and ship.X > 60 and ship.X < WIDTH-60) then
		press(cannon.X, cannon.Y)
		-- Solve for the angle that carries this far at half power.
		local best, bestMiss
		for angle = 10, 170, 2 do
			for reach = 80, 260, 20 do
				local dx, dy, v = math.cos(math.rad(angle)), math.sin(math.rad(angle)), reach/260*1050
				local x, y, sx, sy = cannon.X+dx*46, cannon.Y+dy*46, dx*v, dy*v
				for t = 0, 3, .05 do
					local px, py = x+sx*t, y+sy*t-320*t*t
					local miss = math.abs(px-(ship.X+(ship.Flip and -1 or 1)*52*t))+math.abs(py-ship.Y)
					if (t > .2 and (not bestMiss or miss < bestMiss)) then best, bestMiss = { dx*reach, dy*reach }, miss end
				end
			end
		end
		cursorX, cursorY = cannon.X+best[1], cannon.Y+best[2]; step(.1)
		if (not sunk) then draw("pirates-aim") end
		release(); step(2)
		if (ship.Hull == 0) then sunk = true break end
	else step(1) end
end
check(sunk, "pirates: two hits sink a ship"); draw("pirates-sink"); step(5)
local chest = things("pirates-chest")[1]
check(chest, "pirates: a chest floats up")
local gold = 0
tap(chest); step(.3)
for _, chunk in ipairs(scene.Chunks) do if (chunk.Area > 0) then gold = gold+1 end end
check(gold > 15, "pirates: gold for every ledge"); draw("pirates-gold"); close("pirates")

-- Brewfest
open("brewfest", 9, 25)
local keg = things("brewfest-keg")[1]
local mug = S.Mug
press(keg.X, keg.Y); step(1.6); release()
check(mug.Fill > .8 and mug.Fill < 1 and mug.Take == true, "brewfest: nearly to the brim")
draw("brewfest-pour")
local function send(speed)
	press(S.Mug.X, S.Mug.Y); mug = S.Mug
	step(.1); check(math.abs(mug.X-keg.X) < 140, "brewfest: it cannot be carried")
	mug.SpeedX = speed; down = false; scene.Hand.scripts.OnMouseUp(scene.Hand); step(6)
end
check(math.abs(S.Mat.X-(135+4+382*.84)) < 6, "brewfest: the mat at the far end of the bar")
send(1000); check(mug.Gone and not mug.Served, "brewfest: too hard, it goes off the end")
kept = stage:Kept()
local function pour() press(keg.X, keg.Y); step(1.7); release() end
check(not S.Mug.Gone and S.Mug ~= mug, "brewfest: another mug"); pour()
send((S.Mat.X-S.Mug.X)*1.15); check(mug.Served and kept.Mugs == 1, "brewfest: served, " .. mug.X .. " for " .. S.Mat.X)
step(2); pour(); send((S.Mat.X-S.Mug.X)*1.15); step(1)
check(#things("brewfest-elekk") == 1 and kept.Mugs == 2, "brewfest: a faint pink elekk"); step(2); draw("brewfest-elekk")
step(2); press(keg.X, keg.Y); step(3); release()
check(S.Mug.Fill == .6, "brewfest: over the brim is on the bar"); close("brewfest")

-- Hallow's End
open("halloween", 10, 25)
step(4); draw("halloween-ride"); step(1.6)
check(#things("Burning") >= 4 and #things("halloween-bucket") == 3, "halloween: four fires, three buckets")
local before = #things("Burning"); step(14)
check(#things("Burning") > before, "halloween: they spread"); draw("halloween-fire")
for _ = 1, 60 do
	local fire = things("Burning")[1]
	if (not fire) then break end
	local bucket
	for _, thing in ipairs(things("halloween-bucket")) do if (thing.Take and thing.Resting) then bucket = thing end end
	if (bucket) then
		press(bucket.X, bucket.Y)
		move(fire.X-90, math.max(60, fire.Y+30), .3); move(fire.X, fire.Y, .12); release(); step(.4)
	else step(.5) end
end
check(#things("Burning") == 0, "halloween: all out"); step(2)
local pumpkin = things("Whole")[1]
check(pumpkin, "halloween: a pumpkin for it")
for _ = 1, 3 do step(1); tap(pumpkin) end
check(pumpkin.Gone and #things("halloween-candy") > 20, "halloween: full of sweets"); step(.4); draw("halloween-sweets")
close("halloween")

-- Day of the Dead
open("dead", 11, 2)
local function lead()
	local spirit, altar = S.Spirit, S.Altar
	cursorX, cursorY = spirit.X, spirit.Y; step(1/60)
	local far = math.sqrt((altar.X-spirit.X)^2+(altar.Y-spirit.Y)^2)
	move(altar.X, altar.Y, far/330)
	draw("dead-path")
	for _ = 1, 60 do step(.5); if (S.Spirit ~= spirit) then return true end end
end
check(lead() and S.Home == 1, "dead: the spirit follows the petals home"); step(6)
check(#things("Butterfly") == 1 and S.Spirit, "dead: it is a butterfly now, and another needs the way")
for _ = 2, 5 do check(lead(), "dead: and the next"); step(6.5) end
step(3); check(S.Home == 0 or S.Home == 5, "dead: five candles"); draw("dead-farewell"); step(12)
check(S.Home == 0 and #things("dead-butterfly") == 0, "dead: they left together")
close("dead")

-- Pilgrim
open("pilgrim", 11, 25)
check(#things("Seat") == 5, "pilgrim: five dishes"); draw("pilgrim-table")
local first, second = things("Seat")[1], things("Seat")[2]
press(first.X, first.Y); move(second.X, second.Y, .8); step(.2); release(); step(1)
check(first.Seat == 2 and second.Seat == 1 and first.Portion > 1.2 and second.Portion > 1, "pilgrim: passed on, both grow")
hurl(first, 260, 200); step(8)
check(first.Gone and #things("Seat") == 5 and S.Fights == 1, "pilgrim: thrown, it is a food fight, and the kitchen sends another")
for _ = 1, 40 do
	local seats = {}
	for _, dish in ipairs(things("Seat")) do seats[dish.Seat] = dish end
	if (#things("Bird") > 3) then break end
	for seat = 1, 4 do
		press(seats[seat].X, seats[seat].Y); move(seats[seat].X+80, seats[seat].Y, .35); step(.15); release(); step(.8)
		seats = {}
		for _, dish in ipairs(things("Seat")) do seats[dish.Seat] = dish end
	end
end
check(#things("Bird") > 1, "pilgrim: shared around, it is a feast"); draw("pilgrim-feast")
close("pilgrim")

-- Winter keeps its snowman, and no game.
today = { year = 2027, month = 12, day = 20 }
P:Refresh()
check(P.season.Key == "winter" and not P.screen.Stage, "winter: snow has its own ways")
-- A test date keeps its own score.
local real = ns.db.global.seasonKeep.love
ns.API.SetTestDate(2028, 2, 14, 12, 0, 0)
P:Refresh()
stage = P.screen.Stage
check(stage.Key == "love" and stage:Kept() ~= real and ns.db.global.seasonKeep.love == real, "a test does not use up the season")
if (dump) then dump:close() end
io.write("Season games: " .. checks .. " checks passed\n")

-- Core/LoveFestival.lua: dates on both clients, the vines, crown, petals, garlands and
-- hearts, their switches, combat, and sharing the windows with the Lunar Festival.
-- Offline only: stubs, no rendering. Run with Lua 5.1:
--   lua Tools/Harness/love_festival_harness.lua .
-- "dump" after the root prints where every picture was put, for a drawing of it.
local root, dump = arg[1] or ".", arg[2] == "dump"
local checks, combat, tick, timeNow, secret = 0, false, nil, 0, {}
local realm = { year = 2027, month = 2, monthDay = 8, hour = 9, minute = 59 }
local localDate = { year = 2027, month = 7, day = 5, hour = 10, min = 0 }
local real = date
date = function(format, at) return format == "*t" and not at and localDate or real(format, at) end
local function check(value, label) checks = checks + 1; assert(value, label) end

local frames = {}
local function region(parent, protected)
	local r = { parent = parent, protected = protected, shown = true, width = 196, height = 196, x = 20, y = 40,
		scripts = {}, textures = {}, events = {}, level = 3 }
	local function write(self)
		assert(not (combat and self.protected), "protected resource mutated in combat")
		assert(not self.blizzard, "add-on modified a Blizzard window")
	end
	local function fill(self) return self.all or self end
	function r:GetWidth() return fill(self).width end
	function r:GetHeight() return fill(self).height end
	function r:GetRect() return self.x, self.y, self.width, self.height end
	function r:GetEffectiveScale() return self.scale or 1 end
	function r:GetEffectiveAlpha() return self.effectiveAlpha or 1 end
	function r:GetFrameStrata() return "HIGH" end
	function r:GetFrameLevel() return self.level end
	function r:GetParent() return self.parent end
	function r:IsShown() return self.shown end
	function r:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
	function r:IsForbidden() return self.forbidden end
	function r:SetShown(value) write(self); self.shown = value end
	function r:Show() self:SetShown(true) end
	function r:Hide() self:SetShown(false) end
	function r:SetTexture(value) write(self); self.path = value end
	function r:SetSize(w, h) write(self); assert(w > 0 and h > 0, "a size"); self.width, self.height = w, h end
	function r:ClearAllPoints() write(self); self.point, self.all = nil, nil end
	function r:SetPoint(...) write(self); self.point = { ... } end
	function r:SetAllPoints(other) write(self); self.all = other end
	function r:SetTexCoord(...) write(self); self.coords = { ... } end
	function r:SetVertexColor(...) write(self); self.color = { ... } end
	function r:SetRotation(value) self.rotation = value end
	function r:SetAlpha(value) write(self); assert(value >= 0 and value <= 1, "an alpha"); self.alpha = value end
	function r:SetFrameLevel(value) write(self); self.level = value end
	function r:SetFrameStrata(value) write(self); self.strata = value end
	function r:EnableMouse(value) write(self); self.mouse = value end
	function r:SetScript(event, handler) write(self); self.scripts[event] = handler end
	function r:RegisterEvent(event) self.events[event] = true end
	function r:UnregisterEvent(event) self.events[event] = nil end
	function r:AddMaskTexture(mask) self.mask = mask end
	function r:CreateMaskTexture() write(self); return region(self) end
	function r:CreateTexture(_, layer, _, sublevel)
		write(self)
		local t = region(self, self.protected)
		t.layer, t.sublevel = layer, sublevel
		self.textures[#self.textures + 1] = t
		return t
	end
	return r
end

UIParent, GameTooltip, GameMenuFrame = region(), region(), region()
GameTooltip.blizzard, GameMenuFrame.blizzard = true, true
SharedTooltip_SetBackdropStyle = function() end
hooksecurefunc = function(name, hook) local old = _G[name]; _G[name] = function(...) old(...); hook(...) end end
CreateFrame = function(_, _, parent)
	assert(not combat and not (parent and parent.blizzard), "CreateFrame")
	local frame = region(parent, parent and parent.protected)
	frames[#frames + 1] = frame
	return frame
end
C_Timer = { NewTicker = function(_, callback) tick = callback; return { Cancel = function() end } end }
C_DateAndTime = { GetCurrentCalendarTime = function() return realm end }
GetTime = function() return timeNow end
InCombatLockdown = function() return combat end
issecretvalue = function(value) return value == secret end

local function read(path)
	local file = assert(io.open(root .. "/" .. path, "rb"))
	local value = file:read("*a"):gsub("\r\n", "\n")
	file:close()
	return value
end
local function size(path)
	local file = assert(io.open(root .. "/" .. path, "rb"))
	local value = file:seek("end")
	file:close()
	return value
end
local theme, options, initializers = "azerite", region(), {}
local minimap = { frame = region(), IsEnabled = function() return true end }
local ns = { Prefix = "Az", db = { char = {}, global = {} }, oUF = {}, OptionsKit = { Panel = { frame = options } } }
ns.ThemeEffects = { GetTheme = function() return theme end }
ns.GetModule = function(_, name) return name == "Minimap" and minimap or nil end
function ns.oUF:RegisterInitCallback(callback) initializers[#initializers + 1] = callback end
function ns:NewModule()
	return { enabled = true, IsEnabled = function(self) return self.enabled end, RegisterEvent = function() end }
end
for _, file in ipairs({ "Core/API/Time.lua", "Core/Seasons.lua", "Core/LoveFestival.lua" }) do
	assert(loadstring(read(file), "@" .. file))("AzeriteUI5_JuNNeZ_Edition", ns)
end
local love = ns.LoveFestival
local function at(month, day, hour, minute, year)
	realm.year, realm.month, realm.monthDay, realm.hour, realm.minute = year or 2027, month, day, hour, minute
end

-- Dates: the first and last minute on each client.
for _, client in ipairs({ { false, 8, 22, 10 }, { true, 11, 16, 6 } }) do
	local forever, first, last, hour = unpack(client)
	ns.IsForever = forever
	at(2, first, hour - 1, 59); check(not love:GetSeasonYear() and not love:HasHearts(), "before the first minute")
	at(2, first, hour, 0); check(love:GetSeasonYear() == 2027 and love:HasHearts(), "the first minute")
	at(2, last, hour - 1, 59); check(love:GetSeasonYear() == 2027, "the last minute")
	at(2, last, hour, 0); check(not love:GetSeasonYear() and not love:HasHearts(), "over")
	at(3, first + 1, 12, 0); check(not love:GetSeasonYear(), "not in March")
end
at(2, 12, 12, 0, 2029)
check(love:GetSeasonYear() == 2029, "Forever: the same days every year")
ns.IsForever = false
check(not love:GetSeasonYear(), "Retail: no roses in a year without dates")
-- /azseason love must land on a day the module knows.
local day, month, hour, _, _, year = unpack(assert(loadstring("return " .. read("Core/SeasonTest.lua"):match("\n\tlove = (%b{})")))())
at(month, day, hour, 0, year)
check(love:GetSeasonYear() == 2027, "/azseason love on Retail")
at(2, 12, 12, 0, 2029)
ns.API.IsLoveFestival = function() return true end
check(love:HasHearts(), "but the hearts, as always")
ns.API.IsLoveFestival = function() return false end
at(2, 12, secret, 0)
check(not love:GetSeasonYear(), "a secret hour falls back to the player's own clock")

-- The heart code of the two frames, as written there, over the real layouts.
local function hearts(file, indicator, config, env)
	local body = read(file):match("\n(\tself%.UpdateLoveFestival = function.-\n\tend)\n")
	check(body and read(file):find("self:UpdateLoveFestival(ns.LoveFestival and ns.LoveFestival:HasHearts())", 1, true), file .. ": hearts wired")
	local frame = {}
	assert(loadstring("local self, " .. indicator .. ", " .. config .. " = ...\n" .. body))(frame, env[1], env[2])
	return frame.UpdateLoveFestival
end
local swords, eye = region(), region()
local playerLayout = { CombatIndicatorSize = { 80, 80 }, CombatIndicatorPosition = { "BOTTOMLEFT", 40, -18 }, CombatIndicatorTexture = "swords", CombatIndicatorColor = { 1, 1, 1 },
	Seasonal = { LoveFestivalCombatIndicatorSize = { 48, 48 }, LoveFestivalCombatIndicatorPosition = { "BOTTOMLEFT", 60, 2 }, LoveFestivalCombatIndicatorTexture = "heart", LoveFestivalCombatIndicatorColor = { .5, .5, .5 } } }
local targetLayout = { TargetIndicatorSize = { 96, 48 }, TargetIndicatorPosition = { "TOPRIGHT", -75, -3 },
	TargetIndicatorPetByEnemyTexture = "blue eye", TargetIndicatorYouByEnemyTexture = "red eye", TargetIndicatorYouByFriendTexture = "green eye",
	Seasonal = { LoveFestivalTargetIndicatorSize = { 48, 48 }, LoveFestivalCombatIndicatorPosition = { "TOPRIGHT", -99, -3 },
	LoveFestivalTargetIndicatorPetByEnemyTexture = "blue heart", LoveFestivalTargetIndicatorYouByEnemyTexture = "red heart", LoveFestivalTargetIndicatorYouByFriendTexture = "green heart" } }
for file, layout in pairs({ PlayerUnitFrame = playerLayout, TargetUnitFrame = targetLayout }) do
	local source = read("Layouts/Data/" .. file .. ".lua")
	for _, list in ipairs({ layout, layout.Seasonal }) do
		for key in pairs(list) do check(source:find("\t" .. key .. " = ", 1, true), file .. " has " .. key) end
	end
end

at(2, 8, 9, 59)
local function unit(style, w, h)
	local frame = region(nil, true)
	frame.style, frame.width, frame.height = style, w, h
	return frame
end
local player = unit("AzPlayer", 316, 86)
player.Power, player.ManaOrb = region(player, true), region(player, true)
player.Power.Case, player.ManaOrb.Case = region(player.Power, true), region(player.ManaOrb, true)
player.Power.Case.width, player.Power.Case.height = 198, 98
player.ManaOrb.Case.width, player.ManaOrb.Case.height = 188, 188
player.UpdateLoveFestival = hearts("Components/UnitFrames/Units/Player.lua", "combatIndicator", "config", { swords, playerLayout })
local target = unit("AzTarget", 300, 80)
target.Power = region(target, true)
target.UpdateLoveFestival = hearts("Components/UnitFrames/Units/Target.lua", "targetIndicator", "db", { eye, targetLayout })
for _, initialize in ipairs(initializers) do initialize(player); initialize(target); initialize(unit("AzParty", 100, 50)) end
swords.path, eye.enemyTexture = "swords", "red eye"
options.width, options.height, options.level = 940, 720, 10
GameMenuFrame.width, GameMenuFrame.height = 200, 420

-- Nothing is made before the day.
love:OnEnable()
check(#frames == 0 and #player.Power.textures == 0 and swords.path == "swords" and eye.enemyTexture == "red eye", "bare before the day")
at(2, 8, 10, 0)
tick()
check(ns.Seasons:IsRegistered(love), "on the shared clock")
local follower = frames[1]
local function step(seconds)
	for _ = 1, math.ceil(seconds * 30) do timeNow = timeNow + 1 / 30; follower.scripts.OnUpdate(follower, 1 / 30) end
end
local function named(name, only)
	local found = {}
	for _, frame in ipairs(frames) do
		for _, texture in ipairs(frame.textures) do
			if (texture.path:find("\\" .. name .. ".tga", 1, true) and (not only or texture:IsVisible())) then found[#found + 1] = texture end
		end
	end
	return found
end
local crystal, orb = player.Power.textures[1], player.ManaOrb.textures[1]
check(crystal.path:find("azerite-crystal", 1, true) and crystal.point[2] == player.Power.Case and crystal.point[4] == 4 and crystal.point[5] == 117
	and crystal.width == 256 and crystal.height == 256, "the vine as in the preview")
check(orb.path:find("azerite-orb", 1, true) and orb.point[4] == -34 and orb.point[5] == -7 and orb.sublevel == 6, "the orb's, under Lunar's lights")
check(#target.Power.textures == 0, "no roses on the target")
check(swords.path == "heart" and swords.width == 48 and eye.enemyTexture == "red heart" and eye.friendTexture == "green heart" and eye.petTexture == "blue heart" and eye.point[2] == -99, "hearts")
-- Every picture exists.
local manifest = read("Assets/LoveFestival/manifest.json")
for name in read("Core/LoveFestival.lua"):gmatch('Texture%(panel, "([%w%-]+)"') do
	check(manifest:find('"' .. name .. '"', 1, true) and size("Assets/LoveFestival/" .. name .. ".tga") > 1000, "picture " .. name)
end
for _, name in ipairs({ "azerite-crystal", "azerite-orb", "hunter-crystal", "hunter-orb" }) do
	check(size("Assets/LoveFestival/" .. name .. ".tga") == 262188, "picture " .. name)
end

-- Windows.
local garlands, letters, seal = named("rose-garland"), named("sealed-letter"), named("wax-seal")[1]
check(#garlands == 2 and #letters == 3 and #named("minimap-crown") == 1 and #named("rose-petal") == 12, "one of each")
local panel = seal.parent
check(panel.level == 61 and panel.mouse == false, "on the metal casing, and clicks go through")
local function painted(texture, top, bottom) return -texture.point[5] + texture.height * top, -texture.point[5] + texture.height * bottom end
for _, w in ipairs({ 800, 940, 1400 }) do
	options.width = w
	step(.3)
	for _, texture in ipairs(panel.textures) do
		if (texture.path:find("garland") or texture.path:find("letter") or texture.path:find("seal")) then
			local _, low = painted(texture, 0, texture.path:find("garland") and 43 / 64 or texture.path:find("letter") and 107 / 128 or 117 / 128)
			check(low <= 58, "above the search field at " .. w)
			check(texture.point[4] > 300 and texture.point[4] + texture.width < w - 120, "between title and version at " .. w)
		end
	end
end
options.width = 940
step(.3)
local function print_all(label)
	if (not dump) then return end
	for _, frame in ipairs(frames) do
		for _, t in ipairs(frame.textures) do
			if (t:IsVisible() and t.point and t.point[1] == "TOPLEFT") then
				print(label, frame.width, frame.height, t.path:match("([%w%-]+)%.tga$"), t.point[4], -t.point[5], t.width, t.height, t.coords and table.concat(t.coords, ",") or "0,1,0,1")
			elseif (t:IsVisible() and (t.alpha or 1) > 0 and t.point and t.point[1] == "CENTER") then
				print(label, frame.width, frame.height, t.path:match("([%w%-]+)%.tga$"), t.point[4], -t.point[5], t.width, math.deg(t.rotation), "petal:" .. t.alpha)
			end
		end
	end
end

-- The shower: begins soon, stays inside the map's mask, ends, pauses and comes again.
local petals = named("rose-petal")
local function falling() local n = 0; for _, p in ipairs(petals) do if (p.alpha > 0) then n = n + 1 end end; return n end
timeNow = timeNow + 2; step(3.65)
check(falling() >= 8 and petals[1].mask and petals[1].layer == "ARTWORK", "petals fall behind the crown, inside the round map")
print_all("alone")
local y = petals[1].point[5]
step(1 / 30)
check(petals[1].point[5] < y, "smoothly, every frame, and down")
for _, p in ipairs(petals) do check(math.abs(p.point[4]) < 98 * 1.1, "inside the map") end
step(8)
check(falling() == 0, "and is over")
step(70)
check(falling() == 0, "a pause")
local again
for _ = 1, 65 do step(1); if (falling() > 0) then again = true break end end
check(again, "and once more")

-- Still: no petals, all the rest.
love:SetStill(true)
step(.1)
check(falling() == 0 and #named("minimap-crown", true) == 1 and ns.db.char.loveFestivalStill, "still")
step(200)
check(falling() == 0, "and stays so")
love:SetStill(false)
check(ns.db.char.loveFestivalStill == nil, "not still")

-- With the Lunar Festival: it has the upper edge and the corners.
local lunarHidden = false
ns.LunarFestival = { IsEnabled = function() return true end, GetSeasonYear = function() return 2027 end, IsHidden = function() return lunarHidden end }
step(.3)
check(#named("floral-corner", true) == 0 and not seal.shown, "corners and seal give way")
for _, garland in ipairs(garlands) do check(-garland.point[5] >= garland.parent.height - 10, "garlands hang below the window") end
for _, letter in ipairs(letters) do check((painted(letter, 22 / 128, 1)) >= letter.parent.height - 4, "and the letters") end
print_all("lunar")
check(crystal.shown and #named("minimap-crown", true) == 1, "the rest stays")
lunarHidden = true
step(.3)
check(#named("floral-corner", true) > 0 and seal.shown and -garlands[1].point[5] < 0, "Lunar hidden: Love takes the edge")
ns.LunarFestival = nil

-- Themes.
theme = "hunter"; tick()
check(crystal.path:find("hunter-crystal", 1, true) and orb.path:find("hunter-orb", 1, true), "Hunter")
theme = "mage"; tick()
check(crystal.path:find("wax-seal", 1, true) and crystal.width <= 23, "another class: a small seal")
theme = "legacy"; tick()
local strip = frames[#frames]
check(not crystal.shown and not orb.shown and strip.parent == player and #strip.textures == 2 and strip.textures[1].point[4] == 145 and strip.textures[1].width == 174, "Legacy: garland and corner")
theme = "azerite"; tick()
check(crystal.shown and not strip.shown, "and back")

-- Combat: our own windows at once, the player's frame afterwards.
combat = true
love:SetHidden(true)
check(ns.db.char.loveFestivalHiddenYear == 2027 and not panel.shown and not follower.shown, "hidden in combat")
check(crystal.shown and swords.path == "heart", "the frame waits")
combat = false
follower.scripts.OnEvent(follower)
check(not crystal.shown and not orb.shown, "and follows")
check(swords.path == "swords" and swords.width == 80 and swords.point[3] == -18 and eye.enemyTexture == "red eye" and eye.width == 96 and eye.point[2] == -75, "swords and eye are back")
love:SetHidden(false)
check(crystal.shown and swords.path == "heart" and panel.shown, "shown again")

-- Windows that cannot be read, and embedded tooltips.
local made = #frames
GameTooltip.width = secret; step(.3)
check(#frames == made, "secret geometry is skipped")
GameTooltip.width = 196; step(.3)
SharedTooltip_SetBackdropStyle(GameTooltip, nil, true); step(.3)
local corners = #named("floral-corner", true)
SharedTooltip_SetBackdropStyle(GameTooltip, nil, false); step(.3)
check(#named("floral-corner", true) == corners + 2, "embedded tooltips stay bare")

-- The end of the season, and the module switched off in combat.
at(2, 22, 10, 0); tick()
check(not follower.shown and not crystal.shown and not panel.shown and swords.path == "swords", "all of it ends")
at(2, 12, 12, 0); tick()
check(crystal.shown and swords.path == "heart", "another day of it")
combat, love.enabled = true, false
love:OnDisable()
combat = false
follower.scripts.OnEvent(follower)
check(not crystal.shown and swords.path == "swords" and not ns.Seasons:IsRegistered(love), "switched off")

-- Load order and texts.
local core, locales = read("Core/Core.xml"), read("Locale/Locale.xml")
check(core:find('"Seasons.lua"', 1, true) < core:find('"LoveFestival.lua"', 1, true), "Core load order")
check(locales:find('"enUS.lua"', 1, true) < locales:find('"LoveFestival.lua"', 1, true), "Locale load order")
local translations, count = {}, 0
LibStub = function() return { NewLocale = function(_, _, code) translations[code] = {}; return translations[code] end } end
assert(loadstring(read("Locale/LoveFestival.lua")))("AzeriteUI5_JuNNeZ_Edition")
local page = read("Options/OptionsPages/Themes.lua")
for key in pairs(translations.enUS) do check(page:find('L["' .. key .. '"]', 1, true), "used: " .. key) end
for code, entries in pairs(translations) do
	count = count + 1
	for key in pairs(translations.enUS) do
		check(code == "enUS" or type(entries[key]) == "string" and entries[key] ~= "", "localized " .. code .. " " .. key)
	end
end
check(count == 10, "ten languages")
if (not dump) then print("Love is in the Air: " .. checks .. " checks passed") end

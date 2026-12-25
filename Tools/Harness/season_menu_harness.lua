-- /azgames (Core/SeasonMenu.lua) on the real engine, stage, games and fireworks: every game
-- starts on any day and stops, and the day's own season, its switches and its progress stay.
-- Offline only: stubs, no rendering. Run with Lua 5.1 or
-- Tools/Run-Elune.ps1 -Script Tools/Harness/season_menu_harness.lua .
local root = arg[1] or "."
local checks, combat, clock = 0, false, 0
local function check(value, label) checks = checks+1; assert(value, label) end
local WIDTH, HEIGHT = 1365, 768
local today = { year = 2027, month = 7, day = 20, hour = 12, min = 0, sec = 0 }
time, unpack = os.time, unpack or table.unpack
date = function(format, at) return at and os.date(format, at) or format == "*t" and today or os.date(format) end
GetTime = function() return clock end
InCombatLockdown = function() return combat end
UnitIsAFK = function() return false end
UnitFactionGroup = function() return "Horde" end
PlaySound, PlaySoundFile = function() end, function() end
hooksecurefunc = function(object, method, fn) local old = object[method]; object[method] = function(...) old(...); fn(...) end end
GetCursorPosition = function() return 700, 740 end
IsMouseButtonDown = function() return false end
C_Timer = { NewTimer = function() return { Cancel = function() end } end, NewTicker = function() return { Cancel = function() end } end }
SlashCmdList, UISpecialFrames = {}, {}
local tip = {}
GameTooltip = { SetOwner = function() tip = {} end, AddLine = function(_, text) tip[#tip+1] = text end, Show = function() end, Hide = function() end }
local said = {}
local write = io.write
print = function(text) said[#said+1] = text end
math.randomseed(20261225)

local function region(parent, width, height)
	local r = { parent = parent, shown = true, scripts = {}, children = {}, textures = {}, width = width or 10, height = height or 10, level = 1, alpha = 1 }
	setmetatable(r, { __index = function(_, name)
		-- Only setters may be missing; anything that answers must be written out below.
		assert(type(name) ~= "string" or not name:find("^Get") and not name:find("^Is"), "stub lacks " .. tostring(name))
		if (type(name) == "string" and (name:find("^Set[A-Z]") or name:find("^Register") or name:find("^Enable[A-Z]"))) then return function() end end
	end })
	function r:SetScript(event, fn) self.scripts[event] = fn end
	function r:HookScript(event, fn) self.scripts[event] = fn end
	function r:SetFrameStrata(strata) self.strata = strata end
	function r:SetFrameLevel(level) self.level = level end
	function r:GetFrameLevel() return self.level end
	function r:GetParent() return self.parent end
	function r:SetShown(value)
		value = value and true or false
		local changed = self.shown ~= value
		self.shown = value
		local fn = changed and self.scripts[value and "OnShow" or "OnHide"]
		if (fn) then fn(self) end
	end
	function r:Show() self:SetShown(true) end
	function r:Hide() self:SetShown(false) end
	function r:IsShown() return self.shown end
	function r:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
	function r:GetWidth() return self.width end
	function r:GetHeight() return self.height end
	function r:SetWidth(value) self.width = value end
	function r:SetHeight(value) self.height = value end
	function r:SetSize(w, h) self.width, self.height = w, h end
	function r:GetLeft() return 0 end
	function r:GetBottom() return 0 end
	function r:GetCenter() return WIDTH/2, HEIGHT/2 end
	function r:GetRect() return 0, 0, self.width, self.height end
	function r:GetEffectiveScale() return 1 end
	function r:GetEffectiveAlpha() return 1 end
	function r:GetRegions() return unpack(self.textures) end
	function r:GetChildren() return unpack(self.children) end
	function r:GetObjectType() return "Texture" end
	function r:SetAlpha(value) self.alpha = value end
	function r:GetAlpha() return self.alpha end
	function r:ClearAllPoints() self.points = nil end
	function r:SetPoint(...) self.points = self.points or {}; self.points[#self.points+1] = { ... } end
	function r:SetText(text) assert(type(text) == "string", "text"); self.text = text end
	function r:GetStringWidth() return #(self.text or "")*6.2 end
	function r:SetTexture(path) self.path = path end
	function r:GetTexture() return self.path end
	function r:GetTextureFilePath() return self.path end
	function r:GetTexCoord() return 0, 0, 0, 1, 1, 0, 1, 1 end
	function r:CreateTexture() local t = region(self); self.textures[#self.textures+1] = t; return t end
	function r:CreateFontString() return region(self) end
	return r
end
UIParent = region(nil, WIDTH, HEIGHT)
CreateFrame = function(_, name, parent)
	assert(not combat, "CreateFrame in combat")
	local f = region(parent)
	f.name = name
	if (parent) then parent.children[#parent.children+1] = f end
	return f
end
GameMenuFrame = region(UIParent, 200, 300)
GameMenuFrame:Hide()

local minimap = { frame = region(UIParent, 196, 196), IsEnabled = function() return true end }
local modules = {}
local ns = { Prefix = "AzeriteUI", db = { char = {}, global = {} }, oUF = { RegisterInitCallback = function() end } }
function ns:NewModule(name)
	local m = { IsEnabled = function() return true end, RegisterEvent = function(self, event, method) self[event] = method end,
		RegisterChatCommand = function(self, command, method) self.command = { command, method } end }
	modules[name] = m
	return m
end
function ns:GetModule(name) return name == "Minimap" and minimap or modules[name] end

-- The real English texts: a key that is not registered fails.
local L = {}
LibStub = function() return {
	NewLocale = function(_, _, code) if (code == "enUS") then return L end end,
	GetLocale = function() return setmetatable({}, { __index = function(_, key) assert(L[key], "no text for " .. tostring(key)); return key end }) end
} end
assert(loadfile(root .. "/Locale/Seasons.lua"))("AzeriteUI5_JuNNeZ_Edition")
assert(loadfile(root .. "/Locale/SeasonMenu.lua"))("AzeriteUI5_JuNNeZ_Edition")

local function load(file) return assert(loadfile(root .. "/" .. file))("AzeriteUI5_JuNNeZ_Edition", ns) end
load("Core/API/Time.lua")
ns.API.GetFont = function() return {} end
local module = { IsEnabled = function() return true end, IsHidden = function() return false end, Refresh = function() end,
	GetSeasonYear = function(self) local _, month, day = ns.API.GetCalendarDate(); return self.When(month*100+day) and 2027 or nil end }
local function with(when) return setmetatable({ When = when }, { __index = module }) end
ns.WinterVeil = with(function(d) return d >= 1216 or d <= 102 end)
ns.LunarFestival = with(function(d) return d >= 206 and d <= 220 end)
ns.Halloween = with(function(d) return d >= 1018 and d <= 1031 end)
local handle = assert(io.open(root .. "/Core/Core.xml"))
for file in handle:read("*a"):gmatch('file="(Season[^"]+)"') do load("Core/" .. file:gsub("\\", "/")) end
handle:close()
local color = { 1, 1, 1, 1 }
ns.OptionsKit = setmetatable({ GetFont = function() return {} end, CreateBackdrop = function(parent) return region(parent) end, SetBorderColor = function() end },
	{ __index = function() return color end })
local P, M, T = ns.SeasonPlay, ns.SeasonMenu, ns.SeasonTest
M:OnInitialize()
M:OnEnable()
check(M.command[1] == "azgames" and M.command[2] == "Command", "command registered")

local function step(seconds)
	for _ = 1, math.max(1, math.floor(seconds*30+.5)) do
		clock = clock+1/30
		for _, frame in ipairs({ P.screen and P.screen.Frame or false, P.fireworks and P.fireworks.Frame or false, M.bar or false }) do
			local update = frame and frame.scripts.OnUpdate
			if (update and frame.shown) then update(frame, 1/30) end
		end
	end
end

-- The list has every season once, and New Year.
local listed = {}
for _, game in ipairs(M.Games) do check(not listed[game[1]], "once: " .. game[1]); listed[game[1]] = true end
check(listed.newyear and #M.Games == 13, "thirteen")
for _, season in ipairs(ns.SeasonLooks) do check(listed[season.Key], "in the menu: " .. season.Key) end

-- The window.
P:Refresh()
check(not P.season and not P.screen, "July: nothing plays")
M:Command("")
check(M.frame.shown and #M.frame.Cards == 13 and UISpecialFrames[1] == "AzeriteUISeasonMenu", "opens, and Escape closes it")
for _, card in ipairs(M.frame.Cards) do
	local point = card.points[1]
	check(point[4] >= 0 and point[4]+card.width <= M.frame.width and -point[5]+card.height <= M.frame.height, "inside the window: " .. card.Game[1])
	check(card.Name.points and card.Progress.text == "", "named, nothing collected yet: " .. card.Game[1])
	card.scripts.OnEnter(card)
	check(tip[1] == card.Game[2] and tip[2] and #tip == 2, "tooltip: " .. card.Game[1])
	card.scripts.OnLeave(card)
	local path = card.textures[1].path:match("(Assets\\.+)$"):gsub("\\", "/")
	local file = io.open(root .. "/" .. path, "rb")
	check(file, "picture: " .. path)
	file:close()
end
M:Command("")
check(not M.frame.shown, "and again closes it")

-- Every game, in July and with the switch off.
ns.db.global.seasonPlay = "off"
for _, card in ipairs(M.frame.Cards) do
	local key = card.Game[1]
	M:Open()
	card.scripts.OnClick(card)
	check(not M.frame.shown and M.bar.shown and M.bar.Name.text == card.Game[2] and M.bar.strata == "DIALOG", key .. ": the bar takes over from the window")
	check(P:GetGame() == key, key .. ": runs")
	if (key ~= "newyear") then
		check(P.season.Key == key and P.screen.Frame.shown and (key == "winter" or P.screen.Stage.Key == key), key .. ": on the screen")
		check(P.hint.shown and P.hint.text == nil and P.hint.Text.text == P.season.Look.Hint, key .. ": says what to do")
	end
	step(4)
	ns.Seasons.Tick()
	P:Refresh()
	check(P:GetGame() == key and M.bar.shown, key .. ": the seasonal clock leaves it alone")
	if (key == "newyear") then check(P.fireworks.Frame.shown and P.fireworks.Showing, "newyear: the show goes on")
	else check(P.screen.Frame.shown and (key == "winter" or #P.screen.Stage.Things > 0), key .. ": plays") end
	check(not P:FindToday() and not ns.API.IsTestDate(), key .. ": it is still July")
	local screen = P.screen
	M.bar.Stop.scripts.OnClick(M.bar.Stop)
	check(not P:GetGame() and not M.bar.shown and not P.season, key .. ": stopped")
	check(not screen or not screen.Frame.shown, key .. ": the screen is bare")
	check(not P.fireworks or not P.fireworks.Frame.shown, key .. ": the sky is dark")
end
check(ns.db.global.seasonPlay == "off" and ns.db.global.seasonKeep == nil and ns.db.global.seasonHints == nil
	and ns.db.global.seasonTest == nil and ns.db.global.newYearSeen == nil, "nothing of the holidays was touched")

-- From one to the next, and the show ends by itself.
M:Command("love")
local love = P.screen
M:Command("brewfest")
check(not love.Frame.shown and P.season.Key == "brewfest" and M.bar.Name.text == "Brewfest", "straight to another")
M:Command("newyear")
check(P:GetGame() == "newyear" and not P.season, "and to the show")
step(150)
check(not P:GetGame() and not M.bar.shown and not P.fireworks.Frame.shown, "the show ends by itself, and the bar with it")

-- During the same holiday: the menu's game has its own score.
ns.db.global.seasonPlay = "always"
today = { year = 2027, month = 2, day = 14, hour = 12, min = 0, sec = 0 }
P:Refresh()
local stage = P.screen.Stage
step(1)
stage:Kept().Charms = 5
local real = ns.db.global.seasonKeep.love
check(real.Charms == 5 and real.Year == 2027, "Love, five charms")
M:Command("love")
check(P.screen.Stage == stage and not stage.Running, "begins afresh")
step(1)
check(stage:Kept() ~= real and not stage:Kept().Charms, "without the charms of the holiday")
stage:Kept().Charms = 2
check(M:GetProgress("love") == "2 of 12 charms" and M:GetProgress("love", "seasonKeep") == "5 of 12 charms", "both are told apart")
M:Open()
for _, card in ipairs(M.frame.Cards) do
	if (card.Game[1] == "love") then
		check(card.Progress.text == "2 of 12 charms", "the card shows the menu's")
		card.scripts.OnEnter(card)
		check(tip[#tip] == "During the holiday in 2027: 5 of 12 charms", "the tooltip shows the holiday's")
	end
end
M:Command("stop")
check(P.season.Key == "love" and P.screen.Frame.shown, "stopped: the holiday goes on")
step(1)
check(stage:Kept() == real and real.Charms == 5, "with its five charms")
M:Command("love"); step(1)
check(stage:Kept().Charms == 2, "the menu remembers its two")
M:Command("stop")

-- The dolly of the menu never reaches the minimap.
today = { year = 2027, month = 9, day = 14, hour = 12, min = 0, sec = 0 }
P:Refresh()
M:Command("harvest"); step(1)
P.screen.Stage:Kept().Dolly = P.screen.Stage:Kept().Year
check(M:GetProgress("harvest") == "Corn dolly made" and not ns.SeasonGames.IsWintering(), "a dolly for the menu only")
M:Command("stop")

-- The menus of the game stay as the day has them: bare while a game runs, then back.
today = { year = 2027, month = 12, day = 20, hour = 12, min = 0, sec = 0 }
P:Refresh()
check(P:GetMenu(GameMenuFrame).Frame.shown, "winter: snow in the game menu")
local snow = P:GetMenu(GameMenuFrame)
M:Command("pirates")
check(not snow.Frame.shown and not P:GetMenu(GameMenuFrame), "no coins in the game menu")
M:Command("stop")
check(P:GetMenu(GameMenuFrame) == snow and snow.Frame.shown, "the snow is back")

-- A hidden or still season does not hinder a game.
ns.WinterVeil.IsHidden = function() return true end
P:Refresh()
check(not P.screen.Frame.shown, "winter hidden")
M:Command("winter")
check(P.screen.Frame.shown, "a snowball fight anyway")
M:Command("stop")
check(not P.screen.Frame.shown, "and hidden again")
ns.WinterVeil.IsHidden = nil

-- Combat ends it at once, and nothing starts in combat.
M:Command("midsummer"); step(1)
local fire = P.screen
M:Open()
P:OnCombatStart(); M[M.PLAYER_REGEN_DISABLED](M)
combat = true
check(not fire.Frame.shown and not P:GetGame() and not M.bar.shown and not M.frame.shown, "combat: all gone")
said = {}
M:Command("love"); M:Command("")
check(not P:GetGame() and not M.frame.shown and #said == 2, "and says why not")
M:Command("stop")
combat = false
P:Refresh()
check(P.season.Key == "winter", "after the fight it is winter")
M:Command("newyear"); step(1)
P:OnCombatStart(); M[M.PLAYER_REGEN_DISABLED](M)
check(not P:GetGame() and not P.fireworks.Frame.shown, "the show as well")

-- /azseason moves the date and ends the game.
M:Command("dead")
T:Command("noblegarden")
check(not P:GetGame() and P.season.Key == "noblegarden", "a season test takes over")
step(.5)
check(not M.bar.shown, "and the bar goes")
T:Command("off")

-- Every language has every text, with the same values in the same order.
local texts = {}
LibStub = function() return { NewLocale = function(_, _, code) texts[code] = {}; return texts[code] end } end
assert(loadfile(root .. "/Locale/SeasonMenu.lua"))("AzeriteUI5_JuNNeZ_Edition")
local languages = 0
for code, list in pairs(texts) do
	languages = languages+1
	for key in pairs(texts.enUS) do
		local text = list[key]
		check(text == true or type(text) == "string" and text ~= "", code .. ": " .. key)
		if (text ~= true) then
			local mine, its = {}, {}
			for value in key:gmatch("%%%a") do mine[#mine+1] = value end
			for value in text:gmatch("%%%a") do its[#its+1] = value end
			check(table.concat(mine) == table.concat(its), code .. ": values in " .. key)
		end
	end
end
check(languages == 10, "ten languages")
write("Season menu: " .. checks .. " checks passed\n")

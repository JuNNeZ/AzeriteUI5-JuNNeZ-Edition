-- /azseason (Core/SeasonTest.lua) against the real calendar helper and the real
-- season windows of Winter Veil, Halloween and the Lunar Festival.
-- Run with Lua 5.1 or Tools/Run-Elune.ps1 -Script Tools/Harness/season_test_harness.lua .
local root = arg[1] or "."
local checks = 0
local function check(value, label) checks = checks+1; assert(value, label) end
local clock = os.time({ year = 2026, month = 7, day = 20, hour = 15, min = 0, sec = 0 })
time = function(fields) return fields and os.time(fields) or clock end
GetTime = function() return clock end
date = function(format, at) return os.date(format, at or clock) end
local combat, said = false, {}
InCombatLockdown = function() return combat end
print = function(text) said[#said+1] = text end
local write = io.write
C_DateAndTime = { GetCurrentCalendarTime = function()
	local now = os.date("*t", clock)
	return { year = now.year, month = now.month, monthDay = now.day, hour = now.hour, minute = now.min }
end }
local modules, ticks = {}, 0
local ns = { Prefix = "AzeriteUI", db = { char = {}, global = {} }, Seasons = { Tick = function() ticks = ticks+1 end } }
function ns:NewModule(name)
	local module = { IsEnabled = function() return true end, RegisterChatCommand = function(self, command, method) self.command = { command, method } end }
	modules[name] = module
	return module
end
function ns:GetModule(name) return modules[name] end
local function load(file) assert(loadfile(root .. "/" .. file))("AzeriteUI5_JuNNeZ_Edition", ns) end
load("Core/API/Time.lua")
load("Core/SeasonTest.lua")
-- The dates of the modules, cut from the real files.
local function window(file, pattern, prelude)
	local handle = assert(io.open(root .. "/" .. file, "rb"))
	local source = handle:read("*a"):gsub("\r\n", "\n")
	handle:close()
	local module = assert(loadstring("local ns, M = ...\n" .. prelude .. assert(source:match(pattern), file) .. "\nreturn M"))(ns, {})
	module.IsEnabled, module.IsHidden, module.Refresh = function() return true end, function() return false end, function() end
	return module
end
local today = "local Today = function() return ns.API.GetCalendarDate() end\n"
ns.WinterVeil = window("Core/WinterVeil.lua", "WinterVeil(%.GetSeasonYear = function.-\nend)", today .. "M")
ns.Halloween = window("Core/Halloween.lua", "Halloween(%.GetSeasonYear = function.-\nend)", today .. "M")
ns.LunarFestival = window("Core/LunarFestival.lua", "function Lunar(:GetSeasonYear.-\nend)", "local Number = function(v) return type(v) == 'number' end\nfunction M")
ns.oUF = { RegisterInitCallback = function() end }
SlashCmdList = {}
load("Core/SeasonContours.lua")
load("Core/SeasonEngine.lua")
load("Core/SeasonLooks.lua")
load("Core/SeasonPlay.lua")
load("Core/SeasonFireworks.lua")
local W = ns.SeasonPlay
local T = modules.SeasonTest
T:OnInitialize()
check(T.command[1] == "azseason" and T.command[2] == "Command", "command registered")
local function season() local now = W:FindSeason(); return now and now.Key or "none" end
check(season() == "none" and not ns.API.IsTestDate(), "July")
for input, expected in pairs({ winter = "winter", newyear = "winter", midnight = "winter", halloween = "halloween", lunar = "lunar", love = "love",
	noblegarden = "noblegarden", children = "children", midsummer = "midsummer", harvest = "harvest", pirates = "pirates", brewfest = "brewfest",
	dead = "dead", pilgrim = "pilgrim" }) do
	local before = ticks
	T:Command(input)
	check(season() == expected and ns.API.IsTestDate() and ticks == before+1, "/azseason " .. input .. " gives " .. season())
end
-- The clock runs on from the chosen time.
T:Command("midnight")
local _, _, day, hour, minute = ns.API.GetCalendarDate(true)
check(day == 31 and hour == 23 and minute == 58, "58 minutes past eleven")
clock = clock+10
check(select(5, ns.API.GetCalendarDate(true)) == 59, "ten seconds later it is 23:59")
clock = clock+60
local year, month, first = ns.API.GetCalendarDate()
check(year == 2027 and month == 1 and first == 1 and season() == "winter", "a minute later it is New Year")
-- Dates.
for input, expected in pairs({ ["31-12 23:58"] = "2026-12-31 23:58", ["2027-02-10"] = "2027-02-10 12:00", ["1/1/2027"] = "2027-01-01 12:00",
	[" 24.12.2026 7:05 "] = "2026-12-24 07:05", ["29-2-2028"] = "2028-02-29 12:00" }) do
	T:Command(input)
	local y, m, d, h, i = ns.API.GetCalendarDate(true)
	check(string.format("%04d-%02d-%02d %02d:%02d", y, m, d, h, i) == expected, "date " .. input)
end
T:Command("off")
for _, input in ipairs({ "31-2", "0-5", "5-13", "1-1 25:00", "nonsense", "", "29-2-2027" }) do
	said = {}
	T:Command(input)
	check(not ns.API.IsTestDate() and #said >= 6, "refused with help: " .. input)
end
-- It survives a reload, says so, and ends by itself.
T:Command("winter")
said = {}
T:OnEnable()
check(said[1]:find("Winter Veil", 1, true) and said[1]:find("off", 1, true), "a reload reminds")
clock = clock+3601
check(not ns.API.IsTestDate() and ns.db.global.seasonTest == nil and season() == "none", "over after an hour")
said = {}
T:OnEnable()
check(#said == 0, "silent without a test")
-- Snow commands go to the season themselves and explain what is in the way.
local refreshed, built, fired, cleared = 0, 0, 0, 0
W.Refresh = function() refreshed = refreshed+1 end
W.PreviewFireworks = function() fired = fired+1 end
W.screen = { Build = function() built = built+1; return true end, Clear = function() cleared = cleared+1 end }
W.IsHidden, W.IsStill, W.IsOn = function() return W.hidden end, function() return W.still end, function() return not W.off end
T:Command("play")
check(W.forced and refreshed == 1 and season() == "winter", "snow in July goes to winter")
T:Command("play")
check(not W.forced and refreshed == 2, "and stops")
T:Command("figure")
check(W.forced and built == 1, "snowman")
T:Command("fireworks")
check(fired == 1, "fireworks")
for _, key in ipairs({ "hidden", "still", "off" }) do
	W[key], said = true, {}
	T:Command("figure")
	check(built == 1 and said[1]:find("Themes", 1, true), "explains " .. key)
	W[key] = nil
end
combat = true
T:Command("figure")
check(built == 1, "not in combat")
T:Command("off")
check(not ns.API.IsTestDate() and not W.forced and cleared == 0, "off works in combat and leaves frames alone")
combat = false
T:Command("play")
T:Command("off")
check(cleared == 1 and season() == "none", "off clears the snow")
write("Season test: " .. checks .. " checks passed\n")

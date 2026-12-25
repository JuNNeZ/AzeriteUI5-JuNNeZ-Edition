-- /azseason: look at the seasonal decorations before their season.
--
-- Moves the one calendar every seasonal module reads (API.GetCalendarDate in
-- Core/API/Time.lua), so what shows is the real module on its real dates. The
-- clock runs on from the chosen time. A test survives /reload, because some
-- decorations are only made at login, and ends by itself after an hour.
local _, ns = ...
local SeasonTest = ns:NewModule("SeasonTest", "AceConsole-3.0")
ns.SeasonTest = SeasonTest

local PREFIX = "|cff4488bbAzerite|r|cfffafafaUI|r season test: "
local Say = function(text) print(PREFIX .. text) end

-- Day, month, hour, minute, second, year. The Lunar Festival moves with the
-- moon, and its module only knows the year given here. So does Love on Retail.
local SEASONS = {
	winter = { 20, 12, 12, 0, 0, name = "Winter Veil" },
	newyear = { 31, 12, 20, 0, 0, name = "New Year's Eve" },
	midnight = { 31, 12, 23, 58, 50, name = "just before midnight, 31 December. The countdown ends in 70 seconds" },
	lunar = { 10, 2, 12, 0, 0, 2027, name = "Lunar Festival" },
	love = { 14, 2, 12, 0, 0, 2027, name = "Love is in the Air" },
	noblegarden = { 31, 3, 12, 0, 0, 2027, name = "Noblegarden" },
	children = { 5, 5, 12, 0, 0, 2027, name = "Children's Week" },
	midsummer = { 24, 6, 12, 0, 0, name = "Midsummer Fire Festival" },
	harvest = { 14, 9, 12, 0, 0, name = "Harvest Festival" },
	pirates = { 19, 9, 12, 0, 0, name = "Pirates' Day" },
	brewfest = { 25, 9, 12, 0, 0, name = "Brewfest" },
	halloween = { 25, 10, 12, 0, 0, name = "Hallow's End" },
	dead = { 2, 11, 12, 0, 0, name = "Day of the Dead" },
	pilgrim = { 25, 11, 12, 0, 0, 2027, name = "Pilgrim's Bounty" }
}

local HELP = {
	"/azseason winter, newyear, midnight, lunar, love, noblegarden, children, midsummer, harvest, pirates, brewfest, halloween, dead or pilgrim",
	"/azseason 31-12 23:58 or 2027-02-10: any date, with or without a time",
	"/azseason play: what falls in this season, without being away. Again to stop it",
	"/azseason finale: the big moment of the season at once",
	"/azseason fireworks: the New Year show. Again to stop it",
	"/azseason off: back to today"
}

-- Everything seasonal looks at the date again.
SeasonTest.Apply = function(self)
	if (ns.SeasonPlay.chosen) then ns.SeasonPlay:StopGame() end
	ns.SeasonPlay:ForgetMidnight()
	if (ns.Seasons) then ns.Seasons.Tick() end
	if (InCombatLockdown()) then Say("it shows when combat ends.") end
end

SeasonTest.Go = function(self, day, month, hour, minute, second, year)
	year = year or tonumber(date("%Y"))
	ns.API.SetTestDate(year, month, day, hour or 12, minute or 0, second or 0)
	self:Apply()
end

SeasonTest.Stop = function(self)
	local play = ns.SeasonPlay
	play.forced = nil
	if (not InCombatLockdown()) then
		if (play.screen) then play.screen:Clear() end
		if (play.fireworks) then play.fireworks:Clear() end
	end
	ns.API.SetTestDate(nil)
	self:Apply()
end

-- The toy itself; outside every season it goes to Winter Veil first.
local Ready = function(self)
	local play = ns.SeasonPlay
	if (InCombatLockdown()) then Say("not in combat.") return end
	if (not play:FindSeason()) then self:Go(unpack(SEASONS.winter, 1, 6)) end
	if (play:IsHidden()) then Say("the decorations are hidden for this character: /az -> Themes.") return end
	if (play:IsStill()) then Say("the decorations are set to keep still: /az -> Themes.") return end
	if (not play:IsOn()) then Say("Seasonal play is off: /az -> Themes.") return end
	return play
end

local ParseDate = function(input)
	local day, month, year, hour, minute
	local first, second, third = input:match("^(%d+)[%-/%.](%d+)[%-/%.]?(%d*)")
	if (not first) then return end
	if (#first == 4) then
		year, month, day = first, second, third
	else
		day, month, year = first, second, third
	end
	hour, minute = input:match("%s(%d%d?):(%d%d)")
	day, month, year = tonumber(day), tonumber(month), tonumber(year)
	hour, minute = tonumber(hour or 12), tonumber(minute or 0)
	if (not day or not month or month < 1 or month > 12 or day < 1 or hour > 23 or minute > 59) then return end
	if (year and (year < 2020 or year > 2099)) then return end
	-- The last day of the month: day 0 of the next.
	local last = date("*t", time({ year = year or tonumber(date("%Y")), month = month+1, day = 0, hour = 12 })).day
	if (day > last) then return end
	return day, month, hour, minute, 0, year
end

SeasonTest.Command = function(self, input)
	input = (input or ""):lower():match("^%s*(.-)%s*$")
	local season = SEASONS[input]
	if (season) then
		self:Go(unpack(season, 1, 6))
		Say("now " .. season.name .. ". /azseason off to end it.")
	elseif (input == "off" or input == "stop") then
		self:Stop()
		Say("over. Back to today.")
	elseif (input == "play" or input == "snow") then
		local play = Ready(self)
		if (not play) then return end
		play.forced = not play.forced or nil
		play:Refresh()
		Say(play.forced and "here it comes." or "it stops.")
	elseif (input == "finale" or input == "figure" or input == "snowman") then
		local play = Ready(self)
		if (not play) then return end
		play.forced = true
		play:Refresh()
		if (play.screen and play.screen:Build()) then Say("there it is.") end
	elseif (input == "fireworks") then
		local play = Ready(self)
		if (play) then play:PreviewFireworks() end
	else
		local day, month, hour, minute, second, year = ParseDate(input)
		if (day) then
			self:Go(day, month, hour, minute, second, year)
			Say(self:Describe())
			return
		end
		if (input ~= "" and input ~= "help") then Say("did not understand \"" .. input .. "\".") end
		Say(self:Describe())
		for _, line in ipairs(HELP) do print("  " .. line) end
	end
end

SeasonTest.Describe = function(self)
	local year, month, day, hour, minute = ns.API.GetCalendarDate(true)
	if (not ns.API.IsTestDate()) then return "off." end
	local season = ns.SeasonPlay:FindSeason()
	return string.format("it is %04d-%02d-%02d %02d:%02d, %s.", year, month, day, hour, minute,
		season and SEASONS[season.Key].name:match("^[^.]+") or "no season")
end

SeasonTest.OnInitialize = function(self)
	self:RegisterChatCommand("azseason", "Command")
end

SeasonTest.OnEnable = function(self)
	-- After a /reload: nobody should wonder about snow in July.
	if (ns.API.IsTestDate()) then Say(self:Describe() .. " /azseason off to end it.") end
end

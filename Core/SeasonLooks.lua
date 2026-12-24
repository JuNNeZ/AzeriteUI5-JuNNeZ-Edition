-- The seasons and what each one brings to the shared toy (Core/SeasonEngine.lua).
-- A new holiday is one entry here plus its paintings (Tools/Build-SeasonArt.py),
-- and a game of its own in Core/SeasonGames/ under the same key.
--
-- When: Module names a season module with its own decorations, dates and hide
-- switch; otherwise Window(monthday, year) answers for a date such as 1231.
-- First match wins, so the order settles which of two overlapping ones shows.
--
-- Look (all but Hint, Near, Bank and Ball are optional):
--   Hint          what to do, said once per season on the screen and in the tooltip
--   Near, Far     what falls; Far is the small, distant kind (none: only Near)
--   Tints         colours for white paintings, dealt out in turn
--   FlakeSize, Flutters, Rises   bigger; turns like a leaf; goes up instead
--   Bank          the strip that settled material is drawn with
--   Ball, Shade, BallTints       the packed ball; a shade that does not turn
--   Piece, PieceTints            what it breaks into (Near)
--   Dust, DustTint               the fine spray
--   Gravity, Spring              1 and 1.3 are snow
--   Drips         thaws into drops
--   Rockets       fireworks now and then
--   Figure        three stacked balls get dressed: Face, Buttons, Hat, Band (tinted by faction), Arm, PartyHat
local _, ns = ...

-- Easter Sunday as a month and a day (the anonymous Gregorian rule).
local Easter = function(year)
	local a, b, c = year%19, math.floor(year/100), year%100
	local d, e = math.floor(b/4), b%4
	local g = math.floor((8*b+13)/25)
	local h = (19*a + b - d - g + 15)%30
	local i, k = math.floor(c/4), c%4
	local l = (32 + 2*e + 2*i - h - k)%7
	local m = math.floor((a + 11*h + 22*l)/451)
	local n = h + l - 7*m + 114
	return math.floor(n/31), n%31 + 1
end

-- Month and day as one number, some days after a date.
local After = function(year, month, day, days)
	local at = date("*t", time({ year = year, month = month, day = day + days, hour = 12 }))
	return at.month*100 + at.day
end

-- The day of the month of the nth given weekday (1 is Sunday).
local Nth = function(year, month, weekday, nth)
	local first = date("*t", time({ year = year, month = month, day = 1, hour = 12 })).wday
	return 1 + (weekday-first)%7 + (nth-1)*7
end

local Between = function(first, last)
	return function(day) return day >= first and day <= last end
end

-- Cosmetic windows after the 2027 Retail calendar (Docs/Holiday Themes Plan.md),
-- not a claim about every region's schedule.
ns.SeasonLooks = {
	{ Key = "winter", Module = "WinterVeil", Look = {
		Hint = "Hold the left mouse button on the snow to pack a ball. Throw it, or set three on top of each other.",
		Near = "flake", Far = "flake-soft", Tints = { { .88, .95, 1 } },
		Bank = "snowbank", Ball = "snowball", Shade = "snowball-shade",
		Piece = "snowball", PieceTints = { { 1, 1, 1 } }, DustTint = { .93, .97, 1 }, Drips = true,
		Figure = { Face = "snowman-face", Buttons = "snowman-buttons", Hat = "snowman-hat", Band = "snowman-band",
			Arm = "snowman-arm", PartyHat = "snowman-partyhat" }
	} },
	-- Valentine's own days go to Love; the rest of the overlap is the moon's.
	{ Key = "love", Window = Between(213, 215), Look = "love" },
	{ Key = "lunar", Module = "LunarFestival", Look = {
		Hint = "Touch the dark lanterns to light them. When something looks back at you, send up a rocket in front of it.",
		Near = "Seasons\\lunar-near", FlakeSize = 1.5, Flutters = true,
		Bank = "Seasons\\lunar-bank", Ball = "Seasons\\lunar-ball", Gravity = .75, DustTint = { 1, .8, .35 }, Rockets = true
	} },
	{ Key = "love", Window = Between(208, 222), Look = {
		Hint = "Break the seals and fill the bracelet with twelve charms. Fan away what comes out of the green ones.",
		Near = "Seasons\\love-near", FlakeSize = 1.5, Flutters = true, Tints = { { 1, .5, .56 }, { .92, .26, .36 }, { 1, .74, .78 } },
		Bank = "Seasons\\love-bank", Ball = "Seasons\\love-ball", Gravity = .5, Spring = 1.6
	} },
	{ Key = "noblegarden", Window = function(day, year)
		local month, sunday = Easter(year)
		return day >= After(year, month, sunday, 1) and day <= After(year, month, sunday, 8)
	end, Look = {
		Hint = "Part the grass and tap the eggs into the basket, before the ducks find them.",
		Near = "Seasons\\noblegarden-near", FlakeSize = 1.5, Flutters = true, Tints = { { 1, .72, .84 }, { .72, .8, 1 }, { 1, .95, .66 }, { 1, 1, 1 } },
		Bank = "Seasons\\noblegarden-bank", Ball = "Seasons\\noblegarden-ball", Spring = 1.45,
		BallTints = { { 1, .66, .76 }, { .62, .8, 1 }, { 1, .9, .5 }, { .7, .93, .66 }, { .84, .7, 1 }, { 1, .76, .52 } },
		Piece = "Seasons\\noblegarden-piece"
	} },
	{ Key = "children", Window = function(day, year)
		local monday = Nth(year, 5, 2, 1)
		return day >= 500+monday and day <= 507+monday
	end, Look = {
		Hint = "Hold the reel to fly the kite, and catch the stars with it.",
		Near = "Seasons\\children-near", FlakeSize = 1.7, Rises = true, Tints = { { .7, .9, 1 }, { 1, .8, .95 }, { .85, 1, .85 } },
		Bank = "Seasons\\children-bank", Ball = "Seasons\\children-ball", Gravity = .6, Spring = 1.75,
		Piece = "newyear-spark"
	} },
	{ Key = "midsummer", Window = Between(621, 705), Look = {
		Hint = "Touch the torch, then be under it every time it comes down.",
		Near = "newyear-spark", FlakeSize = 1.6, Rises = true, Tints = { { 1, .62, .2 }, { 1, .82, .36 }, { 1, .42, .16 } },
		Bank = "Seasons\\midsummer-bank", Ball = "Seasons\\midsummer-ball", Gravity = .8, Dust = "newyear-spark"
	} },
	{ Key = "harvest", Window = Between(911, 918), Look = {
		Hint = "Cut the corn with long, slow strokes. Bind the last sheaf by hand.",
		Near = "Seasons\\harvest-near", FlakeSize = 1.4, Flutters = true,
		Bank = "Seasons\\harvest-bank", Ball = "Seasons\\harvest-ball", DustTint = { .94, .8, .45 }
	} },
	{ Key = "pirates", Window = Between(919, 919), Look = {
		Hint = "Hold the cannon, aim with the cursor and let go.",
		Near = "Seasons\\pirates-near", FlakeSize = 1.3, Flutters = true,
		Bank = "Seasons\\pirates-bank", Ball = "Seasons\\pirates-ball", Gravity = 1.35, Spring = 1.15, DustTint = { 1, .84, .4 }
	} },
	{ Key = "brewfest", Window = Between(920, 1006), Look = {
		Hint = "Hold the keg to fill the mug, then slide it onto the mat.",
		Near = "Seasons\\brewfest-near", FlakeSize = 1.4, Flutters = true,
		Bank = "Seasons\\brewfest-bank", Ball = "Seasons\\brewfest-ball", DustTint = { 1, .95, .82 }
	} },
	{ Key = "halloween", Module = "Halloween", Look = {
		Hint = "Throw the buckets at the fires before they spread.",
		Near = "Halloween\\autumn-leaf", FlakeSize = 2.2, Flutters = true, Tints = { { 1, 1, 1 }, { 1, .8, .6 }, { .85, .62, .5 } },
		Bank = "Seasons\\halloween-bank", Ball = "Seasons\\halloween-ball", Piece = "Seasons\\halloween-piece"
	} },
	{ Key = "dead", Window = Between(1101, 1103), Look = {
		Hint = "Draw a path of petals from the spirit to the altar, slowly enough for it to follow.",
		Near = "Seasons\\dead-near", FlakeSize = 1.5, Flutters = true,
		Bank = "Seasons\\dead-bank", Ball = "Seasons\\dead-ball", DustTint = { 1, .62, .16 }
	} },
	{ Key = "pilgrim", Window = function(day, year)
		local thursday = Nth(year, 11, 5, 4)
		return day >= 1100+thursday-4 and day <= 1100+thursday+3
	end, Look = {
		Hint = "Pass the dishes from seat to seat. Do not throw them. Well.",
		Near = "Halloween\\autumn-leaf", FlakeSize = 2.1, Flutters = true, Tints = { { 1, .86, .6 }, { .8, .56, .4 } },
		Bank = "Seasons\\halloween-bank", Ball = "Seasons\\pilgrim-ball", DustTint = { .9, .72, .44 },
		Piece = "Seasons\\pilgrim-piece"
	} }
}
for _, season in ipairs(ns.SeasonLooks) do
	if (type(season.Look) == "table") then season.Look.Game = season.Key end
	-- A season listed twice shares one look.
	if (type(season.Look) == "string") then
		for _, other in ipairs(ns.SeasonLooks) do
			if (other.Key == season.Look and type(other.Look) == "table") then season.Look = other.Look end
		end
	end
end

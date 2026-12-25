-- Fireworks for the seasons that have them: a rocket now and then while
-- something falls, and at midnight on New Year's Eve a countdown and a show.
-- Midnight is the player's own, by the clock of their computer, and comes whether
-- or not anything falls. Only they see and hear it.
-- Addon-owned passive frames only; nothing runs in combat.
local _, ns = ...
local Play, Engine = ns.SeasonPlay, ns.SeasonEngine

local SPARKS, ROCKETS, FLASHES, CONFETTI = 480, 10, 8, 110
local SHOW = 66 -- seconds of rockets after midnight
local CATCH_UP = 10 -- minutes past midnight in which a missed show still starts
local GRAVITY = 260

local IsSecret = function(value) return issecretvalue and issecretvalue(value) end
local Roll = function(low, high) return low + (high-low)*math.random() end

local COLORS = {
	{ 1, .82, .36 }, { 1, .36, .32 }, { .42, .72, 1 }, { .5, 1, .55 }, { .86, .5, 1 }, { 1, .62, .86 }, { .3, .95, .92 }, { .95, .97, 1 }
}
-- Deeper than the first of them: it has to read as gold next to white.
local GOLD = { 1, .68, .16 }
local PickColor = function() return COLORS[math.floor(Roll(1, #COLORS+.999))] end

-- Sound
---------------------------------------------------------------------
-- The game's own files, by FileDataID (sound/doodad/). They follow the volume of
-- the sound effects. A client without one of them simply stays silent there.
local WHISTLES = { 622172, 622174, 622176, 622178, 622180 } -- fx_firework_whistle_01-05
local BOOMS = { 566373, 566585, 566862, 565731, 567011, 566876 } -- g_fireworkboomgeneral1-6
local CRACKLES = { 565521, 566495 } -- firecrackers
local BELLS = { Alliance = 566564, Horde = 565853, Neutral = 566558 } -- belltollalliance, horde, nightelf
local TOLLS, TOLL_EVERY = 12, 2.6
local CHEERS, TICK, STRIKE = 74702, 25477, 25478 -- sound kits: mission cheers, battleground countdown and its end

local Any = function(list) return list[math.floor(Roll(1, #list+.999))] end
local lastSound = 0
-- A finale of forty shells is a rumble, not forty sounds at once.
local Hear = function(file, apart)
	local now = GetTime()
	if (not PlaySoundFile or (apart and now-lastSound < apart and now >= lastSound)) then return end
	lastSound = now
	PlaySoundFile(file, "SFX")
end
local HearKit = function(kit) if (PlaySound) then PlaySound(kit, "SFX") end end

-- Five by seven dots per digit, one number per row, the leftmost dot being 16.
local DIGITS = {
	["0"] = { 14, 17, 17, 17, 17, 17, 14 }, ["1"] = { 4, 12, 4, 4, 4, 4, 14 }, ["2"] = { 14, 17, 1, 6, 8, 16, 31 },
	["3"] = { 14, 17, 1, 6, 1, 17, 14 }, ["4"] = { 2, 6, 10, 18, 31, 2, 2 }, ["5"] = { 31, 16, 30, 1, 1, 17, 14 },
	["6"] = { 14, 16, 16, 30, 17, 17, 14 }, ["7"] = { 31, 1, 2, 4, 4, 8, 8 }, ["8"] = { 14, 17, 17, 14, 17, 17, 14 },
	["9"] = { 14, 17, 17, 15, 1, 1, 14 }
}

-- Date
---------------------------------------------------------------------
local Now = function()
	local now = ns.API.GetLocalDate()
	return now.year, now.month, now.day, now.hour or 12, now.min or 0, now.sec or 0
end

Play.IsNewYear = function(self)
	local _, month, day = Now()
	return (month == 12 and day == 31) or (month == 1 and day == 1)
end

-- Firework scene
---------------------------------------------------------------------
Engine.CreateFireworks = function(anchor)
	-- In the sky: over the world, behind every bar and window.
	local sky = CreateFrame("Frame", nil, anchor)
	sky:SetAllPoints(anchor)
	sky:SetFrameStrata("BACKGROUND")
	sky:SetFrameLevel(1)
	sky:EnableMouse(false)
	sky:Hide()
	local front = CreateFrame("Frame", nil, sky)
	front:SetAllPoints(anchor)
	front:SetFrameStrata("MEDIUM")
	front:EnableMouse(false)

	local scene = { Frame = sky, Front = front, Sparks = {}, Rockets = {}, Flashes = {}, Confetti = {}, Events = {} }
	local Pool = function(list, count, parent, file, layer, add)
		for index = 1, count do
			local texture = Engine.Sprite(parent, file, layer)
			if (add) then texture:SetBlendMode("ADD") end
			texture:SetAlpha(0)
			list[index] = { Texture = texture, Life = 0 }
		end
	end
	Pool(scene.Flashes, FLASHES, sky, "newyear-flash", "BACKGROUND", true)
	Pool(scene.Sparks, SPARKS, sky, "newyear-spark", "ARTWORK", true)
	Pool(scene.Rockets, ROCKETS, sky, "newyear-rocket", "OVERLAY")
	Pool(scene.Confetti, CONFETTI, front, "newyear-confetti", "ARTWORK")
	for index, scrap in ipairs(scene.Confetti) do
		-- One of the four scraps painted in the file.
		local left, top = index%2/2, math.floor(index/2)%2/2
		scrap.Texture:SetTexCoord(left, left+.5, top, top+.5)
	end

	local width, height = 1, 1
	local clock, pending, turn = 0, 0, { Sparks = 0, Rockets = 0, Flashes = 0, Confetti = 0 }
	local cursorX, cursorY

	-- The next free one, or the oldest that is not part of a number.
	local Next = function(kind)
		local list = scene[kind]
		local pick
		for _ = 1, #list do
			turn[kind] = turn[kind] % #list + 1
			local entry = list[turn[kind]]
			if (entry.Life <= 0) then return entry end
			if (not pick and not entry.GoalX) then pick = entry end
		end
		return pick or list[turn[kind]]
	end

	local Spark = function(x, y, speedX, speedY, life, size, color, drag, fall)
		local spark = Next("Sparks")
		spark.X, spark.Y, spark.SpeedX, spark.SpeedY = x, y, speedX, speedY
		spark.Life, spark.Whole, spark.Drag, spark.Fall = life, life, drag or 1.5, fall or .35
		spark.GoalX, spark.Wave, spark.Glitter = nil, nil, Roll(0, 6)
		spark.Texture:SetSize(size, size)
		spark.Texture:SetVertexColor(color[1], color[2], color[3])
		return spark
	end

	-- A shell bursts: a round one is a ball of sparks seen from the side.
	scene.Burst = function(_, x, y, kind, size)
		local color, second = PickColor(), PickColor()
		local flash = Next("Flashes")
		flash.X, flash.Y, flash.Life, flash.Whole = x, y, .35, .35
		flash.Texture:SetSize(260*size, 260*size)
		flash.Texture:SetVertexColor(color[1], color[2], color[3])
		if (scene.Loud) then
			Hear(Any(BOOMS), .13)
			if (kind == "willow" or math.random() < .25) then scene:At(.5, function() Hear(Any(CRACKLES), .3) end) end
		end
		local count = kind == "ring" and 40 or kind == "willow" and 60 or 70
		for index = 1, count do
			local angle, speed = Roll(0, 2*math.pi), 1
			if (kind == "ring") then
				angle = index/count*2*math.pi
			else
				local depth = Roll(-1, 1)
				speed = math.sqrt(1-depth*depth)*Roll(.88, 1.06)
			end
			if (kind == "willow") then
				Spark(x, y, math.cos(angle)*speed*190*size, math.sin(angle)*speed*190*size + 40, Roll(1.9, 2.9), Roll(14, 20), COLORS[1], 1.35, .5)
			else
				local tint = (kind == "double" and index%3 == 0) and second or color
				Spark(x, y, math.cos(angle)*speed*270*size, math.sin(angle)*speed*270*size, Roll(1.1, 1.7), Roll(17, 26), tint, 1.9, .28)
			end
		end
	end

	local KINDS = { "round", "double", "ring", "willow" }
	scene.Launch = function(_, x, share, kind)
		local rocket = Next("Rockets")
		rocket.X, rocket.Y = x or Roll(.12, .88)*width, -20
		local rise = (share or Roll(.55, .86))*height + 20
		-- Thrown so that it just comes to a halt at the height it bursts at.
		rocket.SpeedY = math.sqrt(2*GRAVITY*rise)
		rocket.SpeedX = Roll(-28, 28)
		rocket.Life, rocket.Kind = rocket.SpeedY/GRAVITY, kind or KINDS[math.floor(Roll(1, 4.999))]
		rocket.Trail, rocket.OnBurst = 0, nil
		rocket.Texture:SetSize(38, 38)
		if (scene.Loud and math.random() < .7) then Hear(Any(WHISTLES), .25) end
		return rocket
	end

	-- Sparks fly out from one point and hang in the sky as a number. With waves,
	-- the other colours run through it from left to right, one after another.
	scene.Write = function(_, text, x, y, tall, hold, color, waves)
		local step = tall/6
		local across = #text*6-1
		for index = 1, #text do
			local rows = DIGITS[text:sub(index, index)]
			for row = 1, 7 do
				for column = 0, 4 do
					if (rows and math.floor(rows[row]/2^(4-column))%2 == 1) then
						local spark = Spark(x, y, 0, 0, hold + Roll(.5, .9), step*1.35, color, 1.2, .5)
						spark.GoalX = x + ((index-1)*6 + column - (across-1)/2)*step
						spark.GoalY = y + (4-row)*step
						spark.Hold = hold
						spark.Wave = waves and (spark.GoalX-x)/tall*.9 or nil
					end
				end
			end
		end
	end

	-- The clock strikes twelve, and people cheer.
	scene.Midnight = function(_)
		HearKit(STRIKE)
		HearKit(CHEERS)
		local faction = UnitFactionGroup("player")
		local bell = not IsSecret(faction) and BELLS[faction] or BELLS.Neutral
		for toll = 0, TOLLS-1 do scene:At(toll*TOLL_EVERY, function() Hear(bell) end) end
	end

	scene.Pop = function(_, x, y, count, force)
		for _ = 1, count do
			local scrap = Next("Confetti")
			local color = PickColor()
			scrap.X, scrap.Y = x + Roll(-6, 6), y
			local angle = Roll(.2, math.pi-.2)
			scrap.SpeedX, scrap.SpeedY = math.cos(angle)*Roll(.3, 1)*force, math.sin(angle)*Roll(.4, 1)*force
			scrap.Life, scrap.Flutter, scrap.Pace, scrap.Resting = 26, Roll(0, 6), Roll(3, 7), nil
			scrap.Angle, scrap.Spin, scrap.Size = Roll(0, 6), Roll(-5, 5), Roll(10, 16)
			scrap.Texture:SetVertexColor(color[1], color[2], color[3])
		end
	end
	scene.Rain = function(_, count)
		for _ = 1, count do
			scene:Pop(Roll(0, width), height + Roll(10, 160), 1, 20)
		end
	end

	scene.At = function(_, seconds, action)
		scene.Events[#scene.Events+1] = { At = clock+seconds, Action = action }
	end

	local MoveSparks = function(step)
		for _, spark in ipairs(scene.Sparks) do
			if (spark.Life > 0) then
				spark.Life = spark.Life-step
				local texture, alpha = spark.Texture, nil
				if (spark.GoalX and spark.Whole-spark.Life < spark.Hold) then
					local pull = 1-math.exp(-7*step)
					spark.X, spark.Y = spark.X + (spark.GoalX-spark.X)*pull, spark.Y + (spark.GoalY-spark.Y)*pull
					alpha = .82 + .18*math.sin(clock*9 + spark.Glitter)
					if (spark.Wave) then
						local at = clock*3.2 - spark.Wave
						local color, share = COLORS[2 + math.floor(at/(2*math.pi))%(#COLORS-2)], (.5 - .5*math.cos(at))^2
						texture:SetVertexColor(GOLD[1] + (color[1]-GOLD[1])*share, GOLD[2] + (color[2]-GOLD[2])*share, GOLD[3] + (color[3]-GOLD[3])*share)
					end
				else
					local drag = math.exp(-spark.Drag*step)
					spark.SpeedX, spark.SpeedY = spark.SpeedX*drag, spark.SpeedY*drag - GRAVITY*spark.Fall*step
					spark.X, spark.Y = spark.X + spark.SpeedX*step, spark.Y + spark.SpeedY*step
					local left = spark.GoalX and spark.Life/(spark.Whole-spark.Hold) or spark.Life/spark.Whole
					-- Burns out with a crackle.
					alpha = math.min(1, left*2.4)*(left < .4 and .6 + .4*math.sin(clock*38 + spark.Glitter) or 1)
				end
				texture:SetPoint("CENTER", sky, "BOTTOMLEFT", spark.X, spark.Y)
				texture:SetAlpha(spark.Life > 0 and math.max(0, math.min(1, alpha)) or 0)
				if (spark.Life <= 0) then spark.GoalX = nil end
			end
		end
		for _, flash in ipairs(scene.Flashes) do
			if (flash.Life > 0) then
				flash.Life = flash.Life-step
				flash.Texture:SetPoint("CENTER", sky, "BOTTOMLEFT", flash.X, flash.Y)
				flash.Texture:SetAlpha(math.max(0, flash.Life/flash.Whole)*.55)
			end
		end
	end

	local MoveRockets = function(step)
		for _, rocket in ipairs(scene.Rockets) do
			if (rocket.Life > 0) then
				rocket.Life = rocket.Life-step
				rocket.SpeedY = rocket.SpeedY - GRAVITY*step
				rocket.X, rocket.Y = rocket.X + rocket.SpeedX*step, rocket.Y + rocket.SpeedY*step
				rocket.Trail = rocket.Trail+step
				if (rocket.Trail > .03) then
					rocket.Trail = 0
					Spark(rocket.X + Roll(-2, 2), rocket.Y-12, Roll(-14, 14), Roll(-70, -20), Roll(.35, .75), Roll(9, 14), COLORS[1], 1, .3)
				end
				if (rocket.Life <= 0) then
					rocket.Texture:SetAlpha(0)
					scene:Burst(rocket.X, rocket.Y, rocket.Kind, Roll(.8, 1.15))
					if (rocket.OnBurst) then rocket.OnBurst(rocket) end
				else
					rocket.Texture:SetPoint("CENTER", sky, "BOTTOMLEFT", rocket.X, rocket.Y)
					rocket.Texture:SetRotation(-math.atan(rocket.SpeedX/math.max(40, rocket.SpeedY)))
					rocket.Texture:SetAlpha(1)
				end
			end
		end
	end

	-- Scraps flutter down, lie on what has settled or the bottom of the screen, and
	-- scatter when the cursor sweeps past.
	local MoveConfetti = function(step)
		local x, y = GetCursorPosition()
		local pushX, pushY = 0, 0
		if (IsSecret(x) or IsSecret(y) or type(x) ~= "number") then
			cursorX = nil
		else
			local scale = anchor:GetEffectiveScale()
			x, y = x/scale, y/scale
			if (cursorX) then pushX, pushY = (x-cursorX)/step, (y-cursorY)/step end
			cursorX, cursorY = x, y
		end
		local pushing = pushX*pushX + pushY*pushY > 200*200
		local screen = Play.screen
		local ground = screen and screen.Frame:IsShown() and screen.Ground.Scale and screen.Ground
		for _, scrap in ipairs(scene.Confetti) do
			if (scrap.Life > 0) then
				scrap.Life = scrap.Life-step
				if (pushing and cursorX and (scrap.X-cursorX)^2 + (scrap.Y-cursorY)^2 < 70*70) then
					scrap.Resting = nil
					scrap.SpeedX = math.max(-420, math.min(420, pushX*.4)) + Roll(-40, 40)
					scrap.SpeedY = math.max(0, math.min(320, pushY*.4)) + Roll(40, 130)
				end
				if (not scrap.Resting) then
					local drag = math.exp(-2.4*step)
					scrap.SpeedX, scrap.SpeedY = scrap.SpeedX*drag, scrap.SpeedY*drag - GRAVITY*.7*step
					scrap.Flutter = scrap.Flutter + scrap.Pace*step
					scrap.X = scrap.X + (scrap.SpeedX + 34*math.sin(scrap.Flutter))*step
					scrap.Y = scrap.Y + scrap.SpeedY*step
					scrap.Angle = scrap.Angle + scrap.Spin*step
					local floor = (ground and ground:Surface(scrap.X-width/2) or 0) + 2
					if (scrap.Y <= floor and scrap.SpeedY < 0) then
						scrap.Y, scrap.Resting = floor, true
						scrap.Life = math.min(scrap.Life, 14)
					end
				end
				local texture = scrap.Texture
				-- Seen edge on and face on in turn while it tumbles.
				local tall = scrap.Resting and .45 or .25 + .75*math.abs(math.cos(scrap.Flutter*1.7))
				texture:SetSize(scrap.Size, scrap.Size*tall)
				texture:SetPoint("CENTER", front, "BOTTOMLEFT", scrap.X, scrap.Y)
				texture:SetRotation(scrap.Resting and 0 or scrap.Angle)
				texture:SetAlpha(math.max(0, math.min(1, scrap.Life/2)))
			end
		end
	end

	local Busy = function()
		if (#scene.Events > 0) then return true end
		for _, kind in ipairs({ "Rockets", "Sparks", "Confetti" }) do
			for _, entry in ipairs(scene[kind]) do if (entry.Life > 0) then return true end end
		end
		return false
	end

	local check = 0
	sky:SetScript("OnUpdate", function(_, elapsed)
		if (InCombatLockdown()) then return end
		pending = pending + elapsed
		if (pending < .012) then return end
		local step = math.min(pending, .1)
		pending = 0
		local w, h = Engine.Size(anchor)
		if (not w) then return end
		width, height = w, h
		clock = clock + step
		for index = #scene.Events, 1, -1 do
			local event = scene.Events[index]
			if (event.At <= clock) then
				table.remove(scene.Events, index)
				event.Action(scene)
			end
		end
		MoveRockets(step)
		MoveSparks(step)
		MoveConfetti(step)
		check = check + step
		if (check > 1) then
			check = 0
			if (not Busy()) then scene:Clear() end
		end
	end)

	scene.Open = function(self)
		local w, h = Engine.Size(anchor)
		if (w) then width, height = w, h end
		cursorX = nil
		sky:Show()
	end
	scene.Clear = function(self)
		self.Events, self.Showing, self.Loud, self.Asked = {}, nil, nil, nil
		for _, kind in ipairs({ "Sparks", "Rockets", "Flashes", "Confetti" }) do
			for _, entry in ipairs(self[kind]) do entry.Life, entry.GoalX = 0, nil; entry.Texture:SetAlpha(0) end
		end
		sky:Hide()
	end

	-- Counts down, one number a second, from what is left before midnight.
	scene.Countdown = function(self, seconds)
		self:Open()
		self.Showing, self.Loud = true, true
		local first = math.min(10, math.floor(seconds))
		for number = first, 1, -1 do
			self:At(seconds-number, function()
				-- A colour each, and gold for the last three.
				local last = number <= 3
				self:Write(tostring(number), width/2, height*.66, height*(last and .27 or .21), .62, last and GOLD or COLORS[12-number])
				HearKit(TICK)
			end)
		end
	end

	scene.Show = function(self, year)
		self:Open()
		self.Showing, self.Loud = true, true
		self:At(0, function()
			self:Midnight()
			self:Burst(width/2, height*.66, "willow", 1.3)
			self:Write(tostring(year), width/2, height*.66, height*.24, 8, GOLD, true)
			self:Rain(60)
		end)
		-- Slowly at first, faster towards the end, then everything at once.
		local at = 1.5
		while (at < SHOW-8) do
			self:At(at, function() self:Launch() end)
			at = at + Roll(.7, 1.3)*(1.6 - 1.1*at/SHOW)
		end
		for shot = 0, 24 do
			self:At(SHOW-7 + shot*.24, function() self:Launch(nil, Roll(.45, .88)) end)
		end
		for place = 1, 5 do
			self:At(SHOW+2, function() self:Launch(width*place/6, .8, "willow") end)
		end
		self:At(SHOW+4, function() self:Rain(CONFETTI); HearKit(CHEERS) end)
	end
	return scene
end

-- When
---------------------------------------------------------------------
Play.GetFireworks = function(self)
	if (not self.fireworks and UIParent and not InCombatLockdown()) then
		self.fireworks = Engine.CreateFireworks(UIParent)
	end
	return self.fireworks
end

local Allowed = function(self)
	return not InCombatLockdown() and self.season ~= nil and self:IsAnimated() and self:IsOn()
end

-- Counts whole seconds, so it waits for one to turn before it sets the countdown.
-- Someone who arrives with four seconds left gets four.
Play.WatchMidnight = function(self)
	self.midnightTimer = nil
	if (not Allowed(self)) then self.countdown, self.lastSecond = nil, nil return end
	local _, month, day, hour, minute, second = Now()
	if (month == 12 and day == 31 and hour == 23 and minute >= 58) then
		local left = (59-minute)*60 + 60-second
		if (left <= 11 and self.lastSecond and self.lastSecond ~= second and not self.countdown) then
			self.countdown = true
			local scene = self:GetFireworks()
			if (scene) then scene:Countdown(left) end
		end
		self.lastSecond = second
		self.midnightTimer = C_Timer.NewTimer(.05, function() self:WatchMidnight() end)
	else
		self:UpdateFireworks()
	end
end

Play.UpdateFireworks = function(self)
	if (InCombatLockdown()) then return end
	local scene = self.fireworks
	if (not Allowed(self)) then
		-- What was asked for goes on, in any season and with the switch off.
		if (scene and scene.Frame:IsShown() and not scene.Asked and not self.chosen) then scene:Clear() end
		return
	end
	if (self.screen) then self.screen.Party = self:IsNewYear() end
	local look = self.season.Look
	local year, month, day, hour, minute = Now()
	local global = ns.db and ns.db.global
	-- A test must not use up the real thing.
	local testing = ns.API.IsTestDate and ns.API.IsTestDate()
	local seen = testing and self.testSeen or not testing and global and global.newYearSeen
	if (month == 1 and day == 1 and hour == 0 and minute < CATCH_UP and global and seen ~= year) then
		-- Once per account and year, also when the interface is reloaded.
		if (testing) then self.testSeen = year else global.newYearSeen = year end
		self.countdown, self.lastSecond = nil, nil
		scene = self:GetFireworks()
		if (scene) then scene:Show(year) end
	elseif (month == 12 and day == 31 and hour == 23 and minute >= 57 and not self.midnightTimer) then
		-- The seasonal clock looks every 30 seconds; this one looks closer.
		if (minute == 57) then
			self.midnightTimer = C_Timer.NewTimer(1, function() self.midnightTimer = nil; self:UpdateFireworks() end)
		else
			self:WatchMidnight()
		end
	elseif ((self:IsNewYear() or look.Rockets) and self:GetOccasion() and not (scene and scene.Showing)) then
		-- A single rocket now and then for whoever is watching.
		local now = GetTime()
		if (not self.nextRocket or now >= self.nextRocket) then
			if (self.nextRocket) then
				scene = self:GetFireworks()
				if (scene) then scene:Open(); scene:Launch() end
			end
			self.nextRocket = now + Roll(20, 50)
		end
	end
end

-- The party hat goes off like a popper when the snowman is knocked over.
Engine.OnPartyHat = function(x, y)
	local scene = Play:GetFireworks()
	if (scene) then scene:Open(); scene:Pop(x, y, 40, 420) end
end

-- A short countdown and the whole show, on any day; again to stop it
-- (/azseason fireworks in Core/SeasonTest.lua, or /aznewyear).
Play.PreviewFireworks = function(self)
	local scene = self:GetFireworks()
	if (not scene or InCombatLockdown()) then return end
	if (scene.Frame:IsShown() and scene.Showing) then scene:Clear() return end
	local year, month = Now()
	scene:Clear()
	scene:Countdown(10.5)
	scene.Asked = true
	scene:At(10.5, function() scene:Show(month == 1 and year or year+1) end)
	if (self.screen) then self.screen.Party = true end
end

-- The date was moved: watch for midnight afresh.
Play.ForgetMidnight = function(self)
	if (self.midnightTimer) then self.midnightTimer:Cancel() end
	self.midnightTimer, self.lastSecond, self.countdown, self.testSeen, self.nextRocket = nil, nil, nil, nil, nil
end

_G["SLASH_AZERITEUINEWYEAR1"] = "/aznewyear"
SlashCmdList["AZERITEUINEWYEAR"] = function() Play:PreviewFireworks() end

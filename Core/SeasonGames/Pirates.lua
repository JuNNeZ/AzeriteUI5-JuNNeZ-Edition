-- Pirates' Day: to aim. Ships sail along the bottom of the screen. Hold the cannon and
-- point with the cursor: the direction and the distance set the shot, a dotted line shows
-- its first part. Two hits sink a ship; what floats up is a chest, and gold for every ledge.
local _, ns = ...
local Roll = ns.SeasonEngine.Roll
local PULL = 640
local REACH, POWER, DOTS = 260, 1050, 9

local Clamp = function(value, low, high)
	return math.max(low, math.min(high, value))
end

local DistanceSquared = function(x, y, dx, dy)
	local length = dx*dx+dy*dy
	local t = length > 0 and Clamp((x*dx+y*dy)/length, 0, 1) or 0
	return (x-t*dx)^2+(y-t*dy)^2
end

local Gust = function(stage, thing, reach, step)
	if (not stage.CursorX or stage.Speed < 165) then return 0 end
	local distance = DistanceSquared(thing.X-stage.CursorX, thing.Y-stage.CursorY, -stage.MoveX*step, -stage.MoveY*step)
	return math.max(0, 1-math.sqrt(distance)/reach)*math.min(1, step*7)
end

local Drift = function(stage, item, step)
	local gust = Gust(stage, item, item.Reach or 48, step)
	if (gust == 0) then return end
	item.SpeedX = Clamp(item.SpeedX+stage.MoveX*gust*.58, -340, 340)
	item.SpeedY = Clamp(math.max(item.SpeedY+stage.MoveY*gust*.42, 155*gust), -220, 220)
	item.Resting = nil
end

local Aim = function(stage, cannon)
	local x, y = (stage.CursorX or cannon.X)-cannon.X, math.max(6, (stage.CursorY or cannon.Y)-cannon.Y)
	local far = math.sqrt(x*x + y*y)
	return x/far, y/far, math.min(1, far/REACH)*POWER, far
end

local Smoke = function(stage, x, y, count, vx, vy)
	for _ = 1, count do
		stage:Add({ Art = "pirates-smoke", Smoke = true, X = x+Roll(-4, 4), Y = y+Roll(-4, 4), Size = 35, Alpha = .78, Layer = 5,
			SpeedX = vx+Roll(-58, 58), SpeedY = vy+Roll(7, 42), Spin = Roll(-1.7, 1.7), Weight = -.07,
			Drag = 1.8, Life = Roll(.65, 1.4), Fade = .72, Reach = 65,
			Update = function(self, step)
				self.Size = 35+self.Age*43
				Drift(stage, self, step)
			end })
	end
end

local Chest = function(stage, x)
	local chest = stage:Add({ Art = "pirates-chest", X = x, Y = stage:Floor(x)-30, Size = 62, Fixed = true, Take = "tap", Layer = 3, Life = 40, Fade = 2,
		Offset = 0, Update = function(self, step)
		local gust = Gust(stage, self, 52, step)
		self.Offset = Clamp(self.Offset*math.exp(-3.2*step)+stage.MoveX*gust*.075, -24, 24)
		self.X = Clamp(x+self.Offset, 34, stage.Width-34)
		local rise = math.min(1, self.Age/1.05)
		self.Y = stage:Floor(self.X)+26-56*(1-rise)^2+math.sin(self.Age*3.4)*2.6
		self.Angle = .09*math.sin(self.Age*3.2)-self.Offset*.008
	end })
	chest.OnTap = function(self)
		stage:Scatter(self.X, self.Y+10, 34, 620)
		stage:Burst(self.X, self.Y+16, 14, "newyear-spark", { Glow = true, Size = 18, Tints = { { 1, .85, .4 } } })
		for _ = 1, 10 do
			stage:Add({ Art = "pirates-near", X = self.X+Roll(-12, 12), Y = self.Y+13, Size = Roll(12, 19), Layer = 4,
				SpeedX = Roll(-115, 115), SpeedY = Roll(100, 230), Spin = Roll(-8, 8), Weight = .64,
				Lands = true, Foot = 4, Bounce = .47, Life = Roll(1.7, 2.8), Fade = .6,
				Update = function(coin, step) Drift(stage, coin, step) end })
		end
		stage:Dismiss(self, 1)
	end
end

local Ship = function(stage)
	local left = math.random() < .5
	local direction = left and 1 or -1
	local size, speed = Roll(120, 180), Roll(38, 66)
	local ship = stage:Add({ Art = "pirates-ship", Size = size, X = left and -size*.6 or stage.Width+size*.6, Y = 0, Fixed = true, Layer = -4,
		Flip = not left, Hull = 2, Ship = true, Heave = 0, HeaveSpeed = 0, Rock = 0, RockSpeed = 0, Wake = 0 })
	ship.Update = function(self, step)
		if (self.Hull > 0) then
			self.X = self.X + direction*speed*step
			self.HeaveSpeed = (self.HeaveSpeed-self.Heave*27*step)/(1+5*step)
			self.Heave = self.Heave+self.HeaveSpeed*step
			self.RockSpeed = (self.RockSpeed-self.Rock*31*step)/(1+4*step)
			self.Rock = self.Rock+self.RockSpeed*step
			self.Y = stage:Floor(Clamp(self.X, 0, stage.Width)) + size*.36 + 5*math.sin(stage.Clock*1.3) + self.Heave
			self.Angle = .05*math.sin(stage.Clock*1.1 + size)+self.Rock
			self.Wake = self.Wake-step
			if (self.Wake <= 0 and self.X > 0 and self.X < stage.Width) then
				self.Wake = .24
				stage:Add({ Art = "pirates-smoke", X = self.X-direction*size*.43, Y = self.Y-size*.32,
					Size = 55, Tall = 18, SpeedX = -direction*22, SpeedY = 3, Alpha = .56, Tint = { .51, .77, .87 },
					Weight = 0, Drag = 1.1, Layer = -5, Life = 1, Fade = .9,
					Update = function(wake, step) Drift(stage, wake, step) end })
			end
			if (self.X < -size or self.X > stage.Width+size) then stage:Remove(self) end
		else
			-- Down by the bow.
			self.Angle = self.Angle - direction*(.12+self.AgeOfWreck*.19)*step
			self.Y = self.Y - size*(.11+self.AgeOfWreck*.19)*step
			self.X = self.X+direction*speed*.21*math.exp(-self.AgeOfWreck)*step
			self.AgeOfWreck = self.AgeOfWreck+step
		end
	end
	ship.Hit = function(self, ball)
		self.Hull = self.Hull-1
		self.HeaveSpeed = -28-Clamp(math.abs(ball.SpeedY)*.10, 0, 50)
		self.RockSpeed = Clamp(-ball.SpeedX*.002+(ball.X-self.X)*.013, -2.35, 2.35)
		Smoke(stage, ball.X, ball.Y, 7, ball.SpeedX*.085, 15)
		for _ = 1, 9 do
			stage:Add({ Art = "pirates-plank", X = ball.X+Roll(-6, 6), Y = ball.Y+Roll(-4, 8), Size = Roll(14, 28), Layer = 4,
				SpeedX = Clamp(ball.SpeedX*.24+Roll(-155, 155), -300, 300), SpeedY = Roll(65, 209), Spin = Roll(-8, 8),
				Weight = .68, Drag = .48, Lands = true, Bounce = .26, Rub = 7, Foot = 3, Life = Roll(2.2, 4), Fade = .8,
				Update = function(plank, step) Drift(stage, plank, step) end })
		end
		if (self.Hull > 0) then return end
		self.AgeOfWreck = 0
		stage:Dismiss(self, 3)
		self.Fade = 1.5
		local x = stage:Beside(self.X/stage.Width)
		stage:After(3, function() Chest(stage, x) end)
	end
end

local HitShip = function(stage, ball)
	for _, ship in ipairs(stage.Things) do
		if (ship.Ship and ship.Hull > 0) then
			local w, h = ship.Size*.40, ship.Size*.43
			if (DistanceSquared((ship.X-ball.FromX)/w, (ship.Y-ship.Size*.08-ball.FromY)/h,
				(ball.X-ball.FromX)/w, (ball.Y-ball.FromY)/h) < 1) then
				ship:Hit(ball)
				stage:Remove(ball)
				return true
			end
		end
	end
end

local Fire = function(stage, cannon)
	local x, y, power, far = Aim(stage, cannon)
	if (far < 34) then return end
	local muzzleX, muzzleY = cannon.X+x*46, cannon.Y+y*46
	Smoke(stage, muzzleX, muzzleY, 7, x*124, y*104)
	stage:Burst(muzzleX, muzzleY, 6, "newyear-spark", { Glow = true, Size = 14, Force = 83,
		Up = 34, Life = .34, Tints = { { 1, .65, .28 }, { 1, .88, .52 } } })
	cannon.Kick, cannon.KickSpeed = 4, 110+power*.055
	stage:Add({ Art = "pirates-ball", Size = 22, X = muzzleX, Y = muzzleY, FromX = muzzleX, FromY = muzzleY,
		SpeedX = x*power, SpeedY = y*power, Rolls = true, Lands = true, Layer = 4, Life = 8, Walls = false,
		Update = function(ball)
			if (HitShip(stage, ball)) then return end
			ball.FromX, ball.FromY = ball.X, ball.Y
		end,
		OnLand = function(ball, ledge, speed)
			if (HitShip(stage, ball)) then return true end
			if (ledge ~= stage.Scene.Ground and not ball.Bounced and speed > 110) then
				ball.Bounced, ball.SpeedY, ball.SpeedX = true, speed*.47, ball.SpeedX*.72
				stage:Burst(ball.X, ball.Y, 4, "newyear-spark", { Glow = true, Size = 11, Life = .35, Tints = { { 1, .74, .36 } } })
				return true
			end
			for _ = 1, 10 do stage.Scene.Puff(ball.X, ball.Y, Roll(-90, 90), Roll(60, 190)) end
			stage:Remove(ball)
			return true
		end })
end

ns.SeasonGames.pirates = {
	Begin = function(stage)
		local cannon
		stage:Add({ Art = "pirates-carriage", Size = 74, Fixed = true, Layer = 3, Update = function(self) self.X = stage:Clearing(); self.Y = stage:Floor(self.X)+22 end })
		cannon = stage:Add({ Art = "pirates-cannon", Size = 104, Fixed = true, Layer = 2, Take = "hold", Reach = 44,
			Angle = -.7, Kick = 0, KickSpeed = 0, Update = function(self, step)
			self.KickSpeed = (self.KickSpeed-self.Kick*120*step)/(1+13*step)
			self.Kick = Clamp(self.Kick+self.KickSpeed*step, -3, 15)
			-- Painted pointing up; a shot pushes it back into the carriage.
			self.X = stage:Clearing() + math.sin(self.Angle)*self.Kick
			self.Y = stage:Floor(stage:Clearing()) + 42 - math.cos(self.Angle)*self.Kick
		end })
		cannon.OnHold = function(self)
			local x, y = Aim(stage, self)
			self.Angle = -math.atan2(x, y)
		end
		cannon.OnDrop = function(self) Fire(stage, self) end
		for dot = 1, DOTS do
			stage:Add({ Art = "newyear-spark", Size = 18-dot, Fixed = true, Glow = true, Layer = 5, Alpha = 0, Update = function(self)
				self.Alpha = stage.Held == cannon and 1-dot/(DOTS+2) or 0
				if (self.Alpha == 0) then return end
				local x, y, power = Aim(stage, cannon)
				local time = dot*.07
				self.X, self.Y = cannon.X + x*46 + x*power*time, cannon.Y + y*46 + y*power*time - PULL/2*time*time
			end })
		end
	end,
	Update = function(stage)
		local ships = 0
		for _, thing in ipairs(stage.Things) do if (thing.Ship) then ships = ships+1 end end
		if (ships < 2 and stage:Due("ship", 11, 1)) then Ship(stage) end
	end,
	Finale = function(stage)
		for place = 1, 4 do stage:After(place*.6, function() Chest(stage, stage:Beside((place-.5)/4)) end) end
	end
}

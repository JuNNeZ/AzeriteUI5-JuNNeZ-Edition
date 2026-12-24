-- Pirates' Day: to aim. Ships sail along the bottom of the screen. Hold the cannon and
-- point with the cursor: the direction and the distance set the shot, a dotted line shows
-- its first part. Two hits sink a ship; what floats up is a chest, and gold for every ledge.
local _, ns = ...
local Roll = ns.SeasonEngine.Roll
local PULL = 640
local REACH, POWER, DOTS = 260, 1050, 9

local Aim = function(stage, cannon)
	local x, y = (stage.CursorX or cannon.X)-cannon.X, math.max(6, (stage.CursorY or cannon.Y)-cannon.Y)
	local far = math.sqrt(x*x + y*y)
	return x/far, y/far, math.min(1, far/REACH)*POWER, far
end

local Smoke = function(stage, x, y, count)
	stage:Burst(x, y, count, "pirates-smoke", { Size = 38, Weight = -.05, Force = 90, Up = 20, Life = 1.4 })
end

local Chest = function(stage, x)
	local chest = stage:Add({ Art = "pirates-chest", X = x, Y = stage:Floor(x)-30, Size = 62, Fixed = true, Take = "tap", Layer = 3, Life = 40, Fade = 2, Update = function(self)
		self.Y = math.min(stage:Floor(self.X)+26, self.Y+.8) + .5*math.sin(stage.Clock*2)
		self.Angle = .08*math.sin(stage.Clock*1.6)
	end })
	chest.OnTap = function(self)
		stage:Scatter(self.X, self.Y+10, 34, 620)
		stage:Burst(self.X, self.Y+16, 14, "newyear-spark", { Glow = true, Size = 18, Tints = { { 1, .85, .4 } } })
		stage:Dismiss(self, 1)
	end
end

local Ship = function(stage)
	local left = math.random() < .5
	local size, speed = Roll(120, 180), Roll(38, 66)
	local ship = stage:Add({ Art = "pirates-ship", Size = size, X = left and -size*.6 or stage.Width+size*.6, Y = 0, Fixed = true, Layer = -4, Flip = not left, Hull = 2, Ship = true })
	ship.Update = function(self, step)
		if (self.Hull > 0) then
			self.X = self.X + (left and 1 or -1)*speed*step
			self.Y = stage:Floor(math.max(0, math.min(stage.Width, self.X))) + size*.36 + 5*math.sin(stage.Clock*1.3)
			self.Angle = .05*math.sin(stage.Clock*1.1 + size)
			if (self.X < -size or self.X > stage.Width+size) then stage:Remove(self) end
		else
			-- Down by the bow.
			self.Angle = self.Angle + (left and -.3 or .3)*step
			self.Y = self.Y - size*.3*step
		end
	end
	ship.Hit = function(self)
		self.Hull = self.Hull-1
		Smoke(stage, self.X, self.Y, 8)
		stage:Burst(self.X, self.Y, 10, "pirates-plank", { Size = 24, Force = 260, Up = 150, Weight = 1 })
		if (self.Hull > 0) then return end
		stage:Dismiss(self, 3)
		self.Fade = 1.5
		local x = stage:Beside(self.X/stage.Width)
		stage:After(3, function() Chest(stage, x) end)
	end
end

local Fire = function(stage, cannon)
	local x, y, power, far = Aim(stage, cannon)
	if (far < 34) then return end
	Smoke(stage, cannon.X + x*46, cannon.Y + y*46, 7)
	cannon.Kick = 1
	stage:Add({ Art = "pirates-ball", Size = 22, X = cannon.X + x*46, Y = cannon.Y + y*46, SpeedX = x*power, SpeedY = y*power, Rolls = true, Lands = true, Layer = 4, Life = 8, Walls = false,
		Update = function(ball)
			for _, ship in ipairs(stage.Things) do
				if (ship.Ship and ship.Hull > 0 and math.abs(ball.X-ship.X) < ship.Size*.36 and math.abs(ball.Y-ship.Y) < ship.Size*.38) then
					ship:Hit()
					return stage:Remove(ball)
				end
			end
		end,
		OnLand = function(ball)
			for _ = 1, 10 do stage.Scene.Puff(ball.X, ball.Y, Roll(-90, 90), Roll(60, 190)) end
			stage:Remove(ball)
			return true
		end })
end

ns.SeasonGames.pirates = {
	Begin = function(stage)
		local cannon
		stage:Add({ Art = "pirates-carriage", Size = 74, Fixed = true, Layer = 3, Update = function(self) self.X = stage:Clearing(); self.Y = stage:Floor(self.X)+22 end })
		cannon = stage:Add({ Art = "pirates-cannon", Size = 104, Fixed = true, Layer = 2, Take = "hold", Reach = 44, Angle = -.7, Kick = 0, Update = function(self, step)
			self.Kick = math.max(0, self.Kick-step*3)
			-- Painted pointing up; a shot pushes it back into the carriage.
			self.X = stage:Clearing() + math.sin(self.Angle)*self.Kick*12
			self.Y = stage:Floor(stage:Clearing()) + 42 - math.cos(self.Angle)*self.Kick*12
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

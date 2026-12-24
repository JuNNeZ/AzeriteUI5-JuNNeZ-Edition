-- Brewfest: balance. The health bar is the counter. Hold the keg to pour and let go at
-- the brim, not over it, then send the mug along the bar so that it stops on the mat at
-- the other end. After a few good ones you start to see pink elekks.
local _, ns = ...
local Roll = ns.SeasonEngine.Roll
local POUR, NEAR = .55, 34 -- brims per second; how close to the mat counts
local PARADE = 8

local Spill = function(stage, x, y, count)
	stage:Burst(x, y, count, "brewfest-foam", { Size = 17, Weight = .7, Force = 130, Up = 60 })
end

local Elekk = function(stage, alpha, delay)
	stage:After(delay or 0, function()
		local left = math.random() < .5
		local elekk = stage:Add({ Art = "brewfest-elekk", Size = 96, X = left and -60 or stage.Width+60, Fixed = true, Flip = not left, Alpha = alpha, Layer = 6, Take = "tap", Hop = 0 })
		elekk.Update = function(self, step)
			self.X = self.X + (left and 1 or -1)*62*step
			self.Hop = math.max(0, self.Hop-step*1.6)
			self.Y = stage:Floor(math.max(0, math.min(stage.Width, self.X))) + 40 + 4*math.abs(math.sin(self.Age*5)) + 90*4*self.Hop*(1-self.Hop)
			self.Angle = .05*math.sin(self.Age*5)
			if (self.X < -70 or self.X > stage.Width+70) then stage:Remove(self) end
		end
		-- Befriended, it is real for a moment.
		elekk.OnTap = function(self)
			if (self.Hop > 0) then return end
			self.Hop, self.Alpha = 1, 1
			stage:Burst(self.X, self.Y+40, 8, "love-near", { Tints = { { 1, .6, .8 } }, Weight = -.05, Size = 16 })
		end
	end)
end

local Served = function(stage, mug)
	local kept, state = stage:Kept(), stage.State
	mug.Served, mug.Take = true, nil
	-- Full to the brim counts for more than half a mug.
	local good = mug.Fill > .78
	Spill(stage, mug.X, mug.Y+20, good and 12 or 4)
	stage:Dismiss(mug, 2.5)
	mug.Fade = .8
	if (not good) then return end
	kept.Mugs = (kept.Mugs or 0)+1
	state.Mugs = (state.Mugs or 0)+1
	stage:Burst(mug.X, mug.Y+20, 10, "newyear-spark", { Glow = true, Size = 18, Tints = { { 1, .85, .4 } } })
	if (state.Mugs%PARADE == 0) then
		stage.Game.Finale(stage)
	elseif (state.Mugs >= 2) then
		Elekk(stage, math.min(.8, .15 + state.Mugs*.1))
	end
end

local Mug = function(stage)
	local state = stage.State
	local mug = stage:Add({ Art = "brewfest-mug", Size = 46, Foot = 21, Fixed = true, Layer = 3, Rise = .3, Fill = 0, Lands = true, Rub = 1.15, Bounce = .1 })
	state.Mug = mug
	-- The beer behind the glass, and its head.
	stage:Add({ Color = { .93, .62, .14 }, Size = 24, Fixed = true, Layer = 1, Of = mug, Update = function(self)
		self.Tall = math.max(.1, 32*math.min(1, mug.Fill))
		self.X, self.Y, self.Angle = mug.X-4, mug.Y-17+self.Tall/2, 0
		self.Alpha = mug.Life and math.min(1, mug.Life/.8) or 1
	end })
	stage:Add({ Art = "brewfest-foam", Size = 32, Tall = 18, Fixed = true, Layer = 2, Of = mug, Update = function(self)
		self.X, self.Y = mug.X-4, mug.Y-17+32*math.min(1.15, mug.Fill)
		self.Alpha = mug.Life and math.min(1, mug.Life/.8) or math.min(1, mug.Fill*5)
	end })
	mug.OnHold = function(self)
		-- It stays on the counter, near the tap: it has to be sent, not carried.
		local bar, left, right = stage:Counter()
		self.X = math.max(left+30, math.min(left+(right-left)*.35, self.X))
		self.Y = (bar:SurfaceAt(self.X) or self.Y-21)+21
		self.SpeedY = 0
	end
	mug.OnDrop = function(self)
		self.SpeedX, self.SpeedY, self.Sent = math.max(-200, math.min(900, self.SpeedX)), 0, stage.Clock
	end
	mug.OnLand = function(self, ledge, speed)
		if (ledge == stage:Counter() or speed < 230) then return end
		-- Off the end and onto the floor.
		stage:Burst(self.X, self.Y, 9, "brewfest-shard", { Size = 17, Weight = 1, Force = 210 })
		Spill(stage, self.X, self.Y, 10)
		stage:Remove(self)
		return true
	end
	mug.Update = function(self)
		local bar, left, right = stage:Counter()
		if (self.Fixed) then
			self.X = left+74
			self.Y = (bar:SurfaceAt(self.X) or 60)+21
		elseif (self.Sent and not self.Served and self ~= stage.Held and self.Resting and self.SpeedX == 0 and stage.Clock-self.Sent > .3) then
			self.Sent = nil
			if (math.abs(self.X - state.Mat.X) < NEAR) then Served(stage, self) end
		end
	end
end

ns.SeasonGames.brewfest = {
	Begin = function(stage)
		local state = stage.State
		local keg = stage:Add({ Art = "brewfest-keg", Size = 82, Fixed = true, Layer = 0, Take = "hold", Reach = 38, Update = function(self)
			local bar, left = stage:Counter()
			self.X = left+30
			self.Y = (bar:SurfaceAt(self.X) or 60)+62
		end })
		keg.OnHold = function(self, step)
			local mug = state.Mug
			if (not mug or mug.Gone or not mug.Fixed) then return end
			mug.Fill = mug.Fill + POUR*step
			self.Angle = .03*math.sin(stage.Clock*40)
			stage:Add({ Color = { .95, .68, .2 }, Size = 4, Tall = 30, X = mug.X-4, Y = mug.Y+24, Fixed = true, Layer = 2, Life = .05, Fade = .01 })
			if (mug.Fill > 1.12 and stage:Due("spill", .08)) then Spill(stage, mug.X, mug.Y+18, 2) end
		end
		keg.OnDrop = function(self)
			self.Angle = 0
			local mug = state.Mug
			if (not mug or mug.Gone or not mug.Fixed or mug.Fill < .15) then return end
			-- Poured over the brim, a good part of it is on the bar.
			if (mug.Fill > 1.12) then mug.Fill = .6 end
			mug.Fixed, mug.Take = nil, true
		end
		state.Mat = stage:Add({ Art = "brewfest-mat", Size = 62, Tall = 20, Fixed = true, Layer = -1, Update = function(self)
			local bar, left, right = stage:Counter()
			self.X = left + (right-left)*.84
			self.Y = (bar:SurfaceAt(self.X) or 60)+3
		end })
		Mug(stage)
	end,
	Update = function(stage)
		local mug = stage.State.Mug
		if ((mug.Gone or mug.Served) and stage:Due("mug", .1, .9)) then
			stage.Timers.mug = nil
			Mug(stage)
		end
	end,
	Finale = function(stage)
		for index = 1, 6 do Elekk(stage, .9, index*.9) end
	end
}

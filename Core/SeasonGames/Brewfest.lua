-- Brewfest: balance. The health bar is the counter. Hold the keg to pour and let go at
-- the brim, not over it, then send the mug along the bar so that it stops on the mat at
-- the other end. After a few good ones you start to see pink elekks.
local _, ns = ...
local Roll = ns.SeasonEngine.Roll
local POUR, NEAR = .55, 34 -- brims per second; how close to the mat counts
local PARADE = 8
local Clamp = function(value, low, high)
	return math.max(low, math.min(high, value))
end

local Sweep = function(stage, drop, step)
	if (not stage.CursorX or stage.Speed < 165) then return end
	local dx, dy = -stage.MoveX*step, -stage.MoveY*step
	local x, y = drop.X-stage.CursorX, drop.Y-stage.CursorY
	local t = Clamp((x*dx+y*dy)/(dx*dx+dy*dy), 0, 1)
	local reach = math.sqrt((x-t*dx)^2+(y-t*dy)^2)
	local force = math.max(0, 1-reach/42)*math.min(1, step*7)
	if (force == 0) then return end
	drop.SpeedX = Clamp(drop.SpeedX+stage.MoveX*force*.65, -245, 245)
	drop.SpeedY = Clamp(math.max(drop.SpeedY+stage.MoveY*force*.45, 205*force), -220, 220)
	drop.Resting = nil
end

local Spray = function(stage, x, y, count, art, vx)
	for _ = 1, count do
		local foam = art == "brewfest-foam"
		stage:Add({ Art = art, Size = Roll(foam and 8 or 10, foam and 19 or 18), X = x+Roll(-4, 4), Y = y,
			SpeedX = (vx or 0)*.35+Roll(-105, 105), SpeedY = Roll(38, 168), Spin = Roll(-6, 6), Layer = 4,
			Weight = foam and .44 or .9, Drag = foam and 2 or .65, Lands = true, Bounce = .26, Rub = 7,
			Foot = 2, Life = Roll(.85, 2.45), Fade = .55,
			Update = function(drop, step) Sweep(stage, drop, step) end })
	end
end

local Spill = function(stage, x, y, count, vx)
	Spray(stage, x, y, count, "brewfest-foam", vx)
end

local Elekk = function(stage, alpha, delay)
	stage:After(delay or 0, function()
		local left = math.random() < .5
		local direction = left and 1 or -1
		local elekk = stage:Add({ Art = "brewfest-elekk", Size = 96, X = left and -60 or stage.Width+60, Fixed = true,
			Flip = not left, Alpha = alpha, Layer = 6, Take = "tap", Hop = 0, HopSpeed = 0, Squash = 0 })
		elekk.Update = function(self, step)
			self.X = self.X+direction*(62+(self.Hop > 0 and 30 or 0))*step
			if (self.Hop > 0 or self.HopSpeed > 0) then
				self.HopSpeed = self.HopSpeed-720*step
				self.Hop = self.Hop+self.HopSpeed*step
				if (self.Hop <= 0) then
					self.Hop, self.HopSpeed, self.Squash = 0, 0, 12
				end
			end
			self.Squash = self.Squash*math.exp(-13*step)
			local stride = math.sin(self.Age*7)
			self.Tall, self.Wide = 96-self.Squash+2*stride, 1+self.Squash*.008
			self.Y = stage:Floor(Clamp(self.X, 0, stage.Width))+40+(self.Tall-96)*.46+4*math.abs(stride)+self.Hop
			self.Angle = direction*(self.Hop > 0 and Clamp(self.HopSpeed*.001, -.20, .20) or stride*.045)
			if (self.X < -70 or self.X > stage.Width+70) then stage:Remove(self) end
		end
		-- Befriended, it is real for a moment.
		elekk.OnTap = function(self)
			if (self.Hop > 0 or self.HopSpeed > 0) then return end
			self.HopSpeed, self.Alpha = 302, 1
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
	local mug = stage:Add({ Art = "brewfest-mug", Size = 46, Foot = 21, Fixed = true, Layer = 3, Rise = .3, Fill = 0,
		Lands = true, Rub = 1.15, Bounce = .1, Slosh = 0, SloshSpeed = 0, LastSpeed = 0 })
	state.Mug = mug
	-- Five contiguous strips follow the liquid surface inside the clear glass.
	for strip = -2, 2 do
		stage:Add({ Color = { .82+(.08-strip*.018), .49+(.09-strip*.023), .10 }, Size = 4.23, Fixed = true, Layer = 1, Of = mug,
			Update = function(self)
				self.Tall = Clamp(31*mug.Fill+strip*mug.Slosh*.4, .1, 32)
				self.X, self.Y = mug.X-3.6+strip*4.18, mug.Y-17+self.Tall/2
				self.Alpha = (mug.Life and math.min(1, mug.Life/.8) or 1)*math.min(1, mug.Fill*16)
			end })
	end
	stage:Add({ Art = "brewfest-foam", Size = 24, Tall = 11, Fixed = true, Layer = 2, Of = mug, Update = function(self)
		self.X, self.Y = mug.X-3.6, mug.Y-17+31*math.min(1.04, mug.Fill)
		self.Angle = mug.Slosh*.039
		self.Alpha = (mug.Life and math.min(1, mug.Life/.8) or 1)*math.min(1, mug.Fill*5)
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
		Spray(stage, self.X, self.Y, 9, "brewfest-shard", self.SpeedX)
		Spill(stage, self.X, self.Y, 10, self.SpeedX)
		stage:Remove(self)
		return true
	end
	mug.Update = function(self, step)
		local bar, left, right = stage:Counter()
		local impulse = Clamp((self.SpeedX-self.LastSpeed)*.20, -93, 93)
		self.LastSpeed = self.SpeedX
		self.SloshSpeed = (self.SloshSpeed+impulse-self.Slosh*115*step)/(1+8*step)
		self.Slosh = Clamp(self.Slosh+self.SloshSpeed*step, -9, 9)
		self.Drip = math.max(0, (self.Drip or 0)-step)
		if (self.Drip == 0 and not self.Fixed and not self.Served and self.Fill > .84 and math.abs(self.Slosh) > 4) then
			self.Fill, self.Drip = self.Fill-.025, .14
			Spill(stage, self.X+(self.Slosh > 0 and 8 or -14), self.Y+14, 2, self.SpeedX)
		end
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
		stage:Add({ Color = { .96, .67, .23 }, Size = 3.5, Fixed = true, Layer = 2, Alpha = 0, Update = function(self)
			local mug = state.Mug
			self.Alpha = stage.Held == keg and mug and not mug.Gone and mug.Fixed and .88 or 0
			if (self.Alpha == 0) then return end
			local c, s = math.cos(keg.Angle), math.sin(keg.Angle)
			local tapX, tapY = keg.X+37.2*c+10.25*s, keg.Y+37.2*s-10.25*c
			local fillX, fillY = mug.X-3.6, mug.Y-15+30*math.min(1, mug.Fill)
			local dx, dy = tapX-fillX, tapY-fillY
			self.X, self.Y = (tapX+fillX)/2, (tapY+fillY)/2
			self.Tall, self.Angle = math.sqrt(dx*dx+dy*dy), -math.atan2(dx, dy)
			self.Size = 3.1+.55*math.sin(stage.Clock*29)
		end })
		keg.OnHold = function(self, step)
			local mug = state.Mug
			if (not mug or mug.Gone or not mug.Fixed) then return end
			mug.Fill = math.min(1.25, mug.Fill+POUR*step)
			self.Angle = .022*math.sin(stage.Clock*34)
			if (mug.Fill > 1.12 and stage:Due("spill", .08)) then Spill(stage, mug.X, mug.Y+18, 3) end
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

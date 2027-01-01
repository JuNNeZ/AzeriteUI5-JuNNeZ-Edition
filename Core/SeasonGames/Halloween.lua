-- Hallow's End: to rescue, the only one in a hurry. The Headless Horseman rides across and
-- sets the bars alight. Fires grow and spread. Buckets stand on the ground: throw the
-- water. All out, and he drops a pumpkin to smash, full of sweets.
local _, ns = ...
local Roll = ns.SeasonEngine.Roll
local MOST = 14
local RIDE_ATLAS, GALLOPS = { 2, 2 }, 1.55
local Clamp = function(value, low, high)
	return math.max(low, math.min(high, value))
end

local Distance = function(x, y, dx, dy)
	local length = dx*dx+dy*dy
	local t = length > 0 and Clamp((x*dx+y*dy)/length, 0, 1) or 0
	return math.sqrt((x-dx*t)^2+(y-dy*t)^2), t
end

local Gust = function(stage, thing, reach, step)
	if (not stage.CursorX or stage.Speed < 175) then return 0 end
	local distance = Distance(thing.X-stage.CursorX, thing.Y-stage.CursorY, -stage.MoveX*step, -stage.MoveY*step)
	return math.max(0, 1-distance/reach)
end

local Drift = function(stage, thing, step)
	if (stage.Held == thing) then return end
	local force = Gust(stage, thing, thing.Breeze or 46, step)*math.min(1, step*7)
	if (force == 0) then return end
	thing.SpeedX = Clamp(thing.SpeedX+stage.MoveX*force*.65, -430, 430)
	thing.SpeedY = Clamp(math.max(thing.SpeedY+stage.MoveY*force*.45, 205*force), -420, 580)
	thing.Resting = nil
end

local Spray = function(stage, art, x, y, count, vx, vy, water)
	for _ = 1, count do
		stage:Add({ Art = art, X = x+Roll(-9, 9), Y = y+Roll(-4, 8), Size = water and Roll(10, 21) or Roll(21, 33),
			SpeedX = vx+Roll(-88, 88), SpeedY = vy+Roll(18, 106), Spin = Roll(-3, 3), Layer = 4,
			Weight = water and .67 or -.065, Drag = water and .9 or 2.3, Lands = water, Bounce = .26, Rub = 7, Foot = 2,
			Tint = water and { .54, .82, 1 } or { .76, .9, .92 }, Alpha = water and .95 or .65,
			Life = water and Roll(.5, 1.3) or Roll(.7, 1.4), Fade = .5, Breeze = 62,
			Update = function(thing, step)
				if (not water) then thing.Size = thing.Size+step*23 end
				Drift(stage, thing, step)
			end })
	end
end

local Count = function(stage, mark)
	local count = 0
	for _, thing in ipairs(stage.Things) do if (thing[mark] and not thing.Gone) then count = count+1 end end
	return count
end

local Fire
Fire = function(stage, ledge, node)
	if (Count(stage, "Burning") >= MOST) then return end
	local wet = stage.State.Wet[ledge]
	if (wet and (wet[node] or 0) > stage.Clock) then return end
	local fire = stage:Add({ Art = "season-flame", Size = 10, Ledge = ledge, Node = node, Burning = true, Heat = .25,
		Layer = 1, Phase = Roll(0, 6), Next = Roll(6, 10), Lean = 0, Spark = Roll(.2, 1.1) })
	fire.Update = function(self, step)
		if (not self.Burning) then return end
		self.Heat = math.min(1, self.Heat + step*.12)
		self.Size = (24 + 34*self.Heat)*(1 + .08*math.sin(stage.Clock*14 + self.Phase))
		self.Lift = self.Size*.38
		local sway = Gust(stage, self, 72, step)*Clamp(stage.MoveX/570, -1, 1)
		local target = self.Size*(sway*.56+.07*math.sin(stage.Clock*8+self.Phase))
		self.Lean = self.Lean+(target-self.Lean)*(1-math.exp(-11*step))
		stage:Turn(self, (stage.Clock*5 + self.Phase)%1 < .5)
		self.Spark = self.Spark-step
		if (self.Spark <= 0 and not self.Hidden) then
			self.Spark = Roll(.64, 1.2)
			stage:Add({ Art = "newyear-spark", Glow = true, Tint = { 1, .53, .2 }, Size = Roll(8, 15),
				X = self.X+self.Lean*.55, Y = self.Y+self.Size*.18, SpeedX = self.Lean*2+Roll(-20, 20),
				SpeedY = Roll(28, 73), Weight = -.04, Life = Roll(.45, .95), Fade = .55, Layer = 3,
				Update = function(ember, step) Drift(stage, ember, step) end })
		end
		self.Next = self.Next-step
		if (self.Next <= 0) then
			-- To a neighbour on the same edge, or anywhere else.
			self.Next = Roll(7, 11)
			local reach = math.max(2, math.floor(ledge.Spec.Nodes*.12))
			local to = node + (math.random() < .5 and -reach or reach)
			if (to < 1 or to >= ledge.Spec.Nodes or ledge.Full[to] < ledge.Spec.Top*.3) then
				local other, at = stage:Spot()
				Fire(stage, other, at)
			else
				Fire(stage, ledge, to)
			end
		end
	end
end

local Smash = function(stage)
	local x = Roll(.35, .65)*stage.Width
	local pumpkin = stage:Add({ Art = "halloween-ball", Size = 118, X = x, Y = stage.Height+60, Lands = true, Bounce = .35,
		Weight = .8, Layer = 4, Take = "tap", Whole = 3, Squash = 0 })
	pumpkin.OnLand = function(self, _, speed)
		if (speed > 65) then self.Squash = math.max(self.Squash, Clamp(speed*.085, 0, 18)) end
	end
	pumpkin.Update = function(self, step)
		self.Squash = self.Squash*math.exp(-13*step)
		self.Tall, self.Wide = 118-self.Squash, 1+self.Squash*.005
		self.Foot = self.Tall*.42
	end
	pumpkin.OnTap = function(self)
		self.Whole = self.Whole-1
		stage:Burst(self.X, self.Y, 8, "halloween-piece", { Size = 22, Weight = 1, Force = 240 })
		self.SpeedY, self.Angle, self.Squash = 170, Roll(-.3, .3), 15
		if (self.Whole > 0) then return end
		stage:Burst(self.X, self.Y, 22, "halloween-piece", { Size = 30, Weight = 1, Force = 420, Up = 160 })
		for _ = 1, 26 do
			stage:Add({ Art = "halloween-candy", X = self.X + Roll(-20, 20), Y = self.Y, Size = Roll(20, 28), Lands = true, Rolls = true, Bounce = .4, Rub = 2, Weight = .8,
				SpeedX = Roll(-420, 420), SpeedY = Roll(120, 560), Tint = ({ { 1, .6, .3 }, { .8, .5, 1 }, { .6, 1, .5 }, { 1, .5, .6 } })[math.floor(Roll(1, 4.999))],
				Life = Roll(10, 16), Fade = 2, Take = true,
				Update = function(candy, step) Drift(stage, candy, step) end })
		end
		stage:Remove(self)
	end
end

local Bucket
Bucket = function(stage, place)
	local bucket = stage:Add({ Art = "halloween-bucket", Size = 50, X = stage:Beside(place), Y = 40, Take = true, Lands = true, Rise = .4, Layer = 5, Foot = 21 })
	local spill = function(self)
		-- Water carries part of the throw, so its effective splash extends in that direction.
		local vx, vy = Clamp(self.SpeedX*.20, -145, 145), Clamp(self.SpeedY*.14, -42, 105)
		local reach = Clamp(108+(self.ThrowSpeed or 200)*.05, 120, 151)
		Spray(stage, "newyear-spark", self.X, self.Y, 24, vx, vy, true)
		for _, fire in ipairs(stage.Things) do
			if (fire.Burning and not fire.Hidden) then
				local distance = Distance(fire.X-self.X, fire.Y-self.Y, vx*.19, vy*.14)
				if (distance < reach) then
					fire.Heat = fire.Heat - (1.34-distance/reach)
					Spray(stage, "pirates-smoke", fire.X, fire.Y, 3, vx*.16, 23, false)
					if (fire.Heat <= .12) then
						local wet = stage.State.Wet[fire.Ledge] or {}
						stage.State.Wet[fire.Ledge] = wet
						wet[fire.Node] = stage.Clock+6
						fire.Burning = nil
						stage:Dismiss(fire, .32)
					end
				end
			end
		end
		stage:Dismiss(self, .8)
		self.Thrown, self.Spin = nil, 9
		stage:After(1.4, function() Bucket(stage, place) end)
	end
	bucket.OnHold = function(self, step)
		local target = Clamp(-self.SpeedX*.0018, -.55, .55)
		self.Angle = self.Angle+(target-self.Angle)*(1-math.exp(-9*step))
	end
	bucket.OnTake = function(self)
		self.Thrown, self.Spin = nil, nil
	end
	bucket.OnDrop = function(self, speed)
		if (speed <= 200) then return end
		self.Thrown, self.ThrowSpeed = true, speed
		self.FromX, self.FromY = self.X, self.Y
		self.Spin = Clamp(-self.SpeedX*.010, -7, 7)
	end
	bucket.OnLand = function(self) if (self.Thrown) then spill(self) end end
	bucket.Update = function(self)
		if (not self.Thrown) then return end
		local dx, dy = self.X-self.FromX, self.Y-self.FromY
		for _, fire in ipairs(stage.Things) do
			if (fire.Burning and not fire.Hidden) then
				local distance, t = Distance(fire.X-self.FromX, fire.Y-self.FromY, dx, dy)
				if (distance < 44) then
					self.X, self.Y = self.FromX+dx*t, self.FromY+dy*t
					spill(self)
					return
				end
			end
		end
		self.FromX, self.FromY = self.X, self.Y
	end
end

local Ride = function(stage)
	local left, drops, landed = math.random() < .5, 0, 0
	local direction = left and 1 or -1
	stage.State.Riding = true
	stage:Add({ Art = "halloween-horseman-gallop", Atlas = RIDE_ATLAS, Cell = 0, Size = 200, X = left and -110 or stage.Width+110,
		Y = stage.Height*.72, Fixed = true, Flip = not left, Layer = 7, Update = function(self, step)
		self.X = self.X+direction*stage.Width*.24*step
		local cycle = (self.Age*GALLOPS)%1
		local stride = math.sin(cycle*2*math.pi)
		if (cycle < .30) then
			self.Cell = 0 -- extension
		elseif (cycle < .50) then
			self.Cell = 1 -- contact
		elseif (cycle < .80) then
			self.Cell = 2 -- gather
		else
			self.Cell = 3 -- push off
		end
		self.Y = stage.Height*.72+stride*3.5
		self.Angle = direction*.022*stride
		if (drops < 4 and self.Age > .8+drops*.9) then
			drops = drops+1
			local ledge, node = stage:Spot()
			local torch = stage:Add({ Art = "midsummer-ball", X = self.X, Y = self.Y, Size = 34, Layer = 6, Fixed = true,
				Update = function(flame, step)
					flame.Angle = flame.Angle+direction*step*4
					if (flame.Flight and stage:Due("torch-trail", .08)) then
						stage:Burst(flame.X, flame.Y, 1, "newyear-spark", { Glow = true, Size = 13, Force = 43, Life = .43,
							Tints = { { 1, .49, .19 } } })
					end
				end })
			stage:Fly(torch, function() return stage:Place(ledge, node) end, 1.1, 60, function()
				stage:Burst(torch.X, torch.Y, 8, "newyear-spark", { Glow = true, Size = 20, Tints = { { 1, .6, .2 } } })
				stage:Remove(torch)
				Fire(stage, ledge, node)
				landed = landed+1
				if (landed == 4) then stage.State.Riding = nil end
				stage.State.Alight, stage.State.Since = true, stage.Clock
			end)
		end
		if (self.X < -120 or self.X > stage.Width+120) then stage:Remove(self) end
	end })
end

ns.SeasonGames.halloween = {
	Begin = function(stage)
		stage.State.Wet = {}
		for _, place in ipairs({ .42, .58, .74 }) do Bucket(stage, place) end
		stage.State.Next = 2
	end,
	Update = function(stage)
		local state = stage.State
		if (state.Alight and not state.Riding) then
			if (Count(stage, "Burning") == 0) then
				state.Alight, state.Next = nil, stage.Clock+30
				Smash(stage)
			elseif (stage.Clock-state.Since > 75) then
				-- Nobody came. It burns out, and nothing is lost but the sweets.
				for _, thing in ipairs(stage.Things) do if (thing.Burning) then thing.Burning = nil; stage:Dismiss(thing, 2) end end
				state.Alight, state.Next = nil, stage.Clock+40
			end
		elseif (state.Next and stage.Clock > state.Next) then
			state.Next = nil
			Ride(stage)
		end
	end,
	Finale = function(stage)
		if (stage.State.Alight or stage.State.Riding) then Smash(stage) else stage.State.Next = nil; Ride(stage) end
	end
}

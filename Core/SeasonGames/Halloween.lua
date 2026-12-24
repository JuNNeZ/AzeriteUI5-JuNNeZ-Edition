-- Hallow's End: to rescue, the only one in a hurry. The Headless Horseman rides across and
-- sets the bars alight. Fires grow and spread. Buckets stand on the ground: throw the
-- water. All out, and he drops a pumpkin to smash, full of sweets.
local _, ns = ...
local Roll = ns.SeasonEngine.Roll
local MOST = 14

local Count = function(stage, mark)
	local count = 0
	for _, thing in ipairs(stage.Things) do if (thing[mark] and not thing.Gone) then count = count+1 end end
	return count
end

local Fire
Fire = function(stage, ledge, node)
	if (Count(stage, "Burning") >= MOST) then return end
	local fire = stage:Add({ Art = "season-flame", Size = 10, Ledge = ledge, Node = node, Burning = true, Heat = .25, Layer = 1, Phase = Roll(0, 6), Next = Roll(6, 10) })
	fire.Update = function(self, step)
		self.Heat = math.min(1, self.Heat + step*.12)
		self.Size = (24 + 34*self.Heat)*(1 + .08*math.sin(stage.Clock*14 + self.Phase))
		self.Lift = self.Size*.38
		stage:Turn(self, (stage.Clock*5 + self.Phase)%1 < .5)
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
	local pumpkin = stage:Add({ Art = "halloween-ball", Size = 118, X = x, Y = stage.Height+60, Lands = true, Bounce = .35, Weight = .8, Layer = 4, Take = "tap", Whole = 3 })
	pumpkin.OnTap = function(self)
		self.Whole = self.Whole-1
		stage:Burst(self.X, self.Y, 8, "halloween-piece", { Size = 22, Weight = 1, Force = 240 })
		self.SpeedY, self.Angle = 170, Roll(-.3, .3)
		if (self.Whole > 0) then return end
		stage:Burst(self.X, self.Y, 22, "halloween-piece", { Size = 30, Weight = 1, Force = 420, Up = 160 })
		for _ = 1, 26 do
			stage:Add({ Art = "halloween-candy", X = self.X + Roll(-20, 20), Y = self.Y, Size = Roll(20, 28), Lands = true, Rolls = true, Bounce = .4, Rub = 2, Weight = .8,
				SpeedX = Roll(-420, 420), SpeedY = Roll(120, 560), Tint = ({ { 1, .6, .3 }, { .8, .5, 1 }, { .6, 1, .5 }, { 1, .5, .6 } })[math.floor(Roll(1, 4.999))],
				Life = Roll(10, 16), Fade = 2, Take = true })
		end
		stage:Remove(self)
	end
end

local Bucket
Bucket = function(stage, place)
	local bucket = stage:Add({ Art = "halloween-bucket", Size = 50, X = stage:Beside(place), Y = 40, Take = true, Lands = true, Rise = .4, Layer = 5, Foot = 21 })
	local spill = function(self)
		-- A hard throw carries the water further around.
		local reach, any = 125, false
		for _ = 1, 26 do stage.Scene.Puff(self.X + Roll(-14, 14), self.Y + Roll(-6, 16), self.SpeedX*.35 + Roll(-150, 150), Roll(0, 190), true) end
		for _, fire in ipairs(stage.Things) do
			if (fire.Burning and (fire.X-self.X)^2 + (fire.Y-self.Y)^2 < reach*reach) then
				fire.Burning, any = nil, true
				stage:Dismiss(fire, .35)
				stage:Burst(fire.X, fire.Y, 4, "pirates-smoke", { Size = 26, Weight = -.12, Force = 40, Up = 40 })
			end
		end
		stage:Dismiss(self, .8)
		self.Thrown, self.Spin = nil, 9
		stage:After(1.4, function() Bucket(stage, place) end)
		return any
	end
	bucket.OnDrop = function(self, speed) if (speed > 200) then self.Thrown = true; self.Spin = self.SpeedX > 0 and -3 or 3 end end
	bucket.OnLand = function(self) if (self.Thrown) then spill(self) end end
	bucket.Update = function(self)
		if (not self.Thrown) then return end
		for _, fire in ipairs(stage.Things) do
			if (fire.Burning and (fire.X-self.X)^2 + (fire.Y-self.Y)^2 < 44*44) then spill(self) return end
		end
	end
end

local Ride = function(stage)
	local left, drops = math.random() < .5, 0
	stage.State.Riding = true
	stage:Add({ Art = "halloween-horseman", Size = 200, X = left and -110 or stage.Width+110, Y = stage.Height*.72, Fixed = true, Flip = not left, Layer = 7, Update = function(self, step)
		self.X = self.X + (left and 1 or -1)*stage.Width*.24*step
		self.Y = stage.Height*.7 + 26*math.abs(math.sin(self.Age*4.2))
		self.Angle = .07*math.sin(self.Age*8.4)
		if (drops < 4 and self.Age > .8+drops*.9) then
			drops = drops+1
			local ledge, node = stage:Spot()
			local torch = stage:Add({ Art = "midsummer-ball", X = self.X, Y = self.Y, Size = 34, Layer = 6, Fixed = true })
			stage:Fly(torch, function() return stage:Place(ledge, node) end, 1.1, 60, function()
				stage:Burst(torch.X, torch.Y, 8, "newyear-spark", { Glow = true, Size = 20, Tints = { { 1, .6, .2 } } })
				stage:Remove(torch)
				Fire(stage, ledge, node)
				stage.State.Riding, stage.State.Alight, stage.State.Since = nil, true, stage.Clock
			end)
		end
		if (self.X < -120 or self.X > stage.Width+120) then stage:Remove(self) end
	end })
end

ns.SeasonGames.halloween = {
	Begin = function(stage)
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

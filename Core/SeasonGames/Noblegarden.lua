-- Noblegarden: to look for. Grass grows on the interface with eggs hidden in it.
-- Part it with the cursor. Tap an egg and it goes to the basket; carry, roll or throw
-- it, and when two knock together the harder pushed one cracks. Furious ducks come for
-- the eggs nobody finds: shoo them, or throw something. Ten in the basket call the rabbit.
local _, ns = ...
local Roll = ns.SeasonEngine.Roll
local HIDDEN, BASKET = 6, 10
local COLORS = { { 1, .66, .76 }, { .62, .8, 1 }, { 1, .9, .5 }, { .7, .93, .66 }, { .84, .7, 1 }, { 1, .76, .52 } }
local SHELL = { Size = 13, Weight = .9, Force = 190 }
local DUCK_ATLAS = { 4, 2 }

local Rabbit = function(stage)
	local rabbit = stage:Add({ Art = "noblegarden-rabbit", Size = 84, X = -50, Y = 60, Fixed = true, Layer = 6 })
	local planted = 0
	rabbit.Update = function(self, step)
		self.X = self.X + 190*step
		local hop = self.Age*2.1 % 1
		self.Y = stage:Floor(self.X) + 38 + 70*4*hop*(1-hop)
		self.Angle = .35*(.5-hop)
		-- Flowers come up wherever it has been.
		if (self.X-planted > 34) then
			planted = self.X
			stage:Add({ Art = "noblegarden-near", X = self.X-30, Y = stage:Floor(self.X-30)+9, Size = Roll(22, 32), Tint = COLORS[math.floor(Roll(1, 6.999))],
				Fixed = true, Life = 16, Fade = 3, Rise = .4 })
		end
		if (self.X > stage.Width+60) then stage:Remove(self) end
	end
end

local Collect = function(stage, egg)
	egg.Take, egg.Hides = nil, nil
	local basket = stage.State.Basket
	stage:Fly(egg, function() return basket.X, basket.Y+12 end, .9, 130, function()
		stage:Remove(egg)
		local kept = stage:Kept()
		kept.Eggs = (kept.Eggs or 0)+1
		stage:Add({ Art = "noblegarden-ball", X = basket.X + (kept.Eggs%5-2)*11, Y = basket.Y + 10 + kept.Eggs%2*5, Size = 24, Tint = egg.Tint, Fixed = true, InBasket = true })
		stage:Burst(basket.X, basket.Y+20, 6, "noblegarden-near", { Tints = COLORS, Size = 14 })
		if (kept.Eggs < BASKET) then return end
		kept.Eggs = 0
		for _, thing in ipairs(stage.Things) do
			if (thing.InBasket) then thing.InBasket, thing.Fixed, thing.SpeedX, thing.SpeedY, thing.Life = nil, nil, Roll(-160, 160), Roll(260, 420), 2 end
		end
		Rabbit(stage)
	end)
end

local Crack = function(stage, egg)
	SHELL.Tints = { egg.Tint, { 1, 1, 1 } }
	stage:Burst(egg.X, egg.Y, 12, "noblegarden-piece", SHELL)
	stage:Remove(egg)
end

local Hide = function(stage)
	local ledge, node = stage:Spot()
	local egg = stage:Add({ Art = "noblegarden-ball", Size = 30, Tint = COLORS[math.floor(Roll(1, 6.999))], Ledge = ledge, Node = node, Lift = 10, Layer = -3, Hides = true,
		Take = true, Lands = true, Rolls = true, Bounce = .35, Rub = 1.1, Rise = 1 })
	egg.OnTake = function(self) self.Hides = nil end
	egg.OnTap = function(self) Collect(stage, self) end
	egg.OnDrop = function(self)
		local basket = stage.State.Basket
		if ((self.X-basket.X)^2 + (self.Y-basket.Y)^2 < 60*60) then Collect(stage, self) end
	end
	egg.OnLand = function(self, _, speed) if (speed > 620) then Crack(stage, self) return true end end
	for shift = -1, 1, 2 do
		-- Always some grass right in front of it.
		stage.State.Tuft(ledge, node, shift*7)
	end
end

local Duck = function(stage, egg)
	local fromLeft = math.random() < .5
	local duck = stage:Add({ Art = "noblegarden-duck-flight", Atlas = DUCK_ATLAS, Size = 62, X = fromLeft and -40 or stage.Width+40,
		Y = Roll(.55, .85)*stage.Height, Fixed = true, Walls = false, Layer = 7, Duck = true })
	local flap = 0
	local leave = function(self)
		self.Leaving, self.Fixed, self.Weight, self.SpeedY = true, nil, -.15, 150
		self.SpeedX = (self.X < stage.Width/2 and -1 or 1)*240
		self.Life = 6
	end
	duck.Scare = function(self)
		if (self.Scared) then return end
		self.Scared = true
		stage:Burst(self.X, self.Y, 9, "noblegarden-feather", { Size = 20, Weight = .15, Life = 2.4 })
		-- Whatever it held comes down again.
		if (self.Loot) then self.Loot.Fixed, self.Loot.Carrier, self.Loot.Take, self.Loot = nil, nil, true, nil end
		leave(self)
	end
	duck.Update = function(self, step)
		stage:Turn(self, (self.Leaving and self.SpeedX or egg.X-self.X) < 0)
		self.Angle = .12*math.sin(stage.Clock*11)
		flap = (flap + (self.Leaving and 5.1 or 3)*step)%1
		self.Cell = math.floor(flap*8)
		if (not self.Scared and stage:Away(self) < 75 and stage.Speed > 520) then self:Scare() return end
		if (self.Loot) then self.Loot.X, self.Loot.Y = self.X, self.Y-26 end
		if (self.Leaving) then
			if (self.Loot and (self.X < -50 or self.X > stage.Width+50)) then stage:Remove(self.Loot); self.Loot = nil end
			return
		end
		if (egg.Gone or not egg.Hides) then leave(self) return end
		local x, y = egg.X-self.X, egg.Y+24-self.Y
		local away = math.sqrt(x*x + y*y)
		if (away < 12) then
			egg.Hides, egg.Ledge, egg.Take, egg.Fixed, egg.Carrier, egg.Rise = nil, nil, nil, true, self, nil
			self.Loot = egg
			leave(self)
		else
			self.X, self.Y = self.X + x/away*120*step, self.Y + y/away*120*step + math.sin(stage.Clock*6)*.6
		end
	end
end

-- One list, filled anew each time.
local list = {}
local Eggs = function(stage)
	for index = #list, 1, -1 do list[index] = nil end
	for _, thing in ipairs(stage.Things) do if (thing.Rolls and not thing.Flight and not thing.Gone) then list[#list+1] = thing end end
	return list
end

ns.SeasonGames.noblegarden = {
	Begin = function(stage)
		stage.State.Tuft = function(ledge, node, shift)
			stage:Plant(1, "noblegarden-tuft", 46)
			local tuft = stage.Things[#stage.Things]
			tuft.Ledge, tuft.Node, tuft.Shift, tuft.Layer = ledge, node, shift, 1
		end
		stage:Plant(46, "noblegarden-tuft", 40)
		stage.State.Basket = stage:Add({ Art = "noblegarden-basket", Size = 84, Fixed = true, Layer = 1, Update = function(self)
			self.X = stage:Clearing()
			self.Y = stage:Floor(self.X)+30
		end })
		for _ = 1, HIDDEN do Hide(stage) end
	end,
	Update = function(stage)
		local eggs, hidden = Eggs(stage), {}
		for index, egg in ipairs(eggs) do
			if (egg.Hides) then hidden[#hidden+1] = egg end
			-- Egg tapping: the one with the most speed behind it gives way.
			for other = index+1, #eggs do
				local mate = eggs[other]
				if (not egg.Gone and not mate.Gone and not egg.Hides and not mate.Hides and (egg.X-mate.X)^2 + (egg.Y-mate.Y)^2 < 25*25) then
					local mine, its = egg.SpeedX^2 + egg.SpeedY^2, mate.SpeedX^2 + mate.SpeedY^2
					if (math.max(mine, its) > 140^2) then
						Crack(stage, mine > its and egg or mate)
					else
						egg.SpeedX, mate.SpeedX = egg.X < mate.X and -45 or 45, egg.X < mate.X and 45 or -45
					end
				end
			end
			for _, duck in ipairs(stage.Things) do
				if (duck.Duck and egg ~= duck.Loot and not egg.Hides and egg.SpeedX^2 + egg.SpeedY^2 > 120^2 and (egg.X-duck.X)^2 + (egg.Y-duck.Y)^2 < 40*40) then duck:Scare() end
			end
		end
		if (#hidden < HIDDEN and stage:Due("egg", 6)) then Hide(stage) end
		if (#hidden > 0 and stage:Due("duck", 16, 9)) then Duck(stage, hidden[math.floor(Roll(1, #hidden+.999))]) end
	end,
	Finale = Rabbit
}

-- Day of the Dead: to show the way, the quietest of them. The cursor leaves a path of
-- marigold petals. A spirit that has lost its way follows it, petal by petal, home to the
-- altar, lights a candle and becomes a butterfly. Nothing here can be broken or lost.
local _, ns = ...
local Roll = ns.SeasonEngine.Roll
local STEP, MOST, SMELL, PACE = 24, 90, 125, 82
local CANDLES = 5

local Butterfly = function(stage, x, y)
	local ledge, node = stage:Spot()
	local fly = stage:Add({ Art = "dead-butterfly", X = x, Y = y, Size = 34, Fixed = true, Layer = 6, Butterfly = true })
	fly.Update = function(self)
		-- Opens and shuts its wings, slowly when it sits.
		self.Wide = .25 + .75*math.abs(math.sin(stage.Clock*(self.Flight and 9 or 1.6) + x))
		if (not self.Flight and stage:Away(self) < 40 and stage.Speed > 60) then
			local to, at = stage:Spot()
			self.Ledge = nil
			stage:Fly(self, function() local toX, toY = stage:Place(to, at); return toX, toY+12 end, 3.5, 90, function() self.Ledge, self.Node, self.Lift = to, at, 12 end)
		end
	end
	stage:Fly(fly, function() local toX, toY = stage:Place(ledge, node); return toX, toY+12 end, 4, 140, function() fly.Ledge, fly.Node, fly.Lift = ledge, node, 12 end)
end

-- All five came: the butterflies rise together and the altar rests.
local Farewell = function(stage)
	local count = 0
	for _, thing in ipairs(stage.Things) do
		if (thing.Butterfly) then
			count = count+1
			local turn = count
			thing.Butterfly, thing.Ledge = nil, nil
			stage:Fly(thing, function()
				local angle = stage.Clock*.9 + turn*1.26
				return stage.Width*.5 + math.cos(angle)*170, stage.Height*.62 + math.sin(angle)*90
			end, 5, 40, function() thing.Fixed, thing.Weight, thing.SpeedY, thing.Walls = nil, -.12, 40, false; stage:Dismiss(thing, 5) end)
		end
	end
	for _ = 1, 40 do
		stage:Add({ Art = "dead-near", X = Roll(0, stage.Width), Y = stage.Height + Roll(10, 420), Size = Roll(16, 28), Weight = .06, Drag = .5, Spin = Roll(-1, 1), Life = 12, Fade = 2, Walls = false })
	end
	stage.State.Home = 0
end

local Spirit
Spirit = function(stage)
	local state = stage.State
	-- Somewhere away from the altar.
	local side = state.Altar.X > stage.Width/2 and Roll(.08, .4) or Roll(.6, .92)
	local spirit = stage:Add({ Art = "dead-spirit", X = stage.Width*side, Y = stage.Height*Roll(.3, .75), Size = 62, Fixed = true, Layer = 5, Rise = 2, Alpha = .92 })
	local glow = stage:Add({ Art = "newyear-flash", Size = 150, Tint = { .5, .85, 1 }, Alpha = .4, Glow = true, Fixed = true, Of = spirit, Layer = 0, Rise = 2 })
	glow.Update = function(self) self.X, self.Y = spirit.X, spirit.Y end
	state.Spirit = spirit
	local restX, restY, last = spirit.X, spirit.Y, 0
	spirit.Update = function(self, step)
		local altar = state.Altar
		if ((self.X-altar.X)^2 + (self.Y-altar.Y)^2 < 95*95) then
			stage:Dismiss(self, 1)
			self.Update, state.Spirit = nil, nil
			state.Home = state.Home+1
			stage:After(.8, function() Butterfly(stage, altar.X, altar.Y+30) end)
			stage:After(state.Home == CANDLES and 7 or 4, function()
				if (state.Home >= CANDLES) then Farewell(stage) end
				stage:After(2, function() Spirit(stage) end)
			end)
			return
		end
		-- The next petal along the path that it can smell, never one behind it.
		local goal
		for _, petal in ipairs(stage.Things) do
			if (petal.Petal and petal.Petal > last and (petal.X-restX)^2 + (petal.Y-restY)^2 < SMELL*SMELL) then goal = petal break end
		end
		if (goal) then
			local x, y = goal.X-restX, goal.Y-restY
			local far = math.sqrt(x*x + y*y)
			if (far < 8) then
				last = goal.Petal
				stage:Dismiss(goal, .8)
				goal.Petal = nil
			else
				restX, restY = restX + x/far*PACE*step, restY + y/far*PACE*step
				stage:Turn(self, x < 0)
			end
		end
		self.X, self.Y = restX, restY + 7*math.sin(stage.Clock*1.8)
		self.Angle = .06*math.sin(stage.Clock*1.3)
	end
end

ns.SeasonGames.dead = {
	Keeps = true,
	Begin = function(stage)
		local state = stage.State
		state.Home, state.Petals = 0, 0
		state.Altar = stage:Add({ Art = "dead-altar", Size = 150, X = stage:Clearing(), Fixed = true, Layer = 1, Rise = 1.5, Update = function(self)
			self.X = stage:Clearing()
			self.Y = stage:Floor(self.X)+66
		end })
		for index = 1, CANDLES do
			stage:Add({ Art = "season-flame", Size = 20, Fixed = true, Layer = 4, Alpha = 0, Update = function(self, step)
				self.X = state.Altar.X + (index-3)*24
				self.Y = state.Altar.Y + 30 + (index == 3 and 22 or index%2 == 0 and 11 or 0)
				self.Alpha = self.Alpha + ((state.Home >= index and .95 or 0)-self.Alpha)*math.min(1, step*2)
				self.Size = 20 + 2*math.sin(stage.Clock*12 + index)
			end })
		end
		Spirit(stage)
	end,
	Update = function(stage)
		local state, x, y = stage.State, stage.CursorX, stage.CursorY
		if (not x) then state.LastX = nil return end
		if (not state.LastX) then state.LastX, state.LastY = x, y return end
		local far = math.sqrt((x-state.LastX)^2 + (y-state.LastY)^2)
		-- A gentle hand sows; a hasty one leaves gaps too wide to follow.
		for place = 1, math.min(6, math.floor(far/STEP)) do
			local part = place*STEP/far
			state.Petals = state.Petals+1
			stage:Add({ Art = "dead-near", X = state.LastX + (x-state.LastX)*part + Roll(-4, 4), Y = state.LastY + (y-state.LastY)*part + Roll(-4, 4), Size = Roll(16, 23), Fixed = true,
				Angle = Roll(0, 6), Rise = .25, Life = 22, Fade = 4, Petal = state.Petals, Layer = -1 })
		end
		if (far >= STEP) then state.LastX, state.LastY = x, y end
		local lying, first = 0, nil
		for _, thing in ipairs(stage.Things) do if (thing.Petal and thing.Life > 4) then lying = lying+1; first = first or thing end end
		if (lying > MOST) then first.Life = 4 end
	end,
	Finale = function(stage)
		local altar = stage.State.Altar
		for index = 1, CANDLES do
			stage:After(index*.7, function() stage.State.Home = math.max(stage.State.Home, index); Butterfly(stage, altar.X, altar.Y+30) end)
		end
		stage:After(9, function() Farewell(stage) end)
	end
}

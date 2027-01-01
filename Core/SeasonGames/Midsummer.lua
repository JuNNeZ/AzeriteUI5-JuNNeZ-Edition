-- Midsummer Fire Festival: rhythm. Touch the torch by the bonfire and it is in the air;
-- be under it when it comes down and up it goes again. No clicks, only timing. Every
-- catch feeds the fire, four in a row bring a second torch, and ten a third and the great
-- blaze. Ahune freezes the buttons meanwhile: a torch caught close by thaws them.
local _, ns = ...
local Roll = ns.SeasonEngine.Roll
local EMBERS = { { 1, .62, .2 }, { 1, .82, .36 }, { 1, .42, .16 } }
local CATCH, PULL = 50, 640*.62 -- how near the hand must be; gravity on a torch
local SMOKE = "pirates-smoke"
local SOOT = { .72, .66, .64 }

-- Check the whole cursor stroke so a quick pass can cross the fire between updates.
local Gust = function(stage, x, y, reach, step)
	if (not stage.CursorX or stage.Speed < 140) then return 0 end
	local dx, dy = stage.MoveX*step, stage.MoveY*step
	local rx, ry = x-stage.CursorX, y-stage.CursorY
	local part = math.max(0, math.min(1, -(rx*dx+ry*dy)/(dx*dx+dy*dy)))
	local distance = math.sqrt((rx+part*dx)^2 + (ry+part*dy)^2)
	return math.max(0, 1-distance/reach)
end

local Smoke = function(stage, x, y, size, vx, vy)
	stage:Add({ Art = SMOKE, X = x, Y = y, Size = size, Tint = SOOT, Alpha = .43, Rise = .12,
		SpeedX = vx, SpeedY = vy, Weight = -.035, Drag = 1.3, Spin = .8, Life = 1.65, Fade = 1.33,
		Walls = false, Layer = 0, Update = stage.State.Drift })
end

local Ember = function(stage, x, y, size, vx, vy)
	local tint = EMBERS[math.floor(stage.Clock*13)%#EMBERS+1]
	stage:Add({ Art = "newyear-spark", X = x, Y = y, Size = size, Glow = true, Tint = tint,
		SpeedX = vx, SpeedY = vy, Weight = .09, Drag = 1.35, Life = .83, Fade = .72,
		Walls = false, Layer = 4, Update = stage.State.Drift })
end

local Trail = function(stage, torch, step)
	torch.Trail = (torch.Trail or 0)+step
	local interval = torch.Flying and .055 or .19
	if (torch.Trail < interval) then return end
	torch.Trail = torch.Trail%interval
	local s, c = math.sin(torch.Angle), math.cos(torch.Angle)
	local x, y = torch.X-s*24, torch.Y+c*24
	-- The rotating tip also has velocity. Smoke loses more of it than the sparks.
	local spin = torch.Spin or 0
	local vx, vy = torch.SpeedX-c*24*spin, torch.SpeedY-s*24*spin
	local wobble = math.sin(stage.Clock*24)*20
	Ember(stage, x, y, 13, vx*.62+wobble, vy*.44+55)
	torch.SmokeNext = not torch.SmokeNext
	if (torch.SmokeNext) then Smoke(stage, x, y, 26, vx*.30+wobble*.5, vy*.24+43) end
end

local Sparks = function(stage, x, y, count, force)
	stage:Burst(x, y, count, "newyear-spark", { Glow = true, Tints = EMBERS, Size = 20, Force = force or 150, Up = 90, Weight = .3 })
end

local Thaw = function(stage, x, y)
	for _, ice in ipairs(stage.Things) do
		if (ice.Ice and (ice.X-x)^2 + (ice.Y-y)^2 < 95*95) then
			ice.Ice = nil
			stage:Dismiss(ice, 1)
			for _ = 1, 8 do stage.Scene.Puff(ice.X + Roll(-18, 18), ice.Y + Roll(-14, 14), Roll(-40, 40), Roll(0, 60), true) end
		end
	end
end

local Toss = function(stage, torch)
	local rise = stage.Height*Roll(.34, .5)
	torch.SpeedY = math.sqrt(2*PULL*rise)
	local time = 2*torch.SpeedY/PULL
	-- To somewhere the hand can get to while it is up there.
	local goal = math.max(80, math.min(stage.Width-80, torch.X + Roll(-1, 1)*260))
	torch.SpeedX, torch.Spin, torch.Flying, torch.Fixed = (goal-torch.X)/time, Roll(6, 9)*(goal > torch.X and -1 or 1), true, nil
end

local Blaze = function(stage)
	local fire = stage.State.Fire
	fire.Heat = 12
	for ring = 0, 2 do
		stage:After(ring*.4, function() Sparks(stage, fire.X, fire.Y+40, 34, 420) end)
	end
	-- The festival ends with the sky itself set alight.
	local sky = ns.SeasonPlay:GetFireworks()
	if (sky) then
		for shot = 1, 5 do stage:After(shot*.5, function() sky:Open(); sky.Loud = true; sky:Launch(stage.Width*(.2 + shot*.1), nil, "willow") end) end
	end
end

local Torch
Torch = function(stage)
	local state = stage.State
	state.Torches = state.Torches+1
	local torch = stage:Add({ Art = "midsummer-torch", Size = 62, Weight = .62, Fixed = true, Rise = .5, Lands = true, Layer = 5 })
	torch.Update = function(self, step)
		if (not self.Flying) then
			self.X, self.Y = state.Fire.X + 84, stage:Floor(state.Fire.X+84) + 34
			if (stage:Away(self) < 34) then Toss(stage, self); Sparks(stage, self.X, self.Y, 6) end
		elseif (self.SpeedY < 0 and stage:Away(self) < CATCH) then
			state.Streak = state.Streak+1
			state.Fire.Heat = math.min(12, state.Fire.Heat+1)
			Sparks(stage, self.X, self.Y, 7)
			Thaw(stage, self.X, self.Y)
			Toss(stage, self)
			if (state.Streak == 10) then Blaze(stage) end
			if ((state.Streak == 4 and state.Torches < 2) or (state.Streak == 10 and state.Torches < 3)) then Torch(stage) end
		end
		Trail(stage, self, step)
	end
	-- Dropped: it goes out, and the count starts over.
	torch.OnLand = function(self)
		if (not self.Flying) then return end
		Sparks(stage, self.X, self.Y, 14)
		stage:Remove(self)
		state.Streak, state.Torches, state.Fire.Heat = 0, state.Torches-1, math.max(1, state.Fire.Heat-2)
		if (state.Torches == 0) then stage:After(1.2, function() Torch(stage) end) end
		return true
	end
end

ns.SeasonGames.midsummer = {
	Begin = function(stage)
		local state = stage.State
		state.Streak, state.Torches = 0, 0
		state.Drift = function(particle, step)
			local smoke = particle.Art == SMOKE
			local gust = Gust(stage, particle.X, particle.Y, smoke and 72 or 52, step)
			local gain = gust*step*(smoke and 4 or 2.4)
			particle.SpeedX = math.max(-360, math.min(360, particle.SpeedX+stage.MoveX*gain))
			particle.SpeedY = math.max(-290, math.min(290, particle.SpeedY+stage.MoveY*gain))
			if (smoke) then particle.Size = particle.Size+step*23 end
		end
		state.Fire = stage:Add({ Art = "season-flame", Size = 40, Fixed = true, Heat = 2, Lean = 0, GustY = 0,
			EmberTime = 0, SmokeTime = 0, X = stage:Clearing(), Layer = 1, Update = function(self, step)
			local size = 50 + self.Heat*11
			self.Size = self.Size + (size*(1 + .05*math.sin(stage.Clock*13) + .04*math.sin(stage.Clock*21)) - self.Size)*math.min(1, step*5)
			self.X = stage:Clearing()
			local floor = stage:Floor(self.X)
			local gust = Gust(stage, self.X, floor+self.Size*.49, self.Size*.54, step)
			local sway = math.max(-1, math.min(1, stage.MoveX/660))*gust
			local lift = math.max(-1, math.min(1, stage.MoveY/660))*gust
			local follow = 1-math.exp(-step*(gust > 0 and 22 or 7))
			self.Lean = self.Lean + (self.Size*.43*sway-self.Lean)*follow
			self.GustY = self.GustY + (.22*lift-.15*math.abs(sway)-self.GustY)*follow
			self.Tall = self.Size*(1+self.GustY)
			self.Y = floor+self.Tall*.4
			stage:Turn(self, stage.Clock*4%1 < .5)

			-- A gust feeds the sparks and pushes emerging smoke over with the flame.
			self.EmberTime, self.SmokeTime = self.EmberTime+step, self.SmokeTime+step
			local emberInterval = math.max(.075, .32-self.Heat*.012-gust*.14)
			local drift = self.Lean*3
			local wiggle = math.sin(stage.Clock*17)
			if (self.EmberTime >= emberInterval) then
				self.EmberTime = self.EmberTime%emberInterval
				Ember(stage, self.X+self.Lean*.35+wiggle*self.Size*.13, floor+self.Tall*.44,
					13, drift+wiggle*38, 90+self.Heat*4+lift*42)
			end
			if (self.SmokeTime >= .33) then
				self.SmokeTime = self.SmokeTime%.33
				Smoke(stage, self.X+self.Lean*.7, floor+self.Tall*.71,
					29+self.Heat*2, drift+wiggle*14, 53+lift*28)
			end
			-- It burns down when nobody feeds it.
			self.Heat = math.max(1, self.Heat - step*.06)
		end })
		stage:Add({ Art = "midsummer-logs", Size = 96, Fixed = true, Layer = 2, Update = function(self) self.X = stage:Clearing(); self.Y = stage:Floor(self.X)+18 end })
		Torch(stage)
	end,
	Update = function(stage)
		local state = stage.State
		if (state.Fire.Heat < 4 or not stage:Due("frost", 14, 3)) then return end
		for _ = 1, 3 do
			local ledge, node = stage:Spot(function(other) return other.Kind == nil end, true)
			if (ledge.Kind) then stage:Add({ Art = "midsummer-ice", Size = 58, Ledge = ledge, Node = node, Lift = -14, Layer = -1, Rise = 2.5, Life = 30, Fade = 4, Ice = true, Alpha = .9 }) end
		end
	end,
	Finale = Blaze
}

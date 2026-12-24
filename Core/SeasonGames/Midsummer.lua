-- Midsummer Fire Festival: rhythm. Touch the torch by the bonfire and it is in the air;
-- be under it when it comes down and up it goes again. No clicks, only timing. Every
-- catch feeds the fire, four in a row bring a second torch, and ten a third and the great
-- blaze. Ahune freezes the buttons meanwhile: a torch caught close by thaws them.
local _, ns = ...
local Roll = ns.SeasonEngine.Roll
local EMBERS = { { 1, .62, .2 }, { 1, .82, .36 }, { 1, .42, .16 } }
local CATCH, PULL = 50, 640*.62 -- how near the hand must be; gravity on a torch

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
		self.Trail = (self.Trail or 0)+step
		if (self.Trail > .05) then
			self.Trail = 0
			local tipX, tipY = self.X - math.sin(self.Angle)*24, self.Y + math.cos(self.Angle)*24
			stage:Add({ Art = "newyear-spark", X = tipX, Y = tipY, Size = Roll(12, 22), Glow = true, Tint = EMBERS[math.floor(Roll(1, 3.999))], Weight = -.08, SpeedX = Roll(-12, 12), Life = .5, Fade = .5, Layer = 4 })
		end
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
		state.Fire = stage:Add({ Art = "season-flame", Size = 40, Fixed = true, Heat = 2, X = stage:Clearing(), Layer = 1, Update = function(self, step)
			local size = 50 + self.Heat*11
			self.Size = self.Size + (size*(1 + .05*math.sin(stage.Clock*13) + .04*math.sin(stage.Clock*21)) - self.Size)*math.min(1, step*5)
			self.X = stage:Clearing()
			self.Y = stage:Floor(self.X) + self.Size*.4
			stage:Turn(self, stage.Clock*4%1 < .5)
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

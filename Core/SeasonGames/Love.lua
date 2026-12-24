-- Love is in the Air: to give. Sealed letters flutter down. Break the seal: petals,
-- and a gift that becomes a charm on a bracelet under the health bar. A green seal
-- is from the Crown Chemical Co.: gas that costs a charm unless it is fanned away.
-- Twelve charms, as in the achievement, and love is everywhere.
local _, ns = ...
local Roll = ns.SeasonEngine.Roll
local CHARMS, SAG = 12, 20
local GIFTS = { "love-rose", "love-chocolate", "love-arrow", "love-ring", "love-ball" }
local PETALS = { Tints = { { 1, .5, .56 }, { .92, .26, .36 }, { 1, .74, .78 } }, Size = 17, Weight = .22, Life = 2.6 }

-- Along the bracelet, from 0 to 1.
local Hang = function(stage, part)
	local bar, left, right = stage:Counter()
	local _, y, _, tall = bar:Bounds()
	local low = bar.Kind and tall and y-tall-8 or 120
	local inset = (right-left)*.1
	return left+inset + (right-left-2*inset)*part, low - SAG*(1-(part*2-1)^2)
end

local AddCharm = function(stage, index, from)
	local place = (index-.5)/CHARMS
	local art = (index*7 + (stage:Kept().Round or 0)) % 23 == 0 and "love-bear" or GIFTS[index%#GIFTS+1]
	local swing = 0
	local charm = stage:Add({ Art = art, Size = 24, Layer = 3, Fixed = true, X = from and from.X, Y = from and from.Y,
		Update = function(self, step)
			if (self.Flight or not self.Hung) then return end
			-- A hand that passes sets it swinging.
			if (stage:Away(self) < 34) then swing = math.max(-1, math.min(1, swing + stage.MoveX*step*.012)) end
			swing = swing*math.exp(-.9*step)
			local x, y = Hang(stage, place)
			self.Angle = swing*math.sin(stage.Clock*5 + index)
			self.X, self.Y = x + self.Angle*10, y - 10
		end })
	stage.State.Charms[index] = charm
	if (from) then
		charm.Size = 44
		stage:Fly(charm, function() local x, y = Hang(stage, place); return x, y-10 end, 1.3, 90, function()
			charm.Size, charm.Hung = 24, true
			swing = 1
		end)
	else
		charm.Hung = true
	end
end

local Everywhere = function(stage)
	for index, charm in pairs(stage.State.Charms) do
		stage:After(index*.12, function()
			if (charm.Gone) then return end
			stage:Burst(charm.X, charm.Y, 10, "love-near", PETALS)
			stage:Remove(charm)
		end)
	end
	stage.State.Charms = {}
	stage:After(1.8, function()
		for _ = 1, 34 do
			stage:Add({ Art = "love-ball", Size = Roll(18, 46), X = Roll(0, stage.Width), Y = Roll(-260, -20), Weight = -Roll(.02, .06),
				SpeedY = Roll(90, 190), Walls = false, Life = Roll(5, 8), Fade = 1.5, Update = function(self) self.Angle = .25*math.sin(stage.Clock*2 + self.X) end })
		end
	end)
	local kept = stage:Kept()
	kept.Charms, kept.Round = 0, (kept.Round or 0)+1
end

local Gas = function(stage, x, y)
	for _ = 1, 9 do
		stage:Add({ Art = "love-gas", X = x + Roll(-20, 20), Y = y + Roll(-6, 20), Size = Roll(60, 110), Alpha = .75, Rise = .5, Layer = 6,
			SpeedX = Roll(-40, 40), SpeedY = Roll(10, 60), Weight = 0, Drag = .9, Spin = Roll(-.4, .4), Life = 14, Fade = 2.5,
			Update = function(cloud, step)
				-- It thins with every wave of the hand.
				if (stage:Blow(cloud, 120)) then cloud.Life = cloud.Life - 9*step*math.min(3, stage.Speed/500) end
				if (cloud.Life > 3) then return end
				if (cloud.Fanned == nil) then cloud.Fanned = cloud.Age < 10 end
				local kept = stage:Kept()
				if (not cloud.Fanned and not stage.State.Stolen and (kept.Charms or 0) > 0) then
					stage.State.Stolen = true
					local charm = stage.State.Charms[kept.Charms]
					stage.State.Charms[kept.Charms] = nil
					kept.Charms = kept.Charms-1
					if (charm) then charm.Hung, charm.Fixed, charm.Lands, charm.Tint = nil, nil, true, nil; stage:Dress(charm, nil, { .5, .6, .35 }); stage:Dismiss(charm, 3) end
				end
			end })
	end
	stage.State.Stolen = nil
end

local Open = function(stage, letter)
	stage:Burst(letter.X, letter.Y, 16, "love-near", PETALS)
	stage:Remove(letter)
	if (letter.Bad) then return Gas(stage, letter.X, letter.Y) end
	local kept = stage:Kept()
	kept.Charms = (kept.Charms or 0)+1
	AddCharm(stage, kept.Charms, letter)
	if (kept.Charms >= CHARMS) then stage:After(2, function() Everywhere(stage) end) end
end

local Letter = function(stage, bad)
	local phase = Roll(0, 6)
	local letter = stage:Add({ Art = bad and "love-letter-bad" or "love-letter", Size = 46, X = Roll(.15, .85)*stage.Width, Y = stage.Height+30,
		Weight = .1, Drag = 1.1, Lands = true, Foot = 15, Rub = 6, Bad = bad, Take = true, Life = 60, Fade = 2 })
	letter.Update = function(self)
		if (self.Resting or self == stage.Held) then return end
		self.SpeedX = self.SpeedX + math.cos(stage.Clock*1.7 + phase)*5
		self.Angle = .3*math.sin(stage.Clock*1.7 + phase)
	end
	letter.OnTap = function(self) if ((stage:Kept().Charms or 0) < CHARMS or self.Bad) then Open(stage, self) end end
	-- Thrown away hard, it is gone, seal and all.
	letter.OnDrop = function(self, speed) if (speed > 700) then self.Walls, self.Lands, self.Life = false, nil, 1.6 end end
end

ns.SeasonGames.love = {
	Begin = function(stage)
		stage.State.Charms = {}
		local kept = stage:Kept()
		if ((kept.Charms or 0) >= CHARMS) then kept.Charms = 0 end
		for index = 1, kept.Charms or 0 do AddCharm(stage, index) end
		for index = 0, 24 do
			stage:Add({ Art = "love-link", Size = 7, Layer = 1, Fixed = true, Rise = 1, Update = function(self)
				self.X, self.Y = Hang(stage, index/24)
			end })
		end
	end,
	Update = function(stage)
		if (not stage:Due("letter", 7, 1)) then return end
		local lying = 0
		for _, thing in ipairs(stage.Things) do if (thing.OnTap) then lying = lying+1 end end
		stage.State.Sent = (stage.State.Sent or 0)+1
		if (lying < 5) then Letter(stage, stage.State.Sent%4 == 0) end
	end,
	Finale = function(stage)
		local kept = stage:Kept()
		for index = (kept.Charms or 0)+1, CHARMS do AddCharm(stage, index, { X = Roll(.2, .8)*stage.Width, Y = stage.Height*.7 }) end
		kept.Charms = CHARMS
		stage:After(3, function() Everywhere(stage) end)
	end
}

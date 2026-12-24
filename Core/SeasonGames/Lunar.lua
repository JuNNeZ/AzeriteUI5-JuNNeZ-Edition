-- Lunar Festival: to light. The evening dims. Seven dark lanterns wait on the
-- interface; a touch lights one, and it climbs to its place in an elder's
-- constellation. A finished one wakes Omen: two eyes in the dark. Rockets that burst
-- in front of them drive him off, and the elders leave coins.
local _, ns = ...
local Roll = ns.SeasonEngine.Roll
-- Seven stars each, in the order the lines run, from -1 to 1.
local SKIES = {
	{ { -1, -.2 }, { -.7, .5 }, { -.25, .25 }, { .1, .8 }, { .45, .3 }, { .75, .55 }, { 1, 0 } }, -- dragon
	{ { -.9, .7 }, { -.45, .2 }, { 0, -.1 }, { .45, .2 }, { .9, .7 }, { .1, -.5 }, { 0, -1 } }, -- crane
	{ { -.8, 0 }, { -.4, .6 }, { .3, .7 }, { .8, .2 }, { .5, -.5 }, { -.3, -.6 }, { -.8, 0 } }, -- turtle
	{ { 0, -1 }, { 0, -.3 }, { -.6, .1 }, { -.35, .7 }, { .3, .8 }, { .65, .2 }, { 0, -.3 } }, -- tree
	{ { .3, .95 }, { -.35, .75 }, { -.7, .2 }, { -.65, -.4 }, { -.2, -.85 }, { .4, -.9 }, { .1, -.2 } } -- moon
}

local Star = function(stage, index)
	local spot = stage.State.Sky[index]
	return stage.Width*.5 + spot[1]*stage.Height*.34, stage.Height*.7 + spot[2]*stage.Height*.2
end

local Lanterns
local Coins = function(stage, x, y)
	for _ = 1, 22 do
		stage:Add({ Art = "lunar-coin", X = x + Roll(-60, 60), Y = y, Size = Roll(16, 24), SpeedX = Roll(-200, 200), SpeedY = Roll(20, 260), Weight = .7,
			Lands = true, Rolls = true, Bounce = .45, Rub = 1.5, Life = Roll(9, 14), Fade = 2 })
	end
end

local Forget = function(stage, seconds)
	for _, thing in ipairs(stage.Things) do if (thing.Star) then stage:Dismiss(thing, seconds) end end
	stage:After(seconds+1, function() Lanterns(stage) end)
end

local Rocket
Rocket = function(stage, place)
	local ground = stage:Beside(place)
	stage:Add({ Art = "newyear-rocket", X = ground, Y = stage:Floor(ground)+26, Size = 52, Fixed = true, Rise = .6, Rocket = true,
		Take = "tap", OnTap = function(self)
			local omen, sky = stage.State.Omen, ns.SeasonPlay:GetFireworks()
			if (not omen or not sky) then return end
			stage:Burst(self.X, self.Y-20, 10, "newyear-spark", { Glow = true, Size = 20, Tints = { { 1, .7, .3 } } })
			stage:Remove(self)
			sky:Open()
			local x = self.X
			sky.Loud = true
			sky:Launch(x, omen.Y/stage.Height, "round").OnBurst = function(rocket)
				if (omen.Gone or not omen.Hits or math.abs(rocket.X-omen.X) > 190) then return end
				omen.Hits, omen.Shy = omen.Hits+1, 1.4
				if (omen.Hits < 3) then return end
				omen.Hits, stage.State.Omen = nil, nil
				stage:Dismiss(omen, .8)
				sky:Launch(stage.Width*.5, .8, "willow")
				Coins(stage, omen.X, omen.Y)
				for _, thing in ipairs(stage.Things) do if (thing.Rocket) then stage:Dismiss(thing) end end
				Forget(stage, 5)
			end
			stage:After(3, function() if (stage.State.Omen) then Rocket(stage, place) end end)
		end })
end

local Wake = function(stage)
	if (stage.State.Omen) then return end
	local phase = Roll(0, 6)
	stage.State.Omen = stage:Add({ Art = "lunar-eyes", Size = 190, Tall = 95, X = stage.Width*.5, Y = stage.Height*.5, Fixed = true, Back = true,
		Rise = 2, Hits = 0, Glow = true, Update = function(self, step)
			self.Shy = math.max(0, (self.Shy or 0)-step)
			self.X = self.X + (stage.Width*(.5 + .3*math.sin(self.Age*.45 + phase)) - self.X)*math.min(1, step*2)
			self.Y = stage.Height*(.46 + .05*math.sin(self.Age*.8))
			-- Blinks, and shuts them when a rocket goes off in his face.
			local shut = self.Shy > 0 or self.Age%4.3 < .16
			self.Tall = self.Tall + ((shut and 6 or 95)-self.Tall)*math.min(1, step*16)
			if (self.Age > 45 and self.Hits) then
				-- Nobody stopped him: he puts the stars out.
				self.Hits, stage.State.Omen = nil, nil
				stage:Dismiss(self, 2)
				for _, thing in ipairs(stage.Things) do if (thing.Rocket) then stage:Dismiss(thing) end end
				Forget(stage, 1)
			end
		end })
	for _, place in ipairs({ .22, .4, .6, .78 }) do Rocket(stage, place) end
end

local Rise = function(stage, lantern, index)
	lantern.Take = nil
	stage:Dress(lantern, nil, { 1, 1, 1 })
	local glow = stage:Add({ Art = "newyear-flash", Size = 90, Tint = { 1, .6, .25 }, Alpha = .7, Glow = true, Fixed = true, Of = lantern, Layer = 1,
		Update = function(self) self.X, self.Y, self.Alpha = lantern.X, lantern.Y, .6 + .12*math.sin(stage.Clock*9 + index) end })
	stage:Fly(lantern, function() return Star(stage, index) end, Roll(3.5, 5), 30, function()
		stage:Remove(lantern)
		stage:Remove(glow)
		local x, y = Star(stage, index)
		stage:Burst(x, y, 6, "newyear-spark", { Glow = true, Size = 16, Force = 70, Up = 0 })
		stage:Add({ Art = "newyear-spark", X = x, Y = y, Size = 46, Glow = true, Fixed = true, Star = true, Back = true, Tint = { 1, .9, .65 },
			Update = function(self) self.Size = 42 + 8*math.sin(stage.Clock*2.4 + index) end })
		stage.State.Lit = stage.State.Lit+1
		if (stage.State.Lit < 7) then return end
		for place = 1, 6 do
			local x1, y1 = Star(stage, place)
			local x2, y2 = Star(stage, place+1)
			local dots = math.max(2, math.floor(math.sqrt((x2-x1)^2+(y2-y1)^2)/15))
			for dot = 1, dots-1 do
				stage:After(place*.35 + dot*.03, function()
					stage:Add({ Art = "newyear-spark", X = x1+(x2-x1)*dot/dots, Y = y1+(y2-y1)*dot/dots, Size = 13, Glow = true, Fixed = true, Star = true,
						Back = true, Rise = .4, Alpha = .75, Tint = { .7, .85, 1 } })
				end)
			end
		end
		stage:After(4, function() Wake(stage) end)
	end)
end

Lanterns = function(stage)
	local state = stage.State
	state.Sky, state.Lit = SKIES[math.floor(Roll(1, #SKIES+.999))], 0
	for index = 1, 7 do
		local ledge, node = stage:Spot()
		stage:Add({ Art = "lunar-ball", Size = 40, Tint = { .42, .36, .4 }, Ledge = ledge, Node = node, Lift = 19, Rise = 1, Dark = true, Layer = 2,
			Take = "tap", OnTap = function(self) self.Dark = nil; Rise(stage, self, index) end })
	end
end

ns.SeasonGames.lunar = {
	Begin = function(stage)
		stage:Add({ Color = { .02, .02, .09 }, Size = 10, Fixed = true, Back = true, Layer = -8, Alpha = 0, Update = function(self, step)
			self.X, self.Y, self.Size, self.Tall = stage.Width/2, stage.Height/2, stage.Width, stage.Height
			self.Alpha = self.Alpha + ((stage.State.Omen and .5 or .3)-self.Alpha)*math.min(1, step*.8)
		end })
		Lanterns(stage)
	end,
	Finale = function(stage)
		local any
		for index = 1, #stage.Things do
			local thing = stage.Things[index]
			if (thing.Dark) then any = true; thing.OnTap(thing) end
		end
		if (not any) then Wake(stage) end
	end
}

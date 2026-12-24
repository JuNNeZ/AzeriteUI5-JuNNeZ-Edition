-- Children's Week: to fly. A kite tugs at its line above a reel that lies somewhere on
-- the interface. Hold the reel and it follows your hand and the wind; let go and it
-- drifts off to land elsewhere. Eight paper stars caught in the sky bring the zeppelin.
local _, ns = ...
local Roll = ns.SeasonEngine.Roll
local LINE, BEADS, BOWS, STARS = 185, 12, 5, 8
local BRIGHT = { { 1, .42, .42 }, { 1, .84, .36 }, { .42, .76, 1 }, { .52, .88, .52 }, { .86, .56, 1 } }

local Star = function(stage)
	local index = math.floor(Roll(1, 5.999))
	stage:Add({ Art = "children-star", X = Roll(.1, .9)*stage.Width, Y = Roll(.45, .92)*stage.Height, Size = 36, Tint = BRIGHT[index], Fixed = true, Rise = .8, Star = true,
		Update = function(self)
			self.Angle = .3*math.sin(stage.Clock*1.4 + self.X)
			local kite = stage.State.Kite
			if ((kite.X-self.X)^2 + (kite.Y-self.Y)^2 > 42*42) then return end
			stage:Burst(self.X, self.Y, 12, "newyear-spark", { Glow = true, Size = 18, Tints = { self.Tint } })
			stage:Remove(self)
			local kept = stage:Kept()
			kept.Stars = (kept.Stars or 0)+1
			if (kept.Stars%STARS == 0) then stage.Game.Finale(stage) end
		end })
end

ns.SeasonGames.children = {
	Begin = function(stage)
		local state = stage.State
		local ledge, node = stage:Spot(nil, nil, LINE+80)
		local reel = stage:Add({ Art = "children-reel", Size = 38, Ledge = ledge, Node = node, Lift = 17, Take = true, Layer = 6, Reach = 26 })
		local kite = stage:Add({ Art = "children-kite", Size = 74, Fixed = true, Layer = 4 })
		state.Kite, state.Reel = kite, reel
		reel.OnDrop = function(self)
			-- The wind takes it, reel and all.
			local to, at = stage:Spot(nil, nil, LINE+80)
			self.Take = nil
			stage:Fly(self, function() local x, y = stage:Place(to, at); return x, y+17 end, 4.5, 170, function()
				self.Ledge, self.Node, self.Take = to, at, true
			end)
		end
		kite.Update = function(self, step)
			if (self.Age <= step*1.5) then self.X, self.Y = reel.X+40, reel.Y+120 end
			-- A slow breeze that now and then turns or gusts.
			local clock = stage.Clock
			local gust = math.max(0, math.sin(clock*.37))^6
			local windX, windY = 150*math.sin(clock*.21) + 70*math.sin(clock*.9) + 260*gust, 250 + 60*math.sin(clock*1.3)
			self.SpeedX = self.SpeedX + (windX-self.SpeedX*1.1)*step*1.6
			self.SpeedY = self.SpeedY + (windY-self.SpeedY*1.1)*step*1.6
			self.X, self.Y = self.X + self.SpeedX*step, self.Y + self.SpeedY*step
			local x, y = self.X-reel.X, self.Y-reel.Y
			local far = math.sqrt(x*x + y*y)
			if (far > LINE) then
				-- The line holds: back to its length, and no speed left along it.
				x, y = x/far, y/far
				local out = self.SpeedX*x + self.SpeedY*y
				self.X, self.Y = reel.X + x*LINE, reel.Y + y*LINE
				if (out > 0) then self.SpeedX, self.SpeedY = self.SpeedX - out*x, self.SpeedY - out*y end
			end
			self.Y = math.min(stage.Height-20, self.Y)
			local lean = math.max(-.8, math.min(.8, (reel.X-self.X)/LINE))
			self.Angle = self.Angle + (lean-self.Angle)*math.min(1, step*6)
		end
		for bead = 1, BEADS do
			stage:Add({ Art = "children-bead", Size = 6, Fixed = true, Layer = 2, Update = function(self)
				local part = bead/(BEADS+1)
				local slack = math.max(6, 60 - math.sqrt((kite.X-reel.X)^2 + (kite.Y-reel.Y)^2)*.28)
				self.X, self.Y = reel.X + (kite.X-reel.X)*part, reel.Y + (kite.Y-reel.Y)*part - slack*4*part*(1-part)
			end })
		end
		local before = kite
		for bow = 1, BOWS do
			local ahead = before
			before = stage:Add({ Art = "children-bow", Size = 21-bow*1.6, Fixed = true, Layer = 3, Tint = BRIGHT[bow], X = reel.X, Y = reel.Y, Update = function(self, step)
				-- Each follows the one ahead, and sags.
				self.Y = self.Y - 60*step
				self.X = self.X + math.sin(stage.Clock*5 + bow)*14*step
				local x, y, reach = self.X-ahead.X, self.Y-ahead.Y, bow == 1 and 42 or 15
				local far = math.max(.01, math.sqrt(x*x + y*y))
				self.X, self.Y = ahead.X + x/far*reach, ahead.Y + y/far*reach
				self.Angle = math.sin(stage.Clock*5 + bow)*.4
			end })
		end
		for _ = 1, 5 do Star(stage) end
	end,
	Update = function(stage)
		local stars = 0
		for _, thing in ipairs(stage.Things) do if (thing.Star) then stars = stars+1 end end
		if (stars < 5 and stage:Due("star", 1.5)) then Star(stage) end
	end,
	-- The zeppelin crosses, and balloons go up all along its way.
	Finale = function(stage)
		stage:Add({ Art = "children-zeppelin", Size = 210, X = -120, Y = stage.Height*.74, Fixed = true, Layer = -2, Update = function(self, step)
			self.X = self.X + 95*step
			self.Y = stage.Height*(.74 + .02*math.sin(self.Age*1.1))
			if (stage:Due("balloon", .45)) then
				stage:Add({ Art = "children-balloon", X = self.X + Roll(-160, 160), Y = -30, Size = Roll(34, 52), Tint = BRIGHT[math.floor(Roll(1, 5.999))], Weight = -Roll(.03, .08), Drag = .3,
					SpeedY = 70, Walls = false, Life = 12, Take = "tap", Update = function(balloon) balloon.SpeedX = 16*math.sin(balloon.Age*1.5 + balloon.Size) end,
					OnTap = function(balloon) stage:Burst(balloon.X, balloon.Y, 10, "newyear-confetti", { Tints = BRIGHT, Size = 13 }); stage:Remove(balloon) end })
			end
			if (self.X > stage.Width+130) then stage:Remove(self) end
		end })
	end
}

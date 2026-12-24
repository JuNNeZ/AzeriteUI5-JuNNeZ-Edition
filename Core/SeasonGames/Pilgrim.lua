-- Pilgrim's Bounty: to share. Five dishes on a long table. Pass one to another seat and
-- both grow; keep them to yourself and they shrink. All five heaped is a feast. And, as at
-- every Bountiful Table, a dish that is thrown instead of passed is a food fight.
local _, ns = ...
local Roll = ns.SeasonEngine.Roll
local DISHES = { "pilgrim-turkey", "pilgrim-stuffing", "pilgrim-potatoes", "pilgrim-cranberry", "pilgrim-pie" }
local SEATS, HEAP, KEEP = 5, 1.9, 9

local Seat = function(stage, index)
	local table = stage.State.Table
	return table.X + (index-(SEATS+1)/2)*table.Size/(SEATS+.6), table.Y + 40
end

local Birds = function(stage, count)
	for index = 1, count do
		stage:After(index*.55, function()
			local left = math.random() < .5
			local bird = stage:Add({ Art = "pilgrim-bird", Size = Roll(52, 70), X = left and -40 or stage.Width+40, Fixed = true, Flip = not left, Layer = 6, Bird = true, Fright = 0 })
			bird.Update = function(self, step)
				self.Fright = math.max(0, self.Fright-step)
				self.X = self.X + (left and 1 or -1)*(self.Fright > 0 and 330 or 105)*step
				self.Y = stage:Floor(math.max(0, math.min(stage.Width, self.X))) + self.Size*.4 + 14*math.abs(math.sin(self.Age*(self.Fright > 0 and 16 or 8)))
				self.Angle = .12*math.sin(self.Age*8)
				if (self.X < -50 or self.X > stage.Width+50) then stage:Remove(self) end
			end
		end)
	end
end

local Splat = function(stage, dish)
	stage:Burst(dish.X, dish.Y, 16, "pilgrim-piece", { Size = 18, Weight = 1, Force = 280, Up = 120 })
	stage:Add({ Art = "pilgrim-splat", X = dish.X, Y = dish.Y-4, Size = 66, Tint = dish.Mess, Fixed = true, Life = 7, Fade = 3, Layer = 2 })
	stage.State.Fights = (stage.State.Fights or 0)+1
	local seat = dish.Seat
	stage:Remove(dish)
	-- The kitchen sends another, a small one.
	stage:After(2.5, function() stage.State.Serve(seat, dish.Kind) end)
end

local Feast = function(stage)
	local table = stage.State.Table
	stage:Burst(table.X, table.Y+60, 40, "newyear-spark", { Glow = true, Size = 24, Force = 330, Up = 120, Tints = { { 1, .82, .4 }, { 1, .62, .3 } }, Life = 2.2 })
	stage:Add({ Art = "newyear-flash", Size = table.Size*1.4, Tall = 260, X = table.X, Y = table.Y+40, Tint = { 1, .75, .35 }, Glow = true, Alpha = .7, Fixed = true, Life = 4, Fade = 3.5, Layer = -4 })
	for _, dish in ipairs(stage.Things) do if (dish.Seat) then dish.Portion = 1 end end
	Birds(stage, 7)
end

ns.SeasonGames.pilgrim = {
	Begin = function(stage)
		local state = stage.State
		state.Table = stage:Add({ Art = "pilgrim-table", Size = 470, Tall = 118, Fixed = true, Layer = -1, Rise = .8, X = stage:Clearing(), Y = 40, Update = function(self)
			self.X = math.max(240, math.min(stage.Width-240, stage:Clearing()))
			self.Y = stage:Floor(self.X)+38
		end })
		local mess = { { .8, .5, .25 }, { .9, .75, .45 }, { 1, .62, .25 }, { .8, .12, .2 }, { .9, .55, .3 } }
		state.Serve = function(seat, kind)
			local x, y = Seat(stage, seat)
			local dish = stage:Add({ Art = DISHES[kind], X = x, Y = y, Size = 56, Fixed = true, Take = true, Layer = 3, Rise = .5, Seat = seat, Kind = kind, Portion = 1, Kept = 0, Mess = mess[kind] })
			dish.Update = function(self, step)
				-- Kept to oneself it goes cold.
				self.Kept = self.Kept+step
				if (self.Kept > KEEP) then self.Portion = math.max(.6, self.Portion - step*.04) end
				self.Size = self.Size + (60*math.sqrt(self.Portion)-self.Size)*math.min(1, step*5)
				if (self.Flying) then
					self.Angle = self.Angle + 7*step
					for _, bird in ipairs(stage.Things) do
						if (bird.Bird and (bird.X-self.X)^2 + (bird.Y-self.Y)^2 < 44*44) then
							bird.Fright = 3
							stage:Burst(bird.X, bird.Y, 10, "noblegarden-feather", { Tints = { { .8, .5, .3 }, { 1, .75, .4 } }, Size = 20, Weight = .15 })
							Splat(stage, self)
							return
						end
					end
				elseif (self.Fixed and self ~= stage.Held and not self.Flight) then
					self.X, self.Y = Seat(stage, self.Seat)
				end
			end
			dish.OnTake = function(self) self.Fixed = nil end
			dish.OnLand = function(self) if (self.Flying) then Splat(stage, self) return true end end
			dish.OnDrop = function(self, speed)
				if (speed > 650) then
					self.Flying, self.Lands, self.Take = true, true, nil
					return
				end
				local best, bestAway = self.Seat, 80
				for seat = 1, SEATS do
					local toX, toY = Seat(stage, seat)
					local away = math.sqrt((toX-self.X)^2 + (toY-self.Y)^2)
					if (away < bestAway) then best, bestAway = seat, away end
				end
				self.Fixed, self.SpeedX, self.SpeedY = true, 0, 0
				if (best ~= self.Seat) then
					for _, other in ipairs(stage.Things) do
						if (other.Seat == best and other ~= self) then
							-- They change places, and both plates are fuller for it.
							other.Seat, other.Portion, other.Kept = self.Seat, math.min(2.1, other.Portion+.15), 0
							stage:Fly(other, function() return Seat(stage, other.Seat) end, .6, 30)
						end
					end
					self.Seat, self.Portion, self.Kept = best, math.min(2.1, self.Portion+.3), 0
					stage:Burst(self.X, self.Y+16, 5, "newyear-spark", { Glow = true, Size = 16, Tints = { { 1, .8, .4 } } })
				end
				stage:Fly(self, function() return Seat(stage, self.Seat) end, .3)
			end
		end
		for seat = 1, SEATS do state.Serve(seat, seat) end
	end,
	Update = function(stage)
		if (stage:Due("bird", 15, 5)) then Birds(stage, 1) end
		local heaped = 0
		for _, thing in ipairs(stage.Things) do if (thing.Seat and thing.Portion >= HEAP) then heaped = heaped+1 end end
		if (heaped == SEATS) then Feast(stage) end
	end,
	Finale = Feast
}

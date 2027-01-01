-- The stage of the holiday games (Core/SeasonGames/). Snow has its balls and its
-- snowman; every other holiday has a game of its own, told with "things": a
-- painting that falls, lands, rolls, hangs on a bar, flies in an arc or is taken
-- in the hand. A game only says what they mean. The scene (Core/SeasonEngine.lua)
-- lends the ledges, the cursor and the one small frame that catches the mouse.
--
-- A game is ns.SeasonGames[key] = { Begin(stage), Update(stage, step), Finale(stage) }.
-- Finale is its big moment on demand, for /azseason finale.
--
-- A thing: Art or Color, Size (Tall), X, Y, Tint, Alpha, Layer (-8 to 7), Glow, Back
-- (behind the interface). By default it falls:
--   Weight, Drag, Bounce, Rub, Spin, Rolls   how; Weight 0 floats
--   Lands         comes to rest on ledges and the ground; OnLand(thing, ledge, speed)
--   Walls         false: may leave the screen
--   Life, Fade    seconds left, and how many of them it fades for
--   Ledge, Node, Lift   sits on an edge instead, and moves with it
--   Of            goes when that thing goes
--   Fixed         stays where its game puts it
--   Atlas         { columns, rows }; Cell is a zero-based frame number
--   Take          "tap": OnTap; "hold": stays, OnHold(thing, step) and OnDrop;
--                 true: carried and thrown, OnTap for a short press, OnDrop(thing, speed)
--   Update(thing, step)
local _, ns = ...
local Engine = ns.SeasonEngine
ns.SeasonGames = {}

local Roll = function(low, high) return low + (high-low)*math.random() end
Engine.Roll = Roll
local GRAVITY, LEAVE = 640, 3
local Stage = {}
Stage.__index = Stage

Engine.NewStage = function(scene, game, key)
	return setmetatable({ Scene = scene, Game = game, Key = key, Things = {}, Free = {}, Events = {}, Timers = {},
		State = {}, Clock = 0, Alpha = 1, Width = 1, Height = 1, MoveX = 0, MoveY = 0, Speed = 0 }, Stage)
end

-- Things
---------------------------------------------------------------------
Stage.Dress = function(self, thing, art, tint)
	thing.Art = art or thing.Art
	local texture = thing.Texture
	if (thing.Color) then
		texture:SetColorTexture(unpack(thing.Color))
	else
		Engine.Paint(texture, thing.Art:find("^newyear") and thing.Art or "Seasons\\" .. thing.Art)
	end
	thing.Tint = tint or thing.Tint
	local color = thing.Tint
	if (color) then texture:SetVertexColor(color[1], color[2], color[3]) else texture:SetVertexColor(1, 1, 1) end
	return thing
end

Stage.Add = function(self, thing)
	local home = thing.Back and "Back" or "Front"
	local free = self.Free[home]
	if (not free) then free = {}; self.Free[home] = free end
	local parent = thing.Back and self.Scene.Frame or self.Scene.Air
	local texture = table.remove(free) or parent:CreateTexture(nil, "ARTWORK")
	texture:SetDrawLayer("ARTWORK", thing.Layer or 0)
	texture:SetRotation(0)
	texture:SetTexCoord(thing.Flip and 1 or 0, thing.Flip and 0 or 1, 0, 1)
	texture:SetBlendMode(thing.Glow and "ADD" or "BLEND")
	texture:SetAlpha(0)
	texture:Show()
	thing.Texture, thing.Home, thing.Parent = texture, home, parent
	thing.X, thing.Y = thing.X or 0, thing.Y or 0
	thing.SpeedX, thing.SpeedY = thing.SpeedX or 0, thing.SpeedY or 0
	thing.Angle, thing.Age, thing.Alpha = thing.Angle or 0, 0, thing.Alpha or 1
	self:Dress(thing)
	self.Things[#self.Things+1] = thing
	return thing
end

Stage.Remove = function(self, thing)
	thing.Gone = true
	if (self.Held == thing) then self.Held = nil end
	thing.Texture:SetAlpha(0)
end

-- Fades out from wherever it is.
Stage.Dismiss = function(self, thing, seconds)
	thing.Take, thing.Life, thing.Fade = nil, seconds or .6, seconds or .6
end

Stage.Turn = function(self, thing, left)
	if ((thing.Flip or false) == left) then return end
	thing.Flip, thing.AtAngle = left, nil -- new corners need turning again
	if (not thing.Atlas) then thing.Texture:SetTexCoord(left and 1 or 0, left and 0 or 1, 0, 1) end
end

-- In an arc to a place that may move: goal() gives x and y.
Stage.Fly = function(self, thing, goal, seconds, arc, done)
	thing.Ledge = nil
	thing.Flight = { X = thing.X, Y = thing.Y, Goal = goal, Time = 0, Whole = seconds, Arc = arc or 0, Done = done }
	return thing
end

-- A handful of small things flying apart.
Stage.Burst = function(self, x, y, count, art, more)
	more = more or {}
	for index = 1, count do
		local angle, force = Roll(0, 2*math.pi), Roll(.35, 1)*(more.Force or 170)
		local size = Roll(.7, 1.2)*(more.Size or 14)
		self:Add({ Art = art, X = x, Y = y, Size = size, Glow = more.Glow, Layer = more.Layer or 5,
			Tint = more.Tints and more.Tints[(index-1)%#more.Tints+1],
			SpeedX = math.cos(angle)*force, SpeedY = math.sin(angle)*force + (more.Up or 60),
			Weight = more.Weight or .5, Drag = 1.2, Spin = Roll(-5, 5), Life = Roll(.6, 1)*(more.Life or 1.4), Fade = .5 })
	end
end

-- The same, but it stays: lands on the interface as what the season piles up.
Stage.Scatter = function(self, x, y, count, force)
	for _ = 1, count do
		local angle = Roll(.15, math.pi-.15)
		self.Scene.Chunk(x + Roll(-8, 8), y, math.cos(angle)*Roll(.3, 1)*force, math.sin(angle)*Roll(.4, 1)*force, Roll(120, 260))
	end
end

-- Places
---------------------------------------------------------------------
Stage.Floor = function(self, x)
	return self.Scene.Ground:Surface(x-self.Width/2)
end

local Find = function(self, kind)
	for _, ledge in ipairs(self.Scene.Ledges) do
		if (ledge.Kind == kind and ledge.CenterX) then return ledge end
	end
end
Stage.Find = Find

-- Whether an action button, which keeps its clicks, stands before the ground here.
Stage.Covered = function(self, x)
	if (x < 40 or x > self.Width-40) then return true end
	for index = 2, #self.Scene.Ledges do
		local ledge = self.Scene.Ledges[index]
		if (ledge.Kind == "Button" and ledge.CenterX and ledge.CenterY < 130 and math.abs(ledge.CenterX-x) < 58) then return true end
	end
	return false
end

-- Any level spot; the wider the edge, the more often. Never(ledge, node) refuses one.
-- Room is what must be free above it: the minimap often touches the top of the screen.
Stage.Spot = function(self, never, noGround, room)
	local ledges = self.Scene.Ledges
	for _ = 1, 40 do
		local ledge = ledges[math.floor(Roll(1, #ledges+.999))]
		-- Half the time a large part, or a full bar of buttons would get it all.
		if (math.random() < .35) then ledge = Find(self, "Health") or ledges[1] end
		if (noGround and ledge == ledges[1]) then ledge = ledges[math.min(2, #ledges)] end
		local node = math.floor(Roll(1, ledge.Spec.Nodes-.01))
		if (ledge.CenterX and ledge.Full[node] > ledge.Spec.Top*.3 and not (never and never(ledge, node))
			and not (ledge == ledges[1] and self:Covered(self:Place(ledge, node)))) then
			local x, y = self:Place(ledge, node)
			if (y < self.Height - (room or 60) and x > 20 and x < self.Width-20) then return ledge, node, x, y end
		end
	end
	local ground = ledges[1]
	local node = math.floor(Roll(4, ground.Spec.Nodes-4))
	return ground, node, self:Place(ground, node)
end

Stage.Place = function(self, ledge, node)
	return ledge.CenterX + ledge.X[node]*ledge.Ratio, ledge.CenterY + ledge.Base[node]*ledge.Ratio
end

-- Room to stand on the ground, as close to the middle as the bars allow.
Stage.Clearing = function(self)
	if (self.Room) then return self.Room end
	local best, bestScore
	for place = 3, 17 do
		local x, room = self.Width*place/20, 260
		for index = 2, #self.Scene.Ledges do
			local ledge = self.Scene.Ledges[index]
			if (ledge.CenterX and ledge.CenterY < 200) then room = math.min(room, math.abs(ledge.CenterX-x)) end
		end
		local score = room - math.abs(x-self.Width/2)*.25
		if (not best or score > bestScore) then best, bestScore = x, score end
	end
	self.Room = best
	return best
end

-- The spot on the ground nearest to a share of the width that no button is in front of.
Stage.Beside = function(self, part)
	local from = self.Width*part
	for away = 0, self.Width, 20 do
		if (not self:Covered(from+away)) then return from+away end
		if (not self:Covered(from-away)) then return from-away end
	end
	return from
end

-- Something long and level to play along: the health bar, or a stretch of the ground.
Stage.Counter = function(self)
	local bar = Find(self, "Health")
	if (bar) then
		local last = bar.Spec.Nodes
		return bar, bar.CenterX + bar.X[0]*bar.Ratio, bar.CenterX + bar.X[last]*bar.Ratio
	end
	local middle = self:Clearing()
	return self.Scene.Ground, middle-190, middle+190
end

-- Time
---------------------------------------------------------------------
Stage.After = function(self, seconds, action)
	self.Events[#self.Events+1] = { At = self.Clock+seconds, Action = action }
end

-- True once every so many seconds.
Stage.Due = function(self, name, wait, first)
	local at = self.Timers[name]
	if (at and self.Clock < at) then return false end
	self.Timers[name] = self.Clock + (at and wait or first or wait)
	return at ~= nil
end

-- What has been reached this season, for the whole account. A test date keeps
-- its own, so trying a season does not use it up, and so do games from the menu.
local tested = {}
Stage.Kept = function(self)
	local global = ns.db and ns.db.global
	local all = tested
	if (global and ns.SeasonPlay.chosen) then
		global.seasonMenuKeep = global.seasonMenuKeep or {}
		all = global.seasonMenuKeep
	elseif (global and not (ns.API.IsTestDate and ns.API.IsTestDate())) then
		global.seasonKeep = global.seasonKeep or {}
		all = global.seasonKeep
	end
	local _, year = ns.SeasonPlay:FindSeason()
	local kept = all[self.Key]
	if (not kept or (year and kept.Year ~= year)) then
		kept = { Year = year }
		all[self.Key] = kept
	end
	return kept
end

-- The hand
---------------------------------------------------------------------
Stage.At = function(self, x, y)
	-- Whatever drifts past, a click on an action button is a click on that button.
	for _, ledge in ipairs(self.Scene.Ledges) do
		if (ledge.Kind == "Button" and ledge.CenterX and not self.Held) then
			local size = ledge.Spec.Body*ledge.Scale*ledge.Ratio*.8
			if ((ledge.CenterX-x)^2 + (ledge.CenterY-y)^2 < size*size) then return end
		end
	end
	for index = #self.Things, 1, -1 do
		local thing = self.Things[index]
		if (thing.Take and not thing.Gone and not thing.Flight) then
			local reach = math.max(thing.Reach or thing.Size*.5, 14)
			if ((thing.X-x)^2 + (thing.Y-y)^2 < reach*reach) then return thing end
		end
	end
end

Stage.Press = function(self)
	local thing = self.CursorX and self.Alpha == 1 and self:At(self.CursorX, self.CursorY)
	if (not thing) then return end
	if (thing.Take == "tap") then thing.OnTap(thing) return end
	self.Held, self.Travel = thing, 0
	thing.Resting = nil
	if (thing.Take ~= "hold") then thing.Ledge = nil end
	if (thing.OnTake) then thing.OnTake(thing) end
end

Stage.Release = function(self)
	local thing = self.Held
	self.Held = nil
	if (not thing) then return end
	if (thing.OnTap and self.Travel < 8) then thing.OnTap(thing) return end
	local speed = math.sqrt(thing.SpeedX^2 + thing.SpeedY^2)
	if (speed > 1500) then thing.SpeedX, thing.SpeedY = thing.SpeedX*1500/speed, thing.SpeedY*1500/speed end
	if (thing.OnDrop) then thing.OnDrop(thing, math.min(1500, speed)) end
end

-- How close the cursor is; far away when it cannot be read.
Stage.Away = function(self, thing)
	if (not self.CursorX) then return 9999 end
	return math.sqrt((thing.X-self.CursorX)^2 + (thing.Y-self.CursorY)^2)
end

-- A quick hand pushes light things along. True when it did.
Stage.Blow = function(self, thing, reach, share)
	local away = self:Away(thing)
	if (away > reach or self.Speed < 220) then return false end
	local force = (1-away/reach)*(share or .5)
	thing.SpeedX = math.max(-520, math.min(520, thing.SpeedX + self.MoveX*force))
	thing.SpeedY = math.max(-520, math.min(520, thing.SpeedY + self.MoveY*force))
	return true
end

-- Stalks growing on every edge, bending in the wind and away from the cursor.
Stage.Plant = function(self, count, art, size, update)
	for index = 1, count do
		local ledge, node = self:Spot()
		self:Add({ Art = art, Size = Roll(.75, 1.15)*size, Ledge = ledge, Node = node, Lift = size*.36, Layer = index%3-1,
			Flip = index%2 == 0, Stalk = true, Lean = 0, Grown = 0, Update = function(stalk, step)
				stalk.Grown = math.min(1, stalk.Grown + step/2.5)
				local away, push = self:Away(stalk), 0
				if (away < 52) then push = (stalk.X >= self.CursorX and 1 or -1)*(1-away/52)*size*.7 end
				local wind = (math.sin(self.Clock*1.1 + stalk.X*.012) + .4*math.sin(self.Clock*2.3 + stalk.X*.03))*size*.07
				stalk.Lean = stalk.Lean + (push+wind-stalk.Lean)*math.min(1, step*7)
				if (update) then update(stalk, step) end
			end })
	end
end

-- Every frame
---------------------------------------------------------------------
local Land = function(self, thing, ledge, top, foot)
	local speed = -thing.SpeedY
	thing.Y = top+foot
	if (thing.OnLand and thing.OnLand(thing, ledge, speed)) then return end
	thing.SpeedY = speed > 90 and speed*(thing.Bounce or .3) or 0
	thing.Resting = thing.SpeedY == 0 and ledge or nil
end

local Fall = function(self, thing, step)
	local fromFoot = thing.Y - (thing.Foot or thing.Size*.42)
	if (thing.Drag) then
		local drag = math.exp(-thing.Drag*step)
		thing.SpeedX, thing.SpeedY = thing.SpeedX*drag, thing.SpeedY*drag
	end
	thing.SpeedY = thing.SpeedY - GRAVITY*(thing.Weight or 1)*step
	thing.X, thing.Y = thing.X + thing.SpeedX*step, thing.Y + thing.SpeedY*step
	if (thing.Walls ~= false and (thing.X < 12 or thing.X > self.Width-12)) then
		thing.X, thing.SpeedX = math.max(12, math.min(self.Width-12, thing.X)), -thing.SpeedX*.4
	end
	-- What slides follows the surface down as well as up.
	local on = thing.Resting
	thing.Resting = nil
	if (thing.Lands and thing.SpeedY <= 0) then
		local foot = thing.Foot or thing.Size*.42
		local low = thing.Y-foot
		for index = 2, #self.Scene.Ledges do
			local ledge = self.Scene.Ledges[index]
			local top = ledge:SurfaceAt(thing.X)
			-- Only from above; a slope may lift what slides along it a little.
			if (top and low <= top + (on == ledge and 6 or 0) and fromFoot >= top-5) then Land(self, thing, ledge, top, foot) break end
		end
		local floor = self:Floor(thing.X)
		if (not thing.Gone and not thing.Resting and thing.Y-foot <= floor + (on == self.Scene.Ground and 6 or 0)) then Land(self, thing, self.Scene.Ground, floor, foot) end
	end
	if (thing.Resting) then
		thing.SpeedX = thing.SpeedX*math.exp(-(thing.Rub or 3)*step)
		if (not thing.Rolls) then thing.Angle = thing.Angle*math.exp(-8*step) end
		if (math.abs(thing.SpeedX) < 6) then thing.SpeedX = 0 end
	end
	if (thing.Rolls) then
		thing.Angle = thing.Angle - thing.SpeedX*step/(thing.Size*.42)
	elseif (thing.Spin and not thing.Resting) then
		thing.Angle = thing.Angle + thing.Spin*step
	end
end

local Move = function(self, thing, step)
	thing.Age = thing.Age+step
	if (thing.Of and thing.Of.Gone) then return self:Remove(thing) end
	if (thing.Life) then
		thing.Life = thing.Life-step
		if (thing.Life <= 0) then return self:Remove(thing) end
	end
	local flight = thing.Flight
	if (flight) then
		flight.Time = math.min(flight.Whole, flight.Time+step)
		local part = flight.Time/flight.Whole
		local smooth = part*part*(3-2*part)
		local x, y = flight.Goal()
		thing.X, thing.Y = flight.X + (x-flight.X)*smooth, flight.Y + (y-flight.Y)*smooth + flight.Arc*4*part*(1-part)
		if (part == 1) then
			thing.Flight, thing.SpeedX, thing.SpeedY = nil, 0, 0
			if (flight.Done) then flight.Done(thing) end
		end
	elseif (thing.Ledge) then
		thing.Hidden = not thing.Ledge.CenterX
		if (not thing.Hidden) then
			local x, y = self:Place(thing.Ledge, thing.Node)
			thing.X, thing.Y = x + (thing.Shift or 0), y + (thing.Lift or 0)
		end
	elseif (thing == self.Held) then
		if (thing.Take == "hold") then
			if (thing.OnHold) then thing.OnHold(thing, step) end
		else
			local follow = 1-math.exp(-16*step)
			thing.X, thing.Y = self.CursorX, self.CursorY
			thing.SpeedX, thing.SpeedY = thing.SpeedX + (self.MoveX-thing.SpeedX)*follow, thing.SpeedY + (self.MoveY-thing.SpeedY)*follow
			if (thing.OnHold) then thing.OnHold(thing, step) end
		end
	elseif (not thing.Fixed) then
		Fall(self, thing, step)
	end
	if (thing.Update and not thing.Gone) then thing.Update(thing, step) end
end

local PaintAtlas = function(thing, wide, tall, resized)
	local texture, cell = thing.Texture, thing.Cell or 0
	if (cell ~= thing.AtCell or thing.Flip ~= thing.AtFlip) then
		local columns, rows = thing.Atlas[1], thing.Atlas[2]
		local u, v = (cell%columns)/columns, math.floor(cell/columns)/rows
		local right = u+1/columns
		if (thing.Flip) then u, right = right, u end
		texture:SetTexCoord(u, right, v, v+1/rows)
		thing.AtCell, thing.AtFlip = cell, thing.Flip
	end
	if (resized or thing.Angle ~= thing.AtAngle) then
		-- Tilt the quad itself so rotation never resamples the neighboring cells.
		local angle = thing.Angle
		local c, s = math.cos(angle)-1, math.sin(angle)
		local xc, xs, yc, ys = wide*c/2, wide*s/2, tall*c/2, tall*s/2
		texture:SetVertexOffset(1, -xc-ys, -xs+yc)
		texture:SetVertexOffset(2, -xc+ys, -xs-yc)
		texture:SetVertexOffset(3,  xc-ys,  xs+yc)
		texture:SetVertexOffset(4,  xc+ys,  xs-yc)
		thing.AtAngle = angle
	end
end

local ResetCorners = function(thing)
	local texture = thing.Texture
	if (thing.Atlas or thing.Lean) then
		texture:SetVertexOffset(1, 0, 0)
		texture:SetVertexOffset(3, 0, 0)
	end
	if (thing.Atlas) then
		texture:SetVertexOffset(2, 0, 0)
		texture:SetVertexOffset(4, 0, 0)
	end
end

-- Most things lie still most of the time, so only what changed is handed to the client.
local Paint = function(self, thing)
	local texture, grown = thing.Texture, thing.Grown or 1
	local wide, tall = thing.Size, (thing.Tall or thing.Size)*grown
	local x, y = thing.X, thing.Y - (1-grown)*(thing.Tall or thing.Size)*.5
	wide, tall = math.max(.1, wide*(thing.Wide or 1)), math.max(.1, tall)
	local resized = wide ~= thing.AtWide or tall ~= thing.AtTall
	if (resized) then
		thing.AtWide, thing.AtTall = wide, tall
		texture:SetSize(wide, tall)
	end
	if (x ~= thing.AtX or y ~= thing.AtY) then
		thing.AtX, thing.AtY = x, y
		texture:SetPoint("CENTER", thing.Parent, "BOTTOMLEFT", x, y)
	end
	-- A stalk bends: its root stays, its upper corners lean over.
	if (thing.Atlas) then
		PaintAtlas(thing, wide, tall, resized)
	elseif (thing.Lean) then
		texture:SetVertexOffset(1, thing.Lean, -math.abs(thing.Lean)*.25)
		texture:SetVertexOffset(3, thing.Lean, -math.abs(thing.Lean)*.25)
	elseif (thing.Angle ~= thing.AtAngle) then
		thing.AtAngle = thing.Angle
		texture:SetRotation(thing.Angle)
	end
	local alpha = thing.Alpha*self.Alpha
	if (thing.Life and thing.Life < (thing.Fade or .5)) then alpha = alpha*thing.Life/(thing.Fade or .5) end
	if (thing.Rise and thing.Age < thing.Rise) then alpha = alpha*thing.Age/thing.Rise end
	alpha = thing.Hidden and 0 or math.max(0, math.min(1, alpha))
	if (alpha ~= thing.AtAlpha) then
		thing.AtAlpha = alpha
		texture:SetAlpha(alpha)
	end
end

Stage.Update = function(self, step, width, height, cursorX, cursorY, moveX, moveY)
	local leaving = self.Scene.Melting
	self.Width, self.Height, self.CursorX, self.CursorY = width, height, cursorX, cursorY
	self.MoveX, self.MoveY = moveX, moveY
	self.Speed = math.sqrt(moveX*moveX + moveY*moveY)
	self.Clock = self.Clock+step
	-- Back to the game: everything fades within a few seconds, and only starts
	-- over when it was gone before the next break.
	self.Alpha = math.max(0, math.min(1, self.Alpha + (leaving and -step/LEAVE or step)))
	if (leaving) then
		self.Held = nil
		if (self.Alpha == 0) then return self:Clear() end
	elseif (not self.Running) then
		self.Running, self.Alpha = true, 1
		self.Game.Begin(self)
	end
	if (self.Held) then
		self.Travel = self.Travel + self.Speed*step
		-- The release can be missed when another frame takes the mouse.
		if (not cursorX or not IsMouseButtonDown("LeftButton")) then self:Release() end
	end
	if (not leaving) then
		for index = #self.Events, 1, -1 do
			local event = self.Events[index]
			if (event and event.At <= self.Clock) then
				table.remove(self.Events, index)
				event.Action()
			end
		end
		if (self.Game.Update) then self.Game.Update(self, step) end
	end
	local things, index = self.Things, 1
	while (index <= #things) do
		if (not things[index].Gone) then Move(self, things[index], step) end
		index = index+1
	end
	local kept = 0
	for place = 1, #things do
		local thing = things[place]
		if (thing.Gone) then
			ResetCorners(thing)
			thing.Texture:Hide()
			local free = self.Free[thing.Home]
			free[#free+1] = thing.Texture
		else
			kept = kept+1
			things[kept] = thing
			Paint(self, thing)
		end
	end
	for place = #things, kept+1, -1 do things[place] = nil end
end

Stage.Clear = function(self)
	for _, thing in ipairs(self.Things) do
		ResetCorners(thing)
		thing.Gone = true
		thing.Texture:Hide()
		local free = self.Free[thing.Home]
		free[#free+1] = thing.Texture
	end
	self.Things, self.Events, self.Timers, self.State = {}, {}, {}, {}
	self.Held, self.Running, self.Room = nil, nil, nil
end

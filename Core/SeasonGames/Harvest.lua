-- Harvest Festival: calm. Ripe corn sways on everything. A long, unhurried stroke cuts it;
-- a hasty one only bends it. The last sheaf is bound by hand into a corn dolly, where the
-- spirit of the corn lives through the winter: it stays on the minimap until spring.
local _, ns = ...
local Roll = ns.SeasonEngine.Roll
local STALKS = 60
local SLOW, FAST = 50, 620 -- the speed of a good stroke
local REACH = 30

local Clamp = function(value, low, high)
	return math.max(low, math.min(high, value))
end

-- Check the whole stroke, including passes that start and end outside the grain.
local StrokeDistance = function(stage, x, y, step)
	if (not stage.CursorX or stage.Speed < SLOW) then return math.huge end
	local dx, dy = stage.MoveX*step, stage.MoveY*step
	local ox, oy = x-stage.CursorX, y-stage.CursorY
	local length = dx*dx+dy*dy
	if (length == 0) then return math.huge end
	local back = Clamp(-(ox*dx+oy*dy)/length, 0, 1)
	return math.sqrt((ox+dx*back)^2+(oy+dy*back)^2)
end

local Scatter = function(stage, thing, step)
	if (stage.Speed < (thing.Chaff and 220 or FAST)) then return end
	local reach = (thing.Chaff and 34 or 44)
	local force = math.max(0, 1-StrokeDistance(stage, thing.X, thing.Y, step)/reach)*math.min(1, step*7)
	if (force == 0) then return end
	thing.SpeedX = Clamp(thing.SpeedX+stage.MoveX*force, -360, 360)
	thing.SpeedY = Clamp(math.max(thing.SpeedY+stage.MoveY*force, 250*force), -260, 260)
	thing.Resting = nil
end

-- The dolly
---------------------------------------------------------------------
local dolly
local Kept = function()
	local global = ns.db and ns.db.global
	return global and global.seasonKeep and global.seasonKeep.harvest
end

-- From the harvest it was made in to the start of the next spring.
ns.SeasonGames.IsWintering = function()
	local kept = Kept()
	local year, month, day = ns.API.GetCalendarDate()
	if (not kept or not kept.Dolly or type(year) ~= "number" or type(month) ~= "number" or type(day) ~= "number") then return false end
	local today, made = month*100+day, kept.Dolly
	return (year == made and today >= 911) or (year == made+1 and today < 320)
end

ns.SeasonGames.UpdateDolly = function(allowed)
	if (InCombatLockdown()) then return end
	local minimap = ns:GetModule("Minimap", true)
	local anchor = minimap and minimap:IsEnabled() and minimap.frame
	local shown = allowed and anchor ~= nil and anchor ~= false and ns.SeasonGames.IsWintering()
	if (shown and not dolly) then
		local frame = CreateFrame("Frame", nil, anchor)
		frame:EnableMouse(false)
		frame:SetFrameLevel(anchor:GetFrameLevel()+10)
		frame:SetSize(30, 30)
		frame:SetPoint("CENTER", anchor, "CENTER", -(anchor:GetWidth() or 196)*.42, -(anchor:GetHeight() or 196)*.42)
		ns.SeasonEngine.Sprite(frame, "Seasons\\harvest-dolly", "OVERLAY"):SetAllPoints(frame)
		dolly = frame
	end
	if (dolly) then dolly:SetShown(shown) end
end

-- The harvest
---------------------------------------------------------------------
local Sow
local Bind = function(stage)
	local x, y = stage:Clearing(), nil
	y = stage:Floor(x)+44
	stage:Add({ Art = "newyear-flash", Size = 170, Tint = { 1, .8, .35 }, Glow = true, Alpha = .4, X = x, Y = y, Fixed = true, Rise = 1.5, Sheaf = true, Layer = 0 })
	local sheaf = stage:Add({ Art = "harvest-sheaf", Size = 92, X = x, Y = y, Fixed = true, Rise = 1.5, Take = "hold", Work = 0, Layer = 2, Sheaf = true })
	sheaf.OnHold = function(self, step)
		self.Work = self.Work+step
		local pull = Clamp((stage.CursorX-self.X)/90, -.24, .24)
		self.Angle = self.Angle + (pull+.12*math.sin(self.Work*9)-self.Angle)*math.min(1, step*12)
		self.Size = 92 - 18*self.Work
		if (stage:Due("straw", .12)) then stage:Burst(self.X, self.Y, 2, "harvest-straw", { Size = 20, Weight = .25, Life = 1.6 }) end
		if (self.Work < 1.8) then return end
		local made = stage:Add({ Art = "harvest-dolly", X = self.X, Y = self.Y, Size = 74, Fixed = true, Layer = 6 })
		for _, thing in ipairs(stage.Things) do if (thing.Sheaf) then stage:Dismiss(thing, .4) end end
		stage.Held = nil
		stage:After(1.6, function()
			local map = stage:Find("Minimap")
			stage:Fly(made, function()
				if (map and map.CenterX) then return map.CenterX - map.Scale*map.Ratio*.42, map.CenterY - map.Scale*map.Ratio*.42 end
				return stage.Width-60, stage.Height-60
			end, 3, 120, function()
				made.Size = 30
				stage:Burst(made.X, made.Y, 10, "newyear-spark", { Glow = true, Size = 14, Tints = { { 1, .85, .4 } } })
				-- A test date makes no dolly for the real winter.
				local kept = stage:Kept()
				kept.Dolly = kept.Year
				stage:Dismiss(made, ns.SeasonGames.IsWintering() and .5 or 12)
				if (ns.SeasonPlay.UpdateDolly) then ns.SeasonPlay:UpdateDolly() end
			end)
		end)
		stage:After(9, function() Sow(stage) end)
	end
end

local Cut = function(stage, stalk, byHand)
	stalk.Texture:SetVertexOffset(1, 0, 0)
	stalk.Texture:SetVertexOffset(3, 0, 0)
	local vx, vy = byHand and stage.MoveX or 0, byHand and stage.MoveY or 0
	local side = vx >= 0 and -1 or 1
	stalk.Angle = Clamp(-(stalk.Lean or 0)/stalk.Size, -.7, .7)
	stalk.Stalk, stalk.Lean, stalk.Ledge = nil, nil, nil
	stalk.Weight, stalk.Drag, stalk.SpeedX, stalk.SpeedY, stalk.Spin = .42, 1.1, vx*.26, 60+Clamp(vy*.18, -35, 75), side*Roll(1.7, 2.9)
	stalk.Lands, stalk.Foot, stalk.Rub, stalk.Bounce = true, stalk.Size*.15, 5, .15
	stalk.Update = function(self, step)
		if (self.Resting) then self.Angle = self.Angle+(side*1.48-self.Angle)*math.min(1, step*24) end
		Scatter(stage, self, step)
	end
	if (byHand) then
		for _ = 1, 2 do
			stage:Add({ Art = "harvest-straw", Chaff = true, Size = Roll(11, 19), Layer = 3,
				X = stalk.X + Roll(-9, 9), Y = stalk.Y+stalk.Size*.23, SpeedX = vx*.30+Roll(-34, 34),
				SpeedY = stalk.SpeedY+Roll(30, 95), Spin = side*Roll(3, 8), Weight = .20, Drag = 1.8,
				Foot = 2, Lands = true, Bounce = .12, Rub = 7, Life = Roll(2.4, 3.4), Fade = .7,
				Update = function(straw, step) Scatter(stage, straw, step) end })
		end
	end
	stalk.Cut, stalk.Life, stalk.Fade = true, 5, 1.2
	stage.State.Standing = stage.State.Standing-1
	if (stage.State.Standing == 0) then stage:After(1.5, function() Bind(stage) end) end
end

Sow = function(stage)
	stage.State.Standing = STALKS
	stage:Plant(STALKS, "harvest-stalk", 62, function(stalk, step)
		if (stalk.Hidden) then return end
		local swing = stalk.Swing or 0
		local x = stalk.X+swing*.5
		local distance = StrokeDistance(stage, x, stalk.Y, step)
		local wind = (math.sin(stage.Clock*1.1+stalk.X*.012)+.4*math.sin(stage.Clock*2.3+stalk.X*.03))*.07
		local push = math.max(0, 1-distance/54)*Clamp(stage.MoveX/FAST, -1, 1)
		stalk.SwingSpeed = ((stalk.SwingSpeed or 0)+((wind+push)*stalk.Size*.85-swing)*75*step)/(1+8*step)
		stalk.Swing = Clamp(swing+stalk.SwingSpeed*step, -stalk.Size*.6, stalk.Size*.6)
		stalk.Lean = stalk.Swing
		if (stalk.Grown == 1 and stage.Speed > SLOW and stage.Speed < FAST and distance < REACH) then Cut(stage, stalk, true) end
	end)
end

ns.SeasonGames.harvest = {
	Keeps = true,
	Begin = function(stage) Sow(stage) end,
	Finale = function(stage)
		for index = 1, #stage.Things do
			local thing = stage.Things[index]
			if (thing.Stalk and stage.State.Standing > 0) then thing.Grown = 1; Cut(stage, thing) end
		end
	end
}

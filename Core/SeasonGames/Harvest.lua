-- Harvest Festival: calm. Ripe corn sways on everything. A long, unhurried stroke cuts it;
-- a hasty one only bends it. The last sheaf is bound by hand into a corn dolly, where the
-- spirit of the corn lives through the winter: it stays on the minimap until spring.
local _, ns = ...
local Roll = ns.SeasonEngine.Roll
local STALKS = 60
local SLOW, FAST = 50, 620 -- the speed of a good stroke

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
		self.Angle = .12*math.sin(self.Work*9)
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

local Cut = function(stage, stalk)
	stalk.Texture:SetVertexOffset(1, 0, 0)
	stalk.Texture:SetVertexOffset(3, 0, 0)
	stalk.Stalk, stalk.Lean, stalk.Ledge, stalk.Update = nil, nil, nil, nil
	stalk.Weight, stalk.Drag, stalk.SpeedX, stalk.SpeedY, stalk.Spin = .14, .8, stage.MoveX*.12, Roll(20, 60), (stage.MoveX > 0 and -1 or 1)*Roll(.5, 1.2)
	stalk.Cut, stalk.Life, stalk.Fade = true, 5, 1.2
	stage.State.Standing = stage.State.Standing-1
	if (stage.State.Standing == 0) then stage:After(1.5, function() Bind(stage) end) end
end

Sow = function(stage)
	stage.State.Standing = STALKS
	stage:Plant(STALKS, "harvest-stalk", 62, function(stalk)
		if (stalk.Grown == 1 and stage.Speed > SLOW and stage.Speed < FAST and stage:Away(stalk) < 30) then Cut(stage, stalk) end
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

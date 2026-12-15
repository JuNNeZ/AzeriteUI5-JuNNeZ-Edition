--[[

	The MIT License (MIT)

	Copyright (c) 2026 Lars Norberg
	Copyright (c) 2026 Jonas "JuNNeZ" Andersen (JuNNeZ Edition modifications)

	Permission is hereby granted, free of charge, to any person obtaining a copy
	of this software and associated documentation files (the "Software"), to deal
	in the Software without restriction, including without limitation the rights
	to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
	copies of the Software, and to permit persons to whom the Software is
	furnished to do so, subject to the following conditions:

	The above copyright notice and this permission notice shall be included in all
	copies or substantial portions of the Software.

	THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
	IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
	FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
	AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
	LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
	OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
	SOFTWARE.

--]]
--[[

	Energy and mana ticks on Forever (/az -> Unit Frames -> Player -> Show energy and mana ticks).

	Classic power regenerates in server ticks of about two seconds, and mana only
	after five seconds without spending any. A spark climbs the Power Crystal
	(energy) or the Mana Orb (mana) and reaches the top when the next tick is due;
	while the five-second rule runs it climbs once over those five seconds instead.

	Power values may be secret, so nothing here reads them. A tick is recognised by
	WHEN the player's power changes: an update that does not come within a moment
	of a spell's cost is taken to be a tick. Full energy sends no updates, so the
	cycle carries on from the last tick seen. Full mana hides the spark through
	UnitPowerPercent and a step curve whose result goes straight to the texture's
	alpha, never into a Lua comparison. The timing approach is the one ElvUI's
	EnergyManaRegen plugin uses; this is our own implementation.

	Forever only: Retail power regenerates continuously and has no ticks.

--]]
local _, ns = ...

local PowerTicks = {}
ns.PowerTicks = PowerTicks

local GetTime = GetTime
local UnitPowerType = UnitPowerType
local issecretvalue = issecretvalue or function() return false end

-- Tunables. Exposed for the harness.
PowerTicks.TICK = 2          -- seconds between server ticks
PowerTicks.FIVE_SECONDS = 5  -- the five-second rule
PowerTicks.COST_WINDOW = .1  -- a power change this close to a cast is its cost, not a tick

-- Colours: energy, mana regen, five-second rule. ADD-blended over our own art.
local COLORS = {
	ENERGY = { 1, .9, .55, .9 },
	MANA = { .55, .8, 1, .9 },
	FIVE = { 1, .75, .35, .9 }
}
PowerTicks.COLORS = COLORS

local MANA = (Enum and Enum.PowerType and Enum.PowerType.Mana) or 0

-- Spell cost lookup: C_Spell on modern clients, the global on older ones.
local GetSpellPowerCost = (C_Spell and C_Spell.GetSpellPowerCost) or _G.GetSpellPowerCost

-- Returns true when the spell spends the given power type.
local SpellCosts = function(spellID, powerType)
	if (not GetSpellPowerCost or spellID == nil or issecretvalue(spellID)) then
		return false
	end
	local ok, costs = pcall(GetSpellPowerCost, spellID)
	if (not ok or type(costs) ~= "table") then
		return false
	end
	for _, info in ipairs(costs) do
		local ptype, cost = info.type, info.cost
		if (ptype ~= nil and cost ~= nil and not issecretvalue(ptype) and not issecretvalue(cost)) then
			if (ptype == powerType and cost > 0) then
				return true
			end
		end
	end
	return false
end
PowerTicks.SpellCosts = SpellCosts

-- The resource ticks are drawn for, or nil when the player's power has none.
local GetTickPower = function()
	local ptype, token = UnitPowerType("player")
	if (token == nil or issecretvalue(token)) then
		return nil
	end
	if (token == "ENERGY" or token == "MANA") then
		return token
	end
	return nil
end
PowerTicks.GetTickPower = GetTickPower

-- Progress (0..1) of the spark and which colour it uses, for the given time.
-- Pure: depends only on the element's recorded times, so the harness can drive it.
PowerTicks.GetProgress = function(element, now)
	local token = element.token
	if (not token) then
		return nil
	end
	if (token == "MANA" and element.lastCast) then
		local since = now - element.lastCast
		if (since >= 0 and since < PowerTicks.FIVE_SECONDS) then
			return since / PowerTicks.FIVE_SECONDS, "FIVE"
		end
	end
	local last = element.lastTick
	if (not last) then
		return nil
	end
	local since = now - last
	if (since < 0) then
		return 0, token
	end
	return (since % PowerTicks.TICK) / PowerTicks.TICK, token
end

-- Commit a change that has had time to be claimed by a cast's cost.
local CommitPending = function(element, now)
	local pending = element.pending
	if (pending and now - pending >= PowerTicks.COST_WINDOW) then
		element.pending = nil
		element.lastTick = pending
	end
end
PowerTicks.CommitPending = CommitPending

-- Event logic, kept apart from frames so the harness can feed it.
PowerTicks.OnPowerUpdate = function(element, powerToken, now)
	if (powerToken == nil or issecretvalue(powerToken) or powerToken ~= element.token) then
		return
	end
	if (element.lastCost and now - element.lastCost < PowerTicks.COST_WINDOW) then
		return -- the cost of the cast that just went off
	end
	element.pending = now
end

PowerTicks.OnSpellcast = function(element, spellID, now)
	local token = element.token
	if (not token) then
		return
	end
	local ptype = (token == "MANA") and MANA or ((Enum and Enum.PowerType and Enum.PowerType.Energy) or 3)
	if (not SpellCosts(spellID, ptype)) then
		return
	end
	element.lastCost = now
	if (element.pending and now - element.pending < PowerTicks.COST_WINDOW) then
		element.pending = nil -- that change was this cost
	end
	if (token == "MANA") then
		element.lastCast = now
	end
end

PowerTicks.Reset = function(element)
	element.token = GetTickPower()
	element.pending = nil
	element.lastCost = nil
	element.lastCast = nil
	-- Keep lastTick across form changes only for the same resource.
	if (element.lastToken ~= element.token) then
		element.lastTick = nil
	end
	element.lastToken = element.token
end

-- Frames ----------------------------------------------------------------------

local GetTarget = function(element)
	local owner = element.__owner
	if (not owner) then
		return nil
	end
	if (element.token == "MANA") then
		local orb = owner.ManaOrb
		if (orb and orb:IsShown()) then
			return orb, true
		end
	end
	local power = owner.Power
	if (power and power:IsShown()) then
		return power, false
	end
	return nil
end

local fullCurve
local GetFullManaCurve = function()
	if (fullCurve ~= nil) then
		return fullCurve or nil
	end
	fullCurve = false
	if (UnitPowerPercent and C_CurveUtil and C_CurveUtil.CreateCurve and Enum and Enum.LuaCurveType and Enum.LuaCurveType.Step) then
		local curve = C_CurveUtil.CreateCurve()
		curve:SetType(Enum.LuaCurveType.Step)
		curve:AddPoint(0, 1)
		curve:AddPoint(1, 0)
		fullCurve = curve
	end
	return fullCurve or nil
end

local Paint = function(element, now)
	local spark = element.Spark
	local progress, colorKey = PowerTicks.GetProgress(element, now)
	local target, isOrb = GetTarget(element)
	if (not progress or not target) then
		spark:Hide()
		return
	end
	local height = target:GetHeight() or 0
	local width = target:GetWidth() or 0
	if (height <= 0 or width <= 0) then
		spark:Hide()
		return
	end
	-- The orb's round glass leaves its edges empty, so its spark stays inside.
	local inset = isOrb and height * .12 or 0
	local y = inset + (height - inset * 2) * progress
	spark:ClearAllPoints()
	spark:SetPoint("CENTER", target, "BOTTOM", 0, y)
	spark:SetSize(width * (isOrb and .6 or .75), 12)
	local color = COLORS[colorKey] or COLORS.ENERGY
	spark:SetVertexColor(color[1], color[2], color[3], 1)
	local alpha = color[4]
	if (element.token == "MANA" and colorKey ~= "FIVE") then
		-- Full mana: no tick to wait for. The curve's result goes straight to the widget.
		local curve = GetFullManaCurve()
		if (curve) then
			local ok, value = pcall(UnitPowerPercent, "player", MANA, true, curve)
			if (ok and value ~= nil) then
				spark:SetAlpha(value)
				spark:Show()
				return
			end
		end
	end
	spark:SetAlpha(alpha)
	spark:Show()
end
PowerTicks.Paint = Paint

local OnUpdate = function(self, elapsed)
	local element = self.element
	local now = GetTime()
	CommitPending(element, now)
	Paint(element, now)
end

local OnEvent = function(self, event, unit, arg2, arg3)
	local element = self.element
	local now = GetTime()
	if (event == "UNIT_POWER_UPDATE" or event == "UNIT_POWER_FREQUENT") then
		PowerTicks.OnPowerUpdate(element, arg2, now)
	elseif (event == "UNIT_SPELLCAST_SUCCEEDED") then
		PowerTicks.OnSpellcast(element, arg3, now)
	else
		PowerTicks.Reset(element)
		self:SetShown(element.token ~= nil)
	end
end

-- Creates the element on the player frame. Does nothing outside Forever.
PowerTicks.Attach = function(owner)
	if (not ns.IsForever or not owner or owner.PowerTicks) then
		return
	end
	local frame = CreateFrame("Frame", nil, owner)
	frame:Hide()
	local level = (owner.Power and owner.Power:GetFrameLevel()) or owner:GetFrameLevel()
	frame:SetFrameLevel(level + 6)
	frame:SetAllPoints(owner)
	frame:EnableMouse(false)

	-- The same spark art the Power Crystal and the castbars already use.
	local spark = frame:CreateTexture(nil, "OVERLAY", nil, 4)
	spark:SetTexture([[Interface\CastingBar\UI-CastingBar-Spark]])
	spark:SetBlendMode("ADD")
	spark:Hide()

	local element = { __owner = owner, Frame = frame, Spark = spark }
	frame.element = element
	owner.PowerTicks = element
	return element
end

-- Turns the element on or off. Safe to call repeatedly.
PowerTicks.SetEnabled = function(owner, enabled)
	local element = owner and owner.PowerTicks
	if (not element) then
		return
	end
	local frame = element.Frame
	enabled = enabled and true or false
	if (element.enabled == enabled) then
		return
	end
	element.enabled = enabled
	if (enabled) then
		frame:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
		frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
		frame:RegisterUnitEvent("UNIT_DISPLAYPOWER", "player")
		frame:RegisterEvent("PLAYER_ENTERING_WORLD")
		frame:SetScript("OnEvent", OnEvent)
		frame:SetScript("OnUpdate", OnUpdate)
		PowerTicks.Reset(element)
		frame:SetShown(element.token ~= nil)
	else
		frame:UnregisterAllEvents()
		frame:SetScript("OnEvent", nil)
		frame:SetScript("OnUpdate", nil)
		element.Spark:Hide()
		frame:Hide()
	end
end

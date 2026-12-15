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
local _, ns = ...

local L = LibStub("AceLocale-3.0"):GetLocale((...))

local StatusBars = ns:NewModule("PlayerStatusBars", "LibMoreEvents-1.0")

local LibSpinBar = LibStub("LibSpinBar-1.0")

-- Lua API
local ipairs = ipairs
local math_floor = math.floor
local math_min = math.min
local string_format = string.format
local type = type
local unpack = unpack

-- GLOBALS: CreateFrame
-- GLOBALS: GameTooltip, GameTooltip_SetDefaultAnchor
-- GLOBALS: UnitLevel, UnitSex, UnitXP, UnitXPMax
-- GLOBALS: C_Timer, GetTime, SecondsToTime
-- GLOBALS: IsResting, IsPlayerAtEffectiveMaxLevel, IsXPUserDisabled
-- GLOBALS: GetNumFactions, GetWatchedFactionInfo, GetRestState, GetTimeToWellRested, GetXPExhaustion, GetText
-- GLOBALS: C_GameRules, Enum, issecretvalue
-- GLOBALS: COMBAT_XP_GAIN, EXHAUST_TOOLTIP1, EXHAUST_TOOLTIP2, EXHAUST_TOOLTIP4, UNIT_LEVEL_TEMPLATE

-- Addon API
local Colors = ns.Colors
local AbbreviateNumber = ns.API.AbbreviateNumber

local getScale = function()
	local mod = ns:GetModule("Minimap", true)
	return mod and mod:GetScale() or 1
end

local get = function(...)
	local args
	if (type((...)) == "table") then
		args = { unpack((...)) }
	else
		args = { ... }
	end
	local scale = getScale()
	for i,val in ipairs(args) do
		if (type(val) == "number") then
			args[i] = val / scale
		end
	end
	return unpack(args)
end

-- Blizzard also hides its XP bar under a game rule, besides the level cap and turned off XP
-- (GameRulesUtil.CanShowExperienceBar in Blizzard_SharedXML/GameRulesUtil.lua, the same on
-- Forever). The rule's answer is a plain bool in GameRulesDocumentation.lua, but an
-- unreadable one keeps the bar as it was rather than hiding it on a guess.
local IsExperienceBarRuleActive = function()
	if (not (C_GameRules and C_GameRules.IsGameRuleActive and Enum and Enum.GameRule and Enum.GameRule.ExperienceBarDisabled)) then
		return false
	end
	local isActive = C_GameRules.IsGameRuleActive(Enum.GameRule.ExperienceBarDisabled)
	if (issecretvalue and issecretvalue(isActive)) then
		return false
	end
	return isActive == true
end

-- Blizzard's tracking manager refreshes on these too (RegisterEvents in
-- Blizzard_ActionBar/Mainline/StatusTrackingManagerOverrides.lua, and Forever's
-- Blizzard_StatusTrackingBar copy). Without the first, a tracked renown faction could keep
-- its old "Renown N" label until the next UPDATE_FACTION; the other two move the level cap
-- that hides the XP bar. Each is registered only where the client has it.
local AVAILABLE_ONLY_EVENTS = {
	"MAJOR_FACTION_RENOWN_LEVEL_CHANGED",
	"PLAYER_MAX_LEVEL_UPDATE",
	"UPDATE_EXPANSION_LEVEL"
}

-- Full clear of any cancelled fade-ins
local Button_Clear = function(button)
	button.Frame:Hide()
	button.Frame:SetAlpha(0)
	button.Frame.isMouseOver = nil
	button:SetScript("OnUpdate", nil)
	button.fading = nil
	button.fadeDirection = nil
	button.fadeDuration = 0
	button.fadeDelay = 0
	button.timeFading = 0
end

local Button_OnUpdate = function(button, elapsed)
	if (button.fadeDelay > 0) then
		local fadeDelay = button.fadeDelay - elapsed
		if (fadeDelay > 0) then
			button.fadeDelay = fadeDelay
			return
		end
		button.fadeDelay = 0
		button.timeFading = 0
	end

	button.timeFading = button.timeFading + elapsed

	if (button.fadeDirection == "OUT") then
		local alpha = 1 - (button.timeFading / button.fadeDuration)
		if (alpha > 0) then
			button.Frame:SetAlpha(alpha)
		else
			button:SetScript("OnUpdate", nil)
			button.Frame:Hide()
			button.Frame:SetAlpha(0)
			button.fading = nil
			button.fadeDirection = nil
			button.fadeDuration = 0
			button.timeFading = 0
		end

	elseif (button.fadeDirection == "IN") then
		local alpha = button.timeFading / button.fadeDuration
		if (alpha < 1) then
			button.Frame:SetAlpha(alpha)
		else
			button:SetScript("OnUpdate", nil)
			button.Frame:SetAlpha(1)
			button.fading = nil
			button.fadeDirection = nil
			button.fadeDuration = 0
			button.timeFading = 0
		end
	end
end

-- This method is called upon entering or leaving
-- either the toggle button or the visible ring frame.
-- Its purpose should be to decide ring frame visibility.
local Button_UpdateFrame = function(button)

	-- Move towards full visibility if we're over the toggle or the visible frame
	if (button.isMouseOver) then

		-- If we entered while fading, it's most likely a fade-out that needs to be reversed.
		if (button.fading) then

			-- Reverse the fade-out.
			if (button.fadeDirection == "OUT") then
				button.fadeDirection = "IN"
				button.fadeDuration = .25
				button.fadeDelay = 0
				button.timeFading = 0
				if (not button:GetScript("OnUpdate")) then
					button:SetScript("OnUpdate", Button_OnUpdate)
				end
			else
				-- this is a fade-in we wish to keep running.
			end

		-- If it's not fading it's either because it's hidden, at full alpha,
		-- or because sticky bars just got disabled and it's still fully visible.
		else
			-- Inititate a fade-in delay, but only if the frame is hidden.
			if (not button.Frame:IsShown()) then
				button.Frame:SetAlpha(0)
				button.Frame:Show()
				button.fadeDirection = "IN"
				button.fadeDuration = .25
				button.fadeDelay = .5
				button.timeFading = 0
				button.fading = true
				if (not button:GetScript("OnUpdate")) then
					button:SetScript("OnUpdate", Button_OnUpdate)
				end
			else
				-- The frame is shown, just keep showing it and do nothing.
			end
		end

	elseif (button.Frame.isMouseOver) then
		-- This happens when we've quickly left the toggle button,
		-- like when the mouse accidentally passes it on its way somewhere else.
		if (not button.isMouseOver) and (button.fading) and (button.fadeDelay > 0) and (button.Frame:IsShown() and button.Frame.isMouseOver) then
			return Button_Clear(button)
		end

	-- We're not above the toggle or a visible frame,
	-- so we should initiate a fade-out or cancel pending fade-ins.
	else
		-- if the frame is visible, this should be a fade-out.
		if (button.Frame:IsShown()) then
			-- Only initiate the fade delay if the frame previously was fully shown,
			-- do not start a delay if we moved back into a fading frame then out again
			-- before it could reach its full alpha, or the frame will appear to be "stuck"
			-- in a semi-transparent state for a few seconds. Ewwww.
			if (button.fading) then
				-- This was a queued fade-in that now will be cancelled,
				-- because the mouse is not above the toggle button anymore.
				if (button.fadeDirection == "IN") and (button.fadeDelay > 0) then
					return Button_Clear(button)
				else
					-- This is a semi-visible frame,
					-- that needs to get its fade-out initiated or updated.
					button.fadeDirection = "OUT"
					button.fadeDelay = 0
					button.fadeDuration = (.25 - (button.timeFading or 0))
					button.timeFading = button.timeFading or 0
				end
			else
				-- Most likely a fully visible frame we just left.
				-- Now we initiate the delay and a following fade-out.
				button.fadeDirection = "OUT"
				button.fadeDelay = .5
				button.fadeDuration = .25
				button.timeFading = 0
				button.fading = true
			end
			if (not button:GetScript("OnUpdate")) then
				button:SetScript("OnUpdate", Button_OnUpdate)
			end
		end
	end

end

local function ReadXPStatsSample()
	local level, xp, maximum = UnitLevel("player"), UnitXP("player"), UnitXPMax("player")
	if (issecretvalue and (issecretvalue(level) or issecretvalue(xp) or issecretvalue(maximum))) then return end
	if (type(level) == "number" and level > 0 and type(xp) == "number" and xp >= 0
		and type(maximum) == "number" and maximum > 0 and xp <= maximum) then
		return level, xp, maximum
	end
end

local function XPStatsProfile()
	local minimap = ns:GetModule("Minimap", true)
	local profile = minimap and minimap.db and minimap.db.profile
	return profile and profile.showXPStats and profile or nil
end

StatusBars.UpdateXPStats = function(self)
	local profile = XPStatsProfile()
	if (not profile) then
		self.xpStats = nil
		return
	end
	local level, xp, maximum = ReadXPStatsSample()
	if (not level) then return end
	local stats = self.xpStats
	if (not stats or stats.profile ~= profile or level < stats.level or level > stats.level + 1) then
		self.xpStats = { profile = profile, level = level, xp = xp, maximum = maximum, started = GetTime(), gained = 0 }
		return
	end
	local gained = xp - stats.xp
	-- Some level-ups expose the reset XP before the new level. Keep the last valid baseline.
	if (level == stats.level and gained < 0) then return end
	if (level > stats.level) then gained = gained + stats.maximum end
	if (gained > 0) then stats.gained = stats.gained + gained end
	stats.level, stats.xp, stats.maximum = level, xp, maximum
end

-- Events that also feed the session XP rate. AceEvent keeps one handler per event and module,
-- so these stay on UpdateBars, which queues the stats; registering QueueXPStats as well replaced
-- UpdateBars and the ring stopped refreshing on XP gain (5.55.0 to 5.63.0).
local XP_STATS_EVENTS = { PLAYER_ENTERING_WORLD = true, PLAYER_LEVEL_UP = true, PLAYER_XP_UPDATE = true }

StatusBars.QueueXPStats = function(self)
	if (self.xpStatsQueued or not XPStatsProfile()) then return end
	-- XP and level updates can both fire for the same reward. Read the settled values together.
	self.xpStatsQueued = true
	C_Timer.After(0, function()
		self.xpStatsQueued = nil
		if (self:IsEnabled()) then self:UpdateXPStats() end
	end)
end

StatusBars.AddXPStats = function(self, tooltip)
	local stats = self.xpStats
	if (not stats or stats.profile ~= XPStatsProfile()) then return end
	local elapsed = GetTime() - stats.started
	if (elapsed < 60 or stats.gained <= 0) then return end
	local rate = stats.gained / elapsed
	tooltip:AddDoubleLine(L["Session XP per hour"], AbbreviateNumber(math_floor(rate * 3600 + .5)))
	local remaining = stats.maximum - stats.xp
	if (remaining > 0) then
		tooltip:AddDoubleLine(L["Estimated time to next level"], SecondsToTime(remaining / rate, false, false, 2, true))
	end
end

local Button_UpdateTooltip = function(button)
	if (GameTooltip:IsForbidden()) then return end

	local bar = button.Frame.Bar
	if (bar.currentType == "xp") then
		local r, g, b = unpack(Colors.highlight)

		local exhaustionCountdown = GetTimeToWellRested() and (GetTimeToWellRested() / 60)
		local exhaustionStateID, exhaustionStateName, exhaustionStateMultiplier = GetRestState()

		-- Sometimes when hovering over this button upon zoning or reloading,
		-- this return value will be nil and cause a bug.
		if (exhaustionStateMultiplier) then
			local tooltipText = string_format(EXHAUST_TOOLTIP1, exhaustionStateName, exhaustionStateMultiplier * 100)

			if (exhaustionCountdown and GetXPExhaustion() and IsResting()) then
				tooltipText = tooltipText..string_format(EXHAUST_TOOLTIP4, exhaustionCountdown)
			elseif (exhaustionStateID == 4 or exhaustionStateID == 5) then
				tooltipText = tooltipText..EXHAUST_TOOLTIP2
			end

			GameTooltip_SetDefaultAnchor(GameTooltip, button)
			GameTooltip:AddDoubleLine(COMBAT_XP_GAIN, string_format(UNIT_LEVEL_TEMPLATE, UnitLevel("player")), r, g, b, unpack(Colors.gray))
			GameTooltip:AddLine("\n"..tooltipText)
			StatusBars:AddXPStats(GameTooltip)
			GameTooltip:Show()
		end


	elseif (bar.currentType == "reputation") then
		local r, g, b = unpack(bar.standingID and Colors.reaction[bar.standingID] or Colors.reaction[#Colors.reaction])

		GameTooltip_SetDefaultAnchor(GameTooltip, bar)
		GameTooltip:AddDoubleLine(bar.name, bar.standingLabel, r, g, b, unpack(Colors.gray))
		GameTooltip:Show()
	end

end

local Button_OnMouseUp = function(button)
	Button_UpdateFrame(button)
end

local Button_OnEnter = function(button)
	button.UpdateTooltip = Button_UpdateTooltip
	button.isMouseOver = true

	Button_UpdateFrame(button)

	button:UpdateTooltip()
end

local Button_OnLeave = function(button)
	button.isMouseOver = nil

	-- Update this to avoid a flicker or delay
	-- when moving directly from the toggle button to the ringframe.
	button.Frame.isMouseOver = button.Frame:IsMouseOver()

	Button_UpdateFrame(button)

	if (GameTooltip:IsForbidden()) then return end
	if not(button.Frame.isMouseOver and button.Frame:IsShown()) then
		GameTooltip:Hide()
	end
end

local RingFrame_OnEnter = function(frame)
	frame.isMouseOver = frame:IsShown()

	Button_UpdateFrame(frame.Button)

	if (not frame:IsShown()) then
		frame.Button.fading = nil
		frame.Button.fadeDirection = nil
		frame.Button.fadeDuration = 0
		frame.Button.fadeDelay = 0
		frame.Button.timeFading = 0
	end

	-- The above method can actually hide this frame,
	-- trigger the OnLeave handler, and remove UpdateTooltip.
	-- We need to check if it still exists before running it.
	if (frame:IsShown()) and (frame.UpdateTooltip) then
		frame:UpdateTooltip()
	end
end

local RingFrame_OnLeave = function(frame)
	-- Update this to avoid a flicker or delay
	-- when moving directly from the ringframe to the toggle button.
	frame.Button.isMouseOver = frame.Button:IsMouseOver()
	frame.isMouseOver = nil

	Button_UpdateFrame(frame.Button)

	if (GameTooltip:IsForbidden()) then return end
	if (not frame.isMouseOver) then
		GameTooltip:Hide()
	end
end

StatusBars.UpdateScale = function(self, event, ...)
	if (not self.Bar) then return end

	local config = ns.GetConfig("StatusBars")

	self.Button:ClearAllPoints()
	self.Button:SetPoint(get(config.ButtonPosition))
	self.Button:SetSize(get(config.ButtonSize))
	self.Button.Texture:SetSize(get(config.ButtonTextureSize))
	self.Button.Texture:SetPoint(get(config.ButtonTexturePosition))
	self.Frame:SetPoint(get(config.RingFramePosition))
	self.Frame:SetSize(get(config.RingFrameSize))
	self.Frame.Bg:SetPoint(get(config.RingFrameBackdropPosition))
	self.Frame.Bg:SetSize(get(config.RingFrameBackdropSize))
	self.Bar:SetPoint(get(config.RingPosition))
	self.Bar:SetSize(get(config.RingSize))
	self.Bonus:SetPoint(get(config.RingPosition))
	self.Bonus:SetSize(get(config.RingSize))
	self.Bar.Value:SetScale(get(1))
	self.Bar.Description:SetScale(get(1))
	self.Bar.Percent:SetScale(get(1))
end

StatusBars.UpdateBars = function(self, event, ...)
	if (event and XP_STATS_EVENTS[event]) then self:QueueXPStats() end
	if (not self.Bar) then return end

	local bar, bonus = self.Bar, self.Bonus
	local bonusShown = bonus:IsShown()
	local showButton

	local name, standingID, min, max, current, factionID = GetWatchedFactionInfo()

	if (name and not standingID) then
		for i = 1, GetNumFactions() do
			local factionName, _, standingId = GetFactionInfo(i)
			if (factionName == name) then
				standingID = standingId
				break
			end
		end
	end

	if (name and standingID) then

		local forced = bar.currentType ~= "reputation"

		local isMajor = C_Reputation and C_Reputation.IsMajorFaction and C_Reputation.IsMajorFaction(factionID)
		local isParagon = C_Reputation and C_Reputation.IsFactionParagon and C_Reputation.IsFactionParagon(factionID)
		local isFriend
		local level, maxLevel
		local barMax, barValue
		local standingLabel, nextStandingLabel

		local color = standingID and Colors.reaction[standingID] or Colors.reaction[#Colors.reaction]

		if (isParagon) then

			local currentValue, threshold, _, hasRewardPending = C_Reputation.GetFactionParagonInfo(factionID)
			barMax = threshold
			barValue = currentValue % threshold

			color = Colors.reaction[#Colors.reaction]

			level = nil
			maxLevel = nil
			isParagon = true

		elseif (isMajor) then

			local factionData = C_MajorFactions.GetMajorFactionData(factionID)
			local renownLevelsInfo = C_MajorFactions.GetRenownLevels(factionID)
			local isCapped = C_MajorFactions.HasMaximumRenown(factionID)


			level = factionData.renownLevel
			maxLevel = renownLevelsInfo[#renownLevelsInfo].level

			barMax =  factionData.renownLevelThreshold
			barValue = isCapped and factionData.renownLevelThreshold or factionData.renownReputationEarned or 0

			color = Colors.reaction[#Colors.reaction]

			standingLabel = string_format(RENOWN_LEVEL_LABEL, factionData.renownLevel)

			if (level and maxLevel and level < maxLevel) then
				nextStandingLabel = string_format(RENOWN_LEVEL_LABEL, (factionData.renownLevel + 1))
			end

			isMajor = true

		else

			local reputationInfo = C_GossipInfo and C_GossipInfo.GetFriendshipReputation and C_GossipInfo.GetFriendshipReputation(factionID)
			local friendshipID = reputationInfo and reputationInfo.friendshipFactionID
			if (friendshipID and friendshipID > 0) then

				local repRankInfo = C_GossipInfo.GetFriendshipReputationRanks(factionID)

				level = standingID
				maxLevel = repRankInfo.maxLevel

				standingLabel = reputationInfo.reaction

				if (reputationInfo.nextThreshold) then
					min, max, current = reputationInfo.reactionThreshold, reputationInfo.nextThreshold, reputationInfo.standing
				else
					min, max, current = 0, 1, 1
				end

				barMax = max - min
				barValue = current - min
				isFriend = true

			else

				local gender = UnitSex("player")

				standingLabel = GetText("FACTION_STANDING_LABEL"..standingID, gender)
				nextStandingLabel = _G["FACTION_STANDING_LABEL"..(standingID + 1)] and GetText("FACTION_STANDING_LABEL"..standingID + 1, gender)

				level = standingID
				maxLevel = MAX_REPUTATION_REACTION

				barMax = max - min
				barValue = current - min

			end
		end

		bar.isParagon = isParagon
		bar.isMajor = isMajor
		bar.isFriend = isFriend

		if (barMax == 0) then
			bar:SetMinMaxValues(0, 1, forced)
			bar:SetValue(1, forced)
		else
			bar:SetMinMaxValues(0, barMax, forced)
			bar:SetValue(barValue, forced)
		end

		local r, g, b = unpack(color)
		bar:SetStatusBarColor(r, g, b)
		bar.currentType = "reputation"

		bar.name = name
		bar.standingID, bar.standingLabel = standingID, standingLabel


		if (nextStandingLabel) then
			bar.Value:SetFormattedText("%s", AbbreviateNumber(barMax-barValue))
			bar.Description:SetFormattedText(L["to %s"], nextStandingLabel)

		elseif (maxLevel and level and level < maxLevel) then
			bar.Value:SetFormattedText("%s", AbbreviateNumber(barMax-barValue))
			bar.Description:SetText(L["to next level"])
		else
			bar.Value:SetFormattedText("%s", AbbreviateNumber(barValue))
			bar.Description:SetText("")
		end

		bar.Value:SetTextColor(r, g, b)
		bar.Percent:SetTextColor(r, g, b)

		local perc = math_floor(barValue/barMax*100)
		if (perc > 0) then
			bar.Percent:SetFormattedText("%.0f", perc)
		else
			bar.Percent:SetText("*")
		end

		bar:Show()

		showButton = true

		if (bonusShown) then
			bonus:Hide()
			bonus:SetValue(0, true)
			bonus:SetMinMaxValues(0, 1, true)
		end
	else

		if (ns.API.IsPlayerAtEffectiveMaxLevel() or IsXPUserDisabled() or IsExperienceBarRuleActive()) then
			bar.currentType = nil
			bar:Hide()
			bonus:Hide()
			bar.Value:SetText("")
			bar.Description:SetText("")

			bar.Percent:SetText("")
		else

			local forced = bar.currentType ~= "xp"
			local restedLeft = GetXPExhaustion()
			local min = UnitXP("player") or 0
			local max = UnitXPMax("player") or 0
			local r, g, b = unpack(Colors[restedLeft and "rested" or "xp"])

			bar:SetMinMaxValues(0, max, forced)
			bar:SetValue(min, forced)
			bar:SetStatusBarColor(r, g, b)
			bar.currentType = "xp"

			if (restedLeft) then
				bonus:SetMinMaxValues(0, max, not bonusShown)
				bonus:SetValue(math_min(max, min + restedLeft), not bonusShown)
				if (not bonusShown) then
					bonus:Show()
				end
			elseif (bonusShown) then
				bonus:Hide()
				bonus:SetValue(0, true)
				bonus:SetMinMaxValues(0, 1, true)
			end

			bar.Value:SetFormattedText("%s", AbbreviateNumber(max-min))
			bar.Description:SetFormattedText(L["to level %s"], UnitLevel("player") + 1)
			bar.Value:SetTextColor(r, g, b)
			bar.Percent:SetTextColor(r, g, b)

			local perc = math_floor(min/max*100)
			if (perc > 0) then
				bar.Percent:SetFormattedText("%.0f", perc)
			else
				bar.Percent:SetText(XP)
			end

			bar:Show()

			showButton = true
		end
	end

	if (showButton and not self.Button:IsShown()) then
		self.Button:Show()
	elseif (not showButton and self.Button:IsShown()) then
		self.Button:Hide()
	end
end

StatusBars.CreateBars = function(self)
	if (self.Bar) then return end

	local scale = getScale()
	local config = ns.GetConfig("StatusBars")

	local button = CreateFrame("Frame", nil, Minimap)
	button:Hide()
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel(60)
	button:SetPoint(get(config.ButtonPosition))
	button:SetSize(get(config.ButtonSize))
	button:EnableMouse(true)
	button:SetScript("OnEnter", Button_OnEnter)
	button:SetScript("OnLeave", Button_OnLeave)
	button:SetScript("OnMouseUp", Button_OnMouseUp)

	local texture = button:CreateTexture(nil, "BACKGROUND", nil, 1)
	texture:SetSize(get(config.ButtonTextureSize))
	texture:SetPoint(get(config.ButtonTexturePosition))
	texture:SetTexture(config.ButtonTexturePath)
	texture:SetVertexColor(unpack(config.ButtonTextureColor))

	button.Texture = texture

	local frame = CreateFrame("Frame", nil, button)
	frame:Hide()
	frame:SetFrameLevel(button:GetFrameLevel() - 10)
	frame:SetPoint(get(config.RingFramePosition))
	frame:SetSize(get(config.RingFrameSize))
	frame:EnableMouse(true)
	frame:SetScript("OnEnter", RingFrame_OnEnter)
	frame:SetScript("OnLeave", RingFrame_OnLeave)

	frame.Button = button
	button.Frame = frame

	local backdrop = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
	backdrop:SetPoint(get(config.RingFrameBackdropPosition))
	backdrop:SetSize(get(config.RingFrameBackdropSize))
	backdrop:SetTexture(config.RingFrameBackdropTexture)
	backdrop:SetVertexColor(unpack(config.RingFrameBackdropColor))

	frame.Bg = backdrop

	local ring = LibSpinBar:CreateSpinBar(ns.Prefix.."StatusTrackingBar", frame)
	ring:SetFrameLevel(frame:GetFrameLevel() + 5)
	ring:SetPoint(get(config.RingPosition))
	ring:SetSize(get(config.RingSize))
	ring:SetSparkOffset(config.RingSparkOffset) -- offset from the edge of the bar (in degrees)
	ring:SetSparkInset(config.RingSparkInset) -- inset from the outer edge of the bar
	ring:SetSparkSize(unpack(config.RingSparkSize))
	ring:SetSparkFlash(unpack(config.RingSparkFlash))
	ring:SetSparkBlendMode("ADD")
	ring:SetClockwise(true)
	ring:SetDegreeOffset(config.RingDegreeOffset)
	ring:SetDegreeSpan(config.RingDegreeSpan)
	ring:SetStatusBarTexture(config.RingTexture)

	frame.Bar = ring

	local bonus = LibSpinBar:CreateSpinBar(ns.Prefix.."StatusTrackingBarBonusBar", frame)
	bonus:Hide() -- for some reason this is required. will look into it later.
	bonus:SetFrameLevel(frame:GetFrameLevel() + 2)
	bonus:SetPoint(get(config.RingPosition))
	bonus:SetSize(get(config.RingSize))
	bonus:SetSparkOffset(config.RingSparkOffset)
	bonus:SetSparkInset(config.RingSparkInset)
	bonus:SetSparkSize(unpack(config.RingSparkSize))
	bonus:SetSparkFlash(unpack(config.RingSparkFlash))
	bonus:SetSparkBlendMode("ADD")
	bonus:SetClockwise(true)
	bonus:SetDegreeOffset(config.RingDegreeOffset)
	bonus:SetDegreeSpan(config.RingDegreeSpan)
	bonus:SetStatusBarTexture(config.RingTexture)
	bonus:SetStatusBarColor(unpack(Colors.restedBonus))

	ring.Bonus = bonus

	-- Ring Value Text
	local value = ring:CreateFontString(nil, "OVERLAY", nil, 1)
	value:SetScale(1/scale)
	value:SetPoint(unpack(config.RingValuePosition))
	value:SetJustifyH(config.RingValueJustifyH)
	value:SetJustifyV(config.RingValueJustifyV)
	value:SetFontObject(config.RingValueFont)
	value.showDeficit = true

	ring.Value = value

	-- Ring Description Text
	local description = ring:CreateFontString(nil, "OVERLAY", nil, 1)
	description:SetScale(1/scale)
	description:SetPoint(unpack(config.RingValueDescriptionPosition))
	description:SetWidth(config.RingValueDescriptionWidth)
	description:SetTextColor(unpack(config.RingValueDescriptionColor))
	description:SetJustifyH(config.RingValueDescriptionJustifyH)
	description:SetJustifyV(config.RingValueDescriptionJustifyV)
	description:SetFontObject(config.RingValueDescriptionFont)
	description:SetIndentedWordWrap(false)
	description:SetWordWrap(true)
	description:SetNonSpaceWrap(false)

	ring.Description = description

	-- Button Percentage Text
	local perc = button:CreateFontString(nil, "OVERLAY", nil, 1)
	perc:SetScale(1/scale)
	perc:SetJustifyH(config.RingPercentJustifyH)
	perc:SetJustifyV(config.RingPercentJustifyV)
	perc:SetFontObject(config.RingPercentFont)
	perc:SetPoint(unpack(config.RingPercentPosition))

	ring.Percent = perc

	self.Button = button
	self.Frame = frame
	self.Bar = ring
	self.Bonus = bonus

	ns:Fire("StatusTrackingBar_Created", self.Bar:GetName())

end

StatusBars.OnEnable = function(self)
	local MinimapMod = ns:GetModule("Minimap", true)
	if (not MinimapMod or not MinimapMod:IsEnabled()) then return self:Disable() end

	self:CreateBars()
	self:UpdateBars()
	self.xpStats = nil
	self:UpdateXPStats()

	self:RegisterEvent("PLAYER_ENTERING_WORLD", "UpdateBars")
	self:RegisterEvent("PLAYER_LOGIN", "UpdateBars")
	self:RegisterEvent("PLAYER_ALIVE", "UpdateBars")
	self:RegisterEvent("PLAYER_LEVEL_UP", "UpdateBars")
	self:RegisterEvent("PLAYER_XP_UPDATE", "UpdateBars")
	self:RegisterEvent("PLAYER_FLAGS_CHANGED", "UpdateBars")
	self:RegisterEvent("DISABLE_XP_GAIN", "UpdateBars")
	self:RegisterEvent("ENABLE_XP_GAIN", "UpdateBars")
	self:RegisterEvent("PLAYER_UPDATE_RESTING", "UpdateBars")
	self:RegisterEvent("UPDATE_EXHAUSTION", "UpdateBars")
	self:RegisterEvent("UPDATE_FACTION", "UpdateBars")

	local isEventAvailable = ns.API.IsEventAvailable
	if (isEventAvailable) then
		for _, event in ipairs(AVAILABLE_ONLY_EVENTS) do
			if (isEventAvailable(event)) then
				self:RegisterEvent(event, "UpdateBars")
			end
		end
	end

	--self:SecureHook(Minimap, "SetScale", "UpdateScale")
end

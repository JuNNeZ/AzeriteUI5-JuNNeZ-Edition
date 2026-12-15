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
local oUF = ns.oUF

local PetFrameMod = ns:NewModule("PetFrame", ns.UnitFrameModule, "LibMoreEvents-1.0")

-- Lua API
local unpack = unpack
local string_gsub = string.gsub


local defaults = { profile = ns:Merge({
	showPetExperience = true, -- Forever hunters: a thin XP bar under the pet's health
	showPetPower = true -- the pet's mana, focus or energy as a thin bar under its health
}, ns.MovableModulePrototype.defaults) }

-- Generate module defaults on the fly
-- to recalculate default values relying on
-- changing factors like user interface scale.
PetFrameMod.GenerateDefaults = function(self)
	defaults.profile.savedPosition = {
		scale = ns.API.GetEffectiveScale(),
		[1] = "BOTTOMLEFT",
		[2] = 362 * ns.API.GetEffectiveScale(),
		[3] = 102 * ns.API.GetEffectiveScale()
	}
	return defaults
end

-- Utility Functions
--------------------------------------------
-- Simplify the tagging process a little.
local prefix = function(msg)
	return string_gsub(msg, "*", ns.Prefix)
end

-- Element Callbacks
--------------------------------------------
-- Forceupdate health prediction on health updates,
-- to assure our smoothed elements are properly aligned.
local Health_PostUpdate = function(element, unit, cur, max)
	local predict = element.__owner.HealthPrediction
	if (predict) then
		predict:ForceUpdate()
	end
end

-- Update the health preview color on health color updates.
local Health_PostUpdateColor = function(element, unit, r, g, b)
	local preview = element.Preview
	if (preview and g) then
		preview:SetStatusBarColor(r * .7, g * .7, b * .7)
	end
end

-- Align our custom health prediction texture
-- based on the plugin's provided values.
local HealPredict_PostUpdate = function(element, unit, myIncomingHeal, otherIncomingHeal, absorb, healAbsorb, hasOverAbsorb, hasOverHealAbsorb, curHealth, maxHealth)
	if (myIncomingHeal == nil and element and element.values and element.values.GetIncomingHeals) then
		local _, playerHeal, otherHeal = element.values:GetIncomingHeals()
		local healAbsorbAmount = 0
		if (element.values.GetHealAbsorbs) then
			healAbsorbAmount = select(1, element.values:GetHealAbsorbs()) or 0
		end
		myIncomingHeal = playerHeal
		otherIncomingHeal = otherHeal
		healAbsorb = healAbsorbAmount
		curHealth = UnitHealth(unit)
		maxHealth = UnitHealthMax(unit)
	end
	myIncomingHeal = tonumber(myIncomingHeal) or 0
	otherIncomingHeal = tonumber(otherIncomingHeal) or 0
	healAbsorb = tonumber(healAbsorb) or 0
	curHealth = tonumber(curHealth) or 0
	maxHealth = tonumber(maxHealth) or 1	if (ns.API.ShouldSkipPrediction(element, myIncomingHeal, otherIncomingHeal, absorb, healAbsorb, hasOverAbsorb, hasOverHealAbsorb, curHealth, maxHealth)) then
		return
	end

	local safeCur, safeMax = ns.API.GetSafeHealthForPrediction(element, curHealth, maxHealth)
	if (not safeCur or not safeMax) then
		ns.API.HidePrediction(element)
		return
	end
	curHealth, maxHealth = safeCur, safeMax

	local allIncomingHeal = myIncomingHeal + otherIncomingHeal
	local allNegativeHeals = healAbsorb
	local showPrediction, change

	if ((allIncomingHeal > 0) or (allNegativeHeals > 0)) and (maxHealth > 0) then
		local startPoint = curHealth/maxHealth

		-- Dev switch to test absorbs with normal healing
		--allIncomingHeal, allNegativeHeals = allNegativeHeals, allIncomingHeal

		-- Hide predictions if the change is very small, or if the unit is at max health.
		change = (allIncomingHeal - allNegativeHeals)/maxHealth
		if ((curHealth < maxHealth) and (change > (element.health.predictThreshold or .05))) then
			local endPoint = startPoint + change

			-- Crop heal prediction overflows
			if (endPoint > 1) then
				endPoint = 1
				change = endPoint - startPoint
			end

			-- Crop heal absorb overflows
			if (endPoint < 0) then
				endPoint = 0
				change = -startPoint
			end

			-- This shouldn't happen, but let's do it anyway.
			if (startPoint ~= endPoint) then
				showPrediction = true
			end
		end
	end

	if (showPrediction) then

		local preview = element.preview
		local growth = preview:GetGrowth()
		local _,max = preview:GetMinMaxValues()
		local value = preview:GetValue() / max
		local previewTexture = preview:GetStatusBarTexture()
		local previewWidth, previewHeight = preview:GetSize()
		local left, right, top, bottom = preview:GetTexCoord()
		local isFlipped = preview:IsFlippedHorizontally()

		if (growth == "RIGHT") then

			local texValue, texChange = value, change
			local rangeH

			rangeH = right - left
			texChange = change*value
			texValue = left + value*rangeH

			if (change > 0) then
				element:ClearAllPoints()
				element:SetPoint("BOTTOMLEFT", previewTexture, "BOTTOMRIGHT", 0, 0)
				element:SetSize(change*previewWidth, previewHeight)
				if (isFlipped) then
					element:SetTexCoord(texValue + texChange, texValue, top, bottom)
				else
					element:SetTexCoord(texValue, texValue + texChange, top, bottom)
				end
				element:SetVertexColor(0, .7, 0, .25)
				element:Show()

			elseif (change < 0) then
				element:ClearAllPoints()
				element:SetPoint("BOTTOMRIGHT", previewTexture, "BOTTOMRIGHT", 0, 0)
				element:SetSize((-change)*previewWidth, previewHeight)
				if (isFlipped) then
					element:SetTexCoord(texValue, texValue + texChange, top, bottom)
				else
					element:SetTexCoord(texValue + texChange, texValue, top, bottom)
				end
				element:SetVertexColor(.5, 0, 0, .75)
				element:Show()

			else
				element:Hide()
			end

		elseif (growth == "LEFT") then
			local texValue, texChange = value, change
			local rangeH

			rangeH = right - left
			texChange = change*value
			texValue = left + value*rangeH

			if (change > 0) then
				element:ClearAllPoints()
				element:SetPoint("BOTTOMRIGHT", previewTexture, "BOTTOMLEFT", 0, 0)
				element:SetSize(change*previewWidth, previewHeight)
				if (isFlipped) then
					element:SetTexCoord(texValue, texValue + texChange, top, bottom)
				else
					element:SetTexCoord(texValue + texChange, texValue, top, bottom)
				end
				element:SetVertexColor(0, .7, 0, .25)
				element:Show()

			elseif (change < 0) then
				element:ClearAllPoints()
				element:SetPoint("BOTTOMLEFT", previewTexture, "BOTTOMLEFT", 0, 0)
				element:SetSize((-change)*previewWidth, previewHeight)
				if (isFlipped) then
					element:SetTexCoord(texValue + texChange, texValue, top, bottom)
				else
					element:SetTexCoord(texValue, texValue + texChange, top, bottom)
				end
				element:SetVertexColor(.5, 0, 0, .75)
				element:Show()

			else
				element:Hide()
			end
		end
	else
		element:Hide()
	end

	if (element.absorbBar) then
		if (hasOverAbsorb and curHealth >= maxHealth) then
			absorb = UnitGetTotalAbsorbs(unit)
			if (absorb > maxHealth * .3) then
				absorb = maxHealth * .3
			end
			element.absorbBar:SetValue(absorb)
		end
	end

end

-- Update targeting highlight outline
local TargetHighlight_Update = function(self, event, unit, ...)
	if (unit and unit ~= self.unit) then return end

	local element = self.TargetHighlight
	unit = unit or self.unit

	if (ns.API.SafeUnitIsUnit(unit, "focus")) then
		element:SetVertexColor(unpack(element.colorFocus))
		element:Show()
	elseif (ns.API.SafeUnitIsUnit(unit, "target")) then
		element:SetVertexColor(unpack(element.colorTarget))
		element:Show()
	else
		element:Hide()
	end

end

-- Frame Script Handlers
--------------------------------------------
local happinessColors = { { 1, .15, .12 }, { 1, .85, .1 }, { .25, 1, .15 } }
local PetHappiness_UpdateBadge = function(indicator)
	local badge = indicator.HappinessBadge
	local data = indicator.tooltipData
	local happiness = data and data.happiness
	local color
	if (not (issecretvalue and issecretvalue(happiness)) and type(happiness) == "number" and indicator:IsShown()) then
		color = happinessColors[happiness]
	end
	badge:SetVertexColor(unpack(color or { .6, .6, .6 }))
end

-- Hunter pet experience (Forever). Blizzard shows it only in Character -> Pet and the
-- stable (Camelot PaperDollFrame_SetPetLevel); this puts it under the pet's health.
-- Shown while the pet can still level, the same rule as Blizzard's (XP needed > 0).
local PetExperience_Update = function(self)
	local bar = self.PetExperience
	if (not bar) then return end
	local profile = PetFrameMod.db and PetFrameMod.db.profile
	local hasUI, isHunterPet
	if (HasPetUI) then
		hasUI, isHunterPet = HasPetUI()
	end
	if ((profile and profile.showPetExperience == false) or not hasUI or not isHunterPet or not GetPetExperience) then
		bar:Hide()
		return
	end
	local cur, max = GetPetExperience()
	if (issecretvalue and (issecretvalue(cur) or issecretvalue(max))) then
		-- Never compared: the bar takes them as they are.
		bar:SetMinMaxValues(0, max)
		bar:SetValue(cur)
		bar:Show()
		return
	end
	if (type(cur) ~= "number" or type(max) ~= "number" or max <= 0) then
		bar:Hide()
		return
	end
	bar:SetMinMaxValues(0, max)
	bar:SetValue(cur < max and cur or max)
	bar:Show()
end

-- The pet's power bar is on or off as one switch (oUF element + the bar). The Forever XP
-- bar sits directly under the health bar without it, and under the power bar with it.
-- layoutOnly: during the style, before oUF has enabled the elements; only place the XP bar.
-- PetFrameMod.Update (from the module's enable and every settings change) switches the element.
local PetPower_Apply = function(self, layoutOnly)
	local power = self.Power
	if (not power) then return end
	local profile = PetFrameMod.db and PetFrameMod.db.profile
	local enabled = not (profile and profile.showPetPower == false)
	if (layoutOnly) then
		power:SetShown(enabled)
	elseif (enabled) then
		if (not self:IsElementEnabled("Power")) then
			self:EnableElement("Power")
		end
		power:Show()
		if (power.ForceUpdate) then
			power:ForceUpdate()
		end
	else
		if (self:IsElementEnabled("Power")) then
			self:DisableElement("Power")
		end
		power:Hide()
	end
	local experience = self.PetExperience
	if (experience) then
		local db = ns.GetConfig("PetFrame")
		experience:ClearAllPoints()
		if (enabled) then
			experience:SetPoint("TOP", power, "BOTTOM", 0, -(db.PetPowerGap or 2))
		else
			experience:SetPoint("TOP", self.Health, "BOTTOM", unpack(db.PetExperienceOffset or { 0, -9 }))
		end
	end
end

local UnitFrame_PostUpdate = function(self, event)
	TargetHighlight_Update(self, event)
	PetExperience_Update(self)
	if (self.PetHappiness) then
		self.PetHappiness:UpdateHappiness()
	end
end

local UnitFrame_OnEvent = function(self, event, unit, ...)
	if (event == "PLAYER_ENTERING_WORLD") then
		UnitFrame_PostUpdate(self, event)

	elseif (event == "PLAYER_TARGET_CHANGED") then
		TargetHighlight_Update(self, event)

	elseif (event == "PLAYER_FOCUS_CHANGED") then
		TargetHighlight_Update(self, event)

	elseif (event == "UNIT_PET_EXPERIENCE" or event == "UNIT_PET") then
		PetExperience_Update(self)
	end
end

local style = function(self, unit)

	local db = ns.GetConfig("PetFrame")

	self:SetSize(unpack(db.Size))
	self:SetHitRectInsets(unpack(db.HitRectInsets))
	self:SetFrameLevel(self:GetFrameLevel() + 10)

	-- Overlay for icons and text
	--------------------------------------------
	local overlay = CreateFrame("Frame", nil, self)
	overlay:SetFrameLevel(self:GetFrameLevel() + 7)
	overlay:SetAllPoints()

	self.Overlay = overlay

	-- Health
	--------------------------------------------
	local health = self:CreateBar()
	health:DisableSmoothing(false) -- Eases while /az -> Unit Frames -> Smooth health and power is on (UnitFrame.lua).
	health:SetFrameLevel(health:GetFrameLevel() + 2)
	health:SetPoint(unpack(db.HealthBarPosition))
	health:SetSize(unpack(db.HealthBarSize))
	health:SetStatusBarTexture(db.HealthBarTexture)
	health:SetOrientation(db.HealthBarOrientation)
	health:SetSparkMap(db.HealthBarSparkMap)
	health.predictThreshold = .01
	health.colorHealth = true
	--health.colorClass = true
	--health.colorClassPet = true
	--health.colorHappiness = true
	--health.colorReaction = true

	self.Health = health
	self.Health.Override = ns.API.UpdateHealth
	self.Health.PostUpdate = Health_PostUpdate
	self.Health.PostUpdateColor = Health_PostUpdateColor

	-- Dark fill behind the bar so lost health is not see-through.
	local healthFill = health:CreateTexture(nil, "BACKGROUND", nil, -2)
	healthFill:SetAllPoints(health)
	healthFill:SetTexture(db.HealthBarTexture)
	healthFill:SetVertexColor(unpack(db.HealthBackgroundColor or { 0, 0, 0, .75 }))

	self.Health.Background = healthFill

	local healthBackdrop = health:CreateTexture(nil, "BACKGROUND", nil, -1)
	healthBackdrop:SetPoint(unpack(db.HealthBackdropPosition))
	healthBackdrop:SetSize(unpack(db.HealthBackdropSize))
	healthBackdrop:SetTexture(db.HealthBackdropTexture)
	healthBackdrop:SetVertexColor(unpack(db.HealthBackdropColor))

	self.Health.Backdrop = healthBackdrop

	local healthPreview = self:CreateBar(nil, health)
	healthPreview:SetAllPoints(health)
	healthPreview:SetFrameLevel(health:GetFrameLevel() - 1)
	healthPreview:SetStatusBarTexture(db.HealthBarTexture)
	healthPreview:SetOrientation(db.HealthBarOrientation)
	healthPreview:SetSparkTexture("")
		healthPreview:SetAlpha(0)
		healthPreview:Hide()
	healthPreview:DisableSmoothing(true)

	self.Health.Preview = healthPreview

	-- Health Prediction
	--------------------------------------------
	local healPredictFrame = CreateFrame("Frame", nil, health)
	healPredictFrame:SetFrameLevel(health:GetFrameLevel() + 2)

	local healPredict = healPredictFrame:CreateTexture(nil, "OVERLAY", nil, 1)
	healPredict:SetTexture(db.HealthBarTexture)
	healPredict.health = health
	healPredict.preview = healthPreview
	healPredict.maxOverflow = 1

	self.HealthPrediction = healPredict
	-- self.HealthPrediction.PostUpdate = HealPredict_PostUpdate -- Superseded in 5.7.0: Components/UnitFrames/HealthPrediction.lua draws prediction through the element's Override.
	self.HealthPrediction:SetAlpha(0)
	self.HealthPrediction:Hide()

	-- Cast Overlay
	--------------------------------------------
	local castbar = self:CreateBar()
	castbar:SetAllPoints(health)
	castbar:SetFrameLevel(self:GetFrameLevel() + 5)
	castbar:SetSparkMap(db.HealthBarSparkMap)
	castbar:SetStatusBarTexture(db.HealthBarTexture)
	ns.UnitFrame.ApplyCastOverlayColor(castbar, db.HealthCastOverlayColor) -- /az -> Unit Frames -> castbar overlay color
	castbar:DisableSmoothing(false, "castbars") -- Pushback eases while /az -> Unit Frames -> Smooth castbar pushback is on.

	self.Castbar = castbar
	ns.API.CreateCastBarSpark(castbar) -- rides the fill edge for every cast (Functions.lua)

	-- Health Value
	--------------------------------------------
	local healthValue = health:CreateFontString(nil, "OVERLAY", nil, 1)
	healthValue:SetPoint(unpack(db.HealthValuePosition))
	healthValue:SetFontObject(db.HealthValueFont)
	healthValue:SetTextColor(unpack(db.HealthValueColor))
	healthValue:SetJustifyH(db.HealthValueJustifyH)
	healthValue:SetJustifyV(db.HealthValueJustifyV)

	self:Tag(healthValue, prefix("[*:Health(true)]"))

	self.Health.Value = healthValue

	-- Health Percentage
	--------------------------------------------
	local healthPerc = healthValue:GetParent():CreateFontString(nil, "OVERLAY", nil, 1)
	if (db.HealthPercentagePosition) then
		healthPerc:SetPoint(unpack(db.HealthPercentagePosition))
	else
		healthPerc:SetPoint("LEFT", healthValue, "RIGHT", 18, 0)
	end
	healthPerc:SetFontObject(db.HealthPercentageFont or db.HealthValueFont)
	local healthPercColor = db.HealthPercentageColor or db.HealthValueColor or { 1, 1, 1, 1 }
	healthPerc:SetTextColor(healthPercColor[1], healthPercColor[2], healthPercColor[3], healthPercColor[4] or 1)
	healthPerc:SetJustifyH(db.HealthPercentageJustifyH or "LEFT")
	healthPerc:SetJustifyV(db.HealthPercentageJustifyV or "MIDDLE")
	self:Tag(healthPerc, prefix("[*:HealthPercent]"))
	healthPerc:Hide()  -- Hidden by default

	self.Health.Percent = healthPerc



	-- Absorb Bar
	--------------------------------------------
	if (ns.IsRetail) then
		local absorb = self:CreateBar()
		absorb:SetAllPoints(health)
		absorb:SetFrameLevel(health:GetFrameLevel() + 3)
		absorb:SetStatusBarTexture(db.HealthBarTexture)
		absorb:SetStatusBarColor(unpack(db.HealthAbsorbColor))
		absorb:SetSparkMap(db.HealthBarSparkMap)
		absorb:SetAlpha(0)
		absorb:Hide()

		local orientation
		if (db.HealthBarOrientation == "UP") then
			orientation = "DOWN"
		elseif (db.HealthBarOrientation == "DOWN") then
			orientation = "UP"
		elseif (db.HealthBarOrientation == "LEFT") then
			orientation = "RIGHT"
		else
			orientation = "LEFT"
		end
		absorb:SetOrientation(orientation)

		-- self.HealthPrediction.absorbBar = absorb -- Superseded in 5.7.0 by Components/UnitFrames/HealthPrediction.lua.
	end

	-- Power
	--------------------------------------------
	-- The pet's own resource (imp mana, hunter focus, ghoul energy): a thin bar in the
	-- pet's casing under the health bar, like the Forever XP bar. Values go to the bar
	-- through ns.API.UpdatePower, which never does arithmetic on secret power.
	local power = self:CreateBar()
	power:DisableSmoothing(false) -- Eases while /az -> Unit Frames -> Smooth health and power is on (UnitFrame.lua).
	power:SetFrameLevel(health:GetFrameLevel())
	power:SetPoint("TOP", health, "BOTTOM", unpack(db.PetPowerOffset or { 0, -9 }))
	power:SetSize(unpack(db.PetPowerSize or { 112, 3 }))
	power:SetStatusBarTexture(db.HealthBarTexture)
	power:SetOrientation(db.HealthBarOrientation)
	power:SetSparkTexture("")
	power.frequentUpdates = true
	power.colorPower = true

	local powerBackground = power:CreateTexture(nil, "BACKGROUND", nil, -1)
	powerBackground:SetPoint("TOPLEFT", -1, 1)
	powerBackground:SetPoint("BOTTOMRIGHT", 1, -1)
	powerBackground:SetColorTexture(0, 0, 0, .75)

	self.Power = power
	self.Power.Override = ns.API.UpdatePower
	self.Power.Background = powerBackground

	-- Target Highlight
	--------------------------------------------
	local targetHighlight = overlay:CreateTexture(nil, "BACKGROUND", nil, -2)
	targetHighlight:SetPoint(unpack(db.TargetHighlightPosition))
	targetHighlight:SetSize(unpack(db.TargetHighlightSize))
	targetHighlight:SetTexture(db.TargetHighlightTexture)
	targetHighlight.colorTarget = db.TargetHighlightTargetColor
	targetHighlight.colorFocus = db.TargetHighlightFocusColor

	self.TargetHighlight = targetHighlight

	-- Hunter pet happiness (Forever)
	--------------------------------------------
	-- Blizzard's own indicator (Blizzard_FrameXML/PetHappiness.xml), the one its
	-- PetFrame and pet paper doll use: icon, UNIT_HAPPINESS/UNIT_PET updates and the
	-- diet/damage/loyalty tooltip. It hides itself for anything but a hunter pet.
	-- Retail pets have no happiness, so this stays Forever only.
	if (ns.IsForever and ns.PlayerClass == "HUNTER" and PetHappinessIndicatorMixin) then
		local ok, happiness = pcall(CreateFrame, "Frame", nil, overlay, "PetFrameHappinessTemplate")
		if (ok and happiness) then
			happiness:SetSize(unpack(db.HappinessSize or { 20, 19 }))
			happiness:ClearAllPoints()
			if (db.HappinessPosition) then
				happiness:SetPoint(unpack(db.HappinessPosition))
			else
				happiness:SetPoint("RIGHT", health, "LEFT", -4, 0)
			end
			happiness:UpdateHappiness()
			self.PetHappiness = happiness
		end
	end

	-- Hunter pet experience (Forever)
	--------------------------------------------
	if (ns.IsForever and ns.PlayerClass == "HUNTER") then
		local experience = CreateFrame("StatusBar", nil, self)
		experience:SetFrameLevel(health:GetFrameLevel())
		experience:SetPoint("TOP", health, "BOTTOM", unpack(db.PetExperienceOffset or { 0, -9 }))
		experience:SetSize(unpack(db.PetExperienceSize or { 112, 3 }))
		experience:SetStatusBarTexture(db.HealthBarTexture)
		experience:SetStatusBarColor(unpack(ns.Colors.xp))
		experience:SetMinMaxValues(0, 1)
		experience:SetValue(0)
		experience:Hide()

		local experienceBackground = experience:CreateTexture(nil, "BACKGROUND", nil, -1)
		experienceBackground:SetPoint("TOPLEFT", -1, 1)
		experienceBackground:SetPoint("BOTTOMRIGHT", 1, -1)
		experienceBackground:SetColorTexture(0, 0, 0, .75)

		self.PetExperience = experience
	end
	PetPower_Apply(self, true)

	-- The theme in use, if it dresses the pet frame (Hunter's casing, Mage's seal).
	if (ns.ThemeEngine) then ns.ThemeEngine:StylePet(self) end

	-- Themes with a separate badge texture opt into the same happiness and
	-- hover behavior. Keep Blizzard's template events, visibility and tooltip;
	-- hide only its smiley texture, not the mouse-enabled indicator frame.
	if (self.PetHappiness and self.PetHappinessBadge) then
		local happiness = self.PetHappiness
		happiness.HappinessBadge = self.PetHappinessBadge
		self.PetHappinessBadge:SetDesaturated(true)
		happiness.Texture:SetAlpha(0)
		happiness:ClearAllPoints()
		happiness:SetAllPoints(self.PetHappinessBadge)
		happiness:SetFrameLevel(overlay:GetFrameLevel() + 1)
		hooksecurefunc(happiness, "UpdateHappiness", PetHappiness_UpdateBadge)
		PetHappiness_UpdateBadge(happiness)
	end

	-- Textures need an update when frame is displayed.
	self.PostUpdate = UnitFrame_PostUpdate

	-- Register events to handle additional texture updates.
	self:RegisterEvent("PLAYER_ENTERING_WORLD", UnitFrame_OnEvent, true)
	self:RegisterEvent("PLAYER_TARGET_CHANGED", UnitFrame_OnEvent, true)
	self:RegisterEvent("PLAYER_FOCUS_CHANGED", UnitFrame_OnEvent, true)
	if (self.PetExperience) then
		self:RegisterEvent("UNIT_PET_EXPERIENCE", UnitFrame_OnEvent, true)
		self:RegisterEvent("UNIT_PET", UnitFrame_OnEvent, true)
	end

end

-- Settings refresh (UnitFrameModule.UpdateSettings calls this while enabled).
PetFrameMod.Update = function(self)
	if (self.frame) then
		PetPower_Apply(self.frame)
		PetExperience_Update(self.frame)
	end
end

PetFrameMod.CreateUnitFrames = function(self)
	-- The WoW11 start-up builds the frame and then calls Enable, whose OnEnable
	-- builds it again: spawn once, or a second, unanchored copy keeps handling events.
	if (self.frame) then return end

	local unit, name = "pet", "Pet"

	oUF:RegisterStyle(ns.Prefix..name, style)
	oUF:SetActiveStyle(ns.Prefix..name)

	self.frame = ns.UnitFrame.Spawn(unit, ns.Prefix.."UnitFrame"..name)

	-- Vehicle switching is currently broken in Wrath.
	--if (ns.IsCata) then

		local enabled = true

		self.frame.Enable = function(self)
			enabled = true
			RegisterAttributeDriver(self, "unit", "[vehicleui]player; pet")
			RegisterAttributeDriver(self, "state-visibility", "[@pet,exists]show;hide")
			--self:Show()
		end

		self.frame.Disable = function(self)
			enabled = false
			UnregisterAttributeDriver(self, "unit")
			UnregisterAttributeDriver(self, "state-visibility")
			self:Hide()
		end

		self.frame.IsEnabled = function(self)
			return enabled
		end

		UnregisterUnitWatch(self.frame)
		self.frame:SetAttribute("toggleForVehicle", false)

		--if (self.db.profile.enabled) then
		--	self.frame:Enable()
		--else
		--	self.frame:Disable()
		--end

	--end

end

PetFrameMod.OnEnable = function(self)

	self:CreateUnitFrames()
	self:CreateAnchor(PET)

	ns.MovableModulePrototype.OnEnable(self)
end

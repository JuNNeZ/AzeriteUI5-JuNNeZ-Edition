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

local TargetFrameMod = ns:NewModule("TargetFrame", ns.UnitFrameModule, "LibMoreEvents-1.0")

local API = ns.API

-- Lua API
local AbbreviateNumbers = AbbreviateNumbers
local BreakUpLargeNumbers = BreakUpLargeNumbers
local next = next
local string_match = string.match
local string_gsub = string.gsub
local type = type
local unpack = unpack
local math_floor = math.floor
local math_max = math.max
local tonumber = tonumber
local CreateFrame = _G.CreateFrame
local Mixin = _G.Mixin
local Enum = _G.Enum
local IsUnitModelReadyForUI = _G.IsUnitModelReadyForUI
local SetPortraitTexture = _G.SetPortraitTexture
local UnitGUID = _G.UnitGUID
local UnitCanAttack = _G.UnitCanAttack

-- Addon API
local Colors = ns.Colors

-- Constants
local playerLevel = UnitLevel("player")

local defaults = { profile = ns:Merge({
	executeMarker = false,
	showAuras = true,
	showCastbar = true,
	showName = true,
	showRaidTargetIcons = true,
	showHealthPercent = true,
	-- Your threat on the target as a share of the tank's, beside the name, in a group and in combat
	-- (ThreatPercent_Update; since 2026-11-07).
	showThreatPercent = true,
	showPowerValue = true,
	PowerValueFormat = "short",
	aurasBelowFrame = false,
	useStandardBossTexture = false,
	useStandardCritterTexture = false,
	showExtendedClassification = false,
	AurasMaxCols = 0,
	-- Which debuffs the target shows: ALL (everyone's), SMART (yours, flagged, NPC-cast,
	-- kinds you can apply, crowd control) or MINE. PlayerAuraContainers HARMFUL_SMART_GROUPS.
	debuffFilter = "ALL",
	AuraSize = 36,
	AurasSpacingX = 4,
	AurasSpacingY = 4,
	AurasGrowthX = "LEFT",
	AurasGrowthY = "DOWN",
	AurasInitialAnchor = "TOPRIGHT",
	healthLabCastUseHealthFillRules = true,
	healthBarOffsetX = 0,
	healthBarOffsetY = 0,
	healthBarScaleX = 100,
	healthBarScaleY = 100,
	bossHealthBarOffsetX = 0,
	bossHealthBarOffsetY = 0,
	bossHealthBarScaleX = 100,
	bossHealthBarScaleY = 100,
	critterHealthBarOffsetX = 0,
	critterHealthBarOffsetY = 0,
	critterHealthBarScaleX = 100,
	critterHealthBarScaleY = 100,
	castBarOffsetX = 0,
	castBarOffsetY = 0,
	castBarScaleX = 100,
	castBarScaleY = 100,
	castBarFollowHealth = false,
	colorCastBarByInterruptState = true,
	-- Who the target's cast is aimed at, under the castbar (CastTarget_Apply).
	showCastTarget = true,
	-- Forces the mirrored capped-tier art onto the castbar for any target that is
	-- not the player.
	--
	-- Default is now off, and the reason is the render change below. The castbar
	-- draws its fill exactly the way the health bar underneath it does: the same
	-- `SetTexCoord(percent, 0, 0, 1)` convention on an addon-owned texture. The
	-- health bar uses db.HealthBarTexture unmirrored, so the castbar has to as
	-- well or the two are flipped relative to each other on the same rectangle.
	-- The pre-mirrored asset was compensating for the old path, where the addon
	-- did not control the texcoords at all.
	-- `/azdebugtarget mirror` restores it if that reads better in practice.
	castBarMirrorTexture = false,
	-- Which texture is the castbar's visible art on the timer-driven path.
	--
	--   "overlay" - the addon's own FakeFill texture, anchored to the statusbar
	--               texture and cropped by texcoord. The statusbar texture is kept
	--               at alpha 0 as a pure geometry driver. Default, and the same
	--               structure the health bar on this frame has always used.
	--   "native"  - the statusbar's own texture is the visible art. Known to scale
	--               rather than fill; retained only for comparison.
	--
	-- A StatusBar driven by SetTimerDuration resizes its texture's *region* but
	-- does not narrow that texture's texcoords, and texcoords written onto a
	-- statusbar's own texture do not survive. Two rounds of trying to make the
	-- statusbar crop itself failed in client for that reason. The visible art has
	-- to be a texture the addon owns outright.
	--
	-- Switch with `/azdebugtarget crop`.
	castBarCropMode = "overlay",
	healthLabCastOffsetX = 0,
	healthLabCastOffsetY = 0,
	healthLabCastWidthScale = 100,
	healthLabCastHeightScale = 100,
	healthLabCastAnchorFrame = "HEALTH",
	powerBarAnchorFrame = "FRAME",
	powerBackdropAnchorFrame = "POWER",
	powerValueAnchorFrame = "POWER",
	powerBarOffsetX = 0,
	powerBarOffsetY = 0,
	powerBackdropOffsetX = 0,
	powerBackdropOffsetY = 0,
	powerValueOffsetX = 0,
	powerValueOffsetY = 0,
	powerBarScaleX = 100,
	powerBarScaleY = 100,
	powerBackdropScaleX = 100,
	powerBackdropScaleY = 100,
	powerBarArtLayer = 0
}, ns.MovableModulePrototype.defaults) }

-- Generate module defaults on the fly
-- to recalculate default values relying on
-- changing factors like user interface scale.
TargetFrameMod.GenerateDefaults = function(self)
	defaults.profile.savedPosition = {
		scale = ns.API.GetEffectiveScale(),
		[1] = "TOPRIGHT",
		[2] = -40 * ns.API.GetEffectiveScale(),
		[3] = -40 * ns.API.GetEffectiveScale()
	}
	return defaults
end

-- Utility Functions
--------------------------------------------
-- Simplify the tagging process a little.
local prefix = function(msg)
	return string_gsub(msg, "*", ns.Prefix)
end

local ShouldDebugAbsorbUnit = function(unit)
	if (not ns.API or not ns.API.DEBUG_HEALTH_CHAT) then
		return false
	end
	if (type(unit) ~= "string" or unit == "") then
		return false
	end
	if (unit ~= "player" and unit ~= "target") then
		return false
	end
	local filter = ns.API.DEBUG_HEALTH_FILTER
	if (type(filter) ~= "string" or filter == "") then
		return true
	end
	filter = filter:lower()
	if (unit:lower():find(filter, 1, true) ~= nil) then
		return true
	end
	local compact = filter:gsub("[^%a%d_]", "")
	if (compact ~= "" and unit:lower():find(compact, 1, true) ~= nil) then
		return true
	end
	return false
end

local EmitAbsorbStateDebug = function(owner, unit, fmt, ...)
	if (not owner or not ShouldDebugAbsorbUnit(unit)) then
		return
	end
	local now = (GetTimePreciseSec and GetTimePreciseSec()) or GetTime()
	local key = "__AzeriteUI_LastAbsorbStateDebug"
	local last = owner[key] or 0
	if ((now - last) < 0.2) then
		return
	end
	owner[key] = now
	ns.API.DebugPrintf("Absorb", 4, fmt, ...)
end

local GetOppositeOrientation = function(orientation)
	if (orientation == "UP") then
		return "DOWN"
	elseif (orientation == "DOWN") then
		return "UP"
	elseif (orientation == "LEFT") then
		return "RIGHT"
	end
	return "LEFT"
end

local GetTargetHealthLabSettings = function(styleData, isFlipped)
	local profile = TargetFrameMod and TargetFrameMod.db and TargetFrameMod.db.profile or {}
	local settings = {}
	settings.orientation = styleData.HealthBarOrientation

	settings.absorbOrientation = GetOppositeOrientation(settings.orientation)
	if (type(profile.castBarOffsetX) == "number") then
		settings.castOffsetX = profile.castBarOffsetX
	else
		settings.castOffsetX = (type(profile.healthLabCastOffsetX) == "number") and profile.healthLabCastOffsetX or 0
	end
	if (type(profile.castBarOffsetY) == "number") then
		settings.castOffsetY = profile.castBarOffsetY
	else
		settings.castOffsetY = (type(profile.healthLabCastOffsetY) == "number") and profile.healthLabCastOffsetY or 0
	end
	if (type(profile.castBarScaleX) == "number") then
		settings.castWidthScale = profile.castBarScaleX
	else
		settings.castWidthScale = (type(profile.healthLabCastWidthScale) == "number") and profile.healthLabCastWidthScale or 100
	end
	if (type(profile.castBarScaleY) == "number") then
		settings.castHeightScale = profile.castBarScaleY
	else
		settings.castHeightScale = (type(profile.healthLabCastHeightScale) == "number") and profile.healthLabCastHeightScale or 100
	end
	settings.castAnchorFrame = (type(profile.healthLabCastAnchorFrame) == "string") and profile.healthLabCastAnchorFrame or "HEALTH"
	settings.castFollowsHealth = (type(profile.castBarFollowHealth) == "boolean") and profile.castBarFollowHealth or false

	return settings
end

local GetTargetFillTexCoords = function(percent)
	if (type(percent) ~= "number") then
		return 1, 0, 0, 1
	end
	if (percent < 0) then
		percent = 0
	elseif (percent > 1) then
		percent = 1
	end
	return percent, 0, 0, 1
end

local IsTargetBossUnit = function(unit, level, classification)
	if (not unit or not UnitExists(unit)) then
		return false
	end
	if (type(UnitIsBossMob) == "function") then
		local ok, isBoss = API.TryCall(UnitIsBossMob, unit)
		if (ok and isBoss == true) then
			return true
		end
	end
	if (classification == "boss" or classification == "worldboss") then
		return true
	end
	-- Level -1 ("??") is any unit 10 or more levels above the player, which is common
	-- while levelling on Forever. Only an unknown or elite-type classification makes it
	-- a boss; a plain "??" mob falls through to the Seasoned tier.
	if (type(level) == "number") and (level < 1) then
		return classification ~= "normal" and classification ~= "trivial" and classification ~= "minus"
	end
	return false
end

local ResolveTargetAnchorFrame = function(frame, key)
	if (not frame) then
		return nil
	end
	if (key == "HEALTH") then
		return frame.Health
	elseif (key == "HEALTH_OVERLAY") then
		return frame.Health and frame.Health.Overlay
	elseif (key == "HEALTH_BACKDROP") then
		return frame.Health and frame.Health.Backdrop
	end
	return frame
end

local ResolveTargetPowerAnchorFrame = function(frame, key)
	if (not frame) then
		return nil
	end
	if (key == "POWER") then
		return frame.Power
	elseif (key == "POWER_BACKDROP") then
		return frame.Power and frame.Power.Backdrop
	elseif (key == "HEALTH") then
		return frame.Health
	elseif (key == "FRAME") then
		return frame
	end
	return frame
end

local ResolveTargetCastFakeAnchorFrame = function(frame, key)
	if (not frame) then
		return nil
	end
	if (key == "CAST") then
		return frame.Castbar
	end
	return ResolveTargetAnchorFrame(frame, key)
end

local ClampTargetPowerLayer = function(value, defaultValue)
	local numeric = tonumber(value)
	if (type(numeric) ~= "number") then
		numeric = defaultValue or 0
	end
	numeric = math_floor(numeric)
	if (numeric < -8) then
		numeric = -8
	elseif (numeric > 7) then
		numeric = 7
	end
	return numeric
end

-- Consolidated onto API.CanAccess (Core/API/SecretValues.lua). This file used
-- to keep its own copy that disagreed with the Arena one about values it could
-- not probe; both now share the single strict definition.
local CanAccessTargetValue = API.CanAccess
local IsSafeNumber = API.IsSafeNumber

local TargetAuraAnchorValues = {
	TOPLEFT = true,
	TOP = true,
	TOPRIGHT = true,
	LEFT = true,
	CENTER = true,
	RIGHT = true,
	BOTTOMLEFT = true,
	BOTTOM = true,
	BOTTOMRIGHT = true
}

local TargetAuraGrowthXValues = {
	LEFT = true,
	RIGHT = true
}

local TargetAuraGrowthYValues = {
	UP = true,
	DOWN = true
}

local GetTargetAuraNumber = function(value, fallback, minimum)
	local numeric = tonumber(value)
	if (type(numeric) ~= "number" or (issecretvalue and issecretvalue(numeric))) then
		numeric = fallback
	end
	if (type(numeric) ~= "number") then
		return nil
	end
	if (type(minimum) == "number" and numeric < minimum) then
		numeric = minimum
	end
	return numeric
end

local NormalizeTargetAuraValue = function(value, allowed, fallback)
	if (type(value) == "string") then
		local upper = value:upper()
		if (allowed[upper]) then
			return upper
		end
	end
	return fallback
end

local GetTargetAuraContainerConfig = function(profile, styleKey)
	local config = ns.GetConfig("TargetFrame")
	local isBossStyle = (styleKey == "Boss")
	local auraFrameSize = isBossStyle and config.AurasSizeBoss or config.AurasSize
	local auraNumTotal = isBossStyle and config.AurasNumTotalBoss or config.AurasNumTotal
	local auraSizeDefault = config.AuraSize or 16
	local auraSpacingDefault = config.AuraSpacing or 0
	local auraSpacingXDefault = config.AurasSpacingX or auraSpacingDefault
	local auraSpacingYDefault = config.AurasSpacingY or auraSpacingDefault
	local auraGrowthXDefault = NormalizeTargetAuraValue(config.AurasGrowthX, TargetAuraGrowthXValues, "LEFT")
	local auraGrowthYDefault = NormalizeTargetAuraValue(config.AurasGrowthY, TargetAuraGrowthYValues, "DOWN")
	local auraAnchorDefault = NormalizeTargetAuraValue(config.AurasInitialAnchor, TargetAuraAnchorValues, "TOPRIGHT")

	local auraSize = GetTargetAuraNumber(profile.AuraSize, auraSizeDefault, 1)
	local auraSpacingX = GetTargetAuraNumber(profile.AurasSpacingX, auraSpacingXDefault)
	local auraSpacingY = GetTargetAuraNumber(profile.AurasSpacingY, auraSpacingYDefault)
	local auraMaxCols = GetTargetAuraNumber(profile.AurasMaxCols, 0)
	if (type(auraMaxCols) == "number") then
		auraMaxCols = math_floor(auraMaxCols + 0.5)
	end
	if (type(auraMaxCols) ~= "number" or auraMaxCols <= 0) then
		auraMaxCols = nil
	end

	return {
		size = auraFrameSize,
		numTotal = auraNumTotal,
		auraSize = auraSize,
		spacing = auraSpacingDefault,
		spacingX = auraSpacingX,
		spacingY = auraSpacingY,
		growthX = NormalizeTargetAuraValue(profile.AurasGrowthX, TargetAuraGrowthXValues, auraGrowthXDefault),
		growthY = NormalizeTargetAuraValue(profile.AurasGrowthY, TargetAuraGrowthYValues, auraGrowthYDefault),
		initialAnchor = NormalizeTargetAuraValue(profile.AurasInitialAnchor, TargetAuraAnchorValues, auraAnchorDefault),
		maxCols = auraMaxCols
	}
end

local ApplyTargetAuraContainerLayout = function(element, layout, maxAuras, isBuffContainer)
	if (not element or not layout) then
		return
	end
	if (layout.size and layout.size[1] and layout.size[2]) then
		element:SetSize(unpack(layout.size))
	end
	element.size = layout.auraSize
	element.spacing = layout.spacing
	element.spacingX = layout.spacingX
	element.spacingY = layout.spacingY
	element.growthX = layout.growthX
	element.growthY = layout.growthY
	element.initialAnchor = layout.initialAnchor
	element.maxCols = layout.maxCols
	element["spacing-x"] = layout.spacingX
	element["spacing-y"] = layout.spacingY
	element["growth-x"] = layout.growthX
	element["growth-y"] = layout.growthY
	element["max-cols"] = layout.maxCols
	element.showBuffType = false
	element.showDebuffType = not isBuffContainer
	if (isBuffContainer == nil) then
		element.numTotal = maxAuras or 0
		element.num = nil
	else
		element.num = maxAuras or 0
		element.numTotal = nil
	end
end

local ApplyTargetAuraLayout = function(frame, styleKey)
	if (not frame or not frame.Auras) then
		return
	end

	local profile = TargetFrameMod and TargetFrameMod.db and TargetFrameMod.db.profile or {}
	local config = ns.GetConfig("TargetFrame") or {}
	local layout = GetTargetAuraContainerConfig(profile, styleKey)
	local auras = frame.Auras
	local auraPoint = config.AurasPosition or { "TOPRIGHT", 0, 0 }

	ApplyTargetAuraContainerLayout(auras, layout, layout.numTotal, nil)
	auras:SetScale(1)
	auras:ClearAllPoints()
	auras:SetPoint(unpack(auraPoint))

	local native = frame.NativeAuras
	if (native) then
		if (layout.size and layout.size[1] and layout.size[2]) then
			-- The native display clips to its own box, which the layout sizes for
			-- two rows of default icons. Smaller icons or a per-row limit wrap the
			-- buffs and debuffs (numTotal each) into more rows, cut off below it.
			local width, height = layout.size[1], layout.size[2]
			local size, spacingX, spacingY = layout.auraSize, layout.spacingX or 0, layout.spacingY or 0
			local count = layout.numTotal or 0
			if (type(size) == "number" and size > 0 and count > 0) then
				local cols = layout.maxCols or math_max(1, math_floor((width + spacingX) / (size + spacingX)))
				-- Buffs and debuffs are separate groups; allow each its own lines.
				local rows = math.ceil(count / cols) * 2
				width = math_max(width, cols * size + (cols - 1) * spacingX)
				height = math_max(height, rows * size + (rows - 1) * spacingY)
			end
			native:SetSize(width, height)
		end
		native:ClearAllPoints()
		native:SetPoint(unpack(auraPoint))
		native:Configure({
			size = layout.auraSize,
			spacingX = layout.spacingX,
			spacingY = layout.spacingY,
			initialAnchor = layout.initialAnchor,
			growthX = layout.growthX,
			growthY = layout.growthY,
			maxBuffs = layout.numTotal,
			maxDebuffs = layout.numTotal,
			maxCols = layout.maxCols,
			debuffFilter = profile.debuffFilter
		})
	end
end

local SetPointWithAnchorAndOffset = function(frame, pointData, offsetX, offsetY, anchorFrame)
	if (not frame or not pointData or not pointData[1]) then
		return
	end
	local x = (offsetX or 0)
	local y = (offsetY or 0)
	if (type(pointData[2]) == "number" or pointData[2] == nil) then
		if (anchorFrame) then
			frame:SetPoint(pointData[1], anchorFrame, pointData[1], (pointData[2] or 0) + x, (pointData[3] or 0) + y)
		else
			frame:SetPoint(pointData[1], (pointData[2] or 0) + x, (pointData[3] or 0) + y)
		end
	else
		frame:SetPoint(pointData[1], pointData[2], pointData[3], (pointData[4] or 0) + x, (pointData[5] or 0) + y)
	end
end

local ApplyTargetSimpleHealthFakeFillByPercent

local HideTargetNativeHealthVisuals

local UpdateTargetHealthPercentTag

-- Fill direction for any target bar, derived from the two native statusbar
-- properties rather than from the unit or from a cached growth token.
--
-- The compatibility shim in UnitFrame.lua defines growth "LEFT" as exactly
-- SetReverseFill(true) on a horizontal bar, and "DOWN" as exactly
-- SetReverseFill(true) on a vertical one, so the reverse-fill flag alone is
-- authoritative. Reading it back keeps the fake-fill path and the native timer
-- path from ever disagreeing about which edge the bar grows from, which is what
-- let the castbar oppose the health bar it overlays. It also removes the old
-- trap where `__AzeriteUI_Growth` and the reverse-fill flag were combined as if
-- they were independent, so setting both correctly cancelled them out.
local GetTargetBarGrowth = function(element)
	if (not element) then
		return "RIGHT"
	end
	local orientation = (element.GetOrientation and element:GetOrientation()) or "HORIZONTAL"
	local reverseFill = element.GetReverseFill and element:GetReverseFill()
	if (orientation == "VERTICAL") then
		return reverseFill and "DOWN" or "UP"
	end
	return reverseFill and "LEFT" or "RIGHT"
end

local ClampTargetSparkPercent = function(value)
	if (type(value) ~= "number") or (issecretvalue and issecretvalue(value)) then
		return nil
	end
	if (value > 1 and value <= 100) then
		value = value / 100
	end
	if (value < 0) then
		value = 0
	elseif (value > 1) then
		value = 1
	end
	return value
end

local NormalizeTargetDisplayPercent = function(value)
	if (type(value) ~= "number") or (issecretvalue and issecretvalue(value)) then
		return nil
	end
	if (value <= 1) then
		value = value * 100
	end
	if (value < 0) then
		value = 0
	elseif (value > 100) then
		value = 100
	end
	return value
end

local GetTargetBarSparkPercent = function(element, percentOverride)
	local percent = ClampTargetSparkPercent(percentOverride)
	if (percent ~= nil) then
		return percent
	end
	if (not element) then
		return nil
	end
	percent = ClampTargetSparkPercent(element.__AzeriteUI_TargetSparkPercent)
		or ClampTargetSparkPercent(element.__AzeriteUI_CastFakePercent)
	if (percent ~= nil) then
		return percent
	end
	if (element.GetSecretPercent) then
		local ok, value = API.TryCall(element.GetSecretPercent, element)
		if (ok) then
			percent = ClampTargetSparkPercent(value)
			if (percent ~= nil) then
				return percent
			end
		end
	end
	return ClampTargetSparkPercent(element.__AzeriteUI_MirrorPercent)
		or ClampTargetSparkPercent(element.__AzeriteUI_TexturePercent)
end

local UpdateTargetBarSparkSize = function(element)
	local spark = element and element.Spark
	if (not spark) then
		return
	end
	local growth = GetTargetBarGrowth(element)
	local width = element.GetWidth and element:GetWidth() or 0
	local height = element.GetHeight and element:GetHeight() or 0
	if (type(width) ~= "number" or type(height) ~= "number"
		or width <= 0 or height <= 0
		or (issecretvalue and (issecretvalue(width) or issecretvalue(height)))) then
		spark:Hide()
		return
	end
	if (growth == "UP" or growth == "DOWN") then
		spark:SetSize(math_max(8, width - 4), 12)
	else
		spark:SetSize(12, math_max(8, height - 2))
	end
end

-- 0 at empty and full, 1 between (Step: the last point at or below the percent wins).
local targetHealthSparkCurve
local GetTargetHealthSparkCurve = function()
	if (targetHealthSparkCurve == nil) then
		targetHealthSparkCurve = false
		if (type(UnitHealthPercent) == "function" and C_CurveUtil and type(C_CurveUtil.CreateCurve) == "function"
			and Enum and Enum.LuaCurveType and Enum.LuaCurveType.Step ~= nil) then
			local curve = C_CurveUtil.CreateCurve()
			curve:SetType(Enum.LuaCurveType.Step)
			curve:AddPoint(0, 0)
			curve:AddPoint(.001, 1)
			curve:AddPoint(.999, 0)
			targetHealthSparkCurve = curve
		end
	end
	return targetHealthSparkCurve or nil
end

local UpdateTargetBarSpark = function(element, percentOverride)
	local spark = element and element.Spark
	if (not spark) then
		return
	end
	if (spark.requiresConfigKey) then
		local config = ns.GetConfig("TargetFrame")
		if (not config[spark.requiresConfigKey]) then
			spark:Hide()
			return
		end
	end
	if (not element:IsShown()) then
		spark:Hide()
		return
	end
	local growth = GetTargetBarGrowth(element)

	-- Preferred path: ride the moving edge of the statusbar texture itself.
	-- This is oUF's own documented spark pattern (see Libs/oUF/elements/castbar.lua),
	-- and it needs no percent at all, so it keeps working on the native timer path
	-- where the cast duration is a secret value and no readable percent exists.
	if (element.__AzeriteUI_UseNativeCastVisual) then
		local nativeTexture = element.GetStatusBarTexture and element:GetStatusBarTexture()
		if (nativeTexture) then
			spark:ClearAllPoints()
			spark:SetPoint("CENTER", nativeTexture, (growth == "LEFT") and "LEFT"
				or (growth == "UP") and "TOP"
				or (growth == "DOWN") and "BOTTOM"
				or "RIGHT", 0, 0)
			spark:Show()
			return
		end
	end

	-- Target health: ride the crop helper's moving edge (SetTargetHealthCrop), so the
	-- spark follows an eased glide instead of waiting at its end, and needs no readable
	-- percent. Hidden at full and empty as below; when health is secret a step curve
	-- answers that, and its result only ever goes to SetAlpha.
	local cropDriver = element.__AzeriteUI_CropDriver
	local cropTexture = cropDriver and cropDriver.anchoredFill and cropDriver:GetStatusBarTexture()
	if (cropTexture) then
		spark:ClearAllPoints()
		spark:SetPoint("CENTER", cropTexture, (growth == "LEFT") and "LEFT"
			or (growth == "UP") and "TOP"
			or (growth == "DOWN") and "BOTTOM"
			or "RIGHT", 0, 0)
		local known = ClampTargetSparkPercent(percentOverride) or ClampTargetSparkPercent(element.__AzeriteUI_TargetSparkPercent)
		local alpha = 1
		if (known ~= nil) then
			alpha = (known > 0 and known < 1) and 1 or 0
		else
			local curve = GetTargetHealthSparkCurve()
			if (curve) then
				local owner = element.__owner
				local ok, value = API.TryCall(UnitHealthPercent, element.unit or (owner and owner.unit) or "target", false, curve)
				if (ok and type(value) == "number") then alpha = value end
			end
		end
		spark:SetAlpha(alpha)
		spark:Show()
		return
	end

	local percent = GetTargetBarSparkPercent(element, percentOverride)
	if (percent == nil and (element.casting or element.channeling or element.empowering)) then
		-- A cast with no readable percent yet (secret timer, fake fill still idle): ride the
		-- native texture's edge. HideTargetNativeCastVisuals keeps that texture shown at
		-- alpha 0 so its geometry still follows the cast.
		local nativeTexture = element.GetStatusBarTexture and element:GetStatusBarTexture()
		if (nativeTexture) then
			spark:ClearAllPoints()
			spark:SetPoint("CENTER", nativeTexture, (growth == "LEFT") and "LEFT"
				or (growth == "UP") and "TOP"
				or (growth == "DOWN") and "BOTTOM"
				or "RIGHT", 0, 0)
			spark:SetAlpha(1)
			spark:Show()
			return
		end
	end
	if (type(percent) ~= "number" or percent <= 0 or percent >= 1) then
		spark:Hide()
		return
	end
	local width = element:GetWidth()
	local height = element:GetHeight()
	if (type(width) ~= "number" or type(height) ~= "number"
		or width <= 0 or height <= 0
		or (issecretvalue and (issecretvalue(width) or issecretvalue(height)))) then
		spark:Hide()
		return
	end
	spark:ClearAllPoints()
	if (growth == "UP" or growth == "DOWN") then
		local y = height * ((growth == "DOWN") and (1 - percent) or percent)
		spark:SetPoint("CENTER", element, "BOTTOM", 0, y)
	else
		local x = width * ((growth == "LEFT") and (1 - percent) or percent)
		spark:SetPoint("CENTER", element, "LEFT", x, 0)
	end
	spark:SetAlpha(1) -- the crop-edge path above may have left it at 0
	spark:Show()
end

-- Eased target health (/az -> Unit Frames -> Smooth health and power).
--
-- The shaped fill's width and its crop must move together, or the art is stretched
-- while the bar glides. Both now come from one hidden helper bar the size of the health
-- bar, with its fill direction: it is handed the percent with the health write's
-- interpolation, the fill is anchored to the helper's texture (its width), and for a
-- glide the helper's GetInterpolatedValue crops the fill every frame, until the next
-- snap. (A first 1x1 helper finished its easing at once while the health region was
-- still gliding: the art stretched, then jumped into place. A fixed one-second follow
-- window cut the crop short whenever the engine's curve ran longer; how long it runs
-- cannot be asked, IsInterpolating is secret too.) The interpolated value is secret
-- whenever the percent is (SecretReturnsForAspect BarValue): it is never compared, only
-- handed to SetTexCoord, which takes secret arguments. Forced updates snap both.
--
-- The art is mirrored and the bar reversed (UnitFrame_UpdateTextures pins
-- SetReverseFill(true)): the helper's texture keeps the right edge, and (crop, 0)
-- shows the right-hand part of the mirrored art. A non-reversed bar would need
-- (1, 1 - crop), which a secret crop cannot be turned into.
local INTERPOLATION_IMMEDIATE = (Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.Immediate) or 0
local INTERPOLATION_EASED = (Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.ExponentialEaseOut) or 1

local FollowTargetHealthCrop = function(driver)
	local fill = driver.fill
	local ok, value = API.TryCall(driver.GetInterpolatedValue, driver)
	if (ok and fill) then
		API.TryCall(fill.SetTexCoord, fill, value, 0, 0, 1)
	end
end

local StopTargetHealthCropFollow = function(driver)
	driver.following = nil
	driver:SetScript("OnUpdate", nil)
end

local GetTargetHealthCropDriver = function(health)
	local driver = health.__AzeriteUI_CropDriver
	if (driver) then return driver end
	driver = CreateFrame("StatusBar", nil, health)
	driver:SetAllPoints(health)
	driver:SetStatusBarTexture([[Interface\Buttons\WHITE8x8]])
	-- Invisible, but its texture's region is the fill's width (geometry ignores alpha).
	local driverTexture = driver:GetStatusBarTexture()
	if (driverTexture) then driverTexture:SetAlpha(0) end
	driver:SetMinMaxValues(0, 1)
	driver:SetValue(1)
	health.__AzeriteUI_CropDriver = driver
	-- Turning easing off finishes the crop at once.
	health.__AzeriteUI_OnSmoothingChanged = function(element, on)
		if (on) then return end
		local cropDriver = element.__AzeriteUI_CropDriver
		if (not cropDriver) then return end
		StopTargetHealthCropFollow(cropDriver)
		API.TryCall(cropDriver.SetToTargetValue, cropDriver)
		if (cropDriver.fill) then API.TryCall(cropDriver.fill.SetTexCoord, cropDriver.fill, cropDriver.cropTarget, 0, 0, 1) end
	end
	return driver
end

-- The crop for this percent: straight away, or eased from where it is now. The fill is
-- anchored to the helper's texture, so its width moves with the same easing as its crop.
local SetTargetHealthCrop = function(health, fakeFill, crop)
	local driver = GetTargetHealthCropDriver(health)
	-- Only a health write made this frame may glide. Redraws from elsewhere (a texture
	-- or tier refresh on a target change) snap: they used to inherit the last write's
	-- easing and slid from the old target's health to the new one's.
	local eased = (health.__AzeriteUI_LastInterpolation == INTERPOLATION_EASED)
		and GetTime and health.__AzeriteUI_LastWriteTime == GetTime()
	if (API.SmoothTrace == "target") then
		print(string.format("|cffE5B226[azsmooth]|r target shaped fill: %s", eased and "|cff00ff00eased|r"
			or (health.__AzeriteUI_LastInterpolation == INTERPOLATION_EASED and "|cffff4040snap|r (redraw, no write this frame)" or "|cffff4040snap|r")))
	end
	-- Same fill direction as the health bar (always reversed today; see above).
	if (health.GetOrientation) then
		local okO, orientation = API.TryCall(health.GetOrientation, health)
		if (okO and orientation) then driver:SetOrientation(orientation) end
	end
	if (health.GetReverseFill and driver.SetReverseFill) then
		local okR, reverse = API.TryCall(health.GetReverseFill, health)
		if (okR) then driver:SetReverseFill(reverse and true or false) end
	end
	local driverTexture = driver:GetStatusBarTexture()
	if (driverTexture and driver.anchoredFill ~= fakeFill) then
		fakeFill:ClearAllPoints()
		fakeFill:SetAllPoints(driverTexture)
		driver.anchoredFill = fakeFill
	end
	-- The helper runs 0..1, and every caller passes 0..1 (UpdateTargetHealthFakeFillFromBar
	-- converts its 0..100 sources). A readable value is only clamped; guessing the scale
	-- from "> 1" read 0.8% as 80%. A secret one (the ZeroToOne curve) is never touched.
	if (type(crop) == "number" and not (issecretvalue and issecretvalue(crop))) then
		if (crop > 1) then crop = 1 elseif (crop < 0) then crop = 0 end
	end
	driver.fill = fakeFill
	driver.cropTarget = crop
	API.TryCall(driver.SetValue, driver, crop, eased and INTERPOLATION_EASED or INTERPOLATION_IMMEDIATE)
	if (eased and driver.GetInterpolatedValue) then
		if (not driver.following) then
			driver.following = true
			driver:SetScript("OnUpdate", FollowTargetHealthCrop)
		end
		local ok, value = API.TryCall(driver.GetInterpolatedValue, driver)
		if (ok and API.TryCall(fakeFill.SetTexCoord, fakeFill, value, 0, 0, 1)) then
			return
		end
	else
		StopTargetHealthCropFollow(driver)
	end
	fakeFill:SetTexCoord(crop, 0, 0, 1)
end

ApplyTargetSimpleHealthFakeFillByPercent = function(health, percent)
	if (not health) then
		return false
	end

	local fakeFill = health.FakeFill
	if (not fakeFill) then
		return false
	end

	-- Anchored by SetTargetHealthCrop to the helper bar's texture, whose region is the
	-- health percent's own width (the native region did the same before easing).
	if (percent == nil) then
		SetTargetHealthCrop(health, fakeFill, 1)
	else
		SetTargetHealthCrop(health, fakeFill, percent)
	end
	if (fakeFill.SetVertexColor) then
		local r, g, b = health:GetStatusBarColor()
		if (type(r) == "number" and type(g) == "number" and type(b) == "number") then
			fakeFill:SetVertexColor(r, g, b, 1)
		else
			fakeFill:SetVertexColor(1, 1, 1, 1)
		end
	end
	if (fakeFill.SetAlpha) then
		fakeFill:SetAlpha(1)
	end
	fakeFill:Show()
	return true
end

local UpdateTargetHealthFakeFillFromBar = function(health)
	if (not health) then
		return false
	end
	local fakeFill = health.FakeFill
	if (not fakeFill) then
		return false
	end
	local owner = health.__owner
	local unit = health.unit or (owner and owner.unit) or "target"
	local percent, source
	local rawCur = UnitHealth(unit)
	local rawMax = UnitHealthMax(unit)
	local rawCurReadable = (type(rawCur) == "number") and (not issecretvalue or not issecretvalue(rawCur))
	local rawMaxReadable = (type(rawMax) == "number") and (not issecretvalue or not issecretvalue(rawMax))
	if (rawCurReadable and rawMaxReadable and rawMax > 0) then
		percent = rawCur / rawMax
		source = "unit"
	end
	if (type(percent) ~= "number") then
		-- Each bar read is its own guarded step; one throwing must not skip the
		-- other, which the single shared guard here used to allow.
		local okValue, value = API.TryCall(health.GetValue, health)
		local okBounds, _, maxValue = API.TryCall(health.GetMinMaxValues, health)
		local valueReadable = okValue and API.IsSafeNumber(value)
		local maxValueReadable = okBounds and API.IsSafeNumber(maxValue)
		if (valueReadable and maxValueReadable and maxValue > 0) then
			percent = value / maxValue
			source = "statusbar"
		end
	end
	if (type(percent) ~= "number") then
		local mirrorPercent = health.__AzeriteUI_MirrorPercent
		if (type(mirrorPercent) == "number" and (not issecretvalue or not issecretvalue(mirrorPercent))) then
			-- Mirror and texture percents are 0..100 (Functions.lua); everything below is 0..1.
			percent = mirrorPercent / 100
			source = "mirror"
		end
	end
	if (type(percent) ~= "number") then
		local texturePercent = health.__AzeriteUI_TexturePercent
		if (type(texturePercent) == "number" and (not issecretvalue or not issecretvalue(texturePercent))) then
			percent = texturePercent / 100
			source = "texture"
		end
	end
	if (type(percent) ~= "number" and type(UnitHealthPercent) == "function") then
		local ok, value = API.TryCall(UnitHealthPercent, unit, true, CurveConstants and CurveConstants.ZeroToOne or nil)
		if (ok) then
			percent = value
			source = "api"
		end
	end
	local applied = false
	if (source) then
		applied = API.SafeCall("Target.ApplySimpleHealthFakeFill", ApplyTargetSimpleHealthFakeFillByPercent, health, percent)
	elseif (percent == nil) then
		applied = ApplyTargetSimpleHealthFakeFillByPercent(health, nil)
	end
	if (applied) then
		local displayPercent = NormalizeTargetDisplayPercent(percent)
		if (type(displayPercent) == "number") then
			health.safePercent = displayPercent
		else
			health.safePercent = nil
		end
		health.__AzeriteUI_TargetDisplayPercent = displayPercent
		health.__AzeriteUI_TargetFakeSource = (source == "api" and type(displayPercent) ~= "number") and "api_secret" or source
		health.__AzeriteUI_TargetSparkPercent = ClampTargetSparkPercent(percent)
		UpdateTargetBarSpark(health, percent)
		return true
	end

	health.__AzeriteUI_TargetFakeSource = "none"
	health.__AzeriteUI_TargetDisplayPercent = nil
	health.__AzeriteUI_TargetSparkPercent = nil
	health.safePercent = nil
	fakeFill:SetTexCoord(1, 0, 0, 1)
	fakeFill:Show()
	UpdateTargetBarSpark(health, nil)
	return false
end

local SyncTargetHealthVisualState = function(health)
	if (not health) then
		return false
	end
	HideTargetNativeHealthVisuals(health)
	local updated = UpdateTargetHealthFakeFillFromBar(health)
	local owner = health.__owner
	if (owner) then
		UpdateTargetHealthPercentTag(owner)
	end
	UpdateTargetBarSpark(health, nil)
	return updated
end

HideTargetNativeHealthVisuals = function(health)
	if (not health) then
		return
	end
	local nativeTexture = health.GetStatusBarTexture and health:GetStatusBarTexture()
	if (nativeTexture) then
		if (nativeTexture.SetAlpha) then
			nativeTexture:SetAlpha(0)
		end
	end
	local preview = health.Preview
	if (preview) then
		if (preview.SetAlpha) then
			preview:SetAlpha(0)
		end
		if (preview.Hide) then
			preview:Hide()
		end
		local previewTexture = preview.GetStatusBarTexture and preview:GetStatusBarTexture()
		if (previewTexture) then
			if (previewTexture.SetAlpha) then
				previewTexture:SetAlpha(0)
			end
			if (previewTexture.Hide) then
				previewTexture:Hide()
			end
		end
	end
end

local HideTargetNativeCastVisuals = function(cast)
	if (not cast) then
		return
	end
	if (cast.__AzeriteUI_UseNativeCastVisual) then
		return
	end
	local nativeTexture = cast.GetStatusBarTexture and cast:GetStatusBarTexture()
	if (nativeTexture) then
		if (nativeTexture.SetAlpha) then
			nativeTexture:SetAlpha(0)
		end
		-- Keep it shown at alpha 0 so native geometry still updates,
		-- which our fallback fake-fill sampling depends on.
		if (nativeTexture.Show) then
			nativeTexture:Show()
		end
	end
end

local GetTargetCastVisualGrowth

local GetTargetCastCropDriver = function(cast)
	local driver = cast.__AzeriteUI_CastCropDriver
	if (not driver) then
		-- Created with the frame style, before combat. Only the native texture's
		-- region drives the fallback geometry; no timer or health value is changed.
		driver = CreateFrame("StatusBar", nil, cast)
		driver:SetAllPoints(cast)
		driver:SetStatusBarTexture([[Interface\Buttons\WHITE8X8]])
		driver:SetMinMaxValues(0, 1)
		driver:SetOrientation("HORIZONTAL")
		driver:GetStatusBarTexture():SetAlpha(0)
		cast.__AzeriteUI_CastCropDriver = driver
	end
	return driver
end

local ApplyTargetSimpleCastFakeFillByPercent = function(cast, percent)
	if (not cast) then
		return false
	end
	local fakeFill = cast.FakeFill
	if (not fakeFill) then
		return false
	end
	if ((issecretvalue and issecretvalue(percent)) or (percent ~= nil and not IsSafeNumber(percent))) then
		return false
	end
	if (percent == nil) then
		cast.__AzeriteUI_FakeFillFollowsTexture = nil
		fakeFill:ClearAllPoints()
		fakeFill:SetAllPoints(cast)
		fakeFill:SetTexCoord(1, 0, 0, 1)
		fakeFill:Show()
		return true
	end
	if (percent < 0) then
		percent = 0
	elseif (percent > 1) then
		percent = 1
	end
	if (percent <= 0) then
		fakeFill:Hide()
		return true
	end
	local driver = cast.__AzeriteUI_CastCropDriver
	if (not driver) then return false end
	local growth = GetTargetCastVisualGrowth(cast)
	local reverse = growth == "LEFT"
	if (driver.__AzeriteUI_ReverseFill ~= reverse) then
		driver:SetReverseFill(reverse)
		driver.__AzeriteUI_ReverseFill = reverse
	end
	driver:SetValue(percent)
	local texture = driver:GetStatusBarTexture()
	if (cast.__AzeriteUI_FakeFillFollowsTexture ~= texture) then
		fakeFill:ClearAllPoints()
		fakeFill:SetAllPoints(texture)
		cast.__AzeriteUI_FakeFillFollowsTexture = texture
	end
	if (reverse) then
		fakeFill:SetTexCoord(percent, 0, 0, 1)
	else
		fakeFill:SetTexCoord(1, 1 - percent, 0, 1)
	end
	fakeFill:Show()
	return true
end

local ApplyTargetFakeCastVertexColor
local GetTargetCastTimerPayload

local GetTargetCastFakeAlpha = function(cast)
	if (not cast) then
		return 1
	end
	local configuredAlpha = cast.__AzeriteUI_FakeConfiguredAlpha
	if (type(configuredAlpha) ~= "number" or (issecretvalue and issecretvalue(configuredAlpha))) then
		return 1
	end
	if (configuredAlpha < 0) then
		return 0
	elseif (configuredAlpha > 1) then
		return 1
	end
	return configuredAlpha
end

-- Whether the castbar wears the mirrored capped-tier art instead of the current
-- tier's own health bar texture. Deliberate default, toggled for A/B testing by
-- `/azdebugtarget mirror`. Nil-safe so a missing db reads as the shipped default.
local ShouldUseTargetCastMirrorTexture = function()
	local profile = TargetFrameMod and TargetFrameMod.db and TargetFrameMod.db.profile
	return not (profile and profile.castBarMirrorTexture == false)
end
ns.ShouldUseTargetCastMirrorTexture = ShouldUseTargetCastMirrorTexture

-- "overlay" or "native". See the castBarCropMode default for what each means.
-- Anything other than an explicit "native" resolves to the overlay path, so the
-- stale "engine"/"manual" values from the two earlier attempts land on the
-- working default rather than on the legacy renderer.
local GetTargetCastCropMode = function()
	local profile = TargetFrameMod and TargetFrameMod.db and TargetFrameMod.db.profile
	return (profile and profile.castBarCropMode == "native") and "native" or "overlay"
end
ns.GetTargetCastCropMode = GetTargetCastCropMode

-- Draw the castbar fill as an addon-owned overlay cropped by texcoord, using the
-- statusbar's own texture only as an invisible geometry driver.
--
-- This is the same structure the health bar on this very frame already uses and
-- has always rendered correctly with:
--
--   HideTargetNativeHealthVisuals   -> nativeTexture:SetAlpha(0)
--   ApplyTargetSimpleHealthFakeFillByPercent
--                                   -> fakeFill:SetAllPoints(nativeTexture)
--                                   -> fakeFill:SetTexCoord(percent, 0, 0, 1)
--
-- The castbar's timer path did the exact inverse -- statusbar texture visible at
-- alpha 1, FakeFill hidden -- and that is why it scaled. A StatusBar driven by
-- SetTimerDuration resizes its texture's region but does not narrow that
-- texture's texcoords, and the texcoords it owns cannot be usefully overridden
-- from Lua: the engine re-establishes them. So the visible art must be a texture
-- the addon owns outright. Anchoring it to the statusbar texture inherits the
-- engine-computed region for free, with no arithmetic on any secret value.
--
-- This is also precisely what AzeriteUI6 does -- a blank, zero-alpha statusbar
-- texture plus a separate ARTWORK texture SetAllPoints to it, cropped from
-- GetElapsedPercent. Goldpaw's "trick to avoiding math on secret values" comment
-- is on the SetAllPoints line for this reason.
--
-- The percent is passed through without reading it. On clients with secret
-- tags, SetTexCoord additionally requires secret coordinates to be Quantity.
local secretQuantityTag = Enum and Enum.SecretTag and Enum.SecretTag.Quantity
local ApplyTargetOverlayCastFill = function(cast, durationPayload)
	if (not cast) then
		return false
	end
	local fakeFill = cast.FakeFill
	if (not fakeFill or not fakeFill.SetTexCoord) then
		return false
	end
	local nativeTexture = cast.GetStatusBarTexture and cast:GetStatusBarTexture()
	if (not nativeTexture) then
		return false
	end
	if (durationPayload == nil) then
		return false
	end
	-- Index and call inside one guarded call. The duration object can itself be a
	-- secret value, so even reaching for the method can throw; nothing here may
	-- assume it is an ordinary table.
	--
	-- 0 is DurationTimeModifier.RealTime, which is also the documented default.
	-- Elapsed for a cast, remaining for a channel, matching the direction oUF
	-- hands SetTimerDuration -- otherwise the crop would run opposite the region.
	local okPercent, percent = API.TryCall(function()
		if (cast.channeling) then
			return durationPayload:GetRemainingPercent(0)
		end
		return durationPayload:GetElapsedPercent(0)
	end)
	if (not okPercent) then
		return false
	end
	if (issecretvalue and issecretvalue(percent)) then
		if (hassecrettag and secretQuantityTag and not hassecrettag(percent, secretQuantityTag)) then
			return false
		end
	elseif (percent == nil) then
		return false
	end

	-- Re-anchor only when something else has moved it. ApplyTargetSimpleCastFakeFillByPercent
	-- repoints this texture, and SetAllPoints is a protected function, so it is
	-- not something to call every frame for no reason.
	if (cast.__AzeriteUI_FakeFillFollowsTexture ~= nativeTexture) then
		fakeFill:ClearAllPoints()
		fakeFill:SetAllPoints(nativeTexture)
		cast.__AzeriteUI_FakeFillFollowsTexture = nativeTexture
	end

	-- Same convention as the health bar: (percent, 0) reveals from the right edge,
	-- which is where a LEFT-growth fill is anchored. A RIGHT-growth bar reveals
	-- from the left with (0, percent). Neither branch does arithmetic.
	if (GetTargetBarGrowth(cast) == "LEFT") then
		fakeFill:SetTexCoord(percent, 0, 0, 1)
	else
		fakeFill:SetTexCoord(0, percent, 0, 1)
	end
	if (fakeFill.SetAlpha) then
		fakeFill:SetAlpha(1)
	end
	fakeFill:Show()
	return true
end

local IsTargetCastBarInterruptColorEnabled = function()
	local profile = TargetFrameMod and TargetFrameMod.db and TargetFrameMod.db.profile
	return not (profile and profile.colorCastBarByInterruptState == false)
end

GetTargetCastVisualGrowth = function(cast)
	return GetTargetBarGrowth(cast)
end

local GetTargetVisibleCastColor = function(cast)
	local alpha = GetTargetCastFakeAlpha(cast)
	local r, g, b = 1, 1, 1
	if (cast and cast.GetStatusBarColor) then
		local currentR, currentG, currentB = cast:GetStatusBarColor()
		if (type(currentR) == "number" and type(currentG) == "number" and type(currentB) == "number") then
			r, g, b = currentR, currentG, currentB
		end
	end
	return r, g, b, alpha
end

local ApplyTargetNativeCastVertexColor = function(cast)
	if (not cast) then
		return
	end
	local r, g, b, alpha = GetTargetVisibleCastColor(cast)
	cast:SetStatusBarColor(r, g, b, alpha)
	local nativeTexture = cast.GetStatusBarTexture and cast:GetStatusBarTexture()
	if (nativeTexture and nativeTexture.SetVertexColor) then
		nativeTexture:SetVertexColor(r, g, b, alpha)
	end
end

ApplyTargetFakeCastVertexColor = function(cast)
	if (not cast) then
		return
	end
	local fakeFill = cast.FakeFill
	if (not fakeFill or not fakeFill.SetVertexColor) then
		return
	end
	local r, g, b, alpha = GetTargetVisibleCastColor(cast)
	fakeFill:SetVertexColor(r, g, b, alpha)
end

local ApplyTargetNativeCastVisualFromTimer = function(cast, durationPayload, sourceTag)
	if (not cast or not cast.SetTimerDuration) then
		return false
	end
	if (durationPayload == nil) then
		durationPayload = GetTargetCastTimerPayload(cast)
	end
	if (durationPayload == nil) then
		return false
	end
	local direction = (cast.channeling and Enum and Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.RemainingTime)
		or (Enum and Enum.StatusBarTimerDirection and Enum.StatusBarTimerDirection.ElapsedTime)
	local ok = API.TryCall(cast.SetTimerDuration, cast, durationPayload, cast.smoothing, direction)
	if (not ok) then
		return false
	end
	local nativeTexture = cast.GetStatusBarTexture and cast:GetStatusBarTexture()
	local overlayMode = (GetTargetCastCropMode() ~= "native")
	local overlayApplied = false
	if (overlayMode) then
		overlayApplied = ApplyTargetOverlayCastFill(cast, durationPayload)
	end
	if (overlayMode and (overlayApplied or not (hassecrettag and secretQuantityTag))) then
		-- The statusbar texture is now nothing but a geometry driver. It must stay
		-- shown so the engine keeps resizing it -- the overlay is anchored to it --
		-- but it must not be seen, or the uncropped art shows through underneath.
		--
		-- Older clients can hold the last crop when the duration yields nothing.
		if (nativeTexture and nativeTexture.SetAlpha) then
			nativeTexture:SetAlpha(0)
		end
		if (nativeTexture and nativeTexture.Show) then
			nativeTexture:Show()
		end
		if (cast.FakeFill and cast.FakeFill.Show) then
			cast.FakeFill:Show()
		end
		ApplyTargetFakeCastVertexColor(cast)
	else
		-- Show the native timer art when requested or when a client with secret
		-- tags cannot provide a usable crop. The texture can scale with the fill.
		if (nativeTexture and nativeTexture.SetAlpha) then
			nativeTexture:SetAlpha(1)
		end
		if (nativeTexture and nativeTexture.Show) then
			nativeTexture:Show()
		end
		ApplyTargetNativeCastVertexColor(cast)
		if (cast.FakeFill and cast.FakeFill.Hide) then
			cast.FakeFill:Hide()
		end
	end
	cast.__AzeriteUI_UseNativeCastVisual = true
	cast.__AzeriteUI_CastFakePath = overlayApplied and "timer_overlay" or "timer_native"
	cast.__AzeriteUI_CastFakePercent = nil
	cast.__AzeriteUI_CastCropSource = sourceTag or "timer_native"
	cast.__AzeriteUI_CastLastExplicitPercent = nil
	cast.__AzeriteUI_CastGenericSyncReason = nil
	UpdateTargetBarSpark(cast, nil)
	return true
end

local ShouldPreferTimerDriverForTargetCast = function(cast)
	if (not cast or not cast.__owner) then
		return true
	end
	-- Every target, yourself included, uses the timer with the cropped overlay
	-- (castBarCropMode "overlay"). Self target used to take the percent path from
	-- before the overlay existed; on a timer-driven bar that path stretched the art
	-- (maintainer report 2026-10-14: targeting yourself stretched, the player frame filled).
	return true
end

local NormalizeTargetCastPercent = function(value)
	if (not IsSafeNumber(value)) then
		return nil
	end
	-- Accept either 0..1 or 0..100 input from different percent providers.
	if (value > 1 and value <= 100) then
		value = value / 100
	end
	if (value < 0) then
		value = 0
	elseif (value > 1) then
		value = 1
	end
	return value
end

local GetTargetCastPercentFromDurationObject = function(cast, durationObject)
	if (not cast or not durationObject) then
		return nil
	end

	local curve = CurveConstants and CurveConstants.ZeroToOne or nil
	if (cast.channeling and type(durationObject.EvaluateRemainingPercent) == "function") then
		local okPercent, percent = API.TryCall(durationObject.EvaluateRemainingPercent, durationObject, curve)
		percent = okPercent and NormalizeTargetCastPercent(percent) or nil
		if (type(percent) == "number") then
			return percent
		end
	end

	if ((not cast.channeling) and type(durationObject.EvaluateElapsedPercent) == "function") then
		local okPercent, percent = API.TryCall(durationObject.EvaluateElapsedPercent, durationObject, curve)
		percent = okPercent and NormalizeTargetCastPercent(percent) or nil
		if (type(percent) == "number") then
			return percent
		end
	end

	if (cast.channeling and type(durationObject.GetRemainingPercent) == "function") then
		local okPercent, percent = API.TryCall(durationObject.GetRemainingPercent, durationObject)
		percent = okPercent and NormalizeTargetCastPercent(percent) or nil
		if (type(percent) == "number") then
			return percent
		end
	end

	if ((not cast.channeling) and type(durationObject.GetElapsedPercent) == "function") then
		local okPercent, percent = API.TryCall(durationObject.GetElapsedPercent, durationObject)
		percent = okPercent and NormalizeTargetCastPercent(percent) or nil
		if (type(percent) == "number") then
			return percent
		end
	end

	return nil
end

local GetTargetCastPercentFromDurationPayload = function(cast, durationPayload)
	if (not cast or durationPayload == nil) then
		return nil
	end
	if (type(durationPayload) == "number") then
		-- oUF can pass either normalized percent-like values (0..1),
		-- or fallback remaining-duration numbers (seconds).
		if (durationPayload >= 0 and durationPayload <= 1) then
			return NormalizeTargetCastPercent(durationPayload)
		end
		if (durationPayload > 1) then
			local minValue, maxValue = cast.GetMinMaxValues and cast:GetMinMaxValues()
			local value = cast.GetValue and cast:GetValue()
			if (IsSafeNumber(minValue) and IsSafeNumber(maxValue) and IsSafeNumber(value)) then
				local range = maxValue - minValue
				if (range > 0) then
					if (cast.channeling) then
						-- Channel payload is remaining duration, so map directly.
						return NormalizeTargetCastPercent(durationPayload / range)
					end
					-- Cast payload is remaining duration; convert to elapsed percent.
					local elapsed = range - durationPayload
					return NormalizeTargetCastPercent(elapsed / range)
				end
			end
		end
		return nil
	end

	local percent = GetTargetCastPercentFromDurationObject(cast, durationPayload)
	if (type(percent) == "number") then
		return percent
	end

	-- Some duration payloads expose progress without curve evaluators.
	if (durationPayload.GetProgress) then
		local okProgress, progress = API.TryCall(durationPayload.GetProgress, durationPayload)
		if (okProgress) then
			return NormalizeTargetCastPercent(progress)
		end
	end
	return nil
end

local GetTargetCastPercentFromUnitDuration = function(cast)
	if (not cast or not cast.__owner) then
		return nil
	end
	if (not cast.casting and not cast.channeling and not cast.empowering) then
		return nil
	end

	local unit = cast.__owner.unit
	if (type(unit) ~= "string" or unit == "") then
		return nil
	end

	local durationPayload
	if (cast.empowering and UnitEmpoweredChannelDuration) then
		durationPayload = UnitEmpoweredChannelDuration(unit)
	end
	if (durationPayload == nil and cast.channeling and UnitChannelDuration) then
		durationPayload = UnitChannelDuration(unit)
	end
	if (durationPayload == nil and UnitCastingDuration) then
		durationPayload = UnitCastingDuration(unit)
	end
	if (durationPayload == nil) then
		return nil
	end

	return GetTargetCastPercentFromDurationPayload(cast, durationPayload)
end

local GetTargetCastPercentFromMirror = function(cast)
	if (not cast) then
		return nil, nil
	end
	local mirrorPercent = cast.__AzeriteUI_MirrorPercent
	if (type(mirrorPercent) == "number") then
		return NormalizeTargetCastPercent(mirrorPercent), "mirror_percent"
	end
	local texturePercent = cast.__AzeriteUI_TexturePercent
	if (type(texturePercent) == "number") then
		return NormalizeTargetCastPercent(texturePercent), "texture_percent"
	end
	return nil, nil
end

local ResolveTargetCastPercent = function(cast, explicitPercent, durationPayload)
	local percent = NormalizeTargetCastPercent(explicitPercent)
	if (type(percent) == "number") then
		return percent, "explicit"
	end
	if (durationPayload ~= nil) then
		percent = GetTargetCastPercentFromDurationPayload(cast, durationPayload)
		if (type(percent) == "number") then
			return percent, "duration_callback"
		end
	end
	percent = GetTargetCastPercentFromUnitDuration(cast)
	if (type(percent) == "number") then
		return percent, "unit_duration"
	end
	local source
	percent, source = GetTargetCastPercentFromMirror(cast)
	if (type(percent) == "number") then
		return percent, source or "mirror_percent"
	end
	return nil, "pending"
end

local UpdateTargetFakeCastFill = function(cast, explicitPercent, sourceTag)
	if (not cast) then
		return false
	end
	local fakeFill = cast.FakeFill
	if (not fakeFill) then
		return false
	end
	local percent = NormalizeTargetCastPercent(explicitPercent)
	if (type(percent) ~= "number") then
		return false
	end
	local applied = ApplyTargetSimpleCastFakeFillByPercent(cast, percent)
	if (applied) then
		cast.__AzeriteUI_UseNativeCastVisual = nil
		HideTargetNativeCastVisuals(cast)
		ApplyTargetFakeCastVertexColor(cast)
		cast.__AzeriteUI_CastFakePath = "live"
		cast.__AzeriteUI_CastFakePercent = percent
		cast.__AzeriteUI_LastFakePercent = percent
		cast.__AzeriteUI_CastCropSource = sourceTag or "duration_callback"
		cast.__AzeriteUI_CastLastExplicitPercent = percent
		cast.__AzeriteUI_CastGenericSyncReason = nil
		if (GetTime) then
			cast.__AzeriteUI_LastLivePercentTime = GetTime()
		end
		UpdateTargetBarSpark(cast, percent)
		return true
	end
	return false
end

local ShowTargetIdleCastFakeFill = function(cast, reason)
	if (not cast) then
		return false
	end
	local applied = ApplyTargetSimpleCastFakeFillByPercent(cast, nil)
	if (applied) then
		cast.__AzeriteUI_UseNativeCastVisual = nil
		HideTargetNativeCastVisuals(cast)
		ApplyTargetFakeCastVertexColor(cast)
		cast.__AzeriteUI_CastFakePath = "idle"
		cast.__AzeriteUI_CastFakePercent = nil
		cast.__AzeriteUI_CastCropSource = reason or "pending"
		cast.__AzeriteUI_CastLastExplicitPercent = nil
		cast.__AzeriteUI_CastGenericSyncReason = reason
		UpdateTargetBarSpark(cast, 0)
	end
	return applied
end

-- Target Execute Marker
--------------------------------------------
-- Geometry uses only the tier's layout and profile scale. The client's step-curve
-- result can be secret: it goes straight to SetAlpha, never into addon logic.
TargetFrameMod.IsExecuteMarkerAvailable = function()
	return type(UnitHealthPercent) == "function" and type(UnitExists) == "function"
		and type(UnitCanAttack) == "function" and type(UnitIsFriend) == "function"
		and type(issecretvalue) == "function" and C_CurveUtil
		and type(C_CurveUtil.CreateCurve) == "function"
		and Enum and Enum.LuaCurveType and Enum.LuaCurveType.Step ~= nil or false
end

local targetExecuteCurves = {}
local UpdateTargetExecuteZone = function(self)
	local marker = self and self.ExecuteMarker
	if (not marker or not marker.isShown) then return end
	local curve = targetExecuteCurves[marker.threshold]
	if (not curve) then
		curve = C_CurveUtil.CreateCurve()
		curve:SetType(Enum.LuaCurveType.Step)
		curve:AddPoint(0, 1)
		curve:AddPoint(marker.threshold, 0)
		targetExecuteCurves[marker.threshold] = curve
	end
	local ok, alpha = API.TryCall(UnitHealthPercent, self.unit, false, curve)
	if (ok and type(alpha) == "number") then
		marker.Zone:SetAlpha(alpha)
	else
		marker.Zone:SetAlpha(0)
	end
	-- The shared lead: the line appears only from threshold + lead down.
	local lineAlpha = 1
	local plates = ns.NamePlatesPrivate
	if (marker.lead and marker.lead > 0 and plates and plates.GetExecuteLeadCurve) then
		lineAlpha = 0
		local leadCurve = plates.GetExecuteLeadCurve(marker.threshold + marker.lead)
		if (leadCurve) then
			local okLead, value = API.TryCall(UnitHealthPercent, self.unit, false, leadCurve)
			if (okLead and type(value) == "number") then lineAlpha = value end
		end
	end
	marker.Line:SetAlpha(lineAlpha)
end

local HideTargetExecuteMarker = function(self)
	local marker = self and self.ExecuteMarker
	if (marker and marker.isShown) then
		marker.isShown = false
		marker.Line:Hide()
		marker.Zone:Hide()
	end
end

local UpdateTargetExecuteMarker = function(self)
	local profile = TargetFrameMod.db and TargetFrameMod.db.profile
	if (not self or not profile or not profile.executeMarker or profile.enabled == false
		or not TargetFrameMod.IsExecuteMarkerAvailable()) then
		return HideTargetExecuteMarker(self)
	end
	local unit = self.unit
	if (not unit) then return HideTargetExecuteMarker(self) end
	local exists = UnitExists(unit)
	local canAttack = UnitCanAttack("player", unit)
	local isFriend = UnitIsFriend("player", unit)
	if (issecretvalue(exists) or issecretvalue(canAttack) or issecretvalue(isFriend)) then
		return HideTargetExecuteMarker(self)
	end
	if (not exists or not canAttack or isFriend) then return HideTargetExecuteMarker(self) end
	-- Same resolver as the nameplates, independent of their enabled/marker switches.
	local plates = ns.NamePlatesPrivate
	local threshold = plates and plates.GetNamePlateExecuteThreshold and plates.GetNamePlateExecuteThreshold() or 0
	if (not API.IsSafeNumber(threshold) or threshold <= 0) then return HideTargetExecuteMarker(self) end
	local root = ns.GetConfig("TargetFrame")
	local db = root and root[self.currentStyle]
	local health = self.Health
	if (not db or not health) then return HideTargetExecuteMarker(self) end
	local scaleKey = (self.currentStyle == "Boss") and "bossHealthBar"
		or (self.currentStyle == "Critter") and "critterHealthBar" or "healthBar"
	local scaleX = (tonumber(profile[scaleKey.."ScaleX"]) or 100) / 100
	local scaleY = (tonumber(profile[scaleKey.."ScaleY"]) or 100) / 100
	if (scaleX <= 0) then scaleX = 1 end
	if (scaleY <= 0) then scaleY = 1 end
	local width, height = db.HealthBarSize[1] * scaleX, db.HealthBarSize[2] * scaleY
	local reverse = health:GetReverseFill()
	if (issecretvalue(reverse)) then return HideTargetExecuteMarker(self) end
	reverse = reverse and true or false
	local marker = self.ExecuteMarker
	if (not marker) then
		local parent = health.Overlay or health
		local zone = parent:CreateTexture(nil, "ARTWORK", nil, -1)
		zone:SetVertexColor(1, .18, .08, .35)
		zone:SetAlpha(0)
		local line = parent:CreateTexture(nil, "ARTWORK", nil, 1)
		line:SetVertexColor(1, .8, .25, .9)
		marker = { Zone = zone, Line = line, isShown = false }
		self.ExecuteMarker = marker
	end
	if (marker.threshold ~= threshold or marker.reverse ~= reverse or marker.texture ~= db.HealthBarTexture
		or marker.width ~= width or marker.height ~= height) then
		marker.threshold, marker.reverse, marker.texture = threshold, reverse, db.HealthBarTexture
		marker.width, marker.height = width, height
		local edge = reverse and "RIGHT" or "LEFT"
		local span = width * threshold
		marker.Zone:SetTexture(db.HealthBarTexture)
		marker.Zone:ClearAllPoints()
		marker.Zone:SetPoint("TOP"..edge, health, "TOP"..edge, 0, 0)
		marker.Zone:SetSize(span, height)
		-- Full target art is mirrored (1,0), unlike the nameplate. Reveal
		-- (threshold,0) from the right, or (1,1-threshold) from the left.
		marker.Zone:SetTexCoord(reverse and threshold or 1, reverse and 0 or (1 - threshold), 0, 1)
		-- A narrow slice of that same art gives the line its exact silhouette,
		-- including the cap/boss padding and the critter's rounded contour.
		local sample = reverse and threshold or (1 - threshold)
		local half = 1 / width
		marker.Line:SetTexture(db.HealthBarTexture)
		marker.Line:ClearAllPoints()
		marker.Line:SetPoint("TOP", health, "TOP"..edge, reverse and -span or span, 0)
		marker.Line:SetSize(2, height)
		marker.Line:SetTexCoord(math.min(1, sample + half), math.max(0, sample - half), 0, 1)
	end
	-- The colours and lead set on the nameplates page apply here too.
	local lead, lineColor, zoneColor = 0, nil, nil
	if (plates.GetExecuteMarkerStyle) then lead, lineColor, zoneColor = plates.GetExecuteMarkerStyle() end
	marker.lead = lead
	local lr, lg, lb, la = 1, .8, .25, .9
	if (lineColor) then lr, lg, lb, la = lineColor[1], lineColor[2], lineColor[3], lineColor[4] or 1 end
	marker.Line:SetVertexColor(lr, lg, lb, la)
	local zr, zg, zb, za = 1, .18, .08, .35
	if (zoneColor) then zr, zg, zb, za = zoneColor[1], zoneColor[2], zoneColor[3], zoneColor[4] or 1 end
	marker.Zone:SetVertexColor(zr, zg, zb, za)
	if (not marker.isShown) then
		marker.isShown = true
		marker.Line:Show()
		marker.Zone:Show()
	end
	UpdateTargetExecuteZone(self)
end

-- Element Callbacks
--------------------------------------------
-- Forceupdate health prediction on health updates,
-- to assure our smoothed elements are properly aligned.
local Health_PostUpdate = function(element, unit, cur, max)
	if (element.__AzeriteUI_RawCurSafe and element.__AzeriteUI_RawMaxSafe
		and type(cur) == "number" and type(max) == "number" and max > 0
		and (not issecretvalue or (not issecretvalue(cur) and not issecretvalue(max)))) then
		-- 0..1: the normalizer reads anything <= 1 as a fraction, so a 0..100 value
		-- under 1% (a nearly dead target) came out as up to 100%.
		element.safePercent = NormalizeTargetDisplayPercent(cur / max)
	end
	SyncTargetHealthVisualState(element)
	UpdateTargetExecuteZone(element.__owner)
	local predict = element.__owner.HealthPrediction
	if (predict) then
		predict:ForceUpdate()
	end
	UpdateTargetBarSpark(element, nil)
end

-- Update the health preview color on health color updates.
local Health_PostUpdateColor = function(element, unit, colorOrR, g, b)
	local preview = element.Preview
	if (not preview) then
		return
	end

	local r = colorOrR
	if (type(colorOrR) == "table" and colorOrR.GetRGB) then
		r, g, b = colorOrR:GetRGB()
	end

	if (issecretvalue and (issecretvalue(r) or issecretvalue(g) or issecretvalue(b))) then
		-- Match oUF's secret-colour texture path: the preview StatusBar can reject
		-- secret RGB in PvP. Pass it untouched to the texture; never darken it.
		local previewTexture = preview:GetStatusBarTexture()
		if (previewTexture) then
			previewTexture:SetVertexColor(r, g, b)
		end
		local fakeFill = element.FakeFill
		if (fakeFill and fakeFill.SetVertexColor) then
			fakeFill:SetVertexColor(r, g, b, 1)
		end
	elseif (type(r) == "number" and type(g) == "number" and type(b) == "number") then
		preview:SetStatusBarColor(r * .7, g * .7, b * .7)
		local fakeFill = element.FakeFill
		if (fakeFill and fakeFill.SetVertexColor) then
			fakeFill:SetVertexColor(r, g, b, 1)
		end
	end
	UpdateTargetBarSpark(element, nil)
end

-- Align our custom health prediction texture
-- based on the plugin's provided values.
local GetSafeDamageAbsorbFromCalculator = function(element, unit)
	if (not CreateUnitHealPredictionCalculator or not UnitGetDetailedHealPrediction) then
		return nil
	end
	local maxClampMode = Enum and Enum.UnitDamageAbsorbClampMode and Enum.UnitDamageAbsorbClampMode.MaximumHealth
	if (not element.__AzeriteUI_AbsorbCalculator) then
		element.__AzeriteUI_AbsorbCalculator = CreateUnitHealPredictionCalculator()
	end
	local calculator = element.__AzeriteUI_AbsorbCalculator
	if (not calculator) then
		return nil
	end
	if (maxClampMode ~= nil and calculator.SetDamageAbsorbClampMode and not element.__AzeriteUI_AbsorbCalculatorClampModeApplied) then
		API.SafeCall("Target.calc.SetDamageAbsorbClampMode", calculator.SetDamageAbsorbClampMode, calculator, maxClampMode)
		element.__AzeriteUI_AbsorbCalculatorClampModeApplied = true
	end
	local okUpdate = API.TryCall(UnitGetDetailedHealPrediction, unit, nil, calculator)
	if (not okUpdate) then
		okUpdate = API.TryCall(UnitGetDetailedHealPrediction, unit, "player", calculator)
	end
	if (not okUpdate) then
		return nil
	end
	if (calculator.GetPredictedValues) then
		local okPredicted, predictedValues = API.TryCall(calculator.GetPredictedValues, calculator)
		if (okPredicted and type(predictedValues) == "table") then
			local totalDamageAbsorbs = predictedValues.totalDamageAbsorbs
			if (type(totalDamageAbsorbs) == "number" and (not issecretvalue or not issecretvalue(totalDamageAbsorbs))) then
				return totalDamageAbsorbs
			end
		end
	end
	if (not calculator.GetDamageAbsorbs) then
		return nil
	end
	local okAbsorb, absorb = API.TryCall(calculator.GetDamageAbsorbs, calculator)
	if (not okAbsorb or type(absorb) ~= "number" or (issecretvalue and issecretvalue(absorb))) then
		return nil
	end
	return absorb
end

local GetAbsorbFromPredictionValues = function(element)
	if (not element or not element.values) then
		return nil
	end
	local maxClampMode = Enum and Enum.UnitDamageAbsorbClampMode and Enum.UnitDamageAbsorbClampMode.MaximumHealth
	if (maxClampMode ~= nil and element.values.SetDamageAbsorbClampMode and not element.__AzeriteUI_PredictionValuesClampModeApplied) then
		API.SafeCall("Target.values.SetDamageAbsorbClampMode", element.values.SetDamageAbsorbClampMode, element.values, maxClampMode)
		element.__AzeriteUI_PredictionValuesClampModeApplied = true
	end
	-- Retail 12.0.1 can stall in GetPredictedValues() on target prediction tables.
	-- Use GetDamageAbsorbs() directly and let UnitGetTotalAbsorbs() handle fallback.
	if (not element.values.GetDamageAbsorbs) then
		return nil
	end
	local okAbsorb, absorb = API.TryCall(element.values.GetDamageAbsorbs, element.values)
	if (not okAbsorb or type(absorb) ~= "number" or (issecretvalue and issecretvalue(absorb))) then
		return nil
	end
	return absorb
end

local HideTargetAbsorbBarVisual = function(absorbBar)
	if (not absorbBar) then
		return
	end
	if (absorbBar.SetStatusBarColor) then
		absorbBar:SetStatusBarColor(0, 0, 0, 0)
	end
	if (absorbBar.SetAlpha) then
		absorbBar:SetAlpha(0)
	end
	if (absorbBar.Hide) then
		absorbBar:Hide()
	end
end

local GetTargetFrameConfig = function()
	return ns.GetConfig("TargetFrame")
end

local ResolveTargetTextAnchorFrame = function(self, key)
	if (not self or type(key) ~= "string" or key == "") then
		return nil
	end
	if (key == "HEALTHBACKDROP") then
		return self.Health and self.Health.Backdrop
	elseif (key == "HEALTH") then
		return self.Health
	elseif (key == "FRAME") then
		return self
	end
end

local ShouldHideTargetHealthValue = function()
	local config = GetTargetFrameConfig()
	return config and config.HideHealthValue
end

local ShouldHideTargetHealthAbsorb = function()
	local config = GetTargetFrameConfig()
	return config and config.HideHealthAbsorb
end

local ShouldShowTargetHealthPercent = function()
	-- Check profile DB first (user toggle from /az menu)
	local profile = TargetFrameMod and TargetFrameMod.db and TargetFrameMod.db.profile
	if profile and type(profile.showHealthPercent) == "boolean" then
		return profile.showHealthPercent
	end
	-- Fall back to layout config
	local config = GetTargetFrameConfig()
	if (not config) then
		return true
	end
	if (config.HideHealthValue) then
		return true
	end
	if (type(config.showHealthPercent) == "boolean") then
		return config.showHealthPercent
	end
	return true
end

local ShouldKeepTargetHealthPercentVisible = function()
	local config = GetTargetFrameConfig()
	return config and config.KeepHealthPercentVisible and ShouldShowTargetHealthPercent()
end

local UpdateTargetAbsorbState = function(element, unit, absorb, maxHealth)
	if (not element) then
		return
	end
	if (element.absorbBar) then
		HideTargetAbsorbBarVisual(element.absorbBar)
	end
	local SetOwnerSafeAbsorb = function(value)
		local ownerHealth = element.__owner and element.__owner.Health
		if (ownerHealth) then
			ownerHealth.safeAbsorb = value
		end
	end
	if (ShouldHideTargetHealthAbsorb()) then
		SetOwnerSafeAbsorb(nil)
		return
	end
	local resolvedAbsorb = nil
	local hasKnownZero = false
	local apiTotalAbsorb = nil
	local calcAbsorb = GetAbsorbFromPredictionValues(element)
	if (calcAbsorb == nil) then
		calcAbsorb = GetSafeDamageAbsorbFromCalculator(element, unit)
	end
	if (type(calcAbsorb) == "number" and (not issecretvalue or not issecretvalue(calcAbsorb))) then
		if (calcAbsorb > 0) then
			resolvedAbsorb = calcAbsorb
		else
			hasKnownZero = true
		end
	elseif (absorb ~= nil) then
		if (type(absorb) == "number" and (not issecretvalue or not issecretvalue(absorb))) then
			if (absorb > 0) then
				resolvedAbsorb = absorb
			else
				hasKnownZero = true
			end
		end
	end
	if (resolvedAbsorb == nil and UnitGetTotalAbsorbs) then
		apiTotalAbsorb = UnitGetTotalAbsorbs(unit)
		if (type(apiTotalAbsorb) == "number" and (not issecretvalue or not issecretvalue(apiTotalAbsorb))) then
			if (apiTotalAbsorb > 0) then
				resolvedAbsorb = apiTotalAbsorb
			else
				hasKnownZero = true
			end
		end
	end
	if (type(resolvedAbsorb) == "number" and (not issecretvalue or not issecretvalue(resolvedAbsorb))) then
		if (resolvedAbsorb > 0) then
			SetOwnerSafeAbsorb(resolvedAbsorb)
		else
			SetOwnerSafeAbsorb(nil)
		end
	elseif (hasKnownZero) then
		SetOwnerSafeAbsorb(nil)
	else
		-- No reliable source for this update, clear to avoid stale values.
		SetOwnerSafeAbsorb(nil)
	end
	local owner = element.__owner
	local ownerHealth = owner and owner.Health
	EmitAbsorbStateDebug(owner, unit,
		"State(Target) unit=%s calc=%s callback=%s apiTotal=%s resolved=%s knownZero=%s finalSafe=%s",
		unit,
		calcAbsorb,
		absorb,
		apiTotalAbsorb,
		resolvedAbsorb,
		hasKnownZero and true or false,
		ownerHealth and ownerHealth.safeAbsorb or nil)
end

local HealPredict_PostUpdate = function(element, unit, myIncomingHeal, otherIncomingHeal, absorb, healAbsorb, hasOverAbsorb, hasOverHealAbsorb, curHealth, maxHealth)
	UpdateTargetAbsorbState(element, unit, absorb, maxHealth)
	-- Target fake health-fill mode:
	-- disable prediction overlays to avoid ghost/light duplicate bar rendering.
	if (true) then
		ns.API.HidePrediction(element)
		return
	end

	if (_G.__AzeriteUI_DISABLE_HEALTH_PREDICTION) then
		ns.API.HidePrediction(element)
		return
	end
	if (ns.API.ShouldSkipPrediction(element, myIncomingHeal, otherIncomingHeal, absorb, healAbsorb, hasOverAbsorb, hasOverHealAbsorb, curHealth, maxHealth)) then
		return
	end

	-- WoW 12.0: Sanitize secret values first
	if issecretvalue(myIncomingHeal) then myIncomingHeal = 0 end
	if issecretvalue(otherIncomingHeal) then otherIncomingHeal = 0 end
	if issecretvalue(absorb) then absorb = 0 end
	if issecretvalue(healAbsorb) then healAbsorb = 0 end
	myIncomingHeal = tonumber(myIncomingHeal) or 0
	otherIncomingHeal = tonumber(otherIncomingHeal) or 0
	healAbsorb = tonumber(healAbsorb) or 0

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

		if (growth == "RIGHT") then

			if (change > 0) then
				element:ClearAllPoints()
				element:SetPoint("BOTTOMLEFT", previewTexture, "BOTTOMRIGHT", 0, 0)
				element:SetSize(change*previewWidth, previewHeight)
				element:SetTexCoord(curHealth/maxHealth, curHealth/maxHealth + change, 0, 1)
				element:SetVertexColor(0, .7, 0, .25)
				element:Show()

			elseif (change < 0) then
				element:ClearAllPoints()
				element:SetPoint("BOTTOMRIGHT", previewTexture, "BOTTOMRIGHT", 0, 0)
				element:SetSize((-change)*previewWidth, previewHeight)
				element:SetTexCoord(curHealth/maxHealth, curHealth/maxHealth + change, 0, 1)
				element:SetVertexColor(.5, 0, 0, .75)
				element:Show()

			else
				element:Hide()
			end

		elseif (growth == "LEFT") then

			if (change > 0) then
				element:ClearAllPoints()
				element:SetPoint("TOPRIGHT", previewTexture, "TOPLEFT", 0, 0)
				element:SetSize(change*previewWidth, previewHeight)
				element:SetTexCoord(1 - (1 - (curHealth/maxHealth + change)), 1 - (1 - curHealth/maxHealth), 0, 1)
				element:SetVertexColor(0, .7, 0, .25)
				element:Show()

			elseif (change < 0) then
				element:ClearAllPoints()
				element:SetPoint("TOPLEFT", previewTexture, "TOPLEFT", 0, 0)
				element:SetSize((-change)*previewWidth, previewHeight)
				element:SetTexCoord(1 - (1 - (curHealth/maxHealth + change)), 1 - (1 - curHealth/maxHealth), 0, 1)
				element:SetVertexColor(.5, 0, 0, .75)
				element:Show()

			else
				element:Hide()
			end
		end
	else
		element:Hide()
	end

	if (ns.API.DEBUG_HEALTH_CHAT) then
		local owner = element and element.__owner
		local now = (GetTimePreciseSec and GetTimePreciseSec()) or GetTime()
		local last = owner and owner.__AzeriteUI_LastPredictionDebug or 0
		if ((now - last) > 0.2) then
			if (owner) then
				owner.__AzeriteUI_LastPredictionDebug = now
			end
			ns.API.DebugPrintf("Health", 3, "Predict(Target) unit=%s show=%s change=%s cur=%s max=%s incoming=%s absorb=%s",
				tostring(unit),
				tostring(showPrediction and true or false),
				tostring(change),
				tostring(curHealth),
				tostring(maxHealth),
				tostring(allIncomingHeal),
				tostring(healAbsorb))
		end
	end

end

local TARGET_POWER_TYPE_TOKENS = {
	[0] = "MANA",
	[1] = "RAGE",
	[2] = "FOCUS",
	[3] = "ENERGY",
	[4] = "COMBO_POINTS",
	[5] = "RUNES",
	[6] = "RUNIC_POWER",
	[7] = "SOUL_SHARDS",
	[8] = "LUNAR_POWER",
	[9] = "HOLY_POWER",
	[10] = "ALTERNATE",
	[11] = "MAELSTROM",
	[12] = "CHI",
	[13] = "INSANITY",
	[16] = "ARCANE_CHARGES",
	[17] = "FURY",
	[18] = "PAIN",
	[19] = "ESSENCE"
}

local GetTargetPowerToken = function(element, unit)
	local powerType = element and element.displayType
	if (type(powerType) ~= "number" or (issecretvalue and issecretvalue(powerType))) then
		powerType = nil
	end
	local token = powerType and TARGET_POWER_TYPE_TOKENS[powerType]
	if (not token) then
		local primaryType, primaryToken = UnitPowerType(unit)
		if (type(primaryType) == "number" and (not issecretvalue or not issecretvalue(primaryType))) then
			powerType = primaryType
			token = TARGET_POWER_TYPE_TOKENS[primaryType]
		end
		if (not token and type(primaryToken) == "string" and (not issecretvalue or not issecretvalue(primaryToken))) then
			token = primaryToken
		end
	end
	return token, powerType
end

-- Use custom colors for our power crystal. Does not apply to Wrath.
local Power_UpdateColor = function(self, event, unit)
	if (self.unit ~= unit) then return end

	local element = self.Power
	local pToken, powerType = GetTargetPowerToken(element, unit)
	if (pToken) then
		local db = ns.GetConfig("TargetFrame")
		local color = db.PowerBarColors[pToken] or Colors.power[pToken] or (powerType and Colors.power[powerType])
		if (color) then
			element:SetStatusBarColor(unpack(color))
		end
	end
end

-- Hide power crystal when no power exists.
local ShouldShowTargetPowerValue = function()
	local profile = TargetFrameMod and TargetFrameMod.db and TargetFrameMod.db.profile
	if (not profile) then
		return true
	end
	return profile.showPowerValue ~= false
end

local GetTargetPowerValueFormat = function(profile)
	local formatMode = profile and profile.PowerValueFormat
	if (formatMode == "percent" or formatMode == "full" or formatMode == "shortpercent" or formatMode == "short") then
		return formatMode
	end
	if (profile and profile.powerValueUsePercent) then
		return "percent"
	end
	if (profile and profile.powerValueUseFull) then
		return "full"
	end
	return "short"
end

local GetTargetPowerUnit = function(frame)
	if (frame and type(frame.unit) == "string" and frame.unit ~= "") then
		return frame.unit
	end
	return "target"
end

local GetFormattedTargetPowerValue = function(element, useFull)
	if (not element or not element.Value) then
		return nil
	end
	local owner = element.__owner
	local unit = GetTargetPowerUnit(owner)
	local displayType = element.displayType
	if (type(displayType) ~= "number") then
		displayType = UnitPowerType(unit)
	end

	local rawCur = UnitPower(unit, displayType)
	local formatter = useFull and BreakUpLargeNumbers or AbbreviateNumbers
	if (type(formatter) == "function") then
		local ok, formatted = API.TryCall(formatter, rawCur)
		local formattedType = type(formatted)
		if (ok and (formattedType == "string" or formattedType == "number")) then
			return formatted
		end
	end

	local safeCur = element.safeCur or element.cur
	if (type(safeCur) ~= "number" or (issecretvalue and issecretvalue(safeCur))) then
		return nil
	end
	if (safeCur < 0) then
		safeCur = 0
	end
	if (type(formatter) == "function") then
		local ok, formatted = API.TryCall(formatter, safeCur)
		local formattedType = type(formatted)
		if (ok and (formattedType == "string" or formattedType == "number")) then
			return formatted
		end
	end
	return nil
end

local GetTargetRawPowerPercent = function(element)
	if (not element) then
		return nil
	end
	local owner = element.__owner
	local unit = GetTargetPowerUnit(owner)
	local displayType = element.displayType
	if (type(displayType) ~= "number") then
		displayType = UnitPowerType(unit)
	end
	local percent = nil
	if (UnitPowerPercent) then
		local ok, value
		if (CurveConstants and CurveConstants.ScaleTo100) then
			ok, value = API.TryCall(UnitPowerPercent, unit, displayType, true, CurveConstants.ScaleTo100)
		else
			ok, value = API.TryCall(UnitPowerPercent, unit, displayType)
		end
		if (ok) then
			percent = value
		end
	end
	if (type(percent) == "number" and issecretvalue and issecretvalue(percent)) then
		return percent
	end
	if (type(percent) ~= "number") then
		local cur = element.safeCur or element.cur
		local max = element.safeMax or element.max
		if (type(cur) == "number" and type(max) == "number" and max > 0
			and (not issecretvalue or (not issecretvalue(cur) and not issecretvalue(max)))) then
			percent = math_floor(((cur / max) * 100) + 0.5)
		end
	end
	if (type(percent) ~= "number") then
		return nil
	end
	if (percent < 0) then
		percent = 0
	elseif (percent > 100) then
		percent = 100
	end
	return percent
end

local HasTargetPowerDisplayValue = function(value)
	local valueType = type(value)
	return valueType == "string" or valueType == "number"
end

local GetTargetPowerValueAlpha = function()
	local config = ns.GetConfig("TargetFrame")
	local alpha = config and config.PowerValueAlpha
	if (type(alpha) == "number") then
		if (alpha > 1) then
			alpha = alpha / 100
		end
		if (alpha < 0) then
			return 0
		elseif (alpha > 1) then
			return 1
		end
		return alpha
	end
	if (ns.UnitFrame and ns.UnitFrame.GetPowerValueAlpha) then
		return ns.UnitFrame.GetPowerValueAlpha("target")
	end
	return .75
end

UpdateTargetHealthPercentTag = function(frame)
	if (not frame or not frame.Health or not frame.Health.Percent or not frame.Health.Percent.UpdateTag) then
		return
	end
	API.SafeCall("Target.HealthPercent.UpdateTag", frame.Health.Percent.UpdateTag, frame.Health.Percent)
end

local UpdateTargetPowerValueText = function(frame)
	if (not frame or not frame.Power or not frame.Power.Value) then
		return
	end
	local element = frame.Power
	local powerValue = element.Value
	local profile = TargetFrameMod and TargetFrameMod.db and TargetFrameMod.db.profile
	local formatMode = GetTargetPowerValueFormat(profile)
	if (frame.Untag and powerValue.__AzeriteUI_PowerValueTag) then
		frame:Untag(powerValue)
		powerValue.__AzeriteUI_PowerValueTag = nil
	end

	local shortText = GetFormattedTargetPowerValue(element, false)
	local fullText = GetFormattedTargetPowerValue(element, true)
	local rawPercent = GetTargetRawPowerPercent(element)
	local hasValue = false
	local hasShortText = HasTargetPowerDisplayValue(shortText)
	local hasFullText = HasTargetPowerDisplayValue(fullText)
	local hasPercent = HasTargetPowerDisplayValue(rawPercent)

	if (formatMode == "percent") then
		if (hasPercent and powerValue.SetFormattedText) then
			hasValue = API.SafeCall("Target.PowerValue.SetFormattedText", powerValue.SetFormattedText, powerValue, "%d%%", rawPercent)
		end
	elseif (formatMode == "full") then
		if (hasFullText and powerValue.SetFormattedText) then
			hasValue = API.SafeCall("Target.PowerValue.SetFormattedText", powerValue.SetFormattedText, powerValue, "%s", fullText)
		end
	elseif (formatMode == "shortpercent") then
		if (hasShortText and hasPercent and powerValue.SetFormattedText) then
			hasValue = API.SafeCall("Target.PowerValue.SetFormattedText", powerValue.SetFormattedText, powerValue, "%s |cff888888(|r%d%%|cff888888)|r", shortText, rawPercent)
		elseif (hasShortText and powerValue.SetFormattedText) then
			hasValue = API.SafeCall("Target.PowerValue.SetFormattedText", powerValue.SetFormattedText, powerValue, "%s", shortText)
		elseif (hasPercent and powerValue.SetFormattedText) then
			hasValue = API.SafeCall("Target.PowerValue.SetFormattedText", powerValue.SetFormattedText, powerValue, "%d%%", rawPercent)
		end
	else
		if (hasShortText and powerValue.SetFormattedText) then
			hasValue = API.SafeCall("Target.PowerValue.SetFormattedText", powerValue.SetFormattedText, powerValue, "%s", shortText)
		end
	end
	if (not hasValue and powerValue.SetText) then
		API.SafeCall("Target.PowerValue.SetText", powerValue.SetText, powerValue, "")
	end
	if (powerValue.SetAlpha) then
		powerValue:SetAlpha(hasValue and GetTargetPowerValueAlpha() or 0)
	end
end

local Power_UpdateVisibility = function(element, unit, cur, min, max)
	element.__AzeriteUI_KeepValueVisible = false

	-- WoW 12.0: Sanitize secret values before comparison
	local curIsSecret = (issecretvalue and issecretvalue(cur)) and true or false
	local maxIsSecret = (issecretvalue and issecretvalue(max)) and true or false
	if (curIsSecret) then
		if (type(element.safeCur) ~= "number") then
			element.safeCur = 0
		end
		cur = element.safeCur
	else
		element.safeCur = cur
	end
	if (maxIsSecret) then
		if (type(element.safeMax) ~= "number" or element.safeMax == 0) then
			element.safeMax = 1
		end
		max = element.safeMax
	else
		element.safeMax = max
	end
	
	local noUsablePool = (not curIsSecret and not maxIsSecret)
		and ((type(max) ~= "number") or (max <= 0) or (type(cur) ~= "number"))
	local config = ns.GetConfig("TargetFrame")
	local hideZeroPower = config and config.HideZeroPower
	local zeroPower = (not curIsSecret and not maxIsSecret)
		and (type(max) == "number") and (type(cur) == "number")
		and (max > 0) and (cur <= 0)
	if (UnitIsDeadOrGhost(unit) or not UnitIsConnected(unit) or noUsablePool or (hideZeroPower and zeroPower)) then
		element:Hide()
		if (element.Backdrop) then
			element.Backdrop:Hide()
		end
		if (element.Value) then
			element.Value:Hide()
		end
	else
		element:Show()
		if (element.Backdrop) then
			element.Backdrop:Show()
		end
		local showPowerValue = ShouldShowTargetPowerValue()
		element.__AzeriteUI_KeepValueVisible = showPowerValue
		if (element.Value) then
			if (showPowerValue) then
				element.Value:Show()
			else
				element.Value:Hide()
			end
		end
	end
	if (element.Value and element.__owner) then
		UpdateTargetPowerValueText(element.__owner)
	end
end

local EnsureTargetPortraitFallbackTexture = function(element)
	if (not element) then
		return nil
	end
	if (not element.fallback2DFrame) then
		local parent = element.fallbackParent or element:GetParent() or element
		local frame = CreateFrame("Frame", nil, parent)
		frame:SetAllPoints(element)
		if (element.GetFrameLevel and frame.SetFrameLevel) then
			local level = element:GetFrameLevel()
			if (type(level) == "number") then
				frame:SetFrameLevel(level)
			end
		end
		frame:Hide()
		element.fallback2DFrame = frame
	end
	if (not element.fallback2DTexture) then
		element.fallback2DTexture = element.fallback2DFrame:CreateTexture(nil, "ARTWORK", nil, 0)
		element.fallback2DTexture:SetDrawLayer("ARTWORK")
		element.fallback2DTexture:SetAllPoints()
		element.fallback2DTexture:SetTexCoord(.1, .9, .1, .9)
	end
	return element.fallback2DTexture
end

local ShowTargetPortraitFallback = function(element, unit)
	if (not element) then
		return
	end
	element:ClearModel()
	element.__AzeriteUI_UsingCreaturePortrait = nil
	local fallback = EnsureTargetPortraitFallbackTexture(element)
	if (fallback) then
		local ok = false
		if (type(SetPortraitTexture) == "function") then
			ok = API.SafeCall("Target.Portrait.SetPortraitTexture", SetPortraitTexture, fallback, unit)
		end
		if (ok) then
			fallback:Show()
			if (element.fallback2DFrame) then
				element.fallback2DFrame:Show()
			end
			element.__AzeriteUI_Using2DPortraitFallback = true
		else
			fallback:Hide()
			if (element.fallback2DFrame) then
				element.fallback2DFrame:Hide()
			end
			element.__AzeriteUI_Using2DPortraitFallback = nil
		end
	end
end

local HideTargetPortraitFallback = function(element)
	if (element and element.fallback2DTexture) then
		element.fallback2DTexture:Hide()
	end
	if (element and element.fallback2DFrame) then
		element.fallback2DFrame:Hide()
	end
	if (element) then
		element.__AzeriteUI_Using2DPortraitFallback = nil
	end
end

local IsTargetPortraitSecretValue = function(value)
	if (type(issecretvalue) ~= "function") then
		return false
	end
	return issecretvalue(value) == true
end

local IsTargetPortraitModelReady = function(unit)
	if (type(IsUnitModelReadyForUI) ~= "function") then
		return true
	end
	local ok, isReady = API.TryCall(IsUnitModelReadyForUI, unit)
	if (not ok or IsTargetPortraitSecretValue(isReady)) then
		return false
	end
	return isReady == true
end

local ShouldUseTargetPortraitFallback = function(unit)
	return not IsTargetPortraitModelReady(unit)
end

local GetTargetPortraitCreatureID = function(unit)
	if (type(UnitGUID) ~= "function" or type(unit) ~= "string" or unit == "") then
		return nil
	end
	local ok, guid = API.TryCall(UnitGUID, unit)
	if (not ok or IsTargetPortraitSecretValue(guid) or type(guid) ~= "string" or guid == "") then
		return nil
	end
	local guidType, npcID = string_match(guid, "^([^-]+)%-[^-]*%-[^-]*%-[^-]*%-[^-]*%-(%d+)")
	if (guidType ~= "Creature" and guidType ~= "Vehicle" and guidType ~= "Pet") then
		return nil
	end
	return tonumber(npcID)
end

local CanSetTargetPortraitModel = function(element, unit)
	if (not element or type(unit) ~= "string" or unit == "") then
		return false
	end
	if (ShouldUseTargetPortraitFallback(unit)) then
		return false
	end
	if (type(element.CanSetUnit) == "function") then
		local ok, canSetUnit = API.TryCall(element.CanSetUnit, element, unit)
		if (not ok or IsTargetPortraitSecretValue(canSetUnit) or canSetUnit == false) then
			return false
		end
	end
	return type(element.SetUnit) == "function"
end

local TrySetTargetPortraitModel = function(element, unit)
	if (not CanSetTargetPortraitModel(element, unit)) then
		return false
	end
	element:SetCamDistanceScale(element.distanceScale or 1)
	element:SetPortraitZoom(1)
	element:SetPosition(element.positionX or 0, element.positionY or 0, element.positionZ or 0)
	element:SetRotation(element.rotation and math.rad(element.rotation) or 0)
	element:ClearModel()
	local ok, success = API.SafeCall("Target.Portrait.SetUnit", element.SetUnit, element, unit)
	if (not ok or success == false) then
		element:ClearModel()
		return false
	end
	if (type(element.GetDisplayInfo) == "function" and success ~= true) then
		local okDisplay, displayID = API.TryCall(element.GetDisplayInfo, element)
		if (not okDisplay or IsTargetPortraitSecretValue(displayID) or type(displayID) ~= "number" or displayID <= 0) then
			element:ClearModel()
			return false
		end
	end
	return true
end

local TrySetTargetPortraitCreatureModel = function(element, unit)
	if (not element or type(element.SetCreature) ~= "function") then
		return false
	end
	local creatureID = GetTargetPortraitCreatureID(unit)
	if (type(creatureID) ~= "number" or creatureID <= 0) then
		return false
	end
	element:SetCamDistanceScale(element.distanceScale or 1)
	element:SetPortraitZoom(1)
	element:SetPosition(element.positionX or 0, element.positionY or 0, element.positionZ or 0)
	element:SetRotation(element.rotation and math.rad(element.rotation) or 0)
	element:ClearModel()
	local ok = API.SafeCall("Target.Portrait.SetCreature", element.SetCreature, element, creatureID)
	if (not ok) then
		element:ClearModel()
		return false
	end
	element.__AzeriteUI_UsingCreaturePortrait = creatureID
	return true
end

-- Make the portrait look better for offline, invisible, or model-restricted units.
local Portrait_PostUpdate = function(element, unit, hasStateChanged)
	if (not element.state) then
		ShowTargetPortraitFallback(element, unit)
	elseif (TrySetTargetPortraitModel(element, unit)) then
		HideTargetPortraitFallback(element)
		element.__AzeriteUI_UsingCreaturePortrait = nil
	elseif (TrySetTargetPortraitCreatureModel(element, unit)) then
		HideTargetPortraitFallback(element)
	else
		element.__AzeriteUI_UsingCreaturePortrait = nil
		ShowTargetPortraitFallback(element, unit)
	end
	API.RefreshPortraitModelAlpha(element)
end

-- Toggle cast text and castbar interrupt coloring.
local SyncTargetCastVisualState
local ShouldColorTargetSpellTextByState = function()
	return ns.UnitFrame and ns.UnitFrame.ShouldColorCastSpellTextByState and ns.UnitFrame.ShouldColorCastSpellTextByState() or false
end

local ShouldColorTargetCastBarByInterruptState = function()
	return IsTargetCastBarInterruptColorEnabled()
end

local GetTargetCurrentNotInterruptible = function(cast)
	local unit = cast.__owner and cast.__owner.unit
	if (type(unit) ~= "string" or unit == "" or not (cast.casting or cast.channeling or cast.empowering)) then
		return nil
	end
	local channel = cast.channeling or cast.empowering
	local query = channel and UnitChannelInfo or UnitCastingInfo
	if (type(query) ~= "function") then return nil end
	-- SafeCallPacked retains pcall's success at index 1. Read the current raw
	-- flag, never oUF's cached/default false for a secret previous cast.
	local ok, results = API.SafeCallPacked("Target.CurrentCastInterruptible", query, unit)
	if (not ok or not results) then return nil end
	local flag = results[channel and 8 or 9]
	if (type(flag) == "boolean" and not (issecretvalue and issecretvalue(flag))) then
		return flag
	end
end

local SetTargetCastBaseColor = function(element, color)
	if (not element or type(color) ~= "table") then
		return
	end
	element:SetStatusBarColor(color[1], color[2], color[3], color[4] or 1)
	element.__AzeriteUI_InterruptCastState = "base"
end

local Cast_RefreshInterruptVisuals = function(element)
	if (not element or not element.Text) then
		return
	end

	local baseTextColor = element.Text.color
	if (type(baseTextColor) == "table") then
		if (ShouldColorTargetSpellTextByState()) then
			local textColor = ns.API.GetInterruptCastColor(element, baseTextColor)
			if (type(textColor) == "table") then
				element.Text:SetTextColor(unpack(textColor))
			end
		else
			element.Text:SetTextColor(unpack(baseTextColor))
		end
	end

	local baseBarColor = element.color or baseTextColor
	if (type(baseBarColor) == "table") then
		local notInterruptible
		if (ShouldColorTargetCastBarByInterruptState()) then
			notInterruptible = GetTargetCurrentNotInterruptible(element)
		end
		if (type(notInterruptible) == "boolean") then
			ns.API.ApplyInterruptCastBarColor(element, baseBarColor, nil, nil, notInterruptible)
		else
			SetTargetCastBaseColor(element, baseBarColor)
		end
		ApplyTargetNativeCastVertexColor(element)
		ApplyTargetFakeCastVertexColor(element)
	end
end

local Cast_PostCastInterruptible = function(element, unit)
	ns.API.UpdateInterruptCastBarRefresh(element, Cast_RefreshInterruptVisuals, "target_interruptible")
	SyncTargetCastVisualState(element)
end

GetTargetCastTimerPayload = function(cast)
	if (not cast or not cast.GetTimerDuration) then
		return nil
	end
	local okPayload, payload = API.TryCall(cast.GetTimerDuration, cast)
	if (not okPayload) then
		return nil
	end
	return payload
end

SyncTargetCastVisualState = function(cast, explicitPercent)
	if (not cast) then
		return false
	end
	HideTargetNativeCastVisuals(cast)
	local timerPayload = GetTargetCastTimerPayload(cast)
	local preferTimerDriver = ShouldPreferTimerDriverForTargetCast(cast)
	if (preferTimerDriver and ApplyTargetNativeCastVisualFromTimer(cast, timerPayload, "sync_timer_native")) then
		UpdateTargetBarSpark(cast, nil)
		return true
	end
	local resolvedPercent, resolvedSource = ResolveTargetCastPercent(cast, explicitPercent, timerPayload)
	local updated = UpdateTargetFakeCastFill(cast, resolvedPercent, resolvedSource)
	if (not updated) then
		ShowTargetIdleCastFakeFill(cast, resolvedSource)
	end
	UpdateTargetBarSpark(cast, resolvedPercent)
	return updated
end

local Cast_PostUpdateVisual = function(element, unit)
	HideTargetNativeCastVisuals(element)
	UpdateTargetBarSpark(element, nil)
	ns.API.UpdateInterruptCastBarRefresh(element, Cast_RefreshInterruptVisuals, "target_postcast")
end

-- Who your target's cast is aimed at, under the castbar, in the class colour (peer audit
-- item "target castbar names its cast target"). The same calls as the nameplate castbar
-- (NamePlates/Castbar.lua NamePlate_ApplyCastTargetName) and Blizzard's CastingBarFrame
-- UpdateTargetNameText: the name and class may be secret, so they only reach SetText and
-- SetTextColor, never a test. /az -> Unit Frames -> Target -> Show who the cast is aimed at.
local CastTarget_Clear = function(element)
	local text = element and element.TargetText
	if (text) then text:SetText("") end
end

local CastTarget_Apply = function(element, unit)
	local text = element and element.TargetText
	if (not text) then return end
	text:SetText("")
	local profile = TargetFrameMod.db and TargetFrameMod.db.profile
	if (profile and profile.showCastTarget == false) then return end
	if (type(UnitSpellTargetName) ~= "function") then return end
	unit = unit or "target"
	-- Not documented as secret; Blizzard tests it the same way.
	if (type(UnitShouldDisplaySpellTargetName) == "function") then
		local okShow, show = API.TryCall(UnitShouldDisplaySpellTargetName, unit)
		if (not okShow) then return end
		if (not (issecretvalue and issecretvalue(show)) and show ~= true) then return end
	end
	local okName, name = API.TryCall(UnitSpellTargetName, unit)
	if (not okName) then return end
	if (not (issecretvalue and issecretvalue(name)) and type(name) ~= "string") then return end
	text:SetText(name)
	local base = text.color
	if (base) then text:SetTextColor(base[1], base[2], base[3], base[4] or 1) end
	if (type(UnitSpellTargetClass) ~= "function" or not (C_ClassColor and C_ClassColor.GetClassColor)) then return end
	local okClass, classFile = API.TryCall(UnitSpellTargetClass, unit)
	if (not okClass) then return end
	if (not (issecretvalue and issecretvalue(classFile)) and type(classFile) ~= "string") then return end
	API.TryCall(function()
		local color = C_ClassColor.GetClassColor(classFile)
		if (color) then
			local r, g, b = color:GetRGB()
			text:SetTextColor(r, g, b, 1)
		end
	end)
end

local Cast_PostStartVisual = function(element, unit)
	Cast_PostUpdateVisual(element, unit)
	CastTarget_Apply(element, unit)
end

local Cast_PostEndVisual = function(element, unit)
	Cast_PostUpdateVisual(element, unit)
	CastTarget_Clear(element)
end

local GetTargetCastRemainingFromPayload = function(durationPayload)
	if (type(durationPayload) == "number") then
		if (IsSafeNumber(durationPayload)) then
			return durationPayload
		end
	elseif (durationPayload and durationPayload.GetRemainingDuration) then
		local okRemaining, value = API.TryCall(durationPayload.GetRemainingDuration, durationPayload)
		if (okRemaining and IsSafeNumber(value)) then
			return value
		end
	end
	return nil
end

local UpdateTargetLiveCastFakeFill = function(element, durationPayload)
	if (durationPayload == nil) then
		durationPayload = GetTargetCastTimerPayload(element)
	end
	local preferTimerDriver = ShouldPreferTimerDriverForTargetCast(element)
	if (preferTimerDriver and ApplyTargetNativeCastVisualFromTimer(element, durationPayload, "live_update_timer_native")) then
		return
	end
	local resolvedPercent, resolvedSource = ResolveTargetCastPercent(element, nil, durationPayload)
	if (type(resolvedPercent) == "number") then
		UpdateTargetFakeCastFill(element, resolvedPercent, resolvedSource)
		return
	end

	-- Avoid wiping a valid live crop on transient pending ticks.
	if (element
		and element.__AzeriteUI_CastFakePath == "live"
		and type(element.__AzeriteUI_CastFakePercent) == "number") then
		element.__AzeriteUI_CastCropSource = resolvedSource or "pending_keep_live"
		return
	end

	ShowTargetIdleCastFakeFill(element, resolvedSource or "duration_callback_pending")
end

local Cast_CustomTimeText = function(element, durationPayload)
	UpdateTargetLiveCastFakeFill(element, durationPayload)
	if (not element.Time) then
		return
	end
	local remaining = GetTargetCastRemainingFromPayload(durationPayload)
	if (type(remaining) == "number") then
		element.Time:SetFormattedText('%.1f', remaining)
	else
		element.Time:SetText("")
	end
end

local Cast_CustomDelayText = function(element, durationPayload)
	UpdateTargetLiveCastFakeFill(element, durationPayload)
	if (not element.Time) then
		return
	end
	local remaining = GetTargetCastRemainingFromPayload(durationPayload)
	if (type(remaining) == "number") then
		element.Time:SetFormattedText('%.1f|cffff0000%s%.2f|r', remaining, element.channeling and '-' or '+', element.delay or 0)
	else
		element.Time:SetText("")
	end
end

-- Toggle cast info and health info when castbar is visible.
local Cast_UpdateTexts = function(element)
	local health = element.__owner.Health
	local currentStyle = element.__owner.currentStyle
	local healthValue = health and health.Value
	local healthPercent = health and health.Percent
	local hideHealthValue = ShouldHideTargetHealthValue()
	local showHealthPercent = ShouldShowTargetHealthPercent()
	local keepHealthPercentVisible = ShouldKeepTargetHealthPercentVisible()

	if (hideHealthValue or keepHealthPercentVisible) then
		if (element:IsShown()) then
			element.Text:Show()
			element.Time:Show()
		else
			element.Text:Hide()
			element.Time:Hide()
		end
		if (healthValue) then
			healthValue:Hide()
		end
		if (healthPercent) then
			if ((not element:IsShown()) and showHealthPercent) then
				healthPercent:Show()
			else
				healthPercent:Hide()
			end
		end
		UpdateTargetHealthPercentTag(element.__owner)
		return
	end

	if (currentStyle == "Critter") then
		element.Text:Hide()
		element.Time:Hide()
		if (healthValue) then
			healthValue:Hide()
		end
		if (healthPercent) then
			healthPercent:Hide()
		end
	elseif (element:IsShown()) then
		element.Text:Show()
		element.Time:Show()
		if (healthValue) then
			healthValue:Hide()
		end
		if (healthPercent) then
			healthPercent:Hide()
		end
	else
		element.Text:Hide()
		element.Time:Hide()
		if (healthValue) then
			healthValue:Show()
		end
		if (healthPercent) then
			if (showHealthPercent) then
				healthPercent:Show()
			else
				healthPercent:Hide()
			end
		end
	end
end

-- Update NPC classification badge for rares, elites and bosses.
local Classification_Update = function(self, event, unit, ...)
	if (unit and unit ~= self.unit) then return end

	local element = self.Classification
	unit = unit or self.unit

	if (UnitIsPlayer(unit)) then
		return element:Hide()
	end
	-- Extended states are opt-in. They put a badge on units that previously had
	-- none, which is every ordinary mob in the world, so the default stays exactly
	-- as it was: boss, elite and rare only.
	local extended = TargetFrameMod.db and TargetFrameMod.db.profile
		and TargetFrameMod.db.profile.showExtendedClassification

	if (extended and element.deadTexture and UnitIsDeadOrGhost(unit)) then
		element:SetTexture(element.deadTexture)
		return element:Show()
	end

	local l = UnitEffectiveLevel(unit)
	local isUnknownLevel = (l and l < 1) and true or false
	local c = isUnknownLevel and "worldboss" or UnitClassification(unit)
	if (c == "boss" or c == "worldboss") then
		-- A level-?? target and a tagged encounter boss are not the same thing, and
		-- the skull is the long-standing signal for the first. Only used in extended
		-- mode; otherwise both keep the boss badge they have always had.
		if (extended and isUnknownLevel and element.unknownTexture) then
			element:SetTexture(element.unknownTexture)
		else
			element:SetTexture(element.bossTexture)
		end
		element:Show()

	elseif (c == "elite") then
		element:SetTexture(element.eliteTexture)
		element:Show()

	elseif (c == "rare" or c == "rareelite") then
		element:SetTexture(element.rareTexture)
		element:Show()

	elseif (extended and element.genericTexture) then
		element:SetTexture(element.genericTexture)
		element:Show()
	else
		element:Hide()
	end
end

-- Toggle name size based on ToT visibility
local Name_PostUpdate = function(self)
	local name = self.Name
	if (not name) then return end

	if (UnitExists("targettarget")
		and not ns.API.SafeUnitIsUnit("targettarget", "target")
		and not ns.API.SafeUnitIsUnit("targettarget", "player")) then
		if (not name.usingSmallWidth) then
			name.usingSmallWidth = true
			self:Untag(name)
			--self:Tag(name, prefix("[*:Name(30,true,nil,true)]"))
			self:Tag(name, prefix("[*:Name(30,true,nil,nil,true)]")) -- maxChars, showLevel, showLevelLast, showFull, withSurname
		end
	else
		if (name.usingSmallWidth) then
			name.usingSmallWidth = nil
			self:Untag(name)
			self:Tag(name, prefix("[*:Name(64,true,nil,true,true)]"))
		end
	end
end

-- Update target indicator texture.
local TargetIndicator_Update = function(self, event, unit, ...)
	if (unit and unit ~= self.unit) then return end

	local element = self.TargetIndicator
	unit = unit or self.unit

	local target = unit .. "target"
	-- Guard UnitExists/UnitIsUnit against secret returns
	local targetExists = UnitExists(target)
	if (issecretvalue and issecretvalue(targetExists)) then targetExists = true end
	local isPlayerUnit = ns.API.SafeUnitIsUnit(unit, "player")
	if (not targetExists or isPlayerUnit) then
		return element:Hide()
	end

	local canAttack = UnitCanAttack("player", unit)
	if (issecretvalue and issecretvalue(canAttack)) then
		-- Fallback: use UnitReaction to determine hostility
		local reaction = UnitReaction("player", unit)
		if (type(reaction) == "number" and reaction <= 4) then
			canAttack = true
		else
			canAttack = false
		end
	end

	if (canAttack) then
		local targetsPlayer = ns.API.SafeUnitIsUnit(target, "player")
		local targetsPet = ns.API.SafeUnitIsUnit(target, "pet")
		if (targetsPlayer) then
			element:SetTexture(element.enemyTexture)
		elseif (targetsPet) then
			element:SetTexture(element.petTexture)
		else
			return element:Hide()
		end
	else
		local targetsPlayer = ns.API.SafeUnitIsUnit(target, "player")
		if (targetsPlayer) then
			element:SetTexture(element.friendTexture)
		else
			return element:Hide()
		end
	end

	element:Show()
end

local TargetIndicator_Start = function(self)
	local targetIndicator = self.TargetIndicator
	if (not targetIndicator.Ticker) then
		targetIndicator.Ticker = C_Timer.NewTicker(.1, function() TargetIndicator_Update(self) end)
	end
end

local TargetIndicator_Stop = function(self)
	local targetIndicator = self.TargetIndicator
	if (targetIndicator.Ticker) then
		targetIndicator.Ticker:Cancel()
		targetIndicator.Ticker = nil
		targetIndicator:Hide()
	end
end

-- Only show Horde/Alliance badges,
-- keep this hidding for rare-, elite- and boss NPCs.
local PvPIndicator_Override = function(self, event, unit)
	if (unit and unit ~= self.unit) then return end

	local element = self.PvPIndicator
	unit = unit or self.unit

	local l = UnitEffectiveLevel(unit)
	local c = UnitClassification(unit)
	if (not CanAccessTargetValue(l) or not CanAccessTargetValue(c)) then
		return element:Hide()
	end
	if (l and l < 1) then
		c = "worldboss"
	end
	if (c == "boss" or c == "worldboss" or c == "elite" or c == "rare") then
		return element:Hide()
	end

	local status
	local factionGroup = UnitFactionGroup(unit)
	if (not CanAccessTargetValue(factionGroup)) then
		return element:Hide()
	end
	factionGroup = factionGroup or "Neutral"
	if (factionGroup ~= "Neutral") then
		local isFreeForAll = UnitIsPVPFreeForAll(unit)
		if (not CanAccessTargetValue(isFreeForAll)) then
			return element:Hide()
		end
		if (not isFreeForAll) then
			local isPvP = UnitIsPVP(unit)
			if (not CanAccessTargetValue(isPvP)) then
				return element:Hide()
			end
			if (isPvP) then
				local isMercenary
				if (ns.IsRetail) then
					isMercenary = UnitIsMercenary(unit)
					if (not CanAccessTargetValue(isMercenary)) then
						return element:Hide()
					end
				end
				if (isMercenary) then
					if (factionGroup == "Horde") then
						factionGroup = "Alliance"
					elseif (factionGroup == "Alliance") then
						factionGroup = "Horde"
					end
				end
				status = factionGroup
			end
		end
	end

	if (status) then
		element:SetTexture(element[status])
		element:Show()
	else
		element:Hide()
	end
end

-- Update player frame based on player level.
-- The cast overlay's colour lives in three places here: the bar's own colour, cast.color
-- (Cast_RefreshInterruptVisuals' base) and the fake fill's alpha. Called by
-- ns.UnitFrame.ApplyCastOverlayColor at layout time and on option changes.
local ApplyTargetCastOverlayColor = function(cast, color)
	if (type(color) ~= "table") then
		return
	end
	cast.color = color
	cast:SetStatusBarColor(color[1] or 1, color[2] or 1, color[3] or 1, color[4] or 1)
	local alpha = color[4]
	if (type(alpha) ~= "number" or (issecretvalue and issecretvalue(alpha))) then
		alpha = 1
	end
	if (alpha < 0) then
		alpha = 0
	elseif (alpha > 1) then
		alpha = 1
	end
	cast.__AzeriteUI_FakeConfiguredAlpha = alpha
	if (cast:IsShown()) then
		Cast_RefreshInterruptVisuals(cast)
	end
end

local UnitFrame_UpdateTextures = function(self)
	local unit = self.unit
	if (not unit or not UnitExists(unit)) then
		return
	end

	local currentStyle = self.currentStyle
	local level = ns.API.SafeUnitIsUnit(unit, "player") and playerLevel or UnitEffectiveLevel(unit)
	local unitGUID = UnitGUID(unit)
	local cachedGUID = self.__AzeriteUI_TargetGUID
	local guidIsSecret = IsTargetPortraitSecretValue(unitGUID) or IsTargetPortraitSecretValue(cachedGUID)

	local key
	if (UnitIsPlayer(unit)) then
		key = ns.API.GetLevelTier(level)
	else
		local unitLevel = UnitLevel(unit)
		if ((type(issecretvalue) == "function") and issecretvalue(unitLevel)) then
			unitLevel = nil
		end
		local classification = UnitClassification(unit)
		if ((type(issecretvalue) == "function") and issecretvalue(classification)) then
			classification = nil
		end
		if (type(unitLevel) == "number" and unitLevel < 1 and not classification) then
			classification = "worldboss"
		end
		local isCritterType = ns.API.IsUnitCritterType(unit)
		local unitHealthMax = UnitHealthMax(unit)
		if ((type(issecretvalue) == "function") and issecretvalue(unitHealthMax)) then
			unitHealthMax = nil
		end
		local safeLevel = ns.API.GetSafeLevel(level)
		local lowHealthCritterLike = (type(unitHealthMax) == "number" and unitHealthMax > 0 and unitHealthMax <= 40 and safeLevel and safeLevel <= 2)

		if (not TargetFrameMod.db.profile.useStandardBossTexture) and IsTargetBossUnit(unit, unitLevel, classification) then
			key = "Boss"
		elseif (not TargetFrameMod.db.profile.useStandardCritterTexture) and (isCritterType or (lowHealthCritterLike and UnitCanAttack("player", unit)) or ((not ns.IsRetailContent) and (safeLevel == 1) and (type(unitHealthMax) == "number") and (unitHealthMax < 30))) then
			key = "Critter"
		else
			key = ns.API.GetLevelTier(level)
		end
	end

	self.currentStyle = key

	local rootConfig = ns.GetConfig("TargetFrame")
	local isFlipped = rootConfig.IsFlippedHorizontally
	local db = rootConfig[key]
	local profile = TargetFrameMod and TargetFrameMod.db and TargetFrameMod.db.profile or nil
	local healthLab = GetTargetHealthLabSettings(db, isFlipped)
	local powerBarPosition = db.PowerBarPosition or rootConfig.PowerBarPosition
	local powerBarSize = db.PowerBarSize or rootConfig.PowerBarSize
	local powerBackdropPosition = db.PowerBackdropPosition or rootConfig.PowerBackdropPosition
	local powerBackdropSize = db.PowerBackdropSize or rootConfig.PowerBackdropSize
	local powerValuePosition = db.PowerValuePosition or rootConfig.PowerValuePosition
	local powerBarAnchorFrameKey = (profile and profile.powerBarAnchorFrame) or "FRAME"
	local powerBackdropAnchorFrameKey = (profile and profile.powerBackdropAnchorFrame) or "POWER"
	local powerValueAnchorFrameKey = (profile and profile.powerValueAnchorFrame) or "POWER"
	local powerBarOffsetX = (profile and tonumber(profile.powerBarOffsetX)) or 0
	local powerBarOffsetY = (profile and tonumber(profile.powerBarOffsetY)) or 0
	local powerBackdropOffsetX = (profile and tonumber(profile.powerBackdropOffsetX)) or 0
	local powerBackdropOffsetY = (profile and tonumber(profile.powerBackdropOffsetY)) or 0
	local powerValueOffsetX = (profile and tonumber(profile.powerValueOffsetX)) or 0
	local powerValueOffsetY = (profile and tonumber(profile.powerValueOffsetY)) or 0
	local powerBarScaleX = ((profile and tonumber(profile.powerBarScaleX)) or 100) / 100
	local powerBarScaleY = ((profile and tonumber(profile.powerBarScaleY)) or 100) / 100
	local powerBackdropScaleX = ((profile and tonumber(profile.powerBackdropScaleX)) or 100) / 100
	local powerBackdropScaleY = ((profile and tonumber(profile.powerBackdropScaleY)) or 100) / 100
	local powerBarArtLayer = (profile and tonumber(profile.powerBarArtLayer)) or 0
	if (powerBarScaleX <= 0) then powerBarScaleX = 1 end
	if (powerBarScaleY <= 0) then powerBarScaleY = 1 end
	if (powerBackdropScaleX <= 0) then powerBackdropScaleX = 1 end
	if (powerBackdropScaleY <= 0) then powerBackdropScaleY = 1 end
	local healthLabSignature = table.concat({
		tostring(healthLab.orientation),
		tostring(healthLab.absorbOrientation),
		tostring(healthLab.castOffsetX), tostring(healthLab.castOffsetY), tostring(healthLab.castWidthScale), tostring(healthLab.castHeightScale), tostring(healthLab.castFollowsHealth),
		tostring(healthLab.castAnchorFrame),
		tostring((profile and tonumber(profile.healthBarOffsetX)) or 0),
		tostring((profile and tonumber(profile.healthBarOffsetY)) or 0),
		tostring((profile and tonumber(profile.healthBarScaleX)) or 100),
		tostring((profile and tonumber(profile.healthBarScaleY)) or 100),
		tostring((profile and tonumber(profile.bossHealthBarOffsetX)) or 0),
		tostring((profile and tonumber(profile.bossHealthBarOffsetY)) or 0),
		tostring((profile and tonumber(profile.bossHealthBarScaleX)) or 100),
		tostring((profile and tonumber(profile.bossHealthBarScaleY)) or 100),
		tostring((profile and tonumber(profile.critterHealthBarOffsetX)) or 0),
		tostring((profile and tonumber(profile.critterHealthBarOffsetY)) or 0),
		tostring((profile and tonumber(profile.critterHealthBarScaleX)) or 100),
		tostring((profile and tonumber(profile.critterHealthBarScaleY)) or 100),
		tostring((profile and tonumber(profile.castBarOffsetX)) or 0),
		tostring((profile and tonumber(profile.castBarOffsetY)) or 0),
		tostring((profile and tonumber(profile.castBarScaleX)) or 100),
		tostring((profile and tonumber(profile.castBarScaleY)) or 100),
		tostring((profile and profile.castBarFollowHealth) and true or false),
		tostring(ShouldUseTargetCastMirrorTexture()),
		tostring(GetTargetCastCropMode()),
		tostring(powerBarAnchorFrameKey), tostring(powerBackdropAnchorFrameKey), tostring(powerValueAnchorFrameKey),
		tostring(powerBarOffsetX), tostring(powerBarOffsetY),
		tostring(powerBackdropOffsetX), tostring(powerBackdropOffsetY),
		tostring(powerValueOffsetX), tostring(powerValueOffsetY),
		tostring(powerBarScaleX), tostring(powerBarScaleY),
		tostring(powerBackdropScaleX), tostring(powerBackdropScaleY),
		tostring(powerBarArtLayer),
		tostring((profile and profile.showHealthPercent) or ""),
		tostring((profile and profile.showName) or "")
	}, "|")
	-- Cache fast-path must include the current target GUID.
	-- Different units can share style/signature but still require
	-- per-target castbar/aura refresh when switching targets.
	if (key == currentStyle and self.__AzeriteUI_HealthLabSignature == healthLabSignature and (not guidIsSecret) and cachedGUID == unitGUID) then
		return
	end
	self.__AzeriteUI_HealthLabSignature = healthLabSignature
	if (guidIsSecret) then
		self.__AzeriteUI_TargetGUID = nil
	else
		self.__AzeriteUI_TargetGUID = unitGUID
	end

	local health = self.Health
	local healthBarOffsetX = (profile and tonumber(profile.healthBarOffsetX)) or 0
	local healthBarOffsetY = (profile and tonumber(profile.healthBarOffsetY)) or 0
	local healthBarScaleX = ((profile and tonumber(profile.healthBarScaleX)) or 100) / 100
	local healthBarScaleY = ((profile and tonumber(profile.healthBarScaleY)) or 100) / 100
	if (key == "Boss") then
		healthBarOffsetX = (profile and tonumber(profile.bossHealthBarOffsetX)) or 0
		healthBarOffsetY = (profile and tonumber(profile.bossHealthBarOffsetY)) or 0
		healthBarScaleX = ((profile and tonumber(profile.bossHealthBarScaleX)) or 100) / 100
		healthBarScaleY = ((profile and tonumber(profile.bossHealthBarScaleY)) or 100) / 100
	elseif (key == "Critter") then
		healthBarOffsetX = (profile and tonumber(profile.critterHealthBarOffsetX)) or 0
		healthBarOffsetY = (profile and tonumber(profile.critterHealthBarOffsetY)) or 0
		healthBarScaleX = ((profile and tonumber(profile.critterHealthBarScaleX)) or 100) / 100
		healthBarScaleY = ((profile and tonumber(profile.critterHealthBarScaleY)) or 100) / 100
	end
	if (healthBarScaleX <= 0) then healthBarScaleX = 1 end
	if (healthBarScaleY <= 0) then healthBarScaleY = 1 end
	health:ClearAllPoints()
	health:SetPoint(db.HealthBarPosition[1], (db.HealthBarPosition[2] or 0) + healthBarOffsetX, (db.HealthBarPosition[3] or 0) + healthBarOffsetY)
	health:SetSize(db.HealthBarSize[1] * healthBarScaleX, db.HealthBarSize[2] * healthBarScaleY)
	-- WoW 12.0: Only update if properties changed to prevent proxy flickering
	if (health._cachedTexture ~= db.HealthBarTexture) then
		health:SetStatusBarTexture(db.HealthBarTexture)
		health._cachedTexture = db.HealthBarTexture
	end
	health.__AzeriteUI_UseProductionNativeFill = true
	health.__AzeriteUI_KeepMirrorPercentOnNoSample = false
	health.__AzeriteUI_UseValueMirrorTexCoord = false
	local fakeFill = health.FakeFill
	if (fakeFill) then
		fakeFill:ClearAllPoints()
		local nativeTexture = health.GetStatusBarTexture and health:GetStatusBarTexture()
		if (nativeTexture) then
			fakeFill:SetAllPoints(nativeTexture)
		else
			fakeFill:SetAllPoints(health)
		end
		-- SyncTargetHealthVisualState below re-anchors it to the crop helper (SetTargetHealthCrop).
		if (health.__AzeriteUI_CropDriver) then health.__AzeriteUI_CropDriver.anchoredFill = nil end
		fakeFill:SetTexture(db.HealthBarTexture)
		fakeFill:SetTexCoord(GetTargetFillTexCoords(nil))
		fakeFill:SetAlpha(1)
		fakeFill:SetDrawLayer("ARTWORK", 1)
		local r, g, b, a = health:GetStatusBarColor()
		if (type(r) == "number" and type(g) == "number" and type(b) == "number") then
			fakeFill:SetVertexColor(r, g, b, 1)
		else
			fakeFill:SetVertexColor(1, 1, 1, 1)
		end
		HideTargetNativeHealthVisuals(health)
		SyncTargetHealthVisualState(health)
	end
	if (health._cachedOrientation ~= "HORIZONTAL") then
		health:SetOrientation("HORIZONTAL")
		health._cachedOrientation = "HORIZONTAL"
	end
	if (health._cachedReverseFill ~= true) then
		-- Keep the hidden native bar reversed so the fake texture inherits
		-- the correct right-to-left texture region from the statusbar.
		health:SetReverseFill(true)
		health._cachedReverseFill = true
	end
	if (health._cachedSparkMap ~= db.HealthBarSparkMap) then
		health:SetSparkMap(db.HealthBarSparkMap)
		health._cachedSparkMap = db.HealthBarSparkMap
	end
	UpdateTargetBarSparkSize(health)
	UpdateTargetBarSpark(health, nil)
	if (health._cachedFlipped ~= false) then
		health:SetFlippedHorizontally(false)
		health._cachedFlipped = false
		health.__AzeriteUI_BaseTexCoordLeft = nil
		health.__AzeriteUI_BaseTexCoordRight = nil
		health.__AzeriteUI_BaseTexCoordTop = nil
		health.__AzeriteUI_BaseTexCoordBottom = nil
	end
	local nativeTexture = health.GetStatusBarTexture and health:GetStatusBarTexture()
	if (nativeTexture and nativeTexture.SetAlpha) then
		nativeTexture:SetAlpha(0)
	end

	local healthPreview = self.Health.Preview
	if (healthPreview._cachedTexture ~= db.HealthBarTexture) then
		healthPreview:SetStatusBarTexture(db.HealthBarTexture)
		healthPreview._cachedTexture = db.HealthBarTexture
	end
	healthPreview.__AzeriteUI_UseValueMirrorTexCoord = false
	healthPreview:SetTexCoord(GetTargetFillTexCoords(nil))
	healthPreview:SetOrientation("HORIZONTAL")
	healthPreview:SetReverseFill(true)
	healthPreview:SetFlippedHorizontally(false)
	healthPreview:Hide()

	local healthBackdrop = self.Health.Backdrop
	healthBackdrop:ClearAllPoints()
	healthBackdrop:SetPoint(unpack(db.HealthBackdropPosition))
	healthBackdrop:SetSize(unpack(db.HealthBackdropSize))
	healthBackdrop:SetTexture(db.HealthBackdropTexture)
	healthBackdrop:SetVertexColor(unpack(db.HealthBackdropColor))
	healthBackdrop:SetTexCoord(GetTargetFillTexCoords(nil))
	if (ns.ThemeEngine) then ns.ThemeEngine:StyleHealth(self, db, true) end

	local healPredict = self.HealthPrediction
	healPredict:SetTexture(db.HealthBarTexture)

	local absorb = self.HealthPrediction.absorbBar
	if (absorb) then
		if (absorb._cachedTexture ~= db.HealthBarTexture) then
			absorb:SetStatusBarTexture(db.HealthBarTexture)
			absorb._cachedTexture = db.HealthBarTexture
		end
		absorb:SetStatusBarColor(unpack(db.HealthAbsorbColor))
		absorb:SetOrientation(healthLab.absorbOrientation)
		if (absorb.SetReverseFill) then
			absorb:SetReverseFill(false)
		end
		absorb:SetSparkMap(db.HealthBarSparkMap)
		absorb:SetTexCoord(1, 0, 0, 1)
		absorb:SetFlippedHorizontally(false)
		HideTargetAbsorbBarVisual(absorb)
	end

	local cast = self.Castbar
	local castBarOffsetX = (profile and tonumber(profile.castBarOffsetX))
	if (type(castBarOffsetX) ~= "number") then
		castBarOffsetX = healthLab.castOffsetX or 0
	end
	local castBarOffsetY = (profile and tonumber(profile.castBarOffsetY))
	if (type(castBarOffsetY) ~= "number") then
		castBarOffsetY = healthLab.castOffsetY or 0
	end
	local castBarScaleX = (profile and tonumber(profile.castBarScaleX))
	if (type(castBarScaleX) ~= "number") then
		castBarScaleX = healthLab.castWidthScale or 100
	end
	local castBarScaleY = (profile and tonumber(profile.castBarScaleY))
	if (type(castBarScaleY) ~= "number") then
		castBarScaleY = healthLab.castHeightScale or 100
	end
	local castBarFollowHealth = (type(profile and profile.castBarFollowHealth) == "boolean") and profile.castBarFollowHealth or false
	cast:ClearAllPoints()
	local castWidthScale = (tonumber(castBarScaleX) or 100) / 100
	local castHeightScale = (tonumber(castBarScaleY) or 100) / 100
	if (castWidthScale <= 0) then castWidthScale = 1 end
	if (castHeightScale <= 0) then castHeightScale = 1 end
	local castAnchorKey = castBarFollowHealth and "HEALTH" or (healthLab.castAnchorFrame or "HEALTH")
	local castAnchorFrame = ResolveTargetAnchorFrame(self, castAnchorKey) or self
	local castWidth = (db.HealthBarSize[1] * healthBarScaleX) * castWidthScale
	local castHeight = (db.HealthBarSize[2] * healthBarScaleY) * castHeightScale
	if (castBarFollowHealth) then
		castWidthScale = 1
		castHeightScale = 1
	end
	if (castAnchorKey == "FRAME") then
		cast:SetPoint(db.HealthBarPosition[1], castAnchorFrame, db.HealthBarPosition[1], (db.HealthBarPosition[2] or 0) + castBarOffsetX, (db.HealthBarPosition[3] or 0) + castBarOffsetY)
	else
		local anchorWidth = (castAnchorFrame.GetWidth and castAnchorFrame:GetWidth()) or db.HealthBarSize[1]
		local anchorHeight = (castAnchorFrame.GetHeight and castAnchorFrame:GetHeight()) or db.HealthBarSize[2]
		if (type(anchorWidth) == "number" and anchorWidth > 0) then
			castWidth = anchorWidth * castWidthScale
		end
		if (type(anchorHeight) == "number" and anchorHeight > 0) then
			castHeight = anchorHeight * castHeightScale
		end
		cast:SetPoint("CENTER", castAnchorFrame, "CENTER", castBarOffsetX, castBarOffsetY)
	end
	cast:SetSize(castWidth, castHeight)
	if (cast.GetFrameLevel and health.GetFrameLevel and cast:GetFrameLevel() <= health:GetFrameLevel()) then
		cast:SetFrameLevel(health:GetFrameLevel() + 2)
	end
	local isSelfTarget = ns.API.SafeUnitIsUnit(unit, "player")
	local castBarTexture = db.HealthBarTexture
	if (not isSelfTarget and ShouldUseTargetCastMirrorTexture()) then
		-- The mirror comes from the active style tier, not from a fixed name. The
		-- tiers do not share one health texture: Seasoned is hp_cap_bar (1024x128)
		-- and Boss is hp_boss_bar (1024x64), so a hardcoded hp_cap_bar_mirror drew
		-- the wrong tier's art at the wrong height on every boss. Tiers with no
		-- mirrored art declare no key and keep the unmirrored texture.
		local mirroredTexture = db.HealthBarMirrorTexture
		if (type(mirroredTexture) == "string" and mirroredTexture ~= "") then
			castBarTexture = mirroredTexture
		end
	end
	if (cast._cachedTexture ~= castBarTexture) then
		cast:SetStatusBarTexture(castBarTexture)
		cast._cachedTexture = castBarTexture
	end
	-- The FakeFill is the castbar's visible art on the timer path, so it gets the
	-- same treatment the health bar's FakeFill gets: anchored to the statusbar
	-- texture, so it inherits the engine-computed fill region, and cropped by
	-- texcoord from there. ApplyTargetOverlayCastFill narrows the texcoords every
	-- frame; (1, 0, 0, 1) here is the full-bar resting state.
	local castFakeFill = cast.FakeFill
	local castNativeTexture = cast.GetStatusBarTexture and cast:GetStatusBarTexture()
	if (castFakeFill) then
		castFakeFill:ClearAllPoints()
		if (castNativeTexture) then
			castFakeFill:SetAllPoints(castNativeTexture)
			cast.__AzeriteUI_FakeFillFollowsTexture = castNativeTexture
		else
			castFakeFill:SetAllPoints(cast)
			cast.__AzeriteUI_FakeFillFollowsTexture = nil
		end
		castFakeFill:SetTexture(castBarTexture)
		castFakeFill:SetBlendMode("BLEND")
		castFakeFill:SetDrawLayer("ARTWORK", 1)
		castFakeFill:SetTexCoord(1, 0, 0, 1)
		castFakeFill:SetAlpha(1)
	end
	-- The castbar overlays the health bar, so it takes the health bar's own
	-- declared fill direction. Every target style tier declares
	-- HealthBarOrientation = "LEFT", and the shim turns that into
	-- HORIZONTAL + SetReverseFill(true) in one place.
	--
	-- This replaces a hard-coded "HORIZONTAL" plus SetReverseFill(isSelfTarget),
	-- which reversed the fill only when the target was the player and therefore
	-- had every ordinary target filling against its own health bar.
	cast:SetOrientation(healthLab.orientation or db.HealthBarOrientation or "LEFT")
	cast:SetSparkMap(db.HealthBarSparkMap)
	UpdateTargetBarSparkSize(cast)
	UpdateTargetBarSpark(cast, nil)
	-- Nothing writes texcoords to the *statusbar* texture any more. It is a
	-- geometry driver in overlay mode and the engine's own art in native mode;
	-- either way the addon has no business pinning its texcoords, which is what
	-- the old `SetFlippedHorizontally(false)` plus `SetTexCoord` pair did.
	cast.__AzeriteUI_CastCropModeApplied = GetTargetCastCropMode()
	-- Colour and fake-fill alpha, from the layout or /az -> Unit Frames -> castbar overlay color.
	ns.UnitFrame.ApplyCastOverlayColor(cast, db.HealthCastOverlayColor, ApplyTargetCastOverlayColor)
	cast.__AzeriteUI_KeepMirrorPercentOnNoSample = false
	cast.__AzeriteUI_CastFakePath = nil
	cast.__AzeriteUI_CastFakePercent = nil
	SyncTargetCastVisualState(cast)

	local power = self.Power
	if (power) then
		power:ClearAllPoints()
		local powerAnchorFrame = ResolveTargetPowerAnchorFrame(self, powerBarAnchorFrameKey) or self
		SetPointWithAnchorAndOffset(power, powerBarPosition, powerBarOffsetX, powerBarOffsetY, powerAnchorFrame)
		power:SetSize((powerBarSize and powerBarSize[1] or 0) * powerBarScaleX, (powerBarSize and powerBarSize[2] or 0) * powerBarScaleY)
		local powerTexture = power:GetStatusBarTexture()
		if (powerTexture and powerTexture.SetDrawLayer) then
			powerTexture:SetDrawLayer("ARTWORK", ClampTargetPowerLayer(powerBarArtLayer, 0))
		end
	end

	local powerBackdrop = self.Power and self.Power.Backdrop
	if (powerBackdrop) then
		powerBackdrop:ClearAllPoints()
		local powerBackdropAnchorFrame = ResolveTargetPowerAnchorFrame(self, powerBackdropAnchorFrameKey) or power
		SetPointWithAnchorAndOffset(powerBackdrop, powerBackdropPosition, powerBackdropOffsetX, powerBackdropOffsetY, powerBackdropAnchorFrame)
		powerBackdrop:SetSize((powerBackdropSize and powerBackdropSize[1] or 0) * powerBackdropScaleX, (powerBackdropSize and powerBackdropSize[2] or 0) * powerBackdropScaleY)
		powerBackdrop:SetDrawLayer("BACKGROUND", ClampTargetPowerLayer(-2 + powerBarArtLayer, -2))
	end

	local powerValue = self.Power and self.Power.Value
	if (powerValue) then
		powerValue:ClearAllPoints()
		local powerValueAnchorFrame = ResolveTargetPowerAnchorFrame(self, powerValueAnchorFrameKey) or power
		SetPointWithAnchorAndOffset(powerValue, powerValuePosition, powerValueOffsetX, powerValueOffsetY, powerValueAnchorFrame)
	end

	local threat = self.ThreatIndicator
	if (threat) then
		for key,texture in next,threat.textures do
			texture:ClearAllPoints()
			texture:SetPoint(unpack(db[key.."ThreatPosition"]))
			texture:SetSize(unpack(db[key.."ThreatSize"]))
			texture:SetTexture(db[key.."ThreatTexture"])
		end
	end

	if (ns.ThemeEngine) then ns.ThemeEngine:StyleThreat(self, true) end
	local portraitBorder = self.Portrait.Border
	portraitBorder:SetTexture(db.PortraitBorderTexture)
	portraitBorder:SetVertexColor(unpack(db.PortraitBorderColor))

	local hideHealthValue = ShouldHideTargetHealthValue()
	local showHealthPercent = ShouldShowTargetHealthPercent()
	local keepHealthPercentVisible = ShouldKeepTargetHealthPercentVisible()
	if (key == "Critter" or hideHealthValue or keepHealthPercentVisible or not showHealthPercent) then
		if (hideHealthValue) then
			health.Value:Hide()
		else
			health.Value:Show()
		end
		if (showHealthPercent) then
			health.Percent:Show()
		else
			health.Percent:Hide()
		end
		if (ShouldHideTargetHealthAbsorb() and self.HealthPrediction and self.HealthPrediction.absorbBar) then
			HideTargetAbsorbBarVisual(self.HealthPrediction.absorbBar)
		end
		if (self:IsElementEnabled("Castbar")) then
			cast:ForceUpdate()
			Cast_UpdateTexts(cast)
		end
		UpdateTargetHealthPercentTag(self)
		if (key == "Critter") then
			self:DisableElement("Auras")
		end
	else
		health.Value:Show()
		health.Percent:Show()
		if (self:IsElementEnabled("Castbar")) then
			cast:ForceUpdate()
			Cast_UpdateTexts(cast)
		end
		if (TargetFrameMod.db.profile.showAuras) then
			self:EnableElement("Auras")
		end
	end

	if (self.Auras) then
		ApplyTargetAuraLayout(self, key)
		if (self:IsElementEnabled("Auras")) then
			self.Auras:ForceUpdate()
		end
	end

	-- Blizzard's TargetFrame refreshes its container on every target change too
	-- (TargetFrameMixin:UpdateAuras). Keep ours in step on classification changes.
	if (self.NativeAuras) then
		self.NativeAuras:ForceUpdate()
	end

	if (ns.LegacyHUD) then ns.LegacyHUD:RefreshUnit(self) end
	ns:Fire("UnitFrame_Target_Updated", unit, key)
end

-- Threat percent (2026-11-07). UnitDetailedThreatSituation's scaled share: 100 while you are tanking,
-- else your share of the tank's threat (you pull at 110 in melee range, 130 at range). Shown in a
-- group, on an enemy NPC whose threat table you are on, coloured by your threat status. The values
-- may be secret (SecretWhenUnitThreatValuesRestricted); then nothing is shown.
local ThreatPercent_Update = function(self)
	local text = self and self.ThreatPercent
	if (not text) then
		return
	end
	local profile = TargetFrameMod.db and TargetFrameMod.db.profile
	if (not profile or not profile.showThreatPercent or not (IsInGroup and IsInGroup())
		or type(UnitDetailedThreatSituation) ~= "function" or not UnitExists("target")) then
		return text:Hide()
	end
	local canAttack, playerControlled = UnitCanAttack("player", "target"), UnitPlayerControlled("target")
	if (issecretvalue(canAttack) or issecretvalue(playerControlled) or not canAttack or playerControlled) then
		return text:Hide()
	end
	local _, status, scaled = UnitDetailedThreatSituation("player", "target")
	if (issecretvalue(status) or issecretvalue(scaled) or type(status) ~= "number" or type(scaled) ~= "number") then
		return text:Hide()
	end
	text:SetFormattedText("%d%%", math_floor(scaled + .5))
	local color = Colors.threat and Colors.threat[status]
	if (color) then
		text:SetTextColor(color[1], color[2], color[3], .85)
	end
	text:Show()
end

local ThreatPercent_OnEvent = function(self, event, unit)
	if (event == "UNIT_THREAT_LIST_UPDATE" and unit ~= "target") then
		return
	end
	ThreatPercent_Update(self)
end

local UnitFrame_PostUpdate = function(self)
	UnitFrame_UpdateTextures(self)
	ThreatPercent_Update(self)
	TargetFrameMod:UpdateExecuteMarker()
	if (self.Health and self.Health.ForceUpdate) then
		self.Health:ForceUpdate()
	end
	UpdateTargetHealthPercentTag(self)
	Classification_Update(self)
	TargetIndicator_Update(self)
	TargetIndicator_Start(self)
end

-- Frame Script Handlers
--------------------------------------------
local UnitFrame_OnEvent = function(self, event, unit, ...)
	if (event == "PLAYER_ENTERING_WORLD") then
		playerLevel = UnitLevel("player")

	elseif (event == "PLAYER_TARGET_CHANGED") then
		self.__AzeriteUI_HealthLabSignature = nil
		self.__AzeriteUI_TargetGUID = nil
		if (self.Health) then
			self.Health.__AzeriteUI_LastFakePercent = nil
			self.Health.__AzeriteUI_TargetFakeSource = nil
			self.Health.__AzeriteUI_TargetDisplayPercent = nil
			self.Health.__AzeriteUI_MirrorPercent = nil
			self.Health.__AzeriteUI_TexturePercent = nil
			self.Health.safePercent = nil
			if (self.Health.FakeFill and self.Health.FakeFill.Hide) then
				self.Health.FakeFill:Hide()
			end
		end
		if (self.Castbar) then
			self.Castbar.__AzeriteUI_LastFakePercent = nil
			self.Castbar.__AzeriteUI_LastLivePercentTime = nil
			self.Castbar.__AzeriteUI_CastFakePath = nil
			self.Castbar.__AzeriteUI_CastFakePercent = nil
			self.Castbar.__AzeriteUI_UseNativeCastVisual = nil
			self.Castbar.__AzeriteUI_MirrorPercent = nil
			self.Castbar.__AzeriteUI_TexturePercent = nil
		end
		if (self.Name and self.Name.UpdateTag) then
			-- Guarded: the tag may return a secret that propagates through the
			-- oUF wrapper. Reported so a name that stops updating is visible.
			API.SafeCall("Target.Name.UpdateTag", self.Name.UpdateTag, self.Name)
		end
		-- Fallback: if the tag returned empty (secret value filtered out),
		-- try setting the name directly via SetText which handles secrets.
		-- GetText() returns a secret if the fontstring has a secret text aspect,
		-- so we must use issecretvalue() before comparing with == to avoid errors.
		if (self.Name and self.unit) then
			local nameText = self.Name:GetText()
			local nameIsEmpty = (type(nameText) ~= "string") or (not issecretvalue(nameText) and nameText == "")
			if (nameIsEmpty) then
				local rawName = UnitName(self.unit)
				if (type(rawName) == "string") then
					self.Name:SetText(rawName)
				end
			end
		end
		if (self.Health and self.Health.Value and self.Health.Value.UpdateTag) then
			self.Health.Value:UpdateTag()
		end
		UpdateTargetHealthPercentTag(self)
		Name_PostUpdate(self)

	elseif (event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_REGEN_DISABLED") then
		self.Auras:ForceUpdate()
		if (self.Castbar) then
			ns.API.UpdateInterruptCastBarRefresh(self.Castbar, Cast_RefreshInterruptVisuals, event)
		end

	elseif (event == "UNIT_ABSORB_AMOUNT_CHANGED") then
		if (unit == self.unit) then
			local eventAbsorb = select(1, ...)
			if (self.HealthPrediction) then
				-- Use event callback absorb as an extra numeric fallback source.
				UpdateTargetAbsorbState(self.HealthPrediction, unit, eventAbsorb, self.Health and self.Health.safeMax or nil)
			end
			if (self.Health and self.Health.ForceUpdate) then
				self.Health:ForceUpdate()
			end
			if (self.Health and self.Health.Value and self.Health.Value.UpdateTag) then
				self.Health.Value:UpdateTag()
			end
			local apiTotalAbsorb = UnitGetTotalAbsorbs and UnitGetTotalAbsorbs(unit) or nil
			EmitAbsorbStateDebug(self, unit,
				"Event(Target) unit=%s callback=%s apiTotal=%s healthSafeAbsorb=%s",
				unit,
				eventAbsorb,
				apiTotalAbsorb,
				self.Health and self.Health.safeAbsorb or nil)
		end

	elseif (event == "PLAYER_LEVEL_UP") then
		-- The payload carries the new level; UnitLevel can still answer the old one.
		playerLevel = ns.API.GetSafeLevel(unit) or UnitLevel("player")
	end
	UnitFrame_PostUpdate(self)
end

local style = function(self, unit, id)

	local db = ns.GetConfig("TargetFrame")

	self:SetSize(unpack(db.Size))
	self:SetHitRectInsets(unpack(db.HitRectInsets))
	-- The attached player aura row occupies the player's next child level so its
	-- native buttons remain interactive. Keep the target unit button above that
	-- bounded layer, preserving target ownership where the two frames overlap.
	self:SetFrameLevel(self:GetFrameLevel() + 4)

	-- Overlay for icons and text
	--------------------------------------------
	local overlay = CreateFrame("Frame", nil, self)
	overlay:SetFrameLevel(self:GetFrameLevel() + 7)
	overlay:SetAllPoints()

	self.Overlay = overlay

	-- Health
	--------------------------------------------
	local health = self:CreateBar()
	if (health.SetForceNative) then health:SetForceNative(false) end
	health:SetFrameLevel(health:GetFrameLevel() + 2)
	-- Eases while the switch is on; the shaped fill follows through a helper bar
	-- (SetTargetHealthCrop). Off, the region and crop snap together as they always did.
	health:DisableSmoothing(false)
	GetTargetHealthCropDriver(health) -- made with the frame, not on the first update in combat
	health.predictThreshold = .01
	health.colorDisconnected = true
	health.colorTapping = true
	health.colorThreat = true
	health.colorClass = true
	--health.colorClassPet = true
	health.colorHappiness = true
	health.colorReaction = true

	self.Health = health
	self.Health.__AzeriteUI_DebugLabel = "Target.Health"
	self.Health.Override = ns.API.UpdateHealth
	self.Health.PostUpdate = Health_PostUpdate
	self.Health.PostUpdateColor = Health_PostUpdateColor
	self.Health.__AzeriteUI_UseProductionNativeFill = true
	self.Health.__AzeriteUI_KeepMirrorPercentOnNoSample = false

	local healthSpark = health:CreateTexture(nil, "OVERLAY", nil, 3)
	healthSpark:SetTexture([[Interface\CastingBar\UI-CastingBar-Spark]])
	healthSpark:SetBlendMode("ADD")
	healthSpark:SetVertexColor(1, .95, .8, .85)
	healthSpark.requiresConfigKey = "UseHealthSpark"
	healthSpark:Hide()
	self.Health.Spark = healthSpark

	local healthFakeFill = health:CreateTexture(nil, "ARTWORK", nil, 1)
	healthFakeFill:SetAllPoints(health)
	healthFakeFill:SetBlendMode("BLEND")
	healthFakeFill:SetAlpha(1)
	self.Health.FakeFill = healthFakeFill

	-- Only writes from outside API.UpdateHealth need these: its own writes are followed
	-- by Health_PostUpdate's sync in the same frame, and while a glide is followed a
	-- sync without a write this frame would snap the crop to the end. Before, every
	-- update synced three times and printed three trace lines.
	local SyncTargetHealthFromScript = function(source)
		local driver = source.__AzeriteUI_CropDriver
		if (driver and driver.following) then return end
		if (GetTime and source.__AzeriteUI_LastWriteTime == GetTime()) then return end
		SyncTargetHealthVisualState(source)
	end
	ns.API.AttachScriptSafe(health, "OnMinMaxChanged", function(source, minValue, maxValue)
		SyncTargetHealthFromScript(source)
	end)
	ns.API.AttachScriptSafe(health, "OnValueChanged", function(source, value)
		SyncTargetHealthFromScript(source)
	end)

	local healthBackdrop = self:CreateTexture(nil, "BACKGROUND", nil, -1)

	self.Health.Backdrop = healthBackdrop

	local healthOverlay = CreateFrame("Frame", nil, health)
	healthOverlay:SetFrameLevel(overlay:GetFrameLevel())
	healthOverlay:SetAllPoints()

	self.Health.Overlay = healthOverlay

	local healthPreview = self:CreateBar(nil, health)
	if (healthPreview.SetForceNative) then healthPreview:SetForceNative(true) end
	healthPreview:SetAllPoints(health)
	healthPreview:SetFrameLevel(health:GetFrameLevel() - 1)
	healthPreview:DisableSmoothing(true)
	healthPreview:SetSparkTexture("")
	healthPreview:SetAlpha(0)

	self.Health.Preview = healthPreview
	self.Health.Preview.__AzeriteUI_DebugLabel = "Target.Health.Preview"

	-- Health Prediction
	--------------------------------------------
	local healPredictFrame = CreateFrame("Frame", nil, health)
	healPredictFrame:SetFrameLevel(health:GetFrameLevel() + 2)

	local healPredict = healPredictFrame:CreateTexture(nil, "OVERLAY", nil, 1)
	healPredict.health = health
	healPredict.preview = healthPreview
	healPredict.maxOverflow = 1

	self.HealthPrediction = healPredict
	if (Enum and Enum.UnitDamageAbsorbClampMode and Enum.UnitDamageAbsorbClampMode.MaximumHealth) then
		self.HealthPrediction.damageAbsorbClampMode = Enum.UnitDamageAbsorbClampMode.MaximumHealth
	end
	self.HealthPrediction.PostUpdate = HealPredict_PostUpdate

	-- Cast Overlay
	--------------------------------------------
	local castbar = self:CreateBar()
	if (castbar.SetForceNative) then castbar:SetForceNative(false) end
	castbar:SetFrameLevel(self:GetFrameLevel() + 8)
	castbar:DisableSmoothing(true)

	self.Castbar = castbar
	self.Castbar.__AzeriteUI_DebugLabel = "Target.Castbar"
	self.Castbar.__AzeriteUI_KeepMirrorPercentOnNoSample = false
	ns.API.BindStatusBarValueMirror(self.Castbar)

	local castSpark = castbar:CreateTexture(nil, "OVERLAY", nil, 3)
	castSpark:SetTexture([[Interface\CastingBar\UI-CastingBar-Spark]])
	castSpark:SetBlendMode("ADD")
	castSpark:SetVertexColor(1, .95, .8, .85)
	castSpark:Hide()
	self.Castbar.Spark = castSpark

	local castFakeFill = castbar:CreateTexture(nil, "ARTWORK", nil, 1)
	castFakeFill:SetAllPoints(castbar)
	castFakeFill:SetBlendMode("BLEND")
	castFakeFill:SetAlpha(1)
	self.Castbar.FakeFill = castFakeFill
	GetTargetCastCropDriver(castbar)

	ns.API.AttachScriptSafe(castbar, "OnMinMaxChanged", function(source, minValue, maxValue)
		HideTargetNativeCastVisuals(source)
		source.__AzeriteUI_CastGenericSyncReason = "OnMinMaxChanged"
		UpdateTargetBarSpark(source, nil)
	end)
	ns.API.AttachScriptSafe(castbar, "OnValueChanged", function(source, value)
		HideTargetNativeCastVisuals(source)
		source.__AzeriteUI_CastGenericSyncReason = "OnValueChanged"
		local timerPayload = GetTargetCastTimerPayload(source)
		UpdateTargetLiveCastFakeFill(source, timerPayload)
		UpdateTargetBarSpark(source, nil)
	end)
	ns.API.AttachScriptSafe(castbar, "OnShow", function(source)
		source.__AzeriteUI_LastFakePercent = nil
		source.__AzeriteUI_LastLivePercentTime = nil
		source.__AzeriteUI_MirrorPercent = nil
		source.__AzeriteUI_TexturePercent = nil
		source.__AzeriteUI_CastGenericSyncReason = "OnShow"
		HideTargetNativeCastVisuals(source)
		SyncTargetCastVisualState(source)
		UpdateTargetBarSpark(source, nil)
		ns.API.UpdateInterruptCastBarRefresh(source, Cast_RefreshInterruptVisuals, "target_onshow")
	end)
	ns.API.AttachScriptSafe(castbar, "OnUpdate", function(source, elapsed)
		if (not source:IsShown()) then
			return
		end
		if (not source.casting and not source.channeling and not source.empowering) then
			return
		end
		local timerPayload = GetTargetCastTimerPayload(source)
		UpdateTargetLiveCastFakeFill(source, timerPayload)
	end)
	ns.API.AttachScriptSafe(castbar, "OnHide", function(source)
		source.__AzeriteUI_LastFakePercent = nil
		source.__AzeriteUI_LastLivePercentTime = nil
		source.__AzeriteUI_MirrorPercent = nil
		source.__AzeriteUI_TexturePercent = nil
		source.__AzeriteUI_CastCropSource = nil
		source.__AzeriteUI_CastLastExplicitPercent = nil
		source.__AzeriteUI_UseNativeCastVisual = nil
		source.__AzeriteUI_CastGenericSyncReason = "OnHide"
		HideTargetNativeCastVisuals(source)
		source.__AzeriteUI_FakeFillFollowsTexture = nil
		-- The overlay narrows its texcoords as the cast runs. Restore the full-bar
		-- resting state so the next cast does not start mid-crop.
		if (source.FakeFill and source.FakeFill.SetTexCoord) then
			API.TryCall(source.FakeFill.SetTexCoord, source.FakeFill, 1, 0, 0, 1)
		end
		ns.API.ClearInterruptCastBarRefresh(source)
		if (source.FakeFill and source.FakeFill.Hide) then
			source.FakeFill:Hide()
		end
		if (source.Spark and source.Spark.Hide) then
			source.Spark:Hide()
		end
	end)

	-- Cast Name
	--------------------------------------------
	local castText = healthOverlay:CreateFontString(nil, "OVERLAY", nil, 1)
	castText:SetPoint(unpack(db.CastBarTextPosition))
	castText:SetFontObject(db.CastBarTextFont)
	castText:SetTextColor(unpack(db.CastBarTextColor))
	castText:SetJustifyH(db.HealthValueJustifyH)
	castText:SetJustifyV(db.HealthValueJustifyV)
	if (db.CastBarTextSize) then castText:SetSize(unpack(db.CastBarTextSize)) end
	castText:Hide()
	castText.color = db.CastBarTextColor
	castText.colorProtected = db.CastBarTextProtectedColor

	self.Castbar.Text = castText
	self.Castbar.color = ns.UnitFrame.GetCastOverlayColor(db.HealthCastOverlayColor)
	self.Castbar.PostCastInterruptible = Cast_PostCastInterruptible
	self.Castbar.PostCastStart = Cast_PostStartVisual
	self.Castbar.PostCastUpdate = Cast_PostStartVisual
	self.Castbar.PostCastStop = Cast_PostEndVisual
	self.Castbar.PostCastFail = Cast_PostEndVisual
	self.Castbar.PostCastInterrupted = Cast_PostEndVisual

	-- Who the cast is aimed at (CastTarget_Apply), under the bar's right end, below the
	-- spell name; shown and hidden with the spell name (hooks after Cast_UpdateTexts).
	local castTarget = healthOverlay:CreateFontString(nil, "OVERLAY", nil, 1)
	castTarget:SetPoint("TOPRIGHT", self.Health, "BOTTOMRIGHT", db.CastBarTextPosition[2] or -27, -3)
	castTarget:SetFontObject(ns.API.GetFont(13, true))
	castTarget:SetJustifyH("RIGHT")
	if (castTarget.SetWordWrap) then castTarget:SetWordWrap(false) end
	castTarget.color = { Colors.highlight[1], Colors.highlight[2], Colors.highlight[3], .85 }
	castTarget:SetTextColor(unpack(castTarget.color))
	castTarget:Hide()
	self.Castbar.TargetText = castTarget
	self.Castbar.CustomTimeText = Cast_CustomTimeText
	self.Castbar.CustomDelayText = Cast_CustomDelayText

	-- Cast Time
	--------------------------------------------
	local castTime = healthOverlay:CreateFontString(nil, "OVERLAY", nil, 1)
	castTime:SetPoint(unpack(db.CastBarValuePosition))
	castTime:SetFontObject(db.CastBarValueFont)
	castTime:SetTextColor(unpack(db.CastBarTextColor))
	castTime:SetJustifyH(db.CastBarValueJustifyH)
	castTime:SetJustifyV(db.CastBarValueJustifyV)
	castTime:Hide()

	self.Castbar.Time = castTime

	self.Castbar:HookScript("OnShow", Cast_UpdateTexts)
	self.Castbar:HookScript("OnHide", Cast_UpdateTexts)
	local syncCastTarget = function(element)
		element.TargetText:SetShown(element:IsShown() and element.Text:IsShown())
		if (not element:IsShown()) then CastTarget_Clear(element) end
	end
	self.Castbar:HookScript("OnShow", syncCastTarget)
	self.Castbar:HookScript("OnHide", syncCastTarget)

	-- Health Value
	--------------------------------------------
	local healthValue = healthOverlay:CreateFontString(nil, "OVERLAY", nil, 1)
	healthValue:SetPoint(unpack(db.HealthValuePosition))
	healthValue:SetFontObject(db.HealthValueFont)
	healthValue:SetTextColor(unpack(db.HealthValueColor))
	healthValue:SetJustifyH(db.HealthValueJustifyH)
	healthValue:SetJustifyV(db.HealthValueJustifyV)
	if (ns.IsRetail) then
		-- Keep stock-like inline composition; absorb tag handles wrapped visuals.
		self:Tag(healthValue, prefix("[*:HealthCurrent]  [*:Absorb]"))
	else
		self:Tag(healthValue, prefix("[*:Health]"))
	end

	self.Health.Value = healthValue

	-- Health Percentage
	--------------------------------------------
	local healthPercParent = healthOverlay
	local healthPercAnchor = health
	do
		local targetConfig = GetTargetFrameConfig()
		local anchorFrameKey = db.HealthPercentageAnchorFrame or (targetConfig and targetConfig.HealthPercentageAnchorFrame) or "HEALTH"
		local anchorFrame = ResolveTargetTextAnchorFrame(self, anchorFrameKey) or health
		if (anchorFrameKey == "HEALTHBACKDROP" and anchorFrame and anchorFrame ~= healthOverlay) then
			local percentOverlay = CreateFrame("Frame", nil, self)
			percentOverlay:SetAllPoints(anchorFrame)
			percentOverlay:SetFrameLevel((health:GetFrameLevel() or self:GetFrameLevel()) + 4)
			self.Health.PercentOverlay = percentOverlay
			healthPercParent = percentOverlay
			healthPercAnchor = nil
		else
			healthPercAnchor = anchorFrame
		end
	end
	local healthPerc = healthPercParent:CreateFontString(nil, "OVERLAY", nil, 1)
	do
		-- Themes move the text from this anchor; reading it back is secret.
		local point = db.HealthPercentagePosition
		if (healthPercAnchor) then
			healthPerc.LayoutPoint = { point[1], healthPercAnchor, point[1], point[2], point[3] }
		else
			healthPerc.LayoutPoint = point
		end
		healthPerc:SetPoint(unpack(healthPerc.LayoutPoint))
	end
	healthPerc:SetFontObject(db.HealthPercentageFont)
	healthPerc:SetTextColor(unpack(db.HealthPercentageColor))
	healthPerc:SetJustifyH(db.HealthPercentageJustifyH)
	healthPerc:SetJustifyV(db.HealthPercentageJustifyV)
	self:Tag(healthPerc, prefix("[*:TargetHealthPercent]"))

	self.Health.Percent = healthPerc
	UpdateTargetHealthPercentTag(self)

	-- Absorb Bar
	--------------------------------------------
	if (ns.IsRetail) then
		local absorb = self:CreateBar()
		absorb:SetAllPoints(health)
		absorb:SetFrameLevel(health:GetFrameLevel() + 3)
		HideTargetAbsorbBarVisual(absorb)
		if (absorb.HookScript) then
			absorb:HookScript("OnShow", function(source)
				HideTargetAbsorbBarVisual(source)
			end)
		end

		self.HealthPrediction.absorbBar = absorb
		self.HealthPrediction.__AzeriteUI_HideAbsorbWithPrediction = true
	end

	-- Portrait
	--------------------------------------------
	local portraitFrame = CreateFrame("Frame", nil, self)
	portraitFrame:SetFrameLevel(self:GetFrameLevel() - 2)
	portraitFrame:SetAllPoints()

	local portrait = CreateFrame("PlayerModel", nil, portraitFrame)
	portrait:SetFrameLevel(portraitFrame:GetFrameLevel())
	portrait:SetPoint(unpack(db.PortraitPosition))
	portrait:SetSize(unpack(db.PortraitSize))
	portrait:SetAlpha(db.PortraitAlpha)
	portrait.distanceScale = db.PortraitDistanceScale
	portrait.positionX = db.PortraitPositionX
	portrait.positionY = db.PortraitPositionY
	portrait.positionZ = db.PortraitPositionZ
	portrait.rotation = db.PortraitRotation
	portrait.showFallback2D = db.PortraitShowFallback2D
	portrait.fallbackParent = portraitFrame

	self.Portrait = portrait
	self.Portrait.PostUpdate = Portrait_PostUpdate
	API.AttachPortraitAlphaFix(self, portrait)

	local portraitBg = portraitFrame:CreateTexture(nil, "BACKGROUND", nil, 0)
	portraitBg:SetPoint(unpack(db.PortraitBackgroundPosition))
	portraitBg:SetSize(unpack(db.PortraitBackgroundSize))
	portraitBg:SetTexture(db.PortraitBackgroundTexture)
	portraitBg:SetVertexColor(unpack(db.PortraitBackgroundColor))

	self.Portrait.Bg = portraitBg

	-- This used to be a PingReceiverAttributeTemplate frame with a
	-- GetContextualPingType/GetTargetPingGUID pair mixed in. Both methods were
	-- dropped from PingableTypeMixin when the ping system moved to GetTargetInfo,
	-- so nothing called them, and the bare PingableTypeMixin they sat on returns
	-- a target table with no guid at all. All it did was park a second, guid-less
	-- ping-receiver on top of the target frame. oUF already spawns the frame
	-- itself from PingableUnitFrameTemplate, which resolves the unit correctly,
	-- so this is now just the plain art parent it always needed to be.
	local portraitOverlayFrame = CreateFrame("Frame", nil, self)

	portraitOverlayFrame:SetFrameLevel(self:GetFrameLevel() - 1)
	portraitOverlayFrame:SetAllPoints()

	local portraitShade = portraitOverlayFrame:CreateTexture(nil, "BACKGROUND", nil, -1)
	portraitShade:SetPoint(unpack(db.PortraitShadePosition))
	portraitShade:SetSize(unpack(db.PortraitShadeSize))
	portraitShade:SetTexture(db.PortraitShadeTexture)

	self.Portrait.Shade = portraitShade

	local portraitBorder = portraitOverlayFrame:CreateTexture(nil, "BACKGROUND", nil, 0)
	portraitBorder:SetPoint(unpack(db.PortraitBorderPosition))
	portraitBorder:SetSize(unpack(db.PortraitBorderSize))

	self.Portrait.Border = portraitBorder

	-- Power Crystal
	--------------------------------------------
	-- Power Crystal (plain StatusBar)
	local power = CreateFrame("StatusBar", nil, self)
	power:SetFrameLevel(self:GetFrameLevel() + 5)
	power:SetPoint(unpack(db.PowerBarPosition))
	power:SetSize(unpack(db.PowerBarSize))
	power:SetStatusBarTexture(db.PowerBarTexture)
	local tex = power:GetStatusBarTexture()
	if tex and tex.SetTexCoord and db.PowerBarTexCoord then
		tex:SetTexCoord(unpack(db.PowerBarTexCoord))
	end
	-- Use vertical fill; flip texcoords for DOWN
	if (db.PowerBarOrientation == "DOWN") then
		power:SetOrientation("VERTICAL")
		if tex and tex.SetTexCoord then tex:SetTexCoord(0,1,1,0) end
	else
		power:SetOrientation("VERTICAL")
	end
	power:SetAlpha(db.PowerBarAlpha or 1)
	power.frequentUpdates = true
	power.displayAltPower = true
	power.colorPower = true
	-- Listed with the other eased bars, so /azsmooth and /az -> Unit Frames switch it too
	-- (it was set to ease directly and ignored both).
	ns.UnitFrame.SetBarSmoothing(power, true)
	power.safeBarMin = 0
	power.safeBarMax = 1
	power.safeBarValue = 1
	if (tex and tex.GetTexCoord) then
		local left, right, top, bottom = tex:GetTexCoord()
		power.__AzeriteUI_BaseTexCoordLeft = left
		power.__AzeriteUI_BaseTexCoordRight = right
		power.__AzeriteUI_BaseTexCoordTop = top
		power.__AzeriteUI_BaseTexCoordBottom = bottom
	end

	self.Power = power
	self.Power.Override = ns.API.UpdatePower
	ns.API.BindStatusBarValueMirror(self.Power)
	self.Power.PostUpdate = Power_UpdateVisibility
	self.Power.UpdateColor = Power_UpdateColor

	local powerBackdropGroup = CreateFrame("Frame", nil, self)
	powerBackdropGroup:SetAllPoints(power)
	powerBackdropGroup:SetFrameLevel(power:GetFrameLevel())

	local powerBackdrop = powerBackdropGroup:CreateTexture(nil, "BACKGROUND", nil, -2)
	powerBackdrop:SetPoint(unpack(db.PowerBackdropPosition))
	powerBackdrop:SetSize(unpack(db.PowerBackdropSize))
	powerBackdrop:SetTexture(db.PowerBackdropTexture)
	powerBackdrop:SetVertexColor(unpack(db.PowerBackdropColor))

	self.Power.Backdrop = powerBackdrop

	-- Power Value Text
	--------------------------------------------
	local powerOverlayGroup = CreateFrame("Frame", nil, self)
	powerOverlayGroup:SetAllPoints(power)
	powerOverlayGroup:SetFrameLevel(power:GetFrameLevel() + 1)

	local powerValue = powerOverlayGroup:CreateFontString(nil, "OVERLAY", nil, 1)
	powerValue:SetPoint(unpack(db.PowerValuePosition))
	powerValue:SetJustifyH(db.PowerValueJustifyH)
	powerValue:SetJustifyV(db.PowerValueJustifyV)
	powerValue:SetFontObject(db.PowerValueFont)
	powerValue:SetTextColor(unpack(db.PowerValueColor))
	powerValue:SetAlpha(GetTargetPowerValueAlpha())

	self.Power.Value = powerValue
	UpdateTargetPowerValueText(self)

	-- CombatFeedback Text
	--------------------------------------------
	local feedbackText = overlay:CreateFontString(nil, "OVERLAY")
	feedbackText:SetPoint(db.CombatFeedbackPosition[1], self[db.CombatFeedbackAnchorElement], unpack(db.CombatFeedbackPosition))
	feedbackText:SetFontObject(db.CombatFeedbackFont)
	feedbackText.feedbackFont = db.CombatFeedbackFont
	feedbackText.feedbackFontLarge = db.CombatFeedbackFontLarge
	feedbackText.feedbackFontSmall = db.CombatFeedbackFontSmall

	self.CombatFeedback = feedbackText

	-- PvP Indicator
	--------------------------------------------
	local PvPIndicator = overlay:CreateTexture(nil, "OVERLAY", nil, -2)
	PvPIndicator:SetSize(unpack(db.PvPIndicatorSize))
	PvPIndicator:SetPoint(unpack(db.PvPIndicatorPosition))
	PvPIndicator.Alliance = db.PvPIndicatorAllianceTexture
	PvPIndicator.Horde = db.PvPIndicatorHordeTexture

	self.PvPIndicator = PvPIndicator
	self.PvPIndicator.Override = PvPIndicator_Override

	-- Threat Indicator
	--------------------------------------------
	local threatIndicator = CreateFrame("Frame", nil, self)
	threatIndicator:SetFrameLevel(self:GetFrameLevel() - 2)
	threatIndicator:SetAllPoints()
	threatIndicator.feedbackUnit = "player"

	threatIndicator.textures = {
		Health = threatIndicator:CreateTexture(nil, "BACKGROUND", nil, -3),
		Portrait = portrait:CreateTexture(nil, "BACKGROUND", nil, -1)
	}
	threatIndicator.textures.Health:SetTexCoord(1, 0, 0, 1) -- target is flipped
	threatIndicator.Show = function(self)
		self.isShown = true
		for key,texture in next,self.textures do
			texture:Show()
		end
	end
	threatIndicator.Hide = function(self)
		self.isShown = nil
		for key,texture in next,self.textures do
			texture:Hide()
		end
	end
	threatIndicator.PostUpdate = function(self, unit, status, r, g, b)
		if (self.isShown) then
			local safeR = (type(r) == "number" and (not issecretvalue or not issecretvalue(r))) and r or 1
			local safeG = (type(g) == "number" and (not issecretvalue or not issecretvalue(g))) and g or 0
			local safeB = (type(b) == "number" and (not issecretvalue or not issecretvalue(b))) and b or 0
			for key,texture in next,self.textures do
				texture:SetVertexColor(safeR, safeG, safeB)
			end
		end
	end

	self.ThreatIndicator = threatIndicator

	-- Classification Badge
	--------------------------------------------
	local classification = overlay:CreateTexture(nil, "OVERLAY", nil, -2)
	classification:SetSize(unpack(db.ClassificationSize))
	classification:SetPoint(unpack(db.ClassificationPosition))
	classification.bossTexture = db.ClassificationBossTexture
	classification.eliteTexture = db.ClassificationEliteTexture
	classification.rareTexture = db.ClassificationRareTexture
	classification.genericTexture = db.ClassificationGenericTexture
	classification.unknownTexture = db.ClassificationUnknownTexture
	classification.deadTexture = db.ClassificationDeadTexture

	self.Classification = classification

	-- Target Indicator
	--------------------------------------------
	local targetIndicator = overlay:CreateTexture(nil, "OVERLAY", nil, -2)
	targetIndicator:SetPoint(unpack(db.TargetIndicatorPosition))
	targetIndicator:SetSize(unpack(db.TargetIndicatorSize))
	targetIndicator:SetVertexColor(unpack(db.TargetIndicatorColor))
	targetIndicator.petTexture = db.TargetIndicatorPetByEnemyTexture
	targetIndicator.enemyTexture = db.TargetIndicatorYouByEnemyTexture
	targetIndicator.friendTexture = db.TargetIndicatorYouByFriendTexture

	self.TargetIndicator = targetIndicator

	-- RaidTarget Indicator
	--------------------------------------------
	-- SetRaidTargetIconTexture only picks a cell out of the sprite sheet, so
	-- the sheet itself has to be set here or the element draws nothing.
	local raidTargetIndicator = overlay:CreateTexture(nil, "OVERLAY", nil, 2)
	raidTargetIndicator:SetSize(unpack(db.RaidTargetSize))
	raidTargetIndicator:SetPoint(unpack(db.RaidTargetPosition))
	raidTargetIndicator:SetTexture(db.RaidTargetTexture)

	self.RaidTargetIndicator = raidTargetIndicator

	-- Unit Name
	--------------------------------------------
	local name = self:CreateFontString(nil, "OVERLAY", nil, 1)
	name:SetPoint(unpack(db.NamePosition))
	name:SetFontObject(db.NameFont)
	name:SetTextColor(unpack(db.NameColor))
	name:SetJustifyH(db.NameJustifyH)
	name:SetJustifyV(db.NameJustifyV)
	name.tag = prefix("[*:Name(64,true,nil,true,true)]") -- 5th: Forever surname
	self:Tag(name, name.tag)

	self.Name = name

	-- Threat percent, left of the name (ThreatPercent_Update). The name is right-aligned and sized
	-- by its text, so this follows it on every style.
	local threatPercent = self:CreateFontString(nil, "OVERLAY", nil, 1)
	threatPercent:SetPoint("RIGHT", name, "LEFT", unpack(db.ThreatPercentOffset or { -10, 0 }))
	threatPercent:SetFontObject(db.ThreatPercentFont or db.NameFont)
	threatPercent:SetJustifyH("RIGHT")
	threatPercent:Hide()
	self.ThreatPercent = threatPercent

	-- Auras
	--------------------------------------------
	local auras = CreateFrame("Frame", nil, self)
	auras:SetSize(unpack(db.AurasSize))
	auras:SetPoint(unpack(db.AurasPosition))
	auras.size = db.AuraSize
	auras.spacing = db.AuraSpacing
	auras.numTotal = db.AurasNumTotal
	auras.disableMouse = db.AurasDisableMouse
	auras.disableCooldown = db.AurasDisableCooldown
	auras.onlyShowPlayer = db.AurasOnlyShowPlayer
	auras.showStealableBuffs = db.AurasShowStealableBuffs
	auras.showBuffType = false
	auras.showDebuffType = true
	auras.initialAnchor = db.AurasInitialAnchor
	auras["spacing-x"] = db.AurasSpacingX
	auras["spacing-y"] = db.AurasSpacingY
	auras["growth-x"] = db.AurasGrowthX
	auras["growth-y"] = db.AurasGrowthY
	auras.tooltipAnchor = db.AurasTooltipAnchor
	auras.sortMethod = db.AurasSortMethod
	auras.sortDirection = db.AurasSortDirection
	auras.reanchorIfVisibleChanged = true
	auras.allowCombatUpdates = true
	auras.CreateButton = ns.AuraStyles.CreateButton
	auras.PostUpdateButton = ns.AuraStyles.TargetPostUpdateButton
	auras.CustomFilter = ns.AuraFilters.TargetAuraFilter -- classic
	auras.FilterAura = ns.AuraFilters.TargetAuraFilter -- retail
	auras.PreSetPosition = ns.AuraSorts.Default -- only in classic
	auras.SortAuras = ns.AuraSorts.DefaultFunction -- only in retail

	self.Auras = auras

	-- Retail 12.1 hands addon code no aura data at all while in combat, so the
	-- scanning element above cannot populate then - measured directly: the index
	-- scan and GetAuraSlots both return empty in combat and repopulate the moment
	-- it ends. The native AuraContainer is rendered engine side and keeps working.
	-- This is the path Blizzard's own TargetFrame uses (TargetFrameMixin:UpdateAuras
	-- -> auraContainer:UpdateAllAuras) and the one the player rows here already use.
	if (ns.PlayerAuraContainers and ns.PlayerAuraContainers.CreateForUnit) then
		local native = ns.PlayerAuraContainers.CreateForUnit(self, unit, {
			width = db.AurasSize[1],
			height = db.AurasSize[2],
			size = db.AuraSize,
			spacing = db.AuraSpacing,
			spacingX = db.AurasSpacingX,
			spacingY = db.AurasSpacingY,
			initialAnchor = db.AurasInitialAnchor,
			growthX = db.AurasGrowthX,
			growthY = db.AurasGrowthY,
			maxBuffs = db.AurasNumTotal,
			maxDebuffs = db.AurasNumTotal,
			disableMouse = db.AurasDisableMouse,
			disableCooldown = db.AurasDisableCooldown,
			tooltipAnchor = db.AurasTooltipAnchor,
			smartDebuffs = true
		})
		if (native) then
			native:SetSize(unpack(db.AurasSize))
			native:SetPoint(unpack(db.AurasPosition))
			self.NativeAuras = native
		end
	end

	ApplyTargetAuraLayout(self, self.currentStyle)

	-- Seasonal Flavors
	--------------------------------------------
	-- Love is in the Air
	-- Hearts for the eye, and the eye back when it ends or is hidden (Core/LoveFestival.lua).
	-- The textures are read again by the indicator's own ticker.
	self.UpdateLoveFestival = function(frame, active)
		active = active and true or false
		if ((frame.LoveFestivalActive or false) == active) then return end
		frame.LoveFestivalActive = active
		local source, prefix = active and db.Seasonal or db, active and "LoveFestival" or ""
		targetIndicator:ClearAllPoints()
		targetIndicator:SetPoint(unpack(active and source.LoveFestivalCombatIndicatorPosition or db.TargetIndicatorPosition))
		targetIndicator:SetSize(unpack(source[prefix .. "TargetIndicatorSize"]))
		targetIndicator.petTexture = source[prefix .. "TargetIndicatorPetByEnemyTexture"]
		targetIndicator.enemyTexture = source[prefix .. "TargetIndicatorYouByEnemyTexture"]
		targetIndicator.friendTexture = source[prefix .. "TargetIndicatorYouByFriendTexture"]
	end
	self:UpdateLoveFestival(ns.LoveFestival and ns.LoveFestival:HasHearts())

	-- Textures need an update when frame is displayed.
	self.PostUpdate = UnitFrame_PostUpdate
	self.OnHide = TargetIndicator_Stop

	-- Register events to handle additional texture updates.
	self:RegisterEvent("PLAYER_ENTERING_WORLD", UnitFrame_OnEvent, true)
	self:RegisterEvent("PLAYER_LEVEL_UP", UnitFrame_OnEvent, true)
	self:RegisterEvent("PLAYER_TARGET_CHANGED", UnitFrame_OnEvent, true)
	self:RegisterEvent("UNIT_CLASSIFICATION_CHANGED", UnitFrame_OnEvent)
	self:RegisterEvent("PLAYER_REGEN_ENABLED", UnitFrame_OnEvent, true)
	self:RegisterEvent("PLAYER_REGEN_DISABLED", UnitFrame_OnEvent, true)
	self:RegisterEvent("UNIT_ABSORB_AMOUNT_CHANGED", UnitFrame_OnEvent)
	-- Threat percent. The situation event names the unit whose situation changed (usually you), so it
	-- is taken for every unit; the list event is the target's own.
	self:RegisterEvent("UNIT_THREAT_LIST_UPDATE", ThreatPercent_OnEvent)
	self:RegisterEvent("UNIT_THREAT_SITUATION_UPDATE", ThreatPercent_OnEvent, true)
	self:RegisterEvent("GROUP_ROSTER_UPDATE", ThreatPercent_OnEvent, true)
	self:RegisterEvent("PLAYER_REGEN_ENABLED", ThreatPercent_OnEvent, true)

	-- Toggle name size based on ToT frame.
	ns.RegisterCallback(self, "UnitFrame_ToT_Updated", Name_PostUpdate)

end

-- Blizzard's ComboFrame draws combo points beside its target frame, but is parented to
-- UIParent, so hiding TargetFrame leaves it behind. Where comboPointLocation is "1", as
-- on Forever, it fades in beside the hidden TargetFrame whenever the player has combo
-- points (TODO 7.4). Only its nine point frames go transparent: Blizzard fades ComboFrame
-- itself and the points' textures, never the point frames, so nothing undoes this, and
-- its events, anchors and fades are left alone.
local HideBlizzardComboPoints = function()
	local comboFrame = _G.ComboFrame
	local points = comboFrame and comboFrame.ComboPoints
	if (type(points) ~= "table") then return end
	for _, point in next, points do
		if (type(point) == "table" and point.SetAlpha) then
			point:SetAlpha(0)
		end
	end
end

TargetFrameMod.CreateUnitFrames = function(self)
	-- The WoW11 start-up builds the frame and then calls Enable, whose OnEnable
	-- builds it again: spawn once, or a second, unanchored copy keeps handling events.
	if (self.frame) then return end

	local unit, name = "target", "Target"

	oUF:RegisterStyle(ns.Prefix..name, style)
	oUF:SetActiveStyle(ns.Prefix..name)

	self.frame = ns.UnitFrame.Spawn(unit, ns.Prefix.."UnitFrame"..name)

	-- Spawning hid TargetFrame; its combo points go with it.
	HideBlizzardComboPoints()
end

-- Called by shared nameplate settings as well as the target's own updates.
TargetFrameMod.UpdateExecuteMarker = function(self)
	if (self.frame and self.db.profile.executeMarker and self.IsExecuteMarkerAvailable()
		and not self.executeMarkerListening) then
		self.executeMarkerListening = true
		self.frame:RegisterEvent("UNIT_FACTION", UpdateTargetExecuteMarker)
		API.RegisterExecuteThresholdCallback(function() UpdateTargetExecuteMarker(self.frame) end)
	end
	UpdateTargetExecuteMarker(self.frame)
end

TargetFrameMod.Update = function(self)
	UpdateTargetPowerValueText(self.frame)
	ThreatPercent_Update(self.frame)
	UpdateTargetHealthPercentTag(self.frame)
	ApplyTargetAuraLayout(self.frame, self.frame.currentStyle)

	local native = self.frame.NativeAuras
	if (self.db.profile.showAuras) then
		if (native) then
			-- Only one of the two may draw: the scanning element would duplicate the
			-- native row out of combat and show nothing during it.
			self.frame:DisableElement("Auras")
			native:SetDisplayEnabled(true)
			native:ForceUpdate()
		else
			self.frame:EnableElement("Auras")
			if (self.frame.Auras and self.frame.Auras.ForceUpdate) then
				self.frame.Auras:ForceUpdate()
			end
		end
	else
		self.frame:DisableElement("Auras")
		if (native) then
			native:SetDisplayEnabled(false)
		end
	end

	if (self.db.profile.showCastbar) then
		self.frame:EnableElement("Castbar")
		self.frame.Castbar:ForceUpdate()
		ns.API.UpdateInterruptCastBarRefresh(self.frame.Castbar, Cast_RefreshInterruptVisuals, "target_settings")
	else
		self.frame:DisableElement("Castbar")
	end

	if (self.frame.Power and self.frame.Power.PostUpdate) then
		local currentPower = self.frame.Power.safeCur or self.frame.Power.cur or 0
		local maxPower = self.frame.Power.safeMax or self.frame.Power.max or 1
		self.frame.Power.PostUpdate(self.frame.Power, "target", currentPower, 0, maxPower)
	end

	if (self.db.profile.showRaidTargetIcons) then
		self.frame:EnableElement("RaidTargetIndicator")
		if (self.frame.RaidTargetIndicator and self.frame.RaidTargetIndicator.ForceUpdate) then
			self.frame.RaidTargetIndicator:ForceUpdate()
		end
	else
		self.frame:DisableElement("RaidTargetIndicator")
		self.frame.RaidTargetIndicator:Hide()
	end

	self.frame.Name:SetShown(self.db.profile.showName)
	self.frame:PostUpdate()
end

TargetFrameMod.OnEnable = function(self)

	self:CreateUnitFrames()
	self:CreateAnchor(HUD_EDIT_MODE_TARGET_FRAME_LABEL or TARGET)

	ns.MovableModulePrototype.OnEnable(self)
end

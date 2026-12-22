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

local CastBarMod = ns:NewModule("PlayerCastBarFrame", ns.UnitFrameModule, "LibMoreEvents-1.0")

local API = ns.API

-- GLOBALS: GetNetStats, OverlayPlayerCastingBarFrame, PlayerCastingBarFrame, PetCastingBarFrame

-- Lua API
local next = next
local select = select
local type = type
local unpack = unpack

-- WoW API
-- GetCVar is deprecated in favour of C_CVar.GetCVar. Shadowed as a file local so
-- the call sites keep working whichever of the two the client exposes.
local GetCVar = (C_CVar and C_CVar.GetCVar) or GetCVar

-- Addon API
local Colors = ns.Colors
local GetFont = ns.API.GetFont
local IsAddOnEnabled = ns.API.IsAddOnEnabled

local defaults = { profile = ns:Merge({
	showDelay = true, -- the red +time right of the bar when a hit pushes the cast back
	interruptFlash = true -- a red flash behind the casing when your cast is interrupted
}, ns.MovableModulePrototype.defaults) }

-- Stop all Blizzard castbar animation groups to prevent interrupt/finish
-- effects from playing invisibly (or flashing before alpha hooks fire).
local function StopBlizzardCastbarAnims(frame)
	if (not frame or frame:IsForbidden()) then
		return
	end
	for _, key in next, {
		"InterruptShakeAnim", "InterruptGlowAnim", "InterruptSparkAnim",
		"HoldFadeOutAnim", "FadeOutAnim", "FlashAnim", "FlashLoopingAnim",
		"StandardFinish", "StandardGlow"
	} do
		local anim = frame[key]
		if (anim and type(anim.Stop) == "function") then
			API.SafeCall("BlizzCastbar.anim.Stop", anim.Stop, anim)
		end
	end
	-- Hide glow/flash child textures
	for _, key in next, { "InterruptGlow", "Flash", "Shine" } do
		local tex = frame[key]
		if (tex and type(tex.SetAlpha) == "function") then
			API.SafeCall("BlizzCastbar.tex.SetAlpha", tex.SetAlpha, tex, 0)
		end
		if (tex and type(tex.Hide) == "function") then
			API.SafeCall("BlizzCastbar.tex.Hide", tex.Hide, tex)
		end
	end
end

local function ApplySuppressedBlizzardCastbarAlpha(frame)
	if (frame and not frame:IsForbidden() and frame.__AzeriteUI_Suppressed) then
		frame:SetAlpha(0)
		StopBlizzardCastbarAnims(frame)
	end
end

local function SuppressBlizzardCastbar(frame)
	if (not frame or frame:IsForbidden()) then
		return
	end
	frame.__AzeriteUI_Suppressed = true
	ApplySuppressedBlizzardCastbarAlpha(frame)
	-- Immediately hide frame if it's currently visible
	if (frame:IsShown()) then
		API.SafeCall("BlizzCastbar.Hide", frame.Hide, frame)
	end
	if (not frame.__AzeriteUI_SuppressHooksAttached) then
		frame.__AzeriteUI_SuppressHooksAttached = true
		if (frame.HookScript) then
			frame:HookScript("OnShow", ApplySuppressedBlizzardCastbarAlpha)
		end
		if (type(frame.Show) == "function") then
			hooksecurefunc(frame, "Show", ApplySuppressedBlizzardCastbarAlpha)
		end
		if (type(frame.SetShown) == "function") then
			hooksecurefunc(frame, "SetShown", function(self, shown)
				if (shown) then
					ApplySuppressedBlizzardCastbarAlpha(self)
				end
			end)
		end
		-- Prevent Blizzard code or animations from overriding our alpha.
		local suppressingAlpha = false
		hooksecurefunc(frame, "SetAlpha", function(self, alpha)
			if (suppressingAlpha) then return end
			if (self.__AzeriteUI_Suppressed and alpha > 0) then
				suppressingAlpha = true
				self:SetAlpha(0)
				suppressingAlpha = false
			end
		end)
		for _, methodName in next, {
			"OnEvent",
			"FinishSpell",
			"HandleInterruptOrSpellFailed",
			"PlayFinishAnim",
			"PlayInterruptAnims"
		} do
			if (type(frame[methodName]) == "function") then
				hooksecurefunc(frame, methodName, ApplySuppressedBlizzardCastbarAlpha)
			end
		end
	end
end

local function RestoreBlizzardCastbar(frame, unit)
	if (not frame or frame:IsForbidden()) then
		return
	end
	frame.__AzeriteUI_Suppressed = nil
	API.SafeCall("BlizzCastbar.Restore.SetAlpha", frame.SetAlpha, frame, 1)
end

local function ShouldUseCustomCastbar(self)
	return self and self.db and self.db.profile and self.db.profile.enabled and true or false
end

local function ApplyBlizzardCastbarState(self, suppress)
	if (not ns.IsRetail) then
		return
	end
	if (OverlayPlayerCastingBarFrame and not OverlayPlayerCastingBarFrame:IsForbidden()) then
		if (suppress) then
			SuppressBlizzardCastbar(OverlayPlayerCastingBarFrame)
		else
			RestoreBlizzardCastbar(OverlayPlayerCastingBarFrame, "player")
		end
	end
	if (PlayerCastingBarFrame and not PlayerCastingBarFrame:IsForbidden()) then
		if (suppress) then
			SuppressBlizzardCastbar(PlayerCastingBarFrame)
		else
			RestoreBlizzardCastbar(PlayerCastingBarFrame, "player")
		end
	end
	if (PetCastingBarFrame and not PetCastingBarFrame:IsForbidden()) then
		if (suppress) then
			SuppressBlizzardCastbar(PetCastingBarFrame)
		else
			RestoreBlizzardCastbar(PetCastingBarFrame, "pet")
		end
	end
end

-- Generate module defaults on the fly
-- to recalculate default values relying on
-- changing factors like user interface scale.
CastBarMod.GenerateDefaults = function(self)
	defaults.profile.savedPosition = {
		scale = ns.API.GetEffectiveScale(),
		[1] = "BOTTOM",
		[2] = 0,
		[3] = (290 - 16/2) * ns.API.GetEffectiveScale()
	}
	return defaults
end

-- Element Callbacks
--------------------------------------------
local Cast_GetRemainingDuration = function(element, duration)
	if (type(duration) == "number") then
		if (element.casting and type(element.max) == "number") then
			return element.max - duration
		end
		return duration
	end
	if (type(duration) == "table" and duration.GetRemainingDuration) then
		local ok, remaining = API.TryCall(duration.GetRemainingDuration, duration)
		if (ok and type(remaining) == "number") then
			return remaining
		end
	end
	return 0
end

local Cast_GetMaxDuration = function(element)
	if (type(element.max) == "number" and element.max > 0) then
		return element.max
	end
	if (element.GetTimerDuration) then
		local ok, durationObject = API.TryCall(element.GetTimerDuration, element)
		if (ok and type(durationObject) == "table") then
			if (durationObject.GetTotalDuration) then
				local totalOk, total = API.TryCall(durationObject.GetTotalDuration, durationObject)
				if (totalOk and type(total) == "number" and total > 0) then
					return total
				end
			end
			if (durationObject.GetRemainingDuration) then
				local remainingOk, remaining = API.TryCall(durationObject.GetRemainingDuration, durationObject)
				if (remainingOk and type(remaining) == "number" and remaining > 0) then
					return remaining
				end
			end
		end
	end
	return nil
end

local Cast_CustomDelayText = function(element, duration)
	local remaining = Cast_GetRemainingDuration(element, duration)
	element.Time:SetFormattedText("%.1f", remaining)
	element.Delay:SetFormattedText("|cffff0000%s%.2f|r", element.casting and "+" or "-", element.delay)
end

local Cast_CustomTimeText = function(element, duration)
	local remaining = Cast_GetRemainingDuration(element, duration)
	element.Time:SetFormattedText("%.1f", remaining)
	element.Delay:SetText()
end

-- TODO: Interrupt/fail animation callbacks.
-- Commented out until we have a custom glow asset that fits
-- the AzeriteUI art style. The Blizzard atlas doesn't look
-- right at our castbar's scale/shape.
--[[
local Cast_PlayInterruptAnims = function(element)
	local glow = element.InterruptGlow
	if (glow) then
		glow:SetAlpha(1)
		glow:Show()
		local glowAnim = element.InterruptGlowAnim
		if (glowAnim) then
			glowAnim:Stop()
			glowAnim:Play()
		end
	end
	local shakeAnim = element.InterruptShakeAnim
	if (shakeAnim and tonumber(GetCVar("ShakeStrengthUI") or "0") > 0) then
		shakeAnim:Stop()
		shakeAnim:Play()
	end
end

local Cast_StopInterruptAnims = function(element)
	if (element.InterruptGlowAnim) then element.InterruptGlowAnim:Stop() end
	if (element.InterruptShakeAnim) then element.InterruptShakeAnim:Stop() end
	if (element.InterruptGlow) then
		element.InterruptGlow:SetAlpha(0)
		element.InterruptGlow:Hide()
	end
end

local Cast_PostCastInterrupted = function(element, unit, interruptedBy)
	element:SetStatusBarColor(unpack(Colors.red))
	element.Backdrop:Show()
	Cast_PlayInterruptAnims(element)
end

local Cast_PostCastFail = function(element, unit)
	element:SetStatusBarColor(unpack(Colors.red))
	element.Backdrop:Show()
	local glow = element.InterruptGlow
	if (glow) then
		glow:SetAlpha(1)
		glow:Show()
		local glowAnim = element.InterruptGlowAnim
		if (glowAnim) then
			glowAnim:Stop()
			glowAnim:Play()
		end
	end
end

local Cast_PostCastStart = function(element, unit)
	Cast_StopInterruptAnims(element)
	if (element.notInterruptible) then
		element.Backdrop:Hide()
		element:SetStatusBarColor(unpack(Colors.red))
	else
		element.Backdrop:Show()
		element:SetStatusBarColor(unpack(Colors.cast))
	end
	local durationMax = Cast_GetMaxDuration(element)
	if (not durationMax or durationMax <= 0) then
		element.SafeZone:Hide()
		return
	end
	local ratio = (select(4, GetNetStats()) / 1000) / durationMax
	if (ratio > 1) then ratio = 1 end
	if (ratio > .05) then
		local width, height = element:GetSize()
		element.SafeZone:SetSize(width * ratio, height)
		element.SafeZone:ClearAllPoints()
		if (element.channeling) then
			element.SafeZone:SetPoint("LEFT")
			element.SafeZone:SetTexCoord(0, ratio, 0, 1)
		else
			element.SafeZone:SetPoint("RIGHT")
			element.SafeZone:SetTexCoord(1-ratio, 1, 0, 1)
		end
		element.SafeZone:Show()
	else
		element.SafeZone:Hide()
	end
end
--]]

-- Update cast bar color and backdrop to indicate protected casts.
-- *Note that the shield icon works as an alternate backdrop here,
--  which is why we're hiding the regular backdrop on protected casts.
--  Themes that hide the shield set element.KeepBackdrop (HunterTheme.lua),
--  or protected casts would be drawn with no casing at all.
local Cast_Update = function(element, unit)
	if (element.InterruptFlash) then element.InterruptFlash:Stop() end
	if (element.notInterruptible) then
		element.Backdrop:SetShown(element.KeepBackdrop and true or false)
		element:SetStatusBarColor(unpack(Colors.red))
	else
		element.Backdrop:Show()
		element:SetStatusBarColor(unpack(Colors.cast))
	end

	-- Don't show mega tiny spell queue zones, it just looks cluttered.
	-- Also, fix the tex coords. OuF does it all wrong.
	local durationMax = Cast_GetMaxDuration(element)
	if (not durationMax or durationMax <= 0) then
		element.SafeZone:Hide()
		return
	end
	local ratio = (select(4, GetNetStats()) / 1000) / durationMax
	if (ratio > 1) then ratio = 1 end
	if (ratio > .05) then

		local width, height = element:GetSize()
		element.SafeZone:SetSize(width * ratio, height)
		element.SafeZone:ClearAllPoints()

		if (element.channeling) then
			element.SafeZone:SetPoint("LEFT")
			element.SafeZone:SetTexCoord(0, ratio, 0, 1)
		else
			element.SafeZone:SetPoint("RIGHT")
			element.SafeZone:SetTexCoord(1-ratio, 1, 0, 1)
		end

		element.SafeZone:Show()
	else
		element.SafeZone:Hide()
	end

end

-- An interrupted or failed cast stays up for timeToHold seconds, filled, with oUF's
-- localized Interrupted/Failed text (Libs/oUF/elements/castbar.lua CastFail/CastStop).
-- Here it turns red, and the timer text stops, so it reads as stopped, not finished.
-- The next cast's PostCastStart (Cast_Update) puts the colour back.
local Cast_PostCastFail = function(element, unit)
	element:SetStatusBarColor(unpack(Colors.red))
	element.Backdrop:Show()
	if (element.Time) then element.Time:SetText("") end
	if (element.Delay) then element.Delay:SetText("") end
end

-- "Interrupted by <name>" as Blizzard's castbar says it (CastingBarMixin:GetInterruptText).
-- Your own interrupt event is not secret, but the name may be: it only goes to the widget.
local Cast_PostCastInterrupted = function(element, unit, interruptedBy)
	Cast_PostCastFail(element, unit)
	-- The red flash behind the casing (CreateInterruptFlash below); a field, so it is absent on stubs.
	if (element.InterruptFlash and element.InterruptFlash.Play) then element.InterruptFlash:Play() end
	local text = element.Text
	local format = SPELL_INTERRUPTED_BY
	if (not text or type(format) ~= "string" or type(UnitNameFromGUID) ~= "function") then
		return
	end
	local secretGUID = issecretvalue and issecretvalue(interruptedBy)
	if (not secretGUID and (type(interruptedBy) ~= "string" or interruptedBy == "")) then
		return
	end
	local ok, name = pcall(UnitNameFromGUID, interruptedBy)
	if (not ok) then
		return
	end
	if (issecretvalue and issecretvalue(name)) then
		text:SetFormattedText(format, name)
	elseif (type(name) == "string" and name ~= "") then
		text:SetFormattedText(format, name)
	end
end

-- Frame Script Handlers
--------------------------------------------

-- Your own interrupted cast flashes red behind the casing. The art is AzeriteUI's own
-- castbar glow (nameplate_glow: the nameplate "aimed at you" glow, also used by Enemy
-- Casts), sized from the bar as Enemy Casts' SizeCasing does, so themed casings keep
-- their own metal in front. It lives on a frame of its own under the castbar, parented
-- to the castbar's holder, so the fade outlives the bar's .5s hold. Failed casts (out
-- of range, moving) do not flash. Off with /az -> Unit Frames -> Castbar.
local INTERRUPT_FLASH_COLOR = { 1, 64/255, 64/255 } -- NamePlates CastBarTargetedGlowColor

local CreateInterruptFlash = function(holder, cast)
	local frame = CreateFrame("Frame", nil, holder)
	frame:SetFrameStrata(cast:GetFrameStrata())
	frame:SetFrameLevel(math.max(0, cast:GetFrameLevel() - 1))
	frame:SetPoint("CENTER", cast, "CENTER", 1, -1)
	frame:SetSize(1, 1)
	frame:EnableMouse(false)
	frame:SetAlpha(0)
	frame:Hide()

	local glow = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
	glow:SetPoint("CENTER")
	glow:SetTexture(ns.API.GetMedia("nameplate_glow"))
	glow:SetVertexColor(unpack(INTERRUPT_FLASH_COLOR))
	glow:SetBlendMode("ADD")

	local anim = frame:CreateAnimationGroup()
	local rise = anim:CreateAnimation("Alpha")
	rise:SetFromAlpha(0); rise:SetToAlpha(1); rise:SetDuration(.08); rise:SetOrder(1)
	local hold = anim:CreateAnimation("Alpha")
	hold:SetFromAlpha(1); hold:SetToAlpha(1); hold:SetDuration(.12); hold:SetOrder(2)
	local fade = anim:CreateAnimation("Alpha")
	fade:SetFromAlpha(1); fade:SetToAlpha(0); fade:SetDuration(.7); fade:SetOrder(3); fade:SetSmoothing("IN")
	anim:SetScript("OnFinished", function() frame:SetAlpha(0); frame:Hide() end)

	local flash = { Frame = frame, Glow = glow, Animation = anim, enabled = true }
	function flash:Play()
		if (not self.enabled) then return end
		local width = cast:GetWidth()
		if (type(width) ~= "number" or (issecretvalue and issecretvalue(width)) or width <= 0) then return end
		local casing = (width + 31.5) * 256 / 189
		glow:SetSize(casing * 189 / 256 + 28, 58)
		anim:Stop()
		frame:SetAlpha(1)
		frame:Show()
		anim:Play()
	end
	function flash:Stop()
		anim:Stop()
		frame:SetAlpha(0)
		frame:Hide()
	end
	function flash:SetEnabled(enabled)
		self.enabled = enabled and true or false
		if (not self.enabled) then self:Stop() end
	end
	return flash
end

local style = function(self, unit)

	local db = ns.GetConfig("PlayerCastBar")

	self:SetSize(db.CastBarSize[1] + 16, db.CastBarSize[2] + 16)

	-- Cast Bar
	--------------------------------------------
	local cast = self:CreateBar()
	cast:SetFrameStrata("MEDIUM")
	cast:SetPoint("CENTER")
	cast:SetSize(unpack(db.CastBarSize))
	cast:SetStatusBarTexture(db.CastBarTexture)
	cast:SetStatusBarColor(unpack(Colors.cast))
	cast:SetOrientation(db.CastBarOrientation)
	cast:SetSparkMap(db.CastBarSparkMap)
	cast:DisableSmoothing(false, "castbars") -- Pushback eases while /az -> Unit Frames -> Smooth castbar pushback is on.
	cast.timeToHold = db.CastBarTimeToHoldFailed

	local castBackdrop = cast:CreateTexture(nil, "BORDER", nil, -2)
	castBackdrop:SetPoint(unpack(db.CastBarBackgroundPosition))
	castBackdrop:SetSize(unpack(db.CastBarBackgroundSize))
	castBackdrop:SetTexture(db.CastBarBackgroundTexture)
	castBackdrop:SetVertexColor(unpack(db.CastBarBackgroundColor))
	cast.Backdrop = castBackdrop

	local castShield = cast:CreateTexture(nil, "BORDER", nil, -1)
	castShield:SetPoint(unpack(db.CastBarShieldPosition))
	castShield:SetSize(unpack(db.CastBarShieldSize))
	castShield:SetTexture(db.CastBarShieldTexture)
	castShield:SetVertexColor(unpack(db.CastBarShieldColor))
	cast.Shield = castShield
	if (ns.ThemeEngine) then ns.ThemeEngine:StyleCastbar(cast) end

	local castSafeZone = cast:CreateTexture(nil, "ARTWORK", nil, 0)
	castSafeZone:SetTexture(db.CastBarSpellQueueTexture)
	castSafeZone:SetVertexColor(unpack(db.CastBarSpellQueueColor))
	cast.SafeZone = castSafeZone

	local castText = cast:CreateFontString(nil, "OVERLAY", nil, 0)
	castText:SetPoint(unpack(db.CastBarTextPosition))
	castText:SetFontObject(db.CastBarTextFont)
	castText:SetTextColor(unpack(db.CastBarTextColor))
	castText:SetJustifyH(db.CastBarTextJustifyH)
	castText:SetJustifyV(db.CastBarTextJustifyV)
	cast.Text = castText

	local castTime = cast:CreateFontString(nil, "OVERLAY", nil, 0)
	castTime:SetPoint(unpack(db.CastBarValuePosition))
	castTime:SetFontObject(db.CastBarValueFont)
	castTime:SetTextColor(unpack(db.CastBarValueColor))
	castTime:SetJustifyH(db.CastBarValueJustifyH)
	castTime:SetJustifyV(db.CastBarValueJustifyV)
	cast.Time = castTime

	local castDelay = cast:CreateFontString(nil, "OVERLAY", nil, 0)
	castDelay:SetFontObject(GetFont(15,true))
	castDelay:SetTextColor(unpack(Colors.red))
	castDelay:SetPoint("LEFT", cast, "RIGHT", 20, 0)
	castDelay:SetJustifyV("MIDDLE")
	cast.Delay = castDelay

	-- TODO: Interrupt glow/shake animations.
	-- Commented out until we have a custom glow asset that fits
	-- the AzeriteUI art style. The Blizzard atlas doesn't look
	-- right at our castbar's scale/shape.
	--[[
	local interruptGlow = cast:CreateTexture(nil, "OVERLAY", nil, 7)
	interruptGlow:SetPoint("CENTER", cast, "CENTER", 0, 0)
	interruptGlow:SetSize(db.CastBarBackgroundSize[1] * 1.4, db.CastBarBackgroundSize[2] * 1.4)
	interruptGlow:SetBlendMode("ADD")
	interruptGlow:SetAlpha(0)
	interruptGlow:Hide()
	if (interruptGlow.SetAtlas) then
		local ok = API.TryCall(interruptGlow.SetAtlas, interruptGlow, "cast_interrupt_outerglow")
		if (not ok) then
			interruptGlow:SetTexture(db.CastBarBackgroundTexture)
			interruptGlow:SetVertexColor(1, 0.2, 0.1, 1)
		end
	else
		interruptGlow:SetTexture(db.CastBarBackgroundTexture)
		interruptGlow:SetVertexColor(1, 0.2, 0.1, 1)
	end
	cast.InterruptGlow = interruptGlow

	local glowState = { active = false, elapsed = 0, duration = 1.0 }
	cast.InterruptGlowState = glowState
	cast.InterruptGlowAnim = {
		Play = function()
			glowState.active = true
			glowState.elapsed = 0
			interruptGlow:SetAlpha(1)
			interruptGlow:Show()
		end,
		Stop = function()
			glowState.active = false
			glowState.elapsed = 0
			interruptGlow:SetAlpha(0)
			interruptGlow:Hide()
		end,
	}
	cast:HookScript("OnUpdate", function(_, elapsed)
		if (not glowState.active) then return end
		glowState.elapsed = glowState.elapsed + elapsed
		local progress = glowState.elapsed / glowState.duration
		if (progress >= 1) then
			glowState.active = false
			interruptGlow:SetAlpha(0)
			interruptGlow:Hide()
		else
			interruptGlow:SetAlpha(1 - progress)
		end
	end)

	local shakeAnim = cast:CreateAnimationGroup()
	local shakeOffsets = {
		{ 0, 0, 0.1 },
		{ -1, 1, 0.05 },
		{ 1, -2, 0.05 },
		{ 1, 2, 0.05 },
		{ -1, -1, 0.05 },
	}
	for i, info in ipairs(shakeOffsets) do
		local trans = shakeAnim:CreateAnimation("Translation")
		trans:SetOffset(info[1], info[2])
		trans:SetDuration(info[3])
		trans:SetOrder(i)
		trans:SetSmoothing("NONE")
	end
	cast.InterruptShakeAnim = shakeAnim
	--]]

	cast.CustomDelayText = Cast_CustomDelayText
	cast.CustomTimeText = Cast_CustomTimeText
	cast.PostCastInterruptible = Cast_Update
	cast.PostCastStart = Cast_Update
	-- Red and held on interrupt/fail (peer audit 2026-12-15). The old Blizzard-atlas
	-- glow/shake above stays commented out; interrupts flash with CreateInterruptFlash.
	cast.PostCastInterrupted = Cast_PostCastInterrupted
	cast.PostCastFail = Cast_PostCastFail

	cast.InterruptFlash = CreateInterruptFlash(self, cast)

	self.Castbar = cast
	ns.API.CreateCastBarSpark(cast) -- rides the fill edge for every cast (Functions.lua)

end

CastBarMod.CreateUnitFrames = function(self)
	-- The WoW11 start-up builds the frame and then calls Enable, whose OnEnable
	-- builds it again: spawn once, or a second, unanchored copy keeps handling events.
	if (self.frame) then return end

	local unit, name = "player", "PlayerCastBar"

	oUF:RegisterStyle(ns.Prefix..name, style)
	oUF:SetActiveStyle(ns.Prefix..name)

	self.frame = ns.UnitFrame.Spawn(unit, ns.Prefix.."UnitFrame"..name)
	self.frame:EnableMouse(false)
end

CastBarMod.UpdateVisibility = function(self, event, ...)
	if (not self.frame) then return end
	if (InCombatLockdown()) then
		self:RegisterEvent("PLAYER_REGEN_ENABLED", "UpdateVisibility")
		return
	end
	if (event == "PLAYER_REGEN_ENABLED") then
		self:UnregisterEvent("PLAYER_REGEN_ENABLED", "UpdateVisibility")
	end
	local shouldUseCustom = ShouldUseCustomCastbar(self)
	ApplyBlizzardCastbarState(self, shouldUseCustom)
	if (shouldUseCustom) then
		self.frame:Enable()
	else
		self.frame:Disable()
	end
end

CastBarMod.Update = function(self)
end

-- oUF keeps writing the delay text; hiding the font string is all the toggle needs.
CastBarMod.UpdateSettings = function(self)
	local cast = self.frame and self.frame.Castbar
	if (not cast or not cast.Delay) then return end
	local profile = self.db and self.db.profile
	cast.Delay:SetShown(not profile or profile.showDelay ~= false)
	if (cast.InterruptFlash) then
		cast.InterruptFlash:SetEnabled(not profile or profile.interruptFlash ~= false)
	end
end

CastBarMod.OnEnable = function(self)

	self:CreateUnitFrames()
	self:CreateAnchor(HUD_EDIT_MODE_CAST_BAR_LABEL or SHOW_ARENA_ENEMY_CASTBAR_TEXT)

	self:RegisterEvent("CVAR_UPDATE", "UpdateVisibility")
	self:RegisterEvent("PLAYER_ENTERING_WORLD", "UpdateVisibility")
	self:UpdateVisibility("OnEnable")
	self:UpdateSettings()

	ns.MovableModulePrototype.OnEnable(self)
end

CastBarMod.OnInitialize = function(self)
	if (IsAddOnEnabled("Quartz")) then return self:Disable() end

	ns.MovableModulePrototype.OnInitialize(self)
end

CastBarMod.OnDisable = function(self)
	ApplyBlizzardCastbarState(self, false)
end

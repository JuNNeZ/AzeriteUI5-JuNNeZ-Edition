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

local KeyBound = LibStub("LibKeyBound-1.0", true)
local LAB = LibStub("LibActionButton-1.0-GE")

-- Lua API
local ipairs = ipairs
local next = next
local select = select
local string_format = string.format

-- GLOBALS: AutoCastShine_AutoCastStop, AutoCastShine_AutoCastStart
-- GLOBALS: IsModifiedClick, GetBindingKey, GetBindingText, SetBinding
-- GLOBALS: PickupPetAction, GetPetActionInfo, GetPetActionsUsable, GetPetActionCooldown
-- GLOBALS: CreateFrame, CooldownFrame_Set, InCombatLockdown, SetDesaturation
-- GLOBALS: GameTooltip, GameTooltip_SetDefaultAnchor

local PetButton = {}

-- Default button config
local defaults = {
	outOfRangeColoring = "button",
	tooltip = "enabled",
	showGrid = false,
	colors = {
		range = { 1, .15, .15 },
		mana = { .25, .25, 1 }
	},
	hideElements = {
		macro = true,
		hotkey = false,
		equipped = true,
		border = true,
		borderIfEmpty = true
	},
	keyBoundTarget = false,
	keyBoundClickButton = "LeftButton",
	clickOnDown = false,
	flyoutDirection = "UP"
}

ns.PetButtons = {}
ns.PetButton = PetButton
ns.PetButton.defaults = defaults

-- ToShortKey runs some seventy gsubs per key and its answer depends on the key alone.
-- Hotkeys are redrawn on every pet bar refresh, so each key is shortened once.
local shortKeys = {}

local GetShortKey = function(key)
	-- A gamepad key is drawn as the controller's glyphs, whose style follows the
	-- controller in use, so it is not cached.
	if (LAB.IsGamePadKey(key)) then
		return LAB.GetHotkeyText(key)
	end
	local shortKey = shortKeys[key]
	if (not shortKey) then
		shortKey = KeyBound:ToShortKey(key)
		shortKeys[key] = shortKey
	end
	return shortKey
end

local UpdateTooltip = function(self)
	if (GameTooltip:IsForbidden()) then
		return
	end
	GameTooltip_SetDefaultAnchor(GameTooltip, self)
	GameTooltip:SetPetAction(self.id)
end

ns.PetButton.Create = function(id, name, header, buttonConfig)

	local button = CreateFrame("CheckButton", name, header, "PetActionButtonTemplate")
	button.showgrid = 0
	button.id = id
	-- PetActionButtonTemplate carries Blizzard's PetActionButtonMixin, whose
	-- HasAction and GetActionButtonInfo read self.index rather than GetID. We
	-- override HasAction below, but not GetActionButtonInfo, and the template
	-- also inherits PingableActionButtonTemplate through SmallActionButtonTemplate.
	-- The ping system calls GetIsPingable -> GetActionButtonInfo on whatever sits
	-- under the cursor, so without this GetPetActionInfo(nil) threw and a ping
	-- anywhere over the pet bar broke pinging everywhere. Same defect the stance
	-- bar had; see StanceButton.lua.
	button.index = id
	button.parent = header
	button.config = buttonConfig or ns:Copy(defaults)

	-- Retail has a new mixin that overrides some of our meta methods,
	-- so we're doing hard embedding now instead.
	for method,func in next,PetButton do
		button[method] = func
	end

	button:SetID(id)
	button:SetAttribute("type", "pet")
	button:SetAttribute("action", id)
	button:SetAttribute("buttonlock", true)
	button:SetAttribute("buttonLock", true)

	button:RegisterForDrag("LeftButton", "RightButton")

	if (ns.IsRetail) then
		button:RegisterForClicks("AnyUp", "AnyDown")
	else
		button:RegisterForClicks("AnyUp") -- works in retail or require AnyDown too?
	end

	button:UnregisterAllEvents()
	button:SetScript("OnEvent", nil)
	button:SetScript("OnEnter", ns.PetButton.OnEnter)
	button:SetScript("OnLeave", ns.PetButton.OnLeave)
	button:SetScript("OnDragStart", ns.PetButton.OnDragStart)
	button:SetScript("OnReceiveDrag", ns.PetButton.OnReceiveDrag)

	button.NormalTexture = button:GetNormalTexture()

	ns.PetButtons[button] = true

	return button
end

PetButton.UpdateConfig = function(self, buttonConfig)
	self.config = buttonConfig or self.config
	self:Update()
end

PetButton.UpdateAction = function(self)
	self:Update()
end

PetButton.Update = function(self)
	local name, texture, isToken, isActive, autoCastAllowed, autoCastEnabled, spellID = GetPetActionInfo(self.id)

	if (not isToken) then
		self.icon:SetTexture(texture)
		self.tooltipName = name
	else
		self.icon:SetTexture(_G[texture])
		self.tooltipName = _G[name]
	end

	self.isToken = isToken

	if (self.spellDataLoadedCancelFunc) then
		self.spellDataLoadedCancelFunc()
		self.spellDataLoadedCancelFunc = nil
	end

	if (spellID) then
		local spell = Spell:CreateFromSpellID(spellID)
		self.spellDataLoadedCancelFunc = spell:ContinueWithCancelOnSpellLoad(function()
			self.tooltipSubtext = spell:GetSpellSubtext()
			self.spellDataLoadedCancelFunc = nil
		end)
	end

	if (isActive) then
		if (IsPetAttackAction(self.id)) then
			if (self.StartFlash) then
				self:StartFlash()
			end
		else
			if (self.StopFlash) then
				self:StopFlash()
			end
		end
	else
		if (self.StopFlash) then
			self:StopFlash()
		end
	end

	self:SetChecked(isActive)

	local autoCastOverlay = self.AutoCastOverlay
	if (autoCastOverlay and autoCastOverlay.ShowAutoCastEnabled) then
		local showAutoCast = texture and autoCastAllowed and true or false
		autoCastOverlay:SetShown(showAutoCast)
		autoCastOverlay:ShowAutoCastEnabled(showAutoCast and autoCastEnabled or false)
	elseif (autoCastAllowed) then
		if (autoCastEnabled) then
			-- Removed in 11.0.0
			if (self.AutoCastable) then
				self.AutoCastable:Hide()
			end
			-- Removed in 11.0.0
			if (AutoCastShine_AutoCastStart) then
				AutoCastShine_AutoCastStart(self.AutoCastShine)
			end
		else
			-- Removed in 11.0.0
			if (self.AutoCastable) then
				self.AutoCastable:Show()
			end
			-- Removed in 11.0.0
			if (AutoCastShine_AutoCastStop) then
				AutoCastShine_AutoCastStop(self.AutoCastShine)
			end
		end
	else
		-- Removed in 11.0.0
		if (self.AutoCastable) then
			self.AutoCastable:Hide()
		end
		if (AutoCastShine_AutoCastStop) then
			AutoCastShine_AutoCastStop(self.AutoCastShine)
		end
	end

	if (texture) then
		if (GetPetActionsUsable()) then
			self.icon:SetDesaturated(false)
		else
			self.icon:SetDesaturated(true)
		end
		self.icon:Show()
		self:ShowButton()
	else
		self.icon:Hide()
		self:HideButton()
		if (self.showgrid == 0) then

		end
	end
	self:UpdateCooldown()
	self:UpdateHotkeys()
end

PetButton.GetTexture = function(self)
	local name, texture = GetPetActionInfo(self.id)
	return name and texture
end

PetButton.HasAction = function(self)
	return GetPetActionInfo(self.id)
end

PetButton.UpdateCooldown = function(self)
	local start, duration, enable = GetPetActionCooldown(self.id)
	CooldownFrame_Set(self.cooldown, start, duration, enable)
end

PetButton.UpdateHotkeys = function(self)
	local key = self:GetHotkey() or ""
	local hotkey = self.HotKey
	if (key == "" or (self.parent.config.hideElements and self.parent.config.hideElements.hotkey)) then
		hotkey:Hide()
	else
		hotkey:SetText(key)
		hotkey:Show()
	end
end

PetButton.ShowButton = function(self)
	self:SetAlpha(1)
end

PetButton.HideButton = function(self)
	if (self.showgrid == 0 and not self.parent.config.showgrid) then
		self:SetAlpha(0)
	end
end

PetButton.ShowGrid = function(self)
	self.showgrid = self.showgrid + 1
	self:SetAlpha(1)
end

PetButton.HideGrid = function(self)
	if (self.showgrid > 0) then
		self.showgrid = self.showgrid - 1
	end
	if (self.showgrid == 0) and not (GetPetActionInfo(self.id)) and (not self.parent.config.showgrid) then
		self:SetAlpha(0)
	end
end

PetButton.GetHotkey = function(self)
	local key = LAB.PickHotkey(GetBindingKey(format("BONUSACTIONBUTTON%d", self.id))) or LAB.PickHotkey(GetBindingKey("CLICK "..self:GetName()..":LeftButton"))
	return key and KeyBound and GetShortKey(key)
end

PetButton.GetBindings = function(self)
	local keys, binding = "", nil

	binding = string_format("BONUSACTIONBUTTON%d", self.id)
	for i = 1, select("#", GetBindingKey(binding)) do
		local hotKey = select(i, GetBindingKey(binding))
		if (keys ~= "") then
			keys = keys .. ", "
		end
		keys = keys .. GetBindingText(hotKey,"KEY_")
	end

	binding = "CLICK "..self:GetName()..":LeftButton"
	for i = 1, select("#", GetBindingKey(binding)) do
		local hotKey = select(i, GetBindingKey(binding))
		if (keys ~= "") then
			keys = keys .. ", "
		end
		keys = keys.. GetBindingText(hotKey,"KEY_")
	end

	return keys
end

-- Use the same commands as the game's Keybindings list and the bar's overrides.
-- Also clear legacy click bindings so Escape really leaves the slot unbound.
PetButton.SetKey = function(self, key)
	if (InCombatLockdown()) then return end
	SetBinding(key, string_format("BONUSACTIONBUTTON%d", self.id))
	self:UpdateHotkeys()
end

PetButton.ClearBindings = function(self)
	if (InCombatLockdown()) then return end
	for _, binding in ipairs({ string_format("BONUSACTIONBUTTON%d", self.id), "CLICK "..self:GetName()..":LeftButton" }) do
		while GetBindingKey(binding) do
			SetBinding((GetBindingKey(binding)), nil)
		end
	end
	self:UpdateHotkeys()
end

PetButton.OnEnter = function(self)
	self.UpdateTooltip = UpdateTooltip
	self:UpdateTooltip()
end

PetButton.OnLeave = function(self)
	if (GameTooltip:IsForbidden()) then return end
	GameTooltip:Hide()
end

PetButton.OnDragStart = function(self)
	if (InCombatLockdown()) then return end
	if (IsAltKeyDown() and IsControlKeyDown() or IsShiftKeyDown()) or (IsModifiedClick("PICKUPACTION")) then
		self:SetChecked(false)
		PickupPetAction(self.id)
		self:Update()
	end
end

PetButton.OnReceiveDrag = function(self)
	if (InCombatLockdown()) then return end
	if (GetCursorInfo() == "petaction") then
		self:SetChecked(false)
		PickupPetAction(self.id)
		self:Update()
	end
end

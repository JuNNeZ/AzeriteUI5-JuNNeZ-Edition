--[[
# Element: Priority Debuff Icon

Shows a high priority debuff icon, including boss debuffs and dispellable debuffs.

## Widget

PriorityDebuff - Must be a frame.

## Sub-Widgets

icon - A `Texture` used to represent the debuff texture.


--]]

local _, ns = ...
local oUF = ns.oUF or oUF
assert(oUF, 'oUF not loaded')

--local LCD = oUF.isClassic and LibStub('LibClassicDurations', true)
-- Add in support for LibClassicDurations.
local LCD
if (oUF.isClassic) then
	LCD = LibStub and LibStub("LibClassicDurations", true)
	if (LCD) then
		local ADDON, Private = ...
		LCD:RegisterFrame(Private)
	end
end

-- Lua API
local next = next
local select = select
local type = type
local IsSecret = issecretvalue

-- WoW API
-- WoW API (explicitly reference globals to avoid sandboxed nil upvalues)
-- Blizzard_DeprecatedSpecialization (AllowLoadGameType: classic, standard) supplies the
-- raw globals; it does not load on WoW Forever, so prefer the namespace there.
local GetSpecialization = (_G.C_SpecializationInfo and _G.C_SpecializationInfo.GetSpecialization) or _G.GetSpecialization
local GetSpecializationInfo = (_G.C_SpecializationInfo and _G.C_SpecializationInfo.GetSpecializationInfo) or _G.GetSpecializationInfo
local IsUsableSpell = _G.IsUsableSpell
local UnitAura = _G.UnitAura
local UnitCanAttack = _G.UnitCanAttack
local UnitIsCharmed = _G.UnitIsCharmed

-- GetSpellInfo compatibility wrapper (moved to C_Spell.GetSpellInfo in modern WoW)
local GetSpellInfo
if C_Spell and C_Spell.GetSpellInfo then
	-- Modern WoW (Dragonflight+): C_Spell.GetSpellInfo returns a table
	GetSpellInfo = function(spellID)
		if not spellID then return nil end
		local spellInfo = C_Spell.GetSpellInfo(spellID)
		if spellInfo then
			return spellInfo.name, nil, spellInfo.iconID, spellInfo.castTime, spellInfo.minRange, spellInfo.maxRange, spellInfo.spellID, spellInfo.originalIconID
		end
	end
elseif _G.GetSpellInfo then
	-- Legacy WoW (Legion Remix, older Retail): GetSpellInfo is a global function
	GetSpellInfo = _G.GetSpellInfo
else
	-- Fallback: create a no-op function to prevent errors
	GetSpellInfo = function() return nil end
end

-- Player Class Constant
local _,playerClass = _G.UnitClass('player')

-- Higher number means higher priority.
local DispellPriority = {
	['Boss'] 	= 5, -- higher or lower?
	['Magic']	= 4,
	['Curse']	= 3,
	['Disease']	= 2,
	['Poison']	= 1
}

-- Retail
local DispelTypesBySpec = {
	[62] = { -- Arcane Mage
		Curse = true
	},
	[63] = { -- Fire Mage
		Curse = true
	},
	[64] = { -- Frost Mage
		Curse = true
	},
	[65] = { -- Holy Paladin
		Magic = true,
		Poison = true,
		Disease = true
	},
	[66] = { -- Protection Paladin
		Poison = true,
		Disease = true
	},
	[70] = { -- Retribution Paladin
		Poison = true,
		Disease = true
	},
	[102] = { -- Balance Druid
		Curse = true,
		Poison = true
	},
	[103] = { -- Feral Druid
		Curse = true,
		Poison = true
	},
	[104] = { -- Guardian Druid
		Curse = true,
		Poison = true
	},
	[105] = { -- Restoration Druid
		Magic = true,
		Curse = true,
		Poison = true
	},
	[256] = { -- Discipline Priest
		Magic = true,
		Disease = true
	},
	[257] = { -- Holy Priest
		Magic = true,
		Disease = true
	},
	[258] = { -- Shadow Priest
		Magic = true,
		Disease = true
	},
	[262] = { -- Elemental Shaman
		Curse = true
	},
	[263] = { -- Enhancement Shaman
		Curse = true
	},
	[264] = { -- Restoration Shaman
		Magic = true,
		Curse = true
	},
	[268] = { -- Brewmaster Monk
		Poison = true,
		Disease = true
	},
	[269] = { -- Windwalker Monk
		Poison = true,
		Disease = true
	},
	[270] = { -- Mistweaver Monk
		Magic = true,
		Poison = true,
		Disease = true
	},
	[1467] = { -- Devastation Evoker
		Poison = true,
		Disease = function() return IsUsableSpell(GetSpellInfo(374251)) end,
		Curse = function() return IsUsableSpell(GetSpellInfo(374251)) end
	},
	[1468] = { -- Preservation Evoker
		Magic = true,
		Poison = true,
		Disease = function() return IsUsableSpell(GetSpellInfo(374251)) end,
		Curse = function() return IsUsableSpell(GetSpellInfo(374251)) end
	},
	[1473] = { -- Augmentation Evoker
		Poison = true,
		Disease = function() return IsUsableSpell(GetSpellInfo(374251)) end,
		Curse = function() return IsUsableSpell(GetSpellInfo(374251)) end
	},
	[577] = {
		Magic = function() return GetSpellInfo(205604) end, -- Reverse Magic
	},
	[581] = {
		Magic = function() return GetSpellInfo(205604) end, -- Reverse Magic
	}
}

-- Classic and Wrath
local DispelTypesByClass = {
	PRIEST = {
		Magic = true,
		Disease = true,
	},
	MAGE = {
		Curse = true,
	},
	PALADIN = {
		Magic = true,
		Poison = true,
		Disease = true,
	},
	DRUID = {
		Curse = true,
		Poison = true,
	},
	SHAMAN = {
		Disease = true,
		Poison = true,
		-- Shamans 'Cleanse Spirit' restoration talent
		Curse = function() return IsUsableSpell(GetSpellInfo(51886)) end
	},
	WARLOCK = {
		-- Felhunter's Devour Magic or Doomguard's Dispel Magic
		Magic = function() return IsUsableSpell(GetSpellInfo(19736)) or IsUsableSpell(GetSpellInfo(19476)) end
	},
	EVOKER = {
		Bleed = function() return IsUsableSpell(GetSpellInfo(374251)) end,
		Poison = true,
		Disease = function() return IsUsableSpell(GetSpellInfo(374251)) end,
		Curse = function() return IsUsableSpell(GetSpellInfo(374251)) end
	}
}

local function UpdateTooltip(element)
	if(GameTooltip:IsForbidden()) then return end

	-- AzeriteUI: SetUnitAura takes an aura index, not the spellID it was handed here.
	if (element.auraInstanceID and GameTooltip.SetUnitDebuffByAuraInstanceID) then
		GameTooltip:SetUnitDebuffByAuraInstanceID(element.__owner.unit, element.auraInstanceID)
		return
	end
	GameTooltip:SetUnitAura(element.__owner.unit, element.spellID, 'HARMFUL')
end

local function onEnter(self)
	if(GameTooltip:IsForbidden() or not self:IsVisible()) then return end

	-- Avoid parenting GameTooltip to frames with anchoring restrictions,
	-- otherwise it'll inherit said restrictions which will cause issues with
	-- its further positioning, clamping, etc
	GameTooltip:SetOwner(self, 'ANCHOR_CURSOR')

	self:UpdateTooltip()
end

local function onLeave()
	if(GameTooltip:IsForbidden()) then return end

	GameTooltip:Hide()
end

-- Set whether an aura should be blacklisted and not shown
-- element:SetBlacklisted(spellID[, isBlacklisted])
local function SetBlacklisted(element, spellID, isBlacklisted)
	if(not self.blacklistedDebuffs) then
		self.blacklistedDebuffs = {}
	end
	self.blacklistedDebuffs[spellID] = isBlacklisted or nil
end

local function ClearBlacklist(element)
	if(self.blacklistedDebuffs) then
		self.blacklistedDebuffs = nil
	end
end

-- Add auras to the custom debuff filter
-- element:RegisterDebuffs([spellID, priority[, spellID, priority[, ...]]])
local function RegisterDebuffs(element, ...)
	if(not self.customDebuffs) then
		self.customDebuffs = {}
	end
	for i = 1,select('#', ...) do
		local spellID = select(i, ...)
		self.customDebuffs[spellID] = spellID
	end
end

-- Remove auras from the custom debuff filter
-- element:UnregisterDebuffs([spellID[, spellID[, ...]]])
local function UnregisterDebuffs(element, ...)
	if(not self.customDebuffs) then return end
	for i = 1,select('#', ...) do
		local spellID = select(i, ...)
		if(self.customDebuffs[spellID]) then
			self.customDebuffs[spellID] = nil
		end
	end
end

-- Remove all auras from the custom debuff filter
-- element:UnregisterAllDebuffs()
local function UnregisterAllDebuffs(element)
	self.customDebuffs = nil
end

-- AzeriteUI: the scan by aura instance, for clients with C_UnitAuras instance queries
-- (Retail 12 and Forever). The index loop below gave up at the first aura with a secret
-- field, which in combat was usually the first aura, so the icon stayed empty. Here a
-- secret field only means that aura cannot rank by it: boss and custom need readable
-- values, "dispellable" comes from the game's filter (ns.API.GetPlayerDispellableDebuff),
-- and icon and stack text are handed to the widgets unread.
local NativeAuras = _G.C_UnitAuras
local CanScanByInstance = NativeAuras and NativeAuras.GetUnitAuraInstanceIDs and NativeAuras.GetAuraDataByAuraInstanceID and true or false

local function Readable(value)
	if (value == nil or (IsSecret and IsSecret(value))) then return nil end
	return value
end

local function ScanByInstance(self, element, unit, canDispel)
	if (element.forceShow) then
		return nil -- the test icon below
	end
	local API = ns.API
	local bestID, bestData, bestPriority, bestIsBoss, bestIsCustom = nil, nil, -1, nil, nil

	local ok, ids = pcall(NativeAuras.GetUnitAuraInstanceIDs, unit, 'HARMFUL')
	if (ok and type(ids) == 'table') then
		for _, auraInstanceID in ipairs(ids) do
			if (Readable(auraInstanceID)) then
				local okData, auraData = pcall(NativeAuras.GetAuraDataByAuraInstanceID, unit, auraInstanceID)
				if (okData and type(auraData) == 'table') then
					local spellID = Readable(auraData.spellId)
					if (not (spellID and self.blacklistedDebuffs and self.blacklistedDebuffs[spellID])) then
						-- element.bossDispellableOnly: a boss debuff counts only as a dispel (below).
						if (not element.bossDispellableOnly and Readable(auraData.isBossAura) == true and DispellPriority.Boss > bestPriority) then
							bestID, bestData, bestPriority, bestIsBoss, bestIsCustom = auraInstanceID, auraData, DispellPriority.Boss, true, nil
						end
						local custom = spellID and self.customDebuffs and self.customDebuffs[spellID]
						if (custom and custom > bestPriority) then
							bestID, bestData, bestPriority, bestIsBoss, bestIsCustom = auraInstanceID, auraData, custom, nil, true
						end
					end
				end
			end
		end
	end

	-- element.nativeDispel: a native aura slot shows dispels by type (Forever, see
	-- PlayerAuraContainers.CreateBossDebuffDisplay); a scan pick here could disagree.
	if (canDispel and not element.nativeDispel and API and API.GetPlayerDispellableDebuff) then
		local auraInstanceID, auraData = API.GetPlayerDispellableDebuff(unit)
		if (auraInstanceID) then
			local priority = DispellPriority[Readable(auraData and auraData.dispelName) or ''] or 1
			if (priority > bestPriority) then
				bestID, bestData, bestPriority, bestIsBoss, bestIsCustom = auraInstanceID, auraData, priority, nil, nil
			end
		end
	end

	if (bestID) then
		element.auraInstanceID = bestID
		element.spellID = Readable(bestData.spellId)
		if (element.icon) then element.icon:SetTexture(bestData.icon) end
		if (element.count) then
			local count = ''
			if (NativeAuras.GetAuraApplicationDisplayCount) then
				local okCount, text = pcall(NativeAuras.GetAuraApplicationDisplayCount, unit, bestID, 2)
				if (okCount and text ~= nil) then count = text end
			end
			element.count:SetText(count)
		end
		element:Show()
	else
		element.auraInstanceID = nil
		element.spellID = nil
		element:Hide()
	end

	if (element.PostUpdate) then
		local data = bestData or {}
		element:PostUpdate('UNIT_AURA', bestID ~= nil, Readable(data.name), data.icon, nil,
			Readable(data.dispelName), nil, nil, Readable(data.spellId), bestIsBoss, bestIsCustom, bestID, bestData)
	end
	return true
end

local function Update(self, event, unit)
	if(type(unit) ~= "string" or (IsSecret and IsSecret(unit)) or unit ~= self.unit) then return end

	local element = self.PriorityDebuff

	-- WoW12 secret-value guard: UnitAura/FrameXML AuraUtil can throw when aura payloads are secret.
	-- Read auras behind pcall and treat inaccessible payloads as absent for this element.
	local function SafeUnitAuraHarmful(unitToken, index)
		local ok, _name, _icon, _count, _debuffType, _duration, _expirationTime, _unitCaster, _, _, _spellID, _, _isBossDebuff = pcall(UnitAura, unitToken, index, 'HARMFUL')
		if (not ok) then
			return nil
		end
		if (IsSecret and (_name and IsSecret(_name) or _spellID and IsSecret(_spellID) or _debuffType and IsSecret(_debuffType))) then
			return false -- unreadable: skip this aura, keep scanning
		end
		return _name, _icon, _count, _debuffType, _duration, _expirationTime, _unitCaster, _spellID, _isBossDebuff
	end

	-- We can't dispel from charmed or attackable units.
	-- Nor can we dispel if we can't dispel.
	local canAttack = UnitCanAttack('player', unit)
	local isCharmed = UnitIsCharmed(unit)
	if (IsSecret and IsSecret(canAttack)) then canAttack = false end
	if (IsSecret and IsSecret(isCharmed)) then isCharmed = false end
	local canDispel = not canAttack and not isCharmed

	--[[ Callback: PriorityDebuff:PreUpdate(unit)
	Called before the element has been updated.

	* self 		- the PriorityDebuff element
	* unit 		- the unit for which the update has been triggered (string)
	* event 	- the event which caused the update (string)
	--]]
	if(element.PreUpdate) then
		element:PreUpdate(unit,event)
	end

	if (CanScanByInstance and ScanByInstance(self, element, unit, canDispel)) then
		return
	end

	-- Scan auras for dispellable or priority debuffs
	local name, icon, count, debuffType, duration, expirationTime, spellID, isBoss, isCustom
	local priority = -1

	for i = 1,40 do
		local _name, _icon, _count, _debuffType, _duration, _expirationTime, _unitCaster, _spellID, _isBossDebuff = SafeUnitAuraHarmful(unit, i)

		if (_name == nil) then break end

		local isBlacklisted = (not _name) or (self.blacklistedDebuffs and self.blacklistedDebuffs[_spellID])
		if(not isBlacklisted) then

			if(_isBossDebuff) then
				local _priority = DispellPriority.Boss
				if(_priority and _priority > priority) then
					priority = _priority
					name, icon, count, debuffType, duration, expirationTime, spellID, isBoss, isCustom = _name, _icon, _count, _debuffType, _duration, _expirationTime, _spellID, _isBossDebuff, nil
				end
			end

			if(self.dispelTypes and canDispel) then
				local _priority = self.dispelTypes[_debuffType]
				if(_priority and _priority > priority) then
					priority = _priority
					name, icon, count, debuffType, duration, expirationTime, spellID, isBoss, isCustom = _name, _icon, _count, _debuffType, _duration, _expirationTime, _spellID, _isBossDebuff, nil
				end
			end

			if(self.customDebuffs) then
				local _priority = self.customDebuffs[_spellID]
				if(_priority and _priority > priority) then
					priority = _priority
					name, icon, count, debuffType, duration, expirationTime, spellID, isBoss, isCustom = _name, _icon, _count, _debuffType, _duration, _expirationTime, _spellID, _isBossDebuff, true
				end

			end
		end

	end

	-- Just for testing purposes. Tukz' idea.
	if(element.forceShow) then
		priority = 10000
		spellID = 47540
		name, _, icon = GetSpellInfo(spellID)
		count, debuffType, duration, expirationTime = 5, "Magic", 0, 60
	end

	if(priority > 0) then
		element.spellID = spellID

		if(element.icon) then element.icon:SetTexture(icon) end
		if(element.count) then element.count:SetText(count and count > 1 and count or '') end
		if(element.border) then

		end
		if(element.time) then

		end

		element:Show()
	else
		element.spellID = nil
		element:Hide()
	end

	--[[ Callback: PriorityDebuff:PostUpdate(event, isVisible, name, icon, count, debuffType, duration, expirationTime, spellID, isBoss, isCustom)
	Called after the element has been updated.

	* self 				- the PriorityDebuff element
	* event 			- the event that caused the update (string)
	* isVisible 		- whether or not the element is visible (boolean)
	* name 				- name of the debuff (string)
	* icon 				- texture id or path of the debuff (number,string)
	* count 			- stack size of the debuff (number,nil)
	* debuffType 		- The locale-independent magic type of the aura:
						  Curse, Disease, Magic, Poison, otherwise nil.
	* duration 			- The full duration of the aura in seconds (number)
	* expirationTime 	- Time the aura expires compared to GetTime(),
						  e.g. to get the remaining duration: expirationtime - GetTime() (number)
	* spellID 			- The spell ID for e.g. GetSpellInfo() (number)
	* isBoss 			- If the aura was cast by a boss (boolean)
	* isCustom 			- If the aura was on the element's custom debuff list (boolean)
	--]]
	if(element.PostUpdate) then
		element:PostUpdate(event, priority > 0, name, icon, count, debuffType, duration, expirationTime, spellID, isBoss, isCustom)
	end

end

local function UpdateDispelTypes(self, event, unit, ...)
	if(event == 'UNIT_SPELLCAST_SUCCEEDED') then
		local castUnit, _, spellID = ...
		if(type(castUnit) ~= "string" or (IsSecret and IsSecret(castUnit)) or castUnit ~= 'player') then return end

		-- 200749 = 'Activating Specialization'
		-- 384255 = 'Changing Talents'
		if(spellID ~= 200749 and spellID ~= 384255) then return end

	elseif(event == 'CHARACTER_POINTS_CHANGED') then
		-- A 'change' of -1 indicates one used (learning a talent)
		-- A 'change' of 1 indicates one gained (leveling)
		local change = ...
		if (change and change > 0) then return end -- sometimes this can be nil, for some reason.
	end

	local dispelTypes

	if(oUF.isRetail) then
		local specID = GetSpecializationInfo(GetSpecialization() or 1)
		dispelTypes = specID and DispelTypesBySpec[specID]

	elseif(oUF.isClassic or oUF.isWrath) then
		dispelTypes = DispelTypesByClass[playerClass]
	end

	self.dispelTypes = dispelTypes and {} or nil

	-- Copy the table and parse functions
	-- for faster aura processing speed later.
	if(dispelTypes) then
		for dispelType,data in next,dispelTypes do
			local resolved = data
			if (type(data) == "function") then
				resolved = data()
			end

			if (type(resolved) == "number") then
				self.dispelTypes[dispelType] = resolved
			elseif (resolved) then
				self.dispelTypes[dispelType] = DispellPriority[dispelType]
			end
		end
	end
end

local function Path(self, ...)
	--[[ Override: PriorityDebuff.Override(self, event)
	Used to completely override the internal update function.

	* self  - the parent object
	* event - the event triggering the update (string)
	--]]
	return (self.PriorityDebuff.Override or Update) (self, ...)
end

local function ForceUpdate(element)
	return Path(element.__owner, 'ForceUpdate')
end

local function Enable(self, unit)
	local element = self.PriorityDebuff
	if(element) then
		element.__owner = self
		element.ForceUpdate = ForceUpdate

		element.SetBlacklisted = SetBlacklisted
		element.ClearBlacklist = ClearBlacklist
		element.RegisterDebuffs = RegisterDebuffs
		element.UnregisterDebuffs = UnregisterDebuffs
		element.UnregisterAllDebuffs = UnregisterAllDebuffs

		if(element.disableMouse) then
			element.UpdateTooltip = nil
			element:SetScript('OnEnter', nil)
			element:SetScript('OnLeave', nil)
			element:EnableMouse(false)
		else
			element.UpdateTooltip = UpdateTooltip
			element:SetScript('OnEnter', onEnter)
			element:SetScript('OnLeave', onLeave)
			element:SetMouseClickEnabled(false) -- let clicks pass through(?)
			element:SetMouseMotionEnabled(true) -- show debuff tooltips
		end

		self:RegisterEvent('PLAYER_LOGIN', UpdateDispelTypes, true)

		if(oUF.isRetail) then
			self:RegisterEvent('PLAYER_TALENT_UPDATE', UpdateDispelTypes, true)
			self:RegisterEvent('UNIT_SPELLCAST_SUCCEEDED', UpdateDispelTypes, true)
		end

		if(oUF.isClassic or oUF.isWrath) then
			self:RegisterEvent('CHARACTER_POINTS_CHANGED', UpdateDispelTypes, true)
		end

		self:RegisterEvent('UNIT_AURA', Update)

		return true
	end
end

local function Disable(self)
	local element = self.PriorityDebuff
	if(element) then

		self:UnregisterEvent('PLAYER_LOGIN', UpdateDispelTypes)

		if(oUF.isRetail) then
			self:UnregisterEvent('PLAYER_TALENT_UPDATE', UpdateDispelTypes)
			self:UnregisterEvent('UNIT_SPELLCAST_SUCCEEDED', UpdateDispelTypes)
		end

		if(oUF.isClassic or oUF.isWrath) then
			self:UnregisterEvent('CHARACTER_POINTS_CHANGED', UpdateDispelTypes)
		end

		self:UnregisterEvent('UNIT_AURA', Update)

		element:Hide()
	end
end

oUF:AddElement('PriorityDebuff', Path, Enable, Disable)

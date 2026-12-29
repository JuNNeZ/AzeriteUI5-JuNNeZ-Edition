--[[

	The MIT License (MIT)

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

--[[
	Two things for whoever picks the raid up after a wipe (Neil, Discord, 2026-12-29).

	Resurrect offered. UnitHasIncomingResurrection is true only while the cast runs: it
	drops when the cast lands, although the player still has the accept dialog up.
	EllesmereUI and Grid2 call every drop on a still-dead unit an offer, and so also mark
	people whose resurrection was cancelled. Here the group's own cast events rule those
	out: a cast that was interrupted at the drop means no offer was made.

	Other players' spell IDs can be secret. castBarID never is, so an unreadable cast is
	tied to the unit whose incoming flag rose when that cast started. With no evidence
	either way the drop counts as an offer, as it does in those addons. An offer ends
	when the unit lives or after 60 seconds, the dialog's own timeout. A declined offer
	cannot be seen, so it runs out the same way.

	Dead class icon. A dead member's bar is empty and takes the class colour with it. A
	small class icon stands in, with a gold ring on the classes that can resurrect.
]]

local GroupResurrect = {}
ns.GroupResurrect = GroupResurrect

local OFFER_TIME = 60 -- StaticPopupTimeoutSec, the RESURRECT dialog
local WINDOW = .4 -- events of one cast arrive this close together

-- Classes with a resurrection to use after a wipe. Combat-only ones (Rebirth, Raise
-- Ally) do not count. Forever's druids do have Revive (437138 and four more ranks).
local RES_CLASSES = { PRIEST = true, PALADIN = true, SHAMAN = true, DRUID = true }
if (not ns.IsForever) then
	RES_CLASSES.MONK = true
	RES_CLASSES.EVOKER = true
end
GroupResurrect.ResurrectClasses = RES_CLASSES

-- One ID per spell; names cover the ranks, which have an ID each on Forever.
local RES_SPELLS = {
	2006, 7328, 2008, 20484, -- Resurrection, Redemption, Ancestral Spirit, Rebirth
	50769, 437138, -- Revive (Retail, Forever)
	115178, 361227, -- Resuscitate, Return
	212036, 212056, 212048, 212040, 212051, 361178, -- the mass resurrections
	61999, 391054 -- Raise Ally, Intercession
}

local IsSecret = function(value)
	return type(issecretvalue) == "function" and issecretvalue(value) or false
end

-- A plain true; secret and missing answers count as false.
local IsTrue = function(value)
	return not IsSecret(value) and value and true or false
end

local IsDead = function(unit)
	return IsTrue(UnitIsDeadOrGhost(unit)) and not (UnitIsFeignDeath and IsTrue(UnitIsFeignDeath(unit)))
end

local GetGUID = function(unit)
	local guid = unit and UnitGUID(unit)
	if (not IsSecret(guid)) then return guid end
end

--[[ Resurrect offered ]]--

local frames = {} -- frames with a ResurrectIndicator
local states = {} -- [guid] = { incoming, rose, dropped, offered, expires, casts }
local starts = {} -- [castBarID] = time, recent group casts that may be a resurrection
local interrupts = {} -- { time, castBarID, isRes }
local watcher = CreateFrame("Frame")

local resNames
local GetSpellName = function(spellID)
	local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spellID)
	if (not IsSecret(name)) then return name end
end

-- true or false, or nil when the client will not say which spell it is.
local IsResSpell = function(spellID)
	if (IsSecret(spellID) or not spellID) then return end
	if (not resNames) then
		resNames = {}
		for _, id in ipairs(RES_SPELLS) do
			local name = GetSpellName(id)
			if (name) then resNames[name] = true end
		end
	end
	local name = GetSpellName(spellID)
	if (name) then return resNames[name] or false end
end

local IsGroupToken = function(unit)
	return not IsSecret(unit) and type(unit) == "string"
		and (unit == "player" or unit:find("^party%d") or unit:find("^raid%d")) and true or false
end

local RefreshFrames = function(guid)
	for frame in pairs(frames) do
		if (frame.unit and (not guid or GetGUID(frame.unit) == guid) and frame:IsElementEnabled("ResurrectIndicator")) then
			frame.ResurrectIndicator:ForceUpdate()
		end
	end
end

-- Health events are only needed while somebody has an offer.
local UpdateHealthEvents = function()
	for _, state in pairs(states) do
		if (state.expires) then
			watcher:RegisterEvent("UNIT_HEALTH")
			watcher:RegisterEvent("UNIT_FLAGS")
			return
		end
	end
	watcher:UnregisterEvent("UNIT_HEALTH")
	watcher:UnregisterEvent("UNIT_FLAGS")
end

local ClearOffer = function(guid)
	states[guid] = nil
	UpdateHealthEvents()
	RefreshFrames(guid)
end

local SetOffer = function(guid, state)
	local expires = GetTime() + OFFER_TIME
	state.expires = expires
	UpdateHealthEvents()
	C_Timer.After(OFFER_TIME + .1, function()
		if (states[guid] == state and state.expires == expires) then ClearOffer(guid) end
	end)
end

-- Whether this cast is the one that was resurrecting the unit. Known casts decide
-- alone; without one, any readable resurrection could have been it.
local IsCastFor = function(state, castBarID, isRes)
	if (isRes == false) then return false end
	if (next(state.casts)) then
		return castBarID ~= nil and state.casts[castBarID] or false
	end
	return isRes == true
end

local WasInterrupted = function(state, now)
	for index = #interrupts, 1, -1 do
		local cast = interrupts[index]
		if (now - cast.time > WINDOW) then
			table.remove(interrupts, index)
		elseif (IsCastFor(state, cast.castBarID, cast.isRes)) then
			return true
		end
	end
	return false
end

local OnIncomingChanged = function(unit)
	local guid = GetGUID(unit)
	if (not guid) then return end
	local now, state = GetTime(), states[guid]
	-- The event comes once per token (raid5, party1, target); only a change counts.
	if (IsTrue(UnitHasIncomingResurrection(unit))) then
		if (state and state.incoming) then return end
		-- An offer already made survives a second cast on the same player.
		local offered = state and state.expires and state.expires > now or nil
		state = { incoming = true, rose = now, offered = offered, casts = {} }
		states[guid] = state
		for castBarID, time in pairs(starts) do
			if (now - time > WINDOW) then
				starts[castBarID] = nil
			else
				state.casts[castBarID] = true
			end
		end
	elseif (state and state.incoming) then
		state.incoming, state.dropped = nil, now
		if (not IsDead(unit) or (not state.offered and WasInterrupted(state, now))) then
			ClearOffer(guid)
			return
		end
		SetOffer(guid, state)
	else
		return
	end
	RefreshFrames(guid)
end

local OnCast = function(event, unit, spellID, castBarID)
	if (not IsGroupToken(unit)) then return end
	local isRes = IsResSpell(spellID)
	if (isRes == false) then return end
	local now = GetTime()

	if (event == "UNIT_SPELLCAST_START") then
		if (not castBarID) then return end
		for id, time in pairs(starts) do
			if (now - time > WINDOW) then starts[id] = nil end
		end
		starts[castBarID] = now
		for _, state in pairs(states) do
			if (state.incoming and now - state.rose <= WINDOW) then state.casts[castBarID] = true end
		end

	elseif (event == "UNIT_SPELLCAST_SUCCEEDED") then
		-- Two healers on one player: the first to finish made the offer, even though the
		-- flag stays up for the second and falls when that one gives up.
		if (not isRes or not castBarID) then return end
		for _, state in pairs(states) do
			if (state.incoming and state.casts[castBarID]) then state.offered = true end
		end

	else -- UNIT_SPELLCAST_INTERRUPTED, before or after the flag dropped
		interrupts[#interrupts + 1] = { time = now, castBarID = castBarID, isRes = isRes }
		for guid, state in pairs(states) do
			if (state.dropped and not state.offered and now - state.dropped <= WINDOW
				and IsCastFor(state, castBarID, isRes)) then
				ClearOffer(guid)
			end
		end
	end
end

-- The unit was offered a resurrection and has not answered it.
GroupResurrect.IsOffered = function(unit)
	local guid = GetGUID(unit)
	local state = guid and states[guid]
	return state and not state.incoming and state.expires and GetTime() < state.expires and IsDead(unit) or false
end

local CAST_EVENTS = { "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_INTERRUPTED" }
local UpdateCastEvents = function()
	local method = IsInGroup() and "RegisterEvent" or "UnregisterEvent"
	for _, event in ipairs(CAST_EVENTS) do watcher[method](watcher, event) end
end

watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
watcher:RegisterEvent("GROUP_ROSTER_UPDATE")
watcher:RegisterEvent("INCOMING_RESURRECT_CHANGED")
watcher:SetScript("OnEvent", function(_, event, unit, _, spellID, ...)
	if (event == "UNIT_HEALTH" or event == "UNIT_FLAGS") then
		local guid = GetGUID(unit)
		local state = guid and states[guid]
		if (state and state.expires and not IsDead(unit)) then ClearOffer(guid) end
	elseif (event == "INCOMING_RESURRECT_CHANGED") then
		OnIncomingChanged(unit)
	elseif (event == "PLAYER_ENTERING_WORLD" or event == "GROUP_ROSTER_UPDATE") then
		UpdateCastEvents()
		if (event == "PLAYER_ENTERING_WORLD") then
			states, starts, interrupts = {}, {}, {}
			UpdateHealthEvents()
			RefreshFrames()
		end
	else
		-- The interrupted event carries interruptedBy ahead of castBarID.
		OnCast(event, unit, spellID, (select(event == "UNIT_SPELLCAST_INTERRUPTED" and 2 or 1, ...)))
	end
end)

-- The game's own icon while the cast runs; the same art in green once it is offered.
local ResurrectIndicator_PostUpdate = function(element, incoming)
	local offered = not IsTrue(incoming) and GroupResurrect.IsOffered(element.__owner.unit)
	element:SetDesaturated(offered)
	if (offered) then
		element:SetVertexColor(.25, 1, .35)
		element:Show()
	else
		element:SetVertexColor(1, 1, 1)
	end
end

ns.oUF:RegisterInitCallback(function(frame)
	local element = frame.ResurrectIndicator
	if (not element or frames[frame]) then return end
	frames[frame] = true
	element.PostUpdate = ResurrectIndicator_PostUpdate
end)

--[[ Dead class icon ]]--

local CIRCLE = [[Interface\CharacterFrame\TempPortraitAlphaMask]]

local CreateCircle = function(holder, layer, inset)
	local texture = holder:CreateTexture(nil, layer)
	texture:SetPoint("TOPLEFT", inset, -inset)
	texture:SetPoint("BOTTOMRIGHT", -inset, inset)
	local mask = holder:CreateMaskTexture()
	mask:SetAllPoints(texture)
	mask:SetTexture(CIRCLE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	texture:AddMaskTexture(mask)
	return texture
end

GroupResurrect.CreateClassIcon = function(parent)
	local holder = CreateFrame("Frame", nil, parent)
	holder:Hide()
	holder.Ring = CreateCircle(holder, "BACKGROUND", 0)
	holder.Icon = CreateCircle(holder, "ARTWORK", 2)
	return holder
end

GroupResurrect.UpdateClassIcon = function(holder, unit, profile)
	if (not unit or profile.showDeadClassIcon == false or not IsDead(unit)) then
		holder:Hide()
		return
	end
	local _, class = UnitClass(unit)
	local canResurrect = not IsSecret(class) and class and RES_CLASSES[class]
	if (IsSecret(class) or not class or (profile.deadClassIconResOnly and not canResurrect)) then
		holder:Hide()
		return
	end
	holder.Icon:SetAtlas("classicon-" .. class:lower(), false)
	if (canResurrect) then
		holder.Ring:SetColorTexture(1, .82, .1, 1)
	else
		holder.Ring:SetColorTexture(0, 0, 0, .85)
	end
	holder:Show()
end

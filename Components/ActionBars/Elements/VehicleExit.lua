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

if (ns.NativeController and ns.NativeController.IsActive()) then return end

local L = LibStub("AceLocale-3.0"):GetLocale((...))

local VehicleExit = ns:NewModule("VehicleExit", ns.MovableModulePrototype, "LibMoreEvents-1.0", "AceHook-3.0")

-- GLOBALS: GameTooltip, GameTooltip_SetDefaultAnchor, Minimap, UIParent
-- GLOBALS: CreateFrame, RegisterStateDriver
-- GLOBALS: UnitOnTaxi, IsMounted, PetCanBeDismissed, PetDismiss, TaxiRequestEarlyLanding
-- GLOBALS: TAXI_CANCEL, TAXI_CANCEL_DESCRIPTION
-- GLOBALS: PET_DISMISS, NEWBIE_TOOLTIP_UNIT_PET_DISMISS
-- GLOBALS: BINDING_NAME_VEHICLEEXIT
-- GLOBALS: C_Map, C_TaxiMap, C_Timer, Enum, GetNumRoutes, GetTaxiMapID, GetTime, hooksecurefunc
-- GLOBALS: TaxiGetNodeSlot, TaxiNodeName, UnitPosition, issecretvalue

-- Lua API
local ipairs = ipairs
local table_remove = table.remove
local unpack = unpack

-- WoW API. C_ActionBar since 12.0.0 on Retail and Forever; the global only
-- survives in Blizzard's deprecation fallbacks (loadDeprecationFallbacks CVar).
local IsPossessBarVisible = (C_ActionBar and C_ActionBar.IsPossessBarVisible) or _G.IsPossessBarVisible
-- Forever's native PossessActionBar handles cancellation with CancelPetPossess.
local IsDismissablePossession = function()
	return not ns.IsForever and IsPossessBarVisible() and PetCanBeDismissed()
end

-- Addon API
local Colors = ns.Colors

-- The minimap's own default placement, mirrored from Components/Misc/Minimap.lua:
-- 40 out from the lower right corner of the screen, and 198 wide. Only used to
-- work out where a detached button starts out, so drift here costs nothing more
-- than a first position the player is about to change anyway.
local MINIMAP_DEFAULT_INSET = 40
local MINIMAP_DEFAULT_SIZE = 198

-- How close, in yards, the flight must have come to a stop before flying away
-- from it again counts as having passed it.
local STOP_RADIUS = 500

local defaults = { profile = ns:Merge({
	useCustomPosition = false,
	customPositionInitialized = false
}, ns.MovableModulePrototype.defaults) }

-- Generate module defaults on the fly
-- to recalculate default values relying on
-- changing factors like user interface scale.
VehicleExit.GenerateDefaults = function(self)
	local config = ns.GetConfig("VehicleExitButton")
	local position = config and config.VehicleExitButtonPosition

	-- The default custom position is the one the button already has with an
	-- untouched minimap: in from the map's default corner to its center, then
	-- back out along the ring to the upper left.
	local ringX = (position and position[4]) or 0
	local ringY = (position and position[5]) or 0
	local inset = MINIMAP_DEFAULT_INSET + MINIMAP_DEFAULT_SIZE/2
	local scale = ns.API.GetEffectiveScale()

	defaults.profile.savedPosition = {
		scale = scale,
		[1] = "BOTTOMRIGHT",
		[2] = (ringX - inset) * scale,
		[3] = (ringY + inset) * scale
	}

	return defaults
end

-- The stops ahead on the flight just chosen, in order, each with its name and
-- world position. Flight masters the player hasn't found are flown past.
local ReadStops = function(slot)
	local hops = GetNumRoutes(slot)
	local mapID = GetTaxiMapID()
	if (not hops or hops < 1 or not mapID) then return end

	local nodes = {}
	for _, node in ipairs(C_TaxiMap.GetAllTaxiNodes(mapID) or {}) do
		nodes[node.slotIndex] = node
	end

	local stops = {}
	for hop = 1, hops do
		local toSlot = TaxiGetNodeSlot(slot, hop, false)
		local node = nodes[toSlot]
		if (hop == hops or not node or node.state ~= Enum.FlightPathState.Unreachable) then
			local stop = { name = TaxiNodeName(toSlot) }
			if (node and node.position) then
				local _, position = C_Map.GetWorldPosFromMapPos(mapID, node.position)
				if (position) then
					stop.x, stop.y = position:GetXY()
				end
			end
			stops[#stops + 1] = stop
		end
	end
	return stops
end

local ExitButton_OnEnter = function(self)
	if (GameTooltip:IsForbidden()) then return end

	GameTooltip_SetDefaultAnchor(GameTooltip, self)

	if (UnitOnTaxi("player")) then
		GameTooltip:AddLine(TAXI_CANCEL)
		GameTooltip:AddLine(TAXI_CANCEL_DESCRIPTION, unpack(Colors.green))
		local stop = VehicleExit:GetNextStop()
		if (stop) then
			GameTooltip:AddLine(L["Next stop: %s"]:format(stop), 1, 1, 1)
		end
	elseif (IsMounted()) then
		GameTooltip:AddLine(BINDING_NAME_DISMOUNT)
	elseif (IsDismissablePossession()) then
		GameTooltip:AddLine(PET_DISMISS)
		GameTooltip:AddLine(NEWBIE_TOOLTIP_UNIT_PET_DISMISS, unpack(Colors.green))
	else
		GameTooltip:AddLine(BINDING_NAME_VEHICLEEXIT)
	end
	GameTooltip:Show()
end

local ExitButton_OnLeave = function(self)
	if (GameTooltip:IsForbidden()) then return end
	GameTooltip:Hide()
end

-- Lights the button up while a landing request stands. Blizzard disables its own
-- button for this, but ours is secure and can't be disabled in combat.
local ExitButton_SetLandingRequested = function(self, requested)
	self.landingRequested = requested
	self.Glow:SetShown(requested)
end

-- Runs on both the press and the release, so the request is sent only once per flight.
local ExitButton_PostClick = function(self, button)
	if (UnitOnTaxi("player")) then
		if (not self.landingRequested) then
			TaxiRequestEarlyLanding()
			ExitButton_SetLandingRequested(self, true)
		end
	elseif (IsDismissablePossession()) then
		PetDismiss()
	end
end

-- The minimap attached position: the button rides the map ring at its upper
-- left and matches the map's scale. This is where it has always been, and
-- where it stays unless the player asks for a position of their own.
VehicleExit.UpdateAttachedPosition = function(self)
	if (not self.frame) then return end

	local config = ns.GetConfig("VehicleExitButton")
	local point, relFrame, relPoint, x, y = unpack(config.VehicleExitButtonPosition)

	self.frame:SetScale(Minimap:GetScale())
	self.frame:ClearAllPoints()
	self.frame:SetPoint(point, relFrame, relPoint, x, y)
end

-- Sends the position pass to the minimap ring for as long as the player has
-- not asked for a position of their own. Returning true stops the prototype
-- from applying the saved position on top of what we just set.
VehicleExit.PreUpdatePositionAndScale = function(self)
	if (self.db.profile.useCustomPosition) then return end

	self:UpdateAttachedPosition()

	return true
end

-- The mover anchor is only worth showing while the button has a position of
-- its own. Dragging it in attached mode would move nothing.
VehicleExit.PostUpdateAnchor = function(self)
	if (not self.anchor) then return end

	if (self.db.profile.useCustomPosition) then
		self.anchor:Enable()
	else
		self.anchor:Disable()
	end
end

-- Records where the button is right now, in the shape the frame mover saves
-- positions in. Handing the player a button that teleports across the screen
-- the moment they detach it would be a poor way to start a drag.
VehicleExit.SnapshotPosition = function(self)
	local config = self.db.profile.savedPosition
	if (not config or not self.frame) then return end

	-- No rect to measure yet, so leave the default in place.
	if (not self.frame:GetCenter()) then return end

	local point, x, y = ns.API.GetPosition(self.frame)
	if (not point) then return end

	-- GetPosition answers in the frame's own units, saved positions are kept
	-- in UIParent's. The frame's scale is what converts between the two.
	local scale = self.frame:GetScale()

	config.scale = scale
	config[1] = point
	config[2] = x * scale
	config[3] = y * scale
end

-- Called by the options menu. Attaching and detaching both change whether the
-- minimap's auto-hide has any business touching this button, so the minimap
-- module is told either way.
VehicleExit.SetUseCustomPosition = function(self, enable)
	local db = self.db.profile

	enable = enable and true or false
	if (db.useCustomPosition == enable) then return end

	-- On the first detach only. After that the saved position is the player's,
	-- and toggling the option off and back on has to hand it back unchanged.
	if (enable and not db.customPositionInitialized) then
		self:SnapshotPosition()
		db.customPositionInitialized = true
	end

	db.useCustomPosition = enable

	self:UpdateSettings()
end

VehicleExit.UpdateSettings = function(self)
	self:UpdatePositionAndScale()
	self:UpdateAnchor()

	local minimap = ns:GetModule("Minimap", true)
	if (minimap and minimap.UpdateVehicleExitButton) then
		minimap:UpdateVehicleExitButton()
	end
end

VehicleExit.NoteFlight = function(self, slot)
	self:ClearFlight()
	self.stops = ReadStops(slot)
	self.flightChosen = GetTime()
end

-- Only a flight with stops on the way has anything to follow.
VehicleExit.StartFlight = function(self)
	-- Losing control long after the click is something else, such as a stun
	-- after a flight the server refused.
	if (self.stops and GetTime() - self.flightChosen > 8) then
		self:ClearFlight()
	end
	if (self.stops and #self.stops > 1 and not self.stopTicker) then
		self.stopTicker = C_Timer.NewTicker(1, function() self:UpdateNextStop() end)
	end
end

VehicleExit.ClearFlight = function(self)
	if (self.stopTicker) then
		self.stopTicker:Cancel()
		self.stopTicker = nil
	end
	self.stops = nil
end

-- A stop is behind us once we have been close to it and started moving away.
VehicleExit.UpdateNextStop = function(self)
	local stops = self.stops
	local stop = stops and stops[1]
	if (not stop or #stops < 2) then return end

	local x, y = UnitPosition("player")
	if ((issecretvalue and issecretvalue(x)) or not x or not stop.x) then return end

	local distance = ((x - stop.x)^2 + (y - stop.y)^2)^.5
	if (stop.distance and stop.distance < STOP_RADIUS and distance > stop.distance) then
		table_remove(stops, 1)
	else
		stop.distance = distance
	end
end

-- Nothing when we can't know: after a reload, or a stop without a position.
VehicleExit.GetNextStop = function(self)
	local stop = self.stops and self.stops[1]
	if (not stop or (#self.stops > 1 and not stop.x)) then return end
	return stop.name
end

-- Combat and the frame mover are handled by the movable module prototype,
-- which owns PLAYER_ENTERING_WORLD and the two regen events. The scale events
-- mean the position needs recalculating. Control is lost when a flight starts
-- and regained when it ends, and either one clears the last landing request.
VehicleExit.OnEvent = function(self, event, ...)
	if (event == "UI_SCALE_CHANGED" or event == "DISPLAY_SIZE_CHANGED") then
		self:UpdatePositionAndScale()
	elseif (event == "PLAYER_CONTROL_LOST" or event == "PLAYER_CONTROL_GAINED") then
		ExitButton_SetLandingRequested(self.Button, false)
		if (event == "PLAYER_CONTROL_LOST") then
			self:StartFlight()
		else
			self:ClearFlight()
		end
	end
end

VehicleExit.OnEnable = function(self)

	local config = ns.GetConfig("VehicleExitButton")

	local button = CreateFrame("CheckButton", ns.Prefix.."VehicleExitButton", UIParent, "SecureActionButtonTemplate")
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel(100)
	button:SetPoint(unpack(config.VehicleExitButtonPosition))
	button:SetSize(unpack(config.VehicleExitButtonSize))
	button:SetScript("OnEnter", ExitButton_OnEnter)
	button:SetScript("OnLeave", ExitButton_OnLeave)
	button:SetScript("PostClick", ExitButton_PostClick)
	button:SetAttribute("type", "macro")

	-- self.Button is what the minimap module looks this button up as, self.frame
	-- is what the movable module prototype positions. Same button.
	self.Button = button
	self.frame = button

	button:SetAttribute("macrotext", "/leavevehicle [@vehicle,exists,canexitvehicle]\n/dismount [mounted]")
	button:RegisterForClicks("AnyUp", "AnyDown")
	local possession = ns.IsForever and "" or "[possessbar]"
	RegisterStateDriver(button, "visibility", "[@vehicle,exists,canexitvehicle]"..possession.."[mounted]show;hide")

	local texture = button:CreateTexture(nil, "ARTWORK", nil, 1)
	texture:SetPoint(unpack(config.VehicleExitButtonTexturePosition))
	texture:SetSize(unpack(config.VehicleExitButtonTextureSize))
	texture:SetTexture(config.VehicleExitButtonTexture)

	button.Texture = texture

	local glow = button:CreateTexture(nil, "ARTWORK", nil, 2)
	glow:SetAllPoints(texture)
	glow:SetTexture(config.VehicleExitButtonTexture)
	glow:SetBlendMode("ADD")
	glow:Hide()

	button.Glow = glow

	self:RegisterEvent("DISPLAY_SIZE_CHANGED", "OnEvent")
	self:RegisterEvent("UI_SCALE_CHANGED", "OnEvent")
	self:RegisterEvent("PLAYER_CONTROL_LOST", "OnEvent")
	self:RegisterEvent("PLAYER_CONTROL_GAINED", "OnEvent")

	hooksecurefunc("TakeTaxiNode", function(slot) self:NoteFlight(slot) end)

	self:SecureHook(Minimap, "SetScale", "UpdatePositionAndScale")

	self:CreateAnchor(L["Dismount Button"])

	ns.MovableModulePrototype.OnEnable(self)
end

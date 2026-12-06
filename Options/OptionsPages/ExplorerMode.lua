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

local Options = ns:GetModule("Options")

-- Player Constants
local _,playerClass = UnitClass("player")

local getmodule = function()
	local module = ns:GetModule("ExplorerMode", true)
	if (module and module:IsEnabled()) then
		return module
	end
end

local setter = function(info,val)
	local module, key = getmodule(), info[#info]
	if (not ns.LayoutPresets or not ns.LayoutPresets:SaveSetting("ExplorerMode", key, val)) then
		module.db.profile[key] = val
	end
	module:UpdateSettings()
end

local getprofile = function()
	local saved = getmodule().db.profile
	return ns.LayoutPresets and ns.LayoutPresets:GetSettings("ExplorerMode", saved) or saved
end

local getter = function(info)
	return getprofile()[info[#info]]
end

local setterReverse = function(info,val)
	setter(info, not val)
end

local getterReverse = function(info)
	return not getter(info)
end

-- These switches show the opposite of what they store. The panel is told, so it
-- compares and reverts their defaults the way they read (Options/Kit/Defaults.lua
-- SetInverted; Options Navigation Review 2026-11-22, B3).
if (ns.OptionsKit and ns.OptionsKit.Defaults and ns.OptionsKit.Defaults.SetInverted) then
	ns.OptionsKit.Defaults.SetInverted(getterReverse)
end

local isdisabled = function(info)
	return info[#info] ~= "enabled" and not getprofile().enabled
end

local getoption = function(info,option)
	return getprofile()[option]
end

local GenerateOptions = function()
	if (not getmodule()) then return end

	local options = {
		name = L["Explorer Mode"],
		type = "group",
		args = {
			explorerermodedesc = {
				name = L["Explorer Mode is a collection of settings that affect primarily the action bars and player unit frame, allowing them to fade out in various situations to get a more immersive experience."].."\n ",
				type = "description",
				fontSize = "medium",
				order = 1
			},
			enabled = {
				name = L["Enable Explorer Mode"],
				desc = L["Enables the immersive Explorer Mode"],
				type = "toggle", width = "full",
				set = setter, get = getter,
				order = 2
			},
			explorermodedelayspacer = {
				name = "\n ", type = "description", fontSize = "medium", hidden = isdisabled,
				order = 9
			},
			explorermodedelayheader = {
				name = L["When to Start Explorer Mode"],
				desc = "",
				type = "header",
				disabled = isdisabled, hidden = isdisabled,
				order = 10
			},
			explorerermodedelaydesc = {
				name = L["You can choose to have a delay before Explorer Mode starts after loading screens."].."\n ",
				type = "description",
				fontSize = "medium",
				disabled = isdisabled, hidden = isdisabled,
				order = 11
			},
			delayOnLogin = {
				name = L["After logging into the game"],
				desc = L["How many seconds to wait after logging in before Explorer Mode starts fading anything. Set to 0 to start immediately."],
				order = 15,
				type = "range", width = "full", min = 0, max = 15, step = 1,
				set = setter, get = getter, hidden = isdisabled,
			},
			delayOnReload = {
				name = L["After reloading the user interface"],
				desc = L["How many seconds to wait after a user interface reload before Explorer Mode starts fading anything. Set to 0 to start immediately."],
				order = 16,
				type = "range", width = "full", min = 0, max = 15, step = 1,
				set = setter, get = getter, hidden = isdisabled,
			},
			delayOnZoning = {
				name = L["After other loading screens"],
				desc = L["How many seconds to wait after any other loading screen before Explorer Mode starts fading anything. Set to 0 to start immediately."],
				order = 17,
				type = "range", width = "full", min = 0, max = 15, step = 1,
				set = setter, get = getter, hidden = isdisabled,
			},
			delayOnCombatEnd = {
				name = L["After combat ends"],
				desc = L["How many seconds to wait after leaving combat before Explorer Mode fades your interface out again. Set to 0 to fade immediately."],
				order = 18,
				type = "range", width = "full", min = 0, max = 15, step = 1,
				set = setter, get = getter, hidden = isdisabled,
			},
			explorermodesituationsspacer = {
				name = "\n ", type = "description", fontSize = "medium", hidden = isdisabled,
				order = 19
			},
			explorermodesituationsheader = {
				name = L["When to Exit Explorer Mode"],
				desc = "",
				type = "header",
				disabled = isdisabled, hidden = isdisabled,
				order = 20
			},
			explorermodesituationsdesc = {
				name = L["Here you can select which situations should be considered unsafe and exit Explorer Mode."].."\n ",
				type = "description",
				fontSize = "medium",
				disabled = isdisabled, hidden = isdisabled,
				order = 21
			},
			fadeInCombat = {
				name = L["While engaged in combat"],
				desc = L["Keep your interface visible while you are in combat."],
				type = "toggle", width = "full",
				set = setterReverse, get = getterReverse, disabled = isdisabled, hidden = isdisabled,
				order = 22
			},
			fadeWithLowHealth = {
				name = L["While having low health"],
				desc = L["Keep your interface visible while your health is below the threshold set below."],
				type = "toggle", width = "full",
				set = setterReverse, get = getterReverse, disabled = isdisabled, hidden = isdisabled,
				order = 23
			},
			fadeThresholdHealth = {
				name = L["Set the low health threshold"],
				desc = L["Sets the threshold in a percentage of maximum health for when Explorer Mode will exit."],
				order = 24,
				type = "range", width = "full", min = 30, max = 90, step = 5,
				hidden = function(info) return isdisabled(info) or getoption(info, "fadeWithLowHealth") end,
				set = function(info,value) setter(info,value/100) end,
				get = function(info) return getter(info)*100 end
			},
			fadeThresholdHealthspacer = {
				name = "\n ", type = "description", fontSize = "medium",
				hidden = function(info) return isdisabled(info) or getoption(info, "fadeWithLowHealth") end,
				order = 25
			},
			fadeWithLowMana = {
				name = L["While having low mana"],
				desc = L["Keep your interface visible while your mana is below the threshold set below."],
				type = "toggle", width = "full",
				set = setterReverse, get = getterReverse, disabled = isdisabled, hidden = isdisabled,
				order = 26
			},
			fadeThresholdMana = {
				name = L["Set the low mana threshold"],
				desc = L["Sets the threshold in a percentage of maximum mana for when Explorer Mode will exit."],
				order = 27,
				type = "range", width = "full", min = 30, max = 90, step = 5,
				hidden = function(info) return isdisabled(info) or getoption(info, "fadeWithLowMana") end,
				set = function(info,value) setter(info,value/100) end,
				get = function(info) return getter(info)*100 end
			},
			fadeThresholdManaspacer = {
				name = "\n ", type = "description", fontSize = "medium",
				hidden = function(info) return isdisabled(info) or getoption(info, "fadeWithLowMana") end,
				order = 28
			},
			fadeThresholdManaInForms = {
				name = L["Set the low mana threshold in Druid forms"],
				desc = L["Sets the threshold in a percentage of maximum mana for when Explorer Mode will exit when in a Druid shapeshift form not currently having mana as the primary resource."],
				order = 29,
				type = "range", width = "full", min = 30, max = 90, step = 5,
				disabled = function(info) return (playerClass ~= "DRUID") end,
				hidden = function(info) return isdisabled(info) or getoption(info, "fadeWithLowMana") end,
				set = function(info,value) setter(info,value/100) end,
				get = function(info) return getter(info)*100 end
			},
			fadeThresholdManaInFormsspacer = {
				name = "\n ", type = "description", fontSize = "medium",
				hidden = function(info) return isdisabled(info) or getoption(info, "fadeWithLowMana") end,
				order = 30
			},
			--fadeThresholdEnergy = {
			--	name = L["Set the Low Energy/Focus threshold"],
			--	desc = L["Sets the threshold in a percentage of maximum energy or focus for when Explorer Mode will exit."],
			--	order = 31,
			--	type = "range", width = "full", min = 0, max = 100, step = 5,
			--	hidden = function(info) return isdisabled(info) or getoption(info, "fadeWithLowMana") end,
			--	set = function(info,value) setter(info,value/100) end,
			--	get = function(info) return getter(info)*100 end
			--},
			--fadeThresholdEnergyspacer = {
			--	name = "\n ", type = "description", fontSize = "medium",
			--	hidden = function(info) return isdisabled(info) or getoption(info, "fadeWithLowMana") end,
			--	order = 30
			--},
			fadeInGroups = {
				name = L["While in a group"],
				desc = L["Keep your interface visible while you are in a party or raid."],
				type = "toggle", width = "full",
				set = setterReverse, get = getterReverse, disabled = isdisabled, hidden = isdisabled,
				order = 33
			},
			fadeInInstances = {
				name = L["While in an instance"],
				desc = L["Keep your interface visible while you are inside a dungeon, raid or battleground."],
				type = "toggle", width = "full",
				set = setterReverse, get = getterReverse, disabled = isdisabled, hidden = isdisabled,
				order = 35
			},
			-- Separate from instances, so a player who lets the interface fade in
			-- dungeons still keeps it during a key. Retail only, like Mythic+ itself.
			-- A key is always inside an instance, so "While in an instance" already keeps
			-- the interface up and this switch could change nothing. "While in a group"
			-- does not grey it out: a key can be run solo, and then it is not a group.
			fadeInMythicPlus = {
				name = L["During a Mythic+ key"],
				desc = L["Keep your interface visible while a Mythic+ key is running, even if you let it fade in other instances."],
				type = "toggle", width = "full",
				set = setterReverse, get = getterReverse,
				disabled = function(info) return isdisabled(info) or (not getoption(info, "fadeInInstances")) end,
				hidden = function(info) return (not ns.IsRetailContent) or isdisabled(info) end,
				order = 35.5
			},
			fadeWithFriendlyTarget = {
				name = L["While having a friendly target"],
				desc = L["Keep your interface visible while you have a friendly target selected."],
				type = "toggle", width = "full",
				set = setterReverse, get = getterReverse, disabled = isdisabled, hidden = isdisabled,
				order = 40
			},
			fadeWithHostileTarget = {
				name = L["While having a hostile target"],
				desc = L["Keep your interface visible while you have a hostile target selected."],
				type = "toggle", width = "full",
				set = setterReverse, get = getterReverse, disabled = isdisabled, hidden = isdisabled,
				order = 45
			},
			fadeWithDeadTarget = {
				name = L["While having a dead target"],
				desc = L["Keep your interface visible while you have a dead target selected. Unavailable while neither friendly nor hostile targets keep it visible."],
				type = "toggle", width = "full",
				set = setterReverse, get = getterReverse, disabled = function(info) return isdisabled(info) or (getoption(info, "fadeWithFriendlyTarget") and getoption(info, "fadeWithHostileTarget")) end,
				hidden = isdisabled,
				order = 46
			},
			fadeWithFocusTarget = {
				name = L["While having a focus target"],
				desc = L["Keep your interface visible while you have a focus target set."],
				type = "toggle", width = "full",
				set = setterReverse, get = getterReverse, disabled = isdisabled, hidden = isdisabled,
				order = 50
			},
			fadeInVehicles = {
				name = L["While having any sort of replacement actionbar"],
				desc = L["Exits Explorer Mode when in vehicles, when possessing a unit or any other situation that would replace your character's action bar with a temporary one."],
				type = "toggle", width = "full",
				set = setterReverse, get = getterReverse, disabled = isdisabled, hidden = isdisabled,
				order = 55
			},
			elementsspacer = {
				name = "\n ", type = "description", fontSize = "medium", hidden = isdisabled,
				order = 99
			},
			explorermodeframeheader = {
				name = L["Elements to Fade"],
				desc = "",
				type = "header",
				hidden = isdisabled,
				order = 100
			},
			fadeActionBars = {
				name = L["Fade action bars"],
				desc = L["Include your action bars in what Explorer Mode fades out."],
				type = "toggle", width = "full",
				set = setter, get = getter, disabled = isdisabled, hidden = isdisabled,
				order = 130
			},
			fadePetBar = {
				name = L["Fade pet bar"],
				desc = L["Include your pet bar in what Explorer Mode fades out."],
				type = "toggle", width = "full",
				set = setter, get = getter, disabled = isdisabled, hidden = isdisabled,
				order = 131
			},
			fadeStanceBar = {
				name = L["Fade stance bar"],
				desc = L["Include your stance bar in what Explorer Mode fades out."],
				type = "toggle", width = "full",
				set = setter, get = getter, disabled = isdisabled, hidden = isdisabled,
				order = 132
			},
			fadePlayerFrame = {
				name = L["Fade player unit frame"],
				desc = L["Include your player unit frame in what Explorer Mode fades out."],
				type = "toggle", width = "full",
				set = setter, get = getter, disabled = isdisabled, hidden = isdisabled,
				order = 139
			},
			fadePlayerClassPower = {
				name = L["Fade player class power frame"],
				desc = L["Include your class power display, such as combo points or runes, in what Explorer Mode fades out."],
				type = "toggle", width = "full",
				set = setter, get = getter, disabled = isdisabled, hidden = isdisabled,
				order = 140
			},
			fadePetFrame = {
				name = L["Fade pet unit frame"],
				desc = L["Include your pet unit frame in what Explorer Mode fades out."],
				type = "toggle", width = "full",
				set = setter, get = getter, disabled = isdisabled, hidden = isdisabled,
				order = 141
			},
			fadeFocusFrame = {
				name = L["Fade focus unit frame"],
				desc = L["Include your focus unit frame in what Explorer Mode fades out."],
				type = "toggle", width = "full",
				set = setter, get = getter, disabled = isdisabled, hidden = isdisabled,
				order = 142
			},
			fadeTracker = {
				name = L["Fade objectives tracker"],
				desc = L["Include the objectives tracker in what Explorer Mode fades out."],
				type = "toggle", width = "full",
				set = setter, get = getter, disabled = isdisabled, hidden = isdisabled,
				order = 150
			},
			fadeChatFrames = {
				name = L["Fade chat windows"],
				desc = L["Include your chat windows in what Explorer Mode fades out."],
				type = "toggle", width = "full",
				set = setter, get = getter, disabled = isdisabled, hidden = isdisabled,
				order = 160
			},
			fadeCooldownManager = {
				name = L["Fade Cooldown Manager"],
				desc = L["Include Blizzard's Cooldown Manager in what Explorer Mode fades out."],
				type = "toggle", width = "full",
				set = setter, get = getter, disabled = isdisabled, hidden = isdisabled,
				order = 170
			}
		}
	}

	-- These three main sections make a short tab strip without moving option keys.
	local renderer = ns.OptionsKit and ns.OptionsKit.Renderer
	if (renderer and renderer.SetNavigation) then renderer:SetNavigation(options, "tabs") end

	-- Why the rows that can be greyed out while shown are greyed out. Kept beside
	-- the table, not in it: AceConfigRegistry refuses unknown keys
	-- (Options/Kit/Config.lua SetDisabledDesc). Every other row here is hidden,
	-- not greyed, while Explorer Mode is off. FixLog 2026-11-13.
	local config = ns.OptionsKit and ns.OptionsKit.Config
	if (config and config.SetDisabledDesc) then
		local args = options.args
		config.SetDisabledDesc(args.fadeInMythicPlus,
			string.format(L["Unavailable while \"%s\" keeps your interface visible."], L["While in an instance"]))
		-- Its help line already says this; the reason keeps the same plain form as
		-- every other greyed-out row and stays on screen in place of it.
		config.SetDisabledDesc(args.fadeWithDeadTarget,
			L["Unavailable while neither friendly nor hostile targets keep your interface visible."])
		config.SetDisabledDesc(args.fadeThresholdManaInForms, L["Only Druids use this."])
	end

	return options
end

Options:AddGroup("Explorer Mode", GenerateOptions, 9000, "setup", "ExplorerMode")

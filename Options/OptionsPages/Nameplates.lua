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
local FRIENDLY_NAME_ONLY_FONT_SCALE_DEFAULT = 2.5
local NAMEPLATE_SCALE_DEFAULT = 2
local FRIENDLY_NAMEPLATE_SCALE_DEFAULT = .8
local FRIENDLY_NPC_NAMEPLATE_SCALE_DEFAULT = .8
local ENEMY_NAMEPLATE_SCALE_DEFAULT = .66
local FRIENDLY_NAMEPLATE_TARGET_SCALE_DEFAULT = 0
local ENEMY_NAMEPLATE_TARGET_SCALE_DEFAULT = .5
local SCALE_SLIDER_MIN = 1
local SCALE_SLIDER_MAX = 500
local DISTANCE_SLIDER_MIN = 20
local DISTANCE_SLIDER_MAX = 60
local CASTBAR_OFFSET_SLIDER_MIN = -30
local CASTBAR_OFFSET_SLIDER_MAX = 30
local RAID_TARGET_SIZE_DEFAULT = 28
local RAID_TARGET_SIZE_SLIDER_MIN = 12
local RAID_TARGET_SIZE_SLIDER_MAX = 64
local TARGET_SLIDER_MIN = 5 -- below this the scale falls under Settings.lua NAMEPLATE_TARGET_SCALE_MIN (-.95) and is refused
local TARGET_SLIDER_MAX = 500

local getmodule = function()
	return ns:GetModule("NamePlates", true)
end

-- The nameplate addon the module stood down for at login, or nil.
local GetConflictingAddOn = function()
	local module = getmodule()
	local addon = module and module.conflictingAddOn
	return (type(addon) == "string") and addon or nil
end

local setter = function(info,val)
	local module = getmodule()
	if (not module or not module.db) then return end
	module.db.profile[info[#info]] = val
	module:UpdateSettings()
end

local getter = function(info)
	local module = getmodule()
	if (not module or not module.db) then return end
	return module.db.profile[info[#info]]
end

local isdisabled = function(info)
	local module = getmodule()
	if (not module or not module.db) then return true end
	return info[#info] ~= "enabled" and not module.db.profile.enabled
end

local getoption = function(info,option)
	local module = getmodule()
	if (not module or not module.db) then return end
	return module.db.profile[option]
end

-- A threat alert's sound (NamePlates/Elements.lua, PlayThreatAlertSound): "Default" for the game's
-- warning, or any sound LibSharedMedia knows. Choosing one plays it. Off while its alert or
-- "Play the sound" is off.
local threatAlertSoundOption = function(kind, switch, order)
	return {
		name = L["Alert sound"],
		desc = L["The sound for this alert. Default is the game's own warning; sounds from LibSharedMedia (DBM, BigWigs, WeakAuras or SharedMedia packs) are listed too. Choosing one plays it."],
		order = order,
		type = "select", width = "full",
		values = function()
			local values = { Default = L["Default"] }
			local lsm = LibStub("LibSharedMedia-3.0", true)
			if (lsm) then
				for _, name in ipairs(lsm:List("sound") or {}) do
					if (name ~= "Default") then
						values[name] = name
					end
				end
			end
			return values
		end,
		disabled = function(info)
			return not getoption(info, switch) or getoption(info, "threatAlertSoundOn") == false
		end,
		set = function(info, val)
			setter(info, val)
			local module = getmodule()
			if (module and module.PlayThreatAlertSound) then
				module:PlayThreatAlertSound(kind, val)
			end
		end,
		get = function(info)
			return getter(info) or "Default"
		end
	}
end

-- The name size sliders apply to every name-only plate: friendly players and NPCs, and enemy players
-- you cannot attack.
local IsNameOnlyOff = function(info)
	return not (getoption(info, "hideFriendlyPlayerHealthBar") or getoption(info, "friendlyNPCNameOnly")
		or getoption(info, "enemyPlayerNameOnly"))
end

local NormalizeAdditiveTargetScaleToSlider = function(scale, default)
	if (type(scale) ~= "number") then
		scale = default
	end
	return math.floor((scale - default) * 100 + 100 + .5)
end

local NormalizeSliderToAdditiveTargetScale = function(val, default)
	return default + ((val - 100) / 100)
end

local SetScaledOption = function(key, baseDefault)
	return function(info, val)
		local module = getmodule()
		if (not module or not module.db) then return end
		module.db.profile[key] = baseDefault * (val / 100)
		module:UpdateSettings()
	end
end

local GetScaledOption = function(key, baseDefault)
	return function(info)
		local module = getmodule()
		if (not module or not module.db) then return 100 end
		local scale = module.db.profile[key]
		if (type(scale) ~= "number") then
			scale = baseDefault
		end
		return math.floor((scale / baseDefault) * 100 + .5)
	end
end

local SetAdditiveTargetOption = function(key, baseDefault, compatKey)
	return function(info, val)
		local module = getmodule()
		if (not module or not module.db) then return end
		local scale = NormalizeSliderToAdditiveTargetScale(val, baseDefault)
		module.db.profile[key] = scale
		if (compatKey) then
			module.db.profile[compatKey] = scale
		end
		module:UpdateSettings()
	end
end

local GetAdditiveTargetOption = function(key, baseDefault, compatKey)
	return function(info)
		local module = getmodule()
		if (not module or not module.db) then return 100 end
		local scale = module.db.profile[key]
		if (type(scale) ~= "number" and compatKey) then
			scale = module.db.profile[compatKey]
		end
		return NormalizeAdditiveTargetScaleToSlider(scale, baseDefault)
	end
end

local GetFriendlyNameOnlyTargetOption = function()
	return function(info)
		local module = getmodule()
		if (not module or not module.db) then return 100 end
		local scale = module.db.profile.friendlyNameOnlyTargetScale
		if (type(scale) ~= "number") then
			scale = module.db.profile.friendlyTargetScale
		end
		return NormalizeAdditiveTargetScaleToSlider(scale, FRIENDLY_NAMEPLATE_TARGET_SCALE_DEFAULT)
	end
end

local SetFriendlyNameOnlyTargetOption = function()
	return function(info, val)
		local module = getmodule()
		if (not module or not module.db) then return end
		if (val == 100) then
			module.db.profile.friendlyNameOnlyTargetScale = false
		else
			module.db.profile.friendlyNameOnlyTargetScale = NormalizeSliderToAdditiveTargetScale(val, FRIENDLY_NAMEPLATE_TARGET_SCALE_DEFAULT)
		end
		module:UpdateSettings()
	end
end

-- One of Blizzard's settings for which nameplates show, read and written straight through
-- (Components/UnitFrames/NamePlates/CVars.lua). Hidden where the client has no such setting.
local ShownToggle = function(kind, name, desc, order)
	return {
		name = name,
		desc = desc,
		order = order,
		type = "toggle", width = "full",
		hidden = function(info)
			local module = getmodule()
			return not (module and module.IsShownSettingSupported and module:IsShownSettingSupported(kind))
		end,
		set = function(info, val) getmodule():SetShownSetting(kind, val) end,
		get = function(info) return getmodule():GetShownSetting(kind) end
	}
end

local IsStackingHidden = function(info)
	local module = getmodule()
	return not (module and module.IsStackingSupported and module:IsStackingSupported())
end

local NameFormatOption = function(kind, label, order)
	local player = kind == "friendlyPlayer" or kind == "enemyPlayer"
	return {
		name = label, order = order, type = "select", width = "full",
		values = function()
			local values = { current = L["Current display"], full = L["Full name"], initial = L["Abbreviated name"] }
			if (ns.IsForever and player) then values.first = L["First name only"] end
			if (getmodule():GetEditedNameContext() ~= "default") then values.inherit = L["Use default rules"] end
			return values
		end,
		sorting = function()
			local keys = { "current", "full", "initial" }
			if (ns.IsForever and player) then table.insert(keys, 2, "first") end
			if (getmodule():GetEditedNameContext() ~= "default") then table.insert(keys, 1, "inherit") end
			return keys
		end,
		set = function(info, value) getmodule():SetNameFormat(kind, value) end,
		get = function() return getmodule():GetNameFormat(kind) end
	}
end

local GenerateOptions = function()
	if (not getmodule()) then return end

	local options = {
		name = L["Nameplates"],
		type = "group",
		args = {
			enabled = {
				name = L["Enable Azerite nameplates"],
				desc = L["Use AzeriteUI's nameplates. Turn this off to keep Blizzard's own."],
				order = 0,
				type = "toggle", width = "full",
				confirm = true,
				confirmText = L["Switching AzeriteUI nameplates on or off reloads the interface."],
				set = setter,
				get = getter
			},
			-- Another nameplate addon is enabled, so the module stood down at login (CheckForConflicts).
			conflictInfo = {
				name = function()
					local addon = GetConflictingAddOn()
					if (addon) then
						return string.format(L["%s is enabled, so AzeriteUI's nameplates stand down. These settings apply once it is disabled."], addon)
					end
					return ""
				end,
				order = .5,
				type = "description",
				width = "full",
				hidden = function() return not GetConflictingAddOn() end
			},
			-- Its own heading: last on the page, the line read as part of Advanced
			-- (Options Navigation Review 2026-11-22, B7).
			creditHeader = { name = L["About"], order = 99, type = "header" },
			credit = {
				name = L["Optimization made by Rui"],
				order = 100,
				type = "description",
				width = "full"
			},
			visibility = {
				name = L["Visibility"],
				order = 1,
				type = "group",
				inline = true,
				hidden = isdisabled,
				args = {
					showNameAlways = {
						name = L["Always show names"],
						desc = L["Keep unit names visible even when the plate is not hovered or targeted."],
						order = 1,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					-- NamePlates/Visibility.lua, ShouldShowObjectPlateName. Off follows the game's name rules.
					showObjectNames = {
						name = L["Show object names"],
						desc = L["Gathering nodes, chests and other objects show their name whenever their nameplate shows: on mouseover, as your interact target or as your target. Off, they follow the game's own name settings, as the default nameplates do, which usually name no objects."],
						order = 1.1,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					-- Elements.lua, QuestMarker_Update; the module refreshes all plates on set.
					showQuestMarker = {
						name = L["Mark quest units"],
						desc = L["A quest mark beside the health bar on units that belong to one of your active quests. A raid marker takes its place when one is set."],
						order = 1.2,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					-- Elements.lua, QuestProgress_Update: read from the unit's tooltip, shown with the mark.
					showQuestProgress = {
						name = L["Show quest progress"],
						desc = L["Beside the quest mark, how far you are with that unit's objective, such as 3/10. Read from the unit's tooltip, so it is left out where the game keeps that hidden, such as in some instances."],
						order = 1.21,
						type = "toggle", width = "full",
						disabled = function(info) return not getoption(info, "showQuestMarker") end,
						set = setter,
						get = getter
					},
					-- Elements.lua, QuestMarker_Update: only when the tooltip proves every objective done.
					hideFinishedQuestMarker = {
						name = L["Hide the mark when done"],
						desc = L["Remove the quest mark from units whose objectives you have already finished, such as wolves once you have all ten. When the game does not say, the mark stays."],
						order = 1.22,
						type = "toggle", width = "full",
						disabled = function(info) return not getoption(info, "showQuestMarker") end,
						set = setter,
						get = getter
					},
					healthValuePlacement = {
						name = L["Health text placement"],
						desc = L["Choose whether nameplate health text sits below the bar, inside the bar, or only moves inside while you are in combat."],
						order = 1.5,
						type = "select", width = "full",
						values = {
							["below"] = L["Below the bar"],
							["inside"] = L["Inside the bar"],
							["inside-combat"] = L["Inside in combat"]
						},
						set = setter,
						get = function(info)
							local value = getter(info)
							if (value ~= "inside" and value ~= "inside-combat") then
								return "below"
							end
							return value
						end
					},
					showAuras = {
						name = L["Show auras"],
						desc = L["Show buffs and debuffs on nameplates."],
						order = 2,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					showComboPoints = {
						name = L["Show combo points"],
						desc = L["Show target-bound combo points on enemy nameplates on Forever, including mobs you are not targeting. For Rogues and Druids in Cat Form. Your current target also shows empty sockets."],
						order = 2.5,
						type = "toggle", width = "full",
						hidden = function() return not ns.IsForever end,
						set = setter,
						get = getter
					},
					comboPointScale = {
						name = L["Combo point size (%)"],
						desc = L["Scale the combo point crystals and sockets on nameplates. Names and auras move to leave room. 100% is the original size."],
						order = 2.6,
						type = "range", width = "full",
						min = 50, max = 300, step = 5,
						hidden = function() return not ns.IsForever end,
						disabled = function(info) return not getoption(info, "showComboPoints") end,
						set = function(info, value) setter(info, value / 100) end,
						get = function(info)
							local scale = getter(info)
							if (type(scale) ~= "number") then scale = 1 end
							return math.floor(math.max(.5, math.min(3, scale)) * 100 + .5)
						end
					},
					showAurasOnTargetOnly = {
						name = L["Only show auras on your target"],
						desc = L["Reduce clutter by only showing nameplate auras on your current target."],
						order = 3,
						type = "toggle", width = "full",
						disabled = function(info) return not getoption(info, "showAuras") end,
						set = setter,
						get = getter
					},
					-- Ticking one also turns on the game's setting for its kind under Game settings,
					-- which it needs (NamePlates/Visibility.lua, SetTargetOnly).
					friendlyNPCsTargetOnly = {
						name = L["Friendly NPCs only for your target"],
						desc = L["Only your target's friendly NPC nameplate shows, and the one your interact key would use. Turns on the game's Friendly NPCs setting under Game settings, which this needs."],
						order = 4,
						type = "toggle", width = "full",
						set = function(info, val) getmodule():SetTargetOnly("friendlyNPCs", val) end,
						get = function(info) return getmodule():GetTargetOnly("friendlyNPCs") end
					},
					friendlyPlayersTargetOnly = {
						name = L["Friendly players only for your target"],
						desc = L["Only your target's friendly player nameplate shows. Turns on the game's Friendly players setting under Game settings, which this needs."],
						order = 5,
						type = "toggle", width = "full",
						set = function(info, val) getmodule():SetTargetOnly("friendlyPlayers", val) end,
						get = function(info) return getmodule():GetTargetOnly("friendlyPlayers") end
					},
					minionsTargetOnly = {
						name = L["Minions only for your target"],
						desc = L["Players' pets, totems and guardians, friendly or enemy, show a nameplate only while you target them. Turns on the game's Friendly minions and Enemy minions settings under Game settings, which this needs; friendly ones also need Friendly players."],
						order = 6,
						type = "toggle", width = "full",
						set = function(info, val) getmodule():SetTargetOnly("minions", val) end,
						get = function(info) return getmodule():GetTargetOnly("minions") end
					}
				}
			},
			names = {
				name = L["Names"],
				order = 1.1,
				type = "group", inline = true,
				hidden = isdisabled,
				args = {
					nameRulesDescription = {
						name = L["Choose default name rules or override them for one kind of content. Each unit type can inherit the defaults."],
						order = 0, type = "description", width = "full"
					},
					editedNameContext = {
						name = L["Name rules"], order = 1, type = "select", width = "full",
						values = { default = L["Default rules"], city = L["City"], world = L["Open world"],
							dungeon = L["Dungeon"], mythicplus = L["Mythic+"], raid = L["Raid"],
							battleground = L["Battleground"], arena = L["Arena"] },
						sorting = function() return getmodule():GetNameContexts() end,
						set = function(info, value) getmodule():SetEditedNameContext(value) end,
						get = function() return getmodule():GetEditedNameContext() end
					},
					friendlyPlayer = NameFormatOption("friendlyPlayer", L["Friendly player names"], 2),
					enemyPlayer = NameFormatOption("enemyPlayer", L["Enemy player names"], 3),
					showSurnameForTitles = {
						name = L["Use surnames for titles"],
						desc = L["In First name only mode, show the surname if a player's first name is a title such as Sir or Doctor."],
						order = 3.5, type = "toggle", width = "full",
						hidden = function() return not ns.IsForever end,
						set = setter, get = getter
					},
					friendlyNPC = NameFormatOption("friendlyNPC", L["Friendly NPC names"], 4),
					enemyNPC = NameFormatOption("enemyNPC", L["Enemy NPC names"], 5),
					showLevels = {
						name = L["Show levels"], order = 6, type = "toggle", width = "full",
						set = setter, get = getter
					}
				}
			},
			-- The kinds of aura a plate shows: groups of the native aura display, see
			-- PlayerAuraContainers.lua, CreateForNamePlate. The keys are the module's profile keys.
			auraFilters = {
				name = L["Aura Filters"],
				order = 1.2,
				type = "group",
				inline = true,
				hidden = isdisabled,
				disabled = function(info) return not getoption(info, "showAuras") end,
				args = {
					auraFiltersDescription = {
						name = L["Which kinds of aura a nameplate shows, in combat too. They fill the aura rows in this order."],
						order = 0,
						type = "description",
						width = "full"
					},
					auraCrowdControl = {
						name = L["Crowd control"],
						desc = L["Stuns, fears, roots and other crowd control on the unit, from anyone."],
						order = 1,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					auraOwnDebuffs = {
						name = L["Your debuffs"],
						desc = L["Damage over time and other debuffs you or your pet put on the unit."],
						order = 2,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					auraOwnDebuffsBlizzardOnly = {
						name = L["Only the ones Blizzard highlights"],
						desc = L["Of your debuffs, show only those Blizzard's own nameplates would show."],
						order = 3,
						type = "toggle", width = "full",
						disabled = function(info) return not getoption(info, "showAuras") or not getoption(info, "auraOwnDebuffs") end,
						set = setter,
						get = getter
					},
					auraOtherDebuffs = {
						name = L["Important debuffs from others"],
						desc = L["Debuffs from other players that Blizzard flags to show on every nameplate."],
						order = 4,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					auraDispellableBuffs = {
						name = L["Buffs you can dispel"],
						desc = L["Enemy buffs your group can purge, spellsteal or soothe."],
						order = 5,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					auraImportantBuffs = {
						name = L["Important enemy buffs"],
						desc = L["Buffs Blizzard marks as important on enemy nameplates, such as big defensive cooldowns."],
						order = 6,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					auraOwnBuffs = {
						name = L["Your short buffs"],
						desc = L["Buffs you cast that last 30 seconds or less, on friendly nameplates."],
						order = 7,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					-- The picker window (Options/Kit/AuraPicker.lua) edits the two lists below by spell.
					auraPicker = {
						name = L["Choose auras"],
						desc = L["Pick which debuffs get a gold border and which are shown only once, from the ones seen on your targets and the ones already listed."],
						order = 8,
						type = "execute", width = "full",
						func = function()
							local picker = ns.OptionsKit and ns.OptionsKit.AuraPicker
							if (picker) then picker:Open() end
						end
					},
					-- The manual fallback, folded closed (Renderer:SetStartClosed below).
					auraManual = {
						name = L["Spell IDs by Hand"],
						order = 9,
						type = "group",
						inline = true,
						args = {
						-- NamePlates/Visibility.lua, Auras_DeduplicateInfo and ApplyAuraHighlight.
						auraOnceSpells = {
							name = L["Spells shown only once"],
							desc = L["Spell IDs, separated by commas. Each is shown at most once on a nameplate, even when the unit has it more than once, such as 55078 for a Death Knight."],
							order = 1,
							type = "input", width = "full",
							set = function(info, value)
								local module = getmodule()
								if (not module or not module.db) then return end
								module.db.profile.auraOnceSpells = type(value) == "string" and value or ""
								module:UpdateSettings()
							end,
							get = function(info)
								local module = getmodule()
								return module and module.db and module.db.profile.auraOnceSpells or ""
							end
						},
						auraHighlights = {
							name = L["Highlighted auras for this specialization"],
							desc = L["Spell IDs, separated by commas. Their icons get a gold border. Each specialization keeps its own list."],
							order = 2,
							type = "input", width = "full",
							set = function(info, value)
								local module = getmodule()
								local NP = ns.NamePlatesPrivate
								if (not module or not module.db or not NP or not NP.GetAuraHighlightKey) then return end
								local all = module.db.profile.auraHighlights
								if (type(all) ~= "table") then all = {}; module.db.profile.auraHighlights = all end
								value = type(value) == "string" and value:gsub("^%s+", ""):gsub("%s+$", "") or ""
								all[NP.GetAuraHighlightKey()] = (value ~= "") and value or nil
								module:UpdateSettings()
							end,
							get = function(info)
								local module = getmodule()
								local all = module and module.db and module.db.profile.auraHighlights
								local NP = ns.NamePlatesPrivate
								return (type(all) == "table" and NP and NP.GetAuraHighlightKey and all[NP.GetAuraHighlightKey()]) or ""
							end
						}
						}
					}
				}
			},
			-- After Platynator's alpha rules (NamePlates/Visibility.lua, ApplyNamePlateAlpha; Module.lua,
			-- UpdateRangeTimer). 100% leaves a plate as it was; target, focus and mouseover never fade.
			fading = {
				name = L["Fading"],
				order = 1.3,
				type = "group",
				inline = true,
				hidden = isdisabled,
				args = {
					nonTargetAlpha = {
						name = L["Other enemies while you have a target"],
						desc = L["How visible enemy nameplates other than your target are. 100% leaves them as they are."],
						order = 1,
						type = "range", width = "full", isPercent = true,
						min = 0, max = 1, step = .05,
						set = setter,
						get = getter
					},
					noTargetAlpha = {
						name = L["Enemies while you have no target"],
						desc = L["How visible enemy nameplates are while you have no target. 100% leaves them as they are."],
						order = 2,
						type = "range", width = "full", isPercent = true,
						min = 0, max = 1, step = .05,
						set = setter,
						get = getter
					},
					outOfRangeAlpha = {
						name = L["Enemies out of range"],
						desc = L["How visible enemy nameplates farther away than the range below are. 100% turns the range check off."],
						order = 3,
						type = "range", width = "full", isPercent = true,
						min = 0, max = 1, step = .05,
						set = setter,
						get = getter
					},
					rangeYards = {
						name = L["Range (yards)"],
						desc = L["The distance the range check above uses, as close as your spells and items allow it to measure."],
						order = 4,
						type = "range", width = "full",
						min = 5, max = 60, step = 1,
						disabled = function(info) return (tonumber(getoption(info, "outOfRangeAlpha")) or 1) >= 1 end,
						set = setter,
						get = getter
					},
					castingAlpha = {
						name = L["Casting enemies at least"],
						desc = L["Enemy nameplates that are casting stay at least this visible, whatever fades them. 0% turns it off."],
						order = 5,
						type = "range", width = "full", isPercent = true,
						min = 0, max = 1, step = .05,
						set = setter,
						get = getter
					},
					castingScale = {
						name = L["Casting nameplate size"],
						desc = L["Nameplates grow or shrink by this much while their unit casts. 100% leaves them as they are."],
						order = 6,
						type = "range", width = "full", isPercent = true,
						min = .5, max = 2, step = .05,
						set = setter,
						get = getter
					}
				}
			},
			-- Blizzard's own settings, read and written straight through: AzeriteUI stores nothing.
			-- Shown even with Azerite nameplates off, since they change Blizzard's plates as well. The
			-- four that decide which plates show are the ones the plates follow (Visibility.lua); the two
			-- minion switches are here so what Minions only for your target turns on can be turned off, and
			-- the target's floating name is here because Blizzard's Options have no switch for it.
			stacking = {
				name = L["Game Settings"],
				order = 1.4,
				type = "group",
				inline = true,
				args = {
					stackingDescription = {
						name = L["These are the game's own nameplate settings, the same ones Blizzard's Options change. A change made in combat applies when it ends."],
						order = 0,
						type = "description",
						width = "full"
					},
					showAll = ShownToggle("showAll", L["Always show nameplates"],
						L["Off, nameplates only show while you are in combat."], .1),
					showEnemies = ShownToggle("enemies", L["Enemies"],
						L["Nameplates of units you can attack."], .2),
					showEnemyMinions = ShownToggle("enemyMinions", L["Enemy minions"],
						L["Nameplates of the pets, totems and guardians of players you can attack. Needs Enemies."], .25),
					showFriendlyPlayers = ShownToggle("friendlyPlayers", L["Friendly players"],
						L["Nameplates of players on your side."], .3),
					showFriendlyMinions = ShownToggle("friendlyMinions", L["Friendly minions"],
						L["Nameplates of the pets, totems and guardians of players on your side. Needs Friendly players."], .35),
					showFriendlyPets = ShownToggle("friendlyPets", L["Friendly pets"],
						L["Pets of players on your side. Needs Friendly minions."], .36),
					showFriendlyTotems = ShownToggle("friendlyTotems", L["Friendly totems"],
						L["Totems of players on your side. Needs Friendly minions."], .37),
					showFriendlyGuardians = ShownToggle("friendlyGuardians", L["Friendly guardians"],
						L["Guardians of players on your side. Needs Friendly minions."], .38),
					showTargetName = ShownToggle("targetName", L["Your target's floating name"],
						L["The game draws the name of the unit you target over it even when your other name settings would not, such as a corpse you loot or skin. Untick to hide it; a unit with a nameplate shows its name there. Blizzard's Options do not offer this one."], .5),
					showFriendlyNPCs = ShownToggle("friendlyNPCs", L["Friendly NPCs"],
						L["Nameplates of friendly NPCs, such as vendors and quest givers."], .4),
					-- Stored in our profile, not the game's: copies later Friendly players changes to Friendly
					-- NPCs (NamePlates/CVars.lua, FollowFriendlyPlayers). Ticking it changes nothing by itself.
					friendlyNPCsFollowFriendlyPlayers = {
						name = L["Friendly NPCs follow friendly players"],
						desc = L["When Friendly players is switched, by Shift+V, Ctrl+V or here, Friendly NPCs switches with it, as the key bindings do on Mists of Pandaria Classic."],
						order = .45,
						type = "toggle", width = "full",
						hidden = function(info)
							local module = getmodule()
							return not (module and module.IsShownSettingSupported
								and module:IsShownSettingSupported("friendlyNPCs") and module:IsShownSettingSupported("friendlyPlayers"))
						end,
						set = setter,
						get = getter
					},
					stackEnemyPlates = {
						name = L["Stack enemy nameplates"],
						desc = L["Enemy nameplates move apart so they do not overlap."],
						order = 1,
						type = "toggle", width = "full",
						hidden = IsStackingHidden,
						set = function(info, val) getmodule():SetStacking("enemy", val) end,
						get = function(info) return getmodule():GetStacking("enemy") end
					},
					stackFriendlyPlates = {
						name = L["Stack friendly nameplates"],
						desc = L["Friendly nameplates move apart so they do not overlap."],
						order = 2,
						type = "toggle", width = "full",
						hidden = IsStackingHidden,
						set = function(info, val) getmodule():SetStacking("friendly", val) end,
						get = function(info) return getmodule():GetStacking("friendly") end
					},
					-- Ours, not the game's (NamePlates/Module.lua, ApplyStackingBounds; CVars.lua, GetDriverCVars).
					ownStackingBounds = {
						name = L["Stack by AzeriteUI's nameplate size"],
						desc = L["Nameplates move apart by the size AzeriteUI draws them at, not by the size the game is told, which is wider in dungeons so the game's friendly names fit."],
						order = 3,
						type = "toggle", width = "full",
						hidden = isdisabled,
						set = setter,
						get = getter
					},
					stackMotionSpeed = {
						name = L["Stacking speed"],
						desc = L["How fast overlapping nameplates slide apart. 0 leaves the game's own speed."],
						order = 4,
						type = "range", width = "full",
						min = 0, max = .1, step = .005,
						hidden = isdisabled,
						set = setter,
						get = getter
					}
				}
			},
			-- How far plates reach and how faint they get, per kind of content. The selector is the
			-- page's own state; the three settings below edit the kind it shows. The distance keeps
			-- its old key, so its preview and default follow it.
			contentSettings = {
				name = L["Content Settings"],
				order = 1.6,
				type = "group",
				inline = true,
				hidden = isdisabled,
				args = {
					contentDescription = {
						name = L["Each kind of content keeps its own values, and the one you are in is used. Pick a kind to change it."],
						order = 0,
						type = "description",
						width = "full"
					},
					editedContent = {
						name = L["Content"],
						desc = L["Which kind of content the settings below change. Opens on the one you are in."],
						order = 1,
						type = "select", width = "full",
						values = function()
							return {
								world = L["Open world"],
								dungeon = L["Dungeon"],
								mythicplus = L["Mythic+"],
								raid = L["Raid"],
								battleground = L["Battleground"],
								arena = L["Arena"]
							}
						end,
						sorting = function()
							return getmodule():GetContentTypes()
						end,
						set = function(info, val) getmodule():SetEditedContent(val) end,
						get = function(info) return getmodule():GetEditedContent() end
					},
					maxDistance = {
						name = L["Maximum distance"],
						desc = L["How far away nameplates can appear. 40 matches the current Rui retail baseline."],
						order = 2,
						type = "range", width = "full",
						min = DISTANCE_SLIDER_MIN, max = DISTANCE_SLIDER_MAX, step = 1,
						set = function(info, val) getmodule():SetContentValue("maxDistance", val) end,
						get = function(info) return getmodule():GetContentValue("maxDistance") end
					},
					contentMinAlpha = {
						name = L["Faintest alpha"],
						desc = L["How faint the nameplates of units other than your target get with distance."],
						order = 3,
						type = "range", width = "full",
						min = 0, max = 1, step = .05, isPercent = true,
						set = function(info, val) getmodule():SetContentValue("minAlpha", val) end,
						get = function(info) return getmodule():GetContentValue("minAlpha") end
					},
					contentOccludedAlpha = {
						name = L["Alpha behind walls"],
						desc = L["How faint nameplates get while walls or other objects hide their unit."],
						order = 4,
						type = "range", width = "full",
						min = 0, max = 1, step = .05, isPercent = true,
						set = function(info, val) getmodule():SetContentValue("occludedAlpha", val) end,
						get = function(info) return getmodule():GetContentValue("occludedAlpha") end
					}
				}
			},
			-- The combat filter: enemies nobody in your group is fighting fade.
			otherFights = {
				name = L["Other Fights"],
				order = 1.7,
				type = "group",
				inline = true,
				hidden = isdisabled,
				args = {
					combatFilter = {
						name = L["Fade enemies fighting someone else"],
						desc = L["Enemies in combat with no one in your group fade, so the pull you are in stands out. Your target, focus and the plate under your cursor never fade."],
						order = 1,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					combatFilterAlpha = {
						name = L["Faded alpha"],
						desc = L["How faint those enemies' nameplates get."],
						order = 2,
						type = "range", width = "full",
						min = 0, max = 1, step = .05, isPercent = true,
						disabled = function(info) return not getoption(info, "combatFilter") end,
						set = setter,
						get = getter
					}
				}
			},
			-- The execute marker has its own page (OptionsPages/ExecuteRange.lua). With the
			-- page's intro, not after "Other fights", where it read as part of that section
			-- (Options Navigation Review 2026-11-22, B7).
			executeRangeMoved = {
				name = L["The execute marker has its own page: Execute Range."],
				order = 0.6, type = "description", hidden = isdisabled
			},
			size = {
				name = L["Size"],
				order = 2,
				type = "group",
				inline = true,
				hidden = isdisabled,
				args = {
					useBlizzardGlobalScale = {
						name = L["Use Blizzard overall scale"],
						desc = L["Follow Blizzard's live overall nameplate scale instead of AzeriteUI's own overall size slider."],
						order = 1,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					nameplateScale = {
						name = L["Overall size (%)"],
						desc = L["The base size for AzeriteUI nameplates. 100% is the intended default."],
						order = 2,
						type = "range", width = "full",
						min = SCALE_SLIDER_MIN, max = SCALE_SLIDER_MAX, step = 1,
						disabled = function(info) return getoption(info, "useBlizzardGlobalScale") end,
						set = SetScaledOption("scale", NAMEPLATE_SCALE_DEFAULT),
						get = GetScaledOption("scale", NAMEPLATE_SCALE_DEFAULT)
					},
					castBarOffsetY = {
						name = L["Castbar vertical offset"],
						desc = L["Moves the normal nameplate castbar up or down relative to the health bar. Positive values pull it closer."],
						order = 3.5,
						type = "range", width = "full",
						min = CASTBAR_OFFSET_SLIDER_MIN, max = CASTBAR_OFFSET_SLIDER_MAX, step = 1,
						set = setter,
						get = getter
					},
					-- The game's nameplateOtherAtBase, which the driver writes with its other CVars.
					platePosition = {
						name = L["Position"],
						desc = L["Where nameplates sit on their unit: over its head, or at its feet."],
						order = 3.6,
						type = "select", width = "full",
						values = function()
							return { head = L["Over the head"], feet = L["At the feet"] }
						end,
						sorting = function()
							return { "head", "feet" }
						end,
						set = setter,
						get = function(info)
							return (getter(info) == "feet") and "feet" or "head"
						end
					},
					friendlyScale = {
						name = L["Friendly/player size (%)"],
						desc = L["The default size for friendly player nameplates. 100% is the intended default."],
						order = 4,
						type = "range", width = "full",
						min = SCALE_SLIDER_MIN, max = SCALE_SLIDER_MAX, step = 1,
						set = SetScaledOption("friendlyScale", FRIENDLY_NAMEPLATE_SCALE_DEFAULT),
						get = GetScaledOption("friendlyScale", FRIENDLY_NAMEPLATE_SCALE_DEFAULT)
					},
					friendlyNPCScale = {
						name = L["Friendly NPC size (%)"],
						desc = L["The default size for friendly NPC nameplates. 100% is the intended default."],
						order = 5,
						type = "range", width = "full",
						min = SCALE_SLIDER_MIN, max = SCALE_SLIDER_MAX, step = 1,
						set = SetScaledOption("friendlyNPCScale", FRIENDLY_NPC_NAMEPLATE_SCALE_DEFAULT),
						get = GetScaledOption("friendlyNPCScale", FRIENDLY_NPC_NAMEPLATE_SCALE_DEFAULT)
					},
					enemyScale = {
						name = L["Enemy size (%)"],
						desc = L["The default size for enemy nameplates. 100% is the intended default."],
						order = 6,
						type = "range", width = "full",
						min = SCALE_SLIDER_MIN, max = SCALE_SLIDER_MAX, step = 1,
						set = SetScaledOption("enemyScale", ENEMY_NAMEPLATE_SCALE_DEFAULT),
						get = GetScaledOption("enemyScale", ENEMY_NAMEPLATE_SCALE_DEFAULT)
					},
					friendlyTargetScale = {
						name = L["Friendly/player target size (%)"],
						desc = L["How much larger friendly nameplates, players and NPCs alike, become when targeted. Friendly player name-only plates use this too unless you set a separate override below."],
						order = 7,
						type = "range", width = "full",
						min = TARGET_SLIDER_MIN, max = TARGET_SLIDER_MAX, step = 1,
						set = SetAdditiveTargetOption("friendlyTargetScale", FRIENDLY_NAMEPLATE_TARGET_SCALE_DEFAULT),
						get = GetAdditiveTargetOption("friendlyTargetScale", FRIENDLY_NAMEPLATE_TARGET_SCALE_DEFAULT)
					},
					nameplateTargetScale = {
						name = L["Enemy target size (%)"],
						desc = L["How much larger enemy plates become when targeted. 100% is the intended default."],
						order = 8,
						type = "range", width = "full",
						min = TARGET_SLIDER_MIN, max = TARGET_SLIDER_MAX, step = 1,
						set = SetAdditiveTargetOption("enemyTargetScale", ENEMY_NAMEPLATE_TARGET_SCALE_DEFAULT, "nameplateTargetScale"),
						get = GetAdditiveTargetOption("enemyTargetScale", ENEMY_NAMEPLATE_TARGET_SCALE_DEFAULT, "nameplateTargetScale")
					},
					raidTargetSize = {
						name = L["Target marker size"],
						desc = L["Size of the raid target icon - skull, cross, star and so on - beside the nameplate's health bar. 28 is the intended default."],
						order = 9,
						type = "range", width = "full",
						min = RAID_TARGET_SIZE_SLIDER_MIN, max = RAID_TARGET_SIZE_SLIDER_MAX, step = 1,
						set = setter,
						get = function(info)
							local value = getter(info)
							if (type(value) ~= "number") then
								return RAID_TARGET_SIZE_DEFAULT
							end
							return value
						end
					},
					-- NamePlates/Settings.lua, GetNamePlateRaidTargetSize(nameOnly).
					raidTargetNameOnlySize = {
						name = L["Target marker size on names"],
						desc = L["Size of the raid target icon above plates shown as names only. 0 uses the target marker size above."],
						order = 9.5,
						type = "range", width = "full",
						min = 0, max = RAID_TARGET_SIZE_SLIDER_MAX, step = 1,
						set = setter,
						get = function(info)
							local value = getter(info)
							return type(value) == "number" and value or 0
						end
					}
				}
			},
			friendlyPlayers = {
				name = L["Friendly Players"],
				order = 3,
				type = "group",
				inline = true,
				hidden = isdisabled,
				args = {
					hideFriendlyPlayerHealthBar = {
						name = L["Use names only for friendly players"],
						desc = L["Friendly player nameplates show class-colored names and hide the health bar."],
						order = 1,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					-- NamePlates/Settings.lua, IsUnattackableEnemyPlayer: the other faction unflagged, and their pets.
					enemyPlayerNameOnly = {
						name = L["Use names only for enemy players you cannot attack"],
						desc = L["Players of the other faction who are not flagged for PvP, and their pets, look like friendly names. They get their health bar back as soon as you can attack them."],
						order = 1.5,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					-- NamePlates/Visibility.lua, UpdateFriendlyNPCTitle: the guild line of a name-only player.
					showFriendlyPlayerGuild = {
						name = L["Show guild names"],
						desc = L["The player's guild under their name, such as <Azeroth Guardians>. Only for players shown as names."],
						order = 1.7,
						type = "toggle", width = "full",
						disabled = function(info)
							return not (getoption(info, "hideFriendlyPlayerHealthBar") or getoption(info, "enemyPlayerNameOnly"))
						end,
						set = setter,
						get = getter
					},
					highlightOwnGuild = {
						name = L["Highlight your own guild"],
						desc = L["Your own guild's name is drawn in the guild chat color."],
						order = 1.75,
						type = "toggle", width = "full",
						disabled = function(info)
							return not getoption(info, "showFriendlyPlayerGuild")
								or not (getoption(info, "hideFriendlyPlayerHealthBar") or getoption(info, "enemyPlayerNameOnly"))
						end,
						set = setter,
						get = getter
					},
					-- NamePlates/Settings.lua, IsPlayerFriend: friends and Battle.net friends, in the name tag.
					markFriends = {
						name = L["Mark your friends"],
						desc = L["A star before the name of players on your friends list or Battle.net friends list."],
						order = 1.8,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					-- NamePlates/Settings.lua, GetNamePlateNickname: the Guild Manager's saved nicknames.
					showNicknames = {
						name = L["Show nicknames"],
						desc = L["Players you gave a nickname in the Guild Manager (/azguild) show it in place of their name."],
						order = 1.85,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					-- NamePlates/Visibility.lua, PlaceNameOnlyHealth: a thin bar under name-only players you can help.
					nameOnlyHealthThreshold = {
						name = L["Show health below"],
						desc = L["Players shown as names get a thin health bar under the name while their health is below this. 0% never shows it."],
						order = 3.5,
						type = "range", width = "full",
						min = 0, max = 1, step = .05, isPercent = true,
						disabled = function(info) return not getoption(info, "hideFriendlyPlayerHealthBar") end,
						set = setter,
						get = function(info)
							local value = getter(info)
							return type(value) == "number" and value or 0
						end
					},
					friendlyNameOnlyFontScale = {
						name = L["Friendly name size (%)"],
						desc = L["Text size for friendly player name-only plates. 100% is the intended default."],
						order = 2,
						type = "range", width = "full",
						min = SCALE_SLIDER_MIN, max = SCALE_SLIDER_MAX, step = 1,
						disabled = IsNameOnlyOff,
						set = SetScaledOption("friendlyNameOnlyFontScale", FRIENDLY_NAME_ONLY_FONT_SCALE_DEFAULT),
						get = GetScaledOption("friendlyNameOnlyFontScale", FRIENDLY_NAME_ONLY_FONT_SCALE_DEFAULT)
					},
					friendlyNameOnlyTargetScale = {
						name = L["Friendly name target size (%)"],
						desc = L["Optional override for friendly player name-only plates when targeted. Set this to 100% to follow Friendly/player target size again."],
						order = 3,
						type = "range", width = "full",
						min = TARGET_SLIDER_MIN, max = TARGET_SLIDER_MAX, step = 1,
						disabled = IsNameOnlyOff,
						set = SetFriendlyNameOnlyTargetOption(),
						get = GetFriendlyNameOnlyTargetOption()
					},
					-- The game hands addons forbidden plates for friendly units in instances
					-- (FORBIDDEN_NAME_PLATE_UNIT_ADDED); their name height follows nameplateSize.
					instanceNote = {
						name = L["In dungeons and raids the game draws friendly nameplates itself and addons cannot change them. Their size follows the game's own nameplate Size setting."],
						order = 4,
						type = "description", width = "full"
					}
				}
			},
			-- Name-only friendly NPCs share the name sizes above (NamePlates/Settings.lua,
			-- ShouldUseFriendlyPlayerNameOnly); the title comes from Visibility.lua, GetFriendlyNPCTitle.
			friendlyNPCNames = {
				name = L["Friendly NPCs"],
				order = 3.2,
				type = "group",
				inline = true,
				hidden = isdisabled,
				args = {
					friendlyNPCNameOnly = {
						name = L["Use names only for friendly NPCs"],
						desc = L["Friendly NPC nameplates show only their name and hide the health bar. The name size follows the friendly name size setting."],
						order = 1,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					showFriendlyNPCTitle = {
						name = L["Show NPC titles"],
						desc = L["The title under the name, such as <Innkeeper> or <Flight Master>, as the game shows it in the NPC's tooltip."],
						order = 2,
						type = "toggle", width = "full",
						disabled = function(info) return not getoption(info, "friendlyNPCNameOnly") end,
						set = setter,
						get = getter
					},
					instanceNote = {
						name = L["In dungeons and raids the game draws friendly nameplates itself and addons cannot change them. Their size follows the game's own nameplate Size setting."],
						order = 3,
						type = "description", width = "full"
					}
				}
			},
			-- Friendly plates where the game draws them itself (NamePlates/CVars.lua, ApplyInstanceCVars and
			-- ApplyGameNamePlateFont). Only the game's own settings reach them there.
			instanceFriendly = {
				name = L["Dungeons and Raids"],
				order = 3.3,
				type = "group",
				inline = true,
				hidden = isdisabled,
				args = {
					instanceFriendlyMode = {
						name = L["Friendly nameplates"],
						desc = L["Which friendly nameplates show in dungeons, raids and delves. Your own game settings come back when you leave."],
						order = 1,
						type = "select", width = "full",
						values = {
							default = L["Use the game's settings"],
							never = L["Never"],
							nameOnly = L["Names only (players)"],
							always = L["Always, with health bars"]
						},
						sorting = { "default", "never", "nameOnly", "always" },
						set = setter,
						get = getter
					},
					instanceNameSize = {
						name = L["Name size"],
						desc = L["The game's nameplate Size in dungeons, raids and delves, which sets how large the names it draws there are. 0 leaves the game's setting alone."],
						order = 2,
						type = "range", width = "full",
						min = 0, max = 5, step = 1,
						set = setter,
						get = getter
					},
					instanceHideFriendlyMinions = {
						name = L["Hide friendly pets and minions"],
						desc = L["The game draws your group's pets, totems and guardians with a health bar there. Hides them in dungeons, raids and delves."],
						order = 3,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					instanceFriendlyFont = {
						name = L["AzeriteUI outline on the game's names"],
						desc = L["Gives the names the game draws on nameplates the outline and shadow of AzeriteUI's own nameplate names."],
						order = 4,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					instanceNote = {
						name = L["The game draws friendly nameplates in these places itself, and pets and NPCs always keep a health bar there. These options change the game's own settings while you are inside."],
						order = 5,
						type = "description", width = "full"
					}
				}
			},
			-- Castbar.lua, NamePlate_UpdateCastTargetVisuals.
			enemyCastbars = {
				name = L["Enemy Castbars"],
				order = 3.5,
				type = "group",
				inline = true,
				hidden = isdisabled,
				args = {
					castTargetName = {
						name = L["Show who the cast is aimed at"],
						desc = L["The name of the cast's target under the spell name, in their class color. The game decides which casts show a name."],
						order = 1,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					castTargetedGlow = {
						name = L["Glow when a cast is aimed at you"],
						desc = L["A red glow behind the castbar while that enemy is casting at you."],
						order = 2,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					castImportantGlow = {
						name = L["Glow on important casts"],
						desc = L["An ember glow behind the castbar for casts the game marks as important, such as those that are deadly if not interrupted."],
						order = 3,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					-- NamePlates/Castbar.lua, Castbar_PostInterrupted.
					showInterrupter = {
						name = L["Show who interrupted"],
						desc = L["The name of whoever interrupted the cast, in their class color, while the castbar shows the interruption."],
						order = 4,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					}
				}
			},
			-- NamePlates/Visibility.lua, UpdateMythicPlusForces.
			mythicPlusForces = {
				name = L["Mythic+"],
				order = 3.6,
				type = "group",
				inline = true,
				hidden = isdisabled,
				args = {
					showMythicPlusForces = {
						name = L["Show enemy forces per mob"],
						desc = L["During a Mythic+ key, how much of the key's enemy forces each enemy is worth, inside its health bar."],
						order = 1,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					}
				}
			},
			-- Threat roles (NamePlates/Visibility.lua, GetActiveThreatRole, GetTankThreatState,
			-- GetRoleThreatState; Elements.lua, TankThreat_Update, RoleThreat_Update).
			tank = {
				name = L["Threat Roles"],
				order = 4.5,
				type = "group",
				inline = true,
				hidden = isdisabled,
				args = {
					tankDescription = {
						name = L["Threat colors and warnings for your role. Tank: mobs you hold stay calm, a mob about to be pulled from you warns, a mob someone else has stands out, and a mob another tank holds has its own color. Healer and DPS: mobs the tank holds stay calm, your threat closing in on the tank's warns, and a mob on you stands out; as a healer, a mob hitting someone who is not a tank has its own color. The colors follow Enemy Threat Colors."],
						order = 1,
						type = "description",
						width = "full"
					},
					threatRole = {
						name = L["Threat role"],
						desc = L["Automatic: from your group role, specialization or talents, where the setting below allows it. Bear Form, Dire Bear Form, Defensive Stance and Righteous Fury count as tanking."],
						order = 2,
						type = "select", width = "full",
						values = {
							auto = L["Automatic"],
							tank = L["Tank"],
							healer = L["Healer"],
							dps = L["DPS"],
							off = L["Off"]
						},
						sorting = { "auto", "tank", "healer", "dps", "off" },
						set = function(info, val)
							local module = getmodule()
							if (module and ns.LayoutPresets and ns.LayoutPresets:SaveSetting("NamePlates", "threatRole", val)) then
								return module:RefreshLayoutPreset()
							end
							setter(info, val)
							if (module and module.OnThreatRoleContextChanged) then
								module:OnThreatRoleContextChanged("SETTING")
							end
						end,
						get = function(info)
							local module = getmodule()
							return module and module.GetThreatRoleSetting and module:GetThreatRoleSetting() or "auto"
						end
					},
					threatRoleDetected = {
						name = function()
							local module = getmodule()
							local role = module and module.GetDetectedThreatRole and module:GetDetectedThreatRole()
							local names = { tank = L["Tank"], healer = L["Healer"], dps = L["DPS"] }
							return string.format(L["Automatic picks for you now: %s"], names[role] or L["DPS"])
						end,
						order = 2.5,
						type = "description",
						width = "full"
					},
					threatRoleScope = {
						name = L["Works in"],
						desc = L["Where Automatic picks a role, and where the threat percent and the alerts work. A role picked by hand colors the nameplates everywhere."],
						order = 2.7,
						type = "select", width = "full",
						values = {
							group = L["Only in a group"],
							instance = L["Only in dungeons and raids"],
							always = L["Always, solo too"]
						},
						sorting = { "group", "instance", "always" },
						set = function(info, val)
							setter(info, val)
							local module = getmodule()
							if (module and module.OnThreatRoleContextChanged) then
								module:OnThreatRoleContextChanged("SETTING")
							end
						end,
						get = function(info)
							local value = getter(info)
							if (value == "instance" or value == "always") then
								return value
							end
							return "group"
						end
					},
					tankTargetNames = {
						name = L["Show who loose mobs are attacking"],
						desc = L["In tank and healer mode, a mob you do not hold, or one hitting someone who is not a tank, shows the name of the player it is attacking under its health bar."],
						order = 3,
						type = "toggle", width = "full",
						set = function(info, value)
							local module = getmodule()
							if (module and ns.LayoutPresets and ns.LayoutPresets:SaveSetting("NamePlates", "tankTargetNames", value)) then
								return module:RefreshLayoutPreset()
							end
							setter(info, value)
						end,
						get = function(info)
							local module = getmodule()
							if (module and type(module.presetSettings) == "table") then return module.presetSettings.tankTargetNames end
							return getter(info)
						end
					},
					threatPercentPlates = {
						name = L["Show threat percent"],
						desc = L["Shows a threat percent inside each mob's health bar. Healer and DPS: your own threat on it. Tank: on a mob you hold, the highest threat of anyone else in your group, so you see who is about to pull it; on a mob you lost, your own, to win it back. At 100% it changes hands."],
						order = 5,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					threatWarnPercent = {
						name = L["Threat warning"],
						desc = L["In healer and DPS mode, a mob gets the warning color once your threat on it reaches this share of what pulls it. 100% is where you pull it."],
						order = 6,
						type = "range", width = "full",
						min = 50, max = 100, step = 5,
						set = setter,
						get = getter
					},
					-- The three alerts, each with its own sound (NamePlates/Elements.lua, FireThreatAlert).
					tankLostAggroSound = {
						name = L["Alert when you lose a mob"],
						desc = L["In tank mode, alerts you when a mob you held goes to someone who is not a tank."],
						order = 10,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					tankLostAggroSoundFile = threatAlertSoundOption("lost", "tankLostAggroSound", 10.5),
					threatWarnSound = {
						name = L["Alert when your threat gets close"],
						desc = L["In healer and DPS mode, alerts you when your threat on a mob reaches the warning or you are about to pull it."],
						order = 11,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					threatWarnSoundFile = threatAlertSoundOption("close", "threatWarnSound", 11.5),
					threatAggroSound = {
						name = L["Alert when a mob turns on you"],
						desc = L["In healer and DPS mode, alerts you when a mob starts attacking you."],
						order = 12,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					threatAggroSoundFile = threatAlertSoundOption("aggro", "threatAggroSound", 12.5),
					-- Tank mode: healers' mana (NamePlates/GroupMana.lua).
					tankManaWarning = {
						name = L["Warn when your healer runs low on mana"],
						desc = L["In tank mode, in a group: a yellow line in the middle of the screen while your healer is under 50% mana, and a red one under 25%, as a reminder to slow down. In combat the game hides other players' mana from addons, so there you get the line only; the sound plays when someone drops past a line while it can be read, usually as the pull ends."],
						order = 13,
						type = "toggle", width = "full",
						set = function(info, val)
							setter(info, val)
							local module = getmodule()
							if (module and module.ConfigureGroupMana) then module:ConfigureGroupMana() end
						end,
						get = getter
					},
					tankManaWatch = {
						name = L["Whose mana"],
						desc = L["Healers: group members with the Healer role, or everyone who uses mana when nobody has the role. Healers and mana users: casters such as mages and warlocks too. In a raid only healers are watched, five at most."],
						order = 13.2,
						type = "select", width = "full",
						values = {
							healers = L["Healers"],
							mana = L["Healers and mana users"]
						},
						sorting = { "healers", "mana" },
						disabled = function(info) return not getoption(info, "tankManaWarning") end,
						set = function(info, val)
							setter(info, val)
							local module = getmodule()
							if (module and module.ConfigureGroupMana) then module:ConfigureGroupMana() end
						end,
						get = function(info)
							return getter(info) == "mana" and "mana" or "healers"
						end
					},
					tankManaSoundFile = threatAlertSoundOption("mana", "tankManaWarning", 13.5),
					tankManaPreview = {
						name = L["Preview"],
						desc = L["Shows a yellow and a red example line for a few seconds."],
						order = 13.7,
						type = "execute", width = "full",
						func = function()
							local module = getmodule()
							if (module and module.PreviewGroupMana) then module:PreviewGroupMana() end
						end
					},
					-- What every alert does.
					threatAlertEffects = {
						name = L["What an alert does"],
						order = 20,
						type = "description", fontSize = "medium", width = "full"
					},
					threatAlertSoundOn = {
						name = L["Play the sound"],
						desc = L["Alerts play the sound chosen for them."],
						order = 21,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					threatAlertFlash = {
						name = L["Flash the screen edge"],
						desc = L["Alerts flash a red edge around the screen, like the game's low health warning."],
						order = 22,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					threatAlertPulse = {
						name = L["Pulse the nameplate"],
						desc = L["Alerts make the mob's nameplate glow for a moment in the alert's color."],
						order = 23,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					},
					threatAlertText = {
						name = L["Show a text warning"],
						desc = L["Alerts show a short warning in the middle of the screen, with the mob's name, or for a lost mob the name of who it went to."],
						order = 24,
						type = "toggle", width = "full",
						set = setter,
						get = getter
					}
				}
			},
			colors = {
				name = L["Colors"],
				order = 4,
				type = "group",
				inline = true,
				hidden = isdisabled,
				args = {
					threatColorPreset = {
						name = L["Enemy threat colors"],
						desc = L["Choose a color-blind friendly preset for enemy nameplate threat colors."],
						order = 1,
						type = "select", width = "full",
						values = {
							azerite = L["AzeriteUI Classic"],
							deepYellow = L["AzeriteUI deep yellow"],
							blueOrange = L["Blue / orange"],
							tealPurple = L["Teal / purple"],
							highContrast = L["High contrast"]
						},
						set = setter,
						get = function(info)
							local value = getter(info)
							if (value == "deepYellow" or value == "blueOrange" or value == "tealPurple" or value == "highContrast") then
								return value
							end
							return "azerite"
						end
					},
					threatColorDescription = {
						name = L["Enemy health threat colors are separate from castbar interrupt colors. AzeriteUI deep yellow keeps the non-target combat health yellow darker than the castbar ready-interrupt yellow."],
						order = 2,
						type = "description",
						width = "full"
					},
					-- Elements.lua, Health_UpdateColor.
					classColorEnemyPlayers = {
						name = L["Class colors for enemy players"],
						desc = L["Enemy player health bars use the player's class color, in PvP too."],
						order = 3,
						type = "toggle", width = "full",
						set = setter,
						get = function(info) return getter(info) ~= false end
					},
					classColorFriendlyPlayers = {
						name = L["Class colors for friendly players"],
						desc = L["Friendly player health bars use the player's class color. Not used while friendly players show names only."],
						order = 4,
						type = "toggle", width = "full",
						set = setter,
						get = function(info) return getter(info) and true or false end
					}
				}
			},
			advanced = {
				name = L["Advanced"],
				order = 5,
				type = "group",
				inline = true,
				hidden = function(info) return isdisabled(info) or not ns.IsRetail end,
				args = {
					interruptLegend = {
						name = L["Enemy castbar interrupt colors:\nYellow = primary interrupt ready\nRed = primary interrupt unavailable\nGray = cast cannot be interrupted"],
						order = 0,
						type = "description",
						width = "full"
					}
				}
			}
		}
	}

	if (ns.IsRetail) then
		options.args.advanced.args.showBlizzardWidgets = {
			name = L["Show Blizzard widgets"],
			desc = L["Show Blizzard's encounter and objective widgets when a plate supports them."],
			order = 1,
			type = "toggle", width = "full",
			set = setter,
			get = getter
		}
	end

	-- The spell ID fields fold away under the picker button; their keys and paths stay searchable.
	local renderer = ns.OptionsKit and ns.OptionsKit.Renderer
	local auraFilters = options.args.auraFilters
	if (renderer and renderer.SetNavigation and renderer.SetStartClosed and auraFilters) then
		renderer:SetNavigation(auraFilters, "sections")
		renderer:SetStartClosed(auraFilters.args.auraManual)
	end

	-- Five tabs instead of sixteen sections in one column (Docs/Options Navigation Review -
	-- 2026-11-22.md, step 5). The groups above move as they are and a few rows leave the old
	-- Visibility catch-all; every setting keeps its key, getter and module, only its path
	-- gains a tab. Enable, the conflict note, the Execute Range pointer and the credit stay
	-- above the tabs.
	local args = options.args
	local vis = args.visibility.args
	local function Take(from, ...)
		local out = {}
		for i = 1, select("#", ...) do
			local key = select(i, ...)
			out[key] = from[key]
			from[key] = nil
		end
		return out
	end
	local function Group(name, order, inner)
		return { name = name, order = order, type = "group", inline = true, hidden = isdisabled, args = inner }
	end
	local function Tab(name, order, inner)
		return { name = name, order = order, type = "group", hidden = isdisabled, args = inner }
	end

	-- Names gains the two rows that were in Visibility.
	local nameRows = Take(vis, "showNameAlways", "showObjectNames")
	nameRows.showNameAlways.order, nameRows.showObjectNames.order = 0.5, 0.6
	args.names.args.showNameAlways, args.names.args.showObjectNames = nameRows.showNameAlways, nameRows.showObjectNames
	local quest = Group(L["Quest Marks"], 1.15, Take(vis, "showQuestMarker", "showQuestProgress", "hideFinishedQuestMarker"))
	local health = Group(L["Health Text"], 1.16, Take(vis, "healthValuePlacement"))
	local combo = Group(L["Combo Points"], 3.7, Take(vis, "showComboPoints", "comboPointScale"))
	local shown = Group(L["Show auras"], 1, Take(vis, "showAuras", "showAurasOnTargetOnly"))
	-- What is left are the "only for your target" filters.
	args.visibility.name = L["Only for Your Target"]

	-- Advanced held the interrupt colour legend and the Blizzard widgets switch.
	local advanced = args.advanced and args.advanced.args or {}
	if (advanced.interruptLegend) then
		advanced.interruptLegend.hidden = function() return not ns.IsRetail end
		args.enemyCastbars.args.interruptLegend = advanced.interruptLegend
	end
	if (advanced.showBlizzardWidgets and args.stacking) then
		advanced.showBlizzardWidgets.order = 100
		args.stacking.args.showBlizzardWidgets = advanced.showBlizzardWidgets
	end
	args.advanced = nil

	local tabs = {
		general = Tab(L["General"], 1, { names = args.names, questMarks = quest, healthText = health,
			size = args.size, colors = args.colors }),
		friendly = Tab(L["Friendly"], 2, { friendlyPlayers = args.friendlyPlayers,
			friendlyNPCNames = args.friendlyNPCNames, instanceFriendly = args.instanceFriendly }),
		enemies = Tab(L["Enemies"], 3, { enemyCastbars = args.enemyCastbars, tank = args.tank,
			mythicPlusForces = args.mythicPlusForces, comboPoints = combo }),
		auras = Tab(L["Auras"], 4, { auraDisplay = shown, auraFilters = args.auraFilters }),
		visibility = Tab(L["Visibility"], 5, { targetOnly = args.visibility, stacking = args.stacking,
			contentSettings = args.contentSettings, fading = args.fading, otherFights = args.otherFights })
	}
	for _, key in ipairs({ "names", "size", "colors", "friendlyPlayers", "friendlyNPCNames", "instanceFriendly",
		"enemyCastbars", "tank", "mythicPlusForces", "auraFilters", "visibility", "stacking", "contentSettings",
		"fading", "otherFights" }) do
		args[key] = nil
	end
	for key, tab in pairs(tabs) do args[key] = tab end
	if (renderer and renderer.SetNavigation) then
		renderer:SetNavigation(options, "tabs")
	end

	return options
end

Options:AddGroup("Nameplates", GenerateOptions, -7000, "frames", "NamePlates")

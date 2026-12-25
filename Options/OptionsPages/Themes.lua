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

local L = LibStub("AceLocale-3.0"):GetLocale((...))

local Options = ns:GetModule("Options")

-- Core/ThemeEffects.lua owns the choice of theme and of the crystal and orb
-- effects; Core/HunterTheme.lua, Core/PaladinTheme.lua, Core/MageTheme.lua and
-- Core/MageCrystalPreview.lua own each theme's own settings. Everything is
-- per character (ns.db.char), so no profile defaults are bound here.
-- A theme's settings show only while that theme is in use. With Lite+ on, the
-- crystal and orb effects can come from another theme, and the settings of
-- whichever effects are in use show too. Switching theme reloads, as each
-- theme rebuilds the frame layouts; everything else applies at once.

local ClassName = function(token, fallback)
	local names = _G.LOCALIZED_CLASS_NAMES_MALE
	return names and names[token] or fallback
end

-- Proper names of the bows each endcap is drawn after; not translated.
local ENDCAP_NAMES = {
	thasdorah = "Thas'dorah", talonclaw = "Talonclaw", titanstrike = "Titanstrike",
	thoridal = "Thori'dal", raeshalare = "Rae'shalare", none = _G.NONE or "None"
}
local ENDCAP_ORDER = { "thasdorah", "talonclaw", "titanstrike", "thoridal", "raeshalare", "none" }

-- The Mage staves; "school" follows the crystal's school.
local MAGE_ENDCAP_NAMES = {
	aluneth = "Aluneth", felomelorn = "Felo'melorn", ebonchill = "Ebonchill",
	atiesh = "Atiesh", dragonwrath = "Dragonwrath", none = _G.NONE or "None"
}
local MAGE_ENDCAP_ORDER = { "school", "aluneth", "felomelorn", "ebonchill", "atiesh", "dragonwrath", "none" }

local Effects = function() return ns.ThemeEffects end
local Theme = function() return Effects() and Effects():GetTheme() end

-- Names shared by the theme and effect lists. "none" is Blizzard's own word.
local Label = function(key)
	if (key == "azerite") then return "AzeriteUI" end
	if (key == "legacy") then return "Legacy" end
	if (key == "hunter") then return ClassName("HUNTER", "Hunter") end
	if (key == "paladin") then return ClassName("PALADIN", "Paladin") end
	if (key == "mage") then return ClassName("MAGE", "Mage") end
	if (key == "druid") then return ClassName("DRUID", "Druid") end
	if (key == "warrior") then return ClassName("WARRIOR", "Warrior") end
	if (key == "rogue") then return ClassName("ROGUE", "Rogue") end
	if (key == "shaman") then return ClassName("SHAMAN", "Shaman") end
	if (key == "deathknight") then return ClassName("DEATHKNIGHT", "Death Knight") end
	if (key == "priest") then return ClassName("PRIEST", "Priest") end
	if (key == "warlock") then return ClassName("WARLOCK", "Warlock") end
	if (key == "moonwell") then return "Moonwell+" end
	if (key == "wildheart") then return "Wildheart" end
	if (key == "moonvein") then return "Moonvein" end
	if (key == "dreamsap") then return "Dreamsap" end
	local materialNames = { forge="Warrior - Forge", valarjar="Warrior - Valarjar", battleheart="Warrior - Battleheart",
		venom="Rogue - Venom", shadow="Rogue - Shadow", nightblood="Rogue - Nightblood",
		tides="Shaman - Tides", magma="Shaman - Magma", storm="Shaman - Storm" }
	if (materialNames[key]) then return materialNames[key] end
	local material = ns.ClassResourceEffects and ns.ClassResourceEffects:GetInfo(key)
	if (material and material.label) then return material.label end
	if (key == "theme") then return L["The theme's own"] end
	return _G.NONE or "None"
end

-- Every theme but AzeriteUI's own and the Legacy HUD is still a work in progress.
local WIP = function(key, label)
	return key ~= "azerite" and key ~= "legacy" and key ~= "theme" and key ~= "none" and label.." (WIP)" or label
end

local List = function(keys, withTheme)
	local values, sorting = {}, {}
	if (withTheme) then values.theme = Label("theme"); sorting[1] = "theme" end
	for _, key in ipairs(keys) do
		values[key] = WIP(key, Label(key))
		sorting[#sorting + 1] = key
	end
	return values, sorting
end

-- The cast bar's endcap size and nudge, kept apart from the health bars' (the
-- theme's CastEndcap methods, ThemeEngine.lua). Added to a theme group's args.
local AddCastEndcap = function(theme, args)
	local limit = ns.ThemeEngine and ns.ThemeEngine.EndcapOffsetLimit or 60
	args.castHeader = { name = L["Castbar"], order = 10, type = "header" }
	args.castEndcapScale = {
		name = L["Castbar endcap size"],
		desc = L["How large the castbar's ornaments are drawn. They grow and shrink around their own centre."],
		order = 11,
		type = "range", width = "full",
		min = .5, max = 2, step = .05, isPercent = true,
		set = function(info, val) theme:SetCastEndcapScale(val) end,
		get = function(info) return theme:GetCastEndcapScale() end
	}
	args.castEndcapX = {
		name = L["X offset"],
		desc = L["Moves the castbar's ornaments out from the ends of the bar, or in over it."],
		order = 12,
		type = "range", width = "full",
		min = -limit, max = limit, step = 1,
		set = function(info, val) theme:SetCastEndcapOffset(val, nil) end,
		get = function(info) return (theme:GetCastEndcapOffset()) end
	}
	args.castEndcapY = {
		name = L["Y offset"],
		desc = L["Moves the castbar's ornaments up or down."],
		order = 13,
		type = "range", width = "full",
		min = -limit, max = limit, step = 1,
		set = function(info, val) theme:SetCastEndcapOffset(nil, val) end,
		get = function(info) return select(2, theme:GetCastEndcapOffset()) end
	}
	args.resetCastEndcap = {
		name = L["Reset castbar endcap size and position"],
		order = 14,
		type = "execute",
		func = function() theme:ResetCastEndcapPlacement() end
	}
	-- Lite+ lends effects only. Each installed theme has an independent cast
	-- boot choice, including None, on its own complete themed casing.
	local key = theme == ns.PaladinTheme and "paladin" or theme == ns.HunterTheme and "hunter"
		or theme == ns.MageTheme and "mage" or theme == ns.DruidTheme and "druid"
		or theme == ns.WarriorTheme and "warrior"
		or theme == ns.RogueTheme and "rogue"
		or theme == ns.ShamanTheme and "shaman"
		or theme == ns.DeathKnightTheme and "deathknight"
		or theme == ns.PriestTheme and "priest"
		or theme == ns.WarlockTheme and "warlock"
	local labels = { libram = "Libram", eagle = "Talonclaw", atiesh = "Atiesh", moon = L["The theme's own"], valarjar = "Valarjar", venom = "Venom Vial", totem = "Ancestral Totem", maw = "Maw of the Damned", wrath = "Light's Wrath", thalkiel = "Thal'kiel" }
	if (key and theme.GetCastEndcapChoices) then
		local values, sorting = {}, {}
		for choice in pairs(theme:GetCastEndcapChoices()) do
			values[choice] = choice == "none" and (_G.NONE or "None") or labels[choice]
			if (choice ~= "none") then sorting[#sorting+1] = choice end
		end
		table.sort(sorting); sorting[#sorting+1] = "none"
		args.castEndcap = {
			name = L["Endcap"], order = 10.5, type = "select",
			values = values, sorting = sorting,
			hidden = function() return Theme() ~= key end,
			get = function() return theme:GetCastEndcap() end,
			set = function(_, value) theme:SetCastEndcap(value) end
		}
		for _, key in ipairs({ "castHeader", "castEndcapScale", "castEndcapX", "castEndcapY", "resetCastEndcap" }) do
			local control = args[key]
			control.hidden = args.castEndcap.hidden
		end
	end
	return args
end

local GenerateHunter = function(order)
	local Hunter = ns.HunterTheme
	if (not Hunter) then return end
	return {
		name = WIP("hunter", Label("hunter")),
		order = order,
		type = "group",
		inline = true,
		hidden = function() return Theme() ~= "hunter" end,
		args = AddCastEndcap(Hunter, {
			endcap = {
				name = L["Endcap"],
				desc = L["The ornament at the outer end of the health bars."],
				order = 1,
				type = "select", width = "full",
				values = function()
					local values = {}
					for key in pairs(Hunter:GetEndcapChoices()) do values[key] = ENDCAP_NAMES[key] end
					return values
				end,
				sorting = ENDCAP_ORDER,
				set = function(info, val) Hunter:SetEndcap(val) end,
				get = function(info) return Hunter:GetEndcap() end
			},
			endcapScale = {
				name = L["Endcap size"],
				order = 2,
				type = "range", width = "full",
				min = .5, max = 2, step = .05, isPercent = true,
				set = function(info, val) Hunter:SetEndcapScale(val) end,
				get = function(info) return Hunter:GetEndcapScale() end
			},
			endcapX = {
				name = L["X offset"],
				desc = L["Moves the endcaps out from the end of the bar, or in over it. The target's mirrored endcap moves the same way."],
				order = 3,
				type = "range", width = "full",
				min = -60, max = 60, step = 1,
				set = function(info, val) Hunter:SetEndcapOffset(val, nil) end,
				get = function(info) return (Hunter:GetEndcapOffset()) end
			},
			endcapY = {
				name = L["Y offset"],
				desc = L["Moves the endcaps up or down."],
				order = 4,
				type = "range", width = "full",
				min = -60, max = 60, step = 1,
				set = function(info, val) Hunter:SetEndcapOffset(nil, val) end,
				get = function(info) return select(2, Hunter:GetEndcapOffset()) end
			},
			resetEndcap = {
				name = L["Reset endcap size and position"],
				order = 5,
				type = "execute",
				func = function() Hunter:ResetEndcapPlacement() end
			}
		})
	}
end

local GenerateMageTheme = function(order)
	local Mage = ns.MageTheme
	if (not Mage) then return end
	return {
		name = WIP("mage", Label("mage")),
		order = order,
		type = "group",
		inline = true,
		hidden = function() return Theme() ~= "mage" end,
		args = AddCastEndcap(Mage, {
			endcap = {
				name = L["Endcap"],
				desc = L["The ornament at the outer end of the health bars."],
				order = 1,
				type = "select", width = "full",
				values = function()
					local values = {}
					for key in pairs(Mage:GetEndcapChoices()) do
						values[key] = key == "school" and L["Follow the school"] or MAGE_ENDCAP_NAMES[key]
					end
					return values
				end,
				sorting = MAGE_ENDCAP_ORDER,
				set = function(info, val) Mage:SetEndcap(val) end,
				get = function(info) return Mage:GetEndcap() end
			},
			endcapScale = {
				name = L["Endcap size"],
				order = 2,
				type = "range", width = "full",
				min = .5, max = 2, step = .05, isPercent = true,
				set = function(info, val) Mage:SetEndcapScale(val) end,
				get = function(info) return Mage:GetEndcapScale() end
			},
			endcapX = {
				name = L["X offset"],
				desc = L["Moves the endcaps out from the end of the bar, or in over it. The target's mirrored endcap moves the same way."],
				order = 3,
				type = "range", width = "full",
				min = -60, max = 60, step = 1,
				set = function(info, val) Mage:SetEndcapOffset(val, nil) end,
				get = function(info) return (Mage:GetEndcapOffset()) end
			},
			endcapY = {
				name = L["Y offset"],
				desc = L["Moves the endcaps up or down."],
				order = 4,
				type = "range", width = "full",
				min = -60, max = 60, step = 1,
				set = function(info, val) Mage:SetEndcapOffset(nil, val) end,
				get = function(info) return select(2, Mage:GetEndcapOffset()) end
			},
			resetEndcap = {
				name = L["Reset endcap size and position"],
				order = 5,
				type = "execute",
				func = function() Mage:ResetEndcapPlacement() end
			}
		})
	}
end

local GenerateHunterCrystal = function(order)
	local Hunter = ns.HunterTheme
	if (not Hunter or not Hunter.GetCrystalStrength) then return end
	return {
		name = Label("hunter").." - "..L["Crystal effect"], order = order, type = "group", inline = true,
		hidden = function() return Effects():GetCrystalEffect() ~= "hunter" end,
		args = {
			strength = { name = L["Energy strength"], order = 1, type = "range", width = "full",
				min = 0, max = 1, step = .05, isPercent = true,
				get = function() return Hunter:GetCrystalStrength() end,
				set = function(_, value) Hunter:SetCrystalStrength(value) end }
		}
	}
end

-- The holy light is the Paladin effect, so it shows wherever that effect is
-- drawn: on the Paladin theme, or picked for the crystal or orb under Lite+.
local GeneratePaladin = function(order)
	local Paladin = ns.PaladinTheme
	if (not Paladin) then return end
	return {
		name = WIP("paladin", Label("paladin")),
		order = order,
		type = "group",
		inline = true,
		hidden = function()
			local effects = Effects()
			return not effects or (Theme() ~= "paladin" and effects:GetCrystalEffect() ~= "paladin" and effects:GetOrbEffect() ~= "paladin")
		end,
		args = AddCastEndcap(Paladin, {
			endcap = {
				name = L["Endcap"], desc = L["The ornament at the outer end of the health bars."],
				order = 2, type = "select", width = "full",
				values = { ashbringer = "Ashbringer", silverhand = "Silver Hand", argent = "Argent Crusade", none = _G.NONE or "None" },
				sorting = { "ashbringer", "silverhand", "argent", "none" },
				hidden = function() return Theme() ~= "paladin" end,
				get = function() return Paladin:GetEndcap() end,
				set = function(_, value) Paladin:SetEndcap(value) end
			},
			endcapScale = {
				name = L["Endcap size"], order = 3, type = "range", width = "full",
				min = .5, max = 2, step = .05, isPercent = true,
				hidden = function() return Theme() ~= "paladin" end,
				get = function() return Paladin:GetEndcapScale() end,
				set = function(_, value) Paladin:SetEndcapScale(value) end
			},
			endcapX = {
				name = L["X offset"], order = 4, type = "range", width = "full", min = -60, max = 60, step = 1,
				hidden = function() return Theme() ~= "paladin" end,
				get = function() return (Paladin:GetEndcapOffset()) end,
				set = function(_, value) Paladin:SetEndcapOffset(value, nil) end
			},
			endcapY = {
				name = L["Y offset"], order = 5, type = "range", width = "full", min = -60, max = 60, step = 1,
				hidden = function() return Theme() ~= "paladin" end,
				get = function() return select(2, Paladin:GetEndcapOffset()) end,
				set = function(_, value) Paladin:SetEndcapOffset(nil, value) end
			},
			resetEndcap = {
				name = L["Reset endcap size and position"], order = 6, type = "execute",
				hidden = function() return Theme() ~= "paladin" end,
				func = function() Paladin:ResetEndcapPlacement() end
			},
			light = {
				name = L["Holy light strength"],
				desc = L["How strongly the moving holy light shows on the power crystal and the mana orb. 0% hides it."],
				order = 1,
				type = "range", width = "full",
				min = 0, max = 1, step = .05, isPercent = true,
				set = function(info, val) Paladin:SetLightStrength(val) end,
				get = function(info) return Paladin:GetLightStrength() end
			}
		})
	}
end

local GenerateDruid = function(order)
	local Druid = ns.DruidTheme
	if (not Druid) then return end
	return {
		name = WIP("druid", Label("druid")), order = order, type = "group", inline = true,
		hidden = function()
			return Theme() ~= "druid" and Effects():GetCrystalEffect() ~= "druid" and Effects():GetOrbEffect() ~= "druid"
		end,
		args = AddCastEndcap(Druid, {
			endcap = { name = L["Endcap"], order = 3, type = "select", width = "full",
				values = { antler = "Wildheart", bear = "Guardian", owl = "Moonkin", none = _G.NONE or "None" },
				sorting = { "antler", "bear", "owl", "none" },
				hidden = function() return Theme() ~= "druid" end,
				get = function() return Druid:GetEndcap() end,
				set = function(_, value) Druid:SetEndcap(value) end },
			endcapScale = { name = L["Endcap size"], order = 4, type = "range", width = "full",
				min = .5, max = 2, step = .05, isPercent = true,
				hidden = function() return Theme() ~= "druid" end,
				get = function() return Druid:GetEndcapScale() end,
				set = function(_, value) Druid:SetEndcapScale(value) end },
			endcapX = { name = L["X offset"], order = 5, type = "range", width = "full", min = -60, max = 60, step = 1,
				hidden = function() return Theme() ~= "druid" end,
				get = function() return (Druid:GetEndcapOffset()) end,
				set = function(_, value) Druid:SetEndcapOffset(value, nil) end },
			endcapY = { name = L["Y offset"], order = 6, type = "range", width = "full", min = -60, max = 60, step = 1,
				hidden = function() return Theme() ~= "druid" end,
				get = function() return select(2, Druid:GetEndcapOffset()) end,
				set = function(_, value) Druid:SetEndcapOffset(nil, value) end },
			resetEndcap = { name = L["Reset endcap size and position"], order = 7, type = "execute",
				hidden = function() return Theme() ~= "druid" end,
				func = function() Druid:ResetEndcapPlacement() end },
			crystal = { name = L["Crystal effect"].." - "..L["Energy strength"], order = 1,
				type = "range", width = "full", min = 0, max = 1, step = .05, isPercent = true,
				hidden = function() return Effects():GetCrystalEffect() ~= "druid" end,
				get = function() return Druid:GetEffectStrength("Crystal") end,
				set = function(_, value) Druid:SetEffectStrength("Crystal", value) end },
			orb = { name = L["Orb effect"].." - "..L["Energy strength"], order = 2,
				type = "range", width = "full", min = 0, max = 1, step = .05, isPercent = true,
				hidden = function() return Effects():GetOrbEffect() ~= "druid" end,
				get = function() return Druid:GetEffectStrength("Orb") end,
				set = function(_, value) Druid:SetEffectStrength("Orb", value) end }
		})
	}
end

local GenerateWarrior = function(order)
	local Warrior = ns.WarriorTheme
	if (not Warrior) then return end
	return {
		name = WIP("warrior", Label("warrior")), order = order, type = "group", inline = true,
		hidden = function() return Theme() ~= "warrior" end,
		args = AddCastEndcap(Warrior, {
			endcap = { name = L["Endcap"], desc = L["The ornament at the outer end of the health bars."],
				order = 1, type = "select", width = "full",
				values = { stromkar = "Strom'kar", warswords = "Warswords", wrath = "Wrath Rivet", none = _G.NONE or "None" },
				sorting = { "stromkar", "warswords", "wrath", "none" },
				get = function() return Warrior:GetEndcap() end,
				set = function(_, value) Warrior:SetEndcap(value) end },
			endcapScale = { name = L["Endcap size"], order = 2, type = "range", width = "full",
				min = .5, max = 2, step = .05, isPercent = true,
				get = function() return Warrior:GetEndcapScale() end,
				set = function(_, value) Warrior:SetEndcapScale(value) end },
			endcapX = { name = L["X offset"], order = 3, type = "range", width = "full", min = -60, max = 60, step = 1,
				get = function() return (Warrior:GetEndcapOffset()) end,
				set = function(_, value) Warrior:SetEndcapOffset(value, nil) end },
			endcapY = { name = L["Y offset"], order = 4, type = "range", width = "full", min = -60, max = 60, step = 1,
				get = function() return select(2, Warrior:GetEndcapOffset()) end,
				set = function(_, value) Warrior:SetEndcapOffset(nil, value) end },
			resetEndcap = { name = L["Reset endcap size and position"], order = 5, type = "execute",
				func = function() Warrior:ResetEndcapPlacement() end }
		})
	}
end

local GenerateRogue = function(order)
	local Rogue = ns.RogueTheme
	if (not Rogue) then return end
	return {
		name = WIP("rogue", Label("rogue")), order = order, type = "group", inline = true,
		hidden = function() return Theme() ~= "rogue" end,
		args = AddCastEndcap(Rogue, {
			endcap = { name = L["Endcap"], desc = L["The ornament at the outer end of the health bars."],
				order = 1, type = "select", width = "full",
				values = { twinguard = "Twin Guard", serrated = "Serrated", venom = "Venom Vial", none = _G.NONE or "None" },
				sorting = { "twinguard", "serrated", "venom", "none" },
				get = function() return Rogue:GetEndcap() end,
				set = function(_, value) Rogue:SetEndcap(value) end },
			endcapScale = { name = L["Endcap size"], order = 2, type = "range", width = "full",
				min = .5, max = 2, step = .05, isPercent = true,
				get = function() return Rogue:GetEndcapScale() end,
				set = function(_, value) Rogue:SetEndcapScale(value) end },
			endcapX = { name = L["X offset"], order = 3, type = "range", width = "full", min = -60, max = 60, step = 1,
				get = function() return (Rogue:GetEndcapOffset()) end,
				set = function(_, value) Rogue:SetEndcapOffset(value, nil) end },
			endcapY = { name = L["Y offset"], order = 4, type = "range", width = "full", min = -60, max = 60, step = 1,
				get = function() return select(2, Rogue:GetEndcapOffset()) end,
				set = function(_, value) Rogue:SetEndcapOffset(nil, value) end },
			resetEndcap = { name = L["Reset endcap size and position"], order = 5, type = "execute",
				func = function() Rogue:ResetEndcapPlacement() end }
		})
	}
end

local GenerateShaman = function(order)
	local Shaman = ns.ShamanTheme
	if (not Shaman) then return end
	return {
		name = WIP("shaman", Label("shaman")), order = order, type = "group", inline = true,
		hidden = function() return Theme() ~= "shaman" end,
		args = AddCastEndcap(Shaman, {
			endcap = { name = L["Endcap"], desc = L["The ornament at the outer end of the health bars."],
				order = 1, type = "select", width = "full",
				values = { maelstrom = "Maelstrom", tides = "Tides", lava = "Lava Totem", none = _G.NONE or "None" },
				sorting = { "maelstrom", "tides", "lava", "none" },
				get = function() return Shaman:GetEndcap() end,
				set = function(_, value) Shaman:SetEndcap(value) end },
			endcapScale = { name = L["Endcap size"], order = 2, type = "range", width = "full",
				min = .5, max = 2, step = .05, isPercent = true,
				get = function() return Shaman:GetEndcapScale() end,
				set = function(_, value) Shaman:SetEndcapScale(value) end },
			endcapX = { name = L["X offset"], order = 3, type = "range", width = "full", min = -60, max = 60, step = 1,
				get = function() return (Shaman:GetEndcapOffset()) end,
				set = function(_, value) Shaman:SetEndcapOffset(value, nil) end },
			endcapY = { name = L["Y offset"], order = 4, type = "range", width = "full", min = -60, max = 60, step = 1,
				get = function() return select(2, Shaman:GetEndcapOffset()) end,
				set = function(_, value) Shaman:SetEndcapOffset(nil, value) end },
			resetEndcap = { name = L["Reset endcap size and position"], order = 5, type = "execute",
				func = function() Shaman:ResetEndcapPlacement() end }
		})
	}
end

local GenerateDeathKnight = function(order)
	local DeathKnight = ns.DeathKnightTheme
	if (not DeathKnight) then return end
	return {
		name = WIP("deathknight", Label("deathknight")), order = order, type = "group", inline = true,
		hidden = function() return Theme() ~= "deathknight" end,
		args = AddCastEndcap(DeathKnight, {
			endcap = { name = L["Endcap"], desc = L["The ornament at the outer end of the health bars."],
				order = 1, type = "select", width = "full",
				values = { frost = "Icebringer / Frostreaper", unholy = "Apocalypse", none = _G.NONE or "None" },
				sorting = { "frost", "unholy", "none" },
				get = function() return DeathKnight:GetEndcap() end,
				set = function(_, value) DeathKnight:SetEndcap(value) end },
			endcapScale = { name = L["Endcap size"], order = 2, type = "range", width = "full",
				min = .5, max = 2, step = .05, isPercent = true,
				get = function() return DeathKnight:GetEndcapScale() end,
				set = function(_, value) DeathKnight:SetEndcapScale(value) end },
			endcapX = { name = L["X offset"], order = 3, type = "range", width = "full", min = -60, max = 60, step = 1,
				get = function() return (DeathKnight:GetEndcapOffset()) end,
				set = function(_, value) DeathKnight:SetEndcapOffset(value, nil) end },
			endcapY = { name = L["Y offset"], order = 4, type = "range", width = "full", min = -60, max = 60, step = 1,
				get = function() return select(2, DeathKnight:GetEndcapOffset()) end,
				set = function(_, value) DeathKnight:SetEndcapOffset(nil, value) end },
			resetEndcap = { name = L["Reset endcap size and position"], order = 5, type = "execute",
				func = function() DeathKnight:ResetEndcapPlacement() end }
		})
	}
end

local GenerateRelicTheme = function(order, key, module, cap, label)
	if (not module) then return end
	return {
		name = WIP(key, Label(key)), order = order, type = "group", inline = true,
		hidden = function() return Theme() ~= key end,
		args = AddCastEndcap(module, {
			endcap = { name = L["Endcap"], desc = L["The ornament at the outer end of the health bars."],
				order = 1, type = "select", width = "full",
				values = { [cap] = label, none = _G.NONE or "None" }, sorting = { cap, "none" },
				get = function() return module:GetEndcap() end,
				set = function(_, value) module:SetEndcap(value) end },
			endcapScale = { name = L["Endcap size"], order = 2, type = "range", width = "full",
				min = .5, max = 2, step = .05, isPercent = true,
				get = function() return module:GetEndcapScale() end,
				set = function(_, value) module:SetEndcapScale(value) end },
			endcapX = { name = L["X offset"], order = 3, type = "range", width = "full", min = -60, max = 60, step = 1,
				get = function() return (module:GetEndcapOffset()) end,
				set = function(_, value) module:SetEndcapOffset(value, nil) end },
			endcapY = { name = L["Y offset"], order = 4, type = "range", width = "full", min = -60, max = 60, step = 1,
				get = function() return select(2, module:GetEndcapOffset()) end,
				set = function(_, value) module:SetEndcapOffset(nil, value) end },
			resetEndcap = { name = L["Reset endcap size and position"], order = 5, type = "execute",
				func = function() module:ResetEndcapPlacement() end }
		})
	}
end

local GenerateMoonwell = function(order)
	local Slosh = ns.MoonwellSlosh
	if (not Slosh) then return end
	return {
		name = "Moonwell+ (WIP)", order = order, type = "group", inline = true,
		hidden = function() return Effects():GetOrbEffect() ~= "moonwell" end,
		args = {
			strength = { name = L["Energy strength"], order = 1, type = "range", width = "full",
				min = 0, max = 1, step = .05, isPercent = true,
				get = function() return Slosh:GetStrength() end,
				set = function(_, value) Slosh:SetStrength(value) end }
		}
	}
end

local GenerateWildheart = function(order, flavour)
	flavour=flavour or "wildheart"
	local Crystal = ns.WildheartCrystal
	if (not Crystal) then return end
	return {
		name = Label(flavour).." (WIP)", order = order, type = "group", inline = true,
		hidden = function() return Effects():GetCrystalEffect() ~= flavour and Effects():GetOrbEffect() ~= flavour end,
		args = {
			strength = { name = L["Crystal effect"].." - "..L["Energy strength"], order = 1, type = "range", width = "full",
				hidden = function() return Effects():GetCrystalEffect() ~= flavour end,
				min = 0, max = 1, step = .05, isPercent = true,
				get = function() return Crystal:GetStrength(flavour) end,
				set = function(_, value) Crystal:SetStrength(value, flavour) end },
			orbStrength = { name = L["Orb effect"].." - "..L["Energy strength"], order = 2, type = "range", width = "full",
				hidden = function() return Effects():GetOrbEffect() ~= flavour end,
				min = 0, max = 1, step = .05, isPercent = true,
				get = function() return Crystal:GetStrength(flavour, true) end,
				set = function(_, value) Crystal:SetStrength(value, flavour, true) end }
		}
	}
end

local GenerateMage = function(order)
	local Mage = ns.MageCrystalPreview
	if (not Mage) then return end
	return {
		name = Label("mage").." (WIP)",
		order = order,
		type = "group",
		inline = true,
		hidden = function() return not Mage:IsActive() and Effects():GetOrbEffect() ~= "mage" end,
		args = {
			school = {
				name = L["School"],
				order = 1,
				type = "select", width = "full",
				values = {
					auto = L["Follow specialization"],
					arcane = _G.STRING_SCHOOL_ARCANE or "Arcane",
					fire = _G.STRING_SCHOOL_FIRE or "Fire",
					frost = _G.STRING_SCHOOL_FROST or "Frost"
				},
				sorting = { "auto", "arcane", "fire", "frost" },
				set = function(info, val) Mage:Command(val) end,
				get = function(info) return Mage:GetSchoolChoice() end
			},
			flow = {
				name = L["Moving energy"],
				desc = function()
					if (not Mage.EnergyAvailable) then return L["Work in progress: the moving energy is not in this release yet, so the crystal shows a still pattern."] end
					return L["Animates the energy inside the crystal. Off shows a still pattern."]
				end,
				order = 2,
				type = "toggle", width = "full",
				disabled = function() return not Mage.EnergyAvailable end,
				set = function(info, val) Mage:Command(val and "flow" or "static") end,
				get = function(info) return ns.db.char.mageCrystalFlow ~= false end
			},
			strength = {name=L["Crystal effect"].." - "..L["Energy strength"],order=2.1,type="range",width="full",min=0,max=1,step=.05,isPercent=true,
				hidden=function() return not Mage:IsActive() end,
				get=function() return Mage:GetEffectStrength() end,set=function(_,v) Mage:SetEffectStrength(v) end},
			orbStrength = {name=L["Orb effect"].." - "..L["Energy strength"],order=2.15,type="range",width="full",min=0,max=1,step=.05,isPercent=true,
				hidden=function() return Effects():GetOrbEffect() ~= "mage" end,
				get=function() return Mage:GetEffectStrength(true) end,set=function(_,v) Mage:SetEffectStrength(v,true) end},
			particles = {name=L["Energy particles"],order=2.2,type="toggle",width="full",
				disabled=function() return not Mage.EnergyAvailable or ns.db.char.mageCrystalFlow==false end,
				get=function() return ns.db.char.mageCrystalParticles~=false end,set=function(_,v) Mage:SetParticles(v) end},
			speed = {
				name = L["Animation speed"],
				desc = L["How fast the selected school's energy moves. 100% is an eight-second loop."],
				order = 3,
				type = "range", width = "full",
				min = .1, max = 2, step = .05, isPercent = true,
				disabled = function() return not Mage.EnergyAvailable or ns.db.char.mageCrystalFlow == false end,
				set = function(info, val) Mage:SetSchoolSpeed(val) end,
				get = function(info) return Mage:GetSchoolSpeed() end
			}
		}
	}
end

local GenerateMaterial = function(order, key)
	local Materials = ns.ClassResourceEffects
	if (not Materials) then return end
	local args = {}
	for index, kind in ipairs({"Crystal", "Orb"}) do
		local getEffect = kind == "Crystal" and "GetCrystalEffect" or "GetOrbEffect"
		local label = kind == "Crystal" and L["Crystal effect"] or L["Orb effect"]
		args[kind] = { name = label.." - "..L["Energy strength"], order = index,
			type = "range", width = "full", min = 0, max = 1, step = .05, isPercent = true,
			hidden = function() return Effects()[getEffect](Effects()) ~= key end,
			get = function() return Materials:GetStrength(key, kind) end,
			set = function(_, value) Materials:SetStrength(key, kind, value) end }
	end
	return { name = Label(key).." (WIP)", order = order, type = "group", inline = true,
		hidden = function() return Effects():GetCrystalEffect() ~= key and Effects():GetOrbEffect() ~= key end,
		args = args }
end

local GenerateOptions = function()
	if (not Effects()) then return end
	local options = {
		name = L["Themes"],
		type = "group",
		disabled = InCombatLockdown,
		args = {
			description = {
				name = L["Class artwork drawn over AzeriteUI's own frames. One theme shows at a time, and every setting here is saved per character."],
				order = 1,
				type = "description",
				fontSize = "medium"
			},
			wip = {
				name = L["Themes are a work in progress: their art and fit may still change between releases."],
				order = 1.5,
				type = "description",
				fontSize = "medium"
			},
			theme = {
				name = L["Theme"],
				desc = ns.IsForever and L["Type /reload to apply the selected theme."]
					or L["Which artwork AzeriteUI is drawn with. Switching theme reloads the interface."],
				order = 2,
				type = "select", width = "full",
				values = function() return (List(Effects():GetThemes())) end,
				sorting = function() return select(2, List(Effects():GetThemes())) end,
				-- Asks only when the switch rebuilds the frame layouts.
				confirm = function(info, value)
					if (not Effects():NeedsReload(value)) then return false end
					return ns.IsForever and L["Type /reload to apply the selected theme."] or L["Changing this reloads the interface."]
				end,
				set = function(info, val) Effects():SetTheme(val) end,
				get = function(info) return Effects():GetSelectedTheme() end
			},
			pendingTheme = {
				name = L["Type /reload to apply the selected theme."],
				order = 2.1, type = "description", fontSize = "medium",
				hidden = function() return Effects():GetSelectedTheme() == Theme() end
			},
			personalResourceSkin = {
				name = L["Personal Resource Display skin"],
				desc = L["Style the display below your character. Move it and set its visibility in Blizzard's Edit Mode. Applies after a reload."],
				order = 2.2, type = "select", width = "full",
				hidden = function() return not _G.PersonalResourceDisplayFrame end,
				values = {
					blizzard = L["Blizzard"],
					nameplate = L["Azerite Nameplate"],
					crystal = L["Crystal Rail"],
					split = L["Split Rail"],
					focus = L["Combat Focus"]
				},
				sorting = { "blizzard", "nameplate", "crystal", "split", "focus" },
				get = function() return ns.db.char.personalResourceSkin or "blizzard" end,
				set = function(_, value) ns.db.char.personalResourceSkin = value end
			},
			personalResourcePreview = {
				name = L["Preview in Edit Mode"],
				desc = L["Open Edit Mode and check Personal Resource Display to preview the skin at its saved position. Reload after changing skins."],
				order = 2.3, type = "execute", width = "full",
				hidden = function() return not (_G.PersonalResourceDisplayFrame and _G.EditModeManagerFrame) end,
				disabled = function()
					local manager = _G.EditModeManagerFrame
					return InCombatLockdown() or not (manager and manager:CanEnterEditMode())
				end,
				func = function()
					local manager = _G.EditModeManagerFrame
					if (InCombatLockdown() or not (manager and manager:CanEnterEditMode())) then return end
					Options:CloseOptionsMenu()
					ShowUIPanel(manager)
				end
			},
			legacyShowLevels = {
				name = L["Show levels"],
				desc = L["Show levels before player, target and party names in the Legacy theme."],
				order = 3, type = "toggle", width = "full",
				hidden = function() return Theme() ~= "legacy" end,
				get = function() return ns.LegacyHUD:GetShowLevels() end,
				set = function(_, value) ns.LegacyHUD:SetShowLevels(value) end
			},
			litePlus = {
				name = "Lite+",
				desc = L["Use the power crystal and mana orb effects of the other themes on the theme you are using. Only the settings of the effects you pick are shown."],
				order = 3,
				type = "toggle", width = "full",
				-- The Legacy HUD draws no crystal or orb effects (ThemeEffects.lua).
				hidden = function() return Theme() == "legacy" end,
				set = function(info, val) Effects():SetLitePlus(val) end,
				get = function(info) return Effects():IsLitePlus() end
			},
			seasonPlay = {
				name = L["Seasonal play"],
				desc = L["Something of the season falls and settles on your interface, in the AzeriteUI window and in the game menu. Sweep it off with the cursor, or hold the left mouse button on it to pack a ball. Every holiday also has a game of its own on the screen."],
				order = 3.45, type = "select", width = "full",
				values = {
					off = L["Off"],
					breaks = L["On breaks: away, game menu, login"],
					always = L["Always, except in combat"]
				},
				sorting = { "off", "breaks", "always" },
				hidden = function() return not ns.SeasonPlay or not ns.SeasonPlay:FindToday() end,
				disabled = function() return ns.SeasonPlay:IsHidden() or ns.SeasonPlay:IsStill() end,
				get = function() return ns.SeasonPlay:GetMode() end,
				set = function(_, value) ns.SeasonPlay:SetMode(value) end
			},
			seasonGames = {
				name = L["Seasonal games"],
				desc = L["Play the game of any holiday, on any day. Your seasonal settings and what you collect during the holidays stay as they are."],
				order = 3.46, type = "execute", width = "full",
				hidden = function() return not ns.SeasonMenu end,
				disabled = function() return InCombatLockdown() end,
				func = function()
					if (InCombatLockdown()) then return end
					Options:CloseOptionsMenu()
					ns.SeasonMenu:Open()
				end
			},
			halloween = {
				name = L["Hide Halloween decorations"],
				desc = L["Hide the seasonal decorations for this character until next Halloween. Available only during the event."],
				order = 3.5, type = "toggle", width = "full",
				hidden = function() return not ns.Halloween or not ns.Halloween:GetSeasonYear() end,
				get = function() return ns.Halloween:IsHidden() end,
				set = function(_, value) ns.Halloween:SetHidden(value) end
			},
			winterVeil = {
				name = L["Hide Winter Veil decorations"],
				desc = L["Hide the seasonal decorations for this character until next Winter Veil. Available only during the event."],
				order = 3.6, type = "toggle", width = "full",
				hidden = function() return not ns.WinterVeil or not ns.WinterVeil:GetSeasonYear() end,
				get = function() return ns.WinterVeil:IsHidden() end,
				set = function(_, value) ns.WinterVeil:SetHidden(value) end
			},
			winterVeilStill = {
				name = L["Keep Winter Veil decorations still"],
				desc = L["Show the decorations without snow, blinking lights, swinging lanterns or visitors on the minimap."],
				order = 3.7, type = "toggle", width = "full",
				hidden = function() return not ns.WinterVeil or not ns.WinterVeil:GetSeasonYear() end,
				disabled = function() return ns.WinterVeil:IsHidden() end,
				get = function() return ns.WinterVeil:IsStill() end,
				set = function(_, value) ns.WinterVeil:SetStill(value) end
			},
			lunarFestival = {
				name = L["Hide Lunar Festival decorations"],
				desc = L["Hide the Lunar Festival decorations for this character until next year."],
				order = 3.8, type = "toggle", width = "full",
				hidden = function() return not ns.LunarFestival or not ns.LunarFestival:GetSeasonYear() end,
				get = function() return ns.LunarFestival:IsHidden() end,
				set = function(_, value) ns.LunarFestival:SetHidden(value) end
			},
			lunarFestivalStill = {
				name = L["Keep Lunar Festival decorations still"],
				desc = L["Keep the lanterns lit without changing their brightness."],
				order = 3.9, type = "toggle", width = "full",
				hidden = function() return not ns.LunarFestival or not ns.LunarFestival:GetSeasonYear() end,
				disabled = function() return ns.LunarFestival:IsHidden() end,
				get = function() return ns.LunarFestival:IsStill() end,
				set = function(_, value) ns.LunarFestival:SetStill(value) end
			},
			loveFestival = {
				name = L["Hide Love is in the Air decorations"],
				desc = L["Hide the roses, letters and hearts for this character until next year."],
				order = 3.92, type = "toggle", width = "full",
				hidden = function() return not ns.LoveFestival or not ns.LoveFestival:GetSeasonYear() end,
				get = function() return ns.LoveFestival:IsHidden() end,
				set = function(_, value) ns.LoveFestival:SetHidden(value) end
			},
			loveFestivalStill = {
				name = L["Keep Love is in the Air decorations still"],
				desc = L["Show the decorations without rose petals falling on the minimap."],
				order = 3.93, type = "toggle", width = "full",
				hidden = function() return not ns.LoveFestival or not ns.LoveFestival:GetSeasonYear() end,
				disabled = function() return ns.LoveFestival:IsHidden() end,
				get = function() return ns.LoveFestival:IsStill() end,
				set = function(_, value) ns.LoveFestival:SetStill(value) end
			},
			effects = {
				name = "Lite+",
				order = 4,
				type = "group",
				inline = true,
				hidden = function() return Theme() == "legacy" or not Effects():IsLitePlus() end,
				args = {
					crystal = {
						name = L["Crystal effect"],
						desc = L["Which effect plays inside the power crystal."],
						order = 1,
						type = "select", width = "full",
						values = function() return (List(Effects():GetCrystalEffects(), true)) end,
						sorting = function() return select(2, List(Effects():GetCrystalEffects(), true)) end,
						set = function(info, val) Effects():SetCrystalChoice(val) end,
						get = function(info) return Effects():GetCrystalChoice() end
					},
					orb = {
						name = L["Orb effect"],
						desc = L["Which effect plays inside the mana orb."],
						order = 2,
						type = "select", width = "full",
						values = function() return (List(Effects():GetOrbEffects(), true)) end,
						sorting = function() return select(2, List(Effects():GetOrbEffects(), true)) end,
						set = function(info, val) Effects():SetOrbChoice(val) end,
						get = function(info) return Effects():GetOrbChoice() end
					}
				}
			},
			hunter = GenerateHunter(10),
			hunterCrystal = GenerateHunterCrystal(11),
			paladin = GeneratePaladin(20),
			druid = GenerateDruid(22),
			warrior = GenerateWarrior(26),
			rogue = GenerateRogue(27),
			shaman = GenerateShaman(28),
			deathknight = GenerateDeathKnight(29),
			priest = GenerateRelicTheme(30, "priest", ns.PriestTheme, "tuure", "T'uure"),
			warlock = GenerateRelicTheme(31, "warlock", ns.WarlockTheme, "ulthalesh", "Ulthalesh"),
			moonwell = GenerateMoonwell(23),
			wildheart = GenerateWildheart(24),
			moonvein = GenerateWildheart(24.1, "moonvein"),
			dreamsap = GenerateWildheart(24.2, "dreamsap"),
			mageTheme = GenerateMageTheme(25),
			mage = GenerateMage(30),
			forge = GenerateMaterial(31, "forge"),
			valarjar = GenerateMaterial(31.1, "valarjar"),
			battleheart = GenerateMaterial(31.2, "battleheart"),
			venom = GenerateMaterial(32, "venom"),
			shadow = GenerateMaterial(32.1, "shadow"),
			nightblood = GenerateMaterial(32.2, "nightblood"),
			tides = GenerateMaterial(33, "tides"),
			magma = GenerateMaterial(33.1, "magma"),
			storm = GenerateMaterial(33.2, "storm")
		}
	}
	if (ns.ClassResourceEffects) then
		for index, key in ipairs(ns.ClassResourceEffects:GetKeys()) do
			if (not options.args[key]) then options.args[key] = GenerateMaterial(34+index/100, key) end
		end
	end
	return options
end

Options:AddGroup("Themes", GenerateOptions, -9500, "setup")

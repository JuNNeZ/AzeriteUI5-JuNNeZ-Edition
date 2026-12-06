local Addon, ns = ...
local L = LibStub("AceLocale-3.0"):GetLocale(Addon)
local Options = ns:GetModule("Options")
local Layout = ns.LayoutPresets

local order = { "standard", "tank", "healer", "arena", "explorer" }

local GenerateOptions = function()
	if (not Layout) then return end
	local values = {
		standard = L["Standard / DPS"], tank = L["Tank"], healer = L["Healer"],
		arena = L["Arena"], explorer = L["Explorer"]
	}
	local usingLegacy = function() return ns.LegacyHUD and ns.LegacyHUD:IsActive() end
	local args = {
		description = {
			type = "description", order = 1, fontSize = "medium",
			name = L["Standard uses your current layout. Tank brings casts and party frames near the pull. Healer puts the group below your character. Arena puts both teams around Focus. Explorer clears the middle of the screen."]
		},
		legacy = {
			type = "description", order = 2, hidden = function() return not usingLegacy() end,
			name = L["Layout presets are available with the Azerite HUD."]
		},
		explorerTracker = {
			type = "description", order = 3, hidden = function() return Layout:GetSelection() ~= "explorer" end,
			name = L["Set the Objectives Tracker position in Blizzard Edit Mode."]
		},
		preset = {
			type = "select", order = 10, width = "full", name = L["Active layout"], values = values, sorting = order,
			desc = L["Layouts switch outside combat. A manual selection with automatic switching enabled lasts until your next specialization change."],
			get = function() return Layout:GetSelection() end,
			set = function(_, value) Layout:Select(value) end
		},
		useSettings = {
			type = "toggle", order = 20, width = "full", name = L["Use recommended preset settings"],
			desc = L["Use each preset's recommended visibility and highlights alongside its frame placement. Standard always uses your usual settings."],
			get = function() return Layout:GetCharacter().useSettings ~= false end,
			set = function(_, value) Layout:SetUseSettings(value) end
		},
		auto = {
			type = "toggle", order = 30, width = "full", name = L["Switch layout by specialization"],
			desc = L["Choose a layout below for each specialization on this character. Specializations without an assignment use Standard."],
			get = function() return Layout:GetCharacter().auto == true end,
			set = function(_, value) Layout:SetAuto(value) end
		},
		reset = {
			type = "execute", order = 100, width = "full", name = L["Reset this preset's positions"],
			disabled = function() return not Layout:IsCustom() or InCombatLockdown() end,
			confirm = function() return L["Restore the built-in positions for this preset?"] end,
			func = function() Layout:ResetActivePositions() end
		}
	}
	for index, spec in ipairs(Layout:GetSpecializations()) do
		local id, name = spec[1], spec[2]
		args["spec" .. id] = {
			type = "select", order = 30 + index, width = "full", name = name, values = values, sorting = order,
			disabled = function() return not Layout:GetCharacter().auto end,
			get = function()
				local specs = Layout:GetCharacter().specs
				local key = specs and specs[id]
				return values[key] and key or "standard"
			end,
			set = function(_, value) Layout:SetSpec(id, value) end
		}
	end
	return { name = L["Layout Presets"], type = "group", disabled = usingLegacy, args = args }
end

Options:AddGroup("Layout Presets", GenerateOptions, -6910, "frames")

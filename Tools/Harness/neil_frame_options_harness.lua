-- Real source slices: independent aura viewports, unit reuse and per-bar settings.
-- Offline stubs only; does not emulate Blizzard widgets, rendering or secure clicks.
-- Run: lua Tools/Harness/neil_frame_options_harness.lua <addon root>
local root = arg[1] or "."
local checks = 0
local function check(value, message)
	checks = checks + 1
	assert(value, message)
end
local function read(path)
	local file = assert(io.open(root .. "/" .. path, "rb"))
	local text = file:read("*a"):gsub("\r\n", "\n")
	file:close()
	return text
end
local function slice(text, first, last)
	local a = assert(text:find(first, 1, true), first)
	local b = assert(text:find(last, a, true), last)
	return text:sub(a, b - 1)
end
local function run(code, env)
	local chunk = assert(loadstring(code))
	setfenv(chunk, setmetatable(env, { __index = _G }))
	return chunk()
end
local function region(harmful)
	return {
		isHarmful = harmful,
		SetSize = function(self, w, h) self.w, self.h = w, h end,
		ClearAllPoints = function() end,
		SetPoint = function(self, ...) self.point = { ... } end,
		SetScale = function(self, scale) self.scale = scale end,
		IsShown = function() return true end,
		Configure = function(self, config) self.config = config end
	}
end
local party = read("Components/UnitFrames/Units/Party.lua")
local profile = { AuraSize = 30, partyAuraDebuffScale = 150, AurasMaxCols = 3 }
local config = { AuraSize = 30, AurasNumTotal = 6, AurasFrameGap = 6 }
local ns = { GetConfig = function() return config end, PlayerAuraContainers = { BuildGroupFrameConfig = function(o) return o end } }
local env = { ns = ns, GetPartyAuraProfile = function() return profile end,
	math_floor = math.floor, math_max = math.max, math_min = math.min, math_ceil = math.ceil }
local helpers = slice(party, "local GetPartyAuraSetting = function", "local CreateHealthColors = function")
local layout, position = run(helpers .. slice(party, "local ApplyPartyAuraLayout = function", "-- The game's own filter decides")
	.. "\nreturn ApplyPartyAuraLayout, PartyAura_SetPosition", env)
local frame = { Auras = region(), NativeAuras = region(), NativeDebuffs = region() }
layout(frame)
check(profile.partyAuraDebuffSize == 45, "old relative size migrated without changing appearance")
check(frame.NativeAuras.w == 98 and frame.NativeDebuffs.w == 143, "each viewport fits exactly three differently sized icons")
check(frame.NativeAuras.h == 64 and frame.NativeDebuffs.h == 94, "each viewport reserves its own two rows")
check(frame.Auras.point[1] == "TOP" and frame.Auras.point[2] == frame and frame.Auras.point[3] == "BOTTOM"
	and frame.Auras.point[5] == -6 and frame.NativeAuras.point[1] == "TOP" and frame.NativeAuras.point[2] == frame
	and frame.NativeAuras.point[3] == "BOTTOM" and frame.NativeAuras.point[5] == -6, "both layouts start just below the party frame")
check(frame.NativeDebuffs.point[5] == -36, "debuff viewport starts six pixels after first buff row")
check(not frame.NativeAuras.config.showOther and frame.NativeDebuffs.config.showOther,
	"separate mode draws harmful groups only in the second viewport")
profile.partyAuraRowGap = 40
layout(frame)
check(frame.NativeDebuffs.point[5] == -70, "slider reserves extra room for wrapped buff rows")
profile.partyAuraRowGap = -5
layout(frame)
check(frame.NativeDebuffs.point[5] == -30, "negative saved gap clamps to zero")
profile.partyAuraRowGap = 999
layout(frame)
check(frame.NativeDebuffs.point[5] == -190, "oversized saved gap clamps to slider maximum")
profile.partyAuraRowGap = nil
profile.AuraSize = 18
layout(frame)
check(frame.NativeDebuffs.config.harmfulSize == 45, "changing buffs preserves migrated debuff size")
profile.partyAuraDebuffSize = 24
profile.AurasGrowthY = "UP"
profile.AurasGrowthX = "LEFT"
layout(frame)
check(frame.NativeAuras.config.size == 18 and frame.NativeDebuffs.w == 80, "independent debuff resize")
check(frame.Auras.point[1] == "BOTTOM" and frame.Auras.point[3] == "TOP" and frame.Auras.point[5] == 6
	and frame.NativeAuras.config.initialAnchor == "BOTTOMRIGHT", "up-left growth starts above the party frame")
check(frame.NativeDebuffs.point[5] == 24, "upward growth separates viewports in the correct direction")
local auras = frame.Auras
auras[1], auras[2], auras[3] = region(false), region(true), region(false)
position(auras, 1, 3)
check(auras[1].w == 18 and auras[2].w == 24, "fallback uses independent actual dimensions")
check(auras[1].point[5] == 0 and auras[2].point[5] == 24, "fallback debuffs use a separate line with a border gap")
check(auras[3].point[4] == -22, "fallback left growth retains separate buff columns")
auras[1].isHarmful = true
position(auras, 1, 3)
check(auras[1].point[5] == 24 and auras[3].point[5] == 0, "same-count type replacement repositions correctly")
profile.partyAuraRowGap = 40
layout(frame)
position(auras, 1, 3)
check(auras[1].point[5] == 58, "fallback also applies the saved row gap")
auras[3].isHarmful = true
position(auras, 1, 3)
check(auras[1].point[5] == 0, "fallback with no buffs leaves no empty buff rows")
profile.partyAuraRowGap = nil

profile.partyAuraCompact = true
profile.partyAuraUseStockBehavior = false
profile.partyAuraShowBossAndImportantDebuffs = false
profile.AurasMaxCols = 2
layout(frame)
check(frame.NativeAuras.w == 52 and frame.NativeAuras.h == 164,
	"compact viewport budgets width for two large icons and combined row capacity")
check(frame.NativeAuras.config.showOwn and frame.NativeAuras.config.showOther and not frame.NativeAuras.config.showBoss,
	"one native viewport draws both types and respects the saved filters")
check(not frame.NativeDebuffs.config.showDispel and not frame.NativeDebuffs.config.showBoss
	and not frame.NativeDebuffs.config.showOther, "the second display contributes no duplicate icons")
auras[1], auras[2], auras[3] = region(true), region(false), region(true)
position(auras, 1, 3)
check(auras[1].point[4] == 0 and auras[1].point[5] == 0, "compact fallback starts with a debuff at the edge")
check(auras[2].point[4] == -28 and auras[2].point[5] == 0 and auras[2].w == 18,
	"compact fallback fits differently sized buffs and debuffs on the same row")
check(auras[3].point[4] == 0 and auras[3].point[5] == 28, "compact fallback wraps by the actual row height")
position(auras, 1, 1)
check(auras[1].point[5] == 0, "a single debuff has no placeholder above it")
profile.partyAuraCompact = false
profile.partyAuraRowGap = 40
layout(frame)
check(not auras.partyAuraCompactWidth and not frame.NativeAuras.config.showOther and frame.NativeDebuffs.config.showOther
	and frame.NativeDebuffs.point[5] == 58, "switching back restores both the groups and the saved gap")

local containers = read("Components/UnitFrames/Auras/PlayerAuraContainers.lua")
local formatRules
run(slice(containers, "local compactTimerFormatter", "local function UseTimerColors"), {
	TryCall = pcall,
	Enum = { NumericRuleFormatRounding = { Down = 2, Up = 1 } },
	C_StringUtil = { CreateNumericRuleFormatter = function()
		return { SetBreakpoints = function(_, rules) formatRules = rules end }
	end }
})
check(formatRules[1].threshold == 0 and formatRules[1].format == "%.0f" and formatRules[2].threshold == 91,
	"native raid timer renders bare seconds and keeps 90 seconds in the same display band")
ns.PlayerAuraContainers = {}
run(slice(containers, "local GROUP_HELPFUL_OWN =", "local GROUP_FRAME_CONFIG_FIELDS ="), { ns = ns })
local created = {}
ns.PlayerAuraContainers.CreateForGroupUnit = function(_, _, options) return options end
config.AurasSize = { 98, 64 }
run(slice(party, '\tif (ns.PlayerAuraContainers and ns.PlayerAuraContainers.CreateForGroupUnit) then', '\n\tApplyPartyAuraLayout(self)'),
	{ ns = ns, self = created, unit = "party1", db = config })
local groups = ns.PlayerAuraContainers.GroupFrameGroup
for _, key in ipairs(ns.PlayerAuraContainers.GroupFrameKeys) do
	local harmful = key == groups.HarmfulDispel or key == groups.HarmfulBoss or key == groups.HarmfulOther
	check((created.NativeDebuffs.groupKeys[key] == true) == harmful, "secondary viewport only registers harmful groups: " .. key)
end
check(created.NativeAuras.groupKeys == nil, "primary viewport registers all groups for either layout")
local nativeContainer
local bossAnchor = { GetWidth = function() return 40 end, GetFrameLevel = function() return 5 end }
run(slice(containers, "local BOSS_GROUP, DISPEL_SLOT", "-- Called from a group frame's PostUpdate"), {
	ns = ns, C_XMLUtil = { GetTemplateInfo = function() return true end }, GroupDisplayMixin = {},
	SetMouseInputEnabled = function() end, Mixin = function() end,
	CreateFrame = function(kind)
		local widget = region()
		widget.SetFrameLevel = function(self, level) self.level = level end
		widget.GetFrameLevel = function(self) return self.level end
		widget.SetFlowLayoutAnchorPoint = function() end
		widget.SetFlowLayoutMaximumLineSize = function() end
		widget.SetDisplayUnit = function(self, unit) self.unit = unit end
		widget.AddAuraGroup = function(self, _, filter, options) self.filter, self.options = filter, options end
		widget.AddAuraSlot = function(self, key, filter, options)
			self.slot = { key = key, filter = filter, options = options }
			return {}
		end
		widget.SetAuraSlotCandidateFilters = function(self, key, filters) self.slot.options.candidateFilters = filters end
		widget.SetAuraGroupFilterString = function(self, key, filter) self.filter = filter end
		widget.SetAuraGroupCandidateFilters = function(self, key, filters) self.options.candidateFilters = filters end
		if (kind == "AuraContainer") then nativeContainer = widget end
		return widget
	end
})
local bossDisplay = ns.PlayerAuraContainers.CreateBossDebuffDisplay({}, "party1", bossAnchor)
check(bossDisplay.unit == "party1" and bossDisplay.point[2] == bossAnchor and bossDisplay.level > bossAnchor:GetFrameLevel(),
	"native priority icon starts on the same anchor above the scanning icon")
check(nativeContainer.filter == "HARMFUL" and nativeContainer.options.candidateFilters.isBossAura
	and nativeContainer.options.maxFrameCount == 1, "native provider selects just one harmful boss aura")
check(nativeContainer.slot == nil and not bossDisplay.hasDispelSlot, "without dispel types (Retail) there is no dispel slot")
-- Forever (Neil, 2026-12-14): the game checks the dispel type itself, in combat too.
local foreverDisplay = ns.PlayerAuraContainers.CreateBossDebuffDisplay({}, "raid4", bossAnchor, { Curse = true, Poison = true })
local slot = nativeContainer.slot
check(foreverDisplay.hasDispelSlot and slot and slot.filter == "HARMFUL"
	and slot.options.candidateFilters.includeDispelTypes.Curse and slot.options.candidateFilters.includeDispelTypes.Poison
	and not slot.options.candidateFilters.includeDispelTypes.Magic, "Forever Druid: the dispel slot takes Curse and Poison, not Magic")
local forever = nativeContainer
-- Boss debuffs only when you can remove them: by type on Forever.
foreverDisplay:SetBossDispellableOnly(true)
local bossTypes = forever.options.candidateFilters.includeDispelTypes
check(forever.filter == "HARMFUL" and forever.options.candidateFilters.isBossAura and bossTypes
	and bossTypes.Curse and not bossTypes.Magic, "Forever boss-only-if-dispellable filters the boss group by type")
-- Remove Curse unlearned/learned: the slot and the boss group follow the new set.
foreverDisplay:SetDispelTypes({ Poison = true })
check(not forever.slot.options.candidateFilters.includeDispelTypes.Curse
	and forever.slot.options.candidateFilters.includeDispelTypes.Poison, "a spellbook change refilters the slot")
check(not forever.options.candidateFilters.includeDispelTypes.Curse, "and the boss group while boss-only is on")
foreverDisplay:SetBossDispellableOnly(false)
check(forever.filter == "HARMFUL" and forever.options.candidateFilters.includeDispelTypes == nil,
	"switching boss-only off shows every boss debuff again")
-- Elsewhere the game's "player can dispel" filter decides.
bossDisplay:SetBossDispellableOnly(true)
-- nativeContainer now points at the last container created; find the Retail one through the display.
check(bossDisplay.container.filter == "HARMFUL|RAID" and bossDisplay.container.options.candidateFilters.isBossAura,
	"Retail boss-only-if-dispellable uses HARMFUL|RAID")
bossDisplay:SetBossDispellableOnly(false)
check(bossDisplay.container.filter == "HARMFUL", "and back")
local emptyDisplay = ns.PlayerAuraContainers.CreateBossDebuffDisplay({}, "raid4", bossAnchor, {})
check(emptyDisplay.hasDispelSlot and next(nativeContainer.slot.options.candidateFilters.includeDispelTypes) == nil,
	"cure spells not learned yet: the slot stays and shows nothing")
frame.NativeBossDebuff = bossDisplay
run(slice(containers, "ns.PlayerAuraContainers.UpdateGroupFrameUnit = function", "--[["), { ns = ns })
for _, display in ipairs({ frame.NativeAuras, frame.NativeDebuffs, frame.NativeBossDebuff }) do
	display.SetDisplayUnit = function(self, unit)
		local changed = self.unit ~= unit
		self.unit = unit
		return changed
	end
	display.ForceUpdate = function(self) self.refreshed = true end
end
frame.unit = "party2"
ns.PlayerAuraContainers.UpdateGroupFrameUnit(frame, "RefreshUnit")
check(frame.NativeAuras.unit == "party2" and frame.NativeDebuffs.unit == "party2", "both aura types follow roster token reuse")
check(frame.NativeBossDebuff.unit == "party2", "native boss aura follows roster token reuse")
ns.PlayerAuraContainers.UpdateGroupFrameUnit(frame, "RefreshUnit")
check(frame.NativeAuras.refreshed and frame.NativeDebuffs.refreshed, "both aura types refresh on full update")
frame.NativeAuras.refreshed, frame.NativeDebuffs.refreshed = nil, nil
ns.PlayerAuraContainers.UpdateGroupFrameUnit(frame)
check(not frame.NativeAuras.refreshed and not frame.NativeDebuffs.refreshed, "ordinary unit aura events do not force a native rebuild")

-- Toggle the actual party update path: hide the icon while retaining its glow.
local partyModule = {}
local glowUpdates = 0
local unit = { NativeAuras = {}, NativeDebuffs = {}, NativeBossDebuff = {}, Auras = { ForceUpdate = function() end }, PriorityDebuff = {} }
unit.EnableElement = function(self, key) self[key .. "Enabled"] = true end
unit.DisableElement = function(self, key) self[key .. "Enabled"] = false end
unit.PriorityDebuff.Hide = function(self) self.hidden = true end
unit.RaidTargetIndicator = { Hide = function() end }
unit.SetAlpha = function() end
unit.UpdateAllElements = function() end
for _, display in ipairs({ unit.NativeAuras, unit.NativeDebuffs, unit.NativeBossDebuff }) do
	display.SetDisplayEnabled = function(self, enabled) self.enabled = enabled end
	display.ForceUpdate = function() end
end
run(slice(party, "PartyFrameMod.UpdateUnits = function", "PartyFrameMod.Update = function"), {
	PartyFrameMod = partyModule, Units = { [unit] = true }, ApplyHealthColorMode = function() end,
	ApplyPartyAuraLayout = function() end, AuraHighlight_Update = function() glowUpdates = glowUpdates + 1 end,
	ns = { RangeFade = { Release = function() end } }
})
local driver = { frame = true, db = { profile = { showAuras = true, showPriorityDebuff = false } } }
partyModule.UpdateUnits(driver)
check(unit.PriorityDebuffEnabled == false and unit.PriorityDebuff.hidden and glowUpdates == 1, "icon off leaves independent dispel highlight update active")
check(not unit.NativeBossDebuff.enabled, "the large debuff switch also disables the native boss icon")
check(unit.NativeAuras.enabled and unit.NativeDebuffs.enabled and not unit.AurasEnabled, "both native rows replace scanning together")
driver.db.profile.showAuras = false
driver.db.profile.showPriorityDebuff = true
partyModule.UpdateUnits(driver)
check(not unit.NativeAuras.enabled and not unit.NativeDebuffs.enabled and unit.PriorityDebuffEnabled, "rows hide together while portrait icon can remain enabled")
check(unit.NativeBossDebuff.enabled, "the native boss icon remains enabled when the rows are off")

local diagnostics = read("AzeriteUI5_JuNNeZ_Edition_Debug/Debugging.lua")
local printed, logged = {}, {}
local hidden = { unit = "raid3", Health = {}, IsVisible = function() return false end }
local visible = { unit = "raid3", style = "Raid25", Health = {}, IsVisible = function() return true end }
local aura = { GetParent = function() return visible end }
local dumpHealPrediction = run(slice(diagnostics, "local function DumpHealPredictionDiagnostics", "-- /azdebug possess:")
	.. "\nreturn DumpHealPredictionDiagnostics", {
		ns = { oUF = { objects = { hidden, visible } }, API = { DescribeHealthPrediction = function(frame)
			assert(frame == visible)
			return { { "element", "false" } }
		end } },
		ChatPrint = function(...) printed[#printed + 1] = { ... } end,
		SafePrintToDebugLog = function(...) logged[#logged + 1] = { ... } end,
		IsSecretValue = function() return false end,
		SecretSafeText = tostring,
		GetMouseFoci = function() return { {}, aura } end,
		ProbeMethod = function(object, method) if (object[method]) then return object[method](object) end end
	})
dumpHealPrediction("raid3")
check(#printed == 2 and #logged == 2 and printed[1][2] == "Raid25" and printed[2][2] == "false",
	"explicit unit prints to chat and the debug log, even when the element is missing")
dumpHealPrediction("")
check(printed[3][2] == "Raid25", "hover can follow an aura up to its frame behind another mouse focus")
dumpHealPrediction("raid4")
check(printed[5][2]:find("raid4", 1, true), "missing unit prints a diagnostic in chat")

local combat = false
local actions = {}
local noop = function() end
local barsNS = { ActionBarProcHighlight = { UpdatePreview = noop, Apply = noop },
	ActionBarAssistedHighlight = { UpdatePreview = noop, Apply = noop }, ActionButton = { UpdateMouseoverCast = noop },
	GetModule = noop, Copy = function(_, original) local copy = {} for k, v in pairs(original) do copy[k] = v end return copy end }
local barsSource = read("Components/ActionBars/Elements/ActionBars.lua")
run(slice(barsSource, "ActionBarMod.UpdateSettings = function", "ActionBarMod.OnCVarUpdate = function"),
	{ ns = barsNS, ActionBarMod = actions, InCombatLockdown = function() return combat end })
local sharedHide = { macro = true, hotkey = false }
local module = { db = { profile = { hideElements = sharedHide } }, bars = {} }
for _, key in ipairs({ "UpdateEnabled", "UpdateBars", "UpdateBarButtonCounts", "UpdateBindings", "UpdatePositionAndScales", "UpdateAnchors", "UnregisterEvent" }) do module[key] = noop end
module.RegisterEvent = function(self, event) self.queued = event end
for i = 1, 2 do
	module.bars[i] = { config = {}, buttons = { { config = {}, UpdateConfig = function(self, value) self.applied = value end } } }
end
module.bars[1].config.showRangeIndicator = false
module.bars[1].config.showButtonCount = false
actions.UpdateSettings(module)
local one, two = module.bars[1].buttons[1].config, module.bars[2].buttons[1].config
check(one.outOfRangeColoring == "none" and two.outOfRangeColoring == "button", "range toggle affects only its own bar")
check(one.hideElements.count == true and two.hideElements.count == false, "count toggle affects only its own bar")
check(sharedHide.count == nil and one.hideElements ~= two.hideElements, "global count settings remain unmodified")
check(one.hideElements.macro and not one.hideElements.hotkey, "unrelated text preferences preserved")
module.bars[1].config.showRangeIndicator = true
module.bars[1].config.showButtonCount = true
actions.UpdateSettings(module)
check(one.outOfRangeColoring == "button" and not one.hideElements.count, "toggles restore range and count")
combat = true
module.bars[1].config.showRangeIndicator = false
actions.UpdateSettings(module)
check(module.queued == "PLAYER_REGEN_ENABLED" and one.outOfRangeColoring == "button", "combat changes defer before touching button configuration")
combat = false
actions.UpdateSettings(module, "PLAYER_REGEN_ENABLED")
check(one.outOfRangeColoring == "none", "deferred preference applies after combat")
print(("Neil frame options: %d checks, 0 failures"):format(checks))

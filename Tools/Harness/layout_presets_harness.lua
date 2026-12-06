-- Offline geometry and combat-queue checks through the preset and /az entry points.
local checks = 0
local function equal(actual, expected, label)
	checks = checks + 1
	assert(actual == expected, label .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
end

local function near(actual, expected, label)
	equal(math.abs(actual - expected) < .000001, true, label)
end

local combat, spec, width, height, profile, legacy = false, 1, 1920, 1080, "Default", false
local specs = { { 65, "Holy" }, { 66, "Protection" }, { 70, "Retribution" } }
function InCombatLockdown() return combat end
function GetPhysicalScreenSize() return width, height end
C_SpecializationInfo = {
	GetSpecialization = function() return spec end,
	GetSpecializationInfo = function(index) return unpack(specs[index] or {}) end,
	GetNumSpecializations = function() return #specs end
}
UIParent = { GetEffectiveScale = function() return .8 end }
local queue = {}
C_Timer = { After = function(_, callback) queue[#queue + 1] = callback end }
local function flush()
	local pending = queue
	queue = {}
	for _, callback in ipairs(pending) do callback() end
end

local modules, configPage = {}, nil
local ns = {
	API = { IsEventAvailable = function() return true end, GetBaseEffectiveScale = function() return (768/1080)/.8 end },
	db = { char = {}, GetCurrentProfile = function() return profile end, RegisterCallback = function() end },
	LegacyHUD = { IsActive = function() return legacy end },
	RegisterCallback = function() end
}
function ns:GetModule(name) return modules[name] end
function ns:Merge(destination, source)
	for key, value in pairs(source) do if (destination[key] == nil) then destination[key] = value end end
	return destination
end
function ns:NewModule(name)
	local module = { events = {}, RegisterEvent = function(self, event, method) self.events[event] = method end }
	modules[name] = module
	return module
end

modules.Options = { AddGroup = function(_, name, generate) equal(name, "Layout Presets", "options page key"); configPage = generate() end }
function LibStub()
	return { GetLocale = function() return setmetatable({}, { __index = function(_, key) return key end }) end }
end

local layoutFile = assert(loadfile("Core/LayoutPresets.lua"))
layoutFile("AzeriteUI", ns)
local layout = ns.LayoutPresets
assert(loadfile("Options/OptionsPages/LayoutPresets.lua"))("AzeriteUI", ns)

local standard = { "BOTTOMLEFT", 46, 100, scale = .8 }
local frame = { GetSize = function() return 500, 140 end }
function frame:GetRoundLayoutToNearestPixel() return self.rounded or false end
function frame:SetRoundLayoutToNearestPixel(enabled)
	equal(combat, false, "protected pixel rounding stays untouched in combat")
	self.rounded = enabled
end
local displayed, updates = nil, 0
modules.PlayerFrame = {
	IsEnabled = function() return true end,
	UpdateAnchor = function()
		equal(combat, false, "protected anchor stays untouched in combat")
		displayed = layout:GetPosition("PlayerFrame", standard, frame)
		updates = updates + 1
	end
}

layout:OnEnable()
flush()
equal(layout.events.PLAYER_SPECIALIZATION_CHANGED, "OnEvent", "spec changes registered")
equal(layout:GetPosition("PlayerFrame", standard, frame), standard, "fresh Standard uses the actual saved config")
equal(configPage.args.auto.get(), false, "automatic switching defaults off")
equal(configPage.args.spec65.name, "Holy", "specifier uses the specialization name")
equal(configPage.args.spec66.get(), "standard", "an unassigned spec is Standard")

configPage.args.preset.set(nil, "tank")
equal(layout.active, "tank", "manual Tank")
equal(displayed[1], "TOPLEFT", "Tank uses measured top-left anchor")
near(displayed[2], 426 * 768 / (1080 * .8), "converts the snapped offset to UIParent units")
equal(layout:GetPosition("PlayerFrameAlternate", standard, frame)[2], displayed[2], "alternate player uses the role slot")
equal(standard[1], "BOTTOMLEFT", "standard anchor survives Tank")
equal(standard[2], 46, "standard offset survives Tank")
local standardSize = { "BOTTOMLEFT", 46, 100, scale = .8 }
layout:RescaleStandard("PlayerFrame", standardSize, .75)
near(standardSize[2], 34.5, "Standard inherits UI scale change while a preset is active")
near(standardSize.scale, .6, "Standard retains the rescaled frame scale")
layout:UpdatePixelSnapping(frame, true)
equal(frame.rounded, true, "preset enables native pixel rounding for an owned frame")
combat = true
layout:UpdatePixelSnapping(frame, false)
equal(frame.rounded, true, "pixel rounding is not altered in combat")
combat = false
layout:UpdatePixelSnapping(frame, false)
equal(frame.rounded, false, "return to Standard restores the old rounding policy")
equal(layout:GetHeaderProfile("PartyFrames", { point = "LEFT" }).point, "TOP", "Tank frames form a column")
equal(layout:GetBarLayout("ActionBars.bar1", { layout = "zigzag" }).layout, "grid", "Tank bar is a row")

local enemy = { enabled = false, maxRows = 8, growUp = true }
local settings = layout:GetSettings("EnemyCasts", enemy)
equal(settings.enabled, true, "Tank recommends Enemy Casts")
equal(settings.maxRows, 3, "Tank recommends three casts")
equal(settings.growUp, false, "false reco survives fallback")
equal(layout:SaveSetting("EnemyCasts", "enabled", false), true, "changes to preset recommendations are isolated")
equal(layout:GetSettings("EnemyCasts", enemy).enabled, false, "explicit false supersedes the recommendation")
configPage.args.useSettings.set(nil, false)
equal(layout:GetSettings("EnemyCasts", enemy), enemy, "recommendations can be turned off")
configPage.args.useSettings.set(nil, true)
equal(layout:GetSettings("EnemyCasts", enemy).maxRows, 3, "recommendations can be restored")
equal(enemy.maxRows, 8, "the Standard spell list was never changed")

equal(layout:SavePosition("PlayerFrame", standard, frame, "BOTTOM", 50, 90, .7), true, "custom Tank position saved")
equal(layout:GetPosition("PlayerFrame", standard, frame)[1], "BOTTOM", "custom Tank anchor read back")
local customLinks = layout:GetLinks(true)
customLinks.PlayerFrame = { target = "TargetFrame" }
profile = "Other"
equal(layout:GetPosition("PlayerFrame", standard, frame)[1], "TOPLEFT", "another profile gets built-in preset positions")
profile = "Default"
equal(layout:GetPosition("PlayerFrame", standard, frame)[1], "BOTTOM", "returning to profile restores the preset edit")
configPage.args.preset.set(nil, "standard")
equal(displayed, standard, "Standard restores same saved config by identity")
equal(layout:SavePosition("PlayerFrame", standard, frame, "TOP", 1, 1), false, "Standard continues to use its original writer")
equal(layout:GetLinks(true), nil, "Standard uses its existing anchor links")
equal(layout:GetBarLayout("ActionBars.bar1", { layout = "zigzag" }).layout, "zigzag", "Standard retains the existing bar shape")

configPage.args.spec65.set(nil, "healer")
configPage.args.spec66.set(nil, "tank")
configPage.args.auto.set(nil, true)
equal(layout.active, "healer", "Holy uses healer on opt-in")
equal(layout:GetHeaderProfile("RaidFrame40", {}).maxColumns, 8, "Healer raid reserves eight subgroup columns")

local before = updates
combat = true
spec = 2
layout:OnEvent("PLAYER_SPECIALIZATION_CHANGED", "party1")
equal(#queue, 0, "other players do not switch the layout")
layout:OnEvent("PLAYER_SPECIALIZATION_CHANGED", "player")
flush()
equal(updates, before, "changing to Protection queues in combat")
equal(layout.active, "healer", "active role does not change until combat ends")
combat = false
layout:OnEvent("PLAYER_REGEN_ENABLED")
flush()
equal(layout.active, "tank", "queued layout applies once safe")
equal(updates, before + 1, "one protected layout refresh after combat")

configPage.args.preset.set(nil, "arena")
equal(layout.active, "arena", "manual choice overrides current spec")
equal(layout:GetHeaderProfile("RaidFrame5", { showPlayerInRaid = true }).showPlayerInRaid, false,
	"Arena's second copy of the player is omitted")
layout:OnEvent("PLAYER_SPECIALIZATION_CHANGED", "player")
flush()
equal(layout.active, "arena", "duplicate same-spec event retains manual selection")
spec = nil
layout:OnEvent("PLAYER_SPECIALIZATION_CHANGED", "player")
flush()
equal(layout.active, "arena", "temporarily unresolved spec retains the shown layout")
spec = 2
layout:OnEvent("PLAYER_SPECIALIZATION_CHANGED", "player")
spec = 3 -- the event arrived before GetSpecialization started returning the new spec
flush()
equal(layout.active, "standard", "next unassigned DPS spec restores Standard")
equal(displayed, standard, "return to DPS restores the original saved positions")
equal(layout:GetCharacter().overrideSpec, nil, "the queued refresh expires the old manual selection")
spec = 2
layout:OnEvent("PLAYER_SPECIALIZATION_CHANGED", "player")
flush()
equal(layout.active, "tank", "returning to Protection does not resurrect the old Arena override")
configPage.args.preset.set(nil, "arena")

local sharedHealer = { "PlayerFrame", "TargetFrame", "Minimap", "PlayerCastBarFrame", "PlayerClassPowerFrame", "ActionBars.bar1" }
local checksByMode = {
	{ "tank", { "PlayerFrame", "TargetFrame", "ToTFrame", "PartyFrames", "EnemyCasts", "Minimap", "PlayerCastBarFrame", "PlayerClassPowerFrame", "ActionBars.bar1" } },
	{ "healer", sharedHealer, "PartyFrames" }, { "healer", sharedHealer, "RaidFrame5" },
	{ "healer", sharedHealer, "RaidFrame25" }, { "healer", sharedHealer, "RaidFrame40" },
	{ "arena", { "PlayerFrame", "TargetFrame", "RaidFrame5", "ArenaFrames", "FocusFrame", "PlayerCastBarFrame", "PlayerClassPowerFrame", "ActionBars.bar1" } },
	{ "explorer", { "PlayerFrame", "TargetFrame", "Minimap", "PlayerCastBarFrame", "PlayerClassPowerFrame", "ActionBars.bar1" } }
}
local function checkSlots(mode, keys, group, screenW, screenH)
	local rects = {}
	local names = { unpack(keys) }
	if (group) then names[#names + 1] = group end
	for _, key in ipairs(names) do
		local x, y, w, h = layout:GetPixelSlot(mode, key, screenW, screenH)
		equal(x >= 0 and y >= 0 and x + w <= screenW and y + h <= screenH, true, mode .. ": " .. key .. " fits")
		for _, rect in ipairs(rects) do
			local disjoint = x + w <= rect[1] or rect[1] + rect[3] <= x or y + h <= rect[2] or rect[2] + rect[4] <= y
			equal(disjoint, true, mode .. ": " .. key .. " clears " .. rect[5])
		end
		rects[#rects + 1] = { x, y, w, h, key }
	end
end

for index, size in ipairs({ {1920,1080}, {2560,1440}, {3840,2160} }) do
	width, height = unpack(size)
	local factor = height / 1080
	local x, y, w, h = layout:GetPixelSlot("tank", "EnemyCasts", width, height)
	equal(x, ({1392,1856,2784})[index], "cast list physical X")
	equal(y, 513 * factor, "cast list physical top")
	equal(w, 384 * factor, "cast list physical width")
	equal(h, 258 * factor, "cast list physical height")
	local rx, ry, rw, rh = layout:GetPixelSlot("healer", "RaidFrame40", width, height)
	equal(rx * 2 + rw, width, "40-player grid centered")
	equal(ry + rh <= height, true, "40-player grid fits")
	local ax, ay, aw = layout:GetPixelSlot("arena", "RaidFrame5", width, height)
	local bx, by = layout:GetPixelSlot("arena", "ArenaFrames", width, height)
	equal(ax + aw + bx, width, "arena columns are mirrored")
	equal(ay, by, "arena columns share a top edge")
	local nativeTeamFrame = { GetSize = function() return 210, 478 end }
	local ally = layout:GetPosition("RaidFrame5", standard, nativeTeamFrame)
	local enemyTeam = layout:GetPosition("ArenaFrames", standard, nativeTeamFrame)
	local unitsPerPixel = 768 / (.8 * height)
	local fittedWidth = math.floor(210 * ally.scale / unitsPerPixel + .5)
	near((ally[2] + enemyTeam[2]) / unitsPerPixel + fittedWidth, width,
		"fitted arena movers are mirrored even with spare pixels in their slots")
	for _, mode in ipairs(checksByMode) do checkSlots(mode[1], mode[2], mode[3], width, height) end
end

configPage.args.preset.set(nil, "tank")
equal(layout:GetLinks(false), customLinks, "preset links are kept separately")
configPage.args.reset.func()
equal(layout:GetPosition("PlayerFrame", standard, frame)[1], "TOPLEFT", "reset clears custom Tank edits")
equal(standard[3], 100, "preset reset leaves Standard intact")
legacy = true
layout:Apply(true)
equal(layout.active, "standard", "Legacy HUD keeps its own layout")

-- Exercise the real movable module entry points, not just the preset tables.
legacy = false
local frameMethods = {
	GetSize = function() return 190, 75 end,
	ClearAllPoints = function() equal(combat, false, "owned frame cleared outside combat") end,
	SetPoint = function(self, point) self.point = point end,
	SetScale = function(self, scale) self.scale = scale end
}
function CreateFrame() return setmetatable({}, { __index = frameMethods }) end
ns.ModulePrototype = {}
assert(loadfile("Core/MovableFrameModulePrototype.lua"))("AzeriteUI", ns)
local focusSaved = { "BOTTOMLEFT", 120, 35, scale = .8, lockAnchorPoint = true }
local anchor = {
	SetSize = function() end,
	ApplyPresetPosition = function(self, config) self.preset, self.position = config.preset, config[1] end,
	IsUsingPresetPosition = function(self) return self.preset end
}
local focus = setmetatable({
	GetName = function() return "FocusFrame" end,
	IsEnabled = function() return true end,
	frame = CreateFrame(), anchor = anchor, db = { profile = { savedPosition = focusSaved } }
}, { __index = ns.MovableModulePrototype })
modules.FocusFrame = focus
layout:Select("arena")
equal(focus.frame.point, "TOPLEFT", "the real movable prototype puts Focus in its Arena slot")
equal(anchor.preset, true, "the mover preview uses the same slot")
focus:OnAnchorEvent("MFM_PositionUpdated", anchor, "BOTTOM", 120, 160)
equal(focus.frame.point, "BOTTOM", "editing a preset through the real mover updates the frame")
equal(focusSaved[1], "BOTTOMLEFT", "editing a preset never rewrites Standard's saved anchor point")
equal(layout:ResetMover("FocusFrame"), true, "shift-reset can restore the built-in preset anchor")
equal(focus.frame.point, "TOPLEFT", "per-mover reset restores Arena's authored position")
layout:Select("standard")
equal(focus.frame.point, "BOTTOMLEFT", "the real mover restores Standard's anchor")
equal(focusSaved.lockAnchorPoint, true, "the Standard anchor's lock point survives switching")
equal(anchor.preset, nil, "the mover preview no longer uses the preset position")

print(string.format("layout presets: %d checks, 0 failures", checks))

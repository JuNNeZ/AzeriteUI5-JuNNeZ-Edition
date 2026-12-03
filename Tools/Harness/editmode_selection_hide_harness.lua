-- Run with Tools/Run-Elune.ps1 -Script Tools/Harness/editmode_selection_hide_harness.lua.
-- Models ns.HideEditModeSelection (Components/ActionBars/Compatibility/HideBlizzard.lua):
-- a post-hook on a system's Selection:Show that hides it. Checks that Blizzard's secure
-- Edit Mode path stays secure, the overlay ends up hidden, and the registry is untouched.
-- Not a WoW client: frames are plain tables, so live /reload + Edit Mode remains owed.
local function MakeSelection()
	local s = { shown = false }
	function s:Show() self.shown = true end
	function s:Hide() self.shown = false end
	function s:IsShown() return self.shown end
	return s
end
local bar = { Selection = MakeSelection() }
local registry = { bar }
local registrySize = #registry

-- Blizzard (secure): ShowHighlighted -> Selection:Show, driven over the registry.
local function HighlightSystem(frame) frame.Selection:Show() end
local function EnterEditMode()
	for _, f in ipairs(registry) do HighlightSystem(f) end
end

-- Addon (tainted): install the hook, as HideBlizzard.lua does.
local hooked, hiding = false, false
local function HideEditModeSelection(frame)
	local selection = frame.Selection
	if hooked then return end
	hooked = true
	hooksecurefunc(selection, "Show", function(self)
		if hiding then return end
		hiding = true
		self:Hide()
		hiding = false
	end)
	if selection:IsShown() then selection:Hide() end
end

assert(issecure())
EnterEditMode()
assert(bar.Selection:IsShown(), "control: without the hook the overlay shows")
bar.Selection:Hide()

securecall(function()
	debug.setstacktaint("AzeriteUI5_JuNNeZ_Edition")
	HideEditModeSelection(bar)
end)

EnterEditMode()
assert(issecure(), "post-hook must not taint Blizzard's calling path")
assert(not bar.Selection:IsShown(), "overlay must be hidden after Edit Mode enters")
assert(#registry == registrySize and registry[1] == bar, "registry must be untouched")
local ok = issecurevariable(registry, 1)
assert(ok, "registry entries must stay secure")
EnterEditMode()
assert(issecure() and not bar.Selection:IsShown(), "stable across repeated entries")
print("Elune: Selection:Show post-hook hides overlay, caller stays secure, registry untouched")

-- Negative control: mutating the registry from addon code taints it (why we do not).
securecall(function()
	debug.setstacktaint("AzeriteUI5_JuNNeZ_Edition")
	registry.entry = bar
end)
assert(not issecurevariable(registry, "entry"), "control: addon registry write must taint")
print("Elune: control confirms registry mutation taints (approach rejected)")

-- Exercise the addon policy with both modules enabled. The extra ability skin
-- uses Blizzard's frame, while a replaced frame still needs its selection hidden.
local ns = {
	API = { IsAddOnEnabled = function() return false end },
	NewModule = function() return {} end,
	GetModule = function(_, name)
		if (name == "ExtraActionButtons" or name == "EncounterBar") then
			return { IsEnabled = function() return true end }
		end
	end
}
ExtraAbilityContainer = { Selection = MakeSelection() }
EncounterBar = { Selection = MakeSelection() }
assert(loadfile("Components/ActionBars/Compatibility/HideBlizzard.lua"))("AzeriteUI", ns)

local function CheckSelectionPolicy()
	HighlightSystem(ExtraAbilityContainer)
	HighlightSystem(EncounterBar)
	assert(ExtraAbilityContainer.Selection:IsShown(), "Extra Abilities must keep its native mover")
	assert(not EncounterBar.Selection:IsShown(), "the replaced Encounter Bar overlay must stay hidden")
end

ns.HideReplacedEditModeSelections()
CheckSelectionPolicy()
ns.HideReplacedEditModeSelections()
CheckSelectionPolicy()
print("Elune: Extra Abilities keeps its native mover while the Encounter Bar overlay stays hidden")

local resourceDisplay = { Selection = MakeSelection(), alpha = 1 }
function resourceDisplay:GetAlpha() return self.alpha end
function resourceDisplay:SetAlpha(alpha) self.alpha = alpha end
PersonalResourceDisplayFrame = resourceDisplay
local resourceCheckBox = MakeSelection()
local raidCheckBox = MakeSelection()
local accountSettings = {
	SettingsContainer = {
		PersonalResourceDisplay = resourceCheckBox,
		RaidFrames = raidCheckBox
	}
}
function accountSettings:LayoutSettings()
	resourceCheckBox:Show()
	raidCheckBox:Show()
end
EditModeManagerFrame = { AccountSettings = accountSettings }
function EditModeManagerFrame:EnterEditMode()
	HighlightSystem(resourceDisplay)
	resourceDisplay:SetAlpha(1)
end
function EditModeManagerFrame:ExitEditMode()
	resourceDisplay.Selection:Hide()
end

ns.HideReplacedEditModeSelections()
ns.HideReplacedEditModeCheckboxes()
ns.HideReplacedEditModePreviews()
for _ = 1, 2 do
	EditModeManagerFrame:EnterEditMode()
	accountSettings:LayoutSettings()
	assert(resourceCheckBox:IsShown(), "Personal Resource Display must keep its Edit Mode checkbox")
	assert(resourceDisplay.Selection:IsShown(), "Personal Resource Display must keep its native mover")
	assert(resourceDisplay:GetAlpha() == 1, "Personal Resource Display preview must stay visible")
	assert(not raidCheckBox:IsShown(), "replaced Raid Frames checkbox must stay hidden")
	EditModeManagerFrame:ExitEditMode()
end
print("Elune: Personal Resource Display keeps its native checkbox, mover and preview")

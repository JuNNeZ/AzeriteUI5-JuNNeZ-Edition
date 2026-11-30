-- Offline lifecycle/mask checks against Party.lua callbacks. No rendering or client emulation.
local root = arg[1] or "."
local f = assert(io.open(root .. "/Components/UnitFrames/Units/Party.lua", "rb"))
local source = f:read("*a")
f:close()
local checks = 0
local function check(value, label)
	checks = checks + 1
	assert(value, label)
end
local function slice(first, last)
	local start = assert(source:find(first, 1, true))
	return source:sub(start, assert(source:find(last, start, true)) - 1)
end
local function region()
	local r = {}
	function r:SetDrawLayer() end
	function r:SetPoint(...) self.point = { ... } end
	function r:SetSize(w, h) self.w, self.h = w, h end
	function r:SetAllPoints(target) self.target = target end
	function r:SetTexCoord(...) self.coords = { ... } end
	function r:SetTexture(path) self.texture = path end
	function r:AddMaskTexture(mask) self.mask = mask end
	function r:Show() self.shown = true end
	function r:Hide() self.shown = false end
	return r
end
local queued, combat = {}, false
local player, other, hidden = { unit = "player" }, { unit = "party1", visible = true }, { unit = "party2" }
for _, frame in ipairs({ player, other, hidden }) do
	function frame:IsVisible() return self.visible end
	frame.Castbar = { calls = 0, ForceUpdate = function(self) self.calls = self.calls + 1 end }
end
local module = { UpdateHeader = function() end, UpdateUnits = function() end }
local env = setmetatable({
	Units = { [player] = true, [other] = true, [hidden] = true }, PartyFrameMod = module,
	next = next, C_Timer = { After = function(_, fn) queued[#queued + 1] = fn end },
	InCombatLockdown = function() return combat end,
	UnitGUID = function(unit) return unit end,
	ns = { SpecIcons = { HideOnPortrait = function() end } },
	API = { RefreshPortraitModelAlpha = function() end },
	GetMedia = function(key) return key end,
	SetPortraitTexture = function(texture, unit, disableMasking)
		texture.unit, texture.disableMasking = unit, disableMasking
	end,
}, { __index = _G })
local chunk = assert(loadstring(slice("local RefreshPartyCastOverlays = function", "PartyFrameMod.UpdateAnchorAndMouseForLock = function")
	.. "\nreturn RefreshPartyCastOverlays"))
setfenv(chunk, env)
local refresh = chunk()
module:OnEvent("PLAYER_ENTERING_WORLD")
check(player.Castbar.calls == 1 and other.Castbar.calls == 1 and hidden.Castbar.calls == 0,
	"own and visible party overlays refresh on entry")
queued[1]()
check(player.Castbar.calls == 2 and other.Castbar.calls == 2, "both overlays refresh after the snapshot settles")
combat = true
module:OnEvent("PLAYER_ENTERING_WORLD")
check(module.needHeaderUpdate and player.Castbar.calls == 3, "combat defers layout but not overlay repair")
queued[#queued]()
check(player.Castbar.calls == 4 and other.Castbar.calls == 4, "delayed repair also runs in combat")
player.unit = "party2"
refresh()
check(player.Castbar.calls == 4, "a reused button with a hidden member is skipped")
player.visible = true
refresh()
check(player.Castbar.calls == 5, "a visible reused button is reconciled for its new unit")

chunk = assert(loadstring(slice("local RefreshPartyNativeAuras = function", "-- Update the border color of priority debuffs.")
	.. "\nreturn Portrait_PostUpdate, RefreshPartyNativeAuras"))
setfenv(chunk, env)
local update, refreshAuras = chunk()
local config
assert(loadfile(root .. "/Layouts/Data/PartyUnitFrames.lua"))("AzeriteUI", {
	API = { GetFont = function() end, GetMedia = env.GetMedia },
	Colors = { ui = {}, offwhite = {} },
	RegisterConfig = function(_, layout) config = layout end
})
local portrait = { created = 0, fallbackSize = config.PortraitFallbackSize, fallbackOffsetY = config.PortraitFallbackOffsetY }
local function display()
	return { displayEnabled = true, refreshes = 0, ForceUpdate = function(self) self.refreshes = self.refreshes + 1 end }
end
local buffs, debuffs = display(), display()
portrait.__owner = { NativeAuras = buffs, NativeDebuffs = debuffs }
function portrait:ClearModel() end
function portrait:CreateTexture() self.created = self.created + 1; return region() end
function portrait:CreateMaskTexture() return region() end
function portrait:SetCamDistanceScale() end
function portrait:SetPortraitZoom() end
function portrait:SetPosition() end
function portrait:SetRotation() end
function portrait:SetUnit() end
update(portrait, "party1")
check(portrait.fallback2DTexture.mask == portrait.fallback2DMask, "fallback uses actual mask attachment")
check(portrait.fallback2DMask.texture == "actionbutton-mask-circular", "fallback mask is circular")
check(portrait.fallback2DMask.target == portrait.fallback2DTexture, "mask follows independent static portrait bounds")
check(portrait.fallback2DTexture.w == 100 and portrait.fallback2DTexture.h == 100
	and portrait.fallback2DTexture.point[3] == -2, "static portrait fills the ring from the lowered center")
check(portrait.fallback2DTexture.disableMasking == true and not portrait.fallback2DTexture.coords,
	"static portrait uses the full source and AzeriteUI mask")
update(portrait, "party2")
check(portrait.created == 1 and portrait.fallback2DTexture.unit == "party2", "reused fallback retains mask and updates unit")
check(buffs.refreshes == 0 and debuffs.refreshes == 0, "no full aura refresh while the portrait stays unavailable")
portrait.state = true
update(portrait, "party2")
check(buffs.refreshes == 1 and debuffs.refreshes == 1, "returning visibility rebuilds both native rows in combat")
update(portrait, "party2")
check(buffs.refreshes == 1 and debuffs.refreshes == 1, "normal portrait updates do not rebuild the aura rows")
debuffs.displayEnabled = false
refreshAuras(portrait.__owner, "UNIT_IN_RANGE_UPDATE", "party2", {})
check(buffs.refreshes == 2 and debuffs.refreshes == 1, "range events refresh enabled native rows without using the payload")
print(("Party visuals: %d checks, 0 failures"):format(checks))

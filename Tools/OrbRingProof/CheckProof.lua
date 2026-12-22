-- Run from the repository root through Tools/Run-Elune.ps1.
local libraryPath = arg[1] or "Libs/LibOrb-1.0/LibOrb-1.0.lua"
local path = "Tools/OrbRingProof/AzeriteOrbRingProof/OrbRing.lua"
local objects = {}
local methods = {}
local mt = { __index = methods }

local function NewObject()
	local object = setmetatable({ scripts = {} }, mt)
	objects[#objects + 1] = object
	return object
end

function methods:SetScript(event, handler) self.scripts[event] = handler end
function methods:SetTexture(asset) self.asset = asset end
function methods:GetScript(event) return self.scripts[event] end
function methods:SetSize(w, h)
	self.width, self.height = w, h
	if self.scripts.OnSizeChanged then self.scripts.OnSizeChanged(self, w, h) end
end
function methods:GetFrameLevel() return self.level or 1 end
function methods:SetFrameLevel(level) self.level = level end
function methods:SetMinMaxValues(min, max) self.min, self.max = min, max end
function methods:SetValue(value, interpolation) self.value, self.interpolation = value, interpolation end
function methods:SetStatusBarTexture(path)
	self.texture = NewObject()
	self.texture:SetTexture(path)
end
function methods:GetStatusBarTexture() return self.texture end
function methods:SetRadialProgressBarPercent(value) self.radial = value end
function methods:SetRadialProgressBarStartOffset(value) self.startOffset = value end
function methods:SetRadialProgressBarEndOffset(value) self.endOffset = value end
function methods:SetRadialProgressBarReverse(value) self.reverse = value end
function methods:Show() self.shown = true end
function methods:Hide() self.shown = false end
function methods:IsShown() return self.shown end
for _, method in ipairs({
	"SetPoint", "SetFrameStrata", "SetVertexColor", "RegisterEvent", "RegisterUnitEvent",
	"SetAllPoints", "ClearAllPoints", "SetHeight", "SetWidth", "SetOrientation", "SetReverseFill",
	"SetClipsChildren", "SetHitRectInsets", "SetDrawLayer", "SetAlpha", "SetBlendMode", "SetTexCoord",
	"SetFromAlpha", "SetToAlpha", "SetOrder", "SetDuration", "SetDegrees", "SetLooping", "Play",
}) do
	methods[method] = function() end
end
methods.CreateTexture = NewObject
methods.CreateAnimationGroup = NewObject
methods.CreateAnimation = NewObject

CreateFrame = NewObject
UIParent, SlashCmdList = {}, {}
Enum = { PowerType = { Mana = 0, Energy = 3 }, StatusBarInterpolation = { Immediate = 0 } }
CurveConstants = { ZeroToOne = {} }

-- Opaque proxies check forwarding and arithmetic. They do not model WoW's renderer or taint.
local tokenMarker = {}
local function Opaque()
	local function Reject() error("attempted to operate on an opaque value", 2) end
	return setmetatable({}, { marker = tokenMarker, __add = Reject, __sub = Reject,
		__mul = Reject, __div = Reject, __lt = Reject, __le = Reject, __concat = Reject, __tostring = Reject })
end
function issecretvalue(value)
	return type(value) == "table" and getmetatable(value) and getmetatable(value).marker == tokenMarker
end

local health, healthMax, mana, energy = Opaque(), Opaque(), Opaque(), Opaque()
local manaMax = 100
local active = Enum.PowerType.Energy
function UnitHealth(unit, predicted) assert(unit == "player" and predicted == false); return health end
function UnitHealthMax(unit) assert(unit == "player"); return healthMax end
function UnitPowerType(unit) assert(unit == "player"); return active end
function UnitPowerPercent(unit, powerType, unmodified, curve)
	assert(unit == "player" and unmodified == false and curve == CurveConstants.ZeroToOne)
	assert(powerType == Enum.PowerType.Mana or powerType == Enum.PowerType.Energy)
	return powerType == Enum.PowerType.Mana and mana or energy
end
function UnitPowerMax(unit, powerType)
	assert(unit == "player")
	assert(powerType == Enum.PowerType.Mana or powerType == Enum.PowerType.Energy)
	return powerType == Enum.PowerType.Mana and manaMax or 100
end

dofile("Libs/LibStub/LibStub.lua")
dofile(libraryPath)
dofile(path)
local slash = assert(SlashCmdList.AZERITEORBRINGPROOF)
local rings, frame = {}, nil
for _, object in ipairs(objects) do
	if object.asset and object.asset:match("Ring%.tga$") then
		rings[#rings + 1] = object
	end
	if object.scripts.OnEvent then frame = object end
end
assert(frame and #rings == 4 and not frame:IsShown())
local manaTrack, extraTrack, manaFill, extraFill = unpack(rings)
local _, data = next(LibStub("LibOrb-1.0").orbs)
local healthBar = assert(data.nativeStatusBar)
for _, ring in ipairs(rings) do
	assert(ring.startOffset == (ring.reverse and .9875 or .0125) and ring.endOffset == .525)
end
assert(manaTrack.radial == 1 and extraTrack.radial == 1)
assert(manaTrack.reverse == false and manaFill.reverse == false)
assert(extraTrack.reverse == true and extraFill.reverse == true)

slash("")
assert(frame:IsShown())
assert(rawequal(healthBar.value, health) and rawequal(healthBar.max, healthMax))
assert(healthBar.interpolation == Enum.StatusBarInterpolation.Immediate)
assert(rawequal(manaFill.radial, mana) and rawequal(extraFill.radial, energy))
local function Fire(event) frame.scripts.OnEvent(frame, event) end
for _, percent in ipairs({0, .25, .5, .75, 1}) do
	local oldMana, oldEnergy = manaFill.radial, extraFill.radial
	health = percent * 100
	Fire("UNIT_HEALTH")
	assert(healthBar.value == health and rawequal(manaFill.radial, oldMana)
		and rawequal(extraFill.radial, oldEnergy))
	mana, energy = percent, 1 - percent
	Fire("UNIT_POWER_UPDATE")
	assert(manaFill.radial == mana and extraFill.radial == energy and healthBar.value == health)
end

health, mana, energy, manaMax = Opaque(), Opaque(), Opaque(), Opaque()
Fire("UNIT_MAXHEALTH")
Fire("UNIT_DISPLAYPOWER")
assert(rawequal(healthBar.value, health))
assert(rawequal(manaFill.radial, mana) and rawequal(extraFill.radial, energy))
manaMax = 0
Fire("UNIT_MAXPOWER")
assert(manaFill.radial == 0 and rawequal(extraFill.radial, energy))
manaMax = 100
active = Enum.PowerType.Mana
Fire("UNIT_DISPLAYPOWER")
assert(rawequal(manaFill.radial, mana) and extraFill.radial == 0)
active = Opaque()
Fire("UNIT_DISPLAYPOWER")
assert(extraFill.radial == 0)
active = Enum.PowerType.Energy
Fire("UNIT_DISPLAYPOWER")
assert(rawequal(extraFill.radial, energy))

local originalPrint, status = print, nil
print = function(message) status = message end
slash("status")
print = originalPrint
assert(status and status:match("health secret=true, mana secret=true, extra secret=true$"))

slash("hide")
assert(not frame:IsShown())
health, mana, energy = Opaque(), Opaque(), Opaque()
Fire("PLAYER_ENTERING_WORLD")
assert(not rawequal(healthBar.value, health) and not rawequal(manaFill.radial, mana))
slash("")
assert(rawequal(healthBar.value, health) and rawequal(manaFill.radial, mana) and rawequal(extraFill.radial, energy))

methods.SetRadialProgressBarPercent = nil
SlashCmdList = {}
dofile(path)
assert(SlashCmdList.AZERITEORBRINGPROOF == nil)
print("PASS: native health orb, independent radial mana and energy, opaque forwarding and resource switches")

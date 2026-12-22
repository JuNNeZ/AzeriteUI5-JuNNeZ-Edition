local assets = [[Interface\AddOns\AzeriteUI5_JuNNeZ_Edition\Assets\]]
local ringAsset = [[Interface\AddOns\AzeriteOrbRingProof\Ring.tga]]
local frame = CreateFrame("Frame", nil, UIParent)
frame:SetSize(128, 128)
frame:SetPoint("CENTER", UIParent, "CENTER", 0, -145)
frame:SetFrameStrata("MEDIUM")
frame:Hide()

local function AddTexture(layer, sublevel, size, asset)
	local texture = frame:CreateTexture(nil, layer, nil, sublevel)
	texture:SetPoint("CENTER")
	texture:SetSize(size, size)
	if asset then
		texture:SetTexture(asset)
	end
	return texture
end

local manaTrack = AddTexture("BACKGROUND", 1, 128, ringAsset)
local extraTrack = AddTexture("BACKGROUND", 1, 128, ringAsset)
local manaFill = AddTexture("OVERLAY", 1, 128, ringAsset)
local extraFill = AddTexture("OVERLAY", 1, 128, ringAsset)
local zeroToOne = CurveConstants and CurveConstants.ZeroToOne
local manaType = Enum and Enum.PowerType and Enum.PowerType.Mana
local library = LibStub and LibStub("LibOrb-1.0", true)
if not (manaFill.SetRadialProgressBarPercent and manaFill.SetRadialProgressBarStartOffset
	and manaFill.SetRadialProgressBarEndOffset and manaFill.SetRadialProgressBarReverse
	and zeroToOne and manaType and UnitHealth and UnitHealthMax and UnitPowerPercent
	and UnitPowerMax and UnitPowerType and library) then
	print("Azerite Orb Ring Proof: the radial API, player resource API or LibOrb is unavailable.")
	return
end

local function SetHalfRing(texture, reverse, r, g, b)
	-- Leave a nine-degree gap at both ends of the paired tracks.
	texture:SetRadialProgressBarStartOffset(reverse and .9875 or .0125)
	texture:SetRadialProgressBarEndOffset(.525)
	texture:SetRadialProgressBarReverse(reverse)
	texture:SetVertexColor(r, g, b)
end

SetHalfRing(manaTrack, false, .10, .16, .23)
SetHalfRing(extraTrack, true, .20, .13, .25)
SetHalfRing(manaFill, false, .38, .77, 1)
SetHalfRing(extraFill, true, .78, .54, .96)
manaTrack:SetRadialProgressBarPercent(1)
extraTrack:SetRadialProgressBarPercent(1)

AddTexture("BACKGROUND", 0, 144, assets .. "orb-backdrop2.tga")
local orb = library:CreateOrb(nil, frame)
orb:SetSize(92, 92)
orb:SetPoint("CENTER")
orb:SetStatusBarTexture(assets .. "orb1.tga", assets .. "orb2.tga", assets .. "orb3.tga", assets .. "orb4.tga")
orb:SetStatusBarColor(.88, .18, .16)

local orbData = library.orbs and library.orbs[orb]
local healthBar = orbData and orbData.nativeStatusBar
if not healthBar then
	print("Azerite Orb Ring Proof: LibOrb's native StatusBar is unavailable.")
	return
end

-- Keep glass and casing above LibOrb's clipped liquid and below the outer tracks.
local glass = CreateFrame("Frame", nil, orb)
glass:SetAllPoints()
glass:SetFrameLevel(orb:GetFrameLevel() + 4)
local function AddGlass(asset, layer)
	local texture = glass:CreateTexture(nil, layer)
	texture:SetSize(144, 144)
	texture:SetPoint("CENTER")
	texture:SetTexture(assets .. asset)
end
AddGlass("orb-glass.tga", "ARTWORK")
AddGlass("orb-border.tga", "OVERLAY")

local function IsSecret(value)
	return issecretvalue and issecretvalue(value)
end

local function UpdateHealth()
	-- Send quantities straight to the native bar, avoiding the v7 Lua smoothing path.
	healthBar:SetMinMaxValues(0, UnitHealthMax("player"))
	healthBar:SetValue(UnitHealth("player", false), Enum.StatusBarInterpolation.Immediate)
end

local function PowerPercent(powerType)
	local maximum = UnitPowerMax("player", powerType)
	if not IsSecret(maximum) and maximum == 0 then
		return 0
	end
	return UnitPowerPercent("player", powerType, false, zeroToOne)
end

local function ExtraPercent()
	local activeType = UnitPowerType("player")
	if IsSecret(activeType) or activeType == nil or activeType == manaType then
		return 0
	end
	return PowerPercent(activeType)
end

local function UpdatePower()
	manaFill:SetRadialProgressBarPercent(PowerPercent(manaType))
	extraFill:SetRadialProgressBarPercent(ExtraPercent())
end

local function UpdateAll()
	UpdateHealth()
	UpdatePower()
end

frame:SetScript("OnEvent", function(_, event)
	if not frame:IsShown() then
		return
	end
	if event == "PLAYER_ENTERING_WORLD" then
		UpdateAll()
	elseif event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" then
		UpdateHealth()
	else
		UpdatePower()
	end
end)
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterUnitEvent("UNIT_HEALTH", "player")
frame:RegisterUnitEvent("UNIT_MAXHEALTH", "player")
frame:RegisterUnitEvent("UNIT_POWER_UPDATE", "player")
frame:RegisterUnitEvent("UNIT_MAXPOWER", "player")
frame:RegisterUnitEvent("UNIT_DISPLAYPOWER", "player")

SLASH_AZERITEORBRINGPROOF1 = "/azorbproof"
SlashCmdList.AZERITEORBRINGPROOF = function(message)
	local command = message:match("^%s*(%S+)")
	if command == "hide" then
		frame:Hide()
	elseif command == "status" then
		if not issecretvalue then
			print("Azerite Orb Ring Proof: issecretvalue is unavailable.")
			return
		end
		print("Azerite Orb Ring Proof: health secret=" .. tostring(issecretvalue(UnitHealth("player", false)))
			.. ", mana secret=" .. tostring(issecretvalue(PowerPercent(manaType)))
			.. ", extra secret=" .. tostring(issecretvalue(ExtraPercent())))
	elseif command then
		print("Azerite Orb Ring Proof: /azorbproof [status | hide]")
	else
		frame:Show()
		UpdateAll()
	end
end

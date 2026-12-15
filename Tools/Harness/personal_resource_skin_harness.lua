-- Personal Resource Display skins: layouts, native bar handoff and the secure post-hooks.
-- Run with Tools/Run-Elune.ps1 -Script Tools/Harness/personal_resource_skin_harness.lua .
-- It needs Elune's securecall and debug.setstacktaint; plain Lua 5.1 cannot run it.
if (type(securecall) ~= "function" or type(debug.setstacktaint) ~= "function") then
	io.stderr:write("personal_resource_skin_harness needs Elune: Tools/Run-Elune.ps1 -Script Tools/Harness/personal_resource_skin_harness.lua .\n")
	os.exit(2)
end
local function NewRegion(atlas)
	return {
		GetAtlas = function() return atlas end,
		GetAlpha = function(self) return self.alpha or 1 end,
		SetAlpha = function(self, alpha) self.alpha = alpha end,
		SetTexture = function(self, path) self.path = path end,
		SetColorTexture = function() end,
		SetVertexColor = function(self, ...) self.color = { ... } end,
		SetAllPoints = function() end,
		SetTexCoord = function(self, ...) self.crop = { ... } end,
		SetPoint = function(self, ...)
			local point = { ... }
			self.point = point
			self.points = self.points or {}
			self.points[point[1]] = point
		end,
		SetTexelSnappingBias = function(self, value) self.bias = value end,
		SetSnapToPixelGrid = function(self, value) self.snap = value end,
		ClearAllPoints = function(self) self.point, self.points = nil, nil end,
		GetPointByName = function(self, point)
			local anchor = self.points and self.points[point]
			if (anchor) then return unpack(anchor) end
		end,
		SetSize = function(self, w, h) self.width, self.height = w, h end,
		SetHeight = function(self, h) self.height = h end,
		SetDrawLayer = function(self, layer) self.layer = layer end,
		IsShown = function(self) return self.shown end,
		SetShown = function(self, show) self.shown = show end,
		Hide = function(self) self.shown = false end,
		SetFontObject = function(self, font) self.font = font end,
		SetFormattedText = function(self, ...) self.text = string.format(...) end,
		SetText = function(self, text) self.text = text end
	}
end

local function NewBox(width, height)
	return {
		width = width, height = height, shown = true,
		GetWidth = function(self) return self.width end,
		GetHeight = function(self) return self.height end,
		SetWidth = function(self, value) self.width = value end,
		SetHeight = function(self, value) self.height = value end,
		SetSize = function(self, w, h) self.width, self.height = w, h end,
		ClearAllPoints = function(self) self.point = nil end,
		SetPoint = function(self, ...) self.point = { ... } end,
		IsShown = function(self) return self.shown end,
		IsProtected = function(self) return self.protected or false end,
		IsAnchoringRestricted = function(self) return self.restricted or false end,
		SetShown = function(self, shown) self.shown = shown end,
		Hide = function(self) self.shown = false end
	}
end

local function NewBar()
	local bar = {
		fill = NewRegion(), background = NewRegion("UI-HUD-CoolDownManager-Bar-BG"),
		absorb = NewRegion(), created = {},
		TextString = NewRegion(), LeftText = NewRegion(), RightText = NewRegion()
	}
	function bar:GetRegions() return self.fill, self.background, self.absorb end
	function bar:IsProtected() return self.protected or false end
	function bar:GetFrameLevel() return self.frameLevel or 2 end
	function bar:GetStatusBarTexture() return self.fill end
	function bar:SetReverseFill(value) self.reverseFill = value end
	function bar:CreateTexture(_, layer, _, subLevel)
		local region = NewRegion()
		region.layer, region.subLevel = layer, subLevel
		table.insert(self.created, region)
		return region
	end
	bar.CreateFontString = bar.CreateTexture
	return bar
end

local function Setup(key)
	local health, power = NewBar(), NewBar()
	local alternate = NewBar()
	alternate.fill = NewRegion("UI-HUD-CoolDownManager-Bar")
	local frame = { HealthBarsContainer = { healthBar = health }, PowerBar = power, AlternatePowerBar = alternate }
	local events = { registered = {} }
	function events:RegisterEvent(event) self.registered[event] = true end
	function events:RegisterUnitEvent(event, unit) self.registered[event] = unit end
	function events:UnregisterAllEvents() self.registered = {} end
	function events:UnregisterEvent(event) self.registered[event] = nil end
	function events:SetScript(_, handler) self.dispatch = handler end
	function events:Fire(event, ...)
		if (self.registered[event]) then self:dispatch(event, ...) end
	end
	local sandbox = setmetatable({
		CreateFrame = function(_, _, parent)
			if (not parent) then return events end
			local overlay = NewBar()
			overlay.SetAllPoints = function() end
			overlay.SetFrameLevel = function(self, level) self.frameLevel = level end
			parent.ornamentOverlay = overlay
			return overlay
		end,
		IsLoggedIn = function() return true end,
		UnitHealthPercent = function(unit, predicted, curve)
			assert(unit == "player" and predicted == false and curve)
			return 65
		end,
		CurveConstants = { ScaleTo100 = {} }
	}, { __index = _G })
	sandbox._G = sandbox
	sandbox.InCombatLockdown = function() return sandbox.combat end
	local timers = {}
	sandbox.C_Timer = { After = function(_, callback) table.insert(timers, callback) end }
	function sandbox.FlushLayout()
		local queued = timers
		timers = {}
		for _, callback in ipairs(queued) do callback() end
		return #queued
	end
	local ns = {
		db = { char = { personalResourceSkin = key } },
		API = {
			GetFont = function(size) return size end,
			SafeCall = function(_, func, ...) return pcall(func, ...) end
		}
	}
	setfenv(assert(loadfile("Components/UnitFrames/PersonalResourceDisplay.lua")), sandbox)("AzeriteUI", ns)
	return sandbox, events, frame
end

local function CheckCasing(bar, row, lipWidth)
	local center = bar.created[5]
	local top, bottom = (row * 64 + 20) / 512, (row * 64 + 44) / 512
	local opening = { 56/512, 456/512, top, bottom }
	assert(center.path:match("PersonalResourceDisplay.rails%.tga$") and center.bias == 0 and center.snap == false)
	for i, edge in ipairs(opening) do
		assert(center.crop[i] == edge, "the middle tile must use the measured opening")
	end
	for _, corner in ipairs({ "TOPLEFT", "BOTTOMRIGHT" }) do
		local point = center.points[corner]
		assert(point[2] == bar and point[3] == corner and point[4] == 0 and point[5] == 0,
			"the fill occupies exactly the middle tile when the bar is resized")
	end
	for row = 0, 2 do
		for column = 1, 3 do
			local i = row * 3 + column
			local tile = bar.created[i]
			assert(tile.path == center.path)
			if (column < 3) then assert(tile.crop[2] == bar.created[i + 1].crop[1]) end
			if (row < 2) then assert(tile.crop[4] == bar.created[i + 3].crop[3]) end
		end
	end
	for index, side in ipairs({ "LEFT", "RIGHT" }) do
		local lip = bar.created[9 + index]
		assert(lip.path == center.path and lip.layer == "OVERLAY" and lip.subLevel == -1)
		assert(lip.crop[3] == top and lip.crop[4] == bottom and (lip.crop[2] - lip.crop[1]) * 512 == 2 * lipWidth)
		local upper, lower = lip.points.TOPLEFT, lip.points.BOTTOMRIGHT
		assert(upper[2] == bar and upper[3] == "TOP" .. side and upper[4] == (index == 2 and -lipWidth or 0) and upper[5] == 0)
		assert(lower[2] == bar and lower[3] == "BOTTOM" .. side and lower[4] == (index == 1 and lipWidth or 0) and lower[5] == 0)
	end
end

local function CheckTerminal(texture, bar, side, top, bottom)
	local opposite = side == "LEFT" and "RIGHT" or "LEFT"
	local upper = texture.points["TOP" .. opposite]
	local lower = texture.points["BOTTOM" .. opposite]
	assert(upper[2] == bar and upper[3] == "TOP" .. side and upper[4] == 0 and upper[5] == top)
	assert(lower[2] == bar and lower[3] == "BOTTOM" .. side and lower[4] == 0 and lower[5] == -bottom)
end

local skinRegions = { blizzard = 0, nameplate = 13, crystal = 15, focus = 12 }
for _, key in ipairs({ "blizzard", "nameplate", "crystal", "focus" }) do
	local env, events, display = Setup(key)
	local health = display.HealthBarsContainer.healthBar
	local fill = health.fill
	events:Fire("PLAYER_LOGIN")
	env.combat = true
	display.PowerBar.protected = true
	env.PersonalResourceDisplayFrame = display
	events:Fire("ADDON_LOADED", "Blizzard_PersonalResourceDisplay")
	assert(#health.created == 0, "skin must wait for a protected bar during combat")
	env.combat = false
	events:Fire("PLAYER_REGEN_ENABLED")
	assert(health.fill == fill and health.absorb.alpha == nil, "retain native fill and absorb widgets")
	if (key == "blizzard") then
		assert(#health.created == 0 and not health.background.alpha and not fill.path)
	else
		assert(health.background.alpha == 0 and display.PowerBar.background.alpha == 0)
		assert(#display.AlternatePowerBar.created > 0 and not display.AlternatePowerBar.fill.path,
			"alternate power keeps its native atlas through first-show setup")
		local material = key == "nameplate" and "nameplate" or "health"
		assert(fill.path:match(material .. "%-fill%.tga$") and display.PowerBar.fill.path:match("power%-fill%.tga$"))
		assert(table.concat(fill.crop, ",") == "0,1,0,1", "reset the old atlas mapping on the new full-coverage fill")
		local resourceRow, resourceLip = 4, 3
		if (key == "crystal") then resourceRow, resourceLip = 5, 2 end
		CheckCasing(display.PowerBar, resourceRow, resourceLip)
		CheckCasing(display.AlternatePowerBar, resourceRow, resourceLip)
		if (key == "nameplate") then
			CheckCasing(health, 0, 5)
			assert(health.created[12].width == 24 and health.created[13].crop[1] > health.created[13].crop[2])
			CheckTerminal(health.created[12], health, "LEFT", 3, 3)
			CheckTerminal(health.created[13], health, "RIGHT", 3, 3)
		elseif (key == "crystal") then
			CheckCasing(health, 1, 4)
			local cap = health.created[15]
			assert(cap.width == 29 and cap.path:match("ornaments%.tga$") and cap.crop[1] == 65/512)
			CheckTerminal(cap, health, "RIGHT", 8, 8)
		else
			CheckCasing(health, 3, 4)
			local percent = health.created[12]
			assert(percent.text == "65%" and percent.font == 14 and health.TextString.alpha == 0)
			assert(events.registered.UNIT_HEALTH == "player")
			local getPercent = env.UnitHealthPercent
			env.UnitHealthPercent = function() return nil end
			events:Fire("UNIT_HEALTH", "player")
			assert(percent.text == "" and health.TextString.alpha == 1, "failed format restores native text")
			env.UnitHealthPercent = getPercent
			events:Fire("UNIT_HEALTH", "player")
			assert(percent.text == "65%" and health.TextString.alpha == 0, "overlay recovers")
		end
	end
	assert(#health.created == skinRegions[key], "apply once")
	events:Fire("ADDON_LOADED", "Blizzard_PersonalResourceDisplay")
	assert(#health.created == skinRegions[key])
end

do
	local startupEnv, startupEvents, startupDisplay = Setup("nameplate")
	startupEnv.combat = true
	startupEnv.PersonalResourceDisplayFrame = startupDisplay
	startupEvents:Fire("PLAYER_LOGIN")
	assert(#startupDisplay.PowerBar.created == 11 and not startupEvents.registered.PLAYER_REGEN_ENABLED,
		"an unprotected display can be skinned at login during combat")
end

local function SetupLayout(key)
	local env, events, bars = Setup(key)
	local health, power = NewBox(200, 15), NewBox(200, 12)
	local alternate, class = NewBox(200, 10), NewBox(200, 12)
	health.healthBar = bars.HealthBarsContainer.healthBar
	for method, fn in pairs(bars.PowerBar) do power[method] = fn end
	for method, fn in pairs(bars.AlternatePowerBar) do alternate[method] = fn end
	local display = NewBox(200, 75)
	display.HealthBarsContainer, display.PowerBar = health, power
	display.AlternatePowerBar, display.ClassFrameContainer = alternate, class
	display.GetBarPadding = function() return 4 end
	display.GetMinimumFrameHeight = function() return 15 end
	display.HasClassInfo = function() return true end
	display.created = {}
	display.CreateTexture = bars.PowerBar.CreateTexture
	display.UpdateFrameHeight = function(self) self:SetHeight(75) end
	display.UpdateBarWidth = function(self)
		health:SetWidth(self:GetWidth())
		power:SetWidth(self:GetWidth())
	end
	display.SetPowerBarHeight = function(self, height)
		power:SetHeight(height)
		alternate:SetHeight(height)
		self:UpdateFrameHeight()
	end
	display.SetHealthBarHeight = function(self, height)
		health:SetHeight(height)
		self:UpdateFrameHeight()
	end
	env.PersonalResourceDisplayFrame = display
	return env, events, display, health, power, alternate, class
end

local env, events, display, health, power, alternate, class = SetupLayout("split")
local healthBar = health.healthBar
local leftEnd, rightEnd, divider, bridge
securecall(function()
	debug.setstacktaint("AzeriteUI5_JuNNeZ_Edition")
	events:Fire("PLAYER_LOGIN")
end)
-- In the mock, geometry lives in Lua table fields. Contain the taint of
-- reading those mock fields before checking the real secure post-hook.
securecall(function()
	leftEnd, rightEnd = unpack(display.created)
	bridge, divider = unpack(display.ornamentOverlay.created)
	assert(env.FlushLayout() == 1)
	for _, bar in ipairs({ healthBar, power }) do
		CheckCasing(bar, 2, 3)
		assert(#bar.created == 11 and bar.fill.path:match("tracked%-fill%.tga$"),
			"Split Rail uses the matched fill with Tracked Bars lighting")
	end
	assert(divider:IsShown() and divider.path:match("ornaments%.tga$") and divider.crop[1] == 193/512)
	assert(display.ornamentOverlay:GetFrameLevel() > power:GetFrameLevel() and health.width * 2 + divider.width == display.width,
		"the brass clasp sits above the casing within the exact gap between the fills")
	assert(bridge:IsShown() and bridge.layer == "BACKGROUND" and bridge.width == divider.width and bridge.height == 16.5)
	CheckTerminal(leftEnd, health, "LEFT", 3, 3)
	CheckTerminal(rightEnd, power, "RIGHT", 3, 3)
	assert(health.width == 94 and power.width == 94 and health.height == 10.5)
	assert(health.point[1] == "TOPLEFT" and power.point[1] == "TOPRIGHT")
	assert(health.point[2] == display and power.point[2] == display)
	assert(alternate.point[5] == -14.5 and class.point[5] == -28.5 and display.height == 40.5)
end)

securecall(function()
	debug.setstacktaint(nil)
	display:SetWidth(160)
	assert(issecure(), "control: the native layout starts secure")
	display:UpdateBarWidth()
	display:UpdateFrameHeight()
	assert(issecure(), "the layout post-hook must preserve the calling security context")
end)
assert(env.FlushLayout() == 1, "native layout changes are coalesced")
assert(health.width == 74 and power.width == 74 and display.width == 160)

display.hideHealth = true
display:UpdateFrameHeight()
assert(env.FlushLayout() == 1)
assert(not divider:IsShown() and power.point[1] == "TOP" and power.width == 160)
assert(not bridge:IsShown() and leftEnd:IsShown() and rightEnd:IsShown())
CheckTerminal(leftEnd, power, "LEFT", 3, 3)
CheckTerminal(rightEnd, power, "RIGHT", 3, 3)
assert(alternate.point[5] == -16 and class.point[5] == -30)

env.combat = true
display.hideHealth = false
display:UpdateFrameHeight()
assert(env.FlushLayout() == 1)
assert(divider:IsShown() and power.width == 74 and not events.registered.PLAYER_REGEN_ENABLED,
	"an ordinary arena resource layout updates without waiting for combat to end")
alternate.shown = false
display:UpdateFrameHeight()
assert(env.FlushLayout() == 1)
assert(class.point[5] == -14.5 and display.height == 26.5, "class row follows alternate power changes in combat")

power.protected = true
display.hideHealth = true
display:UpdateFrameHeight()
assert(env.FlushLayout() == 1)
assert(divider:IsShown() and power.width == 74 and events.registered.PLAYER_REGEN_ENABLED,
	"protection prevents partial writes")
env.combat = false
events:Fire("PLAYER_REGEN_ENABLED")
assert(env.FlushLayout() == 1)
assert(not divider:IsShown() and power.width == 160 and not events.registered.PLAYER_REGEN_ENABLED)

env.combat = true
power.protected = false
local hiddenWidth = {}
env.issecretvalue = function(value) return value == hiddenWidth end
display.GetWidth = function() return hiddenWidth end
display.hideHealth = false
display:UpdateFrameHeight()
assert(env.FlushLayout() == 1)
assert(not divider:IsShown() and power.width == 160 and events.registered.PLAYER_REGEN_ENABLED,
	"secret geometry does not reach layout math")
display.GetWidth = function(self) return self.width end
events:Fire("PLAYER_ENTERING_WORLD")
assert(env.FlushLayout() == 1)
assert(divider:IsShown() and power.width == 74 and not events.registered.PLAYER_REGEN_ENABLED)

alternate.restricted = true
display.hideHealth = true
display:UpdateFrameHeight()
assert(env.FlushLayout() == 1)
assert(divider:IsShown() and power.width == 74 and events.registered.PLAYER_REGEN_ENABLED,
	"anchor restrictions also prevent partial writes")
alternate.restricted = false
events:Fire("PLAYER_ENTERING_WORLD")
assert(env.FlushLayout() == 1)
assert(not divider:IsShown() and power.width == 160 and not events.registered.PLAYER_REGEN_ENABLED)

do
	local mirrorEnv, mirrorEvents, mirror, container, mana = SetupLayout("split")
	local hp = container.healthBar
	hp.myHealPrediction = NewRegion()
	hp.totalAbsorb = NewRegion()
	hp.totalAbsorb.overlay = NewRegion()
	hp.overAbsorbGlow, hp.overHealAbsorbGlow = NewRegion(), NewRegion()
	container.TempMaxHealthLoss = { SetFillStyle = function(self, style) self.style = style end }
	mirrorEnv.Enum = { StatusBarFillStyle = { Standard = 0, Reverse = 3 } }
	mirror.SetupHealthBar = function()
		hp.overAbsorbGlow:SetPoint("TOPLEFT", hp, "TOPRIGHT", -4, 1)
		container.TempMaxHealthLoss:SetFillStyle(3)
	end
	local opaqueOffset = {}
	mirrorEnv.issecretvalue = function(value) return value == opaqueOffset end
	mirror.UpdateHealthPrediction = function(_, x)
		hp.myHealPrediction:SetPoint("TOPLEFT", hp.fill, "TOPRIGHT", x, 0)
		hp.myHealPrediction:SetPoint("BOTTOMLEFT", hp.fill, "BOTTOMRIGHT", x, 0)
		hp.myHealPrediction:SetShown(true)
		hp.totalAbsorb:SetPoint("TOPLEFT", hp.myHealPrediction, "TOPRIGHT", x, 0)
		hp.totalAbsorb:SetShown(true)
		hp.totalAbsorb.overlay:SetShown(true)
	end
	mirrorEvents:Fire("PLAYER_LOGIN")
	assert(hp.reverseFill and not mana.reverseFill, "health and power fill outwards from the divider")
	mirror:SetupHealthBar()
	assert(hp.overAbsorbGlow.points.TOPRIGHT[3] == "TOPLEFT" and container.TempMaxHealthLoss.style == 0)
	mirror:UpdateHealthPrediction(-7)
	local point = hp.myHealPrediction.points.TOPRIGHT
	assert(point[2] == hp.fill and point[3] == "TOPLEFT" and point[4] == 7)
	assert(not hp.myHealPrediction.points.TOPLEFT and hp.totalAbsorb.points.TOPRIGHT[2] == hp.myHealPrediction)
	mirror:UpdateHealthPrediction(opaqueOffset)
	assert(not hp.myHealPrediction:IsShown() and not hp.totalAbsorb:IsShown() and not hp.totalAbsorb.overlay:IsShown())
	mirror:UpdateHealthPrediction(0)
	assert(hp.myHealPrediction:IsShown() and hp.totalAbsorb:IsShown() and hp.totalAbsorb.overlay:IsShown()
		and hp.totalAbsorb.points.TOPRIGHT[3] == "TOPLEFT")
end

local powerRatios = { nameplate = .32, crystal = .31, focus = .33 }
for _, key in ipairs({ "nameplate", "crystal", "focus" }) do
	local stackEnv, stackEvents, stack, mainHealth, primary, alt, resource = SetupLayout(key)
	stackEvents:Fire("PLAYER_LOGIN")
	assert(stackEnv.FlushLayout() == 1)
	local ratio = powerRatios[key]
	local width = key == "focus" and 164 or 200
	local healthRatio = key == "nameplate" and .67 or 1
	assert(primary.height == math.max(4, 12 * ratio) and primary.width < width and alt.height == 10)
	assert(mainHealth.width == width and mainHealth.height == 15 * healthRatio)
	if (key == "crystal") then
		assert(resource.point[5] == -19 and primary.point[5] == -35 and alt.point[5] < primary.point[5])
		resource.shown = false
		stack:UpdateFrameHeight()
		assert(stackEnv.FlushLayout() == 1 and primary.point[5] == -19, "power moves up after a form loses class power")
	else
		assert(primary.point[5] == -(mainHealth.height + 2) and resource.point[5] < alt.point[5])
	end
	stack:SetPowerBarHeight(20)
	assert(stackEnv.FlushLayout() == 1 and primary.height == 20 * ratio and alt.height == 20)
	stack:SetHealthBarHeight(20)
	assert(stackEnv.FlushLayout() == 1 and mainHealth.height == 20 * healthRatio)
	stack.hideHealth = true
	stack:UpdateFrameHeight()
	assert(stackEnv.FlushLayout() == 1 and primary.height == 20 and primary.width == width and primary.point[5] == 0)
	stack.hideHealth = false
	stack:UpdateFrameHeight()
	assert(stackEnv.FlushLayout() == 1 and primary.height == 20 * ratio, "height does not shrink again on re-layout")
end
print("Personal Resource Display: four Azerite skins, native bar handoff, split and stacked layouts, combat fallback")

local options, calls = {}, {}
function options:AddGroup(_, generate) self.generate = generate end
function options:CloseOptionsMenu() calls[#calls + 1] = "close" end
local optionsEnv = setmetatable({
	LibStub = function()
		return { GetLocale = function() return setmetatable({}, { __index = function(_, key) return key end }) end }
	end,
	PersonalResourceDisplayFrame = {},
	EditModeManagerFrame = { CanEnterEditMode = function(self) return self.allowed end },
	ShowUIPanel = function(frame) calls[#calls + 1] = frame end
}, { __index = _G })
optionsEnv._G = optionsEnv
optionsEnv.InCombatLockdown = function() return optionsEnv.combat end
local optionsNS = { ThemeEffects = {}, db = { char = {} }, GetModule = function() return options end }
setfenv(assert(loadfile("Options/OptionsPages/Themes.lua")), optionsEnv)("AzeriteUI", optionsNS)
local args = options.generate().args
local skin = args.personalResourceSkin
assert(skin.sorting[3] == "crystal" and skin.values.crystal == "Crystal Rail" and skin.get() == "blizzard")
assert(#skin.sorting == 5 and not skin.values.miniature, "the selector offers the four Azerite skins and Blizzard")
skin.set(nil, "crystal")
assert(skin.get() == "crystal", "Crystal Rail is saved through the Themes picker")
local preview = args.personalResourcePreview
assert(not preview.hidden() and preview.disabled())
preview.func()
assert(#calls == 0, "Edit Mode must allow entry")
optionsEnv.EditModeManagerFrame.allowed = true
optionsEnv.combat = true
assert(preview.disabled())
preview.func()
assert(#calls == 0, "Edit Mode preview must stay out of combat")
optionsEnv.combat = false
assert(not preview.disabled())
preview.func()
assert(calls[1] == "close" and calls[2] == optionsEnv.EditModeManagerFrame)
print("Personal Resource Display: preview opens the native Edit Mode panel only when allowed")

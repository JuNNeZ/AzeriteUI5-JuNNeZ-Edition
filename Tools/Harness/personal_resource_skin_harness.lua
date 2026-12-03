local function NewRegion(atlas)
	return {
		GetAtlas = function() return atlas end,
		GetAlpha = function(self) return self.alpha or 1 end,
		SetAlpha = function(self, alpha) self.alpha = alpha end,
		SetTexture = function(self, path) self.path = path end,
		SetColorTexture = function() end,
		SetAllPoints = function() end,
		SetTexCoord = function() end,
		SetPoint = function() end,
		SetFontObject = function() end,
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
	function bar:GetStatusBarTexture() return self.fill end
	function bar:CreateTexture()
		local region = NewRegion()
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
		CreateFrame = function() return events end,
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
			GetMedia = function(name) return "TestTheme/" .. name end,
			GetFont = function() return {} end,
			SafeCall = function(_, func, ...) return pcall(func, ...) end
		}
	}
	setfenv(assert(loadfile("Components/UnitFrames/PersonalResourceDisplay.lua")), sandbox)("AzeriteUI", ns)
	return sandbox, events, frame
end

for _, key in ipairs({ "blizzard", "nameplate", "miniature", "focus" }) do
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
		assert(health.background.alpha == 0 and fill.path:match("cast_bar%.tga$"))
		assert(#display.PowerBar.created == 2, "skin the power bar")
		assert(#display.AlternatePowerBar.created == 2 and not display.AlternatePowerBar.fill.path,
			"alternate power keeps its native atlas through first-show setup")
		local art = health.created[2].path
		if (key == "nameplate") then
			assert(art:match("nameplate_backdrop%.tga$"))
		elseif (key == "miniature") then
			assert(art == "TestTheme/cast_back_spiked")
		else
			assert(art:match("cast_back_outline%.tga$"))
			assert(health.created[3].text == "65%" and health.TextString.alpha == 0)
			assert(events.registered.UNIT_HEALTH == "player")
			local getPercent = env.UnitHealthPercent
			env.UnitHealthPercent = function() return nil end
			events:Fire("UNIT_HEALTH", "player")
			assert(health.created[3].text == "" and health.TextString.alpha == 1, "failed format restores native text")
			env.UnitHealthPercent = getPercent
			events:Fire("UNIT_HEALTH", "player")
			assert(health.created[3].text == "65%" and health.TextString.alpha == 0, "overlay recovers")
		end
		assert(#health.created == (key == "focus" and 3 or 2), "apply once")
	end
	events:Fire("ADDON_LOADED", "Blizzard_PersonalResourceDisplay")
	assert(#health.created == (key == "blizzard" and 0 or key == "focus" and 3 or 2))
end

do
	local startupEnv, startupEvents, startupDisplay = Setup("nameplate")
	startupEnv.combat = true
	startupEnv.PersonalResourceDisplayFrame = startupDisplay
	startupEvents:Fire("PLAYER_LOGIN")
	assert(#startupDisplay.PowerBar.created == 2 and not startupEvents.registered.PLAYER_REGEN_ENABLED,
		"an unprotected display can be skinned at login during combat")
end

local env, events, display = Setup("split")
local healthBar = display.HealthBarsContainer.healthBar
local health, power = NewBox(200, 15), NewBox(200, 12)
local alternate, class = NewBox(200, 10), NewBox(200, 12)
local divider = NewBox()
divider.SetTexture = function(self, path) self.path = path end
health.healthBar = healthBar
for method, fn in pairs(display.PowerBar) do power[method] = fn end
for method, fn in pairs(NewBar()) do alternate[method] = fn end
display = NewBox(200, 75)
display.HealthBarsContainer, display.PowerBar = health, power
display.AlternatePowerBar, display.ClassFrameContainer = alternate, class
display.GetBarPadding = function() return 4 end
display.GetMinimumFrameHeight = function() return 15 end
display.HasClassInfo = function() return true end
display.CreateTexture = function() return divider end
display.UpdateFrameHeight = function(self) self:SetHeight(75) end
display.UpdateBarWidth = function(self)
	health:SetWidth(self:GetWidth())
	power:SetWidth(self:GetWidth())
end
env.PersonalResourceDisplayFrame = display
securecall(function()
	debug.setstacktaint("AzeriteUI5_JuNNeZ_Edition")
	events:Fire("PLAYER_LOGIN")
end)
-- In the mock, geometry lives in Lua table fields. Contain the taint of
-- reading those mock fields before checking the real secure post-hook.
securecall(function()
	assert(env.FlushLayout() == 1)
	assert(divider:IsShown() and divider.path:match("point_diamond%.tga$"))
	assert(health.width == 97 and power.width == 97)
	assert(health.point[1] == "TOPLEFT" and power.point[1] == "TOPRIGHT")
	assert(health.point[2] == display and power.point[2] == display)
	assert(alternate.point[5] == -19 and class.point[5] == -33 and display.height == 45)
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
assert(health.width == 77 and power.width == 77 and display.width == 160)

display.hideHealth = true
display:UpdateFrameHeight()
assert(env.FlushLayout() == 1)
assert(not divider:IsShown() and power.point[1] == "TOP" and power.width == 160)
assert(alternate.point[5] == -16 and class.point[5] == -30)

env.combat = true
display.hideHealth = false
display:UpdateFrameHeight()
assert(env.FlushLayout() == 1)
assert(divider:IsShown() and power.width == 77 and not events.registered.PLAYER_REGEN_ENABLED,
	"an ordinary arena resource layout updates without waiting for combat to end")
alternate.shown = false
display:UpdateFrameHeight()
assert(env.FlushLayout() == 1)
assert(class.point[5] == -19 and display.height == 31, "class row follows alternate power changes in combat")

power.protected = true
display.hideHealth = true
display:UpdateFrameHeight()
assert(env.FlushLayout() == 1)
assert(divider:IsShown() and power.width == 77 and events.registered.PLAYER_REGEN_ENABLED,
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
assert(divider:IsShown() and power.width == 77 and not events.registered.PLAYER_REGEN_ENABLED)

alternate.restricted = true
display.hideHealth = true
display:UpdateFrameHeight()
assert(env.FlushLayout() == 1)
assert(divider:IsShown() and power.width == 77 and events.registered.PLAYER_REGEN_ENABLED,
	"anchor restrictions also prevent partial writes")
alternate.restricted = false
events:Fire("PLAYER_ENTERING_WORLD")
assert(env.FlushLayout() == 1)
assert(not divider:IsShown() and power.width == 160 and not events.registered.PLAYER_REGEN_ENABLED)
print("Personal Resource Display: four skins, split layout, live combat updates and protected fallback passed")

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
local optionsNS = { ThemeEffects = {}, GetModule = function() return options end }
setfenv(assert(loadfile("Options/OptionsPages/Themes.lua")), optionsEnv)("AzeriteUI", optionsNS)
local preview = options.generate().args.personalResourcePreview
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

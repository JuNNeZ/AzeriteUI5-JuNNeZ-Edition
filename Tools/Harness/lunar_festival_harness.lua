-- Tools/Run-Elune.ps1 -Script Tools/Harness/lunar_festival_harness.lua .
-- Pass "mutation" after the root to include the end minute on purpose.
local root = arg[1] or "."
local checks, combat, tick, cancelled = 0, false, nil, false
local frames, timeNow, secret = {}, 0, {}
local realm = { year = 2027, month = 2, monthDay = 5, hour = 9, minute = 59 }
local localDate = { year = 2027, month = 1, day = 5, hour = 10, min = 0 }

local function check(value, label)
	checks = checks + 1
	assert(value, label)
end

local function region(parent, protected)
	local r = { parent = parent, protected = protected, shown = true, width = 196, height = 196,
		x = 20, y = 40, events = {}, scripts = {}, textures = {} }
	local function write(self)
		assert(not (combat and self.protected), "protected resource mutated in combat")
		assert(not self.blizzard, "add-on modified a Blizzard window")
	end
	function r:GetWidth() return self.width end
	function r:GetHeight() return self.height end
	function r:GetRect() return self.x, self.y, self.width, self.height end
	function r:GetEffectiveScale() return 1 end
	function r:GetEffectiveAlpha() return self.effectiveAlpha or 1 end
	function r:GetFrameStrata() return "HIGH" end
	function r:GetFrameLevel() return 3 end
	function r:GetParent() return self.parent end
	function r:IsShown() return self.shown end
	function r:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
	function r:IsForbidden() return self.forbidden end
	function r:SetShown(value) write(self); self.shown = value end
	function r:Show() self:SetShown(true) end
	function r:Hide() self:SetShown(false) end
	function r:SetTexture(value) write(self); self.path = value end
	function r:SetSize(w, h) write(self); self.width, self.height = w, h end
	function r:ClearAllPoints() write(self); self.point = nil end
	function r:SetPoint(...) write(self); self.point = { ... } end
	function r:SetTexCoord(...) write(self); self.coords = { ... } end
	function r:SetAlpha(value) write(self); self.alpha = value end
	function r:SetFrameLevel(value) write(self); self.level = value end
	function r:SetFrameStrata(value) write(self); self.strata = value end
	function r:EnableMouse(value) write(self); self.mouse = value end
	function r:SetScript(event, handler) write(self); self.scripts[event] = handler end
	function r:RegisterEvent(event) self.events[event] = true end
	function r:UnregisterEvent(event) self.events[event] = nil end
	function r:CreateTexture()
		write(self)
		local t = region(self, self.protected)
		self.textures[#self.textures + 1] = t
		return t
	end
	return r
end

UIParent, GameTooltip, GameMenuFrame = region(), region(), region()
GameTooltip.blizzard, GameMenuFrame.blizzard = true, true
SharedTooltip_SetBackdropStyle = function() end
hooksecurefunc = function(name, hook)
	local original = _G[name]
	_G[name] = function(...) original(...); hook(...) end
end
CreateFrame = function(_, _, parent)
	assert(not combat and not (parent and parent.blizzard))
	local frame = region(parent, parent and parent.protected)
	frames[#frames + 1] = frame
	return frame
end
C_Timer = { NewTicker = function(interval, callback)
	check(interval == 30, "use the shared 30-second clock")
	tick = callback
	return { Cancel = function() cancelled = true end }
end }
C_DateAndTime = { GetCurrentCalendarTime = function() return realm end }
date = function() return localDate end
GetTime = function() return timeNow end
InCombatLockdown = function() return combat end
issecretvalue = function(value) return value == secret end

local ns = { Prefix = "Az", db = { char = {} }, oUF = {} }
local playerInit
local minimap = { frame = region(), enabled = true, IsEnabled = function(self) return self.enabled end }
local theme = "azerite"
ns.ThemeEffects = { GetTheme = function() return theme end }
ns.GetModule = function(_, name) if name == "Minimap" then return minimap end end
function ns.oUF:RegisterInitCallback(callback) playerInit = callback end
function ns:NewModule()
	local module = { enabled = true }
	function module:IsEnabled() return self.enabled end
	function module:RegisterEvent() end
	return module
end
local function read(path)
	local file = assert(io.open(root .. "/" .. path, "rb"))
	local value = file:read("*a")
	file:close()
	return value
end
local function load(path)
	local source = read(path)
	if (path == "Core/LunarFestival.lua" and arg[2] == "mutation") then
		local matches
		source, matches = source:gsub("now < endDay", "now <= endDay", 1)
		assert(matches == 1, "boundary mutation applied")
	end
	assert(loadstring(source, "@" .. path))("AzeriteUI5_JuNNeZ_Edition", ns)
end
load("Core/API/Time.lua")
load("Core/Seasons.lua")
load("Core/LunarFestival.lua")
local lunar = ns.LunarFestival

for _, client in ipairs({ { false, 5, 19 }, { true, 2, 16 } }) do
	ns.IsForever = client[1]
	realm.monthDay, realm.hour, realm.minute = client[2], 9, 59
	check(not lunar:GetSeasonYear(), "before client start minute")
	realm.hour, realm.minute = 10, 0
	check(lunar:GetSeasonYear() == 2027, "start minute included")
	realm.monthDay, realm.hour, realm.minute = client[3], 9, 59
	check(lunar:GetSeasonYear() == 2027, "last minute included")
	realm.hour, realm.minute = 10, 0
	check(not lunar:GetSeasonYear(), "end minute excluded")
end
realm.year, realm.monthDay = 2028, 10
check(not lunar:GetSeasonYear(), "future year without a schedule is dormant")
realm.year, realm.monthDay, realm.hour = 2027, 5, secret
check(not lunar:GetSeasonYear(), "incomplete or secret realm time uses local fallback")
localDate.month, localDate.day = 2, 6
check(lunar:GetSeasonYear() == 2027, "local fallback keeps time when realm data is unavailable")
localDate.month, ns.IsForever = 1, false
realm.hour, realm.minute, realm.monthDay = 9, 59, 5

local player = { style = "AzPlayer", Power = region(nil, true), ManaOrb = region(nil, true) }
player.Power.Case = region(player.Power, true)
player.Power.Case.width, player.Power.Case.height = 198, 98
player.ManaOrb.Case = region(player.ManaOrb, true)
player.ManaOrb.Case.width, player.ManaOrb.Case.height = 188, 188
playerInit(player)
lunar:OnEnable()
check(#frames == 0 and #player.Power.textures == 0, "no off-season allocation")
realm.hour, realm.minute = 10, 0
tick()
check(ns.Seasons:IsRegistered(lunar), "shared clock registration")
check(#frames == 4, "follower, game menu, minimap and tooltip")
check(player.Power.textures[1].path:find("azerite-crystal.tga", 1, true), "fitted AzeriteUI crystal")
check(player.ManaOrb.textures[1].point[2] == player.ManaOrb.Case, "orb art uses its native casing")
theme = "hunter"
tick()
check(player.ManaOrb.textures[1].path:find("hunter-orb.tga", 1, true), "Hunter fitting follows theme")
theme = "mage"
tick()
check(player.ManaOrb.textures[1].path:find("lantern.tga", 1, true), "unfitted theme uses compact art")
theme = "legacy"
tick()
check(not player.ManaOrb.textures[1]:IsShown(), "Legacy has no Luna orb artwork")
check(frames[#frames].parent == player.Power and #frames[#frames].textures == 11, "Legacy has a static power strip chain")
theme = "azerite"
tick()
local follower = frames[1]
local minimapPanel
for _, frame in ipairs(frames) do
	if (#frame.textures == 7) then minimapPanel = frame end
end
check(minimapPanel and minimapPanel.mouse == false, "minimap decoration does not intercept clicks")
minimap.enabled = false
tick()
check(not minimapPanel:IsShown(), "minimap decoration hides when the module is disabled")
minimap.enabled = true
minimap.frame.effectiveAlpha = .5
tick()
check(minimapPanel:IsShown() and minimapPanel.alpha == .5, "minimap decoration follows visibility and alpha")
local glow = minimapPanel.textures[3]
local old = glow.alpha
timeNow = 2
follower.scripts.OnUpdate(follower, .06)
check(glow.alpha ~= old, "lantern glow varies")
combat = true
lunar:SetStill(true)
check(ns.db.char.lunarFestivalStill and glow.alpha == .44, "combat still choice and independent light")
lunar:SetHidden(true)
check(ns.db.char.lunarFestivalHiddenYear == 2027 and not minimapPanel:IsShown(), "combat hide on independent windows")
check(player.Power.textures[1]:IsShown(), "protected work is deferred")
combat = false
follower.scripts.OnEvent(follower)
check(not player.Power.textures[1]:IsShown(), "combat catch-up hides resource")
lunar:SetHidden(false)
check(player.Power.textures[1]:IsShown(), "resource overlay returns when enabled")
GameTooltip.width = secret
local allocations = #frames
tick()
check(#frames == allocations, "secret geometry is skipped")
GameTooltip.width = 196
SharedTooltip_SetBackdropStyle(GameTooltip, nil, true)
tick()
for _, f in ipairs(frames) do
	if (#f.textures == 2) then check(not f:IsShown(), "embedded tooltip stays clear") end
end
SharedTooltip_SetBackdropStyle(GameTooltip, nil, false)
tick()
realm.monthDay = 19
tick()
check(not follower:IsShown() and not player.Power.textures[1]:IsShown(), "season end stops overlays and animation")
realm.monthDay = 12
tick()
combat, lunar.enabled = true, false
lunar:OnDisable()
check(cancelled and not ns.Seasons:IsRegistered(lunar), "disable cancels the last shared registration")
combat = false
follower.scripts.OnEvent(follower)
check(not player.Power.textures[1]:IsShown(), "disable in combat catches up after combat")

local core, locales = read("Core/Core.xml"), read("Locale/Locale.xml")
check(core:find('file="Seasons.lua"', 1, true) < core:find('file="LunarFestival.lua"', 1, true), "Core load order")
check(locales:find('file="enUS.lua"', 1, true) < locales:find('file="LunarFestival.lua"', 1, true), "Locale load order")
local translations = {}
LibStub = function()
	return { NewLocale = function(_, _, code)
		translations[code] = {}
		return translations[code]
	end }
end
load("Locale/LunarFestival.lua")
local count = 0
for code, entries in pairs(translations) do
	count = count + 1
	for key in pairs(translations.enUS) do
		check(code == "enUS" or (type(entries[key]) == "string" and entries[key] ~= ""), "localized " .. code .. " " .. key)
	end
end
check(count == 10, "all addon locales have Lunar Festival strings")
print("Lunar Festival: " .. checks .. " checks passed")

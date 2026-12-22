-- One clock for every seasonal decoration (Halloween, Winter Veil, and later holidays),
-- plus a host that lets them decorate Retail's Blizzard_Menu dropdowns.
--
-- The clock: one 30 second ticker for all seasonal modules instead of one each. A module
-- in its season is refreshed every tick, as before (that also notices modules enabled
-- later in the session, such as the minimap). Out of season the tick only reads the
-- date; the module is refreshed once when its season starts or ends. The ticker stops
-- when no module is registered.
--
-- The menu host: Blizzard_Menu (Retail 11+, Forever) draws dropdowns and unit right-click
-- menus in pooled frames whose keys are flushed on release (Menu.lua MenuMixin:Close), and
-- those menus carry protected actions. AzeriteUI therefore never writes into them, adds no
-- children and hooks none of their scripts. A frame of our own follows the open root menu
-- with SetAllPoints (anchoring our frame to theirs taints nothing of theirs), at the menu's
-- strata and level, and hides when the menu closes. Seasonal modules decorate that host
-- like any other window. The only hook is a hooksecurefunc post-hook on the menu
-- manager's OpenMenu/OpenContextMenu, which runs after Blizzard's call has returned.
local _, ns = ...
local Seasons = {}
ns.Seasons = Seasons

local members = {}
local order = {}
local ticker

local SeasonOf = function(module)
	local year = module.GetSeasonYear and module:GetSeasonYear()
	return year or false
end

local Tick = function()
	for _, module in ipairs(order) do
		local last = members[module]
		if (last ~= nil and module:IsEnabled()) then
			local year = SeasonOf(module)
			members[module] = year
			if (year or last ~= year) then
				module:Refresh()
			end
		end
	end
end
Seasons.Tick = Tick

-- module needs GetSeasonYear, IsEnabled and Refresh.
Seasons.Register = function(self, module)
	if (members[module] == nil) then order[#order + 1] = module end
	members[module] = SeasonOf(module)
	if (not ticker) then ticker = C_Timer.NewTicker(30, Tick) end
	self:SetupMenuHost()
end

Seasons.Unregister = function(self, module)
	if (members[module] == nil) then return end
	members[module] = nil
	for index = #order, 1, -1 do
		if (order[index] == module) then table.remove(order, index) end
	end
	if (#order == 0 and ticker) then ticker:Cancel(); ticker = nil end
end

Seasons.IsRegistered = function(self, module)
	return members[module] ~= nil
end

-- Menu host
---------------------------------------------------------------------
local menuHost

local IsSecret = function(value) return issecretvalue and issecretvalue(value) end

local GetManager = function()
	local menu = _G.Menu
	if (type(menu) ~= "table" or type(menu.GetManager) ~= "function") then return end
	local ok, manager = pcall(menu.GetManager)
	if (ok and type(manager) == "table") then return manager end
end

local Detach = function()
	if (not menuHost) then return end
	menuHost.Menu = nil
	menuHost:Hide()
	menuHost:ClearAllPoints()
end

-- Follows the root menu while it is open; hides as soon as it closes or another opens.
local OnUpdate = function(self)
	local menu = self.Menu
	if (not menu or not menu:IsVisible()) then return Detach() end
	local manager = GetManager()
	local open = manager and manager.GetOpenMenu and manager:GetOpenMenu()
	if (open ~= menu) then return Detach() end
end

local Attach = function()
	if (not menuHost) then return end
	local manager = GetManager()
	local menu = manager and manager.GetOpenMenu and manager:GetOpenMenu()
	if (type(menu) ~= "table" or type(menu.GetFrameLevel) ~= "function") then return Detach() end
	if (menu.IsForbidden and menu:IsForbidden()) then return Detach() end
	local strata, level, scale = menu:GetFrameStrata(), menu:GetFrameLevel(), menu:GetEffectiveScale()
	if (IsSecret(strata) or IsSecret(level) or IsSecret(scale)) then return Detach() end
	if (type(level) ~= "number" or type(scale) ~= "number" or scale <= 0) then return Detach() end
	menuHost.Menu = menu
	menuHost:SetScale(scale)
	menuHost:SetFrameStrata(strata or "FULLSCREEN_DIALOG")
	menuHost:SetFrameLevel(level)
	menuHost:ClearAllPoints()
	menuHost:SetAllPoints(menu)
	menuHost:Show()
	-- Decorations are made out of combat (DecorateWindow refuses in combat); the host
	-- itself is ours, so following a menu in combat is safe.
	for _, module in ipairs(order) do
		if (module.DecorateMenuHost and module:IsEnabled()) then module:DecorateMenuHost(menuHost) end
	end
end

Seasons.SetupMenuHost = function(self)
	if (menuHost or InCombatLockdown()) then return menuHost end
	local manager = GetManager()
	if (not manager or type(manager.OpenMenu) ~= "function" or type(manager.GetOpenMenu) ~= "function") then return end
	menuHost = CreateFrame("Frame")
	menuHost:Hide()
	menuHost:EnableMouse(false)
	menuHost:SetScript("OnUpdate", OnUpdate)
	-- Post-hooks run after Blizzard's call has returned; they read the open menu and
	-- position our own frame, nothing else.
	hooksecurefunc(manager, "OpenMenu", Attach)
	if (type(manager.OpenContextMenu) == "function") then
		hooksecurefunc(manager, "OpenContextMenu", Attach)
	end
	return menuHost
end

Seasons.GetMenuHost = function(self)
	return menuHost
end

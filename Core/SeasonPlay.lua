-- The seasonal toy on the screen and in the menus: which season it is, when it
-- plays and what it lies on. How it behaves is Core/SeasonEngine.lua, what it
-- looks like Core/SeasonLooks.lua. The seasons' own decorations are elsewhere
-- (Core/WinterVeil.lua, Core/Halloween.lua, Core/LunarFestival.lua).
local addon, ns = ...
local Play = ns:NewModule("SeasonPlay", "LibMoreEvents-1.0")
ns.SeasonPlay = Play

local Engine = ns.SeasonEngine
local frames = {}
local styles = {
	[ns.Prefix .. "Player"] = true,
	[ns.Prefix .. "PlayerAlternate"] = true,
	[ns.Prefix .. "PlayerParty"] = true
}

-- The season of the day. A season with a module of its own follows that module's dates.
Play.FindToday = function(self)
	local year, month, day = ns.API.GetCalendarDate()
	if (type(year) ~= "number" or type(month) ~= "number" or type(day) ~= "number") then return end
	for _, season in ipairs(ns.SeasonLooks) do
		if (season.Module) then
			local module = ns[season.Module]
			local active = module and module:IsEnabled() and module:GetSeasonYear()
			if (active) then return season, active, module end
		elseif (season.Window(month*100+day, year)) then
			return season, year
		end
	end
end

-- What plays: a game picked in the menu (Core/SeasonMenu.lua) goes before the day's own.
-- It has no year and no module, so nobody's hide switch or progress is touched.
Play.FindSeason = function(self)
	if (self.chosen) then return self.chosen, "menu" end
	return self:FindToday()
end

-- For the seasonal clock (Core/Seasons.lua): changes when the season does.
Play.GetSeasonYear = function(self)
	local season, year = self:FindSeason()
	return season and season.Key .. year or nil
end

-- The other seasons have nothing but the toy, and that has its own switch.
Play.IsHidden = function(self)
	local _, _, module = self:FindSeason()
	return module ~= nil and module:IsHidden()
end

Play.IsStill = function(self)
	local _, _, module = self:FindSeason()
	if (module and module.IsStill) then return module:IsStill() end
	return false
end

Play.IsVisible = function(self)
	return self:IsEnabled() and self:FindSeason() ~= nil and not self:IsHidden()
end

Play.IsAnimated = function(self)
	return self:IsVisible() and not self:IsStill()
end

-- An account-wide choice: "off", "breaks" (the default) or "always".
Play.GetMode = function(self)
	local mode = ns.db and ns.db.global and ns.db.global.seasonPlay
	return (mode == "off" or mode == "always") and mode or "breaks"
end

Play.SetMode = function(self, mode)
	local global = ns.db and ns.db.global
	if (not global) then return false end
	if (mode == "off" and self:GetMode() ~= "off") then self.lastMode = self:GetMode() end
	global.seasonPlay = mode ~= "breaks" and mode or nil
	if (self.button) then self.button:SetLit(self:IsOn()) end
	self:Refresh()
	return true
end

Play.IsOn = function(self)
	return self:GetMode() ~= "off"
end

-- The button in the options header: off, and back to what it was.
Play.SetOn = function(self, on)
	return self:SetMode(on and (self.lastMode or "breaks") or "off")
end

-- What things settle on: the action buttons, the rim of the minimap and
-- the health bar, crystal and orb of the player frame in any theme.
-- Made once each and kept; the ledges follow their button's size and fades.
-- Buttons drawn by Masque have edges we cannot know and stay bare.
local MAX_BUTTONS = 60
local ledges = {}
Play.CollectLedges = function(self)
	local list, look = {}, self.season.Look
	local legacy = ns.LegacyHUD and ns.LegacyHUD.IsActive and ns.LegacyHUD:IsActive()
	local masque = ns.ActionBarMasque and ns.ActionBarMasque.IsActive()
	local bars = ns:GetModule("ActionBars", true)
	if (bars and bars.bars and bars.GetButtonShape and bars:IsEnabled() and not masque) then
		for id, bar in ipairs(bars.bars) do
			local config = bar.config
			if (config and config.enabled and bar.buttons) then
				for index = 1, math.min(#bar.buttons, config.numbuttons or 0) do
					local button = bar.buttons[index]
					if (button.OverlayFrame and #list < MAX_BUTTONS) then
						local ledge = ledges[button] or (legacy and Engine.NewLegacyButtonLedge(button, look))
							or Engine.NewButtonLedge(button, bars:GetButtonShape(id), look)
						ledges[button] = ledge
						list[#list+1] = ledge
					end
				end
			end
		end
	end
	local minimap = ns:GetModule("Minimap", true)
	local anchor = minimap and minimap:IsEnabled() and minimap.frame
	if (anchor) then
		-- Our ring is painted outside the map; the other skins end at its edge.
		local profile = minimap.db and minimap.db.profile
		local ringed = not legacy and not (profile and profile.theme and profile.theme ~= "Azerite")
		local ledge = ledges[anchor]
		if (not ledge or ledge.Ringed ~= ringed) then
			if (ledge) then ledge:SetShown(false) end
			ledge = Engine.NewMinimapLedge(anchor, ringed and .59 or .505, look)
			ledge.Ringed = ringed
			ledges[anchor] = ledge
		end
		list[#list+1] = ledge
	end
	for frame in pairs(frames) do
		for _, key in ipairs({ "Health", "Power", "ManaOrb" }) do
			local part = frame[key]
			if (part and frame.IsVisible and frame:IsVisible() and part.IsVisible and part:IsVisible()) then
				if (not ledges[part]) then
					-- Names the current theme's paintings for clients without file paths.
					if (not self.handles) then
						self.handles = true
						Engine.LearnThemeArt(frame.Health)
					end
					ledges[part] = Engine.NewArtLedge(frame, key, look)
				end
				ledges[part]:Fit()
				if (ledges[part].Usable) then list[#list+1] = ledges[part] end
			end
		end
	end
	-- A button that left its bar takes what lay on it along.
	local used = {}
	for _, ledge in ipairs(list) do used[ledge] = true end
	for _, ledge in pairs(ledges) do
		if (not used[ledge]) then ledge:SetShown(false) end
	end
	return list
end

-- The screen is for a player who is away, has the game menu open
-- or has just logged in, unless it was asked for at all times.
local LOGIN = 30
Play.IsAway = function(self)
	local away = UnitIsAFK("player")
	if (issecretvalue and issecretvalue(away)) then return false end
	return away == true
end

-- Whether it comes down on the screen now, and how deep it should quickly get.
Play.GetOccasion = function(self)
	-- chosen: a game from the menu. forced: /azseason play.
	if (self.chosen or self.forced or self:GetMode() == "always") then return true, .5 end
	if (self:IsAway()) then return true end
	if (GameMenuFrame and GameMenuFrame:IsShown()) then return true, .5 end
	if (self.loginUntil and GetTime() < self.loginUntil) then return true, .5 end
	return false
end

Play.OnEnterWorld = function(self, _, isLogin)
	if (isLogin) then
		self.loginUntil = GetTime() + LOGIN
		C_Timer.NewTimer(LOGIN + .1, function() self:UpdateScreen() end)
	end
	self:Refresh()
end

Play.UpdateScreen = function(self)
	if (InCombatLockdown()) then return end
	local scene = self.screen
	local falls, share = self:GetOccasion()
	if (not self.season or not self:IsAnimated() or not (self.chosen or self:IsOn())) then
		if (scene) then scene:Clear() end
	elseif (falls) then
		if (not scene and UIParent) then
			scene = Engine.CreateScene(UIParent, Engine.Screen, self.season.Look)
			self.screen = scene
		end
		if (scene) then
			scene:SetLedges(self:CollectLedges())
			scene:Start(share)
			self:ShowHint(scene)
		end
	elseif (scene) then
		-- Back to the game: it melts where it lies.
		scene:Thaw()
	end
end

-- Says once per season what there is to do.
Play.ShowHint = function(self, scene)
	local testing = ns.API.IsTestDate and ns.API.IsTestDate()
	-- A game from the menu says it every time, and leaves the season's own hint for later.
	local seen = self.chosen and self.chosenHints or testing and self.testHints or ns.db.global.seasonHints or {}
	local _, year = self:FindSeason()
	if (seen[self.season.Key] == year or not ns.API.GetFont) then return end
	seen[self.season.Key] = year
	if (self.chosen) then self.chosenHints = seen elseif (testing) then self.testHints = seen else ns.db.global.seasonHints = seen end
	local hint = self.hint
	if (not hint) then
		hint = CreateFrame("Frame", nil, UIParent)
		hint:SetFrameStrata("HIGH")
		hint:EnableMouse(false)
		hint:SetSize(620, 60)
		hint:SetPoint("TOP", UIParent, "TOP", 0, -150)
		hint.Text = hint:CreateFontString(nil, "OVERLAY")
		hint.Text:SetFontObject(ns.API.GetFont(18, true))
		hint.Text:SetTextColor(1, .9, .6)
		hint.Text:SetAllPoints(hint)
		hint:SetScript("OnUpdate", function(frame, elapsed)
			frame.Left = frame.Left-elapsed
			frame:SetAlpha(math.max(0, math.min(1, frame.Left, 9-frame.Left)))
			if (frame.Left <= 0) then frame:Hide() end
		end)
		self.hint = hint
	end
	hint.Left = 9
	hint:SetAlpha(0)
	hint.Text:SetText(LibStub("AceLocale-3.0"):GetLocale(addon)[self.season.Look.Hint])
	hint:Show()
end

-- The corn dolly stays on the minimap through the winter (Core/SeasonGames/Harvest.lua).
Play.UpdateDolly = function(self)
	if (ns.SeasonGames and ns.SeasonGames.UpdateDolly) then ns.SeasonGames.UpdateDolly(self:IsEnabled() and self:IsOn()) end
end

Play.OnFlagsChanged = function(self, _, unit)
	if (issecretvalue and issecretvalue(unit)) then return end
	if (unit == "player") then self:UpdateScreen() end
end

-- The same in the options window and the game menu, whenever they are open.
local menus = {}
Play.UpdateMenu = function(self, anchor, visible, animate)
	if (not anchor or InCombatLockdown()) then return end
	local shown = visible and self:IsOn() and self.season ~= nil
	local scene = menus[anchor]
	if (shown and not scene) then
		scene = Engine.CreateScene(anchor, Engine.Menu, self.season.Look)
		menus[anchor] = scene
	end
	if (scene) then scene:SetShown(shown, animate) end
end
Play.GetMenu = function(self, anchor)
	return menus[anchor]
end

-- Fires just before the lockdown: a clear view while fighting, and no hand
-- left under the cursor in an open menu.
Play.OnCombatStart = function(self)
	if (self.screen) then self.screen:Clear() end
	-- A game from the menu is over; the day's season returns after the fight.
	self.chosen, self.chosenHints = nil, nil
	if (self.fireworks) then self.fireworks:Clear() end
	if (self.hint) then self.hint:Hide() end
	for _, scene in pairs(menus) do scene:Rest() end
end

Play.CreateToggle = function(self, panel)
	return Engine.CreateToggle(panel.header, panel.version, function()
		self:SetOn(not self:IsOn())
		if (panel.RefreshValues) then panel:RefreshValues() end
	end, function(button)
		local L = LibStub("AceLocale-3.0"):GetLocale(addon)
		GameTooltip:SetOwner(button, "ANCHOR_BOTTOMRIGHT")
		GameTooltip:AddLine(L["Seasonal play"], 1, 1, 1)
		GameTooltip:AddLine(L["Something of the season falls and settles on your interface, in the AzeriteUI window and in the game menu. Sweep it off with the cursor, or hold the left mouse button on it to pack a ball. Every holiday also has a game of its own on the screen."], nil, nil, nil, true)
		if (self.season) then
			GameTooltip:AddLine(" ")
			GameTooltip:AddLine(L[self.season.Look.Hint], 1, .82, 0, true)
		end
		GameTooltip:Show()
	end)
end

-- Everything made so far belongs to one look. Seasons seldom change while
-- playing, so the old one is put away and the new one made when it does.
local shelf = {}
local UseSeason = function(self, season)
	if (self.season == season or season and self.season and self.season.Key == season.Key) then return end
	if (self.season) then
		if (self.screen) then self.screen:Clear() end
		for _, scene in pairs(menus) do scene:SetShown(false, false) end
		for _, ledge in pairs(ledges) do ledge:SetShown(false) end
		shelf[self.season.Key] = { self.screen, menus, ledges }
	end
	self.season = season
	local kept = season and shelf[season.Key]
	if (kept) then
		self.screen, menus, ledges = kept[1], kept[2], kept[3]
	else
		self.screen, menus, ledges = nil, {}, {}
	end
	if (season and self.button) then self.button:SetLook(season.Look) end
end

Play.UpdateMenus = function(self)
	-- A game from the menu is on the screen only.
	local visible = self:IsVisible() and not self.chosen
	local animate = visible and self:IsAnimated()
	local panel = ns.OptionsKit and ns.OptionsKit.Panel
	if (panel and panel.header and panel.frame) then
		if (visible and not self.button) then
			self.button = self:CreateToggle(panel)
			self.button:SetLook(self.season.Look)
		end
		if (self.button) then
			self:UpdateMenu(panel.frame, visible, animate)
			-- Without motion there is nothing to turn on.
			self.button:SetShown(animate)
			self.button:SetLit(self:IsOn())
		end
	end
	if (panel and type(panel.Open) == "function" and visible and not self.hookedPanel) then
		self.hookedPanel = true
		hooksecurefunc(panel, "Open", function() self:Refresh() end)
	end
	if (not GameMenuFrame) then return end
	self:UpdateMenu(GameMenuFrame, visible, animate)
	if (visible and not self.menuWatch) then
		-- A child of our own follows the menu; none of its scripts are hooked.
		local watch = CreateFrame("Frame", nil, GameMenuFrame)
		watch:SetScript("OnShow", function() self:UpdateScreen() end)
		watch:SetScript("OnHide", function() self:UpdateScreen() end)
		self.menuWatch = watch
	end
end

Play.Refresh = function(self)
	if (InCombatLockdown()) then return false end
	UseSeason(self, self:IsEnabled() and self:FindSeason() or nil)
	self:UpdateScreen()
	if (self.UpdateFireworks) then self:UpdateFireworks() end
	self:UpdateDolly()
	if (self.season or self.button) then self:UpdateMenus() end
	return true
end

-- The menu (Core/SeasonMenu.lua): any game on any day, whatever the switch says
---------------------------------------------------------------------
Play.StartGame = function(self, key)
	if (InCombatLockdown() or not self:IsEnabled()) then return false end
	if (key == "newyear") then
		self:StopGame()
		local sky = self:GetFireworks()
		if (not sky) then return false end
		if (sky.Showing) then sky:Clear() end
		self:PreviewFireworks()
		return true
	end
	for _, season in ipairs(ns.SeasonLooks) do
		if (season.Key == key) then
			self:StopGame()
			-- The day's own may be the same season: begin with a bare screen.
			if (self.screen) then self.screen:Clear() end
			self.chosen, self.chosenHints = season, {}
			self:Refresh()
			return true
		end
	end
	return false
end

Play.StopGame = function(self)
	local combat, sky = InCombatLockdown(), self.fireworks
	if (self.chosen) then
		if (not combat) then
			if (self.screen) then self.screen:Clear() end
			if (self.hint) then self.hint:Hide() end
			-- Rockets of the game, but not a real midnight.
			if (sky and not sky.Showing) then sky:Clear() end
		end
		self.chosen, self.chosenHints = nil, nil
		self:Refresh()
	end
	if (sky and sky.Asked and not combat) then sky:Clear() end
end

-- What was started from the menu and still runs.
Play.GetGame = function(self)
	if (self.chosen) then return self.chosen.Key end
	if (self.fireworks and self.fireworks.Asked) then return "newyear" end
end

Play.OnEnable = function(self)
	self:RegisterEvent("PLAYER_ENTERING_WORLD", "OnEnterWorld")
	self:RegisterEvent("PLAYER_REGEN_ENABLED", "Refresh")
	self:RegisterEvent("PLAYER_REGEN_DISABLED", "OnCombatStart")
	self:RegisterEvent("PLAYER_FLAGS_CHANGED", "OnFlagsChanged")
	if (ns.Seasons) then ns.Seasons:Register(self) end
	-- A season's own hide and still switches count here at once.
	for _, season in ipairs(ns.SeasonLooks) do
		local module = season.Module and ns[season.Module]
		if (module and not self.watching) then hooksecurefunc(module, "Refresh", function() self:Refresh() end) end
	end
	self.watching = true
	self:Refresh()
end

Play.OnDisable = function(self)
	if (ns.Seasons) then ns.Seasons:Unregister(self) end
	self:Refresh()
end

ns.oUF:RegisterInitCallback(function(frame)
	if (styles[frame.style] and not frame.isNamePlate) then frames[frame] = true end
end)

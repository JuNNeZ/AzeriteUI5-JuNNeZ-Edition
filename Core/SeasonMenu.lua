-- /azgames: a small window with every holiday's game, to play on any day.
--
-- Picks a game for Core/SeasonPlay.lua (StartGame), which lays it over the day's own
-- season: the calendar, the decorations, the switch in the options and what was collected
-- during the real holidays are left alone (db.global.seasonMenuKeep is the menu's own).
-- While a game runs, a bar at the top of the screen ends it. So does combat.
local addon, ns = ...
local Menu = ns:NewModule("SeasonMenu", "LibMoreEvents-1.0", "AceConsole-3.0")
ns.SeasonMenu = Menu

local Play, Engine = ns.SeasonPlay, ns.SeasonEngine
local L = LibStub("AceLocale-3.0"):GetLocale(addon)
local COLUMNS, CARD_W, CARD_H, GAP, PAD, TOP = 3, 196, 56, 8, 20, 78

-- Round the year. Kept says what a game remembers: a field, how it reads, and out of how many.
local GAMES = {
	{ "newyear", L["New Year"], Art = "newyear-rocket", Hint = L["A countdown and the whole New Year show."] },
	{ "lunar", L["Lunar Festival"] },
	{ "love", L["Love is in the Air"], Kept = "Charms", Text = L["%d of %d charms"], Of = 12 },
	{ "noblegarden", L["Noblegarden"], Kept = "Eggs", Text = L["%d of %d eggs"], Of = 10 },
	{ "children", L["Children's Week"], Kept = "Stars", Text = L["Stars caught: %d"] },
	{ "midsummer", L["Midsummer Fire Festival"] },
	{ "harvest", L["Harvest Festival"], Kept = "Dolly", Text = L["Corn dolly made"] },
	{ "pirates", L["Pirates' Day"] },
	{ "brewfest", L["Brewfest"], Kept = "Mugs", Text = L["Mugs served: %d"] },
	{ "halloween", L["Hallow's End"] },
	{ "dead", L["Day of the Dead"] },
	{ "pilgrim", L["Pilgrim's Bounty"] },
	{ "winter", L["Feast of Winter Veil"] }
}
Menu.Games = GAMES

local Find = function(key)
	for _, game in ipairs(GAMES) do if (game[1] == key) then return game end end
end

local GetLook = function(key)
	for _, season in ipairs(ns.SeasonLooks) do if (season.Key == key) then return season.Look end end
end

-- What was collected, from the menu's store or the holidays' own ("seasonKeep").
Menu.GetProgress = function(self, key, store)
	local game, global = Find(key), ns.db and ns.db.global
	local all = global and global[store or "seasonMenuKeep"]
	local kept = all and all[key]
	local value = game and game.Kept and kept and kept[game.Kept]
	if (not value or value == 0) then return end
	if (type(value) ~= "number" or key == "harvest") then return game.Text, kept.Year end
	return string.format(game.Text, value, game.Of), kept.Year
end

local Kit = function() return ns.OptionsKit end

local NewText = function(parent, size, outline)
	local text = parent:CreateFontString(nil, "OVERLAY")
	text:SetFontObject(Kit().GetFont(size, outline))
	text:SetJustifyH("LEFT")
	return text
end

-- A framed button in the colours of the options window.
local NewButton = function(parent, width, height, onClick)
	local button = CreateFrame("Button", nil, parent)
	button:SetSize(width, height)
	local backdrop = Kit().CreateBackdrop(button, Kit().InsetBackdrop, 1)
	button.SetHovered = function(_, hovered)
		backdrop:SetBackdropColor(unpack(hovered and Kit().BackdropColor or Kit().InsetColor))
		Kit().SetBorderColor(backdrop, hovered and Kit().BorderHover or Kit().BorderIdle)
	end
	button:SetScript("OnEnter", function(self)
		self:SetHovered(true)
		if (self.ShowTip) then self:ShowTip() end
	end)
	button:SetScript("OnLeave", function(self)
		self:SetHovered(false)
		if (self.ShowTip) then GameTooltip:Hide() end
	end)
	button:SetScript("OnClick", onClick)
	button:SetHovered(false)
	return button
end

local NewLabelButton = function(parent, label, onClick)
	local button = NewButton(parent, 60, 22, onClick)
	button.Text = NewText(button, 12)
	button.Text:SetJustifyH("CENTER")
	button.Text:SetPoint("CENTER", button, "CENTER", 0, 0)
	button.Text:SetText(label)
	button:SetWidth(math.max(60, (button.Text:GetStringWidth() or 0) + 24))
	return button
end

-- The window
---------------------------------------------------------------------
local ShowTip = function(card)
	local game = card.Game
	local look = GetLook(game[1])
	GameTooltip:SetOwner(card, "ANCHOR_RIGHT")
	GameTooltip:AddLine(game[2], 1, 1, 1)
	GameTooltip:AddLine(game.Hint or L[look.Hint], nil, nil, nil, true)
	local collected, year = Menu:GetProgress(game[1], "seasonKeep")
	if (collected and year) then
		GameTooltip:AddLine(" ")
		GameTooltip:AddLine(string.format(L["During the holiday in %s: %s"], tostring(year), collected), 1, .82, 0, true)
	end
	GameTooltip:Show()
end

local NewCard = function(frame, game, index)
	local card = NewButton(frame, CARD_W, CARD_H, function() Menu:Start(game[1]) end)
	card.Game, card.ShowTip = game, ShowTip
	card:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD + (index-1)%COLUMNS*(CARD_W+GAP), -TOP - math.floor((index-1)/COLUMNS)*(CARD_H+GAP))
	local look = GetLook(game[1])
	local icon = Engine.Sprite(card, game.Art or look.Ball, "ARTWORK")
	icon:SetSize(36, 36)
	icon:SetPoint("LEFT", card, "LEFT", 9, 0)
	local tint = look and look.BallTints and look.BallTints[1]
	if (tint) then icon:SetVertexColor(tint[1], tint[2], tint[3]) end
	card.Name = NewText(card, 12, true)
	card.Name:SetWidth(CARD_W - 60)
	card.Name:SetText(game[2])
	card.Progress = NewText(card, 11)
	card.Progress:SetWidth(CARD_W - 60)
	return card
end

local Build = function(self)
	local name = ns.Prefix .. "SeasonMenu"
	local kit = Kit()
	local rows = math.ceil(#GAMES/COLUMNS)
	local frame = CreateFrame("Frame", name, UIParent, ns.BackdropTemplate)
	frame:Hide()
	frame:SetSize(PAD*2 + COLUMNS*CARD_W + (COLUMNS-1)*GAP, TOP + rows*(CARD_H+GAP) - GAP + PAD)
	frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
	frame:SetFrameStrata("DIALOG")
	frame:SetToplevel(true)
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:SetMovable(true)
	frame:RegisterForDrag("LeftButton")
	frame:SetScript("OnDragStart", function(window) window:StartMoving() end)
	frame:SetScript("OnDragStop", function(window) window:StopMovingOrSizing() end)
	frame:SetBackdrop(kit.WindowBackdrop)
	UISpecialFrames[#UISpecialFrames+1] = name

	frame.Title = NewText(frame, 16, true)
	frame.Title:SetPoint("TOPLEFT", frame, "TOPLEFT", PAD, -16)
	frame.Title:SetText(L["Seasonal games"])
	frame.About = NewText(frame, 11)
	frame.About:SetPoint("TOPLEFT", frame.Title, "BOTTOMLEFT", 0, -5)
	frame.About:SetPoint("RIGHT", frame, "RIGHT", -PAD-30, 0)
	frame.About:SetWordWrap(true)
	frame.About:SetText(L["Pick a game to play now. What you collect here is kept apart from the holidays themselves."])

	frame.Close = NewLabelButton(frame, "x", function() frame:Hide() end)
	frame.Close:SetSize(22, 22)
	frame.Close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -12, -12)

	frame.Cards = {}
	for index, game in ipairs(GAMES) do frame.Cards[index] = NewCard(frame, game, index) end
	self.frame = frame
	return frame
end

-- Colours and progress may have changed since it was last open.
Menu.Update = function(self)
	local frame, kit = self.frame, Kit()
	frame:SetBackdropColor(unpack(kit.WindowColor))
	frame:SetBackdropBorderColor(unpack(kit.BorderIdle))
	frame.Title:SetTextColor(unpack(kit.TextSelected))
	frame.About:SetTextColor(unpack(kit.TextNormal))
	frame.Close:SetHovered(false)
	frame.Close.Text:SetTextColor(unpack(kit.TextNormal))
	for _, card in ipairs(frame.Cards) do
		local collected = self:GetProgress(card.Game[1])
		card:SetHovered(false)
		card.Name:SetTextColor(unpack(kit.TextHighlight))
		card.Progress:SetTextColor(unpack(kit.TextNormal))
		card.Progress:SetText(collected or "")
		-- The name is centred on its own, and moves up for a second line.
		card.Name:ClearAllPoints()
		card.Progress:ClearAllPoints()
		if (collected) then
			card.Name:SetPoint("BOTTOMLEFT", card, "LEFT", 53, 1)
			card.Progress:SetPoint("TOPLEFT", card, "LEFT", 53, -2)
		else
			card.Name:SetPoint("LEFT", card, "LEFT", 53, 0)
		end
	end
end

Menu.Open = function(self)
	if (InCombatLockdown()) then return self:Say(L["Seasonal games can only be played outside combat."]) end
	if (not Kit()) then return end
	local frame = self.frame or Build(self)
	self:Update()
	frame:Show()
end

Menu.Toggle = function(self)
	if (self.frame and self.frame:IsShown()) then self.frame:Hide() else self:Open() end
end

-- The bar over a running game
---------------------------------------------------------------------
local BuildBar = function(self)
	local bar = CreateFrame("Frame", nil, UIParent, ns.BackdropTemplate)
	bar:Hide()
	bar:SetHeight(34)
	bar:SetPoint("TOP", UIParent, "TOP", 0, -104)
	-- Over everything that falls, so that it always gets its clicks.
	bar:SetFrameStrata("DIALOG")
	bar:EnableMouse(true)
	bar:SetBackdrop(Kit().InsetBackdrop)
	bar.Name = NewText(bar, 13, true)
	bar.Name:SetPoint("LEFT", bar, "LEFT", 14, 0)
	bar.Stop = NewLabelButton(bar, L["Stop"], function() self:Stop() end)
	bar.Stop:SetPoint("RIGHT", bar, "RIGHT", -6, 0)
	bar.All = NewLabelButton(bar, L["All games"], function() self:Toggle() end)
	bar.All:SetPoint("RIGHT", bar.Stop, "LEFT", -6, 0)
	-- A game also ends by itself: the show is over, or a season test began.
	bar:SetScript("OnUpdate", function(frame, elapsed)
		frame.Wait = (frame.Wait or 0) + elapsed
		if (frame.Wait < .3) then return end
		frame.Wait = 0
		if (Play:GetGame() ~= frame.Key) then frame:Hide() end
	end)
	self.bar = bar
	return bar
end

Menu.Start = function(self, key)
	local game = Find(key)
	if (not game) then return false end
	if (InCombatLockdown()) then self:Say(L["Seasonal games can only be played outside combat."]) return false end
	if (not Kit() or not Play:StartGame(key)) then return false end
	if (self.frame) then self.frame:Hide() end
	local bar, kit = self.bar or BuildBar(self), Kit()
	bar.Key, bar.Wait = key, 0
	bar:SetBackdropColor(unpack(kit.WindowColor))
	bar:SetBackdropBorderColor(unpack(kit.BorderIdle))
	bar.Name:SetTextColor(unpack(kit.TextSelected))
	bar.Name:SetText(game[2])
	for _, button in ipairs({ bar.Stop, bar.All }) do
		button:SetHovered(false)
		button.Text:SetTextColor(unpack(kit.TextNormal))
	end
	bar:SetWidth((bar.Name:GetStringWidth() or 0) + bar.Stop:GetWidth() + bar.All:GetWidth() + 46)
	bar:Show()
	return true
end

Menu.Stop = function(self)
	Play:StopGame()
	if (self.bar) then self.bar:Hide() end
end

-- Just before the lockdown. Core/SeasonPlay.lua ends the game itself.
Menu.OnCombatStart = function(self)
	if (self.frame) then self.frame:Hide() end
	if (self.bar) then self.bar:Hide() end
end

Menu.Say = function(self, text) print("|cff4488bbAzerite|r|cfffafafaUI|r: " .. text) end

-- /azgames, /azgames love, /azgames stop
Menu.Command = function(self, input)
	input = (input or ""):lower():match("^%s*(.-)%s*$")
	if (input == "stop" or input == "off") then
		self:Stop()
	elseif (Find(input)) then
		self:Start(input)
	else
		self:Toggle()
	end
end

Menu.OnInitialize = function(self)
	self:RegisterChatCommand("azgames", "Command")
end

Menu.OnEnable = function(self)
	self:RegisterEvent("PLAYER_REGEN_DISABLED", "OnCombatStart")
end

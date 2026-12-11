-- Ember Tales 0.27 offline harness. Run from the repo root:
--   lua.exe Tools/Harness/ember_tales_harness.lua
-- Loads every file in TOC order, checks all story data, then drives the real
-- window through stubbed widgets. Rendering, layout and taint stay untested.
local root = "Tools/LocalAddOns/EmberTales/"

-- Widget stubs: unknown methods are no-ops, the getters the addon reads are real.
local widgets = {}
local methods = {}
local function NewWidget(kind, parent)
	local widget = setmetatable({ kind = kind, parent = parent, shown = true, enabled = true, events = {},
		width = 100, height = 20 }, {
		__index = function(_, key) return methods[key] or function() end end
	})
	widgets[#widgets + 1] = widget
	return widget
end
function methods:SetScript(event, handler) rawset(self, event, handler) end
function methods:GetScript(event) return rawget(self, event) end
function methods:HookScript(event, handler)
	local previous = rawget(self, event)
	rawset(self, event, function(...) if previous then previous(...) end handler(...) end)
end
function methods:SetText(value)
	local changed = rawget(self, "text") ~= value
	rawset(self, "text", value)
	local handler = rawget(self, "OnTextChanged")
	if changed and handler then handler(self, true) end
end
function methods:GetText() return rawget(self, "text") or "" end
function methods:SetSize(width, height) self.width, self.height = width, height end
function methods:SetWidth(width) self.width = width end
function methods:SetHeight(height) self.height = height end
function methods:GetWidth() return self.width end
function methods:GetHeight() return self.height end
function methods:GetStringWidth() return #self:GetText() * 6 end
function methods:GetStringHeight()
	local _, newlines = self:GetText():gsub("\n", "")
	return (newlines + 1) * 14
end
function methods:GetFont() return "Fonts\\FRIZQT__.TTF", 12, "" end
function methods:GetNumLines() return 1 end
function methods:GetVerticalScrollRange() return 0 end
function methods:GetVerticalScroll() return 0 end
function methods:GetFrameLevel() return 1 end
function methods:GetEffectiveScale() return 1 end
function methods:GetCenter() return 0, 0 end
function methods:GetLeft() return 0 end
function methods:GetTop() return 0 end
function methods:GetValue() return self.value or 0 end
function methods:SetValue(value) self.value = value end
function methods:GetMinMaxValues() return 0, 1 end
function methods:SetEnabled(enabled) self.enabled = not not enabled end
function methods:Enable() self.enabled = true end
function methods:Disable() self.enabled = false end
function methods:IsEnabled() return self.enabled end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown end
function methods:IsMouseOver() return false end
function methods:HasFocus() return self.focused == true end
function methods:SetFocus() self.focused = true end
function methods:ClearFocus() self.focused = false end
function methods:RegisterEvent(event) self.events[event] = true end
function methods:UnregisterEvent(event) self.events[event] = nil end
function methods:IsEventRegistered(event) return self.events[event] == true end
function methods:SetShown(shown)
	shown = not not shown
	if self.shown == shown then return end
	self.shown = shown
	local handler = rawget(self, shown and "OnShow" or "OnHide")
	if handler then handler(self) end
end
function methods:Show() self:SetShown(true) end
function methods:Hide() self:SetShown(false) end
function methods:CreateTexture() return NewWidget("Texture", self) end
function methods:CreateFontString() return NewWidget("FontString", self) end
function methods:CreateAnimationGroup() return NewWidget("AnimationGroup", self) end
function methods:CreateAnimation() return NewWidget("Animation", self) end
function methods:SetFontString(text) rawset(self, "fontString", text) end
function methods:GetFontString()
	local text = rawget(self, "fontString")
	if not text then
		text = NewWidget("Label", self)
		rawset(self, "fontString", text)
	end
	return text
end

function CreateFrame(kind, _, parent)
	return NewWidget(kind, parent)
end
UIParent = NewWidget("Frame")
local clock = 1
function GetTime() return clock end
function GetServerTime() return 1765000000 end
time = function() return 1765000000 end
date = os.date
unpack = unpack or table.unpack
function UnitName() return "Teller", nil end
function UnitFactionGroup() return "Alliance" end
function UnitRace() return "Night Elf", "NightElf" end
function UnitClass() return "Druid", "DRUID" end
function UnitSex() return 2 end
function GetInstanceInfo() return "Ashenvale", "none" end
function GetDefaultLanguage() return "Darnassian", 2 end
function GetNumLanguages() return 0 end
function PlaySound() end
function IsAddOnLoaded() return false end
local public = {}
C_ChatInfo = {
	CanPlayerSpeakLanguage = function(id) return id == 2 or id == 7 end,
	SendChatMessage = function(text, kind, language) public[#public + 1] = { kind, text, language } end
}
C_Map = { GetBestMapForUnit = function() return 1440 end, GetMapInfo = function() return nil end }
C_QuestLog = { IsQuestFlaggedCompleted = function() return false end, GetAllCompletedQuestIDs = function() return {} end }
C_AddOns = { IsAddOnLoaded = function() return false end }
SlashCmdList = {}
GameTooltip = setmetatable({ IsOwned = function() return false end }, { __index = function() return function() end end })
STANDARD_TEXT_FONT = "Fonts\\FRIZQT__.TTF"

-- Load the addon exactly in TOC order (the main file is driven below).
local ns = {}
local tocFiles = {}
for line in io.lines(root .. "EmberTales_Camelot.toc") do
	line = line:gsub("\r", "")
	if line:match("%.lua$") then tocFiles[#tocFiles + 1] = line end
end
assert(tocFiles[#tocFiles] == "EmberTales.lua", "EmberTales.lua must load last")
for index = 1, #tocFiles - 1 do
	assert(loadfile(root .. tocFiles[index]))("EmberTales", ns)
end

-- Story data.
local Performance = ns.Performance
local function CheckLine(line)
	assert(line[1] == "SAY" or line[1] == "EMOTE")
	assert(Performance.CleanLine(line[2]) == line[2], line[2])
	if line.away then assert(Performance.CleanLine(line.away) == line.away, line.away) end
	if line.question then assert(Performance.CleanLine(line.question) == line.question) end
	if line.aside then assert(Performance.CleanLine(line.aside[2]) == line.aside[2]) end
	assert(#(line.replies or {}) <= 2)
	for _, reply in ipairs(line.replies or {}) do
		assert(reply[2] == "SAY" or reply[2] == "EMOTE")
		assert(Performance.CleanLine(reply[3]) == reply[3])
		if reply.cues then assert(#reply.cues[1] > 0 and #reply.cues[2] > 0) end
	end
end

local NEW = { borrowed_needle = "campfire", snow_tracks = "campfire", moonwell_fall = "personal",
	seal_shore = "personal", fable_owl = "fable", fable_wisp = "fable", fable_stag = "fable" }
local ids, counts, scripts = {}, {}, 0
for _, story in ipairs(ns.stories) do
	assert(not ids[story.id], "duplicate id " .. story.id)
	ids[story.id] = true
	for _, flag in ipairs({ "campfire", "personal", "fable" }) do
		if story[flag] then counts[flag] = (counts[flag] or 0) + 1 end
	end
	assert(story.personal or story.campfire or story.fable or #story.sources > 0, story.id)
	for _, voice in ipairs(ns.voices) do
		if voice.id == story.voice or (story.variants and story.variants[voice.id]) then
			local run = Performance.New(story, 1, voice.id)
			assert(#run.lines >= 4, story.id)
			for _, line in ipairs(run.lines) do CheckLine(line) end
			assert(#run.endings.short == 1 and #run.endings.extended == 4, story.id)
			for _, kind in ipairs({ "short", "extended" }) do
				for _, line in ipairs(run.endings[kind]) do CheckLine(line) end
			end
			scripts = scripts + 1
		end
	end
	local kind = NEW[story.id]
	if kind then
		NEW[story.id] = nil
		assert(story[kind], story.id .. " is not marked " .. kind)
		for _, voice in ipairs({ "memory", "hearsay", "inference" }) do
			assert(story.voice == voice or story.variants[voice], story.id .. " lacks " .. voice)
		end
		local link = ns.StoryKnowledge[story.id]
		assert(link and type(link.zone) == "number" and link.zoneName, story.id .. " has no zone link")
		-- Every gesture at the fire needs wording for Away from the fire.
		local function CheckAway(lines)
			for _, line in ipairs(lines) do
				if line[1] == "EMOTE" and line[2]:lower():find("fire", 1, true) then
					assert(line.away, story.id .. ": " .. line[2])
				end
			end
		end
		CheckAway(story.lines)
		for _, lines in pairs(story.variants) do CheckAway(lines) end
		CheckAway(story.endings.short)
		CheckAway(story.endings.extended)
	end
end
assert(next(NEW) == nil, "missing new story " .. tostring(next(NEW)))
assert(counts.fable == 3 and counts.campfire == 5 and counts.personal == 8)

-- Told log helpers.
local Repertoire = ns.Repertoire
local told = {}
assert(Repertoire.TimesTold(told, "hyjal") == 0 and not Repertoire.Label(told, "hyjal"))
assert(Repertoire.Record(told, "hyjal", 100).count == 1 and Repertoire.Label(told, "hyjal") == "Told once")
Repertoire.Record(told, "hyjal", 200)
assert(Repertoire.Label(told, "hyjal") == "Told 2 times" and told.hyjal.last == 200)
told.westfall = "damaged"
assert(Repertoire.TimesTold(told, "westfall") == 0 and Repertoire.Record(told, "westfall").count == 1)
local pool = { ns.stories[1], ns.stories[2], ns.stories[3] }
local untold = Repertoire.PreferUntold(pool, told)
assert(#untold == 1 and untold[1] == ns.stories[3])
Repertoire.Record(told, ns.stories[3].id, 50)
assert(#Repertoire.PreferUntold(pool, told) == 3)
local toldCount, latest = Repertoire.Summary(ns.stories, told)
assert(toldCount == 3 and latest == ns.stories[1])

-- Drive the real window.
assert(loadfile(root .. "EmberTales.lua"))("EmberTales", ns)
local function Find(kind, label)
	for _, widget in ipairs(widgets) do
		if widget.kind == kind and rawget(widget, "text") == label then return widget end
	end
	error("Missing " .. kind .. " " .. tostring(label))
end
local function FindText(fragment)
	for _, widget in ipairs(widgets) do
		if widget.kind == "FontString" and (rawget(widget, "text") or ""):find(fragment, 1, true) then
			return widget
		end
	end
end
local function Click(label)
	local button = Find("Button", label)
	assert(button.enabled and button.shown, label .. " is not clickable")
	button:OnClick("LeftButton")
end
local frame
local function Tick(seconds)
	clock = clock + seconds
	local update = rawget(frame, "OnUpdate")
	if update then update(frame, 0.2) end
end

EmberTalesDB = { story = "fable_wisp" }
local before = #widgets
SlashCmdList.EMBERTALES()
for index = before + 1, #widgets do
	if widgets[index].parent == UIParent then frame = widgets[index] break end
end
assert(frame and type(EmberTalesDB.told) == "table")
local fable
for _, story in ipairs(ns.stories) do if story.id == "fable_wisp" then fable = story end end
assert(EmberTalesDB.story == "fable_wisp")

-- A full rehearsal, ending included, never counts.
for _ = 1, #fable.lines do
	Tick(40)
	Click("Rehearse next")
end
Tick(40)
Click("Round off")
Tick(40)
Click("Rehearse next")
Tick(40)
assert(FindText("Story complete") and not EmberTalesDB.told.fable_wisp, "Rehearsal counted as told")

-- A live telling counts once the ending is heard.
Click("Mode: Rehearsal")
local sentBefore = #public
for _ = 1, #fable.lines do
	Tick(40)
	Click("Send next")
end
assert(#public == sentBefore + #fable.lines and not EmberTalesDB.told.fable_wisp, "Counted before the ending")
Tick(40)
Click("Round off")
Tick(40)
Click("Send next")
assert(public[#public][2] == fable.endings.short[1][2])
assert(EmberTalesDB.told.fable_wisp.count == 1 and EmberTalesDB.told.fable_wisp.last == 1765000000)
assert(FindText("Told once"), "The library does not show the told count")

local printed = {}
local savedPrint = print
print = function(message) printed[#printed + 1] = message end
SlashCmdList.EMBERTALES("told")
print = savedPrint
assert(printed[1] == ("Ember Tales: This character has told 1 of %d stories live."):format(#ns.stories), printed[1])
assert(printed[2]:find("The Wisp Who Wanted a Name", 1, true) and printed[3]:find("untold", 1, true))

Click("Start over")
assert(EmberTalesDB.told.fable_wisp.count == 1, "Start over erased the told log")

-- Pick for me prefers the only untold story.
for _, story in ipairs(ns.stories) do
	if story.id ~= "fable_stag" then EmberTalesDB.told[story.id] = { count = 1 } end
end
Click("Library")
assert(FindText("Told once"), "The library does not show the told count")
Click("Pick for me")
assert(EmberTalesDB.story == "fable_stag", "Pick for me ignored the told log")

print(("Ember Tales: %d stories, %d scripts, fables, zone links, away text and told log passed."):format(#ns.stories, scripts))

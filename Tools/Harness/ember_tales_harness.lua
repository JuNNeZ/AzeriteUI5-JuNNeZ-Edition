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
function methods:SetTexture(path) rawset(self, "texture", path) end
function methods:SetTexCoord(...) rawset(self, "texCoord", { ... }) end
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
	seal_shore = "personal", fable_owl = "fable", fable_wisp = "fable", fable_stag = "fable",
	kodo_crossing = "campfire", gadgetzan_water = "campfire", blank_corner = "campfire",
	lantern_song = "personal", wolf_shape = "personal",
	fable_turtle = "fable", fable_moth = "fable", fable_river = "fable",
	princess_pig = "adventure", kerlonian_sleeper = "adventure", gammerita_photo = "adventure",
	deeprun_rats = "adventure", mankrik_wife = "adventure", winna_kitten = "adventure",
	hogger_bounty = "adventure", althalaxx_watch = "adventure", kodo_roundup = "adventure",
	dorius_letter = "adventure", taelan_dreams = "adventure", alther_lockbox = "adventure",
	-- 0.31: QuestAdventures.lua
	iverron_antidote = "adventure",
	ferocitas_jewel = "adventure",
	zenn_redemption = "adventure",
	thistle_bear = "adventure",
	remtravel_fossil = "adventure",
	therylune_escape = "adventure",
	elunes_tear = "adventure",
	young_lovers = "adventure",
	old_blanchy = "adventure",
	green_hills = "adventure",
	boar_ribs = "adventure",
	yeti_fur = "adventure",
	ame01_escort = "adventure",
	linken_flame = "adventure",
	videre_elixir = "adventure",
	sprite_darters = "adventure",
	galen_escape = "adventure",
	janice_charm = "adventure",
	darrowshire_battle = "adventure",
	noggenfogger = "adventure" }
-- 0.29 road adventures: each quest ID was checked in Forever's QuestV2 table
-- (wago.tools, build 1.60.1.71346) and on Wowhead Forever. Horde quests must
-- not suggest "I was there" (no memory voice on the link).
local QUESTS = { princess_pig = 88, kerlonian_sleeper = 5321, gammerita_photo = 2944,
	deeprun_rats = 6661, mankrik_wife = 4921, winna_kitten = 4506,
	hogger_bounty = 176, althalaxx_watch = 965, kodo_roundup = 5561, dorius_letter = 3367,
	taelan_dreams = 5944, alther_lockbox = 2282,
	iverron_antidote = 3521,
	ferocitas_jewel = 2459,
	zenn_redemption = 489,
	thistle_bear = 2118,
	remtravel_fossil = 731,
	therylune_escape = 945,
	elunes_tear = 1033,
	young_lovers = 106,
	old_blanchy = 151,
	green_hills = 338,
	boar_ribs = 384,
	yeti_fur = 3783,
	ame01_escort = 4245,
	linken_flame = 3962,
	videre_elixir = 3909,
	sprite_darters = 2969,
	galen_escape = 1393,
	janice_charm = 5051,
	darrowshire_battle = 5721,
	noggenfogger = 2662 }
local HORDE = { mankrik_wife = true, winna_kitten = true }
-- Every built-in story needs a spoken hook and a one-word cue for Ask nearby,
-- and no two stories may share a cue, or a one-word vote would be ambiguous.
local cues = {}
local ids, counts, scripts = {}, {}, 0
for _, story in ipairs(ns.stories) do
	assert(not ids[story.id], "duplicate id " .. story.id)
	ids[story.id] = true
	for _, flag in ipairs({ "campfire", "personal", "fable", "adventure" }) do
		if story[flag] then counts[flag] = (counts[flag] or 0) + 1 end
	end
	assert(story.personal or story.campfire or story.fable or #story.sources > 0, story.id)
	local topic = ns.StoryOffer.Topic({ story = story, voice = story.voice })
	assert(topic[2], story.id .. " has no offer topic")
	local cue = topic[2]:lower()
	assert(not cues[cue], story.id .. " shares the offer cue " .. cue .. " with " .. tostring(cues[cue]))
	cues[cue] = story.id
	assert(ns.StoryOffer.Match({ { story = story, voice = story.voice } }, topic[2]) == 1, story.id .. " cue does not match")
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
		if QUESTS[story.id] then
			assert(link.quests and link.quests[1] == QUESTS[story.id] and link.questName, story.id .. " quest link")
			assert((link.voice == "memory") == not HORDE[story.id], story.id .. " memory voice on the link")
			assert(story.sources[1]:find("quest=" .. QUESTS[story.id] .. "/", 1, true), story.id .. " source")
		end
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
assert(counts.adventure == 41, "adventures " .. tostring(counts.adventure))
assert(counts.fable == 6 and counts.campfire == 8 and counts.personal == 10,
	("counts %d/%d/%d"):format(counts.fable or 0, counts.campfire or 0, counts.personal or 0))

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
-- Once everything is told, the least told keep rotating (hyjal has 2, the others 1).
local fresh = Repertoire.PreferUntold(pool, told)
assert(#fresh == 2 and fresh[1] == ns.stories[2] and fresh[2] == ns.stories[3], "least told")
local wrapped = { { story = ns.stories[1] }, { story = ns.stories[2] }, { story = ns.stories[3] } }
local drawn = Repertoire.DrawLeastTold(wrapped, told, function(choice) return choice.story end, function(n) return n end)
assert(drawn.story == ns.stories[3] and #wrapped == 2, "draw least told")
assert(Repertoire.DrawLeastTold({}, told) == nil)
local toldCount, latest = Repertoire.Summary(ns.stories, told)
assert(toldCount == 3 and latest == ns.stories[1])

-- Audience votes.
local stats = {}
local offer3 = { { story = ns.stories[1] }, { story = ns.stories[2] }, { story = ns.stories[3] } }
Repertoire.RecordOffer(stats, offer3, { ann = 2, bob = 2, cid = 1, bad = 9 })
local e1, e2, e3 = Repertoire.VoteEntry(stats, ns.stories[1].id), Repertoire.VoteEntry(stats, ns.stories[2].id),
	Repertoire.VoteEntry(stats, ns.stories[3].id)
assert(e2.votes == 2 and e2.won == 1 and e2.offered == 1, "winner")
assert(e1.votes == 1 and e1.won == 0 and e3.votes == 0 and e3.offered == 1, "others")
Repertoire.RecordOffer(stats, offer3, { ann = 1, bob = 2 })
assert(Repertoire.VoteEntry(stats, ns.stories[1].id).won == 0 and Repertoire.VoteEntry(stats, ns.stories[2].id).won == 1, "a tie has no winner")
assert(Repertoire.VoteLabel(stats, ns.stories[2].id) == "3 audience votes" and not Repertoire.VoteLabel(stats, ns.stories[3].id))
local top = Repertoire.TopVoted(ns.stories, stats, 1)
assert(#top == 1 and top[1].story == ns.stories[2], "top voted")
stats.broken = "x"
assert(Repertoire.VoteEntry(stats, "broken").votes == 0)

-- Night fables.
local Nightfall = ns.Nightfall
assert(Nightfall.IsEvening(20) and Nightfall.IsEvening(23) and Nightfall.IsEvening(4))
assert(not Nightfall.IsEvening(5) and not Nightfall.IsEvening(12) and not Nightfall.IsEvening(19))
assert(not Nightfall.IsEvening(), "no realm clock must mean daytime")
assert(not Nightfall.Active({ nightFables = false }, 22) and Nightfall.Active({}, 22))
assert(#Nightfall.PreferFables({ ns.stories[1] }) == 1)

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

-- Night fables in the window: realm clock at 22:00.
EmberTalesDB.told = {}
GetGameTime = function() return 22, 0 end
SlashCmdList.EMBERTALES("night on")
for _ = 1, 6 do
	Click("Night fable")
	local picked
	for _, story in ipairs(ns.stories) do if story.id == EmberTalesDB.story then picked = story end end
	assert(picked and picked.fable, "Night fable picked " .. tostring(EmberTalesDB.story))
end
-- An evening offer always holds a fable.
for _ = 1, 8 do
	Click("Offer stories")
	local hasFable = false
	for _, widget in ipairs(widgets) do
		local title = widget.kind == "Button" and widget.shown and (rawget(widget, "text") or ""):match("^%d%. (.-)%s*%(?%d*%)?$")
		if title then
			for _, story in ipairs(ns.stories) do
				if story.title == title and story.fable then hasFable = true end
			end
		end
	end
	assert(hasFable, "The evening offer has no fable")
	Click("Offer stories")
end
SlashCmdList.EMBERTALES("night off")
assert(EmberTalesDB.nightFables == false)
Find("Button", "Pick for me")
GetGameTime = function() return 12, 0 end
SlashCmdList.EMBERTALES("night on")
Find("Button", "Pick for me")

-- A live offer records audience votes when it closes; a rehearsed one never does.
EmberTalesDB.votes = {}
local function OfferTitles()
	local titles = {}
	for _, widget in ipairs(widgets) do
		local index, title = (widget.kind == "Button" and widget.shown and rawget(widget, "text") or ""):match("^(%d)%. (.-)  %(")
		if index then titles[tonumber(index)] = title end
	end
	return titles
end
local function StoryByTitle(title)
	for _, story in ipairs(ns.stories) do if story.title == title then return story end end
end
Click("Offer stories")
Click("Ask nearby")
local onEvent = rawget(frame, "OnEvent")
onEvent(frame, "CHAT_MSG_SAY", "2", "Ann-Realm")
onEvent(frame, "CHAT_MSG_SAY", "the second one", "Bob-Realm")
onEvent(frame, "CHAT_MSG_SAY", "1", "Cid-Realm")
onEvent(frame, "CHAT_MSG_SAY", "1", "Teller")
local titles = OfferTitles()
assert(titles[1] and titles[2], "No vote counts on the offer buttons")
Click("Offer stories")
local winner, runnerUp = StoryByTitle(titles[2]), StoryByTitle(titles[1])
local w = Repertoire.VoteEntry(EmberTalesDB.votes, winner.id)
assert(w.votes == 2 and w.won == 1 and w.offered == 1, "live votes were not recorded")
assert(Repertoire.VoteEntry(EmberTalesDB.votes, runnerUp.id).votes == 1, "own vote or runner-up miscounted")
Click("Mode: Live chat")
Click("Offer stories")
Click("Rehearse offer")
Click("Offer stories")
assert(Repertoire.VoteEntry(EmberTalesDB.votes, winner.id).offered <= 2)
local offeredBefore = 0
for _, entry in pairs(EmberTalesDB.votes) do offeredBefore = offeredBefore + entry.offered end
assert(offeredBefore == 3, "A rehearsed offer was recorded")
printed = {}
print = function(message) printed[#printed + 1] = message end
SlashCmdList.EMBERTALES("told")
print = savedPrint
local favourites = printed[#printed]
assert(favourites:find("Audience favourites: " .. winner.title .. " (2 votes, chosen 1 of 1 offers)", 1, true), favourites)

-- Story chains: every link resolves, and the window offers the next story once one is told.
local chained = 0
for from, to in pairs(ns.StoryChains) do
	local story
	for _, s in ipairs(ns.stories) do if s.id == from then story = s end end
	assert(story and story.nextStory and story.nextStory.id == to, "Broken chain " .. from .. " -> " .. to)
	assert(story ~= story.nextStory, "A story chains to itself")
	chained = chained + 1
end
assert(chained >= 10, "Too few chains")
for _, story in ipairs(ns.stories) do
	if story.id == "remtravel_fossil" or story.id == "hogger_bounty" then assert(ns.HasQuestSeal(story), story.id .. " has no seal") end
	if story.fable or story.custom then assert(not ns.HasQuestSeal(story), story.id .. " should have no seal") end
end
local search
for _, widget in ipairs(widgets) do
	if not search and rawget(widget, "OnEnterPressed") and rawget(widget, "OnTextChanged") then search = widget end
end
search:SetText("Absent-Minded Prospector")
search:OnTextChanged()
search:OnEnterPressed()
assert(EmberTalesDB.story == "remtravel_fossil", "search did not select Remtravel")
search:SetText("")
search:OnTextChanged()
EmberTalesDB.told = {}
Click("Mode: Rehearsal")
Click("Start over")
for _ = 1, 20 do
	Tick(40)
	local send = Find("Button", "Send next")
	if not send.shown then break end
	assert(not FindText("Next on the road:"), "The next story was offered before the end")
	assert(not pcall(Find, "Button", "Next on the road"), "The pick button offered the next story before the end")
	Click("Send next")
end
Tick(40)
Click("Round off")
Tick(40)
Click("Send next")
assert(FindText("Next on the road: A-Me 01 Goes Home"), "The end of a story does not name the next one")
Click("Next on the road")
assert(EmberTalesDB.story == "ame01_escort", "Next on the road picked " .. tostring(EmberTalesDB.story))

-- Library art: the section heading shows its emblem cell and quest stories their wax seal.
search:SetText("Remtravel")
search:OnTextChanged()
Click("A-Me 01 Goes Home")
local emblems, seals = 0, 0
for _, widget in ipairs(widgets) do
	local path = widget.kind == "Texture" and widget.shown and rawget(widget, "texture") or ""
	if path:find("library-emblems", 1, true) then
		emblems = emblems + 1
		local coords = rawget(widget, "texCoord")
		assert(coords and coords[1] == 128.5 / 256 and coords[3] == 64.5 / 256, "Road adventures uses the wrong emblem cell")
	elseif path:find("quest-seal", 1, true) then
		seals = seals + 1
	end
end
assert(emblems == 1 and seals == 2, ("emblems %d, seals %d"):format(emblems, seals))
search:SetText("")
search:OnTextChanged()

print(("Ember Tales: %d stories, %d scripts, fables, quests, zone links, away text, told log, night fables, votes and chains passed."):format(#ns.stories, scripts))

local _, ns = ...

local Knowledge = {}
ns.Knowledge = Knowledge
local links = ns.StoryKnowledge
local perspectives = ns.dungeonPerspectives
local watchedQuests, watchedZones, watchedDungeons = {}, {}, {}
local books, encounterStories = {}, {}
for _, link in pairs(links) do
	for _, id in ipairs(link.quests or {}) do
		watchedQuests[id] = true
	end
	if link.zone then
		watchedZones[link.zone] = true
	end
	if link.dungeon then
		watchedDungeons[link.dungeon] = true
	end
end
for id, entry in pairs(perspectives) do
	if entry.book then books[entry.book] = true end
	encounterStories[entry.encounter] = { instance = entry.instance, dungeon = links[id].dungeon }
end
for _, story in ipairs(ns.stories) do
	for _, quest in pairs(story.factionQuests or {}) do
		watchedQuests[quest.id] = true
	end
end

local function Readable(value)
	return not issecretvalue or not issecretvalue(value)
end

local function TableAt(parent, key)
	if type(parent[key]) ~= "table" then
		parent[key] = {}
	end
	return parent[key]
end

local function History()
	if type(EmberTalesDB) ~= "table" then
		EmberTalesDB = {}
	end
	return TableAt(EmberTalesDB, "history")
end

local function Record(entries, id)
	if entries[id] == true then
		return false
	end
	entries[id] = true
	return true
end

local function RecordRecent(history, dungeon, stamp)
	local now = GetServerTime and GetServerTime()
	if not Readable(now) or type(now) ~= "number" or type(stamp) ~= "number"
		or stamp > now or now - stamp > 1800 then return end
	local recent = TableAt(history, "recentRun")
	if type(recent.time) ~= "number" or stamp > recent.time then
		recent.dungeon, recent.time = dungeon, stamp
		return true
	end
end

function Knowledge.RefreshHistory()
	local history = History()
	local changed = false
	local isDone = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted
	if isDone then
		local quests = TableAt(history, "quests")
		for id in pairs(watchedQuests) do
			local done = isDone(id)
			if Readable(done) and done == true then
				changed = Record(quests, id) or changed
			end
		end
	end
	local explored = C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures
	if explored then
		local zones = TableAt(history, "zones")
		for id in pairs(watchedZones) do
			if not zones[id] then
				local textures = explored(id)
				if Readable(textures) and type(textures) == "table" and #textures > 0 then
					changed = Record(zones, id) or changed
				end
			end
		end
	end
	return changed
end

local function ScanJournal(history)
	local isLoaded = C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded
	if not isLoaded then return end
	local loading, loaded = isLoaded("ForeverDungeonJournal")
	if loaded ~= true and (loaded ~= nil or loading ~= true) then return end

	-- Forever Dungeon Journal stores this log per character. Its dungeon keys
	-- distinguish wings even when the game uses one shared instance map.
	local db = ForeverDungeonJournalCharacterDB
	local log = type(db) == "table" and db.runLog
	local runs = type(log) == "table" and log.runs
	local seen, count = {}, 0
	if type(runs) == "table" then
		local completed = TableAt(history, "dungeonRuns")
		for _, run in ipairs(runs) do
			if type(run) == "table" and run.completed == true and not run.test and watchedDungeons[run.dungeon] then
				RecordRecent(history, run.dungeon, run.finalKill)
				Record(completed, run.dungeon)
				if Record(seen, run.dungeon) then count = count + 1 end
			end
		end
	end
	return count
end

function Knowledge.RefreshJournal()
	ScanJournal(History())
end

function Knowledge.ScanHistory()
	Knowledge.RefreshHistory()
	local history = History()
	local quests = TableAt(history, "quests")
	local getCompleted = C_QuestLog and C_QuestLog.GetAllCompletedQuestIDs
	local completed = getCompleted and getCompleted()
	if Readable(completed) and type(completed) == "table" then
		for _, id in ipairs(completed) do
			if Readable(id) and type(id) == "number" and watchedQuests[id] then
				Record(quests, id)
			end
		end
	end
	local count = 0
	for id in pairs(watchedQuests) do
		if quests[id] == true then count = count + 1 end
	end
	return count, ScanJournal(history)
end

local function RecordZone()
	if IsInInstance then
		local inInstance = IsInInstance()
		if not Readable(inInstance) or inInstance then
			return
		end
	end
	local getMap = C_Map and C_Map.GetBestMapForUnit
	local map = getMap and getMap("player")
	for _ = 1, 5 do
		if not Readable(map) or type(map) ~= "number" or map <= 0 then
			return
		end
		if watchedZones[map] then
			return Record(TableAt(History(), "zones"), map)
		end
		local info = C_Map.GetMapInfo and C_Map.GetMapInfo(map)
		if not Readable(info) or type(info) ~= "table" then
			return
		end
		map = info.parentMapID
	end
end

local function CurrentMapIs(zone)
	local getMap = C_Map and C_Map.GetBestMapForUnit
	local map = getMap and getMap("player")
	for _ = 1, 5 do
		if not Readable(map) or type(map) ~= "number" or map <= 0 then return false end
		if map == zone then return true end
		local info = C_Map.GetMapInfo and C_Map.GetMapInfo(map)
		if not Readable(info) or type(info) ~= "table" then return false end
		map = info.parentMapID
	end
	return false
end

function Knowledge.ContextStory(stories, currentStory)
	local history = History()
	local recent = history.recentRun
	local now = GetServerTime and GetServerTime()
	local recentDungeon
	if type(recent) == "table" and type(recent.time) == "number" and Readable(now)
		and type(now) == "number" and now >= recent.time and now - recent.time <= 1800 then
		recentDungeon = recent.dungeon
	end
	local localStory
	for _, story in ipairs(stories) do
		local entry = perspectives[story.id]
		if entry and story ~= currentStory then
			local _, reason = Knowledge.Suggest(story)
			if reason then
				if story.dungeon == recentDungeon then return story end
				if not localStory and CurrentMapIs(entry.zone) then localStory = story end
			end
		end
	end
	return localStory
end

local function RecordBook()
	local title = ItemTextGetItem and ItemTextGetItem()
	if not Readable(title) or type(title) ~= "string" or not books[title] then return end
	local hasNext = ItemTextHasNextPage and ItemTextHasNextPage()
	if not Readable(hasNext) or hasNext ~= false then return end
	local page = ItemTextGetText and ItemTextGetText()
	if not Readable(page) or type(page) ~= "string" or not page:find("%S") then return end
	return Record(TableAt(History(), "books"), title)
end

local function RecordEncounter(encounter, success)
	if not Readable(encounter) or type(encounter) ~= "number" or encounter <= 0
		or not Readable(success) or success ~= 1 or not GetInstanceInfo then
		return
	end
	local _, kind, _, _, _, _, _, instance = GetInstanceInfo()
	if not Readable(kind) or (kind ~= "party" and kind ~= "raid")
		or not Readable(instance) or type(instance) ~= "number" or instance <= 0 then
		return
	end
	local history = History()
	local story = encounterStories[encounter]
	local recent
	if kind == "party" and story and story.instance == instance then
		local now = GetServerTime and GetServerTime()
		if Readable(now) then recent = RecordRecent(history, story.dungeon, now) end
	end
	return Record(TableAt(TableAt(history, "encounters"), instance), encounter) or recent
end

local function RunEvidence(story, history)
	if TableAt(history, "dungeonRuns")[story.dungeon] == true then
		return "Run completed: " .. story.dungeon
	end
	local entry = perspectives[story.id]
	local encounters = entry and TableAt(history, "encounters")[entry.instance]
	if type(encounters) == "table" and encounters[entry.encounter] == true then
		return "Final encounter: " .. story.dungeon
	end
end

local function BookEvidence(story, history)
	local entry = perspectives[story.id]
	if entry and entry.book and TableAt(history, "books")[entry.book] == true then
		return "Book read: " .. entry.book
	end
end

local function DungeonQuestEvidence(story, voice, history)
	local quest = story.factionQuests and story.factionQuests[voice]
	local entry = perspectives[story.id]
	local faction = ns.CharacterVoice.Faction()
	if quest then
		if faction ~= quest.faction then return end
		if TableAt(history, "quests")[quest.id] == true then return "Quest: " .. quest.name end
	elseif voice == "memory" then
		if entry and entry.faction and faction and faction ~= entry.faction then return end
		if TableAt(history, "quests")[story.dungeonQuest] == true then return "Quest: " .. story.dungeonQuestName end
		if EmberTalesDB.dungeonsThroughDrownedCity == true
			and (not entry or not entry.faction or faction == entry.faction) then
			return "Confirmed: dungeons through The Drowned City"
		end
	end
end

function Knowledge.PerspectiveEvidence(story, voice)
	if not story.dungeon then return end
	if voice == "visit" then
		return RunEvidence(story, History())
			or (EmberTalesDB.dungeonsThroughDrownedCity == true and "Confirmed: dungeons through The Drowned City")
	elseif voice == "book" then
		return BookEvidence(story, History())
	end
	return DungeonQuestEvidence(story, voice, History())
end

function Knowledge.Suggest(story)
	if story.custom then
		return "memory", story.customKnown and "Player story · confirmed" or nil
	end
	local link = links[story.id]
	if not link then
		return story.voice
	end
	local history = History()
	if link.dungeon then
		if story.factionQuests then
			local voice = ns.CharacterVoice.Faction() == "Horde" and "hordeQuest" or "allianceQuest"
			local quest = DungeonQuestEvidence(story, voice, history)
			if quest then return voice, quest end
		end
		local quest = DungeonQuestEvidence(story, "memory", history)
		if quest then return "memory", quest end
		if EmberTalesDB.dungeonsThroughDrownedCity == true then
			return "visit", "Confirmed: dungeons through The Drowned City"
		end
		local run = RunEvidence(story, history)
		if run then return "visit", run end
		local book = BookEvidence(story, history)
		if book then return "book", book end
	else
		local quests = TableAt(history, "quests")
		for _, quest in ipairs(link.quests or {}) do
			if quests[quest] == true then
				return link.voice or "hearsay", "Quest: " .. link.questName
			end
		end
	end
	local bosses = TableAt(history, "encounters")[link.instance]
	if type(bosses) == "table" and next(bosses) then
		return "hearsay", "Boss defeated: " .. link.instanceName
	end
	if TableAt(history, "zones")[link.zone] == true then
		return "hearsay", "Visited: " .. link.zoneName
	end
	if link.quests and C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
		return "hearsay"
	end
	return story.voice
end

function Knowledge.HandleEvent(event, first, _, _, _, success)
	local changed
	if event == "PLAYER_LOGIN" then
		changed = Knowledge.RefreshHistory()
	elseif event == "QUEST_TURNED_IN" then
		if Readable(first) and watchedQuests[first] then
			changed = Record(TableAt(History(), "quests"), first)
		end
	elseif event == "ENCOUNTER_END" then
		changed = RecordEncounter(first, success)
	elseif event == "ITEM_TEXT_READY" then
		changed = RecordBook()
	else
		changed = RecordZone()
		if event == "ZONE_CHANGED_NEW_AREA" then
			Knowledge.RefreshJournal()
			changed = true
		end
	end
	if changed and Knowledge.OnChange then
		Knowledge.OnChange()
	end
end

if CreateFrame then
	local tracker = CreateFrame("Frame")
	for _, event in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA",
		"ZONE_CHANGED", "QUEST_TURNED_IN", "ENCOUNTER_END", "ITEM_TEXT_READY" }) do
		tracker:RegisterEvent(event)
	end
	tracker:SetScript("OnEvent", function(_, event, ...) Knowledge.HandleEvent(event, ...) end)
end

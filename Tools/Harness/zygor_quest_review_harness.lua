local root = "Tools/LocalAddOns/ZygorQuestReview/"
local addon = {}
assert(loadfile(root .. "GuideIndex.lua"))("ZygorQuestReview", addon)

local current = {
	title = "Leveling Guides\\First", next = "Leveling Guides\\Second",
	rawdata = "accept Past##11\nturnin Upcoming##12",
	steps = { { goals = { { questid = 11 } } }, { goals = { { questid = 12 } } } },
}
local follow = { title = current.next, next = current.title, rawdata = "turnin Follow-up##13" }
local dungeon = {
	title = "Dungeon Guides\\Hall of Thanes",
	rawdata = 'Slay a boss |q 96395/1 |only if haveq(53)\n#include "dungeon_quest",id="73"',
}
local other = { title = "Professions\\Cooking", rawdata = "step\n" }
local missing = { title = "Dungeon Guides\\Unavailable", missing = true }
local provider = {
	initialized = true, CurrentGuide = current, CurrentStepNum = 2,
	registeredguides = { current, follow, dungeon, other, missing },
	registered_includes = { dungeon_quest = { text = "accept Retrieve an item##%id%" } },
	Quest_Cache = { [other.title] = { { ids = { [14] = true } } } },
	Quest_Cache_Accept = { [other.title] = { { ids = "15,16" } } },
	RevChains = { [17] = { 18 } },
}
function provider:GetGuideByTitle(title)
	for _, guide in ipairs(self.registeredguides) do
		if guide.title == title then return guide end
	end
end

local worker = coroutine.create(addon.BuildIndex)
local ok, index
repeat
	ok, index = coroutine.resume(worker, provider)
	assert(ok, index)
until coroutine.status(worker) == "dead"
assert(index.scanned == 4 and index.missing == 1 and index.incomplete == 0)
local context = addon.GuideContext(index, provider)
local function match(id, label, step)
	local result = assert(addon.FindMatches(index, context, id)[1])
	assert(result.label == label and result.step == step, id)
end
match(11, "Earlier step or conditional reference")
match(12, "Current guide", 2)
match(13, "Follow-up guide")
match(14, "Other guide")
match(15, "Other guide")
match(16, "Other guide")
match(53, "Dungeon guide")
match(73, "Dungeon guide")
match(96395, "Dungeon guide")
assert(#addon.FindMatches(index, context, 987654) == 0)

local combat, opened
local openedInLog, questLogVisible
local function noop() end
local nodes = {}
local methods = {}
function methods:SetScript(event, callback) self.scripts[event] = callback end
methods.HookScript = methods.SetScript
function methods:RegisterForClicks(...) self.registeredClicks = { ... } end
function methods:Hide() self.shown = false end
function methods:Show()
	self.shown = true
	if self.scripts.OnShow then self.scripts.OnShow(self) end
end
function methods:IsShown() return self.shown end
function methods:SetEnabled(enabled) self.enabled = not not enabled end
function methods:SetText(text)
	self.text = text
	if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end
end
function methods:GetText() return rawget(self, "text") or "" end
function methods:SetHeight(height) self.height = height end
function methods:GetHeight() return self.height end
function methods:GetStringHeight() return 12 end
function methods:SetVerticalScroll(position) self.position = position end
function methods:GetVerticalScroll() return rawget(self, "position") or 0 end
local function newNode()
	local node = setmetatable({ scripts = {}, shown = true }, {
		__index = function(_, key) return methods[key] or noop end,
	})
	nodes[#nodes + 1] = node
	return node
end
function methods:CreateFontString() return newNode() end

local searchBox
function CreateFrame(kind)
	local node = newNode()
	if kind == "EditBox" then searchBox = node end
	return node
end
SlashCmdList = {}
function wipe(t) for key in pairs(t) do t[key] = nil end end
function InCombatLockdown() return combat end
function debugprofilestop() return 0 end
function QuestMapQuestOptions_AbandonQuest(id) opened = id end
function QuestMapFrame_OpenToQuestDetails(id) openedInLog = id end
QuestMapFrame = { IsVisible = function() return questLogVisible end }
function geterrorhandler() return error end
Enum = { QuestTag = { Dungeon = 81, Raid = 62 } }
local quests = {
	{ questID = 19, title = "Review me" },
	{ questID = 96395, title = "Known dungeon quest" },
	{ questID = 17, title = "Chain quest" },
	{ questID = 21, title = "Untagged in guide but known dungeon" },
	{ questID = 22, title = "Ready quest" },
	{ questID = 23, title = "Recurring quest", frequency = 1 },
}
C_QuestLog = {
	GetNumQuestLogEntries = function() return #quests end,
	GetInfo = function(i) return quests[i] end,
	CanAbandonQuest = function() return true end,
	GetQuestTagInfo = function(id) return id == 21 and { tagID = 81 } end,
	ReadyForTurnIn = function(id) return id == 22 end,
	GetLogIndexForQuestID = function(id)
		for i, quest in ipairs(quests) do if quest.questID == id then return i end end
	end,
}
ZygorGuidesViewer = provider
assert(loadfile(root .. "QuestReview.lua"))("ZygorQuestReview", addon)
SlashCmdList.ZYGORQUESTREVIEW()
local panel = nodes[1]
local function find(title, questID)
	for _, node in ipairs(nodes) do
		if node.text == title or (questID and node.questID == questID) then return node end
	end
	error("Missing control " .. (questID or title))
end
local function click(node, mouseButton) node.scripts.OnClick(node, mouseButton or "LeftButton") end
local function selectQuest(id, mouseButton) click(find(nil, id), mouseButton) end
local function refresh() panel.scripts.OnUpdate(panel, 1) end
local abandon = find("Abandon...")
find("Show candidates (1)")
SlashCmdList.ZYGORQUESTREVIEW(" Candidates ")
assert(panel:IsShown())
click(find("Show all quests"))
find("Show candidates (1)")
local function search(text)
	searchBox:SetText(text)
	local visible = {}
	for _, node in ipairs(nodes) do
		if type(node.questID) == "number" and node:IsShown() then
			visible[#visible + 1] = node.questID
		end
	end
	return visible
end
local visible = search("  KNOWN DUNGEON  ")
assert(#visible == 2, "Search must match part of a title")
visible = search("96395")
assert(#visible == 1 and visible[1] == 96395, "ID search must match the exact quest")
assert(#search("963") == 0 and #search("%[") == 0, "ID must be exact and title search must be literal")
find("No quests match this search.")
assert(#search("") == 6, "Clearing search must restore all rows")
click(find("Show candidates (1)"))
assert(#search("96395") == 0, "Search must respect the candidate filter")
find("No cleanup candidates match this search.")
visible = search("review")
assert(#visible == 1 and visible[1] == 19)
search("")
click(find("Show all quests"))
for _, id in ipairs({ 96395, 17, 21, 22, 23 }) do
	selectQuest(id)
	assert(not abandon.enabled, id)
	assert(openedInLog == id, "Expected quest log details for " .. id)
end
questLogVisible = true
openedInLog = nil
local registeredClicks = find(nil, 19).registeredClicks
assert(registeredClicks[1] == "LeftButtonUp" and registeredClicks[2] == "RightButtonUp")
selectQuest(19, "RightButton")
assert(openedInLog == nil and panel:IsShown() and abandon.enabled, "Right-click must review the quest in place")
selectQuest(19)
assert(openedInLog == 19 and not panel:IsShown(), "A visible quest log must be in front of the review")
SlashCmdList.ZYGORQUESTREVIEW()
assert(panel:IsShown())
questLogVisible = false
assert(abandon.enabled)
find("Review me\nQuest 19 · Orphan candidate")
click(find("Keep quest"))
assert(not abandon.enabled and ZygorQuestReviewDB[19])
click(find("Unkeep quest"))
assert(abandon.enabled and not ZygorQuestReviewDB[19])
combat = true
openedInLog = nil
questLogVisible = true
selectQuest(19)
assert(openedInLog == nil and panel:IsShown(), "A combat click must leave Blizzard's quest map alone")
find("Review me\nQuest 19 · Orphan candidate")
find("Click to review here · Quest log opens outside combat")
click(abandon)
assert(not opened)
panel.scripts.OnEvent(panel, "PLAYER_REGEN_DISABLED")
refresh()
assert(not abandon.enabled)
find("Leave combat to abandon this quest.\n\nNo match found in the installed guides.")
combat = false
questLogVisible = false
panel.scripts.OnEvent(panel, "PLAYER_REGEN_ENABLED")
refresh()
selectQuest(19)
assert(openedInLog == 19, "Left-click must open the quest log again after combat")
other.steps = { { goals = { { questid = 19 } } } }
provider.CurrentGuide = other
provider.CurrentStepNum = 1
click(abandon)
assert(not opened, "Active guide changed before click")
provider.CurrentGuide = current
provider.CurrentStepNum = 2
refresh()
click(abandon)
assert(opened == 19)
opened = nil
quests[1] = { questID = 24, title = "Different quest" }
click(abandon)
assert(not opened, "Previously selected quest was removed")
openedInLog = nil
selectQuest(19)
assert(not openedInLog, "A removed quest must not open from a stale row")
quests[1] = { questID = 19, title = "Review me" }
SlashCmdList.ZYGORQUESTREVIEW("candidates")
selectQuest(19)
click(find("Keep quest"))
find("No cleanup candidates. Show all quests to review matches and protections.")
click(find("Show all quests"))
selectQuest(19)
click(find("Unkeep quest"))
dungeon.rawdata = '#include "missing"'
combat = true
click(find("Rescan guides"))
find("Guide scan paused during combat.")
combat = false
refresh()
selectQuest(19)
assert(not abandon.enabled, "Incomplete coverage must prevent abandonment")
SlashCmdList.ZYGORQUESTREVIEW()
assert(not panel:IsShown())
SlashCmdList.ZYGORQUESTREVIEW("candidates")
assert(panel:IsShown())
find("Candidates are unavailable until the guide scan has complete coverage.")
print("Zygor Quest Review coverage, protections, click revalidation, and candidate view passed")

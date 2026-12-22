-- Parse both faction catalogs with the installed Forever viewer, outside WoW.
local viewerPath, guidePath = assert(arg[1]), assert(arg[2])
local gearPath = guidePath:gsub("Guides%.lua$", "GearFinder.lua")
local function noOp() end
local locale = setmetatable({}, { __index = function(_, key) return key end })
local zgv = {
	IsForever = true,
	IsLegionRemix = function() return false end,
	ExternalExecution = true,
	Retrofit = { C_Spell = { GetSpellInfo = noOp } },
	Professions = { skillIDs = {} },
	L = locale,
	startups = {},
	dailyQuests = {},
	mentionedQuests = {},
	db = { profile = {} },
	Debug = noOp,
}

function ZygorGuidesViewer_L() return locale end
function UnitName() return "Tester" end
function GetClassInfo() end
FillLocalizedClassList = noOp
function debugprofilestop() return 0 end
Enum = {}
C_UnitAuras = {}
C_Spell = {}
ITEM_QUALITY_COLORS = setmetatable({}, { __index = function() return { hex = "|cffffffff" } end })
QUEST_MONSTERS_KILLED = "%s slain: %d/%d"
tinsert, tremove = table.insert, table.remove
strtrim = function(value) return value:match("^%s*(.-)%s*$") end
strsplit = function(separator, value)
	local result = {}
	for field in (value .. separator):gmatch("(.-)" .. separator) do
		result[#result + 1] = field
	end
	return unpack(result)
end

local maps = {
	["Alterac Mountains"] = 1416, ["Azshara"] = 1447, ["Badlands"] = 1418,
	["Burning Steppes"] = 1428, ["Darkshore"] = 1439, ["Desolace"] = 1443,
	["Dustwallow Marsh"] = 1445, ["Eastern Plaguelands"] = 1423, ["Felwood"] = 1448,
	["Feralas"] = 1444, ["Orgrimmar"] = 1454, ["Redridge Mountains"] = 1433,
	["Searing Gorge"] = 1427, ["Silithus"] = 1451, ["Stormwind City"] = 1453, ["Stranglethorn Vale"] = 1434,
	["Tanaris"] = 1446, ["The Barrens"] = 1413, ["The Hinterlands"] = 1425,
	["Un'Goro Crater"] = 1449,
	["Western Plaguelands"] = 1422, ["Westfall"] = 1436, ["Winterspring"] = 1452,
}
-- Provide the live map library's name-to-ID lookup, along with WoW API stubs.
local rover = {
	data = { MapIDsByName = maps },
	GetMapByNameFloor = function(_, name, floor) return maps[name], floor end,
}
function LibStub() return rover end
assert(loadfile(viewerPath .. "/Parser.lua"))("ZygorGuidesViewerForever", zgv)
assert(loadfile(viewerPath .. "/Goal.lua"))("ZygorGuidesViewerForever", zgv)

local bags, completed, toys, currentInstance, currentInstanceType
C_Item = { GetItemCount = function(id) return bags[id] or 0 end }
C_QuestLog = { IsQuestFlaggedCompleted = function(id) return completed[id] end }
function PlayerHasToy(id) return toys[id] end
function GetInstanceInfo() return nil, currentInstanceType, nil, nil, nil, nil, nil, currentInstance end
zgv.Parser.ConditionEnv._Update = noOp

local loadGuides = assert(loadfile(guidePath))
loadGuides() -- no viewer is a safe no-op
for _, faction in ipairs({ "Alliance", "Horde" }) do
	bags, completed, toys = {}, {}, {}
	currentInstance, currentInstanceType = nil, "none"
	zgv.questsbyid = {}
	local catalog, ordered = {}, {}
	local addon = {}
	function UnitFactionGroup() return faction end
	ZygorGuidesViewer = {
		RegisterGuide = function(_, title, metadata, script)
			assert(not catalog[title], "Duplicate title: " .. title)
			local guide = {
				title = title, headerdata = metadata, rawdata = script,
				type = assert(title:match("^(.-)\\")),
			}
			catalog[title] = guide
			ordered[#ordered + 1] = guide
		end,
	}
	loadGuides("ZygorForeverCollections", addon)
	local steps = 0
	for _, guide in ipairs(ordered) do
		local parsed, reason, line, _, context = zgv.Parser:ParseEntry(guide, true)
		assert(parsed, ("%s, line %s: %s\n%s"):format(guide.title, tostring(line), tostring(reason), tostring(context)))
		assert(#guide.steps > 0, "Empty guide: " .. guide.title)
		steps = steps + #guide.steps
	end
	local secrets = "Pets & Mounts\\Forever Secrets\\"
	local chicken = assert(catalog[secrets .. "Pets\\Mechanical Chicken"])
	assert(chicken.rawdata:find("completedallq(2767,648,836)", 1, true))
	local firstBeacon = assert(chicken.steps[2].condition_visible)
	assert(firstBeacon(), "Fresh characters should see the Feralas beacon")
	completed[2767] = true
	assert(not firstBeacon(), "Do not refarm the Feralas beacon after its rescue")
	local alcaz = assert(catalog[secrets .. "Toys\\Alcaz Operative Insignia"])
	assert(alcaz.rawdata:find("accept The Man in the Iron Chains##96335", 1, true)
		< alcaz.rawdata:find("kill The Questioner##256236", 1, true))
	local alcazEntry = assert(alcaz.steps[2].condition_visible)
	assert(alcazEntry(), "Fresh characters should see the Alcaz entry instructions")
	bags[279450] = 6
	assert(not alcazEntry(), "Skip the dungeon with all six fragments")
	bags[279450], toys[279471] = nil, true
	assert(not alcazEntry(), "Skip the dungeon if the toy is already learned")
	assert((catalog[secrets .. "Pets\\Baby Crocolisk"] ~= nil) == (faction == "Alliance"))
	local kodo = assert(catalog[secrets .. "Mounts\\Pack Kodo"])
	assert(kodo.rawdata:find(faction == "Alliance" and "Huey Sunnydale" or "Okamache", 1, true))
	local kibler = assert(catalog[secrets .. "Pets\\Worg Pup and Smolderweb Hatchling"])
	assert(kibler.steps[1].condition_visible(), "Fresh characters should pick up both Kibler quests")
	completed[4729], completed[4862] = true, true
	assert(not kibler.steps[1].condition_visible(), "Completed Kibler quests should not be offered again")
	local saber = assert(catalog[secrets .. "Mounts\\Gray Warden Saber"])
	local statuette = assert(saber.steps[3].condition_visible)
	assert(not statuette(), "An optional statuette should never block the mount guide")
	bags[275985] = 1
	assert(statuette(), "Show the hand-in once the statuette drops")
	completed[97267] = true
	assert(not statuette(), "Do not repeat the statuette hand-in")
	local farming = "Dungeon Guides\\Forever Farming\\"
	local hand = assert(catalog[farming .. "Gear\\Hand of Justice"])
	assert(hand.rawdata:find("/dj brd", 1, true))
	assert(hand.steps[1].condition_visible(), "Show the entrance outside BRD")
	currentInstance, currentInstanceType = 230, "party"
	assert(not hand.steps[1].condition_visible(), "Skip the entrance inside BRD")
	assert(catalog[farming .. "Gear\\Staff of Sorrow"].steps[1].condition_visible(),
		"Do not skip Blackmaw's entrance while inside BRD")
	assert(catalog[farming .. "Gear\\Felstriker"].rawdata:find("/dj ubrs", 1, true))
	assert(catalog[farming .. "Tailoring\\Robe of the Archmage"].rawdata:find("/dj lbrs", 1, true))
	for _, name in ipairs({ "Blackrock Depths - Arena and Emperor", "Blackmaw Hold - Rares and Loot" }) do
		local guide = assert(catalog[farming .. "Dungeon Runs\\" .. name])
		local labels = {}
		for _, step in ipairs(guide.steps) do
			if step.label then
				assert(not labels[step.label], "Duplicate run label: " .. step.label)
				labels[step.label] = true
			end
		end
		for _, step in ipairs(guide.steps) do
			for _, goal in ipairs(step.goals) do
				if goal.next then
					local label = goal.next:gsub('^"(.*)"$', "%1")
					assert(labels[label], "Missing run destination: " .. label)
				end
			end
		end
		assert(labels.choose_route or labels.choose_targets, "Run selection missing")
	end

	local handlers, opened, hook = {}, nil, nil
	local alt, combat = true, false
	function IsAltKeyDown() return alt end
	function InCombatLockdown() return combat end
	local icon = {
		IsMouseOver = function() return true end,
		HookScript = function(_, event, handler)
			assert(not handlers[event], "Hook registered twice")
			handlers[event] = handler
		end,
	}
	local row = { tooltiphandler = icon, link = "|Hitem:11815:0|h[Hand of Justice]|h" }
	local finder = { DisplayResults = noOp }
	local viewer = ZygorGuidesViewer
	viewer.ItemScore = { GearFinder = finder }
	viewer.GetGuideByTitle = function(_, title) return catalog[title] end
	viewer.Tabs = { LoadGuideToTab = function(_, guide, step) opened = guide; assert(step == 1) end }
	function hooksecurefunc(object, method, handler)
		assert(object == finder and method == "DisplayResults")
		hook = handler
	end
	assert(loadfile(gearPath))("ZygorForeverCollections", addon)
	finder.MainFrame = { Buttons = { row } }
	hook()
	hook()
	local click = assert(handlers.OnMouseUp)
	click(icon, "LeftButton")
	assert(opened == hand, "Hand of Justice should open its exact farm guide")
	row.link = "|Hitem:280082:0|h[Staff of Sorrow]|h"
	click(icon, "LeftButton")
	assert(opened == catalog[farming .. "Gear\\Staff of Sorrow"], "Reused icons must resolve the new item")
	opened = nil
	combat = true
	click(icon, "LeftButton")
	assert(not opened, "In-combat clicks must not switch guides")
	combat, alt = false, false
	click(icon, "LeftButton")
	assert(not opened, "Plain clicks must not switch guides")
	alt = true
	row.link = nil
	click(icon, "LeftButton")
	row.link = "|Hitem:1:0|h[Unknown item]|h"
	click(icon, "LeftButton")
	assert(not opened, "Cleared or unmapped results must not open a guide")
	print(("%s: %d guides and %d steps parsed"):format(faction, #ordered, steps))
end

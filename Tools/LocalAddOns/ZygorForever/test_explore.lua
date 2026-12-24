-- Parse the generated exploration guides with the installed Forever viewer and check the skip logic, outside WoW.
-- Usage: lua test_explore.lua <ZygorGuidesViewerForever folder> <Explore.lua>
local viewerPath, guidePath = assert(arg[1]), assert(arg[2])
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
wipe = wipe or function(t) for k in pairs(t) do t[k] = nil end return t end
strtrim = function(value) return value:match("^%s*(.-)%s*$") end
strsplit = function(separator, value)
	local result = {}
	for field in (value .. separator):gmatch("(.-)" .. separator) do
		result[#result + 1] = field
	end
	return unpack(result)
end

-- Every zone map the generator may use (UiMap IDs from Forever's UiMap table).
local maps = {
	["Durotar"] = 1411, ["Mulgore"] = 1412, ["The Barrens"] = 1413, ["Alterac Mountains"] = 1416,
	["Arathi Highlands"] = 1417, ["Badlands"] = 1418, ["Blasted Lands"] = 1419, ["Tirisfal Glades"] = 1420,
	["Silverpine Forest"] = 1421, ["Western Plaguelands"] = 1422, ["Eastern Plaguelands"] = 1423,
	["Hillsbrad Foothills"] = 1424, ["The Hinterlands"] = 1425, ["Dun Morogh"] = 1426, ["Searing Gorge"] = 1427,
	["Burning Steppes"] = 1428, ["Elwynn Forest"] = 1429, ["Deadwind Pass"] = 1430, ["Duskwood"] = 1431,
	["Loch Modan"] = 1432, ["Redridge Mountains"] = 1433, ["Stranglethorn Vale"] = 1434,
	["Swamp of Sorrows"] = 1435, ["Westfall"] = 1436, ["Wetlands"] = 1437, ["Teldrassil"] = 1438,
	["Darkshore"] = 1439, ["Ashenvale"] = 1440, ["Thousand Needles"] = 1441, ["Stonetalon Mountains"] = 1442,
	["Desolace"] = 1443, ["Feralas"] = 1444, ["Dustwallow Marsh"] = 1445, ["Tanaris"] = 1446, ["Azshara"] = 1447,
	["Felwood"] = 1448, ["Un'Goro Crater"] = 1449, ["Moonglade"] = 1450, ["Silithus"] = 1451,
	["Winterspring"] = 1452, ["Mount Hyjal"] = 2482, ["Riverglades"] = 2548, ["Shen'dralas"] = 2652,
}
local rover = {
	data = { MapIDsByName = maps },
	GetMapByNameFloor = function(_, name, floor) return maps[name], floor end,
}
function LibStub() return rover end
assert(loadfile(viewerPath .. "/Parser.lua"))("ZygorGuidesViewerForever", zgv)
assert(loadfile(viewerPath .. "/Goal.lua"))("ZygorGuidesViewerForever", zgv)
zgv.Parser.ConditionEnv._Update = noOp

-- Achievement stub: criteria per achievement come from the generated guide itself, in a shuffled order so the
-- test proves matching by asset rather than by index.
local source = assert(io.open(guidePath, "rb")):read("*a")
local criteria, explored, earned = {}, {}, {}
for zone, overlay in source:gmatch("ForeverExplored%((%d+),(%d+)%)") do
	zone, overlay = tonumber(zone), tonumber(overlay)
	criteria[zone] = criteria[zone] or {}
	local list, seen = criteria[zone], false
	for _, asset in ipairs(list) do seen = seen or asset == overlay end
	if not seen then table.insert(list, (#list % 2 == 0) and 1 or #list + 1, overlay) end
end
local zoneCount, areaCount = 0, 0
for _, list in pairs(criteria) do zoneCount = zoneCount + 1; areaCount = areaCount + #list end
function GetAchievementNumCriteria(id) return criteria[id] and #criteria[id] or 0 end
function GetAchievementCriteriaInfo(id, index)
	local asset = assert(criteria[id] and criteria[id][index], "criteria index out of range")
	return "area", 43, explored[asset] or false, 0, 1, nil, 0, asset
end
function GetAchievementInfo(id)
	return id, "achievement", 0, earned[id] or false, nil, nil, nil, nil, nil, nil, nil, nil, earned[id] or false
end

local catalog, ordered = {}, {}
ZygorGuidesViewer = {
	RegisterGuide = function(_, title, metadata, script)
		assert(not catalog[title], "Duplicate title: " .. title)
		local guide = { title = title, headerdata = metadata, rawdata = script, type = assert(title:match("^(.-)\\")) }
		catalog[title] = guide
		ordered[#ordered + 1] = guide
	end,
}
assert(loadfile(guidePath))("ZygorForeverCollections", {})
assert(#ordered == 3, "Expected three exploration guides")
local steps = 0
for _, guide in ipairs(ordered) do
	local parsed, reason, line, _, context = zgv.Parser:ParseEntry(guide, true)
	assert(parsed, ("%s, line %s: %s\n%s"):format(guide.title, tostring(line), tostring(reason), tostring(context)))
	steps = steps + #guide.steps
	for _, step in ipairs(guide.steps) do
		for _, goal in ipairs(step.goals) do
			if goal.x then assert(goal.x > 0 and goal.x < 1 and goal.y > 0 and goal.y < 1, "Off-map waypoint") end
		end
	end
end

local viewer = ZygorGuidesViewer
local root = "Achievement Guides\\Exploration\\"
local kalimdor = assert(catalog[root .. "Explore Kalimdor"])
local teldrassil = kalimdor.steps[1]
assert(teldrassil.condition_visible(), "Unexplored Teldrassil should be shown")
local darnassus, goal = 85, nil
for _, g in ipairs(teldrassil.goals) do
	if g.text and g.text:find("Darnassus") then goal = g end
end
assert(goal and goal.condition_complete, "Darnassus goal needs a completion check")
assert(not goal.condition_complete(), "Darnassus starts unexplored")
assert(goal.condition_visible and goal.condition_visible(), "Unexplored Darnassus is listed")
explored[darnassus] = true
assert(goal.condition_complete(), "Explored Darnassus should complete its goal")
assert(not goal.condition_visible(), "Explored Darnassus drops off the list, so the arrow skips it")
assert(teldrassil.condition_visible(), "Other Teldrassil areas are still missing")
for _, asset in ipairs(criteria[842]) do explored[asset] = true end
assert(not teldrassil.condition_visible(), "A fully explored zone is skipped")
explored = {}
earned[842] = true
assert(not teldrassil.condition_visible(), "An earned zone achievement is skipped")
assert(viewer.ForeverExplored(842, 999999) == false, "Unknown overlays never count as explored")

local azeroth = assert(catalog[root .. "Explore Azeroth (Legacy: Explorer)"])
-- The parser adds one closing step per guide: intro + both continents (without their closers) + final.
assert(#azeroth.steps == #kalimdor.steps + #catalog[root .. "Explore Eastern Kingdoms"].steps + 1)
print(("%d guides, %d steps, %d zones, %d areas parsed"):format(#ordered, steps, zoneCount, areaCount))

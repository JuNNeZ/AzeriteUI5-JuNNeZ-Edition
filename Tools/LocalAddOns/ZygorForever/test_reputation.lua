-- Parse both factions with the installed Forever viewer, outside WoW.
-- lua test_reputation.lua <ZygorGuidesViewerForever folder> <ZygorForeverReputation folder>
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
	instantQuests = {},
	mentionedQuests = {},
	db = { profile = {}, char = {} },
	QuestDB = { MaybeSkipThisGoal = noOp },
	recentlyStickiedGoals = {},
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
COLOR_COUNT = tostring
strtrim = function(value) return value:match("^%s*(.-)%s*$") end
strsplit = function(separator, value)
	local result = {}
	for field in (value .. separator):gmatch("(.-)" .. separator) do
		result[#result + 1] = field
	end
	return unpack(result)
end

local maps = {
	["Mulgore"] = 1412, ["The Barrens"] = 1413, ["Alterac Mountains"] = 1416, ["Arathi Highlands"] = 1417,
	["Badlands"] = 1418, ["Tirisfal Glades"] = 1420, ["Western Plaguelands"] = 1422, ["Eastern Plaguelands"] = 1423,
	["Hillsbrad Foothills"] = 1424,
	["The Hinterlands"] = 1425, ["Searing Gorge"] = 1427, ["Elwynn Forest"] = 1429, ["Redridge Mountains"] = 1433,
	["Stranglethorn Vale"] = 1434, ["Ashenvale"] = 1440, ["Desolace"] = 1443, ["Feralas"] = 1444, ["Tanaris"] = 1446,
	["Azshara"] = 1447, ["Felwood"] = 1448, ["Un'Goro Crater"] = 1449, ["Silithus"] = 1451, ["Winterspring"] = 1452,
	["Stormwind City"] = 1453, ["Orgrimmar"] = 1454, ["Ironforge"] = 1455, ["Thunder Bluff"] = 1456,
	["Darnassus"] = 1457, ["Undercity"] = 1458, ["Mount Hyjal"] = 2482, ["Zephras Isle"] = 2521, ["Riverglades"] = 2548,
	["Shen'dralas"] = 2652,
}
local rover = {
	data = { MapIDsByName = maps },
	GetMapByNameFloor = function(_, name, floor) return assert(maps[name], name), floor end,
}
function LibStub() return rover end
assert(loadfile(viewerPath .. "/Parser.lua"))("ZygorGuidesViewerForever", zgv)
assert(loadfile(viewerPath .. "/Goal.lua"))("ZygorGuidesViewerForever", zgv)
assert(loadfile(viewerPath .. "/Step.lua"))("ZygorGuidesViewerForever", zgv)
local env = zgv.Parser.ConditionEnv
env._Update = noOp
local standings, points, quests, bags, activeQuests = {}, {}, {}, {}, {}
local bank, savedBank = {}, {}
local diplomat, pendingRank = 0, 0
local rankStarts = { -42000, -6000, -3000, 0, 3000, 9000, 21000, 42000 }
C_Reputation = { GetFactionDataByID = function(id)
	local rank = standings[id]
	return rank and { reaction = rank, currentStanding = rankStarts[rank] + (points[id] or 0) }
end }
C_Item = { GetItemCount = function(id, includeBank)
	return (bags[id] or 0) + (includeBank and (bank[id] or 0) or 0)
end }
C_Traits = {
	GetConfigIDByTreeID = function(tree) assert(tree == 1189) return 7 end,
	GetNodeInfo = function(config, node)
		assert(config == 7 and node == 110314)
		return { activeRank = diplomat, currentRank = pendingRank }
	end,
}
env.completedq = function(id) return quests[id] or false end
env.haveq = function(id) return activeQuests[id] or false end
env.repval = function(id, rank)
	local standing = standings[id] or 0
	if standing < rank then return -99999 end
	if standing > rank then return 99999 end
	return points[id] or 0
end
env.Neutral = 4
env.level = 60

local files = {"Routes.lua", "Classic.lua", "Forever.lua", "Other.lua"}
local scripts = {}
for index, file in ipairs(files) do scripts[index] = assert(loadfile(guidePath .. "/" .. file)) end
local function budgetText(goal, ...)
	assert(goal.force_nocomplete and goal.countexpr, "Estimate should be a passive goal")
	local text = goal:GetText()
	for _, needle in ipairs({ ... }) do
		assert(text:find(needle, 1, true), ("Expected %q in budget:\n%s"):format(needle, text))
	end
	return text
end

local combined, budgetRoutes, stepCount, routeCount, waypointCount, budgetCount = {}, {}, 0, 0, 0, 0
for _, side in ipairs({"Alliance", "Horde"}) do
	local catalog = {}
	local events, refresh, updates = {}, nil, 0
	local knownBank = false
	function UnitFactionGroup() return side end
	ZygorGuidesViewer = {
		AddEventHandler = function(_, event, handler) events[event] = handler end,
		ScheduleTimer = function(_, callback) refresh = callback return 1 end,
		UpdateFrame = function() updates = updates + 1 end,
		Inventory = {
			Bankdata = {},
			BankSummary = {},
			CharacterBankKnown = function() return knownBank end,
			CountBank = function(_, id) return savedBank[id] or 0 end,
		},
		RegisterGuide = function(_, title, metadata, script)
			local name = assert(title:match("([^\\]+)$"))
			assert(not catalog[name], title)
			catalog[name] = { title = title, headerdata = metadata, rawdata = script, type = "Reputation Guides" }
			combined[name] = true
		end,
	}
	local ns = {}
	for _, script in ipairs(scripts) do script("ZygorForeverReputation", ns) end
	for name, guide in pairs(catalog) do
		local parsed, reason, line, _, context = zgv.Parser:ParseEntry(guide, true)
		assert(parsed, ("%s, line %s: %s\n%s"):format(name, tostring(line), tostring(reason), tostring(context)))
		routeCount = routeCount + 1
		stepCount = stepCount + #guide.steps
		for _, step in ipairs(guide.steps) do
			if step.condition_visible then step.condition_visible() end
			for _, goal in ipairs(step.goals) do
				if goal.condition_visible then goal.condition_visible() end
				if goal.condition_complete then goal.condition_complete() end
				if goal.countexpr then
					budgetCount = budgetCount + 1
					budgetRoutes[name] = true
					budgetText(goal, "reputation data unavailable")
				end
				if goal.x then
					assert(goal.x > 0 and goal.x < 1 and goal.y > 0 and goal.y < 1, name .. " waypoint out of range")
					waypointCount = waypointCount + 1
				end
			end
		end
	end
	if side == "Alliance" then
		assert(catalog["High Order"] and catalog["Wintersaber Trainers"] and catalog["Theramore Expeditionary Force"])
		assert(not (catalog["Windshapers"] or catalog["Ravasaur Trainers"] or catalog["Darkspear Raiders"]))
	else
		assert(catalog["Windshapers"] and catalog["Ravasaur Trainers"] and catalog["Darkspear Raiders"])
		assert(not (catalog["High Order"] or catalog["Wintersaber Trainers"] or catalog["Theramore Expeditionary Force"]))
	end

	local watchers = catalog["The Watchers"].steps
	standings[2819] = 4
	bags[275985] = 1
	assert(watchers[1].condition_visible() and not watchers[1].goals[1].condition_complete(), "Trash until Friendly")
	assert(not watchers[2].condition_visible(), "Save the statuette until Friendly")
	standings[2819] = 5
	assert(not watchers[1].condition_visible() and watchers[1].goals[1].condition_complete(), "Trash hides at Friendly")
	assert(watchers[2].condition_visible() and watchers[3].condition_visible(), "Hand in the statuette and start killing bosses")
	bags[275985] = nil
	assert(not watchers[2].condition_visible() and watchers[3].condition_visible(), "Boss phase works without a statuette")
	activeQuests[97267] = true
	standings[2819] = 6
	assert(watchers[2].condition_visible() and not watchers[3].condition_visible() and watchers[4].condition_visible(),
		"At Honored, retain an active statuette turn-in and move to full clears")
	quests[97267] = true
	assert(not watchers[2].condition_visible(), "Completed statuette skips its turn-in")
	activeQuests[97267], quests[97267] = nil, nil
	standings[2819] = nil

	local burrow = catalog["Barkskin Burrow"].steps
	local barkskin = burrow[8]
	local farm, handin = barkskin.goals[1], barkskin.goals[2]
	local withdraw, estimate = barkskin.goals[3], barkskin.goals[5]
	assert(burrow[1].condition_visible() and not farm.condition_visible(), "Balance Through Strength unlocks beads")
	quests[93952] = true
	assert(not burrow[1].condition_visible() and burrow[2].condition_visible(), "Early quests skip on completion")
	standings[2747] = 3
	assert(burrow[4].condition_visible() and not burrow[5].condition_visible(), "Use beads to reach Neutral")
	standings[2747] = 4
	assert(not burrow[4].condition_visible() and burrow[5].condition_visible() and not burrow[7].condition_visible(),
		"Neutral unlocks Barkskin Beginnings")
	standings[2747] = 5
	assert(not burrow[6].condition_visible() and burrow[7].condition_visible(), "Friendly unlocks Burrow Bonding")
	quests[94504], quests[96666] = true, true
	assert(not burrow[5].condition_visible() and not burrow[7].condition_visible(), "Rank quests stay hidden once done")
	assert(farm.x and handin.x and farm.condition_visible() and not handin.condition_visible(), "Farm waypoint with empty bags")
	bags[263439] = 8
	assert(handin.condition_visible() and not farm.condition_visible(), "Turn-in waypoint with one batch")
	assert(not handin.condition_complete(), "One batch does not complete the reputation grind")
	bags[263439] = nil
	assert(farm.condition_visible(), "Back to the farm after spending your last batch")
	standings[2747], points[2747], bags[263439] = 7, 19360, 6
	pendingRank = 5
	budgetText(estimate, "~11 turn-ins to Exalted", "Diplomat +0%", "88 needed", "Bags 6, bank unknown", "up to 82 more")
	diplomat = 5
	knownBank, savedBank[263439] = true, 18
	assert(withdraw.condition_visible() and not farm.condition_visible() and not handin.condition_visible(),
		"A saved bank batch replaces the farm stop")
	budgetText(estimate, "~10 turn-ins to Exalted", "165 per turn-in", "Diplomat +10%",
		"80 needed", "Bags 6, bank 18 (saved), withdraw 18, 56 more", "0 ready in bags, 3 more", "7 still to gather")
	ZygorGuidesViewer.CurrentGuide = catalog["Barkskin Burrow"]
	bank[263439] = 18
	events.BANKFRAME_OPENED("BANKFRAME_OPENED")
	events.TRAIT_CONFIG_UPDATED("TRAIT_CONFIG_UPDATED")
	refresh()
	assert(updates == 1, "Bank and talent changes coalesce into one viewer refresh")
	budgetText(estimate, "Bags 6, bank 18, withdraw 18, 56 more")
	bags[263439], bank[263439] = 14, 10
	events.BAG_UPDATE_DELAYED("BAG_UPDATE_DELAYED")
	refresh()
	assert(updates == 2 and handin.condition_visible() and not withdraw.condition_visible(),
		"Moving beads to bags refreshes the frame and resumes the turn-in")
	budgetText(estimate, "Bags 14, bank 10, withdraw 10, 56 more", "1 ready in bags, 2 more")
	bags[263439], points[2747] = 6, 19525
	budgetText(estimate, "~9 turn-ins to Exalted", "72 needed", "Bags 6, bank 10, withdraw 10, 56 more")
	bank[263439] = nil
	budgetText(estimate, "bank 0, 66 more")
	ZygorGuidesViewer.CurrentGuide = nil
	events.BANKFRAME_CLOSED("BANKFRAME_CLOSED")
	knownBank, savedBank[263439], bags[263439], points[2747] = false, nil, nil, nil
	diplomat, pendingRank = 0, 0
	standings[2747] = 8
	assert(not barkskin.condition_visible() and not farm.condition_visible() and not handin.condition_visible(), "Old waypoints hide at Exalted")
	assert(farm.condition_complete() and handin.condition_complete(), "Repeatables complete on the live standing")
	assert(not estimate.condition_visible(), "Estimate hides when the target is reached")
	standings[2747] = nil
	quests[93952], quests[94504], quests[96666] = nil, nil, nil

	local timbermaw = catalog["Timbermaw Hold"].steps
	standings[576] = 7
	assert(timbermaw[2].condition_visible() and not timbermaw[5].condition_visible(), "Revered alone does not unlock Legashi Horns")
	quests[86746] = true
	assert(not timbermaw[2].condition_visible() and timbermaw[5].condition_visible(), "The Legashi Threat unlocks the horn farm")
	quests[86746], standings[576] = nil, nil

	local nightclaw = catalog["Nightclaw Druids"].steps
	assert(nightclaw[1].condition_visible() and not nightclaw[4].condition_visible(), "Start with the Nightclaw breadcrumb")
	activeQuests[94493] = true
	assert(not nightclaw[1].condition_visible() and nightclaw[2].condition_visible(), "Use the alternate quest already in the log")
	activeQuests[94493], quests[94493] = nil, true
	assert(not nightclaw[1].condition_visible() and nightclaw[3].condition_visible(), "Either breadcrumb leads to the first ear quest")
	quests[93165] = true
	assert(not nightclaw[3].condition_visible() and nightclaw[4].condition_visible(), "Only the first ear turn-in unlocks the repeatable")
	quests[94493], quests[93165] = nil, nil

	local gelkis = catalog["Gelkis Clan Centaur"].steps
	local friendship = side == "Alliance" and 93227 or 94873
	local otherFriendship = side == "Alliance" and 94873 or 93227
	assert(gelkis[1].goals[1].x == (side == "Alliance" and 0.6666 or 0.5629), "Use the right faction's centaur breadcrumb hub")
	standings[92] = 6
	quests[otherFriendship] = true
	assert(gelkis[3].condition_visible() and not gelkis[8].condition_visible(), "Honored and the other side's quest do not unlock Economic Warfare")
	quests[friendship] = true
	assert(not gelkis[3].condition_visible() and gelkis[6].condition_visible() and gelkis[8].condition_visible(),
		"Buying Friendship unlocks the right player's route, including the Valley of Bones chain before the grind")
	quests[93034] = true
	assert(not gelkis[6].condition_visible() and gelkis[7].condition_visible(), "Skip only the completed Valley of Bones breadcrumb")
	quests[friendship], quests[otherFriendship], quests[93034], standings[92] = nil, nil, nil, nil

	local repName = side == "Alliance" and "Kirin Tor" or "Earthen Ring"
	local moteQuest = side == "Alliance" and 96603 or 98477
	local motes = catalog[repName].steps
	local intro = side == "Alliance" and 5 or 3
	assert(motes[intro].condition_visible() and not motes[intro + 1].condition_visible(), "First Unstable Magic required before repeatable")
	if side == "Alliance" then
		assert(motes[2].condition_visible() and motes[3].condition_visible() and motes[4].condition_visible(),
			"Past Due, A Taste of Home and The Orphan are offered before the first mote turn-in")
		quests[96800] = true
		assert(not motes[2].condition_visible() and motes[3].condition_visible(), "Skip only a completed capped quest")
		quests[96800] = nil
	else
		assert(not motes[1].condition_visible(), "Windshaper's Wrath requires a class and race match")
		env.Undead, env.Paladin = true, true
		assert(motes[1].condition_visible(), "Undead Paladins are offered the capped quest")
	end
	quests[moteQuest] = true
	assert(not motes[intro].condition_visible() and motes[intro + 1].condition_visible(), "Turn-in unlocks the repeatable for the correct faction")
	local repID = side == "Alliance" and 2740 or 2787
	standings[repID], points[repID] = 5, 5999
	budgetText(motes[intro + 1].goals[5], "~1 turn-ins to Honored", "1 rep left", "5 needed")
	points[repID] = nil
	standings[repID] = 6
	assert(not motes[intro + 1].condition_visible() and motes[intro + 2].condition_visible(),
		"At Honored, stop the mote exchange and offer the quests with a higher limit")
	if side == "Alliance" then
		for i = 2, 4 do assert(not motes[i].condition_visible(), "Capped Kirin Tor quest hides at Honored") end
	else
		assert(not motes[1].condition_visible(), "Windshaper's Wrath hides at Honored even on the correct class")
		env.Undead, env.Paladin = nil, nil
		points[2787] = 3500
		assert(not motes[intro + 2].condition_visible(), "Earthen Ring quest sweep hides at the faction cap")
		points[2787] = nil
	end
	quests[moteQuest], standings[repID] = nil, nil

	for _, sample in ipairs({
		{ "Argent Dawn", 529, 5 },
		{ "Ravenholdt", 349, 1 },
	}) do
		local name, id, index = unpack(sample)
		local killPhase = catalog[name].steps[index]
		standings[id], points[id] = 6, 11998
		assert(killPhase.condition_visible() and not killPhase.goals[1].condition_complete(), name .. " still farms below the cap")
		points[id] = 11999
		assert(not killPhase.condition_visible() and killPhase.goals[1].condition_complete(), name .. " switches at exactly 11,999 Honored")
		standings[id], points[id] = 7, 0
		assert(not killPhase.condition_visible(), name .. " stays past the cap at Revered")
		standings[id], points[id] = nil, nil
	end

	local faire = catalog["Darkmoon Faire"].steps
	standings[909] = 4
	for tier, cutoff in ipairs({500, 1100, 1700, 2500}) do
		points[909] = cutoff - 1
		assert(faire[tier + 1].condition_visible(), "Darkmoon material tier still available before its cutoff")
		points[909] = cutoff
		assert(not faire[tier + 1].condition_visible(), "Darkmoon material tier hides at its cutoff")
	end
	standings[909], points[909] = 5, 5998
	assert(faire[6].condition_visible(), "High-tier Darkmoon material check still offered below the ceiling")
	points[909] = 5999
	assert(not faire[6].condition_visible() and faire[7].condition_visible(), "Decks remain after the Darkmoon material ceiling")
	standings[909], points[909] = 7, 20400
	bags[19228], bank[19267], bank[19277] = 1, 1, 2
	budgetText(faire[7].goals[5], "~4 turn-ins", "4 needed", "Bags 1, bank 3+, withdraw 3, 0 more")
	bags[19228], bank[19267], bank[19277] = nil, nil, nil
	standings[909], points[909] = nil, nil

	local mountID, mount, firstMeat, secondMeat = 589, "Wintersaber Trainers", 12622, 12623
	if side == "Horde" then mountID, mount, firstMeat, secondMeat = 630, "Ravasaur Trainers", 264360, 264361 end
	standings[mountID], points[mountID], bags[firstMeat], bank[secondMeat] = 4, 1400, 10, 5
	local provisions = catalog[mount].steps[1].goals[4]
	budgetText(provisions, "~2 turn-ins to 1500 into Neutral", "Bags 10, bank unknown, 0 more",
		"Bags 0, bank 5, withdraw 5, 5 more", "0 ready in bags, 1 more", "up to 1 still to gather")
	standings[mountID], points[mountID], bags[firstMeat], bank[secondMeat] = nil, nil, nil, nil

	local hyjal = catalog["Guardians of Hyjal"].steps
	standings[2765] = 4
	assert(hyjal[2].condition_visible(), "Use Hyjal trash before early quest turn-ins")
	standings[2765] = 5
	assert(not hyjal[2].condition_visible() and hyjal[3].condition_visible(), "At Friendly, skip Hyjal trash and keep the quest chain")
	standings[2765] = nil

	local cityName, firstQuest = side == "Alliance" and "Stormwind" or "Orgrimmar", side == "Alliance" and 7791 or 7826
	local city = catalog[cityName].steps
	assert(city[3].condition_visible(), "Incomplete Wool donation visible")
	quests[firstQuest] = true
	assert(not city[3].condition_visible() and not city[4].condition_visible(), "Completed donation and heading disappear")
	quests[firstQuest] = nil

	local tradeName, label = side == "Alliance" and "Azeroth Commerce Authority" or "Durotar Supply and Logistics",
		side == "Alliance" and 98247 or 98248
	local trade = catalog[tradeName].steps
	assert(trade[1].condition_visible(), "First trade introduction should start incomplete")
	quests[label] = true
	assert(trade[1].goals[1].condition_complete() and not trade[1].condition_visible(), "Shipping Label completion moves the player on")
	assert(trade[2].condition_visible(), "You're Hired becomes the next incomplete quest")
	quests[label] = nil
end

local count = 0
for _ in pairs(combined) do count = count + 1 end
local budgetRouteCount = 0
for _ in pairs(budgetRoutes) do budgetRouteCount = budgetRouteCount + 1 end
assert(count == 56, "Expected 56 distinct faction entries, got " .. count)
assert(not ZygorGuidesViewer.ForeverRepAtLeast(99999, 8), "Unavailable faction must not be completed")
function GetFactionInfoByID(id) if id == 72 then return "Stormwind", "", 8 end end
assert(ZygorGuidesViewer.ForeverRepAtLeast(72, 8), "Legacy reputation API fallback")
print(("%d distinct entries, %d faction registrations, %d steps and %d waypoints parsed"):format(count, routeCount, stepCount, waypointCount))
print(("%d live estimate goals across %d distinct faction entries rendered"):format(budgetCount, budgetRouteCount))

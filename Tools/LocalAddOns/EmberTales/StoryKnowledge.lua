local _, ns = ...

-- Quest IDs are character completion flags. Zones use UiMap IDs. Instances
-- use the map ID returned by GetInstanceInfo, not the dungeon journal ID.
-- "memory" is reserved for an errand the first-person script actually recalls.
ns.StoryKnowledge = {
	hyjal = { quests = { 89473 }, questName = "The Well of Eternity" },
	hyjal_accord = { quests = { 89473 }, questName = "The Well of Eternity" },
	westfall = { quests = { 135, 142 }, questName = "The Defias Brotherhood",
		zone = 1436, zoneName = "Westfall", instance = 36, instanceName = "The Deadmines" },
	lordaeron = { zone = 1458, zoneName = "Undercity" },
	stalvan = { quests = { 68, 74 }, questName = "The Legend of Stalvan", zone = 1431, zoneName = "Duskwood" },
	thandol = { quests = { 631, 633 }, questName = "The Thandol Span", zone = 1437, zoneName = "Wetlands" },
	anilia = { quests = { 1032 }, questName = "Satyr Slaying!", voice = "memory",
		zone = 1440, zoneName = "Ashenvale" },
	woodwyrd = { quests = { 93594 }, questName = "Word of the Woods", voice = "memory" },
	dartol_rod = { quests = { 1046 }, questName = "Raene's Cleansing", voice = "memory",
		zone = 1440, zoneName = "Ashenvale" },
	billy_pie = { quests = { 86 }, questName = "Pie for Billy", voice = "memory",
		zone = 1429, zoneName = "Elwynn Forest" },
	mornbrew = { quests = { 3364 }, questName = "Scalding Mornbrew Delivery", voice = "memory",
		zone = 1426, zoneName = "Dun Morogh" },
	marsh_gas = { quests = { 96063 }, questName = "Gaseous Gold", voice = "memory" },
	bear_nappy = { quests = { 1003 }, questName = "Buzzbox 525", zone = 1439, zoneName = "Darkshore" },
	wetlands_crates = { quests = { 286 }, questName = "Return the Statuette", voice = "memory",
		zone = 1437, zoneName = "Wetlands" },
	duskwood_supper = { quests = { 240 }, questName = "Return to Jitters", voice = "memory",
		zone = 1431, zoneName = "Duskwood" },
	rolled_satchel = { quests = { 79976 }, questName = "This Must Be the Place",
		zone = 1424, zoneName = "Hillsbrad Foothills" },
	cat_rafters = { zone = 1450, zoneName = "Moonglade" },
	first_patient = { zone = 1440, zoneName = "Ashenvale" },
	listening_tree = { zone = 1440, zoneName = "Ashenvale" },
	first_lesson = { zone = 1440, zoneName = "Ashenvale" },
	bear_lesson = { quests = { 5929 }, questName = "Great Bear Spirit", voice = "memory",
		zone = 1450, zoneName = "Moonglade" },
	shore_light = { zone = 1439, zoneName = "Darkshore" },
	spare_seat = { zone = 1413, zoneName = "The Barrens" },
	tin_cup_rain = { zone = 1437, zoneName = "Wetlands" },
	magni_memorial = { quests = { 700 }, questName = "A King's Tribute", voice = "memory",
		zone = 1455, zoneName = "Ironforge" },
	cairne_horn = { quests = { 776 }, questName = "Rites of the Earthmother",
		zone = 1450, zoneName = "Moonglade" },
	tyrande_ring = { quests = { 2972 }, questName = "Doling Justice", voice = "memory",
		zone = 1457, zoneName = "Darnassus" },
	tirion_portrait = { quests = { 5848 }, questName = "Of Love and Family", voice = "memory",
		instance = 329, instanceName = "Stratholme" },
	war2_khadgar_portal = { zone = 1453, zoneName = "Stormwind" },
	war1_boats = { zone = 1453, zoneName = "Stormwind" },
	war3_cenarius = { zone = 1440, zoneName = "Ashenvale" },
	borrowed_needle = { zone = 1418, zoneName = "Badlands" },
	snow_tracks = { zone = 1452, zoneName = "Winterspring" },
	moonwell_fall = { zone = 1440, zoneName = "Ashenvale" },
	seal_shore = { zone = 1450, zoneName = "Moonglade" },
	fable_owl = { zone = 1440, zoneName = "Ashenvale" },
	fable_wisp = { zone = 1440, zoneName = "Ashenvale" },
	fable_stag = { zone = 1440, zoneName = "Ashenvale" },
}

for _, story in ipairs(ns.stories) do
	if story.dungeon then
		ns.StoryKnowledge[story.id] = {
			dungeon = story.dungeon, voice = "memory",
			quests = { story.dungeonQuest }, questName = story.dungeonQuestName
		}
	end
end

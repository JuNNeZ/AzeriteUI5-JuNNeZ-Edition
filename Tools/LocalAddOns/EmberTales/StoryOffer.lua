local _, ns = ...

local Offer = {}
ns.StoryOffer = Offer

local ordinal = { first = 1, second = 2, third = 3 }
local commonWords = { story = true, tale = true, about = true, there = true, that = true, with = true }
-- Each hook is short enough to say aloud or use as an answer.
local topics = {
	hyjal = { "the night Hyjal burned", "Hyjal" },
	westfall = { "the red scarves in Westfall", "scarves" },
	lordaeron = { "what lies under Lordaeron", "Lordaeron" },
	stalvan = { "a schoolmaster's trail through Duskwood", "schoolmaster" },
	thandol = { "the bridge at Thandol Span", "bridge" },
	anilia = { "the name Anilia left behind", "Anilia" },
	woodwyrd = { "a treant who stood still for birds", "treant" },
	dartol_rod = { "a furbolg who looked familiar", "furbolg" },
	billy_pie = { "a boy who bargained for a pie", "pie" },
	mornbrew = { "a race to Anvilmar with hot ale", "ale" },
	marsh_gas = { "what someone wanted with marsh gas", "gas" },
	bear_nappy = { "what a dwarf wanted with twelve scalps", "scalps" },
	wetlands_crates = { "a king packed in a barrel", "barrel" },
	duskwood_supper = { "the supper we brought Jitters", "supper" },
	rolled_satchel = { "a very long walk for a nap", "nap" },
	princess_pig = { "a pig called Princess", "Princess" },
	kerlonian_sleeper = { "a druid who kept falling asleep", "horn" },
	gammerita_photo = { "a picture of an angry turtle", "Gammerita" },
	deeprun_rats = { "five rats and a flute", "rats" },
	mankrik_wife = { "what Mankrik asks every traveller", "Mankrik" },
	winna_kitten = { "a kitten taken to Constellas", "kitten" },
	hogger_bounty = { "the gnoll everyone warned me about", "Hogger" },
	althalaxx_watch = { "a watcher at the Tower of Althalaxx", "tower" },
	kodo_roundup = { "a goblin device for old kodos", "Kombobulator" },
	dorius_letter = { "the letter a dwarf dropped", "letter" },
	taelan_dreams = { "Taelan Fordring's last road", "Taelan" },
	alther_lockbox = { "a lockbox at Alther's Mill", "lockbox" },
	shore_light = { "a light someone left on the shore", "shore" },
	spare_seat = { "the seat we left free by the fire", "seat" },
	tin_cup_rain = { "what happened when the rain came down", "rain" },
	borrowed_needle = { "a needle I still owe someone", "needle" },
	snow_tracks = { "the tracks I followed in the snow", "tracks" },
	kodo_crossing = { "a kodo who knew better than the map", "kodo" },
	gadgetzan_water = { "the free cup of water in Gadgetzan", "water" },
	blank_corner = { "a map with one corner left empty", "map" },
	hyjal_accord = { "the road both camps took at Hyjal", "camps" },
	magni_memorial = { "the stone Magni asked for", "Magni" },
	cairne_horn = { "what Cairne sent after the horn", "Cairne" },
	tyrande_ring = { "a ring that made its way to Tyrande", "ring" },
	tirion_portrait = { "a portrait someone hid in Stratholme", "portrait" },
	illidan_freed = { "the night Illidan walked free", "Illidan" },
	arthas_home = { "the day Prince Arthas came home", "Arthas" },
	cat_rafters = { "a cat who wouldn't come down", "cat" },
	first_patient = { "a patient who wanted to be left alone", "patient" },
	boot_seed = { "what was growing in my boot", "seed" },
	listening_tree = { "a tree I couldn't hear", "tree" },
	first_lesson = { "my teacher's bad knee", "knee" },
	bear_lesson = { "a bear who made me wait", "bear" },
	moonwell_fall = { "the night I fell into a moonwell", "moonwell" },
	seal_shore = { "learning to breathe in a lake", "lake" },
	lantern_song = { "my mother's lantern song", "lantern" },
	wolf_shape = { "the wolf I tried to become", "wolf" },
	fable_owl = { "why the owl asks who", "owl" },
	fable_wisp = { "a wisp who wanted a name", "wisp" },
	fable_stag = { "why the white stag walks at dusk", "stag" },
	fable_turtle = { "why the turtle carries its home", "turtle" },
	fable_moth = { "a moth who loved the moon", "moth" },
	fable_river = { "a river that kept every stone", "river" },
	war1_medivh = { "the last delivery to Karazhan", "Karazhan" },
	war2_alleria = { "Alleria and a crossing gone wrong", "Alleria" },
	war2_khadgar_portal = { "Khadgar and the road through the Portal", "Khadgar" },
	war3_rexxar_baine = { "the day Rexxar brought Baine home", "Baine" },
	rexxar_theramore = { "what they called Rexxar in Theramore", "Theramore" },
	war3_barrow = { "a light deep inside a barrow", "barrow" },
	war3_cenarius = { "the grove after Cenarius fell", "Cenarius" },
	war1_boats = { "who got on the last boats from Stormwind", "boats" },
	war2_banner = { "the banner at Blackrock", "banner" },
	dungeon_ragefire = { "the heat under Orgrimmar", "Ragefire" },
	dungeon_thanes = { "the old tombs under Ironforge", "Thanes" },
	dungeon_ruins = { "the streets above Undercity", "Ruins" },
	dungeon_caverns = { "what woke up in the Wailing Caverns", "caverns" },
	dungeon_deadmines = { "the ship under Moonbrook", "ship" },
	dungeon_shadowfang = { "what I heard about Arugal's keep", "Arugal" },
	dungeon_stockade = { "the riot under Stormwind", "riot" },
	dungeon_wetlands = { "what moved in the mist above the dig", "dig" },
	dungeon_blackfathom = { "the flooded temple at Blackfathom", "temple" },
	dungeon_gnomeregan = { "the machines that kept running", "machines" },
	dungeon_dalaran = { "what was loose in Dalaran", "Dalaran" },
	dungeon_kraul = { "the thorns in Razorfen Kraul", "thorns" },
	dungeon_scarlet_graveyard = { "a quiet moment among Scarlet graves", "graves" },
	dungeon_scarlet_library = { "the Scarlet library", "library" },
	dungeon_scarlet_armory = { "what happened after Herod fell", "Herod" },
	dungeon_scarlet_cathedral = { "the commander who got back up", "commander" },
	dungeon_drowned_city = { "the storm over the Drowned City", "storm" }
}
local perspectiveTopics = {
	dungeon_stockade = { memory = { "ten red bandanas and a prison riot", "bandanas" } },
	dungeon_drowned_city = {
		memory = { "the four tablets Dibbs wanted", "tablets" },
		hordeQuest = { "the four tablets Kin'weelay wanted", "tablets" },
		book = { "the troll who stood against the sea", "sea" }
	},
	dungeon_scarlet_library = { book = { "a book about the plague in Lordaeron", "plague" } }
}

local function Topic(choice)
	local variants = perspectiveTopics[choice.story.id]
	return (variants and variants[choice.voice]) or topics[choice.story.id] or choice.story.topic
		or { choice.story.title }
end

--- Returns { spoken hook, one-word cue } for a choice; player stories fall back to the title.
Offer.Topic = Topic

local function Words(text)
	return text:lower():gsub("[^%w]+", " "):match("^%s*(.-)%s*$")
end

function Offer.Match(choices, message)
	if #message > 240 or message:find("|", 1, true) then return end
	local words = Words(message):gsub("^please ", ""):gsub(" please$", "")
	local index = tonumber(words:match("^([1-3])$") or words:match("^option ([1-3])$")
		or words:match("^number ([1-3])$"))
	if not index then
		index = ordinal[words] or ordinal[words:match("^the (%a+) one$")]
	end
	if index then
		return choices[index] and index or nil
	end

	local exact, reference
	local padded = " " .. words .. " "
	if padded:find(" not ", 1, true) or padded:find(" don t ", 1, true) then return end
	local request = words:match("^the one ") or words:match("^the .+ one$")
		or words:match("^tell ") or words:match("^let s hear ") or words:match("^i d .- hear ")
	local short = #words >= 4 and not words:find(" ", 1, true) and not commonWords[words]
	for position, choice in ipairs(choices) do
		local title = Words(choice.story.title)
		local topic = Topic(choice)
		local cue = topic[2] and Words(topic[2])
		if title == words then return position end
		local dungeon = choice.story.dungeon and Words(choice.story.dungeon):gsub("^the ", "")
		if padded:find(" " .. title .. " ", 1, true) or words == Words(topic[1])
			or (dungeon and words:gsub("^the ", "") == dungeon)
			or (cue and (words == cue or (request and padded:find(" " .. cue .. " ", 1, true)))) then
			if exact then return end
			exact = position
		elseif short and (" " .. title .. " "):find(padded, 1, true) then
			if reference then
				short, reference = false, nil
			else
				reference = position
			end
		end
	end
	return exact or reference or nil
end

function Offer.Prompt(choices, away)
	local parts = {}
	for index, choice in ipairs(choices) do parts[index] = Topic(choice)[1] end
	if #parts == 1 then
		return "I've got a story about " .. parts[1] .. ", if you'd like to hear it."
	end
	local opening = away and "While we're waiting, I could tell you about " or "I could tell you about "
	local last = table.remove(parts)
	local separator = #parts == 2 and ", or " or " or "
	return opening .. table.concat(parts, ", ") .. separator .. last .. ". What are you in the mood for?"
end

local _, ns = ...

local CharacterVoice = {}
ns.CharacterVoice = CharacterVoice

local function ReadName(value)
	if (not issecretvalue or not issecretvalue(value)) and type(value) == "string" then
		return value
	end
end

function CharacterVoice.Faction()
	local faction = UnitFactionGroup and ReadName(UnitFactionGroup("player"))
	if faction == "Alliance" or faction == "Horde" then return faction end
end

function CharacterVoice.Read()
	local race, class
	if UnitRace then
		local _, token = UnitRace("player")
		race = ReadName(token)
	end
	if UnitClass then
		local _, token = UnitClass("player")
		class = ReadName(token)
	end
	return { faction = CharacterVoice.Faction(), race = race, class = class }
end

local factionLines = {
	dungeon_stockade = {
		Alliance = "It felt strange to have trouble so close to a corner of Stormwind I'd walked past in daylight.",
		Horde = "I was in Stormwind as a stranger and knew how unwelcome I'd be if anybody came looking."
	},
	dungeon_ragefire = {
		Alliance = "Getting below the streets of Orgrimmar was a story in itself.",
		Horde = "I'd heard rumours about what was going on under the city. Nobody had mentioned the heat."
	},
	dungeon_ruins = {
		Alliance = "I wasn't sure how welcome we'd be if anyone saw us coming from the road.",
		Horde = "I'd heard the Forsaken speak of reclaiming these streets. I could see why that meant more than driving somebody out."
	},
	dungeon_thanes = {
		Alliance = "Above us was a city I'd expected to know better than I did.",
		Horde = "I had far less trouble finding the tombs than getting into Ironforge."
	},
	dungeon_dalaran = {
		Alliance = "I thought of the trouble the people in Southshore had gone to just to get us that far.",
		Horde = "I remembered how much time the mages around Tarren Mill had spent trying to make sense of the city."
	},
	dungeon_drowned_city = {
		Alliance = "I'd heard the rumours all the way up the coast. I hadn't expected to walk those streets myself.",
		Horde = "Out past Grom'gol the coast had looked perfectly ordinary from the boat."
	}
}

local raceLines = {
	Human = "I found myself thinking of the people who'd known an ordinary day here.",
	Dwarf = "I kept noticing what the people who laid the stone had done with it.",
	NightElf = "I waited for my eyes to make sense of shapes I'd have noticed at once under trees.",
	Gnome = "I wondered who had first worked out the safest way through.",
	Orc = "I wanted to know which of the sounds would have carried back the way we came.",
	Scourge = "A strange quiet can be more familiar than you'd expect.",
	Tauren = "I paid attention to the weight of each footfall, especially my own.",
	Troll = "After a while I could hear which noises belonged to the place and which belonged to us."
}

local classLines = {
	WARRIOR = "I kept checking whether the others had room to move past me.",
	PALADIN = "I tried to keep track of everyone behind me, even when my attention was needed ahead.",
	HUNTER = "I was already looking for signs of where the next thing would come from.",
	ROGUE = "Every time we stopped, I checked the way back before I looked any farther ahead.",
	PRIEST = "I listened for a breath or a voice that might mean somebody needed help.",
	SHAMAN = "I took a moment to feel what the place was doing around us.",
	MAGE = "I'd been putting names to what I'd seen. It made the next thing easier to think about.",
	WARLOCK = "I paid particular attention to what was left when the noise went out of it.",
	DRUID = "I listened for the first small sound that meant the place was settling again."
}

function CharacterVoice.Color(text, performance, line)
	local profile = performance.characterVoice
	if not profile or performance.voice ~= "visit" then return text end
	local extra
	if line == performance.lines[1] then
		local faction = factionLines[performance.story.id]
		extra = faction and faction[profile.faction]
	elseif line == performance.lines[2] then
		extra = raceLines[profile.race]
	elseif line == performance.lines[3] then
		extra = classLines[profile.class]
	end
	if extra and #text + #extra < 240 then
		return text .. " " .. extra
	end
	return text
end

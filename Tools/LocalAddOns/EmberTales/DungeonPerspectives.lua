local _, ns = ...

ns.dungeonPerspectives = {
	dungeon_ragefire = { instance = 389, encounter = 2735, zone = 1454, faction = "Horde" },
	dungeon_thanes = { instance = 3065, encounter = 3496, zone = 1455, faction = "Alliance" },
	dungeon_ruins = { instance = 2999, encounter = 3354, zone = 1420, faction = "Alliance" },
	dungeon_caverns = { instance = 43, encounter = 592, zone = 1413 },
	dungeon_deadmines = { instance = 36, encounter = 2747, zone = 1436, faction = "Alliance" },
	dungeon_shadowfang = { instance = 33, encounter = 2755, zone = 1421, faction = "Horde" },
	dungeon_stockade = { instance = 34, encounter = 2760, zone = 1453, faction = "Alliance" },
	dungeon_wetlands = { instance = 2998, encounter = 3482, zone = 1437, faction = "Alliance" },
	dungeon_blackfathom = { instance = 48, encounter = 2767, zone = 1440, faction = "Alliance" },
	dungeon_gnomeregan = { instance = 90, encounter = 382, zone = 1426 },
	dungeon_dalaran = { instance = 2959, encounter = 3303, zone = 1416, faction = "Alliance" },
	dungeon_kraul = { instance = 47, encounter = 2778, zone = 1413, faction = "Alliance" },
	dungeon_scarlet_graveyard = { instance = 189, encounter = 445, zone = 1420, faction = "Horde" },
	dungeon_scarlet_library = { instance = 189, encounter = 447, zone = 1420, faction = "Alliance", book = "The Scourge of Lordaeron" },
	dungeon_scarlet_armory = { instance = 189, encounter = 448, zone = 1420, faction = "Alliance" },
	dungeon_scarlet_cathedral = { instance = 189, encounter = 450, zone = 1420, faction = "Alliance" },
	dungeon_drowned_city = { instance = 2970, encounter = 3479, zone = 1434, faction = "Alliance", book = "The Third Troll Legend" }
}

local byID = {}
for _, story in ipairs(ns.stories) do byID[story.id] = story end

local function Say(lines)
	local script = {}
	for index, line in ipairs(lines) do script[index] = { "SAY", line } end
	return script
end

local function Add(id, voice, main, short, extended)
	local story = byID["dungeon_" .. id]
	story.variants[voice] = Say(main)
	story.voiceEndings = story.voiceEndings or {}
	story.voiceEndings[voice] = { short = Say({ short }), extended = Say(extended) }
end

local function Quest(id, voice, faction, questID, name, main, short, extended)
	Add(id, voice, main, short, extended)
	local story = byID["dungeon_" .. id]
	story.factionQuests = story.factionQuests or {}
	story.factionQuests[voice] = { id = questID, name = name, faction = faction }
	local source = "https://www.wowhead.com/forever/quest=" .. questID
	story.sources[#story.sources + 1] = source
end

Quest("drowned_city", "hordeQuest", "Horde", 95775, "The Drowned City", {
	"I brought hide and charcoal from Kin'weelay to take rubbings in I'lalai. By the time I reached the city, the way in had already soaked the wrapping.",
	"The first tablet taught me to keep the hide pressed flat. At the last one I was doing it in a storm, with no spare hand to keep the rain out of my eyes.",
	"I took all four rubbings back to Grom'gol. Kin'weelay looked from one to the next, and I could see his hands shaking.",
	"I'd spent the whole trip worrying about rain. I hadn't considered what it would mean to him to see the place come back into the world."
}, "I left the rubbings in his hands and went looking for a dry place to sit.", {
	"While he read I tried to picture I'lalai without the sea at its doors.",
	"I could put houses along the streets, but I couldn't put voices in them.",
	"I wonder if reading those old words gave Kin'weelay something I couldn't get just by standing there.",
	"I would have liked to hear how he imagined the place."
})

Quest("gnomeregan", "hordeQuest", "Horde", 2841, "Rig Wars", {
	"Nogg sent me into Gnomeregan for the rig blueprints. The plans were locked in Thermaplugg's safe, so the first thing I needed was the combination.",
	"I'd imagined a lock I could work on in peace. Even after we fought Thermaplugg I kept looking over my shoulder while I opened it.",
	"The blueprints were in there. A roll of paper is an oddly quiet thing to come away with after that much noise.",
	"Nogg unrolled them in Orgrimmar. I could tell from the way he forgot I was still speaking that he'd found what he wanted."
}, "I left him to it. I was ready to spend a little while away from machines.", {
	"I would like to know what Thermaplugg first drew on that paper.",
	"Probably one little part that would do what none of his old parts could do.",
	"I've watched people lose track of a conversation over a small discovery like that.",
	"I suppose I saw it happen once more when I brought the papers to Nogg."
})

Quest("gnomeregan", "allianceQuest", "Alliance", 2929, "The Grand Betrayal", {
	"High Tinker Mekkatorque sent me into Gnomeregan to put an end to Thermaplugg. It was a hard thing to hear him ask for.",
	"Inside, the machines were still working in a city most of its people had had to leave. We found Thermaplugg deep among them.",
	"Once it was over, I tried to remember the route back as a list of ordinary rooms. I wanted something better to tell Mekkatorque than how long we'd fought.",
	"In Ironforge I told him where we'd found Thermaplugg. I was suddenly very aware of how far from home he had to hear the news."
}, "I gave him the room to take it in.", {
	"People ask afterwards whether ending a fight feels like getting something back.",
	"I think you have to be able to walk home before you can say.",
	"That day there was a great deal about Gnomeregan nobody was ready to go back to.",
	"I hope there is a different answer for the people who will return someday."
})

Quest("wetlands", "hordeQuest", "Horde", 95664, "Elder Knowledge", {
	"I carried a Titan relic out of the excavation above Whelgar's dig. It had been guarded long enough that I wanted to know who might recognise it.",
	"I took it to Elder Rise in Thunder Bluff. There were points on the way where I was tempted to put it down and let the next person worry about it.",
	"Bashana Runetotem was the one who could help. I was glad to set it down somewhere the first question was what it meant.",
	"Coming all that way to ask a question felt rather better than coming away with a relic whose only use was to prove I had been there."
}, "My hands were both glad to have the question out of them.", {
	"Something very old can be a long way from the person who knows how to look at it.",
	"I used to think the hard part was finding it.",
	"I still think about the relief of hearing someone ask a better question than mine.",
	"That's why I remember the journey to Thunder Bluff as clearly as the excavation."
})

Quest("dalaran", "hordeQuest", "Horde", 96984, "Heart of Disruption", {
	"The Image of Archmage Modera sent me through the sewers into Dalaran. I was to find an arcane mote and bring it back to Magus Wordeen Voidglare.",
	"Above ground, it was hard to guess which bit of magic was about to move. We kept to the buildings when the streets left us too exposed.",
	"I remember thinking how small the thing I was looking for was compared with the trouble all around us.",
	"I took the mote to Tarren Mill. The walk there gave me time to get used to doors and windows that simply stayed where people had put them."
}, "I was glad to set the mote down in a quiet room.", {
	"Words like disruption make trouble sound like something that can be tidied away.",
	"Inside that city it was more like trying to cross a crowded room in the dark.",
	"I am glad Wordeen knew what to ask for before we went in.",
	"I don't think I'd have known where to begin if all I'd had was the view from the street."
})

Quest("scarlet_library", "hordeQuest", "Horde", 1048, "Into The Scarlet Monastery", {
	"Varimathras gave me a list of Scarlet commanders. In the Library I was looking for Houndmaster Loksey.",
	"We heard the hounds before we turned into his room. After the fight I could hear the sound of a page being turned somewhere in the confusion.",
	"I'd expected an errand among soldiers. The shelves and reading tables made it stranger to remember.",
	"When I reported back in Undercity, the Library only took a moment to account for. I'd spent much longer finding the courage to go through its door."
}, "People always remember the hounds when they ask me how it was.", {
	"Even a quiet room feels different when you've gone through it carrying a list of names.",
	"I would like to see that one again without the list.",
	"I don't know what I would read first, or whether I would sit down at all.",
	"I would take my time deciding."
})

Quest("scarlet_armory", "hordeQuest", "Horde", 1048, "Into The Scarlet Monastery", {
	"Varimathras wanted the Scarlet leaders stopped. I found Herod in the Armory, where he had more room for his axe than we had for ourselves.",
	"We fought him there. When the recruits came running after he fell, I realised how young many of the voices were.",
	"I remembered the list I'd been given. None of it had prepared me for the sound of people rushing in to take someone else's place.",
	"Back in Undercity I told Varimathras we'd found Herod. I still had the recruits in my ears as I said it."
}, "That is the part I remember when the Armory comes up.", {
	"Someone must have taught those recruits where to stand and when to run.",
	"I wonder what was said to the first one who asked what he was supposed to do if Herod fell.",
	"A good teacher would give them a moment to find their own answer.",
	"The room we were in hadn't given any of us that moment."
})

Quest("scarlet_cathedral", "hordeQuest", "Horde", 1048, "Into The Scarlet Monastery", {
	"I went after Mograine and Whitemane at Varimathras's request. I thought the work would be half done when Mograine went down.",
	"Whitemane put us to sleep, then raised him. I found him standing in front of us again when I could finally see straight.",
	"I understood why we had been sent after both of them. I could have done without such a thorough explanation.",
	"I gave my report in Undercity. I don't remember whether I told it in the order things actually happened."
}, "Even now I have to stop a moment when I get to the part where he rose.", {
	"I've wondered what sort of conversation those two had before we came through the door.",
	"Maybe they knew exactly what they expected of one another.",
	"We had to learn it in the time it took to wake up and stand.",
	"I am grateful the people beside me stood as quickly as they did."
})

Add("ragefire", "visit", {
	"I went below Orgrimmar and found heat coming up through the soles of my boots. We started watching where we put our feet long before we saw the first cultist.",
	"Taragaman was waiting by the lava. We gave ground toward the wider shelf, where one bad step wouldn't put us in the fire.",
	"Deeper in we got past Jergosh and reached Bazzalan. By then I could tell who was behind me by the way they walked.",
	"Coming out, I stood in the first patch of moving air. I hadn't realised how long I'd gone without a breeze."
}, "I would have stood there all evening if the others hadn't wanted to move.", {
	"Above ground the city sounded much the same as it had when we went in.",
	"I heard somebody complain about the heat and very nearly laughed.",
	"I remembered how the stone had felt through my boots and let the complaint pass.",
	"Some stories take longer to find their moment."
})

Add("thanes", "visit", {
	"I went down into the Hall of Thanes. Ironforge had sounded full of hammers upstairs. Beneath it, I could hear the scrape of a single boot.",
	"There were Dark Iron intruders among the old tombs. I tried to keep clear of the carved faces while the others watched the open doors.",
	"We fought Durgen in the old halls. When it was quiet again, the stone faces were still there, looking exactly as they had when we came in.",
	"I took a step back and saw I'd been standing on a name. I moved my feet."
}, "The names are what I remember when someone calls it a dungeon.", {
	"I've seen grander doors put up to keep people out.",
	"Down there I understood why somebody would put up a good door just to keep a room quiet.",
	"Somebody carved those names with enough care to make them last through all this.",
	"I wish we'd had more time to read them."
})

Add("ruins", "visit", {
	"I went through the ruins above Undercity. It took me a while to see that the heap beside the path had once been steps up to somebody's door.",
	"We moved between broken walls until we found Rath'mael. By then I'd stopped using the streets as if they went anywhere they used to go.",
	"After the fight I stood in a doorway with no door. You could still see the holes where the hinges had been.",
	"I stood there a little longer than I needed to. A place like that makes you think about who might have been expected home."
}, "I left by a street that must once have had a much better name.", {
	"I know people who can give you the history of the city without once pausing for breath.",
	"I'd like to ask one of them where you went for a loaf of bread, on the street I took out.",
	"Somebody would have remembered the way even in the dark.",
	"I think that would tell me something I didn't learn from the ruins."
})

Add("caverns", "visit", {
	"I went into the Wailing Caverns and learnt that a small noise can follow you for a very long way underground.",
	"We went with the Disciple to wake Naralex. There was water near the sleeper, and I kept glancing at it while the Disciple spoke.",
	"When Mutanus came out, knowing where we'd heard the water was suddenly useful. Once it was over, I watched Naralex come back to himself.",
	"I remember being glad when I heard someone speak at an ordinary volume again."
}, "You can hear a great deal more in there than a wail.", {
	"The thing about waiting for someone to wake is that you end up listening to their breathing.",
	"I remember doing that even when I was quite sure everything else in the cave wanted our attention.",
	"The Disciple kept his place beside Naralex until we were done.",
	"I would like to have that sort of patience if someone ever needs it of me."
})

Add("deadmines", "visit", {
	"I went under Moonbrook. The tunnels were all timber and dirt, right up to the moment they opened onto a ship.",
	"I heard someone call and looked up into rigging. It made perfect sense for a ship and none at all for a mine.",
	"We reached VanCleef on the deck. When the fight was done, I put my hand back on the rail and realised how hard I'd been holding it.",
	"I looked up once more before we left. I'd still have trouble guessing how far underground we were."
}, "It was a long walk back to daylight and I counted every turn.", {
	"Building a ship means somebody had to bring every little piece down those tunnels.",
	"Someone had to work out where to set the keel and who could get the timber through.",
	"I imagined the last person leaving at the end of a shift, looking back to see what they'd built so far.",
	"That is the one moment in the cavern I'd have liked to see before the fighting."
})

Add("shadowfang", "visit", {
	"I went up the stairs of Shadowfang Keep. If we stopped still on a landing, we could hear claws crossing the floor above us.",
	"By the time we were high enough to reach Arugal, I'd learnt to stop looking ahead of the person opening the door.",
	"The fight ended and I waited for the next scrape. For a moment there was only wind getting in around the stone.",
	"I think of that whenever I climb unfamiliar stairs in the dark."
}, "I was happy to take those steps down, one at a time.", {
	"I wonder if the people who lived there before us ever found the wind comforting.",
	"On a night without danger it might have been the noise that told you everyone else had gone to sleep.",
	"That night I listened until I could tell the difference between wind and another set of feet.",
	"I don't expect I'll forget it."
})

Add("wetlands", "visit", {
	"I went into the mist above Whelgar's excavation. I thought we were going to find something the rain had uncovered.",
	"At the dig I saw a construct move across a path. After that I stopped leaning on anything I couldn't see both sides of.",
	"The Relic Guardian gave us enough trouble to make me forget how quiet the place had been at first.",
	"On the way down I looked back. Through the mist there was no sign at all that anything up there had moved."
}, "I wouldn't trust that quiet a second time.", {
	"If the mist hadn't come down, I wonder how many people would have walked straight past that hillside.",
	"You can go home from the Wetlands with mud on your boots and no reason to think the land holds more than mud.",
	"That evening some of us had a story, and some of us only had the mud.",
	"I was glad for both. They helped me believe I'd really been there."
})

Add("blackfathom", "visit", {
	"I went through the drowned passages at Blackfathom Deeps. There were stones that looked like the places we still use for prayer, if you could see past the water.",
	"Farther in, I heard the Twilight cult before I saw them. In those passages, even a quiet voice carries.",
	"We reached Aku'mai at the far end. Afterwards the way back still meant getting wet all over again.",
	"I didn't mind the water so much by then. I could hear open air on the other side of it."
}, "I took a little time outside before I said anything about what we'd found.", {
	"I wondered how long it took for people to stop coming there to pray.",
	"Perhaps for a while someone still came to see what the sea had done.",
	"I would have liked to ask them how the place sounded on an ordinary day.",
	"I don't think the water would have been the loudest thing in the story."
})

Add("gnomeregan", "visit", {
	"I went under Dun Morogh into Gnomeregan. Before long I was turning toward every running machine the way I'd turn toward footsteps.",
	"There were troggs in the city and machines still doing their work around them. Under the noise I could hear the floor shaking.",
	"Thermaplugg was deep inside. The machines and bombs made it hard to keep your attention on just one thing.",
	"Afterwards I found a quiet bit of passage and stood in it. I'd almost forgotten a city could make no noise for a moment."
}, "I was glad when that moment lasted long enough to take a breath.", {
	"I've since heard a gnome speak of the city as if all the machines made comforting sounds.",
	"I think you would have to grow up knowing which ones meant somebody was getting breakfast.",
	"I came in too late to know the good noises from the bad.",
	"I hope someone still remembers them well enough to tell the difference."
})

Add("dalaran", "visit", {
	"I came into Dalaran through the sewers. Above ground I expected to recognise a city from the way people used the streets.",
	"There were constructs moving down those streets with enough purpose to make me step aside before I thought better of it.",
	"We fought our way to the Shade of the Archmage. By then I had seen doorways that looked safe and corners that made no promises whatsoever.",
	"Back outside, I stopped to let an ordinary traveller past. I was glad they could see me."
}, "I'd like to come back one day and take a door because it's open.", {
	"Someone put a great deal of thought into the way those streets were made.",
	"They must once have known where the shade would be when somebody went out for a walk.",
	"I was looking for the next safe wall and barely saw how the houses sat together.",
	"Perhaps that is what I would notice on a quieter visit."
})

Add("kraul", "visit", {
	"I went into Razorfen Kraul expecting brush and found thorns thick enough to carry a path.",
	"The quilboar knew which turns they could take at a run. We learnt to use our hands as much as our feet.",
	"We reached Charlga Razorflank high among the vines. On the way down I had to stop twice to free my cloak.",
	"It turned out I could remember every turn by which bit of me had snagged on it."
}, "I pulled the last thorn out somewhere well down the road.", {
	"If you grow up there you probably learn what can bend under a hand and what will tear it open.",
	"I can cross a wood I know without giving that much thought.",
	"In the Kraul I was the stranger making a great deal of noise.",
	"I suspect the quilboar could hear us coming long before we could see them."
})

Add("stockade", "visit", {
	"I went down into Stormwind's Stockade during the riot. I could still hear the city above us for the first few steps.",
	"Some of the Defias had got out of their cells. One had taken up a place behind the bars again, just far enough back that you had to go in after him.",
	"By the time we reached Bazil Thredd, I knew which steps of mine were echoes. After the fight, the silence in the passage took longer to get used to.",
	"On the way up I met somebody asking how it looked down there. I stood aside on the stairs. There was room enough for him to see for himself."
}, "They could hear carts going by in the street again. So could I.", {
	"Back outside, somebody stepped around me as if I were just in the way of his cart.",
	"I found that oddly reassuring. Whoever he was carrying things for had expected him home at an ordinary hour.",
	"The men downstairs had families too. I thought about that every time a cart rattled over the stones.",
	"I remember the city coming back into earshot before I remember what I said to the guard."
})

Add("scarlet_graveyard", "visit", {
	"In the Scarlet Graveyard I could smell the ground through the stone. I only noticed because the halls upstairs smelled of people.",
	"We dealt with Bloodmage Thalnos below. The light on the steps made me blink when we climbed clear of the crypt.",
	"Someone stopped to wipe the dust from a sleeve. You hear very little by the graves when the fighting's over.",
	"I waited long enough to hear a bird outside the wall. It made a better sound than any of us could manage."
}, "We left quietly after that.", {
	"I used to think a graveyard ought to feel at peace just because it was quiet.",
	"Someone can make a place quiet by frightening everyone away from it.",
	"When I heard the bird I thought maybe it was the first thing there that had come and gone of its own accord.",
	"I was glad we left it alone."
})

Add("scarlet_library", "visit", {
	"I remember opening a door in the Scarlet Library and seeing that somebody had put every chair back under its table.",
	"Then Arcanist Doan came at us. By the time the fight ended, I was on the other side of a shelf from where I'd started.",
	"I had my hand on a book to keep it from falling. I couldn't say what it was called. My eyes were on the man past the shelf.",
	"When we left, I pushed the book back in. It seemed a small courtesy to whoever might come to read it next."
}, "I hope their visit was quieter than mine.", {
	"I would like to know who had put those chairs away.",
	"Maybe one of the Scarlets had been a librarian before anybody put a weapon in their hands.",
	"Straightening a room is something you can do without thinking about whose room it is.",
	"I sometimes wonder what else they'd have put back in its place if they'd been given the chance."
})

Add("scarlet_armory", "visit", {
	"I went into the Scarlet Armory and heard Herod before I saw him. His voice carried through the stone.",
	"He had an axe and enough room to make us all mind where we stood. I remember one of us calling for room just as another was backing into him.",
	"When Herod fell, recruits rushed in. They were the youngest voices I'd heard in the place.",
	"I'd come expecting to remember the man at the front. Those voices are what I hear when I think of the Armory now."
}, "I couldn't have told you what any one of them looked like.", {
	"Someone must have taught them to come in at a run.",
	"They knew precisely which door to use. That much had been rehearsed.",
	"I wish they'd had one breath on the threshold to see what they'd been sent into.",
	"Perhaps one of them would have asked why there was such a hurry."
})

Add("scarlet_cathedral", "visit", {
	"I fought Mograine in the Scarlet Cathedral. When he fell, I looked up and saw Whitemane coming toward him.",
	"She put us to sleep. When my eyes came open he was standing in the very place I'd seen him fall.",
	"I knew what she'd done a moment before I understood we'd have to fight again.",
	"Afterwards someone pulled me to my feet. I still remember the relief of knowing whose hand it was."
}, "I held on to that hand a little longer than I needed to.", {
	"I've had dreams that ended halfway through a breath like that.",
	"The body remembers where it was before the mind puts the room back in order.",
	"I took a long look at every doorway on our way out. I wanted to be awake for all of it.",
	"The others let me set the pace, which was a quiet kindness."
})

Add("drowned_city", "visit", {
	"I dived off Stranglethorn to reach the Drowned City. Once we were through, there were streets under our feet and open sky over our heads.",
	"The mist turned to rain. By the time we reached Min'loth, I had stopped trying to keep the water out of my sleeves.",
	"The hardest thing to judge in the storm was where a sound had come from. I began watching the shoulders of the people ahead of me.",
	"Later, when we could stop, I poured water out of one boot. Then I did it again. I'd forgotten it could rain on the far side of a dive."
}, "I stayed in dry boots for as long as the road let me afterwards.", {
	"I think those streets must once have been full of people who knew when to get inside before rain.",
	"Even in a place that old you can see where a wall would have sheltered someone.",
	"I remember trying to tuck myself into just such a corner. Perhaps somebody had stood there before me on a much more ordinary day.",
	"I sometimes think of them when I see clouds building out at sea."
})

Add("drowned_city", "book", {
	"I read the Third Troll Legend. It tells how Neptulon sent great krakken against I'lalai, and how Min'loth stood against the waves.",
	"In the telling, Min'loth can turn the water aside. The land around the city takes the force of it instead.",
	"I found myself thinking about the people living where the water went. It is quite a feat to save a city. The story makes me ask where the flood goes next.",
	"That is what I brought away from the tablet. Someone else might put all the weight on the magician."
}, "The legend stays with me whenever the sea goes very still.", {
	"I would like to hear how somebody beyond those walls told it.",
	"Perhaps they had a name for the first hill that stayed dry, or a story about who helped them climb it.",
	"The tablet tells me who stood against the sea. It leaves me wondering whose stories went under with everything else.",
	"I can only say what I read, and what I kept thinking about after I put it down."
})

Add("scarlet_library", "book", {
	"I read The Scourge of Lordaeron, about the plague Kel'Thuzad let loose in the north. I'd heard how it travelled in the grain.",
	"I thought of the people who would have handed the grain from one pair of hands to another, doing what they'd done every year.",
	"You can see why somebody would want a clear enemy after reading how quietly that disaster began. It makes the certainty of the Scarlets easier to imagine.",
	"The book leaves me with a harder question. What do you do with that fear when the person in front of you is still alive?"
}, "That's what I kept thinking about after I closed the book.", {
	"It must have taken time before people dared to take bread from a neighbour again.",
	"Getting through the next winter would still have meant trusting somebody to grow the grain and somebody else to mill it.",
	"I wonder who took the first loaf across a threshold and waited for somebody to accept it.",
	"I'd read a whole book just to hear how that went."
})

byID.dungeon_drowned_city.sources[#byID.dungeon_drowned_city.sources + 1] =
	"https://wow-forever.gg/books/2007-the-third-troll-legend/"
byID.dungeon_scarlet_library.sources[#byID.dungeon_scarlet_library.sources + 1] =
	"https://warcraft.wiki.gg/wiki/The_Scourge_of_Lordaeron_(History_of_Warcraft)"

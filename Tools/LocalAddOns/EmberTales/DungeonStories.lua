local _, ns = ...

local questGuide = "https://www.wowhead.com/forever/guide/dungeons/every-dungeon-quest-location"

local function Say(lines)
	local script = {}
	for index, line in ipairs(lines) do
		script[index] = { "SAY", line }
	end
	return script
end

-- The errand comes from the quest record. The narrator's private moments are roleplay.
local function Dungeon(id, name, title, questID, questName, memory, report, reflection, close, after)
	local inference = { reflection }
	for index = 2, #report do
		inference[index] = report[index]
	end
	ns.stories[#ns.stories + 1] = {
		id = "dungeon_" .. id, title = title, voice = "memory",
		dungeon = name, dungeonQuest = questID, dungeonQuestName = questName,
		note = name .. " · " .. questName,
		sources = { "https://www.wowhead.com/forever/quest=" .. questID, questGuide },
		lines = Say(memory), variants = { hearsay = Say(report), inference = Say(inference) },
		endings = { short = Say({ close }), extended = Say(after) }
	}
end

Dungeon("ragefire", "Ragefire Chasm", "The Heat Under Orgrimmar", 5761, "Slaying the Beast", {
	"I went under Orgrimmar with a party that meant to kill Taragaman. Someone had promised Neeru Fireblade the demon's heart. I was carrying the bandages.",
	"The first thing I learnt in Ragefire Chasm was to keep my back away from the lava. Our shield-bearer learnt it a little later. I can still see him looking down at his boots.",
	"We got the demon onto stone wide enough to stand on. Afterwards the one with the knife asked if I'd brought anything to wrap the heart in.",
	"I gave him the cleanest bandage I had. Back on the surface, I watched him hand over the parcel. For once nobody asked me why I carried so much linen."
}, {
	"A bandaged traveller told me how his party took Taragaman's heart out of Ragefire Chasm.",
	"There was room for a fight on the wider stone. On the narrow crossing there was only room to be knocked into the lava.",
	"Once the demon was down, the party still had to carry a heart back to Neeru Fireblade.",
	"Somebody had brought more bandages than they needed. That turned out to be exactly enough."
}, "When someone tells you a story about a demon, ask what they had to carry home. Ragefire Chasm is a good example.",
	"That was quite enough heat for one afternoon.", {
	"Someone always asks how much a demon's heart weighs.",
	"I'd rather know how far you can carry one before the person walking next to you asks to change sides.",
	"So much of travelling comes down to deciding who gets the unpleasant parcel.",
	"If someone offers you clean linen before you leave, take it."
	})

Dungeon("thanes", "Hall of Thanes", "Peace in a Stone Box", 98423, "The Treaty of Understanding", {
	"I went below Ironforge because the dwarves had found Dark Iron intruders in the Hall of Thanes. I thought they'd have a simple way of telling us which dead king was which.",
	"Every stone face looked offended. The living dwarves gave me a look much like it when I leaned on one of the tombs to take a pebble out of my boot.",
	"Past the fighting we opened a vault and found a tablet. King Magni told me it recorded the peace between his Bronzebeard ancestors and the Wildhammers.",
	"I'd carried it upstairs against my chest like an awkward paving stone. I was glad I'd held it with both hands."
}, {
	"An Ironforge guard told me what the party brought out of the Hall of Thanes after the Dark Iron incursion.",
	"The prize came from a vault. It was a stone tablet, far less inviting to carry than a pouch of coins.",
	"Magni recognised the agreement between the Bronzebeards and the Wildhammers. It dated to the years after their great war.",
	"The guard said he'd have let it go past without a second look. It would've taken two good arms to go after it."
}, "I keep thinking about an object found below Ironforge. You could mistake it for something to wedge a door open with.",
	"I hope the next people to open that vault go down with a lamp and leave their axes upstairs.", {
	"I've often wondered who was trusted to carry the first copy of that agreement.",
	"You'd want somebody who could walk into both halls alive, and who could set a stone that heavy down gently.",
	"I picture the two parties watching that person's hands while they waited to hear what they'd agreed to.",
	"A king can write the terms. Somebody still has to bring them to the door."
	})

Dungeon("ruins", "Ruins of Lordaeron", "A Letter for the Living", 92415, "Remember That I Love You", {
	"We went through the ruined streets above Undercity with Rath'mael ahead of us. After the fighting I noticed a blood-stained letter and picked it out of the dirt.",
	"I tucked it under my cloak. I kept thinking about how far that letter had got before I found it. It hadn't even got out of the city.",
	"I brought it to Orphan Matron Nightingale in Stormwind. She pointed me toward Avette Fellwood in Darkshire.",
	"I'd hurried across half the country to deliver it. At her door I took a moment to smooth the fold before I knocked."
}, {
	"I heard about a blood-stained letter that a traveller found in the Ruins of Lordaeron.",
	"It went south to Orphan Matron Nightingale near Stormwind's cathedral. She knew where to look for someone who should read it.",
	"The last part of its journey was to Avette Fellwood in Darkshire. The traveller remembered smoothing the fold just before knocking.",
	"That bit stayed with me. You can hurry a letter there and still take your time at the door."
}, "When I think of people reclaiming Lordaeron, I think about a letter that finally made it out of the city.",
	"That's where I'll leave it. The rest belonged to Avette.", {
	"Think of all the places a letter like that could have stopped.",
	"A wet street. A stranger's pocket. The wrong name at a busy cathedral.",
	"Somebody took the trouble at each stop to put it in a better pair of hands.",
	"I'm glad the last pair got to open it in private."
	})

Dungeon("caverns", "Wailing Caverns", "The Shard That Stayed Bright", 6981, "The Glowing Shard", {
	"I went into the Wailing Caverns thinking I understood what it meant for a druid to sleep. Then I saw how much trouble Naralex had getting out of his dream.",
	"We walked the Disciple down through the caves. Once he began to wake Naralex, I kept looking at the sleeper whenever I should have been looking at the water.",
	"Mutanus came out of it. When the fight was over I had a glowing shard and no idea what it meant, so I carried it to Ratchet.",
	"Sputtervalve sent me to Falla Sagewind. I was grateful when somebody stopped guessing and told me where to take the thing."
}, {
	"A traveller at Ratchet told me how a glowing shard came out of the Wailing Caverns.",
	"The party was helping a Disciple wake Naralex. Something called Mutanus came out of the water while the druid still slept.",
	"The shard came from Mutanus. Sputtervalve sent the bearer to Falla Sagewind to learn what it meant.",
	"The traveller said getting an answer felt as much like waking up as seeing Naralex open his eyes."
}, "After hearing Naralex's story I wondered what I'd carry out of another person's dream. Someone at Ratchet had quite a literal answer.",
	"I still like to know who's going to wake me before I go to sleep.", {
	"I wonder how long the Disciple had waited by the entrance.",
	"You can tell yourself someone is only sleeping for a while. It must get harder each time you say it.",
	"Then a party arrives with wet boots and asks how they can help.",
	"There's more to that story than the creature that came out of the water."
	})

Dungeon("deadmines", "The Deadmines", "The Letter in the Hold", 373, "The Unsent Letter", {
	"I went under Moonbrook after the Defias. I was ready for a mine. Then the tunnel opened up on a ship big enough to make me forget we were still underground.",
	"VanCleef had men all the way to the deck. I remember grabbing the rail as we went up and getting a splinter the size of a sewing needle.",
	"He had a letter on him. I took it to Baros Alexston in Stormwind. That was the part that started me down the trail toward the Stockade.",
	"I got the splinter out on the way to the city. The letter stayed with me a good deal longer."
}, {
	"A runner from Westfall told me about an unsent letter that made the journey from VanCleef's ship to Stormwind.",
	"The Defias had a ship in a cavern below the Deadmines. The letter was found after the fight on board.",
	"Baros Alexston got it in Stormwind. The questions it raised led back to prisoners the city already had in custody.",
	"The runner had thought the ship would be the hardest thing in the story to explain."
}, "The Deadmines story makes more sense to me when I follow the paper out instead of stopping at the ship.",
	"The men on the ship were dealt with. The letter went upstairs.", {
	"Imagine being the clerk who got that letter on an ordinary day.",
	"You'd have no idea how many stairs and planks someone had crossed just to set it down on your desk.",
	"You'd have to read it and decide who ought to see it next.",
	"I think that is when the adventure becomes somebody else's work."
	})

Dungeon("shadowfang", "Shadowfang Keep", "A Book Bound in Dust", 1013, "The Book of Ur", {
	"I climbed into Shadowfang Keep with a party that wanted Arugal gone. Someone with us also knew about the Book of Ur and wouldn't leave without it.",
	"We learnt to wait on the landings until the last set of claws had passed. The one looking for the book kept counting doors in a whisper.",
	"We found it in the keep. I shook a little dust out of the cover, then had to stifle a cough with my sleeve.",
	"I let my companion carry it. I had seen what walked Arugal's halls, and I'd had my fill of the subject for one night."
}, {
	"I heard about a party that went to Shadowfang Keep and brought back the Book of Ur.",
	"The keeper who wanted it was in the Undercity. The party had to look for it where Arugal's worgen still roamed.",
	"One of the party shook dust from the cover and nearly gave away where they stood.",
	"After that they kept it closed until they were some distance from the keep."
}, "I wouldn't judge a book by its cover. I'd make an exception for one I had to fetch from Arugal's keep.",
	"That's one book I'm content to hear about second-hand.", {
	"I do wonder what was in it that made a keeper think it worth sending somebody into the keep.",
	"Perhaps a good account tells you how a thing began, and that's worth more than the story of how it ended.",
	"If so, I hope the keeper took a good long look.",
	"It shouldn't be left to the next party up those stairs to find out what was missed."
	})

Dungeon("stockade", "The Stockade", "Ten Red Bandanas", 388, "The Color of Blood", {
	"Warden Thelwater hired me to help put down the riot in Stormwind's Stockade. Nikova Raskol heard I was going and told me to bring her ten red wool bandanas from the Defias.",
	"I thought the prisoners were trying to get out. Some were quite happy to stay where they were if it meant they could take a swing at whoever came down the steps.",
	"By the time we came back up, anyone could have looked in and seen how many were dead or barely breathing. I stopped on the steps anyway. I'd counted nine bandanas.",
	"The tenth was in my other pocket. I laid all ten out for Nikova in Old Town. I'd thought one look down those stairs ought to be proof enough for anybody."
}, {
	"I heard about the Stockade riot from someone who came up the prison steps with ten red wool bandanas.",
	"Thelwater had put the party to work on the riot. Nikova Raskol wanted the Defias bandanas, and she'd given the party a number to remember.",
	"The cells were quiet by the time they came up. The only thing that delayed them was the tenth bandana.",
	"It was in a different pocket. Nikova counted it with the rest, and that was proof enough for her."
}, "Whenever Stormwind wants proof of something, I think about the stairs down to the Stockade.",
	"If anybody sends me down there again, I'm asking them to come along and count.", {
	"There's something about Nikova that's easy to leave out when you're telling it for a laugh. Her grandson Mac had been a guard down there. He was fourteen.",
	"He'd told some Defias prisoners off for cutting their blankets into bandanas. They stabbed him in the back.",
	"That's what she saw when the ten were laid out in Old Town. A piece of wool had been worth killing her grandson over.",
	"A guard could look down the steps and tell you the riot was over. I think Nikova had been asking something harder than that."
	})

Dungeon("wetlands", "Excavation Site: Wetlands", "A Very Old Thing to Carry", 95810, "Lost Relic Carry", {
	"I followed the mist above Whelgar's Excavation in the Wetlands. I thought I'd be helping dig out some old piece of stone. I found stone that had no intention of sitting still.",
	"The constructs had been there long enough for the hillside to forget who made them. Nothing in the place seemed in a hurry until it was coming straight at us.",
	"We brought a Titan relic out after the Relic Guardian fell. I took turns carrying it because I couldn't see the path with it tight against my chest.",
	"The first person to ask what we'd found got a good look at it. I put it down at his feet and asked him to carry it the rest of the way."
}, {
	"A traveller from the Wetlands told me how a party brought a Titan relic down from the excavation above Whelgar's dig.",
	"The mist had hidden a place full of old constructs. One guarded the relic until the party got past it.",
	"Getting it out made the old thing somebody's responsibility. They took turns carrying it where the path narrowed.",
	"The one who came out to ask what they'd found got a good look and, very shortly after, a turn."
}, "I think the best test of how badly somebody wants an ancient relic is to invite them to carry it.",
	"An old mystery feels much lighter after you find someone willing to take it off your hands.", {
	"I've heard people call the place untouched by time.",
	"I always picture the first fresh marks in the mud after somebody put down the relic to rest their arms.",
	"The stone would make a mark that felt very old. The boots around it would tell you something that happened that morning.",
	"I wonder which one the next lot of explorers will come to look for."
	})

Dungeon("blackfathom", "Blackfathom Deeps", "What the Tide Brought Back", 1275, "Researching the Corruption", {
	"Gershala Nightwhisper in Auberdine asked me to bring back corrupted brain stems from the creatures in Blackfathom Deeps. I asked him for something that shut tightly.",
	"We crossed water in the old moon temple, then had to cross it again when the passage we chose went nowhere. I kept the samples above my head both times.",
	"There were cultists deeper in. I could hear enough of their voices to know somebody was making this worse, and not enough to know what they wanted.",
	"Back in Auberdine, Gershala opened the container and leaned closer. I knew then that he'd asked exactly the right person to do the carrying."
}, {
	"I heard in Auberdine what Gershala asked someone to bring back from Blackfathom Deeps.",
	"He wanted corrupted brain stems. The party had to get them out of flooded ruins with cultists farther inside.",
	"They held the samples high when they crossed the water. A further soaking was the last thing the container needed.",
	"Gershala opened it as soon as he got it back. Everyone who had done the carrying stayed a step behind him."
}, "Whenever a scholar asks for a sample, I remember what Gershala thought worth carrying out of Blackfathom Deeps.",
	"I hope his work did some good. I hope he kept the lid.", {
	"People on the coast get very good at telling when a thing has washed in from somewhere it doesn't belong.",
	"It takes longer to tell whether the trouble began inland, under the water, or in a room where somebody thought they could control it.",
	"To do that you need someone willing to lean in when everybody else has stepped back.",
	"That's a thankless bit of courage. It deserves at least as much notice as getting the samples home."
	})

Dungeon("gnomeregan", "Gnomeregan", "Follow the Gnome", 2904, "A Fine Mess", {
	"I went looking for survivors in Gnomeregan and found Kernobee near the Clean Room. The first thing he wanted was help getting out.",
	"I thought I'd lead. Every time I stopped to decide which way to go, he'd already picked a passage and started down it.",
	"Soon I was sounding out corners and checking behind him while he did the navigating. There are places in that city where the echo of three footsteps sounds like twenty.",
	"When we finally made it out, I asked where he'd like to go next. He'd had enough of anybody asking him for directions."
}, {
	"A gnome told me how a party escorted Kernobee out of Gnomeregan.",
	"They found him near the Clean Room. He already knew which way he wanted to go, and he set off as soon as somebody agreed to come.",
	"The party watched the corners. Kernobee did the navigating. Nobody had to ask him twice where the exit was.",
	"The gnome said the hardest part was keeping up with a man who'd thought about leaving for days."
}, "You can know the way out of a place and still need someone to go with you. I think of Kernobee whenever that happens.",
	"I'm glad there was somebody there when he finally got to leave.", {
	"I wonder how many times he'd gone over the route in his head.",
	"He'd have known which passage echoed and which turn let him hear anything following.",
	"With somebody behind him, maybe he could take a corner without once stopping to listen.",
	"That is the part of a rescue I'd want to remember."
	})

Dungeon("dalaran", "City of Dalaran", "A Flower from the Wrong Garden", 92456, "A Green Sample", {
	"Shylamiir asked me to bring a Fel Infused Blossom back from Dalaran. I asked how I'd recognise it. She gave me a look I understood once I saw the flower.",
	"We had to earn our way into the city and go up through the sewers. Above ground, the constructs gave us very little time to admire what the mages had rebuilt.",
	"I found the blossom and folded it in its own cloth. A companion asked if we could put it in with the rest of the herbs. I told him I'd rather carry it in my hand.",
	"Shylamiir took the bundle in Stormwind and asked if I'd touched it. I didn't tell her how long I'd spent deciding what else I was willing to let it touch."
}, {
	"I heard in Stormwind how Shylamiir acquired a blossom from the City of Dalaran.",
	"The party had to enter through the sewers. They spent much of the walk above ground staying clear of constructs that had come loose.",
	"The flower was touched by fel magic. Whoever picked it carried it separately from everything that was meant for tea.",
	"Shylamiir asked whether anyone had touched it. They'd apparently spent the whole journey asking themselves the same question."
}, "If you want a good picture of what went wrong in Dalaran, consider the sort of flower Shylamiir sent people there to pick.",
	"I've picked gentler things from thorn bushes.", {
	"Imagine that garden before the city was hidden.",
	"Someone must have decided where to make the paths so a neighbour could walk through without treading on the beds.",
	"I wonder whether they would recognise that blossom, or whether they'd only recognise where it grew.",
	"There must be days when even a mage would rather go back to ordinary soil."
	})

Dungeon("kraul", "Razorfen Kraul", "Thorns in the Hem", 1101, "The Crone of the Kraul", {
	"Falfindel Waywarder sent me after Charlga Razorflank in Razorfen Kraul. I expected brambles. These thorns had grown thick enough to hold paths up in the air.",
	"On the climb I caught my cloak on a vine. I had to take the clasp off and let the person behind me unhook it, one thorn at a time.",
	"We reached Charlga and did what we'd come to do. By then I was keeping a hand on my cloak whenever we passed anything I could snag it on.",
	"I carried proof back to Falfindel. While he looked it over I pulled another thorn out of the hem. That one, at least, I got to keep."
}, {
	"I heard from a traveller who followed Falfindel's errand into Razorfen Kraul.",
	"Charlga Razorflank waited high among the thorns. The party had to watch the paths as carefully as they watched the quilboar.",
	"Someone caught a cloak on the way up. The person behind him spent a good while persuading the thorns to give it back.",
	"They brought back proof of Charlga's fall and found another thorn in the cloak while Falfindel looked it over."
}, "A description of Razorfen Kraul tells you where to find the crone. A good account also tells you what to wear.",
	"If you ever go that way, fasten your cloak where you can reach the clasp.", {
	"The quilboar know how to move among those vines.",
	"They must learn which growth will hold a foot and which will tug a strip out of a sleeve.",
	"We tell the story from the path a group of strangers managed to find.",
	"I'm curious how the same climb looks to somebody who grew up there."
	})

Dungeon("scarlet_graveyard", "Scarlet Monastery: Graveyard", "The Man on the Table", 1051, "Vorrel's Revenge", {
	"I went through the Scarlet Monastery's Graveyard and found Vorrel Sengutz still alive on a table. I'd taken the place for a room full of dead people until he spoke.",
	"He'd been tortured. He wanted his ring back and told us who had it, Nancy Vishas. I thought he might ask for a moment to recover before he said another word.",
	"He gave directions instead. I remember looking round the room for anything I could use to make him more comfortable while he talked.",
	"I carried his directions with me when we left. The name was easy to remember. The sound of the man saying it took rather longer to leave me."
}, {
	"A traveller told me about Vorrel Sengutz, who was found alive in the Graveyard of the Scarlet Monastery.",
	"He'd been tortured there. He asked for his ring back and gave Nancy Vishas's name.",
	"The traveller remembered looking for something to make him more comfortable while he talked. Vorrel had already moved on to directions.",
	"A name and a ring. They were the things he could still do something about."
}, "I think about Vorrel when somebody says people always ask for water first.",
	"That's where I like to stop his story, with his name still his own.", {
	"Something small can matter an extraordinary amount after somebody has taken everything else away.",
	"You might ask for a letter. You might ask for a thing that still fits your hand.",
	"The person listening doesn't have to understand all of that before deciding to help.",
	"Sometimes it's enough to listen carefully when somebody tells you a name."
	})

Dungeon("scarlet_library", "Scarlet Monastery: Library", "A Book for Ironforge", 1050, "Mythology of the Titans", {
	"Librarian Mae Paledust wanted a book about the titans from the Scarlet Monastery. I went in hoping she'd given me something short enough to carry inside my coat.",
	"The library looked in better order than some safe places I've been. That feeling wore off the moment Arcanist Doan made it clear what he thought of visitors.",
	"We got the book and took it back to Ironforge. It was easier to carry once the people trying to kill us were behind a door.",
	"Mae looked pleased to see it. I held it out flat in both hands, hoping she wouldn't notice where I'd bent a corner."
}, {
	"An Ironforge reader told me how Mae Paledust got a volume on the titans out of the Scarlet Monastery.",
	"The book was in the library. Arcanist Doan and the other Scarlets made it a difficult place to go looking along a shelf.",
	"It reached Ironforge with every page still in it and an unofficial crease in one corner.",
	"The librarian was pleased to see the book. Nobody seems to remember whether she said anything about the crease."
}, "You can tell what a library is for by looking at who gets to read there. Think about the book that went from the Monastery to Ironforge.",
	"I hope somebody has had an easier time opening that book since.", {
	"I like to think a reader came in during the rain and asked where to begin learning about the titans.",
	"Mae had a book right there. The reader could take it to a dry chair and read as slowly as they liked.",
	"Perhaps they even straightened that corner without wondering how it came to be bent.",
	"That would be a fine end for a story about getting a book away from people who wouldn't let anybody near it."
	})

Dungeon("scarlet_armory", "Scarlet Monastery: Armory", "Steel for the Faithful", 1053, "In the Name of the Light", {
	"Raleigh the Devout in Southshore wanted the Scarlet commanders dealt with. I went into the Armory after Herod and heard him well before I saw him.",
	"He had room to swing that axe. The rest of us learnt how much room he needed by giving him too little the first time.",
	"When he fell, recruits poured in. I'd expected one commander and a little time to catch my breath. We were still fighting when I realised the new voices were very young.",
	"We eventually went out the way we came in. I had more to tell Raleigh than the name of a man who could swing an axe."
}, {
	"I asked someone who'd been to the Scarlet Armory what they remembered about Herod.",
	"He fought with an axe and used all the room he had. When he fell, Scarlet recruits rushed in to take his place.",
	"The party remembered how young the voices were. They'd gone in after a commander and found the next crop already at the door.",
	"Nobody spoke much about the axe after that."
}, "If you want to know how the Scarlet Crusade lasts, listen to what happened in the Armory after Herod fell.",
	"Herod is the easy part of that story to tell.", {
	"I wonder how long the recruits had trained to make that entrance.",
	"Someone must have taught them how to lift their weapons and when to run through the door.",
	"I wish someone had taught them that they were allowed to stop on the threshold and look.",
	"A young person ought to have time to decide where the shouting is taking them."
	})

Dungeon("scarlet_cathedral", "Scarlet Monastery: Cathedral", "When the Commander Got Up", 1053, "In the Name of the Light", {
	"Raleigh's errand took me to the Scarlet Cathedral after the Armory. I thought I'd have one commander left to worry about when we reached the doors.",
	"Mograine fought us until he went down. Then Whitemane came out and put us all to sleep. I woke in time to see him back on his feet.",
	"I'd be glad to see a wounded friend get up like that. Seeing it from the other side of the room put a rather different feeling in my stomach.",
	"We got through it. On the way back to Raleigh, I kept trying to decide which of the two I'd been more afraid of."
}, {
	"I heard from someone who fought in the Scarlet Cathedral during Raleigh's errand.",
	"They brought Mograine down once. Then Whitemane put the party to sleep and raised him.",
	"One of the party woke up looking straight at the man they'd thought was dead. The same floor, the same sword, and suddenly the whole fight to do again.",
	"The traveller told me the hardest thing to explain was how ordinary the room looked between the two fights."
}, "A healing hand can look very different from the other side of a cathedral. Think of the moment Whitemane reached Mograine.",
	"I don't think the people on that floor will ever hear a call to rise the same way again.", {
	"Think how much faith you must have to lie still while someone tries to call you back.",
	"Then think how much faith you must have to believe nobody else in that room deserves the same mercy.",
	"I can understand the first part. The second stays with me longer.",
	"Perhaps that is why people still have something to say about that cathedral after the fighting is done."
	})

Dungeon("drowned_city", "The Drowned City", "Four Tablets and a Storm", 95787, "Take Two With Water", {
	"Loremaster Dibbs in Southshore sent me to the Drowned City with hide and charcoal to take rubbings from four tablets. I wrapped them up before we dived off Stranglethorn.",
	"There were streets above the water once we got through. The rain started while we were looking for the carvings, and by the time we reached the naga I couldn't tell if my cuffs had ever been dry.",
	"I found the last tablet near the end, with the storm coming down hard. I held the hide against the carving with my elbow to keep it from blowing away.",
	"Back in Southshore, Dibbs bent over the rubbings and puzzled out something about a Loa of the Tides. I'd spent most of the afternoon trying to keep the tide out of my work."
}, {
	"A traveller told me how four rubbings were taken for Dibbs in the Drowned City.",
	"The party swam in beneath the coast. There were streets to walk on inside, and the mist turned to rain as they worked their way through them.",
	"Getting the last rubbing meant pinning the hide against the stone while the storm tried to tear it off.",
	"Dibbs got his account back in Southshore. The person handing it over left a little of Stranglethorn on his desk."
}, "You'd think an errand called Take Two With Water came with enough warning. The people doing the reading in the Drowned City might disagree.",
	"I hope Dibbs had a dry place to set the pages out.", {
	"I wonder who put those words in stone in the first place.",
	"Whatever they wrote, they thought it worth making something that would outlast a piece of paper.",
	"It waited underwater until the city came up again. Then somebody still had to stand out in the rain to read it.",
	"Your words can last a very long time. Getting somebody to listen is a separate bit of luck."
	})

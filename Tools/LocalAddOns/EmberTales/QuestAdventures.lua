local _, ns = ...

-- Road adventures built on Forever quests. Every quest ID exists in Forever's
-- QuestV2 table (wago.tools, build 1.60.1.71346); names, givers and events were
-- read on Wowhead Forever, with Wowhead Classic where Forever's page was silent.
-- The druid's feelings, conversations and afterwards are original RP.
-- Each story carries its own endings, offer topic and knowledge link.
local function Link(quest, name, zone, zoneName)
	return { quests = { quest }, questName = name, voice = "memory", zone = zone, zoneName = zoneName }
end

local function Quest(id, slug)
	return "https://www.wowhead.com/forever/quest=" .. id .. "/" .. slug
end

local adventures = {
	{
		id = "iverron_antidote", title = "The Antidote for Iverron", voice = "memory",
		note = "Shadowglen · Gathering what Dirania needed for a poisoned friend.",
		sources = { Quest(3521, "iverrons-antidote") },
		knowledge = Link(3521, "Iverron's Antidote", 1438, "Teldrassil"),
		topic = { "the antidote we made for Iverron", "antidote" },
		lines = {
			{ "SAY", "In Shadowglen, back when I was barely more than a student, a young elf named Iverron was bitten by the spiders in the webwood. Dirania Silvershine knew how to make an antidote." },
			{ "SAY", "She needed seven Hyacinth Mushrooms, four Moonpetal Lilies and the ichor of one of the very spiders that had bitten him. I fetched them as fast as I've ever run.", replies = {
				{ "Did Iverron live?", "SAY", "He did. Dirania mixed the antidote and he was sitting up by evening, complaining about the taste.", cues = { { "iverron", "he", "him", "friend" }, { "live", "lived", "survive", "survived", "ok" } } }
			} },
			{ "EMOTE", "counts off on his fingers: seven, four, one." },
			{ "SAY", "The lilies were easy. The mushrooms were slow. The ichor meant going back into the webwood, and I'll admit I went in more carefully than Iverron had.", aside = {
				"SAY", "Most of what I know about healing began with a list somebody else wrote and a reason to hurry."
			} },
			{ "SAY", "Dirania told me afterwards that every healer remembers their first antidote. I've made hundreds since. I still remember that one." }
		},
		variants = {
			hearsay = {
				{ "SAY", "Dirania Silvershine in Shadowglen likes to tell new students about Iverron, who was bitten by the webwood spiders." },
				{ "SAY", "She says a nervous young druid brought her everything for the antidote: mushrooms, lilies and spider ichor, all wrapped in his own cloak." },
				{ "SAY", "She tells it to make a point about speed. I'm fairly sure the nervous young druid was me. She has never said so, which is kind of her." },
				{ "EMOTE", "tugs at the edge of his cloak, as if checking it's still clean." }
			},
			inference = {
				{ "SAY", "Dirania's antidote for Iverron needed the ichor of the same spiders that had poisoned him. I didn't understand that until much later." },
				{ "SAY", "The cure came from the cause. Not always, but often enough that I've learnt to look there first." },
				{ "SAY", "When someone is hurt by something, I ask what that something is made of before I reach for anything else." },
				{ "EMOTE", "holds up a pinch of nothing between finger and thumb, studying it." }
			}
		},
		endings = {
			short = { { "SAY", "If anyone here is ever bitten by something, tell me straight away. I'm much faster than I was in Shadowglen." } },
			extended = {
				{ "SAY", "Years later Iverron found me in Darnassus. He'd become a hunter, and he had a spider fang on a cord round his neck." },
				{ "SAY", "He said it was from the one that bit him. I asked how he could be sure. He said he couldn't, but it made him feel better." },
				{ "SAY", "He thanked me for the mushrooms. Not the antidote, the mushrooms. He said he'd learnt that someone had gone to a lot of trouble over the slow part." },
				{ "EMOTE", "smiles and touches his own collar, where a cord would hang." }
			}
		}
	},
	{
		id = "ferocitas_jewel", title = "Tallonkai's Dreamcatcher", voice = "memory",
		note = "Teldrassil · The missing jewel and Ferocitas the Dream Eater.",
		sources = { Quest(2459, "ferocitas-the-dream-eater") },
		knowledge = Link(2459, "Ferocitas the Dream Eater", 1438, "Teldrassil"),
		topic = { "a dreamcatcher missing its jewel", "dreamcatcher" },
		lines = {
			{ "SAY", "In Dolanaar, Tallonkai Swiftroot had an emerald dreamcatcher. It was damaged and the jewel was missing. He asked me to find it." },
			{ "SAY", "The Gnarlpine furbolgs north of Starbreeze had it. Their mystics had turned strange, and one of them, Ferocitas, wore the emerald on a necklace.", replies = {
				{ "Why did they take it?", "SAY", "Ferocitas called himself the Dream Eater. I think the jewel told him he was important. Corruption often starts with a flattering trinket.", cues = { { "they", "furbolgs", "ferocitas", "gnarlpine" }, { "why", "take", "took", "steal", "stole" } } }
			} },
			{ "EMOTE", "turns an imaginary jewel between his fingers, holding it up to the light." },
			{ "SAY", "The Gnarlpine had been friends to my people once. Fighting them felt like quarrelling with a neighbour who no longer recognised you." },
			{ "SAY", "I brought the jewel back. Tallonkai mended the dreamcatcher and hung it over his door. I slept better that night than I'd expected to." }
		},
		variants = {
			hearsay = {
				{ "SAY", "Tallonkai Swiftroot in Dolanaar shows visitors his emerald dreamcatcher and tells them about the day its jewel went missing." },
				{ "SAY", "He says the Gnarlpine mystics took it, and that Ferocitas the Dream Eater wore it on his own necklace until someone brought it home." },
				{ "SAY", "He always ends by saying the Gnarlpine were not always like that. I've noticed he says it more quietly each year." },
				{ "EMOTE", "lowers his voice, as if speaking near a sleeper." }
			},
			inference = {
				{ "SAY", "The Gnarlpine furbolgs of Teldrassil turned against us, and their mystic Ferocitas took the jewel from Tallonkai's dreamcatcher." },
				{ "SAY", "A dreamcatcher is supposed to keep nightmares out. Someone who calls himself the Dream Eater wanted the one thing that stood in the way." },
				{ "SAY", "I've wondered since what was feeding Ferocitas. Something had to be giving the furbolgs nightmares before they ever went looking for ours." },
				{ "EMOTE", "glances upwards, as if at the branches of a very tall tree." }
			}
		},
		endings = {
			short = { { "SAY", "Sleep well tonight. If you have a dreamcatcher, check it still has its jewel." } },
			extended = {
				{ "SAY", "Long afterwards, a furbolg came to Dolanaar under a white cloth. Not a Gnarlpine. One of the others, from Ashenvale, who still talked to us." },
				{ "SAY", "Tallonkai showed her the dreamcatcher. She looked at the jewel for a long time and said it had never been the furbolgs' to want." },
				{ "SAY", "Then she asked if she could sit under it for a while. Tallonkai said yes. She fell asleep in the doorway, and nobody had the heart to wake her." },
				{ "EMOTE", "settles back, as if making room in a doorway." }
			}
		}
	},
	{
		id = "zenn_redemption", title = "What I Owed the Council", voice = "memory",
		note = "Teldrassil · Zenn Foulhoof, a satyr, and three Fel Cones.",
		sources = { Quest(489, "seek-redemption") },
		knowledge = Link(489, "Seek Redemption!", 1438, "Teldrassil"),
		topic = { "the satyr I should never have helped", "satyr" },
		lines = {
			{ "SAY", "When I was young, a satyr outside Dolanaar named Zenn Foulhoof asked me for a few small favours. He was polite. He paid well. I didn't ask enough questions." },
			{ "SAY", "The Council of the Forest asked them for me. They told me I'd aided an enemy of the forest, and that I'd have to seek redemption.", replies = {
				{ "How did you make amends?", "SAY", "They sent me to gather three Fel Cones, corrupted seeds, and give them to Zenn. I was told he wouldn't enjoy them. He didn't.", cues = { { "you", "amends", "redemption", "council" }, { "how", "make", "made", "fix" } } }
			}, aside = { "SAY", "A polite enemy is still an enemy. I learnt that before I learnt most of my spells." } },
			{ "EMOTE", "rubs the back of his neck, looking a little embarrassed." },
			{ "SAY", "I took the cones to him myself. He smiled at me as if we were still friends. That was the worst part of it." },
			{ "SAY", "The Council forgave me. I'm not sure I ever forgave myself, which is probably why I still check every errand twice." }
		},
		variants = {
			hearsay = {
				{ "SAY", "Every few years someone young in Teldrassil runs errands for Zenn Foulhoof, the satyr outside Dolanaar, before anyone thinks to warn them." },
				{ "SAY", "The Council of the Forest has a standard remedy. Three Fel Cones, delivered by the same hands that helped him." },
				{ "SAY", "I've heard the elders call it Zenn's lesson. I've never told anyone I was one of the pupils, until now." },
				{ "EMOTE", "raises a hand, as if admitting to something in a crowded room." }
			},
			inference = {
				{ "SAY", "The Council of the Forest didn't punish the young people who helped Zenn Foulhoof. They sent them back to him with Fel Cones." },
				{ "SAY", "I think that was wise. You had to face the satyr again, knowing what he was, and choose your side in front of him." },
				{ "SAY", "Redemption isn't saying sorry to the people you wronged. It's being seen to choose differently by the one who fooled you." },
				{ "EMOTE", "straightens slightly, as if standing before a council." }
			}
		},
		endings = {
			short = { { "SAY", "If someone very charming asks you for a favour tonight, ask what it's for. Then ask again." } },
			extended = {
				{ "SAY", "Years later a young elf in Dolanaar asked me whether the satyr outside the village was really so bad. He'd only asked her to fetch a few things." },
				{ "SAY", "I didn't lecture her. I told her what I'd fetched for him at her age, and what the Council had sent me to fetch afterwards." },
				{ "SAY", "She went quiet, then emptied her pouch onto the ground between us. Three things she'd been about to take to him." },
				{ "SAY", "We buried them together under a stone. She asked if that counted as redemption. I said it counted as getting there first." }
			}
		}
	},
	{
		id = "thistle_bear", title = "The Bear That Followed Me Home", voice = "memory",
		note = "Darkshore · Tharnariun Treetender and a rabid thistle bear.",
		sources = { Quest(2118, "plagued-lands") },
		knowledge = Link(2118, "Plagued Lands", 1439, "Darkshore"),
		topic = { "a sick bear I led back to Tharnariun", "thistle" },
		lines = {
			{ "SAY", "In Darkshore a plague was turning the thistle bears rabid. Tharnariun Treetender wanted one alive, so he could understand the sickness." },
			{ "SAY", "He gave me a trap he called Tharnariun's Hope. You set it down, a bear steps in, and for a while it calms enough to follow you.", replies = {
				{ "Did it work?", "SAY", "It did. The bear followed me all the way back like an old dog. I've rarely felt so sad walking with an animal.", cues = { { "it", "trap", "hope" }, { "work", "worked", "catch", "caught" } } }
			}, aside = { "SAY", "I've worn that shape. It's hard to lead a bear somewhere knowing what you're leading it to." } },
			{ "EMOTE", "walks two fingers slowly along his knee, followed by two more fingers lagging behind." },
			{ "SAY", "Tharnariun studied it gently. He told me every bear he understood was a bear he might save later. I believed him. I still do." },
			{ "SAY", "Afterwards he asked me to help cleanse the forest of the sick ones. I helped. I wasn't proud of it, but the bears weren't themselves any more." }
		},
		variants = {
			hearsay = {
				{ "SAY", "Tharnariun Treetender in Darkshore studied the plague that turned the thistle bears rabid. He needed live bears, and he had a trap for it." },
				{ "SAY", "A Sentinel told me she'd seen a young druid lead a bear back to him like a lost pet, talking to it the whole way." },
				{ "SAY", "She said it looked almost peaceful. I didn't tell her what the druid was saying. It was mostly an apology." },
				{ "EMOTE", "looks down at his hands for a moment." }
			},
			inference = {
				{ "SAY", "Tharnariun's trap for the plagued thistle bears was called Tharnariun's Hope. I thought that was a strange name for a trap." },
				{ "SAY", "Then I saw what it did. It calmed the bear, gave it a few quiet minutes, and let us learn from it instead of only fighting it." },
				{ "SAY", "Hope sometimes looks like that. Not a cure, just a pause long enough to understand what you're facing." },
				{ "EMOTE", "opens his hands slowly, as if setting something down gently." }
			}
		},
		endings = {
			short = { { "EMOTE", "presses one palm to the earth for a moment, as if apologising to it." } },
			extended = {
				{ "SAY", "Years later I passed through Darkshore and saw a thistle bear fishing at the edge of a stream. Healthy, fat, entirely unbothered by me." },
				{ "SAY", "Tharnariun told me the plague had thinned out in that part of the forest. Some of what he learnt from the captured bears had helped." },
				{ "SAY", "I asked if the bear I brought him had been one of those that helped. He said every one of them had. I chose to believe him." },
				{ "SAY", "So if you see a thistle bear in Darkshore, give it room. It may owe its health to one that didn't get the chance." }
			}
		}
	},
	{
		id = "remtravel_fossil", title = "The Absent-Minded Prospector", voice = "memory",
		note = "Darkshore · Escorting Prospector Remtravel in search of a fossil.",
		sources = { Quest(731, "the-absent-minded-prospector") },
		knowledge = Link(731, "The Absent Minded Prospector", 1439, "Darkshore"),
		topic = { "a prospector who forgot what he was looking for", "fossil" },
		lines = {
			{ "SAY", "Archaeologist Hollee in Auberdine asked me to look after Prospector Remtravel. He was searching for a mysterious fossil for the Explorers' League." },
			{ "SAY", "He was a dwarf of tremendous enthusiasm and very little memory. Every few steps he stopped to remember where we were going.", replies = {
				{ "Did he find the fossil?", "SAY", "Eventually. He picked it up, looked at it, and asked me what we'd come out there for. I told him. He was delighted all over again.", cues = { { "he", "remtravel", "prospector", "dwarf" }, { "find", "found", "fossil" } } }
			} },
			{ "EMOTE", "pats every pocket on his coat as if searching for something." },
			{ "SAY", "The beach was full of things that didn't want us there. Remtravel never noticed them. He was too busy explaining rock strata to me." },
			{ "SAY", "We got back to Hollee with the fossil and the prospector both intact. She thanked me for keeping track of the second one." }
		},
		variants = {
			hearsay = {
				{ "SAY", "Archaeologist Hollee in Auberdine has a story about Prospector Remtravel and his search for a fossil on the Darkshore coast." },
				{ "SAY", "She says she hired someone to keep him alive, and they came back looking more tired than any guard she'd ever seen." },
				{ "SAY", "She swears Remtravel asked the guard his name four times and called him something different each time. I answered to all of them." },
				{ "EMOTE", "rubs his forehead with two fingers." }
			},
			inference = {
				{ "SAY", "Prospector Remtravel was famous for forgetting what he'd set out to do. I think his trick was that he never forgot why he enjoyed doing it." },
				{ "SAY", "Every time he remembered the fossil, he was thrilled again. Most of us lose that the second time we hear our own plans." },
				{ "SAY", "I've thought of him whenever I've told a story too often. The trick is to be as surprised by it as the people hearing it first." },
				{ "EMOTE", "looks around with exaggerated surprise, as if seeing the camp for the first time." }
			}
		},
		endings = {
			short = { { "SAY", "What was I saying? Oh, yes. That was the story. Thank you for listening, all of you." } },
			extended = {
				{ "SAY", "I heard much later that there were other Remtravels out in the world, just as absent-minded and just as cheerful." },
				{ "SAY", "One of them, Karna Remtravel, I met in Un'Goro Crater. She was chasing a runaway robot and had forgotten what she'd named it." },
				{ "SAY", "I said I'd once walked a Remtravel along the Darkshore coast. She asked which one. I said I'd forgotten. She laughed and said I'd fit right in." },
				{ "EMOTE", "taps his temple, as if checking whether anything is still in there." }
			}
		}
	},
	{
		id = "therylune_escape", title = "Therylune's Sister", voice = "memory",
		note = "Darkshore · Leading Therylune away from the Master's Glaive.",
		sources = { Quest(945, "therylunes-escape") },
		knowledge = Link(945, "Therylune's Escape", 1439, "Darkshore"),
		topic = { "a sister who waited at the Shrine of Aessina", "Therylune" },
		lines = {
			{ "SAY", "At the Master's Glaive in southern Darkshore, cultists had surrounded a young elf named Therylune. I helped her slip away." },
			{ "SAY", "She asked me to tell her sister, Therysil, at the Shrine of Aessina in Ashenvale, that she was safe. That was her only worry.", replies = {
				{ "Did her sister believe you?", "SAY", "Not at first. She asked me what Therylune's first words were when she got free. I told her. Therysil sat down and cried.", cues = { { "sister", "therysil", "she" }, { "believe", "believed", "trust", "know" } } }
			} },
			{ "EMOTE", "glances over his shoulder, the way someone checks they're not being followed." },
			{ "SAY", "Therylune's first words were: tell Therysil I didn't do anything foolish. She was more worried about being scolded than about the cultists." },
			{ "SAY", "I've carried a great many messages since. The ones that say I'm safe are still my favourite to deliver." }
		},
		variants = {
			hearsay = {
				{ "SAY", "At the Shrine of Aessina in Ashenvale, a priestess named Therysil keeps a story about the day a stranger brought word that her sister was safe." },
				{ "SAY", "Her sister, Therylune, had been trapped by cultists at the Master's Glaive in Darkshore until someone helped her escape." },
				{ "SAY", "Therysil tells it to anyone waiting for news. I've heard her say that the hardest part is the not knowing, and the easiest is the knock at the door." },
				{ "EMOTE", "raps lightly on his own knee, twice, like a knock." }
			},
			inference = {
				{ "SAY", "When I helped Therylune away from the Master's Glaive, she didn't ask for help for herself. She asked me to tell her sister." },
				{ "SAY", "I've noticed that's often how it goes. The person in danger thinks first of the one who's waiting." },
				{ "SAY", "We spend so much effort rescuing people. We could spend a little more remembering to tell the ones who love them." },
				{ "EMOTE", "nods towards the road, as if someone is still on their way with news." }
			}
		},
		endings = {
			short = { { "SAY", "If anyone here has a sister or brother waiting for word, send it tonight. It's the best errand there is." } },
			extended = {
				{ "SAY", "I passed the Shrine of Aessina again years later. Both sisters were there, arguing cheerfully about which of them had been more foolish that day." },
				{ "SAY", "Therysil recognised me before Therylune did. She thanked me for the news, and said I'd left out the bit where her sister lost a shoe." },
				{ "SAY", "Therylune said it hadn't been lost, it had been sacrificed to the escape. They argued about that for the rest of the afternoon." },
				{ "SAY", "I left them to it. Some arguments are a sign that everyone made it home." }
			}
		}
	},
	{
		id = "elunes_tear", title = "Elune's Tear on Iris Lake", voice = "memory",
		note = "Ashenvale · Bringing Elune's Tear to Pelturas in Astranaar.",
		sources = { Quest(1033, "elunes-tear") },
		knowledge = Link(1033, "Elune's Tear", 1440, "Ashenvale"),
		topic = { "the tear I fetched from Iris Lake", "tear" },
		lines = {
			{ "SAY", "In Astranaar a girl named Relara had been sick. Orendil's cure hadn't saved her. Her family asked for Elune's Tear, from the isle in Iris Lake, east of the town." },
			{ "SAY", "I didn't ask what they'd do with it. Grief has its own reasons, and it wasn't my place to question them.", replies = {
				{ "What is Elune's Tear?", "SAY", "A small stone that glows like moonlight on water. I've heard it called many things. Holding it, I thought only of the girl.", cues = { { "tear", "elune", "it", "stone" }, { "what", "is", "was" } } }
			} },
			{ "EMOTE", "cups his hands together, as if holding something small and luminous." },
			{ "SAY", "I swam out to the isle at dusk. Iris Lake was very still. I found the Tear and swam back with it held above the water the whole way." },
			{ "SAY", "I brought it to Pelturas in Astranaar, as I'd been asked. He took it very carefully and thanked me without saying more. I didn't ask him to." }
		},
		variants = {
			hearsay = {
				{ "SAY", "People in Astranaar still speak gently of Relara, a girl whom Orendil's cure couldn't save." },
				{ "SAY", "Her family asked for Elune's Tear from the isle in Iris Lake. Someone swam out to fetch it and brought it to Pelturas." },
				{ "SAY", "Nobody in Astranaar talks about what it was for. That silence is part of the story, and I've decided to keep it." },
				{ "EMOTE", "holds a finger briefly to his lips." }
			},
			inference = {
				{ "SAY", "When Orendil's cure failed Relara, her family sent for Elune's Tear from Iris Lake. I think they needed something to do with their hands." },
				{ "SAY", "Grief is like that. You ask for the impossible thing because it's the only thing left that feels like trying." },
				{ "SAY", "I fetched it without asking questions. I've never regretted that. Sometimes helping means not needing to understand." },
				{ "EMOTE", "looks up towards the moon for a moment.", away = "looks up at the sky for a moment." }
			}
		},
		endings = {
			short = { { "EMOTE", "bows his head briefly, towards the east." } },
			extended = {
				{ "SAY", "I went back to Iris Lake many years later. The isle was the same. Someone had left a small ring of white flowers at the water's edge." },
				{ "SAY", "A Sentinel told me Relara's family came every spring. They didn't swim out any more. They just sat on the shore until the moon rose." },
				{ "SAY", "I sat a little way off and waited with them. Nobody spoke. It felt like the right thing to do." },
				{ "SAY", "Elune's Tear wasn't a cure. I don't think anyone expected it to be. I think it was a way of saying her name to the moon." }
			}
		}
	},
	{
		id = "young_lovers", title = "Maybell and Tommy Joe", voice = "memory",
		note = "Elwynn Forest · A love letter, an invisibility liquor and two farms.",
		sources = { Quest(106, "young-lovers"), Quest(114, "the-escape") },
		knowledge = { quests = { 106, 114 }, questName = "Young Lovers", voice = "memory", zone = 1429, zoneName = "Elwynn Forest" },
		topic = { "two young lovers from rival farms", "Maybell" },
		lines = {
			{ "SAY", "In Elwynn, Maybell Maclure gave me a love letter to carry to Tommy Joe Stonefield. He was waiting down by the river, west of the Stonefield farm." },
			{ "SAY", "The Maclures and the Stonefields don't get on. So their youngest had decided, naturally, to fall in love with each other.", replies = {
				{ "What did Tommy Joe say?", "SAY", "He read it twice, grinned like an idiot and asked me to help him see her. He had a plan. It involved invisibility liquor.", cues = { { "tommy", "joe", "he", "him" }, { "say", "said", "reply", "answer" } } }
			}, aside = { "SAY", "I've seen wars that were less complicated than two neighbouring farms in Elwynn." } },
			{ "EMOTE", "folds an imaginary letter very carefully and tucks it into his shirt." },
			{ "SAY", "The liquor came from William Pestle in Goldshire, by way of a note from Gramma Stonefield, who was on the young ones' side and pretended she wasn't." },
			{ "SAY", "I took the Invisibility Liquor to Maybell. She thanked me, gave me a healing potion and was gone before I'd finished saying good luck." }
		},
		variants = {
			hearsay = {
				{ "SAY", "Ask in Goldshire about Maybell Maclure and Tommy Joe Stonefield. Two farms that don't speak, and two young ones who spoke to each other anyway." },
				{ "SAY", "The story goes that letters went back and forth by any traveller who'd carry them, and that Maybell finally slipped away with an invisibility liquor." },
				{ "SAY", "Everyone tells it differently. In every version, Gramma Stonefield knew all along. I'm inclined to believe that part most." },
				{ "EMOTE", "winks, as if sharing a secret with an old woman." }
			},
			inference = {
				{ "SAY", "Maybell Maclure and Tommy Joe Stonefield fell in love across a feud in Elwynn. Their families never helped. Gramma Stonefield and a few travellers did." },
				{ "SAY", "I noticed the letters were carried by strangers. People with no stake in the feud. I think the young ones chose us on purpose." },
				{ "SAY", "Sometimes it takes an outsider to carry something across a line everyone else has stopped seeing as crossable." },
				{ "EMOTE", "draws a line in the dirt with his boot, then steps over it.", away = "draws a line with one finger, then steps a hand across it." }
			}
		},
		endings = {
			short = { { "SAY", "If anyone here is carrying a letter for someone, don't let me keep you. Go and deliver it." } },
			extended = {
				{ "SAY", "Some years later I passed the two farms again. The fence between them had a gate in it. It hadn't before." },
				{ "SAY", "Gramma Stonefield was sitting by the gate with a basket of beans. She said the young ones had put it in, and nobody had had the nerve to take it out." },
				{ "SAY", "I asked if the families talked now. She said no, not really. But they used the same gate, and that was a start." },
				{ "SAY", "I asked about Maybell and Tommy Joe. She pointed to a small house between the farms and told me to keep my voice down, the baby was sleeping." }
			}
		}
	},
	{
		id = "old_blanchy", title = "Oats for Old Blanchy", voice = "memory",
		note = "Westfall · Verna Furlbrow's tired horse and eight handfuls of oats.",
		sources = { Quest(151, "poor-old-blanchy") },
		knowledge = Link(151, "Poor Old Blanchy", 1436, "Westfall"),
		topic = { "a tired old horse in Westfall", "Blanchy" },
		lines = {
			{ "SAY", "In Westfall, Verna Furlbrow's wagon had broken down. Her horse, Old Blanchy, was so exhausted she could barely stand." },
			{ "SAY", "Verna asked me for eight handfuls of oats from the farms to the southwest. The farms were mostly abandoned. The oats were still there.", replies = {
				{ "Did Blanchy recover?", "SAY", "She ate every last oat and then looked at me as if to ask where the ninth handful was. I took that as a good sign.", cues = { { "blanchy", "horse", "she" }, { "recover", "better", "ok", "well" } } }
			} },
			{ "EMOTE", "holds out a flat, open palm, the way you'd offer oats to a horse." },
			{ "SAY", "I talked to Blanchy while she ate. A druid can't promise a horse much, but I told her the road wasn't her fault." },
			{ "SAY", "Verna gave me an old blanket of Blanchy's as thanks. I still have it. It still smells faintly of horse and Westfall dust." }
		},
		variants = {
			hearsay = {
				{ "SAY", "The Furlbrows in Westfall had a horse called Old Blanchy, who was worn out after their wagon broke down on the road." },
				{ "SAY", "Verna Furlbrow sent travellers to gather oats from the empty farms to the southwest. Blanchy ate everything that came back." },
				{ "SAY", "I'm told she's still around, sleeping in the sun near their camp. I'd like to think she remembers who brought the oats. I doubt it. Horses are practical." },
				{ "EMOTE", "rubs his palm as if brushing a horse's neck." }
			},
			inference = {
				{ "SAY", "The Furlbrows lost almost everything when they left their farm. What they had left was a broken wagon and Old Blanchy." },
				{ "SAY", "Verna didn't ask me for help with the wagon. She asked for oats for the horse. That told me everything about her." },
				{ "SAY", "When people have lost a great deal, they often look after the one thing that's still breathing first. I respect that more than most priorities." },
				{ "EMOTE", "glances at his own pack animal, or where one would stand." }
			}
		},
		endings = {
			short = { { "EMOTE", "pats the folded blanket at his side, as if it were a horse's neck." } },
			extended = {
				{ "SAY", "I passed the Furlbrows' camp again much later. The wagon still hadn't been fixed. Blanchy was grazing beside it, slower but content." },
				{ "SAY", "Verna said the farms to the southwest were too dangerous to visit now, but that travellers still left oats by the camp when they passed." },
				{ "SAY", "She didn't know who'd started it. I told her I had no idea either. I'd brought a handful myself, so it wasn't strictly a lie." },
				{ "SAY", "If you go through Westfall, take some oats. Blanchy won't thank you, but Verna will." }
			}
		}
	},
	{
		id = "green_hills", title = "The Pages of Green Hills", voice = "memory",
		note = "Stranglethorn Vale · Barnil and Nesingwary's scattered manuscript.",
		sources = { Quest(338, "the-green-hills-of-stranglethorn") },
		knowledge = Link(338, "The Green Hills of Stranglethorn", 1434, "Stranglethorn Vale"),
		topic = { "Nesingwary's lost manuscript", "Nesingwary" },
		lines = {
			{ "SAY", "At Nesingwary's camp in Stranglethorn, Barnil told me the wind had scattered the pages of Master Nesingwary's novel, The Green Hills of Stranglethorn." },
			{ "SAY", "Four chapters, scattered across the whole jungle. Every hunter and traveller in Stranglethorn was finding a page here and there.", replies = {
				{ "What's the book about?", "SAY", "Hunting, mostly, and the jungle. I read every page I found. It's better written than I expected and far more confident than I'd be.", cues = { { "book", "novel", "it", "manuscript" }, { "what", "about" } } }
			} },
			{ "EMOTE", "turns the pages of an invisible book, slowly, reading." },
			{ "SAY", "I didn't share Nesingwary's love of the hunt. I did share his love of the place. You can hear it in the pages, even the ones about tigers." },
			{ "SAY", "I brought Barnil all four chapters in the end. He fussed over them like a parent. I asked if Nesingwary would thank me. Barnil said he'd want edits." }
		},
		variants = {
			hearsay = {
				{ "SAY", "Barnil at Nesingwary's camp tells everyone about the day the wind took Master Nesingwary's manuscript and scattered it across Stranglethorn." },
				{ "SAY", "Hunters, travellers and, he swears, a night elf druid brought the pages back, chapter by chapter, until The Green Hills of Stranglethorn was whole." },
				{ "SAY", "He says the druid read every page before handing it in. That one's true. I wanted to know how it ended." },
				{ "EMOTE", "looks very slightly guilty." }
			},
			inference = {
				{ "SAY", "Hemet Nesingwary's novel blew across Stranglethorn page by page, and dozens of strangers brought it back for Barnil." },
				{ "SAY", "None of them were paid much. I think most of them simply couldn't bear the thought of a story left half-finished." },
				{ "SAY", "I understand that instinct. It's the same reason I keep going when a fire burns low and only one listener is left awake." },
				{ "EMOTE", "glances around the circle, as if counting who's still listening." }
			}
		},
		endings = {
			short = { { "SAY", "If you find a stray page somewhere in Stranglethorn, take it to Barnil. He'll know where it goes." } },
			extended = {
				{ "SAY", "Barnil eventually let me read the whole manuscript, all four chapters together. It was strange reading it in order after finding it in pieces." },
				{ "SAY", "The chapter I liked best was the one I'd found tangled in a tree near a river. It was about rain on the jungle at night." },
				{ "SAY", "I told Barnil. He looked surprised and said most people prefer the chapter with the panther. I said I'd heard enough about panthers." },
				{ "SAY", "He laughed and wrote something in the margin. I've always wondered whether it was a note to Nesingwary about me." }
			}
		}
	},
	{
		id = "boar_ribs", title = "Ribs for Ragnar Thunderbrew", voice = "memory",
		note = "Dun Morogh · Crag boar ribs and a mug of Rhapsody Malt.",
		sources = { Quest(384, "beer-basted-boar-ribs") },
		knowledge = Link(384, "Beer Basted Boar Ribs", 1426, "Dun Morogh"),
		topic = { "Ragnar Thunderbrew's beer-basted ribs", "ribs" },
		lines = {
			{ "SAY", "In Kharanos, Ragnar Thunderbrew offered to teach me his beer-basted boar ribs. All I had to bring were six crag boar ribs and a mug of Rhapsody Malt." },
			{ "SAY", "I'm a druid. I don't usually hunt boars for their ribs. I explained this. Ragnar said that was very interesting and handed me a sack.", replies = {
				{ "Were the ribs good?", "SAY", "They were extraordinary. I'm not proud of how many I ate. Ragnar said that was the correct response to his cooking.", cues = { { "ribs", "food", "they", "it" }, { "good", "taste", "tasty", "were" } } }
			}, aside = { "SAY", "Dwarven hospitality doesn't take no for an answer. It barely takes yes, because it's already pouring." } },
			{ "EMOTE", "mimes basting something with a brush, very seriously." },
			{ "SAY", "The Rhapsody Malt was the easy part. The ribs meant crag boars, and the crag boars of Dun Morogh have strong views about their ribs." },
			{ "SAY", "Ragnar basted them over the fire, telling me about every brew in the inn. By the time they were ready, I'd learnt more about malt than about cooking." }
		},
		variants = {
			hearsay = {
				{ "SAY", "Ask anyone in Kharanos about Ragnar Thunderbrew's beer-basted boar ribs. Six crag boar ribs and a mug of Rhapsody Malt, and he'll teach you the whole recipe." },
				{ "SAY", "A dwarf at the inn told me the strangest student Ragnar ever had was a night elf who kept apologising to the boars." },
				{ "SAY", "I told him I didn't know who that could have been. He looked at me for a long time and bought me another mug." },
				{ "EMOTE", "raises an imaginary mug with a sheepish nod." }
			},
			inference = {
				{ "SAY", "Ragnar Thunderbrew teaches his boar ribs to anyone who brings him the ribs and the malt. He could charge for the recipe. He doesn't." },
				{ "SAY", "I think for dwarves, a recipe isn't property. It's a reason for someone to come back and sit at your table." },
				{ "SAY", "I've given away a few stories the same way. Not to keep them going, but so there'll be another fire with someone I know at it." },
				{ "EMOTE", "pats his stomach, remembering." }
			}
		},
		endings = {
			short = { { "SAY", "If anyone has ribs tonight, I won't say no. I'll apologise to the boar, but I won't say no." } },
			extended = {
				{ "SAY", "Years later I made Ragnar's ribs for a camp of night elves in Ashenvale. They were very suspicious of the malt." },
				{ "SAY", "A Sentinel asked where I'd learnt to cook like a dwarf. I said Kharanos. She said that explained the smell on my cloak." },
				{ "SAY", "By the end of the evening, she'd asked for the recipe twice and denied asking once. I gave it to her anyway." },
				{ "SAY", "So if you ever meet a Sentinel in Ashenvale who makes surprisingly good ribs, tell her Ragnar sends his regards." }
			}
		}
	},
	{
		id = "yeti_fur", title = "Are We There, Yeti?", voice = "memory",
		note = "Winterspring · Thick yeti fur for Umi Rumplesnicker in Everlook.",
		sources = { Quest(3783, "are-we-there-yeti") },
		knowledge = Link(3783, "Are We There, Yeti?", 1452, "Winterspring"),
		topic = { "the mechanical yeti in Everlook", "yeti" },
		lines = {
			{ "SAY", "In Everlook, a gnome called Umi Rumplesnicker was building a mechanical yeti. She needed ten thick yeti furs to make it convincing." },
			{ "SAY", "The yetis in the caves to the southeast were in no mood to part with their fur. I came back with ten, and with considerably less of my own patience.", replies = {
				{ "What was the yeti for?", "SAY", "Umi wouldn't tell me. She just smiled. I later heard it involved surprising people. I've decided not to ask further.", cues = { { "yeti", "it", "machine", "mechanical" }, { "for", "why", "what" } } }
			} },
			{ "EMOTE", "raises both arms high and growls softly, then lowers them, embarrassed.", away = "raises both arms high and growls softly, then lowers them." },
			{ "SAY", "When I brought her the furs, she showed me the frame. It was terrifying, even half finished, even with one eye hanging loose." },
			{ "SAY", "She asked whether I thought it looked like a real yeti. I said a real yeti had looked very much like that when I was taking its fur." }
		},
		variants = {
			hearsay = {
				{ "SAY", "The goblins of Everlook tell a story about Umi Rumplesnicker, the gnome who built a mechanical yeti out of real yeti fur." },
				{ "SAY", "Travellers brought her ten thick furs from the caves to the southeast. Then, they say, the yeti started turning up in unexpected places." },
				{ "SAY", "Nobody agrees on what happened next. Everybody agrees that the shrieking could be heard from the other side of town." },
				{ "EMOTE", "covers a grin with one hand." }
			},
			inference = {
				{ "SAY", "Umi Rumplesnicker of Everlook built a mechanical yeti and covered it in real yeti fur. I wondered why anyone would want such a thing." },
				{ "SAY", "Winterspring is a cold, quiet place. People there are a long way from home. I think Umi wanted to make them laugh, even if they screamed first." },
				{ "SAY", "Some people bring warmth with a fire. Some bring it with a joke that takes three weeks and ten yeti furs to tell." },
				{ "EMOTE", "rubs his arms against an imagined cold." }
			}
		},
		endings = {
			short = { { "SAY", "If something large and furry jumps out at you in Everlook, check whether it ticks before you run." } },
			extended = {
				{ "SAY", "I was back in Everlook months later. A goblin ran past me screaming, followed by a large and very loud yeti." },
				{ "SAY", "I nearly took bear form. Then the yeti stopped, made a clanking sound and fell over. Umi popped out from behind a crate, delighted." },
				{ "SAY", "She asked how I'd recognised it. I said I'd recognised the fur. She said that was cheating and she'd have to make a new one." },
				{ "SAY", "I left Everlook early the next morning. I didn't want to contribute the fur for that one too." }
			}
		}
	},
	{
		id = "ame01_escort", title = "A-Me 01 Goes Home", voice = "memory",
		note = "Un'Goro Crater · Escorting a runaway robot to Karna Remtravel.",
		sources = { Quest(4245, "chasing-a-me-01") },
		knowledge = Link(4245, "Chasing A-Me 01", 1449, "Un'Goro Crater"),
		topic = { "a robot I walked across Un'Goro", "robot" },
		lines = {
			{ "SAY", "In Un'Goro Crater I found a broken-down robot called A-Me 01. Its casing was damaged. I flipped a switch, and it sat up and looked at me." },
			{ "SAY", "It belonged to Karna Remtravel, who'd lost track of it. I agreed to walk it back to her through the crater.", replies = {
				{ "What did the robot say?", "SAY", "Mostly beeping, and a lot of whirring when it saw the dinosaurs. I'm told that's normal. I found it very relatable.", cues = { { "robot", "it", "a-me", "ame" }, { "say", "said", "talk", "talked" } } }
			} },
			{ "EMOTE", "walks stiffly for a step or two, arms bent like a little machine." },
			{ "SAY", "Un'Goro has a lot of large things with teeth. A-Me 01 was not built for fighting. I spent most of the walk standing between it and the teeth." },
			{ "SAY", "Karna was overjoyed. She said the mithril casing needed replacing and promised it would be good as new. A-Me 01 beeped at me as I left." }
		},
		variants = {
			hearsay = {
				{ "SAY", "A gnome in Un'Goro Crater, Karna Remtravel, told me about her little robot A-Me 01, who wandered off into the jungle one day." },
				{ "SAY", "A traveller found it, flipped its switch and walked it back to her, past every raptor and devilsaur in the crater." },
				{ "SAY", "She says A-Me 01 still beeps whenever a night elf passes. She doesn't know why. I've never told her." },
				{ "EMOTE", "gives a small, sheepish wave." }
			},
			inference = {
				{ "SAY", "A-Me 01 was a little robot that wandered off in Un'Goro Crater. It wasn't built for the jungle. It just wanted to see things." },
				{ "SAY", "I thought about that walking it back to Karna Remtravel. It was the most curious creature I'd met in the crater, and it wasn't even alive." },
				{ "SAY", "Curiosity doesn't care what you're made of. It gets everyone into trouble eventually, and somebody has to walk them home." },
				{ "EMOTE", "glances around as if expecting something enormous to appear." }
			}
		},
		endings = {
			short = { { "EMOTE", "beeps softly, twice, and looks faintly embarrassed about it." } },
			extended = {
				{ "SAY", "On my next visit to Un'Goro, A-Me 01 rolled up to me in its new mithril casing. It followed me halfway to the hot springs." },
				{ "SAY", "Karna came running after it, out of breath. She said it had escaped again the moment it heard I was in the crater." },
				{ "SAY", "I walked it back to her a second time. This time it stopped to look at every flower. I didn't hurry it." },
				{ "SAY", "Karna said I was a bad influence. I said I was a druid, and that looking at flowers was a perfectly good use of a robot." }
			}
		}
	},
	{
		id = "linken_flame", title = "Linken's Golden Flame", voice = "memory",
		note = "Un'Goro Crater · Blazerunner, a silver totem and Fire Plume Ridge.",
		sources = { Quest(3962, "its-dangerous-to-go-alone") },
		knowledge = Link(3962, "It's Dangerous to Go Alone", 1449, "Un'Goro Crater"),
		topic = { "Linken and the Golden Flame", "Linken" },
		lines = {
			{ "SAY", "In Un'Goro I met a man called Linken who had lost his memory and most of his sword. He said it was dangerous to go alone. Then he sent me alone." },
			{ "SAY", "The task was at Fire Plume Ridge, south of Marshal's Refuge. A fire elemental called Blazerunner guarded the Golden Flame, wrapped in a protective aura.", replies = {
				{ "How did you beat it?", "SAY", "With the Silver Totem of Aquementas. Water against fire, an old idea. It stripped the aura away, and the rest was simply very hot work.", cues = { { "it", "blazerunner", "elemental", "him" }, { "beat", "defeat", "kill", "how" } } }
			} },
			{ "EMOTE", "fans himself as if standing too close to lava." },
			{ "SAY", "I brought the Golden Flame from the cave. Linken offered me his sword or the spirit of Aquementas, and threw in a boomerang besides." },
			{ "SAY", "I still have the boomerang. It always comes back. I find that very comforting, considering how few things do." }
		},
		variants = {
			hearsay = {
				{ "SAY", "Travellers in Un'Goro tell a story about Linken, a man with no memory, a broken sword and a boomerang, who sends strangers on strange errands." },
				{ "SAY", "One of them took the Silver Totem of Aquementas to Fire Plume Ridge, stripped Blazerunner of its aura and brought back the Golden Flame." },
				{ "SAY", "They say Linken thanked the traveller with the same words every time. It's dangerous to go alone. Take this." },
				{ "EMOTE", "holds out an empty hand, offering something invisible." }
			},
			inference = {
				{ "SAY", "Linken didn't remember who he was, but he remembered how to send people off with a gift and a warning." },
				{ "SAY", "I think the habits we keep when everything else is gone tell us more about ourselves than any memory could." },
				{ "SAY", "He'd forgotten his name. He hadn't forgotten to give something to the person setting out. I'd like to be remembered for that too." },
				{ "EMOTE", "turns an imaginary boomerang over in his hands." }
			}
		},
		endings = {
			short = { { "SAY", "It's dangerous to go alone. I haven't got a sword for you, but you can have a story." } },
			extended = {
				{ "SAY", "Linken's memory came back in pieces, I heard later. Each time someone did an errand for him, he remembered a little more." },
				{ "SAY", "The last time I saw him he knew his own name, and he knew mine, which surprised me more." },
				{ "SAY", "He asked whether I still had the boomerang. I threw it. It came back, and he laughed for the first time I'd ever heard." },
				{ "EMOTE", "makes a small throwing motion, then catches nothing with a satisfied nod." }
			}
		}
	},
	{
		id = "videre_elixir", title = "The Videre Elixir", voice = "memory",
		note = "Feralas and Winterspring · Gregan Brewspewer and Donova Snowden.",
		sources = { Quest(3909, "the-videre-elixir") },
		knowledge = Link(3909, "The Videre Elixir", 1452, "Winterspring"), -- Donova Snowden gives and takes it
		topic = { "an elixir for seeing the dead", "Videre" },
		lines = {
			{ "SAY", "Donova Snowden in Winterspring was helping Linken recover his memory and finish his sword. She needed something called the Videre Elixir." },
			{ "SAY", "The only one who knew how to make it was Gregan Brewspewer, in northern Feralas. So I went from snow to jungle, which my boots still resent.", replies = {
				{ "What does the elixir do?", "SAY", "It lets you see what the dead see, I was told. Gregan made a point of mentioning the price. I made a point of not drinking it.", cues = { { "elixir", "videre", "it" }, { "what", "do", "does" } } }
			} },
			{ "EMOTE", "holds up an imaginary vial and squints suspiciously at it." },
			{ "SAY", "Gregan was a dwarf with strong opinions about everything, especially brewing. He made me fetch half his ingredients before he'd make any of it." },
			{ "SAY", "I brought one vial back to Donova. She held it up to the light and said yes, it was real. I was glad to hand it over." }
		},
		variants = {
			hearsay = {
				{ "SAY", "Donova Snowden in Winterspring tells about the Videre Elixir, a brew she needed for Linken's sword, made only by Gregan Brewspewer in Feralas." },
				{ "SAY", "She sent a traveller from the snow to the jungle and back. She says he returned sunburnt on one side and frostbitten on the other." },
				{ "SAY", "I'd like it known that it was only one ear that was frostbitten. The sunburn was everywhere." },
				{ "EMOTE", "touches one ear tenderly." }
			},
			inference = {
				{ "SAY", "The Videre Elixir lets you see the world the way the dead do. Donova Snowden needed it to help Linken get his memory back." },
				{ "SAY", "I've thought about that. To find out who you were, you have to look where the dead look, at everything you've left behind." },
				{ "SAY", "Maybe that's why remembering hurts. It's a kind of visit to a place you can't stay in." },
				{ "EMOTE", "looks past the listeners for a moment, at nothing in particular." }
			}
		},
		endings = {
			short = { { "SAY", "If anyone ever offers you a drink that lets you see the dead, ask for water instead." } },
			extended = {
				{ "SAY", "Months later, Donova told me the elixir had worked. Linken had seen enough to remember his own sword, and to finish it." },
				{ "SAY", "I asked whether she'd tried it herself. She said once, and that she'd seen a great many people she'd been meaning to write to." },
				{ "SAY", "She said she'd written to all of them since. Some of them were still alive. Some letters she just burned, which she said was the same thing." },
				{ "EMOTE", "is quiet for a breath, then nods." }
			}
		}
	},
	{
		id = "sprite_darters", title = "Freedom for the Sprite Darters", voice = "memory",
		note = "Feralas · Freeing Kindal Moonweaver's sprite darters from the Grimtotem.",
		sources = { Quest(2969, "freedom-for-all-creatures") },
		knowledge = Link(2969, "Freedom for All Creatures", 1444, "Feralas"),
		topic = { "the sprite darters in the Grimtotem pen", "darters" },
		lines = {
			{ "SAY", "In Feralas, the Grimtotem had penned up sprite darters, those tiny bright dragons. Kindal Moonweaver had a Bamboo Cage Key and a very short window." },
			{ "SAY", "We had six minutes to open the pen and get the darters out alive. At least six of them, and Kindal too. Jer'kai stayed behind to cover us.", replies = {
				{ "Did you save them?", "SAY", "Enough of them, and Kindal. The darters went off like sparks from a fire. I've never seen anything so glad to be free.", cues = { { "them", "darters", "sprites" }, { "save", "saved", "free", "freed", "rescue" } } }
			} },
			{ "EMOTE", "flicks his fingers outwards, like sparks scattering into the dark." },
			{ "SAY", "I used every healing spell I knew on those darters. They're so small that you can heal one completely and it hardly notices." },
			{ "SAY", "Afterwards Kindal and Jer'kai talked about striking back at the Grimtotem. I sat with the darters until they'd all flown off." }
		},
		variants = {
			hearsay = {
				{ "SAY", "Kindal Moonweaver in Feralas tells about the day she freed the sprite darters from the Grimtotem pen with a Bamboo Cage Key and six minutes." },
				{ "SAY", "She says Jer'kai held the line while she and a druid got the darters out. She mentions the druid fussing over every single one." },
				{ "SAY", "She's not wrong. Some of them were very small, and I don't believe in letting the small ones be the ones left behind." },
				{ "EMOTE", "cups one hand protectively, as if sheltering something tiny." }
			},
			inference = {
				{ "SAY", "The Grimtotem penned sprite darters in Feralas. Kindal Moonweaver freed them with only minutes to spare, and Jer'kai covered the escape." },
				{ "SAY", "I've wondered why the Grimtotem wanted them. Power, probably. Darters are full of a kind of light that others would like to bottle." },
				{ "SAY", "Some things are only valuable as long as they're free. A caged sprite darter is just a dim little lizard. Out in the air, it's a spark." },
				{ "EMOTE", "watches an imaginary spark rise until it disappears." }
			}
		},
		endings = {
			short = { { "EMOTE", "lets a spark from the fire rise without reaching for it.", away = "opens his hand as if letting something tiny fly away." } },
			extended = {
				{ "SAY", "Kindal told me later that a few of the darters stayed near Feathermoon afterwards. They liked to sit on the tops of the lanterns." },
				{ "SAY", "On my next visit, one of them landed on my shoulder and refused to move for most of an hour." },
				{ "SAY", "Kindal said it remembered me. I said darters don't remember anything. She said, tell that to the darter." },
				{ "SAY", "So I sat still until it was ready to go. It seemed the polite thing to do for someone I'd once carried out of a cage." }
			}
		}
	},
	{
		id = "galen_escape", title = "Galen's Strongbox", voice = "memory",
		note = "Swamp of Sorrows · Escorting Galen out of the Fallow Sanctuary.",
		sources = { Quest(1393, "galens-escape") },
		knowledge = Link(1393, "Galen's Escape", 1435, "Swamp of Sorrows"),
		topic = { "a man who wanted his strongbox back", "Galen" },
		lines = {
			{ "SAY", "In the Swamp of Sorrows I found a man called Galen caged in the Fallow Sanctuary. He begged me to get him out. I did." },
			{ "SAY", "Once we were clear, he told me where his camp was, north of Stonard, and about his strongbox, hidden there with a latch underneath.", replies = {
				{ "What was in the box?", "SAY", "A buckler, a few coins and the kind of personal things a man doesn't trust anyone with. He let me keep the buckler as thanks.", cues = { { "box", "strongbox", "it", "inside" }, { "what", "was", "in" } } }
			}, aside = { "SAY", "It's a strange thing, a man more worried about his strongbox than his rescue. I've learnt not to judge it." } },
			{ "EMOTE", "feels along the underside of an imaginary box for a hidden latch." },
			{ "SAY", "The Swamp of Sorrows lives up to its name. I don't think Galen had any idea how close he'd come. He talked about money all the way out." },
			{ "SAY", "Alliance and Horde both thanked me for that one, which was a first. I suppose nobody wanted anyone left in that cage." }
		},
		variants = {
			hearsay = {
				{ "SAY", "Travellers in the Swamp of Sorrows talk about Galen, who was caged in the Fallow Sanctuary until a stranger led him out." },
				{ "SAY", "He sent his rescuer to his camp north of Stonard, to a strongbox with a hidden latch, and let them keep what they found." },
				{ "SAY", "Both Alliance and Horde speak of it kindly, which is rare in that swamp. Some rescues don't belong to either side." },
				{ "EMOTE", "spreads his hands, palms up, towards both sides of the circle." }
			},
			inference = {
				{ "SAY", "Galen spent the whole escape from the Fallow Sanctuary talking about his strongbox. I thought he was ungrateful. Later I thought he was scared." },
				{ "SAY", "When you've been caged, the thing you own becomes proof you're still yourself. He needed that box more than he needed my sympathy." },
				{ "SAY", "So when I found it and opened the latch, I didn't take anything except what he offered. It wasn't treasure. It was his." },
				{ "EMOTE", "closes an imaginary lid, gently." }
			}
		},
		endings = {
			short = { { "SAY", "Keep something small that's yours, wherever you're going. It helps more than you'd think." } },
			extended = {
				{ "SAY", "I met Galen once more, in Stormwind of all places. He was selling trinkets from a small stall and looked well." },
				{ "SAY", "He didn't recognise me at first. When he did, he went very quiet and then showed me what he kept behind the counter." },
				{ "SAY", "It was the strongbox. Empty now, he said. He kept it to remember that things can be opened from underneath." },
				{ "SAY", "I've thought about that ever since. Some doors only open when you stop pushing at the front of them." }
			}
		}
	},
	{
		id = "janice_charm", title = "Janice Felstone's Charm", voice = "memory",
		note = "Western Plaguelands · A ghost girl and her broken good luck charm.",
		sources = { Quest(5051, "two-halves-become-one") },
		knowledge = Link(5051, "Two Halves Become One", 1422, "Western Plaguelands"),
		topic = { "a little ghost and her good luck charm", "charm" },
		lines = {
			{ "SAY", "On the Felstone Farm in the Western Plaguelands lives the ghost of a girl called Janice Felstone. She'd lost half of her good luck charm." },
			{ "SAY", "She had one half. The other was somewhere on the farm. She asked me, very politely, if I'd find it so it could be whole again.", replies = {
				{ "What happened to her?", "SAY", "The plague took the farm. Janice stayed with her charm. I never asked her more than that, and she never offered.", cues = { { "her", "janice", "girl", "she" }, { "what", "happened", "die", "died" } } }
			} },
			{ "EMOTE", "presses two hands together, as if fitting two halves into one." },
			{ "SAY", "I searched the farm. It was not a kind place any more. I found the other half under things I won't describe." },
			{ "SAY", "When I gave Janice the charm, she held it up and smiled. Then she gave it back to me, whole, and she was gone. Free, I hope." }
		},
		variants = {
			hearsay = {
				{ "SAY", "People who travel the Western Plaguelands speak of Janice Felstone, a ghost girl on her family's farm, who asks for the other half of her good luck charm." },
				{ "SAY", "They say that when someone finally put the halves together for her, she gave the charm away and was never seen again." },
				{ "SAY", "I like to think that's true. The charm I carry is warm sometimes, for no reason I can explain." },
				{ "EMOTE", "touches a small pendant at his chest." }
			},
			inference = {
				{ "SAY", "Janice Felstone's ghost stayed on her farm in the Plaguelands until her good luck charm was whole again. Then she let it go, and herself with it." },
				{ "SAY", "I think she was waiting for things to be put right. Not big things. Just that one small thing in her hands." },
				{ "SAY", "Not every haunting needs fighting. Some just need someone patient enough to look for a missing piece." },
				{ "EMOTE", "looks down at his open hands for a moment." }
			}
		},
		endings = {
			short = { { "EMOTE", "turns a small charm in his fingers, then tucks it safely away." } },
			extended = {
				{ "SAY", "I've carried Janice's charm ever since. I don't know if it's lucky. I've never had the nerve to test it properly." },
				{ "SAY", "A child in Southshore once asked what it was. I told her the story. She asked if she could hold it for a moment." },
				{ "SAY", "She held it in both hands and said it felt warm. Then she gave it back without being asked, very carefully." },
				{ "SAY", "I think Janice would have liked that. A girl holding her charm for a moment, then giving it back. That's all she'd wanted." }
			}
		}
	},
	{
		id = "darrowshire_battle", title = "The Battle of Darrowshire", voice = "memory",
		note = "Eastern Plaguelands · Pamela, the Relic Bundle and a battle fought again.",
		sources = { Quest(5721, "the-battle-of-darrowshire") },
		knowledge = Link(5721, "The Battle of Darrowshire", 1423, "Eastern Plaguelands"),
		topic = { "the battle that was fought again at Darrowshire", "Darrowshire" },
		lines = {
			{ "SAY", "In the ruins of Darrowshire there's a little ghost called Pamela. She waits for her father, Captain Joseph Redpath, who never came home from the battle." },
			{ "SAY", "I placed a Relic Bundle in the town square. The spirits of the battle rose and fought it again, right there in front of me.", replies = {
				{ "What did you have to do?", "SAY", "Keep Davil Lightfire alive until Horgus fell, and keep Captain Redpath alive until his corrupted self appeared. Then end that one.", cues = { { "you", "battle", "it" }, { "what", "do", "did", "have" } } }
			} },
			{ "EMOTE", "is still for a long moment, looking at nothing." },
			{ "SAY", "After the corrupted Redpath fell, the spirit of Joseph Redpath spoke to me. He was himself again. He asked me to tell his daughter he was sorry." },
			{ "SAY", "Pamela offered me tea with sugar. Ghost tea, in a ghost cup. I drank it. It was the kindest thing anyone's given me in the Plaguelands." }
		},
		variants = {
			hearsay = {
				{ "SAY", "People in the Plaguelands speak of Darrowshire, where a ghost girl called Pamela waits for her father, Captain Joseph Redpath." },
				{ "SAY", "They say someone placed a Relic Bundle in the town square and the battle was fought again, and this time Redpath's spirit came back himself." },
				{ "SAY", "Pamela, they say, made tea for whoever did it. I've had that tea. I won't tell you how it tasted. I'll only say I'd drink it again." },
				{ "EMOTE", "lifts an empty cup slightly, as if in thanks." }
			},
			inference = {
				{ "SAY", "At Darrowshire, the battle had to be fought again before Joseph Redpath could be himself. Before he could speak to his daughter, Pamela." },
				{ "SAY", "I think a lot of the dead in the Plaguelands are stuck that way. Their last moment keeps happening, until someone helps it end differently." },
				{ "SAY", "We can't save them. We can stand in the battle with them until it's over, which is sometimes all anybody needs." },
				{ "EMOTE", "sets his cup down very gently." }
			}
		},
		endings = {
			short = { { "SAY", "If you're ever in Darrowshire, say hello to Pamela. She doesn't get many visitors, and she makes good tea." } },
			extended = {
				{ "SAY", "Before the battle, Chromie in Andorhal had asked me to bring her the Annals of Darrowshire. I didn't understand why, then." },
				{ "SAY", "Afterwards, I took them to Carlin Redpath, Joseph's brother, at Light's Hope. He read them all night, the whole history of his family's town." },
				{ "SAY", "In the morning he asked me how Pamela was. I said she was well, and that her father had come home. He cried quietly, which I understood." },
				{ "SAY", "Darrowshire's gone. But Pamela has her father now, and Carlin has her story. Sometimes that's what's left, and it's enough." }
			}
		}
	},
	{
		id = "noggenfogger", title = "Marin's Elixir", voice = "memory",
		note = "Tanaris · Marin Noggenfogger perfects his elixir.",
		sources = { Quest(2662, "noggenfogger-elixir") },
		knowledge = Link(2662, "Noggenfogger Elixir", 1446, "Tanaris"),
		topic = { "a goblin elixir that does something different every time", "Noggenfogger" },
		lines = {
			{ "SAY", "In Gadgetzan, Marin Noggenfogger was perfecting an elixir. Powder into dew, he said, and the rest is genius. He asked me to come back when it was ready." },
			{ "SAY", "When I came back, he drank some himself, mostly to show off. He seemed fine. He mentioned that Sprinkle owed him a favour.", replies = {
				{ "What does it do?", "SAY", "Something different every time, I've been told. Shrink you, make you float, or make you look like a skeleton for a while. I've had all three.", cues = { { "elixir", "it", "noggenfogger" }, { "what", "do", "does" } } }
			}, aside = { "SAY", "Goblin alchemy is a lot like weather. You can predict it, but you won't be right." } },
			{ "EMOTE", "pats himself down as if checking whether he's still the right size." },
			{ "SAY", "He gave me a bottle as thanks. I drank it on the road out of Gadgetzan. I became very small, and a lizard looked at me as if I were lunch." },
			{ "SAY", "I've kept a bottle in my pack ever since. Not to drink. Just as a reminder not to trust anything a goblin calls perfected." }
		},
		variants = {
			hearsay = {
				{ "SAY", "In Gadgetzan, they say Marin Noggenfogger perfected an elixir from powder and dew, then drank it himself to prove it was safe." },
				{ "SAY", "It shrinks you, makes you float or turns you into a skeleton, depending on its mood. Marin claims all of those are features." },
				{ "SAY", "I've heard he keeps a list of everyone who complained. Apparently my name is on it twice." },
				{ "EMOTE", "looks at the ground innocently." }
			},
			inference = {
				{ "SAY", "Marin Noggenfogger's elixir never does the same thing twice. Goblins sell it anyway, and people keep buying it." },
				{ "SAY", "I think people like the not knowing. Every bottle is a small adventure that only costs a few coins and a little dignity." },
				{ "SAY", "We spend so much effort making things predictable. Sometimes it's restful to drink something and simply see what happens." },
				{ "EMOTE", "shrugs, entirely at peace with chaos." }
			}
		},
		endings = {
			short = { { "SAY", "If anyone has a bottle of Noggenfogger with them, I'd like to watch. From a safe distance." } },
			extended = {
				{ "SAY", "Years later I drank one more Noggenfogger, at a wedding in Booty Bay, because the groom dared me to." },
				{ "SAY", "I turned into a skeleton in the middle of the toast. The bride screamed. The groom laughed so hard he fell off the pier." },
				{ "SAY", "I fished him out. The bride said that was the best thing that had happened all day, and that I could come to the next one." },
				{ "SAY", "So if you're ever at a wedding in Booty Bay, don't drink the Noggenfogger. Unless the groom dares you. Then it's tradition." }
			}
		}
	}
}

for _, story in ipairs(adventures) do
	story.adventure = true
	ns.stories[#ns.stories + 1] = story
end

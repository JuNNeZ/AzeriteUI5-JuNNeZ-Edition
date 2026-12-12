local _, ns = ...

local stories = {
	{
		id = "shore_light", title = "A Light Along the Shore", campfire = true, voice = "memory",
		note = "Darkshore · An original tale about a lantern left burning.",
		sources = {},
		lines = {
			{ "SAY", "Along the Darkshore coast I once found a lantern hung low outside an empty shelter. I nearly took it in out of the weather." },
			{ "SAY", "A woman on the beach called up and asked me to turn the glass seaward. Her brother was late coming home. She couldn't see his boat and didn't want him guessing which light was hers.", replies = {
				{ "Did he come back?", "SAY", "Before dawn. I heard him call to her before I could see the boat.", cues = { { "boat", "brother", "he", "lantern" }, { "come", "back", "return", "safe" } } }
			} },
			{ "EMOTE", "makes a little shelter around the flame with his hands.", away = "cups his hands to show how she sheltered the lantern." },
			{ "SAY", "We sat a long while with that light behind us. She never asked me to promise he'd come home. She asked me to let her know when the oil ran low." }
		},
		variants = {
			hearsay = {
				{ "SAY", "An old coast hand told me you could tell who was waiting for someone by which way they turned the lantern glass." },
				{ "SAY", "I asked if he ever let his burn till morning. He said his sister had done that for years, and he'd grown used to finding it there." },
				{ "SAY", "It was much later that I realised he was the one I'd heard calling from the water once. He'd never asked my name that night either." },
				{ "EMOTE", "looks out past the light of the fire.", away = "looks into the distance for a moment." }
			},
			inference = {
				{ "SAY", "I'd always thought a lamp hung by a door was there for whoever needed to find the door." },
				{ "SAY", "Then I watched a woman turn the lamp at a Darkshore shelter out to sea. Her brother was late coming home. She left the path in darkness so he could see the glass from the water." },
				{ "SAY", "I think there are two ways of waiting. One watches for what might come back. The other does something to make the way easier." },
				{ "EMOTE", "looks for a place where the light falls a little farther." }
			}
		}
	},
	{
		id = "spare_seat", title = "The Other Side of the Fire", campfire = true, voice = "memory",
		note = "The Barrens · An original story about sharing a camp.",
		sources = {},
		lines = {
			{ "SAY", "I came across a tauren tending a fire in the Barrens. I tried asking if I could sit. We couldn't make much of one another's words." },
			{ "SAY", "He moved a pot out of the smoke and kicked a flat stone towards me. I took it to mean sit. It might have meant put the pot back.", replies = {
				{ "Did you ever get his name?", "SAY", "No. I tried asking once. He thought I wanted more water and poured it for me.", cues = { { "tauren", "he", "his", "stranger" }, { "name", "called", "who", "named" } } }
			}, aside = { "SAY", "A flat stone is a better greeting than most things I've practised saying." } },
			{ "EMOTE", "slides his pack away from the nearest empty spot." },
			{ "SAY", "I sat. Nothing much happened after that. I'd spent all day walking, so nothing much was exactly what I'd hoped would happen." }
		},
		variants = {
			hearsay = {
				{ "SAY", "A caravan guard told me he once walked past a tauren and an elf sitting at the same fire. He assumed they were waiting for someone to interpret." },
				{ "SAY", "On his way back they were still there. He asked me later who had come to help them talk." },
				{ "EMOTE", "looks down at the fire for a quiet moment.", away = "looks down and lets the silence sit for a moment." },
				{ "SAY", "I told him I was the elf, and the tauren had a pot and found me a dry place to sit. I think he was disappointed there wasn't more to it." }
			},
			inference = {
				{ "SAY", "A tauren moved a stone towards me at a fire in the Barrens. We couldn't make sense of each other's words. I spent half the evening wondering whether he'd meant for me to sit." },
				{ "SAY", "Then I noticed his own seat was higher up the slope than mine. The water ran under my boots and past his." },
				{ "SAY", "Perhaps I read too much into the stone. He did pass me a cup after I moved it, so I don't think I read very much into the cup." },
				{ "EMOTE", "holds the cup between his palms." }
			}
		}
	},
	{
		id = "tin_cup_rain", title = "The Rain in the Tin Cup", campfire = true, voice = "memory",
		note = "Wetlands · An original story about a rainy camp.",
		sources = {},
		lines = {
			{ "SAY", "Once in the Wetlands I spent an evening moving my tin cup around a camp trying to find a place where it wouldn't fill up with rain." },
			{ "SAY", "A traveller I was sharing the fire with asked what I was doing. I told her I was trying to keep my cup dry. She turned it upside down.", aside = {
				"SAY", "Elune, I was old enough to have thought of that.", darnassian = true
			} },
			{ "EMOTE", "turns one palm down and waits for a beat." },
			{ "SAY", "Then we both sat there watching the rain. It was the first thing I'd ever been taught by a person who never said a word after I answered her question." }
		},
		variants = {
			hearsay = {
				{ "SAY", "A traveller tells people she met a druid in the Wetlands who could talk a fire out of dying but couldn't keep the rain out of a tin cup." },
				{ "SAY", "For the record, someone else was keeping the fire going. I was busy trying to make a little roof out of a leaf." },
				{ "EMOTE", "props a bent leaf against the rim of his cup." },
				{ "SAY", "Her telling is better. I'm very fond of the bit where the druid can talk to fire." }
			},
			inference = {
				{ "SAY", "I've noticed that the camps I remember best are the ones where somebody fixed something small. Turned a cup over. Put the dry wood closer to the fire." },
				{ "SAY", "I can barely say what we were talking about the evening we sat in the rain in the Wetlands. I remember I hadn't had to think about the cup after she turned it." },
				{ "SAY", "Maybe that's why I could finally listen to the rain." },
				{ "EMOTE", "sits quietly for a few breaths.", away = "falls quiet for a few breaths." }
			}
		}
	},
	{
		id = "borrowed_needle", title = "The Needle I Still Owe", campfire = true, voice = "memory",
		note = "Badlands · An original story about a small loan.",
		sources = {},
		lines = {
			{ "SAY", "In the Badlands I tore my cloak on a ridge of rock that looked exactly like every other ridge of rock. A dwarf prospector watched me try to tie the tear shut." },
			{ "SAY", "She held out a needle without a word. When I tried to give it back, she said a needle was never lent, only passed along. Then she went back to her hammer.", replies = {
				{ "What was her name?", "SAY", "She never said. She had a pick with a red handle, and she whistled through a gap in her teeth.", cues = { { "dwarf", "she", "her", "prospector" }, { "name", "called", "who" } } }
			} },
			{ "EMOTE", "draws a small bone needle from a pouch and turns it in the firelight.", away = "draws a small bone needle from a pouch and turns it in the light." },
			{ "SAY", "I've carried it ever since. I keep meaning to pass it on, and then I keep tearing my cloak.", aside = {
				"SAY", "I have mended a great deal of clothing for someone who claims to be at one with nature."
			} },
			{ "SAY", "If anyone here needs a needle, say so. I'd like to keep her promise before I forget how she whistled." }
		},
		variants = {
			hearsay = {
				{ "SAY", "A dwarf at a forge in Kharanos once told me about an elf she met in the Badlands. She said he tied his cloak like he was strangling a snake." },
				{ "SAY", "She'd given him a needle to stop him hurting himself. She wondered aloud whether he'd ever passed it along, as she'd asked." },
				{ "EMOTE", "keeps one hand very still over the pouch at his belt." },
				{ "SAY", "I didn't tell her. I meant to. She looked so pleased with herself about the snake that I let her keep it." }
			},
			inference = {
				{ "SAY", "The Badlands make you careful about what you carry. Water first, then rope. You don't think of a needle until the wind takes a strip off your cloak." },
				{ "SAY", "So when a prospector gives one away, I don't think it's because she has spares. I think someone once passed one to her on the same kind of ridge." },
				{ "SAY", "If that's right, the needle in my pouch is older than either of us knows. It's been mended more times than any cloak it's mended." },
				{ "EMOTE", "tests the point of the needle against his thumb and puts it away." }
			}
		}
	},
	{
		id = "snow_tracks", title = "Two Sets of Tracks", campfire = true, voice = "memory",
		note = "Winterspring · An original story about following footprints in the snow.",
		sources = {},
		lines = {
			{ "SAY", "In Winterspring I found a set of tracks in fresh snow, the same size as mine. I followed them all afternoon, hoping for company at the end of them." },
			{ "SAY", "Around dusk I noticed a second set had joined the first, close beside them. I thought, well, at least there are two of them to share a fire with.", replies = {
				{ "Whose tracks were they?", "SAY", "Mine. Both sets were mine. I had walked in a very large and very patient circle.", cues = { { "tracks", "footprints", "them", "prints" }, { "who", "whose", "was", "were" } } }
			} },
			{ "EMOTE", "draws a wide circle in the ash with one finger and taps the place where it began.", away = "draws a wide circle in the air with one finger and taps the place where it began." },
			{ "SAY", "When I finally understood, I sat down where the circle closed and laughed until a fox came to see what was wrong with me.", aside = {
				"SAY", "I've since been told the wind in Winterspring drifts the landmarks away. I've chosen to believe that."
			} },
			{ "SAY", "I built my fire right there. It seemed fair to wait for the company I'd been following." }
		},
		variants = {
			hearsay = {
				{ "SAY", "A goblin in Everlook told me about a druid who walked in a circle in the snow for a whole afternoon. She'd watched it all from the ridge with a cup of something hot." },
				{ "SAY", "She said he followed his own tracks twice before he noticed. She'd been taking bets on a third time." },
				{ "EMOTE", "studies the fire with tremendous dignity.", away = "studies the horizon with tremendous dignity." },
				{ "SAY", "I asked who had won. She said nobody. The druid sat down and started laughing, and you can't settle a bet with a man who's laughing at himself." }
			},
			inference = {
				{ "SAY", "Snow tells you exactly where someone has been and nothing at all about why. I learnt that in Winterspring, following tracks that seemed to know where they were going." },
				{ "SAY", "They were mine. The trouble wasn't the snow. I'd decided the tracks belonged to someone who knew the way, so I stopped looking at anything else." },
				{ "SAY", "I wonder how often I've followed a path just because someone else seemed sure of it. Even when the someone was me, an hour earlier." },
				{ "EMOTE", "glances behind him at the ground he crossed to reach the fire.", away = "glances back at the road behind him." }
			}
		}
	},
	{
		id = "kodo_crossing", title = "The Kodo Who Wouldn't Cross", campfire = true, voice = "memory",
		note = "Thousand Needles · An original story about a stubborn kodo and a dry riverbed.",
		sources = {},
		lines = {
			{ "SAY", "I once walked with a tauren caravan through Thousand Needles. At a dry riverbed the lead kodo planted its feet and would not take another step." },
			{ "SAY", "The drivers pushed and coaxed. One of them sang to it. I offered to ask it what was wrong, and they let me, mostly because it was going to be a long afternoon.", replies = {
				{ "What did the kodo say?", "SAY", "Nothing I could put into words. It kept looking up the canyon, and its ears never stopped moving.", cues = { { "kodo", "it", "beast" }, { "say", "said", "tell", "told", "want" } } }
			}, aside = { "SAY", "Kodo are very patient with people who think they know better. I've tried to learn that from them." } },
			{ "EMOTE", "plants both hands flat on the ground and leans back, as stubborn as a kodo.", away = "plants his feet and leans back, as stubborn as a kodo." },
			{ "SAY", "We made camp on the near bank. Just after dark we heard the water before we saw it. The riverbed we'd meant to cross filled from one side to the other." },
			{ "SAY", "In the morning the lead driver brought the kodo the best of the grain. She said the caravan had one more elder than she'd counted." }
		},
		variants = {
			hearsay = {
				{ "SAY", "A tauren driver in Freewind Post told me her caravan once trusted a kodo over a map. The map said the riverbed had been dry all season." },
				{ "SAY", "The kodo disagreed. It stopped at the edge and stayed there, no matter who pushed. That night the canyon flooded." },
				{ "EMOTE", "makes a slow, wide sweep with one hand, like water filling a channel." },
				{ "SAY", "She said a night elf in the caravan had tried to talk to the beast. She didn't recognise me until I admitted I'd been the one who got kicked." }
			},
			inference = {
				{ "SAY", "In Thousand Needles a kodo refused to cross a dry riverbed. Everyone thought it was being stubborn. It had heard rain falling somewhere we couldn't see." },
				{ "SAY", "We had the map, the season and the plan. It had its ears. Only one of those was listening to the canyon that day." },
				{ "SAY", "Since then, when someone I'm travelling with won't move, I try to ask what they're hearing before I ask them to hurry." },
				{ "EMOTE", "tilts his head, as if listening for distant water." }
			}
		}
	},
	{
		id = "gadgetzan_water", title = "The Price of Water in Gadgetzan", campfire = true, voice = "memory",
		note = "Tanaris · An original story about a goblin who sold water.",
		sources = {},
		lines = {
			{ "SAY", "The first time I walked into Gadgetzan, my waterskin had been empty since noon. A goblin at the gate sold water by the cup, and her prices were very good for her." },
			{ "SAY", "I paid, drank, and paid again. On the third cup she pushed my coins back across the counter and poured it anyway.", replies = {
				{ "Why did she give it away?", "SAY", "She said anyone who walked in from the south deserved one cup on the house. The rule was older than her stall.", cues = { { "goblin", "she", "her", "water" }, { "why", "free", "give", "gave" } } }
			} },
			{ "EMOTE", "holds out an empty cup, then turns it slowly as if it were full." },
			{ "SAY", "I asked who'd made the rule. She said her grandfather, after he came in from the south himself and nobody gave him anything.", aside = {
				"SAY", "I've known temples with less generous rules, and the goblin still charged double for ice."
			} },
			{ "SAY", "Every time I've passed through since, I've bought one cup at her price and one for whoever comes in from the dunes behind me." }
		},
		variants = {
			hearsay = {
				{ "SAY", "A dwarf at the inn in Gadgetzan swore the town had a free cup of water for anyone who staggered in from the south. I told him that didn't sound like any goblin town I knew." },
				{ "SAY", "He said it wasn't the town. It was one stall, and one old rule that the family had kept for three generations." },
				{ "SAY", "I went looking the next day. The goblin charged me full price and said the rule only counted if you'd actually walked." },
				{ "EMOTE", "spreads his hands, conceding the point." }
			},
			inference = {
				{ "SAY", "Gadgetzan runs on prices. Everything has one, and water has the highest. That's why one free cup at the south gate surprised me so much." },
				{ "SAY", "The goblin who poured it ran a business, not a charity. I think the rule was about the walk, not the water. Her family remembered what that road had cost them." },
				{ "SAY", "Most kindness I've seen started that way. Somebody remembered being thirsty and decided not to forget." },
				{ "EMOTE", "sets his cup down where the next person can reach it." }
			}
		}
	},
	{
		id = "blank_corner", title = "The Empty Corner of the Map", campfire = true, voice = "memory",
		note = "Desolace · An original story about a mapmaker who left space on purpose.",
		sources = {},
		lines = {
			{ "SAY", "In Desolace I shared a fire with a mapmaker, a gnome who'd been surveying the valley for most of a year. Her map was finished, except for one corner." },
			{ "SAY", "I offered to tell her what was there. I'd just walked through it. She thanked me and said she already knew.", replies = {
				{ "What was in the corner?", "SAY", "A dry spring, a broken wagon and a centaur cairn. Nothing a traveller needed to find, she said.", cues = { { "corner", "map", "there", "it" }, { "what", "was", "inside", "in" } } }
			} },
			{ "EMOTE", "draws the edge of a map in the dust and leaves one corner untouched." },
			{ "SAY", "She said she always left one corner blank, so whoever used the map would remember someone had drawn it and could have got it wrong." },
			{ "SAY", "I've thought about that whenever someone tells me a story as though every corner of it is certain. Including me, at fires like this one." }
		},
		variants = {
			hearsay = {
				{ "SAY", "A trader in Nijel's Point showed me a map of Desolace with one corner left completely bare. He said every map from that gnome had one." },
				{ "SAY", "Some buyers complained. Others paid extra for them, because her maps had never once sent anyone the wrong way." },
				{ "SAY", "I'd met her once, I realised. She'd been drawing by firelight, and I'd offered to tell her what was out in the empty part." },
				{ "EMOTE", "taps his temple, then gestures towards a corner of the camp." }
			},
			inference = {
				{ "SAY", "A gnome surveying Desolace left one corner of every map blank. I took it for laziness until I saw how carefully she drew the rest." },
				{ "SAY", "I think the empty corner was an honest signature. It told the reader that a person made this, and a person can miss things." },
				{ "SAY", "I try to leave a corner like that in my own stories. It's where the listener gets to say, that isn't how I heard it." },
				{ "EMOTE", "leaves a gap in the circle he draws in the dirt." }
			}
		}
	}
}

for _, story in ipairs(stories) do
	ns.stories[#ns.stories + 1] = story
end

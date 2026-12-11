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
	}
}

for _, story in ipairs(stories) do
	ns.stories[#ns.stories + 1] = story
end

local _, ns = ...

-- Kaldorei nursery tales as the druid heard them. The fables, their tellers
-- and their meanings are original RP, not established Warcraft lore.
local fables = {
	{
		id = "fable_owl", title = "Why the Owl Asks Who", voice = "hearsay",
		note = "A kaldorei nursery tale the druid heard as a child.",
		sources = {},
		lines = {
			{ "SAY", "This is a story the elders told us when we were small. It isn't history. It's older than that, or perhaps younger. You'll see." },
			{ "SAY", "When the world was new, the owl was the only creature with nothing to say. The wolf had its howl and the nightingale had its song. The owl had silence." },
			{ "SAY", "So the owl flew up to the moon and asked for a word of its own. Elune asked what it wanted to say. The owl said it didn't know.", replies = {
				{ "What did Elune say?", "SAY", "She gave it the one word you use when you don't know yet. Who.", cues = { { "elune", "moon", "she" }, { "say", "said", "give", "gave", "answer" } } }
			} },
			{ "EMOTE", "cups his hands to his mouth and gives a soft, low hoot." },
			{ "SAY", "That's why the owl still asks. It isn't lost. It's being polite, and it's still waiting for the answer.", aside = {
				"SAY", "I find it a comfort that one of the wisest creatures in the forest spends most of its time asking questions."
			} }
		},
		variants = {
			memory = {
				{ "SAY", "I first heard the owl story from an old woman in Ashenvale who told it while she mended nets. She stopped every time a real owl called out in the trees." },
				{ "SAY", "She'd tilt her head and say, there, it's still asking. We children would answer it back. Who. Who. Until our parents told us to stop." },
				{ "EMOTE", "tilts his head towards the dark beyond the fire, listening.", away = "tilts his head a little, listening." },
				{ "SAY", "I asked her once what the owl wanted to know. She said that depended on who was listening, and that I should go to bed.", replies = {
					{ "Who was she?", "SAY", "Everyone called her Aunt Nell'vara. She wasn't anybody's aunt, as far as I ever found out.", cues = { { "woman", "she", "her", "aunt" }, { "who", "name", "called" } } }
				} }
			},
			inference = {
				{ "SAY", "There's a nursery tale about the owl asking Elune for a word and being given 'who'. I've told it to children for a long time now." },
				{ "SAY", "When I was young I thought it was about being curious. When I was older, I thought it was about not pretending to know things." },
				{ "SAY", "Now I think it's about manners. The owl asks who you are before anything else. Most of the trouble I've seen started with someone who didn't." },
				{ "EMOTE", "nods slowly, as though answering a question no one else heard." }
			}
		}
	},
	{
		id = "fable_wisp", title = "The Wisp Who Wanted a Name", voice = "hearsay",
		note = "A kaldorei fireside fable about the wisps of the forest.",
		sources = {},
		lines = {
			{ "SAY", "Here is a fable the old ones tell about wisps. Once there was a wisp who noticed that every tree and stream had a name, and it had none." },
			{ "SAY", "It asked the oak what its name was for. The oak said, so the woodcutters know to leave me alone. The wisp thought that was a fine reason." },
			{ "SAY", "It asked the stream. The stream said, so travellers know where to find water. The wisp thought that was a fine reason too." },
			{ "SAY", "Then it asked a druid sleeping by the stream. The druid said, so the people who love me can call me home.", replies = {
				{ "Did the wisp get a name?", "SAY", "It asked the druid for one. The druid said it would have to be called home first. So the wisp went looking for someone to do it.", cues = { { "wisp", "it" }, { "name", "named", "get", "got" } } }
			} },
			{ "EMOTE", "watches a spark rise from the fire until it winks out.", away = "lifts one finger slowly upwards, as if following a spark until it winks out." },
			{ "SAY", "They say that's why wisps drift towards anyone resting in the woods. They're hoping to be called.", aside = {
				"SAY", "I've never had the heart to tell a wisp I don't know its name."
			} }
		},
		variants = {
			memory = {
				{ "SAY", "When I was a boy in Ashenvale a wisp drifted into our camp. My grandmother told me to say hello to it, since it was probably hoping someone would." },
				{ "SAY", "I said hello. Nothing happened. I asked what its name was. Still nothing. She said that was the whole point and told me the fable about it." },
				{ "EMOTE", "lifts one hand a little, as if greeting something just beyond the firelight.", away = "lifts one hand a little, as if greeting something just out of sight." },
				{ "SAY", "I called it Little Lamp. It stayed until the fire burned down. The next spring I met another wisp, and I called that one Little Lamp too." }
			},
			inference = {
				{ "SAY", "The wisp fable says names are for the people who will call you home. I've thought about that whenever someone wouldn't give me theirs." },
				{ "SAY", "Mostly I took it as a sign they were careful. Sometimes I think it was because there was no one left who'd use it." },
				{ "SAY", "That's why I ask names at the fire, and why I try to remember them. Once a name is given, it ought to be used." },
				{ "EMOTE", "says something softly under his breath, as if trying a name out." }
			}
		}
	},
	{
		id = "fable_stag", title = "Why the Stag Walks at Dusk", voice = "hearsay",
		note = "A kaldorei fable about the white stag who gave up the day.",
		sources = {},
		lines = {
			{ "SAY", "The old ones say the white stag used to walk by day like everyone else. He was the proudest animal in the forest, and the sun showed off every inch of him." },
			{ "SAY", "One evening he came upon a young fawn hiding from a storm. She was afraid of the dark because she couldn't see where her mother had gone." },
			{ "SAY", "The stag said he'd stay until morning. He stood over her all night with the rain running off his back, and found the dark wasn't so bad when someone needed him in it." },
			{ "EMOTE", "crosses two twigs in the ash in the rough shape of antlers.", away = "holds up both hands in the rough shape of antlers." },
			{ "SAY", "By dawn he'd grown so fond of the quiet hours that he never went back to walking in the sun. That's why, they say, you see the white stags at dusk.", replies = {
				{ "Did the fawn find her mother?", "SAY", "At first light. The stag walked her home and slipped away before anyone could thank him.", cues = { { "fawn", "mother", "she" }, { "find", "found", "home", "back" } } }
			} }
		},
		variants = {
			memory = {
				{ "SAY", "I saw a white stag at dusk in Ashenvale once, standing at the edge of a clearing with a fawn asleep behind it. It looked straight at me and didn't move." },
				{ "SAY", "I knew the fable, of course. Every kaldorei child does. I still stood very still and let it decide whether I was a storm." },
				{ "EMOTE", "goes still for a breath, his eyes on the dark beyond the fire.", away = "goes still for a breath, his eyes on the distance." },
				{ "SAY", "After a while it lowered its head and went back to watching the trees. I walked the long way round so I wouldn't wake the fawn." }
			},
			inference = {
				{ "SAY", "I think the stag fable is about Sentinels, though the elders never said so. Who else stands watch all night and calls it ordinary work?" },
				{ "SAY", "The stag gives up the sun and gets the quiet hours in exchange. The fable makes that sound like a fair trade. I've met watchers who'd agree." },
				{ "SAY", "I've met others who were never asked if they wanted to trade. I wonder whether the fawn's mother ever thought to thank anyone." },
				{ "EMOTE", "looks out towards the edge of the camp, where someone may be keeping watch.", away = "glances around, as if checking who is keeping watch." }
			}
		}
	},
	{
		id = "fable_turtle", title = "Why the Turtle Carries Its Home", voice = "hearsay",
		note = "A kaldorei fable about the turtle who couldn't choose a shore.",
		sources = {},
		lines = {
			{ "SAY", "The elders say the turtle once had no shell at all. It loved every shore it visited, and every time it left one, it cried for a week." },
			{ "SAY", "The other animals grew tired of the crying. The heron told it to choose one shore and stay there. The turtle tried, but it missed all the others." },
			{ "SAY", "So it went to the oldest tree in the forest and asked how to stay everywhere at once. The tree said that wasn't possible, but it could carry something of each place.", replies = {
				{ "What did the tree give it?", "SAY", "A piece of bark from every shore it loved, pressed together on its back. That was the first shell.", cues = { { "tree", "it", "turtle" }, { "give", "gave", "what", "carry" } } }
			} },
			{ "EMOTE", "rounds one hand over the other, like a small shell." },
			{ "SAY", "That's why the turtle is never homesick. Wherever it goes, it has a little of every place it's loved, and it can pull its head in when the world is loud.", aside = {
				"SAY", "I tell this one to anyone who's just left home. The shell gets lighter, they say. I'm still waiting."
			} }
		},
		variants = {
			memory = {
				{ "SAY", "I first heard the turtle fable from a Sentinel in Feralas, on a night when half her company had just been posted away from home." },
				{ "SAY", "She told it to the youngest of them, who kept looking north. She didn't make it sound like a children's tale. She made it sound like orders." },
				{ "EMOTE", "rounds one hand over the other, the way she showed them." },
				{ "SAY", "At the end she gave each of them a pebble from the beach at Feathermoon. She said that was their first piece of shell, and they'd find the rest." }
			},
			inference = {
				{ "SAY", "The turtle fable is told as a comfort for leaving home. I think it's really a fable about what to keep." },
				{ "SAY", "The turtle doesn't carry the shores. It carries bark, a small piece of each. You can't take a whole place with you, only what fits on your back." },
				{ "SAY", "I've noticed that the people who travel well are not the ones who stop missing places. They're the ones who chose carefully what to carry." },
				{ "EMOTE", "pats the pack at his side, as if checking what's inside." }
			}
		}
	},
	{
		id = "fable_moth", title = "The Moth Who Loved the Moon", voice = "hearsay",
		note = "A kaldorei fable about a moth that mistook a fire for the moon.",
		sources = {},
		lines = {
			{ "SAY", "This one the elders told when a child wouldn't come away from the fire. There was once a moth who loved the moon more than anything in the world." },
			{ "SAY", "Every night it flew towards the moon, and every night the moon stayed exactly as far away. The moth never minded. It loved the flying as much as the moon." },
			{ "SAY", "Then one night the moth found a fire on the ground and thought the moon had come down to meet it. It flew straight in.", replies = {
				{ "Did the moth survive?", "SAY", "Elune caught it at the last moment and set it down on a leaf. The moth was singed, but it lived.", cues = { { "moth", "it" }, { "die", "died", "live", "lived", "survive", "survived" } } }
			} },
			{ "EMOTE", "waves a hand slowly above the flames, then draws it back.", away = "flutters a hand slowly upwards, then draws it back." },
			{ "SAY", "Elune told the moth that the fire was warm and close, and that the moon was far and safe. It could love both, so long as it remembered which was which." }
		},
		variants = {
			memory = {
				{ "SAY", "The moth fable was my mother's favourite warning. I heard it every time I leaned too close to a fire, which was often." },
				{ "SAY", "One night a real moth landed on my sleeve while she told it. I panicked and flapped my arm until it flew straight at the flames." },
				{ "EMOTE", "flinches at an imaginary moth, then laughs at himself." },
				{ "SAY", "My mother caught it in her cupped hands and carried it out into the dark. She said that was the story too, and then she finished it anyway." }
			},
			inference = {
				{ "SAY", "The moth fable is supposed to teach children not to touch fire. I think it's really about mistaking what's near for what's dear." },
				{ "SAY", "In Felwood I met people who'd been drawn to something warm and close that promised to be what they'd always wanted. Most of them got burnt." },
				{ "SAY", "The moth isn't foolish for loving the moon. It's only in trouble when it forgets the moon is meant to be far away." },
				{ "EMOTE", "glances up at the night sky, then back at the flames.", away = "glances up at the sky, then back at his listeners." }
			}
		}
	},
	{
		id = "fable_river", title = "The River Who Kept Every Stone", voice = "hearsay",
		note = "A kaldorei fable about a river that wouldn't let anything go.",
		sources = {},
		lines = {
			{ "SAY", "The elders say there was once a river that loved every stone in its bed so much it wouldn't let a single one roll on downstream." },
			{ "SAY", "It held them all. Year after year the stones piled up, and the river grew slower and shallower, until it barely moved at all." },
			{ "SAY", "The fish complained. The deer complained. Finally the sea, who hadn't heard from the river in a hundred years, came up the shore to ask what was wrong.", replies = {
				{ "What did the sea say?", "SAY", "That a river is the only thing in the world made entirely of letting go. Hold too tightly, and you're just a pond with ambitions.", cues = { { "sea", "ocean", "she", "it" }, { "say", "said", "tell", "told" } } }
			} },
			{ "EMOTE", "opens his closed fist slowly, palm down." },
			{ "SAY", "So the river let one stone go, then another. It ran fast and clear again. And the stones, they say, still roll down to the shore to visit the sea." }
		},
		variants = {
			memory = {
				{ "SAY", "My shan'do told me the river fable the year I refused to leave Ashenvale for my training in Moonglade. I knew exactly why she'd chosen it." },
				{ "SAY", "I told her I wasn't a river. She said nobody ever thinks they are, and that I should pack." },
				{ "EMOTE", "lifts a pebble, weighs it in his palm, and sets it down further away." },
				{ "SAY", "Years later I came back to Darkshore and found a pebble from the stream outside my old home sitting on the beach. I like to think it was visiting." }
			},
			inference = {
				{ "SAY", "The river fable is usually told to the stubborn. I think it's for anyone who loves something so much that they stop it from moving." },
				{ "SAY", "The river doesn't stop loving the stones. It just learns that what it loves will still be in the world downstream." },
				{ "SAY", "I've known parents, teachers and whole cities that held on like that river. Most of them grew shallow before they noticed." },
				{ "EMOTE", "lets a little sand trickle out between his fingers." }
			}
		}
	}
}

for _, story in ipairs(fables) do
	story.fable = true
	ns.stories[#ns.stories + 1] = story
end

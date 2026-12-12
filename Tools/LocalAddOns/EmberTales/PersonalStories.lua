local _, ns = ...

local stories = {
	{
		id = "cat_rafters", title = "The Cat Above the Door", voice = "memory", personal = true,
		note = "Nighthaven · An early lesson in thinking like a cat.",
		sources = {},
		lines = {
			{ "SAY", "The first time I managed to take a cat's shape and keep it, I went up into the rafters in Nighthaven. There was a roomful of people who'd said I couldn't. I wanted them to look up." },
			{ "SAY", "The climb was easy. It took me half an hour to admit that everything I could put a paw on going up was behind me on the way down.", replies = {
				{ "How did you get down?", "SAY", "A woman hanging linen put her basket on a stool. I got both front paws in and we pretended I'd meant to inspect the laundry.", cues = { { "down", "rafters", "cat" }, { "how", "climb", "help", "get" } } }
			}, aside = { "SAY", "Elune, I could have done with a little less dignity.", darnassian = true } },
			{ "EMOTE", "checks the branches directly overhead before carrying on." },
			{ "SAY", "My shan'do saw the whole thing. She said I'd learnt to go up like a cat. When I asked what else there was to learn, she pointed to the laundry basket someone had set below me. I finally let myself drop into it." },
			{ "SAY", "I folded linen until supper. Every time she passed the door she looked up, just as I'd wanted." }
		},
		variants = {
			hearsay = {
				{ "SAY", "A woman in Nighthaven swore there'd been a cat in the rafters with the expression of a druid who'd misplaced his feet. She was remarkably kind about his chances of ever being seen again." },
				{ "SAY", "She says she left a basket below him, went back to her work, and heard the smallest thump. When she looked again there was a young man folding her linen." },
				{ "EMOTE", "takes a very long sip." },
				{ "SAY", "In her telling, he never said thank you. I thought I had. I may still have been a cat when I said it." }
			},
			inference = {
				{ "SAY", "I used to wonder why my shan'do watched the cat in the rafters without fetching a ladder." },
				{ "SAY", "She could see the basket was coming. She could also see I knew it was there. All she had to do was let me decide I wanted help more than I wanted to look graceful." },
				{ "EMOTE", "turns both palms upwards." },
				{ "SAY", "That's the explanation I prefer. There is also the possibility she wanted somebody to do the folding." }
			}
		}
	},
	{
		id = "first_patient", title = "The Patient Who Said No", voice = "memory", personal = true,
		note = "Ashenvale · His first visit as a healer without his mentor.",
		sources = {},
		lines = {
			{ "SAY", "My first patient on my own was a hunter in Ashenvale who'd limped home with a thorn through the sole of her boot. I had my hands lifted before I'd asked her a thing." },
			{ "SAY", "She said no. I thought she was afraid it would hurt. She asked if I'd ever tried getting a boot off once the ankle had swollen around it.", aside = {
				"SAY", "Some of us learn to look terribly solemn before we learn how to be any help."
			} },
			{ "SAY", "So I put the kettle on and found a small knife. She told me where to cut the stitches so she could sew the boot together later.", replies = {
				{ "Did you heal her?", "SAY", "Once the boot and the thorn were out, she asked me to. Then she showed me how to stitch the boot.", cues = { { "heal", "healed", "hunter", "boot", "thorn" }, { "did", "how", "help", "after" } } }
			} },
			{ "EMOTE", "brushes his thumb along the seam of his own boot." },
			{ "SAY", "She gave me the spare needle. I still carry one in the same pocket." }
		},
		variants = {
			hearsay = {
				{ "SAY", "I heard my first patient tell the story to another hunter. In her version, a young druid stood in her doorway looking terribly worried about casting a spell badly." },
				{ "SAY", "She said she could tell he'd be all right when he asked where she kept her kettle. I remember asking because I needed something to do with my hands." },
				{ "SAY", "She never mentioned the spell when she told it. She told the other hunter he could trust me with a knife and a good pair of boots." },
				{ "EMOTE", "raises his cup a little, as if to an old friend." }
			},
			inference = {
				{ "SAY", "I thought the hunter who'd hurt her foot meant she wanted to be left alone when she refused my healing. She had already put a second cup out by the time I reached the door." },
				{ "SAY", "She showed me the damaged stitches, not the wound. When I finally asked what she wanted done first, she passed me a knife handle-first." },
				{ "SAY", "I think she knew exactly what sort of help she wanted. It took me a while to notice she'd been showing me." },
				{ "EMOTE", "turns the handle of his cup towards the next person." }
			}
		}
	},
	{
		id = "boot_seed", title = "The Seed in My Boot", voice = "memory", personal = true,
		note = "Ashenvale · A seed and a disagreement with his sister.",
		sources = {},
		lines = {
			{ "SAY", "My sister gave me a seed to plant when I left home to train. I carried it in my boot, wrapped in a bit of cloth. It was the one place I couldn't forget it." },
			{ "SAY", "My first shan'do asked why I never planted it. I said I was waiting until I knew enough to make it grow.", aside = {
				"SAY", "I was forever waiting to be good at things before I let anyone see me try."
			} },
			{ "SAY", "When I went home, my sister asked how it was doing. I showed her the seed, and she got another one out of a kitchen jar.", replies = {
				{ "What kind of seed?", "SAY", "A squash. She could never understand why I carried a perfectly ordinary squash seed halfway across Ashenvale.", cues = { { "seed", "squash", "plant" }, { "kind", "which", "what", "grow" } } }
			} },
			{ "EMOTE", "holds a thumb and finger close together." },
			{ "SAY", "We planted both by the doorstep. The one from the jar came up first. She put a marker by mine so I'd know which patch to water." }
		},
		variants = {
			hearsay = {
				{ "SAY", "My sister likes to say she sent me off to learn druidry with a squash seed, and I brought it home entirely unchanged." },
				{ "SAY", "She tells people she put her own seed beside it because she thought I'd lost the first. I remember her asking if I wanted the two planted close enough to keep each other company." },
				{ "SAY", "In every telling she has the better squash. I won't argue with her about that. I've eaten it." },
				{ "EMOTE", "shakes his head with the hint of a smile." }
			},
			inference = {
				{ "SAY", "My sister gave me a seed when I left to train. I put it in my boot. I thought she'd picked the smallest thing she could because there was no room in my pack." },
				{ "SAY", "Years later I saw her hand another seed to someone leaving. She told them where the jar would be if they needed a second." },
				{ "SAY", "I planted mine beside a second seed at her doorstep, though I could have planted it anywhere. Maybe she was giving me a reason to let her know where I'd ended up." },
				{ "EMOTE", "rests a hand briefly against the side of his boot." }
			}
		}
	},
	{
		id = "listening_tree", title = "The Tree I Couldn't Hear", voice = "memory", personal = true,
		note = "Ashenvale · An invented childhood memory.",
		sources = {},
		lines = {
			{ "SAY", "When I was little, I used to climb a tree in Ashenvale with a crooked limb. I told my family it was because I could hear the forest better up there." },
			{ "SAY", "My sister said I climbed it because I couldn't hear her calling me in to wash the bowls. She was right. I resented her for it all the way down.", replies = {
				{ "What was your sister like?", "SAY", "She had a better ear for lies than I had for trees. If you ask her, she still does.", cues = { { "sister" }, { "who", "like", "name", "older" } } }
			}, aside = { "SAY", "I still think anyone who washes the bowls ought to have first pick of where to sit." } },
			{ "EMOTE", "looks up through the branches before looking back at the fire.", away = "looks up for a moment before turning back to the listeners." },
			{ "SAY", "One night I went up to get away from an argument and heard a whole nest moving on the other side of the trunk. I'd been climbing past it all summer." },
			{ "SAY", "I came down and washed both our bowls. I wanted her to come up with me the next night." }
		},
		variants = {
			hearsay = {
				{ "SAY", "My sister says I spent half my childhood up a tree. She only exaggerates about how often she had to come up after me." },
				{ "SAY", "She remembers the first night I asked her to climb it with me. She thought I wanted her to cover for me. I wanted her to hear the nest I'd found." },
				{ "EMOTE", "tips his head as if expecting to hear something in the dark." },
				{ "SAY", "She says she heard it before I did, and that she kept quiet so I'd have the pleasure of pointing it out." }
			},
			inference = {
				{ "SAY", "I used to think my sister knew where to find me in Ashenvale because she could follow my tracks. I was very careful to leave tracks that went the wrong way." },
				{ "SAY", "Years later I noticed you can see the crooked limb of that tree from our old doorstep. You can see anyone sitting on it, too." },
				{ "SAY", "She let me think I'd escaped the chores. The one night I asked her up to hear the nest, she came without asking me to wash a single bowl." },
				{ "EMOTE", "smiles into his cup." }
			}
		}
	},
	{
		id = "first_lesson", title = "My Shan'do's Bad Knee", voice = "memory", personal = true,
		note = "Ashenvale · His first lessons with an imagined mentor.",
		sources = {},
		lines = {
			{ "SAY", "My first shan'do made me take the same path through Ashenvale every morning. I used to get angry because the route was slow and wound twice around the hill." },
			{ "SAY", "One day I went straight up the hill. She was waiting at the top, sitting down. She asked what I'd seen. I told her I'd seen how much time the other path wasted.", aside = {
				"SAY", "I still dislike a lesson whose first requirement is pretending you don't know the answer."
			} },
			{ "SAY", "She asked if I'd seen the fox den, the fresh water, or which part of the slope she'd have trouble walking down on her bad knee.", replies = {
				{ "Why the longer route?", "SAY", "There were more places to sit down, and she could lean on the same trees on the way back.", cues = { { "route", "path", "longer", "knee" }, { "why", "how", "what" } } }
			} },
			{ "EMOTE", "rubs the side of his knee through the cloth." },
			{ "SAY", "The next morning I carried two cups. I still wanted to know where the fox was. I also wanted her to be able to stop before she had to ask." }
		},
		variants = {
			hearsay = {
				{ "SAY", "My shan'do told this better than I do. She said she'd finally found an apprentice quick enough to climb a hill and slow enough to take a month to notice what was on it." },
				{ "SAY", "According to her, I brought a cup up the hill to show I'd learnt something. According to me, I brought two cups because I was thirsty and had a little sense by then." },
				{ "EMOTE", "sets his cup down with exaggerated care." },
				{ "SAY", "She kept the second cup. I think she liked that part of her version best." }
			},
			inference = {
				{ "SAY", "I used to think my shan'do had planned every lesson. She always knew which roots to sit on and which side of the hill would stay dry." },
				{ "SAY", "Then I remembered it rained the night she stopped taking the short path. I think her knee hurt, and she'd simply found a better route." },
				{ "SAY", "I wonder how many so-called teachings started because someone needed a more comfortable place to sit." },
				{ "EMOTE", "moves a loose stone out from under the edge of his seat.", away = "nudges a pebble aside with his boot." }
			}
		}
	},
	{
		id = "bear_lesson", title = "The Bear Who Let Me Wait", voice = "memory", personal = true,
		note = "Moonglade · His account of a lesson with the Great Bear Spirit.",
		sources = { "https://www.wowhead.com/forever/quest=5929/great-bear-spirit" },
		lines = {
			{ "SAY", "Dendrite Starblaze sent me to the Great Bear Spirit in Moonglade. I practised three ways to ask about strength on the way there." },
			{ "SAY", "I went straight to the longest one. Afterwards I stood there waiting to hear whether I'd been clever enough.", aside = { "SAY", "Elune, I must have been hard to put up with.", darnassian = true } },
			{ "SAY", "By the time I stopped thinking about my speech, I'd noticed how much noise I was making every time I moved my feet.", replies = {
				{ "What did the bear teach you?", "SAY", "I came away thinking strength was worth little if I couldn't keep still when someone needed me to.", cues = { { "bear", "spirit", "lesson" }, { "teach", "taught", "learn", "lesson" } } }
			} },
			{ "EMOTE", "loosens his fingers around the cup." },
			{ "SAY", "Dendrite asked what I'd learnt. I told him I'd spent most of the afternoon making noise when I could have been listening. It was a shorter answer than the one I'd gone there with." }
		},
		variants = {
			hearsay = {
				{ "SAY", "A druid I trained beside likes to tell people I spent an afternoon trying to impress the Great Bear Spirit." },
				{ "SAY", "She told me later she'd done the same thing. We had each thought the other knew how to do it properly." },
				{ "EMOTE", "looks out into the trees for a breath." },
				{ "SAY", "Dendrite knew us both well enough to send us one at a time. I think that was a kindness." }
			},
			inference = {
				{ "SAY", "I used to think Dendrite sent me to the Great Bear Spirit because he couldn't answer the questions I kept asking." },
				{ "SAY", "Years later I heard an apprentice ask him the same thing. I had an answer ready myself. Dendrite simply told her where to go and let her get on with it." },
				{ "SAY", "I think he knew she'd remember what she noticed on her own. I can't tell you half of what I'd rehearsed on the way there." },
				{ "EMOTE", "drops a single twig on the fire and watches it settle.", away = "rolls a broken twig between his fingers, lost in thought." }
			}
		}
	},
	{
		id = "moonwell_fall", title = "The Night I Fell into the Moonwell", voice = "memory", personal = true,
		note = "Ashenvale · A childhood lesson about reaching for reflections.",
		sources = {},
		lines = {
			{ "SAY", "When I was very small, I leaned out over a moonwell in Ashenvale to catch the moon. It was right there on the water, and nobody had ever told me it wasn't." },
			{ "SAY", "I fell in, of course. The water was cold enough to make me forget I'd been trying to catch anything.", replies = {
				{ "Who pulled you out?", "SAY", "A priestess on her evening walk. She lifted me out by my collar and set me down without spilling her lamp.", cues = { { "who", "priestess", "you", "out" }, { "pulled", "saved", "rescued", "help", "out" } } }
			} },
			{ "EMOTE", "wrings out the hem of his robe, as if it were still wet." },
			{ "SAY", "She didn't scold me. She pointed up and asked if I'd noticed the moon hadn't moved while I was in the water.", aside = {
				"SAY", "I've been reaching for things in water ever since. I only fall in about half as often."
			} },
			{ "SAY", "Then she sat me on the stones until I dried, and we watched the reflection come back together once the ripples had gone." }
		},
		variants = {
			hearsay = {
				{ "SAY", "My mother told the moonwell story at every gathering for years. In her version I fell in on purpose, to see whether Elune would fish me out." },
				{ "SAY", "My aunt told it differently. She said I'd been showing off for a girl from the next grove, and the girl was the one who called for help." },
				{ "EMOTE", "gives the fire a look that suggests both of them should have been quieter.", away = "gives the sky a look that suggests both of them should have been quieter." },
				{ "SAY", "The priestess who actually pulled me out never told it at all. I think that's why I trust her version most." }
			},
			inference = {
				{ "SAY", "I was sure the moon was in that water, because I could see it there. It's the clearest mistake I've ever made, and I've made a few." },
				{ "SAY", "Now when I'm certain of something, I look up and check whether it's still where I think it is, or whether I'm only looking at its reflection." },
				{ "SAY", "The priestess could have told me that. She waited until I'd seen the moon still in the sky. I think she knew I'd only remember it if I found it myself." },
				{ "EMOTE", "tilts his head back to look at the sky for a moment." }
			}
		}
	},
	{
		id = "seal_shore", title = "Breathing the Lake", voice = "memory", personal = true,
		note = "Moonglade · His first attempt at taking an aquatic shape.",
		sources = {},
		lines = {
			{ "SAY", "The first time I tried to take a seal's shape, I did it standing on the shore of the lake in Moonglade. Halfway through, I realised I'd become rather heavy for dry land." },
			{ "SAY", "I flopped into the water, very pleased with myself. Then I tried to breathe like an elf, and the lake disagreed.", replies = {
				{ "Did you nearly drown?", "SAY", "Nearly. My shan'do was waist-deep before I'd stopped coughing. She'd seen it coming from the moment I chose the shore.", cues = { { "drown", "breathe", "water", "lake" }, { "did", "nearly", "almost", "you" } } }
			} },
			{ "EMOTE", "takes a deliberately slow breath through his nose." },
			{ "SAY", "She told me the shape doesn't change what you are until you stop arguing with it. I'd been holding my breath out of habit.", aside = {
				"SAY", "Most of what I know about druidry, I learnt by being the cautionary tale first."
			} },
			{ "SAY", "The next time, I went in as myself and changed beneath the surface. The water felt as if it had been waiting for me." }
		},
		variants = {
			hearsay = {
				{ "SAY", "A younger druid in Moonglade once told me about a student who tried to turn into a seal on the shore and went in like a dropped sack of flour." },
				{ "SAY", "She said the teachers still tell it to every new class. Apparently the seal coughed for a full minute and then insisted it had meant to." },
				{ "EMOTE", "becomes very interested in the fire.", away = "becomes very interested in his boots." },
				{ "SAY", "I asked whether the student ever got it right. She said she hoped so, because it had been years and everyone still remembered the coughing." }
			},
			inference = {
				{ "SAY", "Learning a new shape is mostly unlearning an old one. In the water, my body knew how to breathe. My habits didn't." },
				{ "SAY", "I think that's why my shan'do didn't stop me on the shore. She couldn't teach me to let go of the breath. I had to find out I was still holding it." },
				{ "SAY", "I notice the same thing in people who've come home from a war. Safe in the water, they're still holding the breath they took on land." },
				{ "EMOTE", "lets out a long, slow breath and watches the smoke carry it off.", away = "lets out a long, slow breath and watches it fade." }
			}
		}
	},
	{
		id = "lantern_song", title = "My Mother's Lantern Song", voice = "memory", personal = true,
		note = "Teldrassil · An original memory of a song for lighting lanterns.",
		sources = {},
		lines = {
			{ "SAY", "On Teldrassil my mother had a song for lighting the lanterns at dusk. One verse for each lantern, and the verses never ran out before the lanterns did." },
			{ "SAY", "When I was small, I thought the song made them light. I'd sing it at unlit lanterns and be very disappointed in them.", replies = {
				{ "How did it go?", "SAY", "Mostly names. Each lantern got the name of someone who was away that night. She'd add new verses as people left.", cues = { { "song", "it", "verse", "words" }, { "how", "go", "went", "sing" } } }
			} },
			{ "EMOTE", "hums a few soft, uneven notes under his breath." },
			{ "SAY", "One evening I noticed there was a verse with my father's name. He'd been gone a season. I hadn't known she was still singing for him.", aside = {
				"SAY", "I still don't sing well. She never minded. She said the lanterns didn't either."
			} },
			{ "SAY", "These days I have a verse of my own for every lantern I light. It has more names in it than I'd like, and a few I'm very glad to keep." }
		},
		variants = {
			hearsay = {
				{ "SAY", "An old neighbour from Teldrassil told me she could always tell the time by my mother's lantern song. One verse a lantern, and the last one when the light went out of the sky." },
				{ "SAY", "She said the verses were names. Whoever was away from home that night got a lantern and a line." },
				{ "SAY", "She asked whether I knew there had been a verse for me, every night, while I was off learning to be a druid. I hadn't. I've thought about it every evening since." },
				{ "EMOTE", "looks down at his hands for a moment." }
			},
			inference = {
				{ "SAY", "My mother had a lantern song on Teldrassil. As a child I thought it was about light. Later I worked out it was about absence." },
				{ "SAY", "Every lantern was someone not at home. She lit them in the order they'd left. I don't think she ever said so out loud." },
				{ "SAY", "I think she sang because it was easier than saying she was worried. The song let her name people without asking anyone to answer for them." },
				{ "EMOTE", "turns his face towards the nearest light and lets it rest there." }
			}
		}
	},
	{
		id = "wolf_shape", title = "The Wolf I Tried to Be", voice = "memory", personal = true,
		note = "Stonetalon Mountains · An original memory of a shape that wasn't his.",
		sources = {},
		lines = {
			{ "SAY", "When I was a young druid in Stonetalon, I watched a pack of wolves running the ridges and decided I would learn their shape. Nobody had taught me it. I thought that was a detail." },
			{ "SAY", "I spent three days trying. I got the crouch. I got the howl, more or less. The shape never came.", replies = {
				{ "What happened?", "SAY", "A real wolf came to see what was making the noise. It looked at me for a long while and then lay down, as if it pitied me.", cues = { { "wolf", "you", "it", "shape" }, { "what", "happened", "work", "worked" } } }
			} },
			{ "EMOTE", "drops into a low crouch, then sits back with a rueful smile." },
			{ "SAY", "When I came down, my shan'do asked if I'd learnt the wolf. I said no. She asked if I'd learnt anything about myself. I said I'd learnt I can't run on four legs uphill." },
			{ "SAY", "She said that was the lesson. The shapes we're given aren't costumes. They're the parts of us that Elune can already see." }
		},
		variants = {
			hearsay = {
				{ "SAY", "A Sentinel posted in Stonetalon once told me about a young druid who spent three days howling at the ridge. The whole outpost lost sleep." },
				{ "SAY", "She said he was trying to become a wolf, and the wolves came down to watch him do it. One of them seemed to feel sorry for him." },
				{ "EMOTE", "covers his eyes with one hand for a moment." },
				{ "SAY", "I didn't tell her it was me until she'd finished. She said she'd suspected, because I'd flinched at every howl in her story." }
			},
			inference = {
				{ "SAY", "I once spent days in Stonetalon trying to take a wolf's shape. No druid I knew of had ever taken it. I assumed I'd be the first." },
				{ "SAY", "I think I wanted the wolf because it ran in a pack. I was lonely in my training and confused a shape with a family." },
				{ "SAY", "The bear, the cat and the seal came to me when I stopped reaching for them. The wolf never did. I've made my peace with being someone wolves feel sorry for." },
				{ "EMOTE", "glances towards the hills, as if listening for a pack." }
			}
		}
	}
}

for _, story in ipairs(stories) do
	ns.stories[#ns.stories + 1] = story
end

local _, ns = ...

-- Quest references anchor the place and errand. The druid's mishaps and
-- private dealings are his roleplay, including the dwarf's request for hides.
local adventures = {
	{
		id = "woodwyrd", title = "A Nest in the Branches", voice = "memory",
		note = "Shen'dralas · Looking for the treant Woodwyrd.",
		sources = { "https://www.wowhead.com/forever/quest=93594/word-of-the-woods" },
		lines = {
			{ "SAY", "In Shen'dralas I was asked to look for a treant named Woodwyrd. The person who sent me remembered him standing still at night so small things could nest in his branches." },
			{ "SAY", "I stopped by a tree with a nest in it and asked whether it had seen him. A bird leaned out. I waited a good while for the tree to do the same.", aside = {
				"SAY", "I have been made to feel foolish by grander things than a bird. Few have managed it with less effort."
			} },
			{ "SAY", "I left that tree alone. Later, when I was sure I'd found the right one, I found myself speaking very softly.", replies = {
				{ "Why speak softly?", "SAY", "The person who sent me had called Woodwyrd a friend. By then I was thinking about what might still be sleeping up there.", cues = { { "softly", "quiet", "whisper", "nest" }, { "why", "what", "did" } } }
			} },
			{ "EMOTE", "listens briefly to the branches overhead." },
			{ "SAY", "Whatever else happened in those woods, that is what I remember best. I went looking for a great walking tree and spent most of the afternoon trying not to disturb a nest." }
		},
		variants = {
			hearsay = {
				{ "SAY", "People in Shen'dralas described Woodwyrd as a treant who tended the blooms by day and stood very still at night." },
				{ "SAY", "I took the second part to mean he slept. The person who knew him said no, the small things in the branches slept. It was polite to let them." },
				{ "SAY", "I thought about that for a long while. You can go a great distance on a description like that and still have trouble recognising a face." },
				{ "EMOTE", "watches the space between two branches." }
			},
			inference = {
				{ "SAY", "When someone in Shen'dralas asked me to find a treant named Woodwyrd, the first thing they described was what he did for the smallest things in the woods." },
				{ "SAY", "I had expected a direction or a description of his bark. Instead they told me about the nests." },
				{ "SAY", "I think they were telling me what to look for. I just needed longer to learn which part of the description mattered." },
				{ "EMOTE", "moves one boot away from a little movement in the grass." }
			}
		}
	},
	{
		id = "dartol_rod", title = "A Furbolg's Reflection", voice = "memory",
		note = "Ashenvale · Bringing Dartol's completed rod to Shael'dryn.",
		sources = {
			"https://www.wowhead.com/forever/quest=1055/raenes-cleansing",
			"https://www.wowhead.com/forever/quest=1046/raenes-cleansing"
		},
		lines = {
			{ "SAY", "I took Dartol's rod back to Shael'dryn at the moonwell. A druid is used to borrowing a shape, so I thought I'd know how it would feel." },
			{ "SAY", "I had looked down at the reflection and found furbolg shoulders where mine should have been. It was the way my old pack still hung off one shoulder that made me laugh.", aside = {
				"SAY", "I suppose anybody can change shape. It takes rather longer to learn to pack evenly."
			} },
			{ "SAY", "Shael'dryn asked what I'd noticed besides my own reflection. I had to admit I'd spent quite a lot of the walk noticing how people looked at me.", replies = {
				{ "What did the rod do?", "SAY", "It gave me a furbolg's shape. It didn't give me a furbolg's lifetime of knowing what to do with it.", cues = { { "rod", "dartol", "furbolg", "shape" }, { "what", "did", "how", "turn" } } }
			} },
			{ "EMOTE", "shifts the strap on his shoulder." },
			{ "SAY", "She told me that was worth remembering the next time I went looking for a reason someone had given me a wide berth." }
		},
		variants = {
			hearsay = {
				{ "SAY", "A sentinel told me she saw a furbolg at the edge of the moonwell. She knew it was an elf by the way he kept trying to fix his pack with the wrong hand." },
				{ "SAY", "Shael'dryn remembered an elf bringing back a completed rod. The rod let its bearer take a furbolg's shape. She was kind enough to leave the story of the pack out of it." },
				{ "SAY", "I wish the sentinel had done the same. Then again, I wouldn't have remembered the afternoon so clearly without her telling." },
				{ "EMOTE", "checks which shoulder the strap is on." }
			},
			inference = {
				{ "SAY", "I heard Dartol's rod called a disguise because it gave me a furbolg's shape. The people who saw through it remembered habits, not faces." },
				{ "SAY", "They saw how I wore my pack, how far I stood from the water, which hand I raised in greeting before I thought about it." },
				{ "SAY", "I can borrow a shape. I still carry an awful lot of myself into it." },
				{ "EMOTE", "settles back into his usual seat.", away = "settles his pack against his hip." }
			}
		}
	},
	{
		id = "billy_pie", title = "The Price of a Pie", voice = "memory",
		note = "Elwynn Forest · A lost necklace and a pork belly pie.",
		sources = {
			"https://www.wowhead.com/forever/quest=86/pie-for-billy",
			"https://www.wowhead.com/forever/quest=84/back-to-billy"
		},
		lines = {
			{ "SAY", "I asked Billy Maclure in Elwynn if he knew where a missing necklace had gone. He told me he might remember after a pork belly pie." },
			{ "SAY", "Bernice baked it with meat I'd fetched from the boars near the farms. Then she told me exactly what she hoped would happen to the boy when he ate it.", aside = {
				"SAY", "I have never seen anyone pinch a pastry crust with quite that much feeling."
			} },
			{ "SAY", "I carried it over to Billy. He finished the edge first. By the time he got to the middle, he'd told me the kobold Goldtooth had the necklace.", replies = {
				{ "Did you get the necklace?", "SAY", "Yes. Goldtooth had it. Billy could have told me that in the time it took him to eat the first bite.", cues = { { "necklace", "goldtooth" }, { "where", "who", "get", "find", "found", "had" } } }
			} },
			{ "EMOTE", "brushes a crumb from his knee." },
			{ "SAY", "On my way back, Bernice asked if I'd passed along her message. I told her the boy had eaten too fast for me to get a word in. She put another pie in the oven." }
		},
		variants = {
			hearsay = {
				{ "SAY", "I heard from a farmhand in Elwynn that Billy Maclure knew where a missing necklace had gone. He also knew exactly who baked the best pie." },
				{ "SAY", "Bernice told it differently. In her version, a perfectly good pie had been spent to find out what a boy might have told us for the price of an honest question." },
				{ "SAY", "I had already asked the honest question. I was the one she sent for the boar meat." },
				{ "EMOTE", "holds both hands up, empty." }
			},
			inference = {
				{ "SAY", "In Elwynn, Billy Maclure knew which pie he wanted, who could make it and who would come asking about the missing necklace. He barely stopped to think." },
				{ "SAY", "Bernice knew he would ask for a pie before I told her. She was already clearing the flour off a shelf." },
				{ "SAY", "I thought I'd walked into a mystery. I think I walked into an argument those two had been having for years." },
				{ "EMOTE", "nudges a stray crumb back onto his plate." }
			}
		}
	},
	{
		id = "mornbrew", title = "Five Minutes to Anvilmar", voice = "memory",
		note = "Dun Morogh · Nori Pridedrift's delivery of hot mornbrew.",
		sources = { "https://www.wowhead.com/forever/quest=3364/scalding-mornbrew-delivery" },
		lines = {
			{ "SAY", "Nori Pridedrift handed me a mug in Dun Morogh and said I had five minutes to get it to Durnan Furcutter in Anvilmar while it was still hot." },
			{ "SAY", "I wrapped it in the spare cloth inside my coat. By the second bend I couldn't feel my ears, but I knew exactly where the mug was.", aside = {
				"SAY", "Elune, I had never been so jealous of a hot drink.", darnassian = true
			} },
			{ "SAY", "Durnan took one sip, sighed and said he was going to sit for a while. I thought that sounded marvellous.", replies = {
				{ "Was it still hot?", "SAY", "Hot enough. He blew on it before the first sip. I remember because I was doing the same thing to my fingers.", cues = { { "brew", "mornbrew", "mug", "drink", "hot", "cold" }, { "still", "hot", "cold", "warm" } } }
			} },
			{ "EMOTE", "cups his hands around his own mug." },
			{ "SAY", "Then I remembered I had promised to bring the mug back. At least there was no hurry once it was empty." }
		},
		variants = {
			hearsay = {
				{ "SAY", "Nori tells it as the day he trusted an elf with the most important delivery in Dun Morogh. Durnan remembers it as the day his drink turned up on time." },
				{ "SAY", "I remember the man in the doorway who asked whether I'd been chased all the way to Anvilmar. I told him the thing chasing me was cold." },
				{ "EMOTE", "tucks his hands a little deeper into his sleeves." },
				{ "SAY", "That is roughly the only thing on which the three of us agree." }
			},
			inference = {
				{ "SAY", "Nori sent me running to Anvilmar with a hot mug for Durnan. I thought Nori was afraid the brew would go cold. Then I watched Durnan sit down and take his first proper break." },
				{ "SAY", "Nobody else came to cover for Durnan or told him to rest. A hot cup gave him an excuse he could hold in both hands." },
				{ "SAY", "I suspect that's what Nori was really trying to get there before it grew cold." },
				{ "EMOTE", "leaves the mug within easy reach." }
			}
		}
	},
	{
		id = "marsh_gas", title = "Eight Vials of the Future", voice = "memory",
		note = "Riverglades · Sleebo Fizzlespout and his marsh-gas engine.",
		sources = { "https://www.wowhead.com/forever/quest=96063/gaseous-gold" },
		lines = {
			{ "SAY", "Sleebo Fizzlespout said the future was bubbling out of a pond in the Riverglades. He wanted eight vials of marsh gas for his engine." },
			{ "SAY", "The trick was to get to the vent without planting your boot in the mud. I worked that out just after I planted my boot in the mud.", aside = {
				"SAY", "I admire anyone who can call something the future and get someone else to stand in it."
			} },
			{ "SAY", "By the eighth vial I'd learned to take three steps back before I checked whether I'd caught anything.", replies = {
				{ "What was it for?", "SAY", "An engine. That much he told me. The inside of it was a trade secret.", cues = { { "gas", "vials", "sleebo", "engine" }, { "what", "for", "why", "work" } } }
			} },
			{ "EMOTE", "gives one heel a little twist against the ground." },
			{ "SAY", "When I got back, he asked how I'd managed to get hold of so much. I pointed at my missing boot. He asked whether I wanted a dry seat or a higher price. I said both." }
		},
		variants = {
			hearsay = {
				{ "SAY", "A goblin in the Riverglades told me he'd seen a druid bottle eight helpings of marsh gas. In his telling, the druid knew exactly what he was doing." },
				{ "SAY", "Another person remembered an elf walking out of the marsh with one boot. I asked which of those people she'd rather trust with an engine." },
				{ "SAY", "She said she'd trust either of them to bring the gas. She wanted Sleebo to stand nearest when it started." },
				{ "EMOTE", "takes half a step farther from the fire.", away = "takes half a step back, as if the smell had just come back to him." }
			},
			inference = {
				{ "SAY", "Sleebo wanted eight vials of marsh gas for his engine. He said it came up by the ton in the Riverglades. He spent a long while checking what I brought back." },
				{ "SAY", "That made me wonder whether there was a difference between how much of a thing the world gives you and how much you can persuade it to put in a bottle." },
				{ "SAY", "If there is, I suspect the whole future will have to wait for somebody to solve it without losing a boot." },
				{ "EMOTE", "scrapes something imaginary off the side of his heel." }
			}
		}
	},
	{
		id = "bear_nappy", title = "Twelve Intact Scalps", voice = "memory",
		note = "Darkshore · A private errand after Buzzbox 525.",
		sources = { "https://www.wowhead.com/forever/quest=1003/buzzbox-525" },
		lines = {
			{ "SAY", "Wizbang once sent me after four bear scalps in Darkshore. The machine wanted them for beer. I thought I'd heard the strangest request Auberdine had to offer." },
			{ "SAY", "Then a dwarf on the docks asked me for twelve. Intact, he said. He had a new bairn at home and was working on something that couldn't have a hole in it." },
			{ "EMOTE", "holds a finger and thumb apart to show the size of a tear." },
			{ "SAY", "I must have fought eighty bears before I had twelve he'd take. Eighty if I count the ones that chased me up a tree twice. Which I do.", replies = {
				{ "Did you count them?", "SAY", "I started keeping tally after the second tree. By then I was in a mood to round up.", cues = { { "bears", "eighty", "80", "them" }, { "count", "many", "really" } } },
				{ "Why did you agree?", "SAY", "He asked while his daughter was asleep on his chest. You try saying no to a man who doesn't dare move his eyebrows for fear of waking her.", cues = { { "agree", "help", "yes" }, { "why", "what" } } }
			}, aside = { "SAY", "If a dwarf ever says the word 'intact' twice, ask what he's making before you agree to anything." } },
			{ "SAY", "When I brought them in, I asked what she was getting. A winter coat? A rug? He said, 'A nice nappy. Her mother asked for a spare.'" },
			{ "SAY", "Elune, grant me patience.", darnassian = true },
			{ "SAY", "I took my pay and promised myself I'd ask what the next job was for before I went up any more trees." }
		},
		variants = {
			hearsay = {
				{ "SAY", "A dockhand in Auberdine still tells the story of the dwarf who asked for twelve intact bear scalps. In his version, the elf who brought them back had fought a hundred bears." },
				{ "SAY", "In the dwarf's version, the elf did it in one afternoon. His wife says the only thing either of those men got right was what she needed the hides for." },
				{ "SAY", "A spare nappy. By the time the story reached me again, it was a winter cloak for a princess." },
				{ "EMOTE", "drinks slowly, looking very hard at the fire.", away = "takes a slow drink and looks carefully away." }
			},
			inference = {
				{ "SAY", "Looking back, the dwarf on the Auberdine docks wanted all twelve bear scalps about the same size. He kept folding a bit of cloth into thirds while we talked." },
				{ "SAY", "He asked if I could get the fur soft and whether I'd mind being paid in soap. At the time I thought he was doing something terribly secret." },
				{ "SAY", "Then his wife came down to the docks with the baby and asked if he'd told me it was only for a spare nappy." },
				{ "SAY", "Isn't it odd what a man can convince himself he's been hired for when he doesn't want to ask a simple question?" }
			}
		}
	},
	{
		id = "wetlands_crates", title = "The King in a Barrel", voice = "memory",
		note = "Wetlands · Searching the murloc camps for lost cargo.",
		sources = {
			"https://www.wowhead.com/forever/quest=281/reclaiming-goods",
			"https://www.wowhead.com/forever/quest=286/return-the-statuette"
		},
		lines = {
			{ "SAY", "Karl Boran sent me up the Wetlands coast to recover a little statue of King Terenas. The murlocs had taken it off the Blind Princess along with some of her cargo." },
			{ "SAY", "I waited for the first camp to go quiet. It took a good while. Every time I reached for a lid, someone on the beach found a new reason to shout." },
			{ "EMOTE", "pries at the rim of his cup with a thumbnail." },
			{ "SAY", "I opened the first crate and found an armful of red bottles. I carried them off anyway. I'd spent half the afternoon getting near the thing." },
			{ "SAY", "I had to try two more containers before I found His Majesty. I told him he was lucky the murlocs hadn't learned to pack with less straw.", replies = {
				{ "What was in the bottles?", "SAY", "Healing potions. A relief. I'd been duped by one suspicious drink in Darkshore already." }
			} },
			{ "SAY", "Karl asked if the statue had suffered any damage. I said it had kept its feet drier than I had." }
		},
		variants = {
			hearsay = {
				{ "SAY", "A sailor from the Blind Princess told me murlocs had taken cargo off his ship in the Wetlands. They'd carried off a crate with a little statue of King Terenas inside." },
				{ "SAY", "The sailor said they took the first crate they could lift. A man at the harbour swore they'd picked it because it sounded valuable. I asked him what a valuable crate sounded like." },
				{ "SAY", "He tapped his cup and said, 'Like you're about to lose the deposit on it.'" },
				{ "EMOTE", "runs his fingers around the base of the cup before setting it down." }
			},
			inference = {
				{ "SAY", "One crate on the Wetlands shore held potions. Farther along, in a different container, was a king made of stone. Scratch marks and wet straw in all the wrong places." },
				{ "SAY", "I kept wondering why murlocs would steal a statue. The first crate gave me a better question. Why did I think they'd opened it before carrying it away?" },
				{ "EMOTE", "sets his cup and a pebble behind two pieces of bark." },
				{ "SAY", "If you had to pick up one of those in a hurry, in water up to your waist, would you stop to look inside first?" }
			}
		}
	},
	{
		id = "duskwood_supper", title = "Supper for Jitters", voice = "memory",
		note = "Duskwood · A hungry man and Chef Grual's crab cakes.",
		sources = { "https://www.wowhead.com/forever/quest=5/jitters-growling-gut", "https://www.wowhead.com/forever/quest=240/return-to-jitters" },
		lines = {
			{ "SAY", "Jitters was hiding out near Raven Hill. He'd been living on grubs and weeds, he said, and asked me to fetch the crab cakes Chef Grual makes in Darkshire." },
			{ "SAY", "Grual sent me looking for spider legs. I asked when the crab went in. He just asked whether I'd rather go back and explain to Jitters why he hadn't any supper." },
			{ "EMOTE", "wipes an imaginary speck from his sleeve." },
			{ "SAY", "I took it back wrapped in a cloth. Jitters smelled it through the cloth and asked if it was the real thing.", replies = {
				{ "Did you tell him?", "SAY", "I told him it was hot. That was the part he needed to know before he got his fingers in it." },
				{ "A blessing for Jitters", "SAY", "May you never have to make a feast out of weeds again.", darnassian = true }
			} },
			{ "SAY", "He ate in silence for a while. Then he folded the cloth up as neat as could be, handed it back and asked if I'd tell the chef he'd tasted the sea." }
		},
		variants = {
			hearsay = {
				{ "SAY", "When Jitters sent me to Darkshire for Chef Grual's crab cakes, the woman at the next table swore they'd once been made with actual crab." },
				{ "SAY", "A man at the bar said they'd always been spider and that she'd only started complaining after she learned the recipe." },
				{ "SAY", "They finished another plate before either remembered the argument. I carried the same cakes back to Jitters. He said he'd tasted the sea." },
				{ "EMOTE", "glances at whatever is cooking over the fire.", away = "glances at the listeners to see if anyone is still hungry." }
			},
			inference = {
				{ "SAY", "I spent a while trying to understand why Jitters, hiding out in Duskwood, asked for Grual's crab cakes. He could have asked for bread and been eating an hour sooner." },
				{ "SAY", "Then I saw the care with which he folded the cloth afterwards. I do that too when someone makes me something I used to eat at home." },
				{ "SAY", "Could be he knew about the spider legs all along. He asked for them by the name he remembered from before he had to hide." },
				{ "EMOTE", "folds a corner of his cloak back off the ground." }
			}
		}
	},
	{
		id = "rolled_satchel", title = "All That for a Nap", voice = "memory",
		note = "Loch Modan and Hillsbrad · The trail to the Cozy Sleeping Bag.",
		sources = { "https://www.wowhead.com/forever/quest=79976/this-must-be-the-place" },
		lines = {
			{ "SAY", "I followed a trail of little clues that took me out onto a ledge on the Loch Modan dam. There was a carved eagle there. I was hoping to find a way back up." },
			{ "SAY", "The trail went on to Thoradin's Wall. I climbed it by way of an overturned cart, lost my footing once and finished the climb in a temper." },
			{ "SAY", "Elune, let the next clue be on the ground.", darnassian = true },
			{ "SAY", "At the end I found a rolled-up satchel. Inside it was a sleeping bag.", replies = {
				{ "Was it worth it?", "SAY", "Ask again after I've slept. That's what I told the first person who asked." }
			} },
			{ "SAY", "I was going to be annoyed about that. Then I put the thing down, meant to sit for a moment and woke up after sunset." }
		},
		variants = {
			hearsay = {
				{ "SAY", "A traveller in Hillsbrad told me a druid had gone up Thoradin's Wall like a cat. A second traveller told me he'd gone up it like a cat being carried by the scruff." },
				{ "SAY", "Both agreed he'd climbed past a hanging bag, found a satchel and unrolled the sleeping bag inside it." },
				{ "SAY", "I never did find out which view either of them had from below. I do know what I looked like when I came down again. Well rested." },
				{ "EMOTE", "tries very hard to look dignified." }
			},
			inference = {
				{ "SAY", "Whoever left the trail to Thoradin's Wall knew which ledges people would trust their boots on. At the Loch Modan dam you saw the carved eagle just as you thought about turning back." },
				{ "SAY", "The last clue was a bag hung out where someone below could see it. The satchel with the sleeping bag was tucked closer to hand." },
				{ "SAY", "I used to think they were hiding treasure. I've since wondered if they'd found a good place to sleep and taken a curious way of passing it on." },
				{ "EMOTE", "glances over at the softest-looking patch of ground." }
			}
		}
	},
	{
		id = "princess_pig", title = "The Pig Called Princess", voice = "memory",
		note = "Elwynn Forest · Ma Stonefield's errand and a brass collar.",
		sources = { "https://www.wowhead.com/forever/quest=88/princess-must-die" },
		lines = {
			{ "SAY", "In Elwynn, Ma Stonefield asked me to deal with a pig. I said I was a druid and rather good with animals. She said that was exactly why she was asking me." },
			{ "SAY", "The pig was called Princess. She had moved into the Brackwell pumpkin patch, east of the Maclure farm, and she ate like royalty.", replies = {
				{ "Why was it called Princess?", "SAY", "It wore a brass collar and never once did as it was told. I believe the name came first and the behaviour followed.", cues = { { "pig", "princess", "she", "it" }, { "why", "name", "called", "named" } } }
			}, aside = { "SAY", "I have met kings with fewer opinions about where they would and wouldn't stand." } },
			{ "EMOTE", "squares his shoulders like someone about to argue with a very large pig." },
			{ "SAY", "I tried talking to her first. She listened politely and ate a pumpkin I was standing on. In the end it went the way Ma Stonefield expected." },
			{ "SAY", "I brought back the brass collar. Ma Stonefield hung it on a nail by the door and said that was the most use it had ever been." }
		},
		variants = {
			hearsay = {
				{ "SAY", "The farmers around Goldshire still talk about a pig named Princess who held the Brackwell pumpkin patch like a fortress." },
				{ "SAY", "The Stonefields sent for help more than once. Every telling I heard had a different hero and the same pig." },
				{ "SAY", "The only part they all agreed on was the brass collar. It hangs by the Stonefields' door, and every child who visits asks about it." },
				{ "EMOTE", "taps two fingers against his collarbone, where a brass collar would sit." }
			},
			inference = {
				{ "SAY", "Ma Stonefield's errand sounds like a joke until you look at the pumpkin patch. One pig can undo a season's work for a farm that size." },
				{ "SAY", "She didn't hate the pig. She kept the collar. I think she wanted someone else to do the part she couldn't, so she could keep the farm." },
				{ "SAY", "Farm folk are honest about that kind of trade in a way city folk rarely are. I respect it, even when I'm the one sent into the patch." },
				{ "EMOTE", "looks down at his boots, as if checking them for pumpkin." }
			}
		}
	},
	{
		id = "kerlonian_sleeper", title = "The Druid Who Kept Falling Asleep", voice = "memory",
		note = "Darkshore · Walking Kerlonian Evershade south to his bag.",
		sources = { "https://www.wowhead.com/forever/quest=5321/the-sleeper-has-awakened" },
		lines = {
			{ "SAY", "In Darkshore I found a druid named Kerlonian Evershade asleep by the road. Not resting. Asleep, the way druids of the Dream sometimes are, half a step somewhere else." },
			{ "SAY", "He had lost his bag and wanted to walk south to find it, near where Liladris Moonriver was waiting. The trouble was that he kept dozing off on the way.", replies = {
				{ "How did you wake him?", "SAY", "With the Horn of Awakening. One good blast and he'd stand up as if nothing had happened, mid-sentence.", cues = { { "him", "kerlonian", "he", "druid" }, { "wake", "woke", "awake", "how" } } }
			} },
			{ "EMOTE", "raises an imaginary horn to his lips, then thinks better of it." },
			{ "SAY", "Every few hundred paces he'd sit down in the middle of the road. Every time, I blew the horn. The birds in that part of Darkshore have not forgiven me.", aside = {
				"SAY", "I've wondered since what he was dreaming about. He always looked a little disappointed to be back."
			} },
			{ "SAY", "We found his bag and Liladris in the end. She thanked me, then took the horn from me very gently, as if I might keep blowing it out of habit." }
		},
		variants = {
			hearsay = {
				{ "SAY", "Liladris Moonriver tells a story about a druid who slept his way down the Darkshore road, with a stranger walking behind him blowing a horn." },
				{ "SAY", "She says she heard them coming long before she saw them. One long blast, a pause, another blast, and then someone apologising to a tree." },
				{ "SAY", "She swears the sleeper was Kerlonian Evershade. She never names the one with the horn. I've decided to take that as kindness." },
				{ "EMOTE", "clears his throat and looks somewhere else." }
			},
			inference = {
				{ "SAY", "Kerlonian Evershade kept falling asleep on the road south through Darkshore. I've met other druids touched by the Dream. Few slip away so easily." },
				{ "SAY", "I think he wasn't tired. Part of him was still out there and kept tugging him back. The horn only reminded the rest of him to follow the road." },
				{ "SAY", "Sometimes I think we all need a horn like that. Not to stop dreaming, but to keep walking long enough to reach the people waiting for us." },
				{ "EMOTE", "rubs his eyes, as if the memory alone makes him sleepy." }
			}
		}
	},
	{
		id = "gammerita_photo", title = "A Picture of Gammerita", voice = "memory",
		note = "The Hinterlands · Taking a turtle's portrait with the Super Snapper FX.",
		sources = { "https://www.wowhead.com/forever/quest=2944/the-super-snapper-fx" },
		lines = {
			{ "SAY", "Daryn Lightwind in Rut'theran Village handed me a gnomish contraption called the Super Snapper FX and asked me to take a picture of a turtle." },
			{ "SAY", "Not any turtle. Gammerita, a great old turtle in the Hinterlands. I asked why. Daryn said it was for a history, and history needed pictures.", replies = {
				{ "What does it do?", "SAY", "You point it, press the button and it makes a flash and a noise like a goblin sneezing. Out comes a picture, eventually.", cues = { { "snapper", "contraption", "it", "camera" }, { "what", "do", "work", "does" } } }
			} },
			{ "EMOTE", "holds up both hands with thumbs and fingers framing a square, and squints through it." },
			{ "SAY", "Gammerita did not want her picture taken. I learnt that the moment the flash went off. Turtles are faster than you think when they're offended." },
			{ "SAY", "The picture came out. It shows mostly an angry turtle and a bit of my sleeve. Daryn said it was perfect, and I've decided to believe it." }
		},
		variants = {
			hearsay = {
				{ "SAY", "Daryn Lightwind in Rut'theran keeps a little stack of pictures behind the counter. One of them is a turtle, glaring at whoever took it." },
				{ "SAY", "Daryn says it's Gammerita, from the Hinterlands, taken with a gnomish Super Snapper FX. Apparently it took several travellers to get one that wasn't a blur." },
				{ "SAY", "I asked who took the good one. Daryn pointed at the corner of the picture, at a bit of sleeve. It was mine. I'd forgotten." },
				{ "EMOTE", "holds out his arm and studies the sleeve with some suspicion." }
			},
			inference = {
				{ "SAY", "Daryn Lightwind wanted a picture of an old turtle in the Hinterlands for a history. I thought it odd. Then I thought about how old Gammerita must be." },
				{ "SAY", "A creature like that has seen more of the coast than any of us. A picture is a poor record. It's still more than most of us leave." },
				{ "SAY", "I suspect Gammerita disliked the flash more than the idea. I've known elders who felt the same about historians." },
				{ "EMOTE", "squints, as if a bright light just went off in front of him." }
			}
		}
	},
	{
		id = "deeprun_rats", title = "Five Rats and a Flute", voice = "memory",
		note = "Deeprun Tram · Monty's rat roundup with the Rat Catcher's Flute.",
		sources = { "https://www.wowhead.com/forever/quest=6661/deeprun-rat-roundup" },
		lines = {
			{ "SAY", "Down in the Deeprun Tram, between Stormwind and Ironforge, a dwarf named Monty has a rat problem. He gave me a flute and asked me to round up five." },
			{ "SAY", "The Rat Catcher's Flute. You play it, and the rats follow you. I'm a druid. I thought I'd hardly need the flute.", replies = {
				{ "Did you need the flute?", "SAY", "Very much. The rats didn't care at all that I could talk to animals. They cared a great deal about the flute.", cues = { { "flute", "it" }, { "need", "needed", "use", "used", "work" } } }
			}, aside = { "SAY", "There's a lesson in being outdone by a tin whistle. I'm still deciding what it is." } },
			{ "EMOTE", "mimes playing a small flute, fingers moving quickly." },
			{ "SAY", "I walked back along the platform with five rats in a line behind me. A tram went past, and every passenger turned to stare." },
			{ "SAY", "Monty counted them, thanked me and asked for the flute back. I gave it to him. One of the rats still followed me all the way to Ironforge." }
		},
		variants = {
			hearsay = {
				{ "SAY", "A gnome engineer on the Deeprun Tram told me she'd once seen a night elf walking along the platform with a flute and five rats in a neat little line." },
				{ "SAY", "She said the elf looked very serious about it. The rats looked even more serious." },
				{ "SAY", "I asked if she knew what happened after. She said Monty got his rats, and the elf missed three trams because a rat wouldn't stop following him." },
				{ "EMOTE", "glances at his feet as if checking for a rat." }
			},
			inference = {
				{ "SAY", "Monty's rats in the Deeprun Tram taught me that knowing animals isn't the same as being listened to by them." },
				{ "SAY", "The rats followed the flute because it meant something to them. I meant nothing to them, however kindly I spoke." },
				{ "SAY", "I think about that when I'm trying to convince someone of something. It helps to find their flute before I start talking." },
				{ "EMOTE", "taps his fingers in a short, light rhythm." }
			}
		}
	},
	{
		id = "mankrik_wife", title = "What Mankrik Asked For", voice = "hearsay",
		note = "The Barrens · An orc at the Crossroads asks travellers to find his wife.",
		sources = { "https://www.wowhead.com/forever/quest=4921/lost-in-battle" },
		lines = {
			{ "SAY", "At the Crossroads there's an orc named Mankrik who asks every traveller the same thing. His wife was lost in a battle near a tauren camp off the Gold Road." },
			{ "SAY", "He doesn't ask anyone to avenge her. He asks them to find her. Grunts told me he'd been asking for a long time before anyone came back with an answer.", replies = {
				{ "Did anyone find her?", "SAY", "Someone did. They came back and told him. I wasn't there for that part, and I don't think it's anyone's to retell lightly.", cues = { { "her", "wife", "anyone", "she" }, { "find", "found", "back" } } }
			} },
			{ "EMOTE", "lowers his voice a little." },
			{ "SAY", "The Horde travellers who told me this weren't sentimental. They said it the way you'd mention a landmark. Everyone at the Crossroads knows Mankrik's question." },
			{ "SAY", "I've been asked many things at many fires. Find my wife is the one I'd least like to answer, and the one I'd most like someone to try." }
		},
		variants = {
			memory = {
				{ "SAY", "I passed through the Barrens once on the Gold Road and saw what was left of a burned camp. I didn't stop. I had my own errand." },
				{ "SAY", "Weeks later, at the Crossroads, an orc named Mankrik asked me whether I'd seen his wife. He described the camp, and I knew it." },
				{ "SAY", "I told him I'd seen the place but not her. He thanked me and asked the next traveller. He had clearly practised not hoping too much." },
				{ "EMOTE", "looks at the ground for a long moment." }
			},
			inference = {
				{ "SAY", "Mankrik at the Crossroads asks travellers to find his wife, lost in a fight near the Gold Road. He asks Horde and, I've heard, anyone who'll listen." },
				{ "SAY", "It isn't really a request for help. It's a way of keeping her a person instead of a casualty. As long as someone is looking, she's someone to find." },
				{ "SAY", "Both sides of this war have their Mankriks. I've met them on both sides. They ask the same question in different languages." },
				{ "EMOTE", "holds his palms open, empty." }
			}
		}
	},
	{
		id = "winna_kitten", title = "Winna's Kitten", voice = "hearsay",
		note = "Felwood · A kitten taken to the corrupted moonwell at Constellas.",
		sources = { "https://www.wowhead.com/forever/quest=4506/corrupted-sabers" },
		lines = {
			{ "SAY", "In Felwood a woman named Winna Hazzard keeps cats. Travellers told me she sends a kitten in a carrier to the moonwell in the Ruins of Constellas." },
			{ "SAY", "The moonwell there is corrupted. Whatever drinks from it changes. When the kitten comes back to her, it isn't a kitten any more. It's a saber, corrupted and strange.", replies = {
				{ "Why would she do that?", "SAY", "I asked the same thing. I was told she wants to understand what Felwood does, and she cares for the cats that come back.", cues = { { "she", "winna", "her" }, { "why", "would", "do" } } }
			} },
			{ "EMOTE", "curls his fingers like claws, then slowly relaxes them." },
			{ "SAY", "As a druid who knows the shape of a cat from the inside, I didn't like hearing it. As someone who has watched Felwood rot, I understood why somebody had to study it." },
			{ "SAY", "The travellers said she releases the cats to her own keeping afterwards. I hope that's true. I hope someone talks to them." }
		},
		variants = {
			memory = {
				{ "SAY", "I met Winna Hazzard's cat once, after the moonwell at Constellas had changed it. It was resting by her in Felwood, too large and too green." },
				{ "SAY", "I took cat form and sat across from it. It looked at me for a long time. I'm not sure it remembered being small." },
				{ "EMOTE", "lowers himself slightly, the way a cat settles before it decides whether to trust." },
				{ "SAY", "After a while it put its head down on its paws. I took that as permission to stay. I stayed until it slept." }
			},
			inference = {
				{ "SAY", "Winna Hazzard takes kittens to the corrupted moonwell in Constellas and studies what comes back. I've heard it called cruelty and I've heard it called science." },
				{ "SAY", "I think it's both, and also grief. Felwood was a forest once. People who remember that sometimes need to see exactly what was done to it." },
				{ "SAY", "The moonwells were meant to heal. When one does the opposite, someone has to look. I'm only glad it wasn't me holding the carrier." },
				{ "EMOTE", "looks away, towards the darker edge of the camp.", away = "looks away for a moment." }
			}
		}
	},
	{
		id = "hogger_bounty", title = "The Gnoll Everyone Warned Me About", voice = "memory",
		note = "Elwynn Forest · Marshal Dughan's bounty on Hogger.",
		sources = { "https://www.wowhead.com/forever/quest=176/wanted-hogger" },
		lines = {
			{ "SAY", "In Goldshire there's a wanted poster for a gnoll called Hogger. Marshal Dughan pays the bounty. Everyone I met in Elwynn warned me about him, usually twice." },
			{ "SAY", "I thought they were exaggerating. A gnoll in southwestern Elwynn, I said. How bad can he be? A farmer laughed so hard he had to sit down.", replies = {
				{ "Was Hogger that bad?", "SAY", "Worse. The first time I met him I went back to Goldshire much faster than I'd left it, and I wasn't in bear form by choice.", cues = { { "hogger", "gnoll", "he", "him" }, { "bad", "tough", "strong", "dangerous" } } }
			}, aside = { "SAY", "There's a special humility in being chased through a forest by something the local children warned you about." } },
			{ "EMOTE", "rubs the back of his shoulder, where something once hit him very hard." },
			{ "SAY", "The second time, I didn't go alone. Three of us went back together. We came home with his Huge Gnoll Claw for Marshal Dughan." },
			{ "SAY", "Dughan paid us and pinned the claw up behind his desk. He said it would save him a great deal of talking to the next lot of young travellers." }
		},
		variants = {
			hearsay = {
				{ "SAY", "Ask anyone who started out near Goldshire about Hogger. You'll get a story, and in every story he's a little bigger than the last time." },
				{ "SAY", "The facts are simple enough. A gnoll in southwestern Elwynn, a bounty from Marshal Dughan, and a long line of people who went after him too early." },
				{ "SAY", "A guard told me the Marshal keeps count of how many came back the first time. He wouldn't tell me the number. He just smiled." },
				{ "EMOTE", "holds up his hands about a gnoll's height apart, then lifts one higher." }
			},
			inference = {
				{ "SAY", "Hogger is the first real danger most travellers near Goldshire hear about. I've come to think that's his real use, beyond the bounty." },
				{ "SAY", "Every young adventurer in Elwynn learns the same lesson from him: some things you don't face alone. Marshal Dughan seems to count on it." },
				{ "SAY", "I've known worse teachers. Few of them were gnolls, and none of them hit as hard." },
				{ "EMOTE", "flexes his hand slowly, as if remembering a bruise." }
			}
		}
	},
	{
		id = "althalaxx_watch", title = "Watching the Tower of Althalaxx", voice = "memory",
		note = "Darkshore · Elissa Starbreeze sends word to Balthule Shadowstrike.",
		sources = { "https://www.wowhead.com/forever/quest=965/the-tower-of-althalaxx" },
		lines = {
			{ "SAY", "In Darkshore, Elissa Starbreeze asked me to find Balthule Shadowstrike. She'd sent him to the northeast to watch the Tower of Althalaxx." },
			{ "SAY", "I found him crouched in the trees, watching the tower with the patience of someone who had already been there a very long time.", replies = {
				{ "What was at the tower?", "SAY", "Nothing that belonged there. Balthule could tell me more than I could see. I'll leave the rest to him.", cues = { { "tower", "althalaxx", "there" }, { "what", "was", "happening", "inside" } } }
			} },
			{ "EMOTE", "crouches lower, as if hiding behind a tree root." },
			{ "SAY", "I told him Elissa had sent me. He looked relieved, and said it was good tidings, since that meant somebody still remembered he was out there." },
			{ "SAY", "We watched the tower together until dusk. Neither of us said much. Some watches are easier when you only have to share them." }
		},
		variants = {
			hearsay = {
				{ "SAY", "Sentinels in Darkshore talk about Balthule Shadowstrike the way you'd talk about a landmark. He was sent to watch the Tower of Althalaxx, and he watches." },
				{ "SAY", "Elissa Starbreeze sends travellers up to him from time to time, mostly so he knows the rest of the world is still there." },
				{ "SAY", "One of the Sentinels said she once took him a hot meal. He thanked her without taking his eyes off the tower." },
				{ "EMOTE", "keeps his eyes fixed on a point far away." }
			},
			inference = {
				{ "SAY", "Balthule Shadowstrike was sent to watch the Tower of Althalaxx in Darkshore. When Elissa Starbreeze sent me after him, she didn't ask me to help. She asked me to find him." },
				{ "SAY", "I think she knew what long watches do to people. You start to forget that anyone knows you're there." },
				{ "SAY", "A messenger isn't only carrying news. Sometimes the message is simply that someone is still thinking of you." },
				{ "EMOTE", "nods slowly, as if agreeing with himself." }
			}
		}
	},
	{
		id = "kodo_roundup", title = "The Kodo Kombobulator", voice = "memory",
		note = "Desolace · Smeed Scrabblescrew and the old kodos.",
		sources = { "https://www.wowhead.com/forever/quest=5561/kodo-roundup" },
		lines = {
			{ "SAY", "In Desolace a goblin named Smeed Scrabblescrew gave me a device called the Kodo Kombobulator and asked me to bring him five tamed kodos." },
			{ "SAY", "Not just any kodos. The ancient ones, the aged and the dying. The Kombobulator calmed them enough to follow you back to his camp.", replies = {
				{ "What does it do?", "SAY", "It makes an old kodo forget whatever it was walking towards and follow you instead. I didn't love it, and I won't pretend otherwise.", cues = { { "kombobulator", "device", "it" }, { "what", "do", "work", "does" } } }
			}, aside = { "SAY", "Goblins name their devices the way other people name their children: loudly, and with high expectations." } },
			{ "EMOTE", "walks two fingers slowly across his palm, like a kodo plodding along." },
			{ "SAY", "The old kodos were walking somewhere when I found them. A druid notices that. I walked each one back to Smeed as slowly as it liked." },
			{ "SAY", "Smeed paid me and said I was the slowest kodo wrangler he'd ever hired. I told him the kodos had set the pace. He didn't argue." }
		},
		variants = {
			hearsay = {
				{ "SAY", "A trader at Scrabblescrew's Camp told me about Smeed and his Kodo Kombobulator. He sends travellers out to fetch the old kodos of Desolace." },
				{ "SAY", "The ancient ones, the aged and the dying. The device calms them enough to follow a stranger back to camp." },
				{ "SAY", "The trader said one traveller had walked so slowly with his kodos that Smeed timed him. A night elf, apparently. I kept my face very still." },
				{ "EMOTE", "studies the sky with great interest." }
			},
			inference = {
				{ "SAY", "Smeed Scrabblescrew's Kombobulator works on old kodos, the ancient, aged and dying ones in Desolace. I wondered why only those." },
				{ "SAY", "The young ones fight. The old ones have usually decided where they're going, and the device simply changes their mind." },
				{ "SAY", "I can't say whether that was kind or not. I tried to make the walk back gentle. It was the only part of it I could choose." },
				{ "EMOTE", "lowers his head for a moment." }
			}
		}
	},
	{
		id = "dorius_letter", title = "The Letter Dorius Dropped", voice = "memory",
		note = "Searing Gorge · Escorting Dorius on the Suntara Stones errand.",
		sources = { "https://www.wowhead.com/forever/quest=3367/suntara-stones" },
		lines = {
			{ "SAY", "In the Searing Gorge I met a dwarf named Dorius who needed to get back to Ironforge. He asked me to walk with him. He had something to deliver." },
			{ "SAY", "He talked the whole way, about the Suntara Stones and the work he'd been doing. I liked him. I wish I had more of what he said.", replies = {
				{ "Did he make it home?", "SAY", "No. He was shot on the road. When I reached him he'd already dropped a letter, and it was all I could carry back.", cues = { { "dorius", "he", "him", "dwarf" }, { "make", "home", "made", "back", "survive" } } }
			} },
			{ "EMOTE", "holds one hand flat, as if carrying a folded letter carefully." },
			{ "SAY", "I took the letter on. It was his errand, not mine, but it seemed important that someone finish the road he'd started." },
			{ "SAY", "I've walked people home many times since. I still count Dorius as one I didn't get there, and I still carry what he dropped." }
		},
		variants = {
			hearsay = {
				{ "SAY", "Dwarves in Ironforge told me about Dorius, who went to the Searing Gorge for the Suntara Stones and tried to walk home with a stranger as escort." },
				{ "SAY", "He didn't make it. The stranger brought back the letter he'd dropped when he was shot." },
				{ "SAY", "The dwarves spoke of the stranger kindly. I didn't tell them it was me. It felt like Dorius's story, not mine." },
				{ "EMOTE", "rests one hand over his chest for a moment." }
			},
			inference = {
				{ "SAY", "Dorius asked me to see him back to Ironforge from the Searing Gorge. He was shot on the road, and a letter was all that came back." },
				{ "SAY", "I've wondered whether he knew how dangerous the road was. I think he did. I think that's why he wrote it down before he set out." },
				{ "SAY", "People who expect to make it home don't usually write letters first. He was doing both, walking and preparing. That's a kind of courage." },
				{ "EMOTE", "smooths an invisible fold in an invisible page." }
			}
		}
	},
	{
		id = "taelan_dreams", title = "Taelan's Last Road", voice = "memory",
		note = "Western Plaguelands · Escorting Taelan Fordring out of Hearthglen.",
		sources = { "https://www.wowhead.com/forever/quest=5944/in-dreams" },
		lines = {
			{ "SAY", "I walked with Taelan Fordring out of Hearthglen. He'd led Scarlets there, and he'd decided to leave them. It's never safe to walk away from people like that." },
			{ "SAY", "He knew it. He walked anyway. He was going home to see his father, Tirion, after a very long time.", replies = {
				{ "Did he see his father?", "SAY", "Tirion came. He got there in time to hold his son, not to save him. I won't tell more of it than that.", cues = { { "taelan", "he", "his", "father", "tirion" }, { "see", "saw", "meet", "met", "reach" } } }
			} },
			{ "EMOTE", "is quiet for a long moment." },
			{ "SAY", "Tirion told me afterwards that he'd seen that road in his dreams for years, his son walking towards him on it. He'd never once dreamt the ending." },
			{ "SAY", "If you have someone you haven't spoken to in a long time, I'd send word tonight. Taelan waited too long, and he still chose to go." }
		},
		variants = {
			hearsay = {
				{ "SAY", "People in the Plaguelands speak about Taelan Fordring quietly. He left the Scarlets at Hearthglen and tried to go home to his father." },
				{ "SAY", "A few travellers walked with him. The Scarlets didn't let him leave in peace. Tirion Fordring arrived in time to hold his son." },
				{ "SAY", "I heard it from a man who'd been in Hearthglen that day. He said nobody spoke for a long time afterwards, on either side." },
				{ "EMOTE", "lowers his eyes." }
			},
			inference = {
				{ "SAY", "Taelan Fordring tried to leave Hearthglen and the Scarlets behind to return to his father. Tirion had been cast out years before for showing mercy." },
				{ "SAY", "The son found his way back to his father's mercy just as the people he left punished him for it. I don't think that's an accident of the story." },
				{ "SAY", "Leaving is often the bravest thing someone does. It's rarely the safest. I've been glad of every person who did it anyway." },
				{ "EMOTE", "turns his cup slowly in his hands." }
			}
		}
	},
	{
		id = "alther_lockbox", title = "A Druid with Thieves' Tools", voice = "memory",
		note = "Redridge · Lucius's lockbox at Alther's Mill.",
		sources = { "https://www.wowhead.com/forever/quest=2282/althers-mill" },
		lines = {
			{ "SAY", "In Lakeshire a man named Lucius handed me a set of Thieves' Tools and asked me to open his lockbox, which he'd left at Alther's Mill." },
			{ "SAY", "I asked why he didn't open his own lockbox. He said it would be a fine test. I asked a test of what. He smiled and didn't answer.", replies = {
				{ "What was inside?", "SAY", "The Token of Thievery. I'm still not sure whether I passed his test or simply proved I could be talked into anything.", cues = { { "lockbox", "box", "it", "inside" }, { "what", "was", "in", "inside" } } }
			}, aside = { "SAY", "I've opened seed pods, clam shells and one very stubborn walnut. A lock was new." } },
			{ "EMOTE", "mimes fiddling with a very small lock, tongue between his teeth." },
			{ "SAY", "Lucius had warned me that orcs were nosing around the mill. They were. I spent more time hiding behind the millstones than working the lock." },
			{ "SAY", "When I gave Lucius his token, he looked at my scratched fingers and said I had the patience for the work but not the hands. I took it as a compliment." }
		},
		variants = {
			hearsay = {
				{ "SAY", "A fisherman in Lakeshire told me Lucius sends people to Alther's Mill with Thieves' Tools, to open a lockbox he could easily open himself." },
				{ "SAY", "He says it's a test. Of what, nobody's sure. The fisherman thought it was about patience. His wife thought it was about nerve." },
				{ "SAY", "I said it was probably about whether you'd ask Lucius why. They both looked at me and asked how I knew. I didn't answer either." },
				{ "EMOTE", "taps the side of his nose." }
			},
			inference = {
				{ "SAY", "Lucius in Lakeshire gives travellers Thieves' Tools and sends them to open his own lockbox at Alther's Mill. He calls it a test and never says of what." },
				{ "SAY", "I think the box doesn't matter. He wants to see who goes, who comes back, and who keeps the token for themselves." },
				{ "SAY", "Every town has someone like Lucius. Quietly testing strangers and deciding which ones to trust. I'd rather be tested than ignored." },
				{ "EMOTE", "turns an imaginary key, slowly." }
			}
		}
	}
}

for _, story in ipairs(adventures) do
	story.adventure = true
	ns.stories[#ns.stories + 1] = story
end

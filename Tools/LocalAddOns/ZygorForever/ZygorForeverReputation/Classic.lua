local _, ns = ...
local register = ns.Register

local cities = {
	{ 72, "Stormwind", "Alliance", "Clavicus Knavingham##14768", "Stormwind City 53.93,81.67", {7791,7793,7794,7795}, "Elwynn Forest, Westfall, Redridge Mountains and Duskwood" },
	{ 47, "Ironforge", "Alliance", "Mistina Steelshield##14779", "Ironforge 43.22,31.57", {7802,7803,7804,7805}, "Dun Morogh, Loch Modan and the Wetlands" },
	{ 54, "Gnomeregan Exiles", "Alliance", "Bubulo Acerbus##14777", "Ironforge 74.09,48.22", {7807,7808,7809,7811}, "Dun Morogh and the gnome quests for Gnomeregan" },
	{ 69, "Darnassus", "Alliance", "Raedon Duskstriker##14725", "Darnassus 64.02,23.00", {7792,7798,7799,7800}, "Teldrassil, Darkshore and the Alliance side of Ashenvale" },
	{ 76, "Orgrimmar", "Horde", "Rashona Straglash##14726", "Orgrimmar 63.60,51.23", {7826,7827,7831,7824}, "Durotar, the Barrens and the Horde camps in Ashenvale" },
	{ 530, "Darkspear Trolls", "Horde", "Vehena##14727", "Orgrimmar 37.70,87.90", {7833,7834,7835,7836}, "Sen'jin Village, the Echo Isles and the troll quests in Orgrimmar" },
	{ 81, "Thunder Bluff", "Horde", "Rumstag Proudstrider##14728", "Thunder Bluff 43.05,42.72", {7820,7821,7822,7823}, "Mulgore, Camp Taurajo and Freewind Post" },
	{ 68, "Undercity", "Horde", "Ralston Farnsley##14729", "Undercity 71.66,29.23", {7813,7814,7817,7818}, "Tirisfal Glades, Silverpine Forest and Tarren Mill" },
}
local cloth = { "Wool Cloth##2592", "Silk Cloth##4306", "Mageweave Cloth##4338", "Runecloth##14047" }

for _, city in ipairs(cities) do
	local id, name, side, npc, location, quests, zones = unpack(city)
	register(id, name, side, "exalted", "Finish local quests, then donate cloth for the remaining reputation.", function(g)
		g:Check("Finish available quests in " .. zones .. ".", location, {
			"While leveling, use the matching Zygor zone guides first. You can skip this step if you prefer the cloth route.",
			"Complete the quest hubs for all the cities you want before buying Runecloth for any one city. Check the linked capital bars after the shared quest gains, then buy only enough to fill the remaining gaps.",
		}, "not " .. g:At(8) .. " and not completedq(" .. quests[4] .. ")")
		g:Check("Reach level 50 before starting the full cloth chain.", nil, {
			"Level 50 opens the Runecloth donation. You can do the Wool, Silk and Mageweave donations earlier.",
		}, "level < 50 and not " .. g:At(8))
		for i, quest in ipairs(quests) do
			g:Donation(quest, cloth[i], npc, location)
		end
		g:Repeat(8, 50, { 14047, 20, "Runecloth" }, "Get Runecloth from level-50+ humanoids or the Auction House.",
			"Eastern Plaguelands 74.4,76.4", "Give 20 Runecloth to " .. npc:match("^(.-)##") .. " for Additional Runecloth.",
			location, { "50 base reputation per 20 cloth. Tyr's Hand is an outdoor option if you can clear its elites. Farm Stratholme for Runecloth and Argent Dawn at the same time." })
	end)
end

register(529, "Argent Dawn", nil, "exalted", "Save optional quest turn-ins and Scourgestones until ordinary dungeon trash stops paying.", function(g)
	local horde = UnitFactionGroup("player") == "Horde"
	local camp = horde and "Tirisfal Glades 83.19,68.45" or "Western Plaguelands 42.97,83.55"
	g:Check("Pick up an Argent Dawn Commission and equip it before you farm.", camp, {
		"Alliance: Argent Officer Pureheart at Chillwind Camp. Horde: Argent Officer Garush at the Bulwark. If you have the Seal of the Dawn or Rune of the Dawn from the Scholomance chain, it also allows Scourgestone drops.",
	}, "not " .. g:At(8) .. " and itemcount(12846) == 0 and itemcount(13209) == 0 and itemcount(19812) == 0")
	local cauldronStarter = horde and 5096 or 5092
	local cauldronIntro = horde and 5228 or 5215
	local lastCauldron = horde and 5235 or 5225
	local commander = horde and "Scarlet Diversions from High Executor Derrington" or "Clear the Way from Commander Ashlam Valorfist"
	local guide = horde and "Western & Eastern Plaguelands (56–58)" or "Western Plaguelands (52–52), then Western & Eastern Plaguelands (57–58)"
	g:Check("For the outdoor route, start with " .. commander .. ".", camp, {
		"Turn it in to open The Scourge Cauldrons. Pick up the first target before visiting Felstone Field, then follow the Dalson's Tears, Writhing Haunt and Gahrron's Withering quests in " .. guide .. ".",
		"If you already have the cauldron quests or prefer starting in a dungeon group, continue.",
	}, ("not completedq(%d) and not completedq(%d) and not %s"):format(cauldronStarter, cauldronIntro, g:At(5)))
	g:Check("Pick up The Scourge Cauldrons and follow its four farm quests.", camp, {
		"Turn in each cauldron quest before leaving its farm and take the return quest to get your next target. Equip the Commission to collect Scourgestones while you quest.",
		"If starting directly in Stratholme or Scholomance, you can skip this outdoor chain. Save optional one-time rep quests and repeatable cauldron deliveries for after the dungeon trash cap.",
	}, ("completedq(%d) and not completedq(%d) and not %s"):format(cauldronStarter, lastCauldron, g:At(5)))
	g:Reach(5, "Clear undead in the Western Plaguelands.", "Western Plaguelands 50.80,79.40", {
		"Clear Sorrow Hill and the farms, or start straight in Stratholme or Scholomance if you have a group. Keep the Scourgestones and Valor Tokens for later.",
	})
	g:Reach(6, "Clear Stratholme or Scholomance with the Commission equipped until the trash rep cap.", "Eastern Plaguelands 27.7,10.4", {
		"Test a normal undead kill. The Forever dungeon guide reports a cutoff of 11,999/12,000 Honored for eligible trash. Boss kills continue to pay after that.",
		"At the back entrance, use the Key to the City or enter through the main gate. Scholomance is on Caer Darrow in the Western Plaguelands.",
		"Take your dungeon quests before the run. Turn in the ones you need to open a follow-up, such as Plagued Hatchlings for Healthy Dragon Scales. Save other finished quests, the stones and the scales until trash stops paying.",
	}, nil, 11999)
	g:Reach(8, "Use a saved hand-in to cross into Revered and continue turning in items to Exalted.", "Eastern Plaguelands 81.5,59.1", {
		"Light's Hope Chapel offers the repeatables. Turn in 20 Minion's, 10 Invader's or 1 Corruptor's per batch. A turn-in grants reputation and a Valor Token, which can add more reputation when used.",
		"Use your saved quests and Healthy Dragon Scales now. Eligible dungeon bosses and repeatable cauldron deliveries also continue paying.",
		"Reserve 10 Valor Tokens for the Revered shoulder enchant unlock and 25 for the Exalted unlock if you want both. Use other tokens for reputation.",
		"Each estimate below covers a single type of stone. Recheck after spending your other stones and any spare Valor Tokens.",
		g:Budget(8, 25, "Minion's hand-ins", { { 12840, 20, "Minion's Scourgestones" } }),
		g:Budget(8, 25, "Invader's hand-ins", { { 12841, 10, "Invader's Scourgestones" } }),
		g:Budget(8, 25, "Corruptor's hand-ins", { { 12843, 1, "Corruptor's Scourgestones" } }),
	})
end)

register(349, "Ravenholdt", nil, "exalted", "Kill Syndicate first, then deliver Heavy Junkboxes from rogue pickpocketing.", function(g)
	g:Reach(6, "Farm Syndicate at Northfold Manor, then try Stromgarde if the camp is busy.", "Arathi Highlands 27.1,30.6", {
		"Stop when kills stop paying around 11,999/12,000 Honored. Keep any Heavy Junkboxes until then.",
	}, nil, 11999)
	g:Repeat(8, 75, { 16885, 5, "Heavy Junkboxes" }, "Have a Rogue pickpocket Heavy Junkboxes in Blackrock Spire or buy them from another player.",
		nil, "Give 5 Heavy Junkboxes to Fahrad for Junkboxes Needed.", "Alterac Mountains 84.45,80.32", {
			"75 base reputation per 5. Take the road into the hills from northeastern Hillsbrad. Fahrad is upstairs outside the manor.",
			"Keep at least one loot item inside each box. The boxes can be traded. Never kill Ravenholdt NPCs for the Syndicate on this route.",
		})
end)

register(809, "Shen'dralar", nil, "exalted", "Use repeatable Libram quests at the Dire Maul library.", function(g)
	g:Check("Bring a Dire Maul group or arrange access to the Athenaeum library.", "Feralas 59.0,45.2", {
		"Use the library passage from Dire Maul North or West. Bring a Crescent Key or someone able to open the route. Use Dungeon Crawler or the dungeon guide for the library approach.",
		"Hand in cheap class books or other relevant one-time quests first. If you already finished them, go directly to the Librams.",
	}, "not " .. g:At(8))
	g:Reach(8, "Repeat the cheapest Libram quest with Lorekeeper Lydros in the Athenaeum.", nil, {
		"Focus: Libram of Focus, 1 Pristine Black Diamond, 4 Large Brilliant Shards and 2 Skin of Shadow from Scholomance.",
		"Protection: Libram of Protection, 1 Pristine Black Diamond, 2 Large Brilliant Shards and 1 Frayed Abomination Stitching from Stratholme.",
		"Rapidity: Libram of Rapidity, 1 Pristine Black Diamond, 2 Large Brilliant Shards and 2 Blood of Heroes from the Plaguelands.",
		"Pick one kit estimate at a time. Each uses 200 base rep per turn-in. Librams are Unique, so buy or withdraw them one at a time. Recheck after each hand-in if you mix kits.",
		g:Budget(8, 200, "Focus kits", {
			{ 18333, 1, "Libram of Focus" }, { 18335, 1, "Pristine Black Diamonds" },
			{ 14344, 4, "Large Brilliant Shards" }, { 12753, 2, "Skin of Shadow" },
		}),
		g:Budget(8, 200, "Protection kits", {
			{ 18334, 1, "Libram of Protection" }, { 18335, 1, "Pristine Black Diamonds" },
			{ 14344, 2, "Large Brilliant Shards" }, { 12735, 1, "Frayed Abomination Stitching" },
		}),
		g:Budget(8, 200, "Rapidity kits", {
			{ 18332, 1, "Libram of Rapidity" }, { 18335, 1, "Pristine Black Diamonds" },
			{ 14344, 2, "Large Brilliant Shards" }, { 12938, 2, "Blood of Heroes" },
		}),
	})
end)

register(909, "Darkmoon Faire", nil, "exalted", "Use the low-tier fair turn-ins first, then trade finished decks.", function(g)
	local alliance = UnitFactionGroup("player") == "Alliance"
	local fair = alliance and "Elwynn Forest 42.0,68.6" or "Mulgore 37.5,38.7"
	g:Check("Check the calendar for the active Darkmoon Faire site and bring eligible turn-in materials.", fair, {
		"The fair alternates between Goldshire in Elwynn Forest and the Thunder Bluff approach in Mulgore. The arrow shows the site on your side of the faction border.",
		"Save completed decks until the cheap reputation-paying exchanges are used up. Compare the price of full hand-in batches between the animal-part and profession options.",
	}, "not " .. g:At(8))
	local materialTiers = {
		{ 500, 1, "Small Furry Paws or Coarse Weightstones" },
		{ 1100, 10, "Torn Bear Pelts or Heavy Grinding Stones" },
		{ 1700, 20, "Soft Bushy Tails or Green Iron Bracers" },
		{ 2500, 30, "Vibrant Plumes or Mechanical Repair Kits" },
	}
	for tier, entry in ipairs(materialTiers) do
		local points, level, examples = unpack(entry)
		g:Reach(4, ("Use a cheap tier-%d hand-in, such as %s."):format(tier, examples), fair, {
			"Once the reputation cutoff is reached, the lower-tier quest disappears. You can skip this tier if a higher one is cheaper.",
		}, "level >= " .. level, points)
	end
	g:Check("Use the initial high-tier hand-ins that still show a reputation reward.", fair, {
		"Compare the first Evil Bat Eye, Glowing Scorpid Blood, Dense Grinding Stone, Thorium Widget and Rugged Armor Kit exchanges. Test one batch and check the gain before buying more.",
		"The reported material ceiling is 5,999/6,000 Friendly. The named repeatables beginning with More, such as More Armor Kits, pay tickets only. Once your remaining material quests stop granting rep, go to the deck step even if you are below that ceiling.",
	}, "level >= 40 and not " .. g:At(5, 5999))
	g:Reach(8, "Turn in completed Darkmoon decks to Professor Thaddeus Paleo during the fair.", fair, {
		"Compare completed deck prices against the Ace plus cards Two through Eight. Beasts, Portals, Warlords and Elementals are the Classic deck families.",
		"Each deck usually gives 150 base rep. Turn in one deck first and use your actual gain to budget additional decks. Tickets are a separate currency.",
		g:Budget(8, 150, "Deck hand-ins", { { { 19228, 19257, 19267, 19277 }, 1, "Completed Darkmoon decks" } }),
	})
end)

register(87, "Bloodsail Buccaneers", nil, "limited", "Booty Bay guard farm and the late-standing Classic fallback. Validate the last stage on Forever.", function(g)
	g:Check("Choose the Bloodsail grind before rebuilding Steamwheedle reputation.", nil, {
		"Every Booty Bay guard kill damages goblin standings. Finish purchases or errands in the affected towns first. Repair the goblin bars afterward using pirates that do not cost Bloodsail reputation.",
		"Save Dressing the Part and the Avast Ye quests for after the last kill source you can verify if aiming for Exalted. If you only want the hat, use Fleet Master Firallon's Admiral quest at Friendly.",
	}, "not " .. g:At(8))
	g:Reach(7, "Group up and kill Booty Bay Bruisers while they still give Bloodsail reputation.", "Stranglethorn Vale 28.9,75.2", {
		"Set Booty Bay At War in the reputation panel if necessary. Track the gain after a kill. The guards can be expensive and difficult to solo.",
		"Reported late guard cutoffs differ. Use the combat reputation gain to decide when to stop. If it stops before Revered, you can advance manually to investigate the late farm.",
	})
	g:Check("Test Jazzrik at Kargath before committing to the late-standing grind.", "Badlands 2.9,47.9", {
		"The Classic fallback is the long Jazzrik respawn farm in Kargath. Verify a gain on your Forever character first. Access and the last useful point can differ from Classic.",
		"Test this before farming thousands of kills. The late Classic cutoff remains unverified on Forever.",
	}, "not " .. g:At(8))
	g:QuestDone(4621, "Turn in the saved Bloodsail quests to Fleet Master Firallon on the southern ships.", "Stranglethorn Vale 30.60,90.60", {
		"If aiming for Exalted, wait until your last verified kill source stops. For the Bloodsail Admiral's Hat, complete Avast Ye, Admiral! at Friendly.",
	}, g:At(5))
end)

local cartel = {
	{ 21, "Booty Bay", "Stranglethorn Vale 28.9,75.2", "The Barrens 63.7,49.2", "For direct rep at lower standing, defeat Bloodsail pirates south of Booty Bay around 29.8,81.2. Those kills cost Bloodsail reputation. Use Southsea if preserving it." },
	{ 470, "Ratchet", "The Barrens 62.6,39.6", "The Barrens 63.7,49.2", "Southsea pirates south of Ratchet give Ratchet directly and can spill over to the other goblin towns." },
	{ 369, "Gadgetzan", "Tanaris 51.6,28.8", "Tanaris 72.9,46.6", "Farm Southsea pirates at Lost Rigger Cove for Gadgetzan. Check the other goblin bars for spillover." },
	{ 577, "Everlook", "Winterspring 61.0,37.5", "The Barrens 63.7,49.2", "Everlook has no well-documented dedicated pirate kill farm. Use its Winterspring quests and spillover from Ratchet or Gadgetzan pirates." },
}
for _, entry in ipairs(cartel) do
	local id, name, hub, farm, advice = unpack(entry)
	register(id, name, nil, "exalted", "Use quests and pirate spillover to raise the Steamwheedle towns together.", function(g)
		g:Check("If you want Bloodsail as well, do that grind before recovering your goblin standings.", nil, {
			"Use the Bloodsail guide first. Buy anything you need from town vendors before becoming hostile.",
			"Cloth recovery NPCs can restore a hostile town toward Neutral at the expense of Bloodsail. Skip them to keep pirate reputation. Kill Southsea pirates instead.",
		}, "not " .. g:At(8) .. " and not " .. g:At(4))
		g:Check("Use the early pirate reputation before spending your saved " .. name .. " quest turn-ins.", farm, {
			advice,
			"Ordinary Bloodsail pirates and Wastewander are reported to stop around Friendly. Southsea pirates south of Ratchet (63.7,49.2) and in Lost Rigger Cove (72.9,46.6) are reported to pay into the approach to Honored.",
			"Check the specific town's bar and switch camps when its gain stops. Use the Southsea camps if you want to keep Bloodsail standing.",
		}, "not " .. g:At(6))
		g:Check("Test whether another town's camp still gives spillover before turning in quests.", farm, {
			"Compare a Southsea kill near Ratchet with one in Lost Rigger Cove. Watch the " .. name .. " bar. If a camp still pays into Honored, you can keep your quests for after that farm.",
			"If neither camp pays, continue to the remaining quest rewards. A late Classic spillover cap is not guaranteed in Forever.",
		}, g:At(6) .. " and not " .. g:At(8))
		g:Check("Finish unused goblin quests after the available kill reputation has run out.", hub, {
			"Do the Ratchet, Stranglethorn, Tanaris and Winterspring goblin hubs. Finish the three OOX rescues and their shared follow-up if available.",
			"Save any remaining one-time quests while a repeatable camp still moves your target bar. That also preserves quest gains if your own direct camp has already capped.",
		}, "not " .. g:At(8) .. " and " .. g:At(4))
		g:Reach(8, "Use any remaining quest rewards or still-paying pirate spillover to fill the final gap.", nil, {
			"Confirm a gain on the specific town after one kill. Late spillover cutoffs can differ from the Classic route. If no farm moves the bar, stop and check whether you have quests left.",
			"Powderfuse has its own quest route.",
		})
	end)
end

register(59, "Thorium Brotherhood", nil, "limited", "Test the Thorium Point and Grim Guzzler turn-ins before buying materials.", function(g)
	g:Check("Complete What the Flux? at Thorium Point and check that the repeatable quests are offered.", "Searing Gorge 38.8,28.5", {
		"Pick up the other Thorium Point quests before doing the Slag Pit loop. Current Forever reports describe the repeatables and Lokhtos as gated with Molten Core. Verify the quest is offered before buying or farming materials.",
	}, "not " .. g:At(5) .. " and not completedq(7722)")
	g:Check("Check Burninate's turn-ins to reach Friendly.", "Searing Gorge 38.8,28.5", {
		"The Classic exchange is 2 Incendosaur Scales, 1 Coal and one of 10 Heavy Leather, 4 Iron Bars or 4 Kingsblood for 25 reputation. Farm Incendosaurs in the Slag Pit around 51.7,37.2.",
	}, "not " .. g:At(5))
	g:Check("Test Dark Iron Residue turn-ins with Burninate before stockpiling.", "Searing Gorge 38.8,28.5", {
		"The Classic Friendly-to-Honored turn-in is 4 residue per 25 reputation. If it becomes available, use residue before spending Dark Iron Ore or Blood of the Mountain, which can still pay at higher standing.",
	}, "not " .. g:At(6))
	g:Check("Check Lokhtos Darkbargainer inside the Grim Guzzler in Blackrock Depths.", "Searing Gorge 37.25,94.39", {
		"If Lokhtos is present and the turn-ins grant rep, compare 10 Dark Iron Ore (50 rep) with 1 Blood of the Mountain (200 rep). Check actual gain before purchasing more.",
		"Mine Dark Iron in Blackrock Depths, Searing Gorge or Burning Steppes, or use the Auction House. Molten Core and its cores are unavailable on the current raid schedule.",
	}, "not " .. g:At(8))
end)

register(589, "Wintersaber Trainers", "Alliance", "exalted", "Repeat Rivern Frostwind's quests and combine furbolgs with Timbermaw.", function(g)
	g:Reach(4, "Repeat Frostsaber Provisions with Rivern Frostwind at Frostsaber Rock.", "Winterspring 49.94,9.84", {
		"Bring 5 Shardtooth Meat and 5 Chillwind Meat per trip. Hunt bears and chimaeras together around 58.0,19.0.",
		g:Budget(4, 50, "Frostsaber Provisions", {
			{ 12622, 5, "Shardtooth Meat" }, { 12623, 5, "Chillwind Meat" },
		}, 1500),
	}, nil, 1500)
	g:Reach(8, "Repeat Winterfall Intrusion with Rivern Frostwind.", "Winterspring 49.94,9.84", {
		"Kill 5 Winterfall Shamans and 5 Winterfall Ursas east of Everlook around 67.0,35.6. Finish Winterfall Activity from Salfa first so you can also farm Timbermaw beads.",
		"At Honored, add Rampaging Giants when you have a strong group or Winterfall Village is crowded. The giants and preservers are around 62.2,68.8. Both repeatables give 50 base rep.",
		"At Exalted, buy the Winterspring Frostsaber from Rivern if you want the mount.",
		g:Budget(8, 50, "Winterfall Intrusion or Rampaging Giants"),
	})
end)

register(630, "Ravasaur Trainers", "Horde", "exalted", "Use the Forever ravasaur repeatables in Un'Goro Crater.", function(g)
	g:Reach(4, "Repeat Ravasaur Provisions with Mor'vek.", "Un'Goro Crater 71.6,73.9", {
		"Get the quest before hunting diemetradons and pterrordaxes. The meat only drops on the quest, so collect one batch at a time.",
		g:Budget(4, 50, "Ravasaur Provisions", {
			{ 264360, 5, "Diemetradon Meat" }, { 264361, 5, "Pterrordax Meat" },
		}, 1500),
	}, nil, 1500)
	g:Reach(8, "Repeat Silithid Intrusion with Mor'vek.", "Un'Goro Crater 71.6,73.9", {
		"Head southwest to the Slithering Scar and kill the requested silithids. Use Provisions if the scar is busy or its NPCs are faster for your character.",
		"At Honored, take Stomping Giants and combine the silithid route with elite stegodons at Terror Run if grouped. Each repeatable gives 50 base rep.",
		"At Exalted, buy the Venomhide Ravasaur from Mor'vek if you want the mount.",
		g:Budget(8, 50, "Silithid Intrusion or Stomping Giants"),
	})
end)

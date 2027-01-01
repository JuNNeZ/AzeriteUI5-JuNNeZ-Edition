local _, ns = ...
local register = ns.Register

register(576, "Timbermaw Hold", nil, "exalted", "Blackmaw Hold to Friendly, outdoor kills to Revered, then repeatable hand-ins.", function(g)
	g:Reach(5, "Clear Blackmaw Hold with a group until Friendly, or kill outdoor Deadwood furbolgs.", "Azshara 38.6,33.2", {
		"Blackmaw Hold is a level 55–60 dungeon in northern Azshara. Use the existing Blackmaw collection guide, Dungeon Crawler or the dungeon journal for the route inside.",
		"Solo alternative: start Timbermaw Ally with Grazle at southern Felwood (50.93,85.01) or Deadwood of the North with Nafien at the north tunnel (64.77,8.13). Their quests unlock the local feather turn-ins.",
		"Keep Blackmaw Pouches and save dungeon quest turn-ins until Friendly when they are not needed to unlock more quests for your run.",
	})
	g:QuestDone(86746, "Accept The Legashi Threat from Ekkal and turn it in to unlock Legashi Horns.", "Azshara 42.0,38.9", {
		"Requires level 47. Kill 5 Legashi Satyrs, 5 Legashi Rogues and 5 Legashi Hellcallers, then report back to Ekkal.",
		"Take Report to Rageroar for the rest of the Azshara chain. Use Feralas & Azshara (53–54) on Alliance or Azshara (54–54) on Horde for the starter objectives.",
	})
	g:Check("Unlock the repeatables at the outdoor camp you plan to farm.", "Winterspring 27.74,34.50", {
		"For Winterfall Spirit Beads, do Winterfall Activity with Salfa at the eastern tunnel entrance. For Deadwood Headdress Feathers, do Timbermaw Ally with Grazle or Deadwood of the North with Nafien in Felwood.",
		"Choose either camp. If you already finished the relevant starter, continue to the farm.",
	}, ("not %s and (not completedq(8464) or not (completedq(8460) or completedq(8461)))"):format(g:At(7)))
	g:Reach(7, "Clear Deadwood or Winterfall camps while kills still pay. Complete the Azshara and Blackmaw quests.", "Winterspring 67.0,35.6", {
		"Use Winterfall Village east of Everlook or Felpaw Village in northern Felwood around 63,10. Ordinary furbolgs stop paying at Revered. Named chiefs may still pay after that.",
		"If farming Wintersaber Trainers, do Winterfall Intrusion on the same loops. Save feathers, beads, horns and pouches while cheap kills still count.",
		"Turn in quests needed for access or the next unlock. If you have enough paying kills planned, save other finished quests that still grant rep at Revered.",
	})
	g:Repeat(8, 100, { 235256, 5, "Severed Legashi Horns" }, "Farm Severed Legashi Horns from the Legashi satyrs in northern Azshara.",
		"Azshara 58.2,19.5", "Give 5 Severed Legashi Horns to Ekkal.", "Azshara 42.0,38.9", {
			"100 base reputation per 5 horns. Spend your saved Timbermaw items first. You can hand in horns any time after The Legashi Threat if you want to skip a slower kill grind.",
			"Faster with gold: buy Blackmaw Pouches and exchange them at Ekkal from level 55. Five give 150 on the first hand-in and 100 each repeat. Horns and pouches both work to Exalted.",
			"Spend feathers with Grazle or Nafien, and Winterfall Spirit Beads with Salfa. These give 50 per 5. Turn in your banked stock before farming more horns.",
			"Each estimate uses one turn-in type. Check again after using your other saved materials.",
			g:Budget(8, 100, "Blackmaw Pouch repeats", { { 273050, 5, "Blackmaw Pouches" } }),
			g:Budget(8, 50, "Deadwood feather hand-ins", { { 21377, 5, "Deadwood Headdress Feathers" } }),
			g:Budget(8, 50, "Winterfall bead hand-ins", { { 21383, 5, "Winterfall Spirit Beads" } }),
		}, "completedq(86746)")
end)

register(2747, "Barkskin Burrow", nil, "exalted", "Finish the Barkskin camp quests, then repeat Beads for Brerufa.", function(g)
	g:QuestDone(93952, "Complete Balance Through Strength for Brerufa to open the burrow quests and bead turn-in.", "Mount Hyjal 20.57,71.71", {
		"Requires level 54. Kill 9 Deadwood Den Guardians in the canyon east of Brerufa. Keep the Deadwood Tribal Beads that drop while questing.",
	})
	g:QuestDone(91697, "Finish Of Friend and Fur, Sweetpaw Jam and Meet the Elders inside Barkskin Burrow.", "Mount Hyjal 21.02,74.11", {
		"Take Of Friend and Fur from Brerufa, then head through the cave entrance to Osi Mistpaw. Bring Osi 30 Bear Berries for Sweetpaw Jam before meeting the elders.",
	})
	g:QuestDone(91696, "Take the burrow quests and finish Barkskin Breakout and the Open Season escort.", "Mount Hyjal 31.5,58.6", {
		"Pick up the available quests from the elders and other Barkskin first. Use Mount Hyjal (58–60) for its burrow quest circuit, then find the Matriarch in Deadwood Den for the escort.",
		"Report back to Brerufa for Open Season. The escort alone awards 500 base reputation.",
	})
	local function beads(rank)
		g:Repeat(rank, 150, { 263439, 8, "Deadwood Tribal Beads" }, "Farm Deadwood furbolgs for 8 Deadwood Tribal Beads.",
			"Mount Hyjal 34.0,75.1", "Turn in Beads for Brerufa with 8 Deadwood Tribal Beads.", "Mount Hyjal 20.57,71.71", {
				"150 base reputation per 8. Use any beads you collected while questing before farming more.",
				"Save 15 extra beads for Dala Fairmaw's Honored satchel if you want it.",
			}, "completedq(93952)")
	end
	beads(4)
	g:QuestDone(94504, "Turn in Barkskin Beginnings to Elder Mistpaw at Neutral.", "Mount Hyjal 21.78,78.97", nil, g:At(4))
	beads(5)
	g:QuestDone(96666, "Turn in Burrow Bonding to Elder Pinespeaker at Friendly.", "Mount Hyjal 21.6,79.4", nil, g:At(5))
	beads(8)
end)

register(2758, "Nightclaw Druids", nil, "exalted", "Shadowgale Forest quests, then Al'Aketh Cultist's Ears to Exalted.", function(g)
	g:QuestDone(94484, "Follow Unnerving Silence from Lotheluum Starbreeze to Elegael Thornpaw.", "Zephras Isle 63.99,75.10", {
		"Use the skyboat via Dalaran (Alliance) or the Skyborne camp in Mulgore (Horde). If you are already in Shadowgale Forest and Elegael offers A Sacrifice in Vain, that route also opens the ear quest.",
		"Elegael is at 61.75,39.15. Pick up the local Nightclaw quests before fighting Al'Aketh.",
	}, "not (haveq(94493) or completedq(94493) or completedq(93165) or haveq(93165))")
	g:QuestDone(94493, "Finish A Sacrifice in Vain with Elegael Thornpaw.", "Zephras Isle 61.75,39.15",
		nil, "haveq(94493) and not (haveq(93165) or completedq(93165))")
	g:QuestDone(93165, "Finish Mercy Falls on Deaf Ears for Vayn Moongaze in Shadowgale Forest.", "Zephras Isle 63.8,36.0", {
		"Once Unnerving Silence or A Sacrifice in Vain is complete, accept the quest from Vayn before collecting the first 5 ears around the Shrine of Akir.",
		"Complete other available Shadowgale quests on the same loops before farming extra ears.",
	})
	g:Repeat(8, 200, { 258771, 5, "Al'Aketh Cultist's Ears" }, "Farm Al'Aketh Cultist's Ears from Skypriests and Honor Guards around the Shrine of Akir.",
		"Zephras Isle 63.0,47.0", "Give 5 Al'Aketh Cultist's Ears to Vayn Moongaze for More Al'Aketh Ears.", "Zephras Isle 63.8,36.0", {
		"200 base reputation per 5 ears in the recent guides. Compare the gain to your bar before budgeting, since earlier beta guides report higher rates.",
		"Clear a circuit between cultist packs. Honored unlocks armor recipes, Revered the squirrel, and Exalted the mantle and title.",
	}, "completedq(93165)")
end)

register(2819, "The Watchers", nil, "exalted", "Barrow Deeps trash to Friendly, then the statuette and scheduled boss clears.", function(g)
	g:Reach(5, "Farm Barrow Deeps trash in a level-60 raid group until Friendly.", "Mount Hyjal 68.9,62.5", {
		"Agree on a trash-only run before killing bosses. Reset with everyone outside when the trash is clear and the group has no boss lockout. Save the Unsullied Owl Statuette if it drops.",
		"Your alternative is to join the weekly raid immediately if trash-only groups are scarce. Bosses pay at higher standings, so trash first uses both sources efficiently.",
	})
	g:QuestDone(97267, "Use and turn in the Unsullied Owl Statuette with Thera Duskwhisper after Friendly.", "Winterspring 52.9,40.3", {
		"Thera is at the Watchers camp near Nelanna Keeneye. This quest gives 1,500 base reputation once per character.",
	}, g:At(5) .. " and (itemcount(275985) > 0 or haveq(97267))")
	g:Reach(6, "Clear the first five Barrow Deeps bosses until Honored.", "Mount Hyjal 68.9,62.5", {
		"Collect the Corrupted Shards from Chillhowl, Tangleclaw, Khalith, the Sorrowful and Amethrax. Check the raid reset before planning the next clear.",
	})
	g:Reach(8, "Clear Barrow Deeps bosses each reset and open the locked wing when your group can.", "Mount Hyjal 68.9,62.5", {
		"At Honored, the key holder combines the five shards, follows Thera's quest, and gets Intricate Filigree from Nelanna. Budget 200 gold, 2 Arcanite Bars and 1 Greater Eternal Essence for the Brooch of the Wardens.",
		"One player with the brooch can open the wing for the raid. Pick up the signet for your role from Nelanna at each standing when the upgrade is worthwhile.",
		"If you loot your first statuette after Honored, go back to the statuette step before your next clear.",
	})
end)

register(2765, "Guardians of Hyjal", nil, "exalted", "Do the Mount Hyjal quest chain and progress through Hyjal Summit with a raid group.", function(g)
	g:QuestDone(96321, "Start The Dying God with Velician and follow the Mount Hyjal (58–60) storyline.", "Mount Hyjal 36.73,78.37", {
		"Use the leveling guide for the intervening story quests. The Staff of the Mountain starts with Tiala Whitemane later in the zone at 73.35,81.89.",
	})
	g:Reach(5, "Use Hyjal Summit trash to reach Friendly before spending optional quest reputation.", "Mount Hyjal 89.8,32.7", {
		"With a level-60 raid group, clear trash before bosses if you can. The reported trash cutoff is Friendly. Save ready, optional rep quests for after it.",
		"If there is no trash group, continue with the story and raid when you can. Take any quest needed for a follow-up when you need it.",
	})
	g:QuestDone(92169, "Finish The Staff of the Mountain, then Paying Back the Pact with Tiala Whitemane.", "Mount Hyjal 68.85,50.60", {
		"Use the staff to remove the Blackthorne Cultists' wards before killing the 10 targets.",
	})
	g:QuestDone(92833, "Complete Ve'han's Fall, then collect the research notes before leaving the lodge.", "Mount Hyjal 68.85,50.60", {
		"Take the follow-up from Tiala and fight Ve'han at the lodge. After the kill, use the bookshelf near 76.9,35.4 for Challenger of the Gods.",
	})
	g:QuestDone(93848, "Return to Tiala for Work Well Done.", "Mount Hyjal 68.85,50.60")
	g:QuestDone(93521, "Start Challenger of the Gods from the bookshelf in Ve'han's lodge.", "Mount Hyjal 76.9,35.4", {
		"After picking up the notes, report back to Tiala Whitemane.",
	}, "not haveq(93521)")
	g:QuestDone(93521, "Turn in Challenger of the Gods to Tiala Whitemane.", "Mount Hyjal 68.85,50.60", nil, "haveq(93521)")
	g:Check("Finish Return to Jereman if Tiala offers it after the story chain.", "Mount Hyjal 68.85,50.60", {
		"The Capricious Corvid is in the Mount Hyjal leveling guide. Return to Jereman pays another 150 base rep.",
	}, "not completedq(99670) and not " .. g:At(8))
	g:Reach(8, "Continue Hyjal Summit boss clears on each raid reset.", "Mount Hyjal 89.8,32.7", {
		"After Bandalar, take The Gods of the Summit from Jereman, then The Darkness Below and The Wild King Must Die as they unlock.",
		"Boss kills are the sustained source. At Revered, get the Rousing Seed Pod if you plan to equip a second Artisan's Tier piece. The faction tabard is at Exalted.",
	})
end)

local centaurs = {
	{ 92, "Gelkis Clan Centaur", "Gelkis", "Magram", "Desolace 35.69,92.24", "Desolace 69.0,69.2", "Molkar", 93227, 94873,
		93034, "Uthek the Wise", "Desolace 36.22,79.25", 93128, "Shen'dralas 20.92,22.71" },
	{ 93, "Magram Clan Centaur", "Magram", "Gelkis", "Desolace 66.24,79.39", "Desolace 37.4,85.3", "Gorhak", 93226, 94872,
		92841, "Warug", "Desolace 74.97,68.16", 93196, "Shen'dralas 35.70,12.70" },
}
local horde = UnitFactionGroup("player") == "Horde"
local desolaceStart = horde and "Desolace 56.29,59.67" or "Desolace 66.66,10.94"
local desolaceNPC = horde and "Gurda Wildmane" or "Captain Pentigast"
local carvedTotems = horde and 93225 or 93224

for _, centaur in ipairs(centaurs) do
	local id, name, chosen, rival, hub, farm, npc, allianceFriendship, hordeFriendship,
		valleyQuest, valleyNPC, valleyStart, finale, valleyInside = unpack(centaur)
	local friendship = horde and hordeFriendship or allianceFriendship
	local befriended = ("completedq(%d)"):format(friendship)
	register(id, name, nil, "exalted", "Choose one centaur clan, unlock its chain, then repeat Economic Warfare.", function(g)
		g:QuestDone(carvedTotems, "Complete Carved Centaur Totems for " .. desolaceNPC .. ".", desolaceStart, {
			"Start at level 30. Kill " .. rival .. " centaurs for the totems and return to the same quest giver.",
			"Pick one clan. Buy the other clan's rewards before switching. Kills and turn-ins can cost substantial opposing reputation.",
		}, "not " .. befriended)
		g:Reach(4, "Reach Neutral with " .. chosen .. " by killing opposing centaurs before delivering the Totem Tote.", farm, {
			"Pick up Buying Friendship: " .. chosen .. " from " .. desolaceNPC .. " after Carved Centaur Totems. It gives you the Totem Tote.",
			"If the rival Buying Friendship quest is in your log, you have to remove it yourself before choosing a different clan.",
		}, "not " .. befriended)
		g:QuestDone(friendship, "Complete Buying Friendship: " .. chosen .. " to unlock Economic Warfare.", hub, {
			"Take the Totem Tote from " .. desolaceNPC .. " at " .. desolaceStart .. " to " .. npc .. ". You can do this even if your reputation is already Friendly or higher.",
			"The turn-in gives 3,000 base reputation and costs 15,000 with the other clan.",
		})
		g:Check("Do the Friendly clan quests and any crafting orders you can fill cheaply.", hub, {
			"Use the relevant Desolace branch for quest objectives. The early clan and profession quests give reputation before you spend spare totems.",
		}, g:At(5) .. " and not " .. g:At(6))
		g:Reach(6, "Reach Honored with the remaining clan quests, opposing centaur kills or Economic Warfare.", hub, {
			"Use paying rival kills you already plan to do. Test a kill when the bar approaches Honored. Turn in 5 Carved Centaur Totems to " .. npc .. " for 750 base reputation if you need to bridge the gap.",
			"Keep any surplus for after the Valley of Bones questline or for profession recipes.",
		}, befriended)
		local valleyOpen = g:At(6) .. " and level >= 35 and " .. befriended
		g:QuestDone(valleyQuest, "Start Valley of Bones with " .. valleyNPC .. " and follow the breadcrumb into Shen'dralas.", valleyStart, {
			"Requires Honored and level 35. Take the other quests from your clan's emissaries inside Shen'dralas.",
		}, valleyOpen)
		g:QuestDone(finale, "Finish the Valley of Bones chain through Khan Jehn before the long totem grind.", valleyInside, {
			"The finale gives 6,000 base reputation. Follow the Gelkis branch to kill Khan Jehn or the Magram branch to resurrect him.",
		}, valleyOpen)
		g:Repeat(8, 750, { 254432, 5, "Carved Centaur Totems" }, "Farm Carved Centaur Totems in Desolace or compare Auction House prices.",
			"Desolace 70.1,46.6", "Turn in 5 Carved Centaur Totems for Economic Warfare with " .. npc .. ".", hub, {
				"750 base reputation per 5. Keep totems until you finish the one-time quests. Test the first hand-in at your current standing before buying in bulk.",
				"Check the opposing faction before turning in. The Magram quest records a loss of 3,750 Gelkis reputation per batch.",
			}, befriended)
	end)
end

local trading = {
	{2586, "Azeroth Commerce Authority", "Alliance", "Redridge Mountains 9.6,71.0", "Marcy Baker", 98247, 100360, 100362},
	{2587, "Durotar Supply and Logistics", "Horde", "The Barrens 50.15,29.35", "Dokimi", 98248, 100361, 100363},
}
for _, trade in ipairs(trading) do
	local id, name, side, hub, npc, label, hired, deliveries = unpack(trade)
	register(id, name, side, "exalted", "Complete the three trade introductions, then use cheap writs and forged crate receipts.", function(g)
		g:QuestDone(label, "Fill a Waylaid Crate and deliver its Shipping Label to " .. npc .. ".", hub, {
			"Fill and seal the crate, then use the Shipping Label from your bags to start the quest (2,000 base rep).",
			"Regular crates reward Merchant's Favor. Items you already have or can purchase cheaply are the best early crate fillers.",
		})
		g:QuestDone(hired, "Accept You're Hired! from " .. npc .. " before delivering three more filled crates.", hub, {
			"Check whether the trade hub has the quest after Shipping Label. The three filled deliveries give 3,000 base rep from the quest itself.",
		})
		g:QuestDone(deliveries, "Complete Special Deliveries by fulfilling three different Craftsman's Writs.", hub, {
			"Open the Sealed Journeyman's Writ from You're Hired! and pick cheap orders with customers near each other. Writs completed after the hotfix can count retroactively.",
			"Report back for 4,000 base reputation. The three intro quests total 9,000.",
		})
		g:Reach(8, "Deliver the cheapest remaining writs and use forged crates for any shortfall.", hub, {
			"Writs are one-time orders. Journeyman gives 175, Expert 225 and Artisan 300 base rep. Compare gold per reputation after the quest payout and batch customers in the same city or zone.",
			"Buy recipes only if the gains justify the cost. You can buy finished writ products instead of leveling the profession yourself.",
			"For a repeatable option from Friendly, buy Forged Delivery Receipts for 15 Merchant's Favor. Use each receipt on an empty Waylaid Crate and deliver the Notarized Shipping Container for 50 base rep.",
			"Save Favor for rewards first if you need them. Compare crate and writ costs using the actual prices on your realm.",
			g:Budget(8, 50, "Forged crate hand-ins", { { 262917, 1, "Notarized Shipping Containers" } }),
		})
	end)
end

local skyborne = {
	{2779, "High Order", "Alliance", "Alterac Mountains 11.6,57.8", "Belanaa Windveil", {99191,99192,99193,99194}},
	{2778, "Windshapers", "Horde", "Mulgore 34.2,22.5", "Oura Stormspinner##276171", {99196,99197,99198,99199}},
}
local cloth = { "Wool Cloth##2592", "Silk Cloth##4306", "Mageweave Cloth##4338", "Runecloth##14047" }
for _, sky in ipairs(skyborne) do
	local id, name, side, hub, npc, ids = unpack(sky)
	local npcName = npc:match("^(.-)##") or npc
	register(id, name, side, "exalted", "Do the available Skyborne quests, then use the faction's own cloth donations.", function(g)
		g:Check("Finish the " .. name .. " quests available to your character on Zephras Isle.", nil, {
			"Skyborne should finish the starting story. Other races can use the cloth donations directly, even if the starter quests are unavailable.",
			"Alliance: the cloth quartermaster is inside Dalaran, by the platform for the Zephras boat. Horde: Oura Stormspinner is at Skywatcher Plateau in Mulgore.",
		}, "not " .. g:At(8) .. " and not completedq(" .. ids[4] .. ")")
		g:Check("Reach level 50 before the Runecloth stage.", nil, { "The earliest cloth donations are available while leveling." },
			"level < 50 and not " .. g:At(8))
		for i, quest in ipairs(ids) do
			g:Donation(quest, cloth[i], npc, hub)
		end
		g:Repeat(8, 50, { 14047, 20, "Runecloth" }, "Get Runecloth from level-50+ humanoids or the Auction House.",
			"Eastern Plaguelands 74.4,76.4", "Give 20 Runecloth to " .. npcName .. " for Additional Runecloth.", hub, {
				"50 base reputation per batch. These are separate cloth quests from your other capital cities.",
			})
	end)
end

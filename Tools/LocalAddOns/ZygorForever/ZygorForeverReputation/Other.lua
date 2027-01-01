local _, ns = ...
local register = ns.Register

local pvp = {
	{730, "Stormpike Guard", "Alliance", "Alterac Valley", "Hillsbrad Foothills 43.5,26.2"},
	{729, "Frostwolf Clan", "Horde", "Alterac Valley", "Alterac Mountains 62.7,58.9"},
	{890, "Silverwing Sentinels", "Alliance", "Warsong Gulch", "Ashenvale 61.6,83.8"},
	{889, "Warsong Outriders", "Horde", "Warsong Gulch", "The Barrens 46.7,8.4"},
	{509, "The League of Arathor", "Alliance", "Arathi Basin", "Arathi Highlands 46.0,45.4"},
	{510, "The Defilers", "Horde", "Arathi Basin", "Arathi Highlands 73.4,29.8"},
	{2799, "Theramore Expeditionary Force", "Alliance", "Darkspear Islands", "The Barrens 63.4,58.6"},
	{2798, "Darkspear Raiders", "Horde", "Darkspear Islands", "The Barrens 65.0,34.6"},
}
local objectives = {
	["Alterac Valley"] = {
		"Use the level-58 victory quest and your base's one-time tower, mine and graveyard quests when available.",
		"After the November 25 hotfix, prioritize towers, graveyards, mines and lieutenants. Protect your own objectives and clear the General as a team after objectives are secured.",
		"Storm Crystals and Soldier's Blood support the match. Do not stockpile them expecting the old Classic faction reputation.",
		"Save any marks earmarked for PvP purchases. Spend surplus marks on the eligible faction quest.",
	},
	["Warsong Gulch"] = {
		"Form a group with a flag carrier, escorts and defense. Flag captures earn reputation. Recover your own flag to let your carrier score.",
		"Take any available first-battle or victory quest, and hand in surplus Warsong Gulch marks to your own side's officer.",
	},
	["Arathi Basin"] = {
		"Capture and hold three bases as the reliable path to team resource ticks. Defend at least one base with an early call for reinforcements.",
		"Use the one-time base, victory and first mark hand-ins when your bracket offers them. The 3-mark repeatable can still pay up to Exalted. Reserve marks for your next purchase or spend them before the bag cap.",
	},
	["Darkspear Islands"] = {
		"Queue from level 30. Hold multiple bases and bring the center flag to a controlled base. Pick up The Battle for Darkspear Islands when your bracket offers it.",
		"Turn in 3 Darkspear Islands Marks to the appropriate officer. Take the higher-value first hand-in when it is offered. The 100-base-rep repeatable is useful all the way to Exalted.",
		"Check the calendar for Call to Arms. If you also need Honor gear, reserve the marks for your next purchase. The reputation vendor is at the waypoint.",
	},
}
local markTurnins = {
	["Alterac Valley"] = { 20560, 3, "Alterac Valley Marks of Honor" },
	["Warsong Gulch"] = { 20558, 3, "Warsong Gulch Marks of Honor" },
	["Arathi Basin"] = { 20559, 3, "Arathi Basin Marks of Honor" },
	["Darkspear Islands"] = { 274895, 3, "Darkspear Islands Marks of Honor" },
}
for _, bg in ipairs(pvp) do
	local id, name, side, battleground, hub = unpack(bg)
	register(id, name, side, "exalted", "Battleground objectives, victory quests and Mark of Honor exchanges.", function(g)
		local notes = { unpack(objectives[battleground]) }
		local marks = markTurnins[battleground]
		if marks then notes[#notes + 1] = g:Budget(8, 100, "Mark hand-ins", { marks }) end
		g:Reach(8, "Queue for " .. battleground .. " and hand in spare marks in batches before reaching the 30-mark cap.",
			nil, notes)
		g:Check("Visit the reputation vendor for " .. name .. " if you want the rewards.", hub, {
			"Check the Legacy achievements and pick up the Exalted tabard quest if the faction offers one.",
		}, g:At(8))
	end)
end

local function notes(id, name, side, title, first, location, tips)
	register(id, name, side, "limited", title, function(g)
		g:Check(first, location, tips, "not " .. g:At(8))
	end)
end

notes(70, "Syndicate", nil, "The Forever client caps this reputation at Neutral.",
	"Leave Syndicate alone if you are working on Ravenholdt.", nil, {
		"Fighting Ravenholdt can raise Syndicate at Ravenholdt's expense. The client data has a zero-point maximum for Syndicate. There is no Exalted route.",
	})
notes(471, "Wildhammer Clan", "Alliance", "Race-dependent access and a low client cap.",
	"Check your reputation after the Wetlands or Aerie Peak quests.", "The Hinterlands 14.5,48.2", {
		"Dwarf players report unlocking it from quests. Other Alliance races report no gains, and the 71619 faction record does not list an Exalted cap.",
		"Some old guides suggest bulk Troll Tribal Necklace hand-ins. Check the first hand-in on your own character before collecting more.",
	})
notes(609, "Cenarion Circle", nil, "Silithus and Druid quests. The old repeatable text hand-in is disabled.",
	"Complete eligible Cenarion quests in Silithus and Moonglade.", "Silithus 51.9,38.2", {
		"At Cenarion Hold, start with the available field quests, including Deadly Desert Venom and Securing the Supply Lines. Follow any open Cenarion Hold chains before considering a long kill farm.",
		"Druids should finish available class quests and check their higher starting progress before deciding whether to farm.",
		"If you plan to farm Twilight cultists too, do their kill objectives before handing in optional one-time quests. Live reports describe only 1 rep per kill. Verify any late kill cutoff on your own bar before saving quests for it.",
		"For an early recipe, use your quest reputation first. The repeatable Encrypted Twilight Text turn-in is disabled. Collect texts for the one-time quest only if it is offered.",
		"Friendly and Honored have Forever crafting recipes. No repeatable route to Exalted is presently established.",
	})
register(2827, "Powderfuse", nil, "limited", "Do the Riverglades port quests. Further repeatable gains are unverified.", function(g)
	local horde = UnitFactionGroup("player") == "Horde"
	local crate = horde and 94895 or 94841
	local crateAt = horde and "Desolace 23.44,72.64" or "Desolace 64.53,10.34"
	g:QuestDone(crate, "Bring the Lost Shipping Crate to Friz Frazzlespark.", "Riverglades 77.10,52.91", {
		"Check the bank if you stored the crate during leveling. The optional breadcrumb starts at " .. crateAt .. ".",
	}, ("haveq(%d)"):format(crate))
	g:Check("Do the quests at Powderfuse Port and the connected Riverglades deliveries.", "Riverglades 77.0,52.8", {
		"Start with Friz Frazzlespark and other port quest givers. I Know a Guy and the later pirate and shipping follow-ups are in the Riverglades leveling guides.",
		"If you are still in Desolace, look for the optional Lost Shipping Crate breadcrumb at " .. crateAt .. ".",
		"The port quests are the documented source. A reliable repeatable or Steamwheedle spillover route to Exalted remains unverified.",
	}, "not " .. g:At(8))
end)
notes(2782, "Bolder'ok Clan", "Horde", "Riverglades story reputation. No verified repeatable to Exalted.",
	"Follow the Horde Riverglades route and the Bloodmaster's Ring chain.", nil, {
		"Use the existing Riverglades (40–41) and Riverglades (44–45) guides. The client places the faction on Horde. No further repeatable reputation farm is documented.",
	})
notes(2826, "Brotherhood of the Horse", "Alliance", "Riverglades story reputation. No verified repeatable to Exalted.",
	"Follow the Alliance Riverglades route through Sunnyglade and the neighboring farm quests.", nil, {
		"Use the existing Riverglades (38–40) and Riverglades & Tanaris (44–46) guides. The client places the faction on Alliance. No further repeatable reputation farm is documented.",
	})
register(2740, "Kirin Tor", "Alliance", "limited", "Follow the Dalaran quests and mote exchange. No verified route to Exalted.", function(g)
	g:Check("For the Dalaran dungeon chain, start An Alarming Request with Emissary Jacques.", "Hillsbrad Foothills 48.3,60.0", {
		"Head to the Image of Archmage Modera at the sewer gate in Silverpine (68.6,45.2). Take Heart of Disruption and Starving Arcane before the run, then follow Friend of the Kirin Tor to Celindra.",
		"Use City of Dalaran Key and City of Dalaran Quests if you need dungeon access now. Otherwise you can leave the dungeon and higher-rank quests until after the capped turn-ins.",
	}, "not completedq(92459) and not " .. g:At(6))
	local belowHonored = "not " .. g:At(6)
	g:QuestDone(96800, "Turn in Past Due for Magus Olvek before Honored.", "Alterac Mountains 9.8,62.2", {
		"Requires level 30 and sends you to Scarlet Monastery. The 100 reputation stops at Honored.",
	}, belowHonored .. " and level >= 30")
	g:QuestDone(96609, "Turn in A Taste of Home for Arille Azuregaze before Honored.", nil, {
		"The level-44 quest starts in Dalaran and sends you after blood elves in Azshara. The 100 reputation stops at Honored.",
	}, belowHonored .. " and level >= 44")
	g:QuestDone(96812, "Complete The Orphan chain through Thicker Than Water before Honored.", "Alterac Mountains 21.6,73.2", {
		"Start with Orphan Matron Aria at level 45. Follow the chain through Nethergarde Keep and the Serpent's Coil, then return to Aria. Each quest in the chain gives 100 rep while below Honored.",
	}, belowHonored .. " and level >= 45")
	g:QuestDone(96603, "Take Unstable Magic from Archmage Celindra and return with 10 motes.", "Alterac Mountains 14.2,60.0", {
		"Requires level 48. Pick it up before high-level runs, use the Arcane Censer and reapply after death. Finish the earlier capped quests before repeating the mote exchange.",
	}, belowHonored .. " and level >= 48")
	g:Repeat(6, 150, { 274964, 5, "Motes of Unstable Magic" }, "Collect Motes of Unstable Magic while the Arcane Censer buff is active.",
		nil, "Give 5 motes to Archmage Celindra for More Unstable Magic.", "Alterac Mountains 14.2,60.0", {
			"150 base reputation per 5 until Honored. Budget for that cutoff, since the exchange does not pay from Honored. Friendly unlocks Azure profession recipes.",
		}, "completedq(96603)")
	g:Check("After Honored, turn in any remaining Kirin Tor quests that still grant reputation.", "Alterac Mountains 14.2,60.0", {
		"Use the Dalaran dungeon chain if unfinished. The Coldbringer's Eye, Ancient Gurubashi Secrets, Vengeance of the Highborne, The Witch Doctor's Head, The Dragon's Journal and Blackmaw Magic can also still pay.",
		"Take any quest you need to open a dungeon or follow-up when you need it. Keep the optional ones for this phase if your goal is maximum reputation.",
	}, g:At(6) .. " and not " .. g:At(8))
end)
register(2787, "Earthen Ring", "Horde", "limited", "The 71619 faction record caps Horde at 12,500 total reputation.", function(g)
	g:QuestDone(96204, "Turn in The Windshaper's Wrath before Honored if you are an Undead Paladin.", nil, {
		"Start with Diplomatic Incident from Danitha Morr in Tirisfal Glades at level 18. The Windshaper's Wrath is the capped Earthen Ring reward from this class chain.",
	}, "Undead and Paladin and level >= 18 and not " .. g:At(6))
	g:Check("Pick up the local and dungeon quests you plan to do. Save the optional rewards for later.", "Mulgore 34.6,22.8", {
		"For the dungeon, the Trouble in the Deeps breadcrumb comes from Tsunaman at Sun Rock Retreat (Stonetalon Mountains 47.4,64.3). Follow the Horde Blackfathom Deeps Quests guide for Je'neu Sancrea's quests in Ashenvale.",
		"If your goal is the highest available standing, save optional quest turn-ins that still pay at Honored. Do any quests you need for access or an early reward now.",
	}, "not completedq(98477) and not " .. g:At(6))
	g:QuestDone(98477, "Take Unstable Magic from Nuara Tremorhoof and return with 10 motes.", "Mulgore 34.6,22.8", {
		"Requires level 48. Use the Elemental Attractor before eligible dungeon kills and reapply after death.",
	}, "level >= 48 and not " .. g:At(6))
	g:Repeat(6, 150, { 274964, 5, "Motes of Unstable Magic" }, "Collect Motes of Unstable Magic while the Elemental Attractor buff is active.",
		nil, "Give 5 motes to Nuara Tremorhoof for More Unstable Magic.", "Mulgore 34.6,22.8", {
			"150 base reputation per 5 until Honored. Friendly unlocks Cloudy armor recipes. Stop acquiring motes as that cutoff approaches.",
		}, "completedq(98477)")
	g:Check("After the mote cap, use any remaining Earthen Ring quests that still grant reputation.", "Mulgore 34.6,22.8", {
		"The Skywatcher Plateau dungeon quests, such as Ancient Gurubashi Idol or Zum'rah's Head, can still pay at Honored. The Windshaper's Wrath is an exception and belongs before Honored.",
		"The client maximum is 12,500 total reputation, or 3,500 into Honored. Finish any available quest rewards you want within that limit.",
	}, g:At(6) .. " and not " .. g:At(6, 3500))
end)
notes(749, "Hydraxian Waterlords", nil, "Classic raid route is gated by Molten Core's Forever availability.",
	"Test the available elemental or dungeon kill reputation before planning a longer farm.", "Silithus 24.9,36.3", {
		"Check Dust Stormers or Desert Rumblers in the Crystal Vale. The reported ordinary-elemental cutoff is 5,999/6,000 Friendly. Lord Incendius and Pyroguard Emberseer are candidates to test after outdoor kills stop.",
		"Duke Hydraxis and the Molten Core progression are reported gated on Forever. If the one-time quests become available, keep any that grant rep beyond your current kill cap for later.",
	})
notes(910, "Brood of Nozdormu", nil, "No verified route to Exalted on the current Forever raid schedule.",
	"Wait for a live Ahn'Qiraj reputation source.", nil, {
		"The old guide uses Temple of Ahn'Qiraj kills, insignias and artifacts. There is no announced live equivalent to farm for this faction on the December raid schedule.",
	})
notes(270, "Zandalar Tribe", nil, "No verified route to Exalted on the current Forever raid schedule.",
	"Wait for a live Zul'Gurub reputation source.", nil, {
		"The old guide uses Zul'Gurub boss kills, coins and bijous. Do not buy items on the assumption the Classic exchanges are active.",
	})

local unknown = {
	{629, "Shatterspear Trolls", "The faction exists in the client. A repeatable reputation source on Forever is unverified."},
	{789, "Moro'gai", "The faction exists in the client. A player-accessible reputation source on Forever is unverified."},
	{2641, "Emerald Wardens", "The faction exists in the client. The Season of Discovery incursions do not establish a live Forever route."},
	{2719, "Cenarion Scouts", "The faction exists in the client. A player-accessible reputation source on Forever is unverified."},
}
for _, entry in ipairs(unknown) do
	local id, name, advice = unpack(entry)
	notes(id, name, nil, "Client faction entry without a verified live farm.", "Skip this faction for the Exalted checklist.", nil, {advice})
end

register(2800, "PvP Rank Points", nil, "system", "PvP rank progression uses Rank Points with separate rules from reputation.", function(g)
	g:Check("Work on the battleground reputation for your side instead.", nil, {
		"PvP Rank Points track the PvP rank. In Zygor, choose one of your battleground factions in Exalted Routes.",
	})
end)
register(2802, "Legacy Track", nil, "system", "The Legacy Track entry is a one-point system tracker.", function(g)
	g:Check("Use the Legacy panel for Legacy progress.", nil, {
		"Put spare Legacy points into Diplomat for up to 10% more reputation before large hand-ins. Read your live gain before buying materials in bulk.",
	})
end)

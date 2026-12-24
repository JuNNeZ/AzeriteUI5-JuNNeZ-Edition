local _, addon = ...
local viewer = ZygorGuidesViewer
if not viewer or not viewer.RegisterGuide then return end
local gearGuides = {}
addon.gearGuides = gearGuides

local faction = UnitFactionGroup("player")
local collectibles = "Pets & Mounts\\Forever Secrets\\"
local farms = "Dungeon Guides\\Forever Farming\\"

function viewer.ForeverCollectionsInInstance(instanceID)
	local _, instanceType, _, _, _, _, _, currentID = GetInstanceInfo()
	return (instanceType == "party" or instanceType == "raid") and currentID == instanceID
end

local function Register(path, description, body)
	viewer:RegisterGuide(path, { description = description, cataready = true, mopready = true }, body)
end

Register(collectibles .. "Toys\\Alcaz Operative Insignia", "Unlock the Defias disguise for either faction.", [=[
step
use Alcaz Operative Insignia##279471
'|complete hastoy(279471)
|only if itemcount(279471) > 0 and not hastoy(279471)
step
Enter Alcaz Prison with a group |goto Dustwallow Marsh/0 75.43,13.92 |confirm
|tip Tell the group to leave The Questioner alive before the first pull. The key must be looted after taking Mason's quest.
|only if itemcount(279450) < 6 and not completedq(96335) and not haveq(96335) and not hastoy(279471) and not ZygorGuidesViewer.ForeverCollectionsInInstance(2994)
step
talk Mason Connery##264770
|tip Find his cell near the final boss. Take the quest before going back for The Questioner.
|tip Open Dungeon Crawler's map with /dm, or use /dj alcaz for the Forever Dungeon Journal.
accept The Man in the Iron Chains##96335
|only if itemcount(279450) < 6 and not completedq(96335) and not haveq(96335) and not hastoy(279471)
step
kill The Questioner##256236 |n
collect Ornate Shackle Key##274029 |q 96335/1
|only if itemcount(279450) < 6 and haveq(96335) and not hastoy(279471)
step
Free Mason at his cell and turn in the quest. If you have already freed him, check the dungeon entrance for the hand-in.
turnin The Man in the Iron Chains##96335
|only if itemcount(279450) < 6 and haveq(96335) and not hastoy(279471)
step
Talk to Mason again after turning in the key.
accept More Valuable Than Gold##96337
|only if itemcount(279450) < 6 and completedq(96335) and not completedq(96337) and not haveq(96337) and not hastoy(279471)
step
click Loose Floorboard##653847 |q 96337/1 |goto Westfall/0 43.39,67.86
|tip Upstairs in the Moonbrook inn.
click Connery's Trunk##611086
turnin More Valuable Than Gold##96337
|tip Keep the Document Box for State Secrets.
|only if itemcount(279450) < 6 and haveq(96337) and not hastoy(279471)
step
Take the Document Box to Rix Xizzix near the Booty Bay auction house. |goto Stranglethorn Vale/0 28.50,75.80
accept State Secrets##96379 |only if not haveq(96379)
turnin State Secrets##96379
|tip You can use Booty Bay on either faction. If you already accepted the Stormwind or Orgrimmar version, finish it with that quest giver.
|only if itemcount(279450) < 6 and (itemcount(274041) > 0 or haveq(96379)) and not haveq(96376) and not haveq(96377) and not completedq(96379) and not hastoy(279471)
step
Finish your active version of State Secrets with its quest giver. |only if haveq(96376) or haveq(96377)
turnin State Secrets##96377 |goto Stormwind City/0 78.40,71.00 |only if haveq(96377)
turnin State Secrets##96376 |goto Orgrimmar/0 31.75,37.82 |only if haveq(96376)
|only if itemcount(279450) < 6 and (haveq(96376) or haveq(96377)) and not hastoy(279471)
step
collect 6 Fractured Insignia##279450
|tip State Secrets gives one per character. Trade with players or check the Auction House for the rest. If you already have six, you can skip the quest chain.
|only if not hastoy(279471) and itemcount(279471) == 0
step
use Fractured Insignia##279450 |only if itemcount(279471) == 0
|tip Combine six fragments, then learn the toy.
use Alcaz Operative Insignia##279471 |only if itemcount(279471) > 0
'|complete hastoy(279471)
|only if not hastoy(279471)
]=])

Register(collectibles .. "Toys\\Traveler's Symbols", "Find the hidden ledge and complete Ever After in Blackrock Depths.", [=[
step
Head to Blackrock Mountain. Follow the chain downstairs to the Blackrock Depths portal. |goto Searing Gorge/0 37.25,94.39 |confirm
|only if not hastoy(221315) and not completedq(82062) and not ZygorGuidesViewer.ForeverCollectionsInInstance(230)
step
Look for Wanted Notice on Anvilrage Patrols inside Blackrock Depths. |confirm
|tip Keep the note in your bags if it drops. Players report that bringing it can help the NPC appear, but the requirement is unconfirmed.
|only if itemcount(221314) == 0 and not completedq(82062) and not hastoy(221315)
step
From the Ring of Law, find the bridge to the east that runs north across the lava. Clear the bridge packs. |confirm
|tip Look down from the bridge to spot the friendly dwarf near the base of a pillar.
|tip Use /dm to check the Ring of Law on Dungeon Crawler's map. The ledge itself is described in the next step.
|only if not hastoy(221315) and not completedq(82062)
step
Climb onto the left rail by the small brazier. Jump onto the shelf against the rock and follow it into the corner. |confirm
|tip Keep the rock on your left as you move into the opening. Drop to the ledge where the dwarf is standing.
|only if not hastoy(221315) and not completedq(82062)
step
talk Rugged Traveler##222530
|tip Wait for the dialogue and take the quest when it appears.
accept Ever After##82062 |only if not haveq(82062)
turnin Ever After##82062
|only if not hastoy(221315) and not completedq(82062)
step
use Traveler's Symbols##221315
'|complete hastoy(221315)
|only if not hastoy(221315) and itemcount(221315) > 0
]=])

local chicken = { [=[
step
Check your bank for OOX Distress Beacons before setting out. |confirm
|tip Bring any beacons you already found. A beacon starts its quest when you use it.
|only if not completedq(3721) and not haveq(3721)
]=] }
for _, route in ipairs({
	{ "22/FE", "Feralas", 8705, 2766, 2767, 7807, "53.35,55.70", "25.20,62.80",
		"Farm mobs around the Ruins of Ravenwind, or keep questing in Feralas." },
	{ "17/TN", "Tanaris", 8623, 351, 648, 7784, "60.23,64.72", "73.80,46.60",
		"Farm mobs in Lost Rigger Cove. The beacon can also drop in Zul'Farrak." },
	{ "09/HL", "The Hinterlands", 8704, 485, 836, 7806, "49.35,37.66", "49.35,37.66",
		"Farm mobs around Skulk Rock, or look for the beacon while questing in the zone." },
}) do
	local code, zone, beacon, find, rescue, npc, robotAt, farmAt, tip = unpack(route)
	local missing = ("not completedq(%d) and not haveq(%d) and not completedq(%d)"):format(rescue, rescue, 3721)
	chicken[#chicken + 1] = ([=[
step
collect OOX-%s Distress Beacon##%d |goto %s/0 %s
|tip %s
|only if %s and not completedq(%d) and not haveq(%d)
step
use OOX-%s Distress Beacon##%d
accept Find OOX-%s!##%d
|only if %s and not completedq(%d) and not haveq(%d)
step
talk Homing Robot OOX-%s##%d |goto %s/0 %s
turnin Find OOX-%s!##%d
|only if %s and haveq(%d) and not completedq(%d)
step
talk Homing Robot OOX-%s##%d |goto %s/0 %s
accept Rescue OOX-%s!##%d
|tip Wait for the robot to return if another player is escorting it. Enter with enough health and mana for ambushes.
|only if %s and completedq(%d)
step
Follow the robot and protect it until it reaches safety. |q %d/1
|only if haveq(%d) and not completedq(%d)
]=]):format(code, beacon, zone, farmAt, tip, missing, find, find,
		code, beacon, code, find, missing, find, find,
		code, npc, zone, robotAt, code, find, missing, find, find,
		code, npc, zone, robotAt, code, rescue, missing, find,
		rescue, rescue, rescue)
end
chicken[#chicken + 1] = [=[
step
talk Oglethorpe Obnoticus##7406 |goto Stranglethorn Vale/0 28.40,76.30
turnin Rescue OOX-22/FE!##2767 |only if haveq(2767)
turnin Rescue OOX-17/TN!##648 |only if haveq(648)
turnin Rescue OOX-09/HL!##836 |only if haveq(836)
|only if haveq(2767) or haveq(648) or haveq(836)
step
talk Oglethorpe Obnoticus##7406 |goto Stranglethorn Vale/0 28.40,76.30
accept An OOX of Your Own##3721 |only if not haveq(3721)
turnin An OOX of Your Own##3721
|only if not completedq(3721) and completedallq(2767,648,836)
step
use Mechanical Chicken##10398
|only if itemcount(10398) > 0
]=]
Register(collectibles .. "Pets\\Mechanical Chicken", "Collect the three OOX beacons, complete their escorts and turn them in together.", table.concat(chicken))

if faction == "Alliance" then
	Register(collectibles .. "Pets\\Baby Crocolisk", "Patrol the Stormwind canals for Sewer Beast.", [=[
step
Search the Stormwind canals for Sewer Beast. |goto Stormwind City/0 61.00,51.00
|tip A roaming level 50 rare. Search the canals beyond the waypoint and bring help if needed.
kill Sewer Beast##3581 |n
collect Baby Crocolisk##282047
step
use Baby Crocolisk##282047
]=])
	Register(collectibles .. "Toys\\Everlasting Silvermoon Shimmerwine", "Help Arille Azuregaze recover wine from Azshara.", [=[
step
Find Arille Azuregaze in the City of Dalaran. |goto Alterac Mountains/0 18.40,65.80
accept A Taste of Home##96609
|only if not haveq(96609) and not completedq(96609) and not hastoy(276896)
step
Loot bottles from Blood Elf Reclaimers and Surveyors in northern Azshara. |q 96609/1 |goto Azshara/0 57.80,30.20
|only if haveq(96609) and not hastoy(276896)
step
turnin A Taste of Home##96609 |goto Alterac Mountains/0 18.40,65.80
|only if haveq(96609) and not hastoy(276896)
step
use Everlasting Silvermoon Shimmerwine##276896
'|complete hastoy(276896)
|only if itemcount(276896) > 0 and not hastoy(276896)
]=])
end

Register(collectibles .. "Mounts\\Spectral Bear and Cub", "Track the 25- and 55-point Legacy rewards in Forever.", [=[
step
Open the Legacy panel and review uncompleted challenges. |confirm
|tip Look at Adventure and Dungeon challenges you can finish on your current character first. Tradeskill and class challenges can fill gaps.
|tip Use total points earned on the Legacy Progress Track. Available points to spend can be lower.
step
At 25 earned Legacy Points, visit Innkeeper Wiley in Ratchet for the Spectral Bear Cub. |goto The Barrens/0 62.00,39.40 |confirm
step
Continue with unfinished Legacy Challenges until you have earned 55 points in total. |confirm
|tip Compare open dungeon objectives before grouping, and use the profession or class challenges you can complete efficiently.
step
At 55 earned Legacy Points, return to Innkeeper Wiley for Reins of the Spectral Bear. |goto The Barrens/0 62.00,39.40 |confirm
|tip You need level 60 and Journeyman Riding to learn the mount.
]=])

local brd = "Take the chain down inside Blackrock Mountain to Blackrock Depths. |goto Searing Gorge/0 37.25,94.39"
local spire = "Follow the upper chain and balcony to the Blackrock Spire portal. |goto Searing Gorge/0 39.72,95.58"
local scholo = "Enter Scholomance beneath the Caer Darrow keep. |goto Western Plaguelands/0 69.30,73.30"
local stratLive = "Enter Stratholme through the main gate for the Live side. |goto Eastern Plaguelands/0 27.10,11.60"
local stratUndead = "Use the Elders' Square service gate for Stratholme Undead. |goto Eastern Plaguelands/0 41.43,17.71"
local blackmaw = "Enter the cave in Azshara and follow it to Blackmaw Hold. |goto Azshara/0 38.88,33.75"
local barrow = "Meet your raid at the Barrow Deeps entrance in Winterspring. |goto Winterspring/0 52.80,40.40"
local upperSpire = "Follow the upper chain and balcony to the Upper Blackrock Spire portal. |goto Searing Gorge/0 39.72,95.58"
local mara = "Enter the Maraudon caves at the Valley of Spears. |goto Desolace/0 29.11,62.56"
local direNorth = "Enter Dire Maul North. |goto Feralas/0 62.49,24.89"
local direWest = "Enter Dire Maul West from the Broken Commons. |goto Feralas/0 60.30,31.80"
local instanceMaps = {
	[brd] = { 230, "brd" },
	[spire] = { 229, "lbrs", "Lower Blackrock Spire" },
	[upperSpire] = { 229, "ubrs", "Upper Blackrock Spire" },
	[scholo] = { 289, "scholo" },
	[stratLive] = { 329, "stratlive", "Stratholme: Living" },
	[stratUndead] = { 329, "stratud", "Stratholme: Undead" },
	[blackmaw] = { 2974, "blackmaw" },
	[barrow] = { 3052 },
	[mara] = { 349, "mara" },
	[direNorth] = { 429, "dmnorth", "Dire Maul: North" },
	[direWest] = { 429, "dmwest", "Dire Maul: West" },
}

local function InstanceEntrance(waypoint)
	local destination = instanceMaps[waypoint]
	local step = "step\n" .. waypoint .. " |confirm\n"
	if destination then
		step = step .. ("|only if not ZygorGuidesViewer.ForeverCollectionsInInstance(%d)\n"):format(destination[1])
	end
	return step
end

local function InstanceHelp(waypoint)
	local destination = instanceMaps[waypoint]
	if not destination then return "" end
	local tip = "|tip Inside, use /dm to open Dungeon Crawler's map and check the boss pins."
	if destination[2] then
		tip = tip .. " For loot and encounter details, use /dj " .. destination[2] .. " with Forever Dungeon Journal."
	end
	if destination[3] then
		tip = tip .. " Check that you are in " .. destination[3] .. "; the outer instance ID is shared with another wing."
	end
	return tip .. "\n"
end

-- Each drop gets its own goal so obtaining one target never ends a different farm.
local function Farm(section, title, waypoint, target, loot, tip, arrived)
	local path = farms .. section .. "\\" .. title
	local body = InstanceEntrance(waypoint) .. ("step\n%s\ncollect %s\n|tip %s\n"):format(target, loot, tip)
	body = body .. InstanceHelp(waypoint)
	if arrived then body = body .. arrived .. "\n" end
	Register(path, title .. " acquisition route for WoW Forever.", body)
	if section == "Gear" or section == "Raid Loot" then
		local itemID = tonumber(loot:match("##(%d+)$"))
		if itemID then gearGuides[itemID] = path end
	end
end

Farm("Enchanting", "Crusader", "Head to the watchtower on the road to Hearthglen. |goto Western Plaguelands/0 54.90,23.30",
	"kill Scarlet Spellbinder##4494 |n", "Formula: Enchant Weapon - Crusader##16252",
	"Clear the tower and respawns. If camped, check the two Spellbinder spawns farther south on the same road. Requires Enchanting 300 to learn.",
	"|mapmarker Western Plaguelands/0 55.40,34.30\n|mapmarker Western Plaguelands/0 54.30,35.50")
Farm("Enchanting", "Fiery Weapon", brd, "kill Pyromancer Loregrain##9024 |n", "Formula: Enchant Weapon - Fiery Weapon##11207",
	"Target Loregrain on the Shadowforge City side. Leave and reset with the group after a failed roll. Requires Enchanting 265 to learn.")
Farm("Enchanting", "Lifestealing", scholo, "kill Spectral Researcher##10499 |n", "Formula: Enchant Weapon - Lifestealing##16254",
	"Clear the Spectral Researchers in the study rooms. Check the mob name before focusing a pack. Requires Enchanting 300 to learn.")
Farm("Enchanting", "Superior Defense Cloak", direNorth,
	"Kill Gordok Mage-Lords.",
	"Formula: Enchant Cloak - Superior Defense##16224",
	"Clear ogre packs with Mage-Lords. This is a targeted trash farm, so plan it before committing to a Tribute run. Requires Enchanting 285.")
Farm("Enchanting", "Advanced Skinning", "Head to the naga along the Shattered Strand. |goto Azshara/0 45.95,53.46",
	"kill Spitelash Myrmidon##6196 |n", "Formula: Enchant Gloves - Advanced Skinning##249516",
	"Check the shoreline for Myrmidons. The formula binds on pickup and requires Enchanting 250.")

Farm("Alchemy", "Flask of the Titans", upperSpire, "Kill General Drakkisath in Upper Blackrock Spire.", "Recipe: Flask of the Titans##13519",
	"Run the upper route to the final boss. The recipe requires Alchemy 300.")
Farm("Alchemy", "Flask of Supreme Power", scholo, "Kill Ras Frostwhisper in the laboratory.", "Recipe: Flask of Supreme Power##13521",
	"Route the group through Ras's room before finishing Scholomance. The recipe requires Alchemy 300.")
Farm("Alchemy", "Flask of Distilled Wisdom", stratLive, "Kill Balnazzar at the end of the Scarlet Bastion.", "Recipe: Flask of Distilled Wisdom##13520",
	"Clear the Live side through Grand Crusader Dathrohan and loot Balnazzar. Combine this run with Truefaith Vestments or Righteous Orbs. Requires Alchemy 300.")
Farm("Alchemy", "Flask of Chromatic Resistance", upperSpire, "Loot Gyth during the Upper Blackrock Spire arena encounter.", "Recipe: Flask of Chromatic Resistance##13522",
	"Gyth is Rend's drake. Check both corpses if combining this farm with Felstriker or Dal'Rend's Sacred Charge. Requires Alchemy 300.")
Farm("Alchemy", "Greater Fire Protection Potion", spire, "Kill Firebrand Invokers in Lower Blackrock Spire.",
	"Recipe: Greater Fire Protection Potion##13494",
	"Focus Firebrand packs in the lower wing. Combine the trip with the Ironfeather Leggings and Robe of the Archmage farms. Requires Alchemy 290.")
Farm("Alchemy", "Greater Nature Protection Potion", "Head to the Weeping Cave. |goto Western Plaguelands/0 65.50,39.50",
	"kill Rotting Behemoth##1812 |n", "Recipe: Greater Nature Protection Potion##13496",
	"Clear the elementals in and around the cave, then revisit the outer spawns. Requires Alchemy 290.")
Farm("Alchemy", "Greater Frost Protection Potion", "Head to Frostwhisper Gorge. |goto Winterspring/0 62.19,68.75",
	"kill Frostmaul Giant##7428 |n", "Recipe: Greater Frost Protection Potion##13495",
	"Check the rim and bottom of the gorge for elite giants. Bring a partner if pulls are slow or unsafe. The recipe requires Alchemy 290.")
Farm("Alchemy", "Greater Shadow Protection Potion", "Search the Dark Adept camps in the western part of Eastern Plaguelands. |goto Eastern Plaguelands/0 34.30,42.50",
	"kill Dark Adept##8546 |n", "Recipe: Greater Shadow Protection Potion##13499",
	"Loop around the edge of the camp and focus Dark Adepts. The recipe requires Alchemy 290.",
	"|mapmarker Eastern Plaguelands/0 33.60,40.20\n|mapmarker Eastern Plaguelands/0 34.80,45.60")
Farm("Alchemy", "Major Mana Potion", scholo, "Kill Darkmaster Gandling.", "Recipe: Major Mana Potion##13501",
	"Finish the side rooms to reach the final encounter. The recipe binds on pickup and requires Alchemy 295. Also check Magnus Frostwake in Caer Darrow if you have the Spectral Essence.")

Farm("Tailoring", "Robe of the Archmage", spire, "Kill Firebrand Pyromancers in Lower Blackrock Spire.", "Pattern: Robe of the Archmage##14513",
	"Check the Firebrand packs near the descent toward the spiders. The pattern requires Tailoring 300; the crafted robe binds to the maker.")
Farm("Tailoring", "Robe of the Void", scholo, "Kill Darkmaster Gandling.", "Pattern: Robe of the Void##14514",
	"Clear Gandling's side rooms. The same boss is also a target for Major Mana Potion. The crafted robe binds to the maker.")
Farm("Tailoring", "Truefaith Vestments", stratLive, "Kill Balnazzar at the end of the Scarlet Bastion.", "Pattern: Truefaith Vestments##14512",
	"Finish the Live-side route past the Archivist to Grand Crusader Dathrohan, who transforms into Balnazzar. The crafted robe binds to the maker.")
Farm("Tailoring", "Big Bag of Enchantment", direWest,
	"Kill Magister Kalendris.", "Pattern: Big Bag of Enchantment##22309",
	"Find Kalendris beyond the Capital Gardens. The 32-slot enchanting bag requires Tailoring 255 to craft.")
Farm("Leatherworking", "Ironfeather Leggings", spire, "Kill Firebrand Invokers in Lower Blackrock Spire.", "Pattern: Ironfeather Leggings##252895",
	"Combine with the Greater Fire Protection Potion recipe farm on the same Invokers. Requires Leatherworking 300.")
Farm("Blacksmithing", "Arcanite Reaper", spire, "Look for the rare Bannok Grimaxe in Lower Blackrock Spire.",
	"Plans: Arcanite Reaper##12838",
	"Check the orc packs before Overlord Wyrmthalak. If Bannok is absent, finish any other targets for the run before resetting.")

Farm("Gear", "Hand of Justice", brd, "kill Emperor Dagran Thaurissan##9019 |n", "Hand of Justice##11815",
	"Run to the Imperial Seat. A party member with the Shadowforge Key can shorten the route. Ironfoe shares the same boss.")
Farm("Gear", "Ironfoe", brd, "kill Emperor Dagran Thaurissan##9019 |n", "Ironfoe##11684",
	"Target the Emperor in the Imperial Seat. Tell the group which loot you are after before committing to the run.")
Farm("Gear", "Savage Gladiator Chain", brd, "Complete the Ring of Law and loot Gorosh the Dervish if he spawns.",
	"Savage Gladiator Chain##11726",
	"Gorosh is one of the possible arena bosses. If a different boss appears, finish the encounter and set up another run.")
Farm("Gear", "Felstriker", upperSpire, "Kill Warchief Rend Blackhand in the Upper Blackrock Spire arena.", "Felstriker##12590",
	"Complete the arena waves and loot Rend. Lower Blackrock Spire does not reach this encounter.")
Farm("Gear", "Dal'Rend's Sacred Charge", upperSpire, "Kill Warchief Rend Blackhand in the Upper Blackrock Spire arena.", "Dal'Rend's Sacred Charge##12940",
	"Loot Rend for the main-hand sword. This is the same encounter as Felstriker and the Gyth flask recipe.")
Farm("Gear", "Blackblade of Shahram", upperSpire, "Kill General Drakkisath in Upper Blackrock Spire.", "Blackblade of Shahram##12592",
	"Continue beyond the arena to the final boss. Check for the Flask of the Titans recipe on the same runs.")
Farm("Gear", "Blade of Eternal Darkness", mara,
	"kill Princess Theradras##12201 |n", "Blade of Eternal Darkness##17780",
	"A party member with the Scepter of Celebras can open the inner Maraudon portal. Continue to Princess Theradras at the end of the inner wing.")
Farm("Gear", "Runeblade of Baron Rivendare", stratUndead, "kill Baron Rivendare##10440 |n", "Runeblade of Baron Rivendare##13505",
	"Clear the ziggurats and the Slaughter Square route to the Baron. Check for Deathcharger's Reins on the same runs.")
Farm("Gear", "Bloodfur Bulwark", blackmaw, "kill Withermaw##247195 |n", "Bloodfur Bulwark##280063",
	"Follow the cave to the portal near Azshara 35,23. Withermaw is early in the run. Kill its adds if they overwhelm the tank.")
Farm("Gear", "Flamebreak Talisman", blackmaw, "kill Unbound Spirit##247231 |n", "Flamebreak Talisman##280071",
	"Find Elder Bramblesnap in the side area. Protect him as he exposes the three Profane Totems to free the boss.")
Farm("Gear", "Bloody Claws of Attack", blackmaw, "kill Elder Shaman Bloodmane##247209 |n", "Bloody Claws of Attack##280068",
	"Continue beyond Unbound Spirit into the Depths of the Elders. Be ready for Bloodmane's Feral Spirits.")
Farm("Gear", "Fist of Revelation", blackmaw, "kill Gortek the Apprentice##269111 |n", "Fist of Revelation##280077",
	"Check the ramp area before Blackmaw Behemoth for the rare. Interrupt his casts, and combine the search with other Blackmaw targets.")
Farm("Gear", "Staff of Sorrow", blackmaw, "kill Mopes##247412 |n", "Staff of Sorrow##280082",
	"Check the area around Impaan the Imprisoner after defeating him. Mopes is a rare imp and may be absent on a run.")
Farm("Gear", "Apprentice's Protective Treads", blackmaw, "kill Gortek the Apprentice##269111 |n", "Apprentice's Protective Treads##280078",
	"Check the ramp before Blackmaw Behemoth for Gortek. His other drop is the Fist of Revelation.")
Farm("Gear", "Shamanic Wristguards", blackmaw, "kill Elder Shaman Bloodmane##247209 |n", "Shamanic Wristguards##280069",
	"Continue beyond Unbound Spirit to the Depths of the Elders. Check for the Bloody Claws of Attack on the same kill.")
Farm("Gear", "Veilpiercer Girdle", blackmaw, "kill Elder Shaman Bloodmane##247209 |n", "Veilpiercer Girdle##280070",
	"Continue beyond Unbound Spirit to the Depths of the Elders. Bloodmane also drops Shamanic Wristguards.")
Farm("Raid Loot", "Crystalstring Hornbow", barrow, "Defeat Chillhowl in the Barrow Deeps.", "Crystalstring Hornbow##278666",
	"Plan this with your Barrow Deeps raid group and check your lockout before entering.")
Farm("Raid Loot", "Hexcalibur", barrow, "Defeat the Well of Sorrow in the Barrow Deeps.", "Hexcalibur##278661",
	"Check the raid's progress before you join if the Well of Sorrow is your target.")
Farm("Raid Loot", "Chillhowl's Dominion", barrow, "Defeat Chillhowl in the Barrow Deeps.", "Chillhowl's Dominion##279493",
	"Very rare item-level 75 plate gloves for tanks. Target the encounter on each available raid reset.")
Farm("Raid Loot", "Broodweaver's Sabatons", barrow, "Defeat Khalith the Dreadspinner in the Barrow Deeps.", "Broodweaver's Sabatons##279496",
	"Very rare item-level 75 plate healing boots. Check the raid lockout before planning a run.")
Farm("Raid Loot", "Warbelt of the Wildlord", barrow, "Defeat Elder Tangleclaw in the Barrow Deeps.", "Warbelt of the Wildlord##279497",
	"Very rare item-level 75 mail belt. Look for an Elder Tangleclaw kill when planning your weekly run.")

local function ArenaStep(label)
	return ("step\nlabel %q\n"):format(label) .. [=[
Enter the Ring of Law from the Detention Block and finish the arena event.
|tip Step into the ring together. One of several bosses can appear after the waves. Loot Gorosh if he appears; only he drops the chest.
collect Savage Gladiator Chain##11726 |n |only if itemcount(11726) == 0
Continue after the arena event. |confirm
]=]
end

Register(farms .. "Dungeon Runs\\Blackrock Depths - Arena and Emperor", "Choose an Arena, Emperor or combined run and track their loot.", [=[
step
Check the group's BRD quests and route before you enter. |confirm
|tip For Emperor, ask who can use the Shadowforge Lock. To work on your own Shadowforge Key, get Dark Iron Legacy from Franclorn Forgewright's ghost in Blackrock Mountain. Bring Fineous Darkvire's Ironfel to Franclorn's monument inside BRD.
|tip If someone is rescuing Princess Moira, agree before the final pull. See Zygor's Blackrock Depths Quests for the full quest chains.
|only if not ZygorGuidesViewer.ForeverCollectionsInInstance(230)
]=] .. InstanceEntrance(brd) .. [=[
step
label "choose_route"
Arena and Emperor |confirm |or |next "arena_and_emperor"
Arena only |confirm |or |next "arena_only"
Emperor only |confirm |or |next "emperor"
|tip /dm opens the map. The Ring of Law is on the Detention Block map; the Imperial Seat is on the Shadowforge City map.
]=] .. ArenaStep("arena_only") .. [=[
step
Finish the Arena run. |confirm |or |next "wrap_up"
Continue to Emperor if the group has changed plans. |confirm |or |next "emperor"
]=] .. ArenaStep("arena_and_emperor") .. [=[
step
label "emperor"
Make your way to the Grim Guzzler. |confirm
|tip With the Shadowforge Key, use the lock under the large gear to take the shortcut through the West Garrison. For the longer approach, use the route through the Ring of Law and Shadowforge City.
step
Leave the Grim Guzzler by its rear door and continue past Flamelash through the Summoners' Tomb. |confirm
|tip Private Rocknot's ale event can open the bar door. Follow the route to the Seven encounter, then enter the Lyceum.
step
Light the two braziers in the Lyceum and clear Magmus. |confirm
|tip Get Shadowforge Torches from Shadowforge Flame Keepers for the braziers, then use the opened door to Magmus.
step
Defeat Emperor Dagran Thaurissan in the Imperial Seat.
collect Hand of Justice##11815 |n |only if itemcount(11815) == 0
collect Ironfoe##11684 |n |only if itemcount(11684) == 0
Continue after looting the Emperor. |confirm
step
label "wrap_up"
Choose another route after your group leaves and resets the instance. |confirm |or |next "choose_route"
Finish for now. |confirm |or
]=])

Register(farms .. "Dungeon Runs\\Blackmaw Hold - Rares and Loot", "Follow the full run or jump to the stops for your targets.", [=[
step
Compare dungeon quests with your group before pulling. |confirm
|tip If you have reached Blackmaw Reclamation, bring it from Gatekeeper Rageroar at Ursolan before the run. The quest requires Varrox and rewards a choice of rings.
|tip Check the optional targets with /dj blackmaw. Use /dm while inside to follow the floor maps.
|only if not ZygorGuidesViewer.ForeverCollectionsInInstance(2974)
]=] .. InstanceEntrance(blackmaw) .. [=[
step
label "choose_targets"
Full run from Withermaw |confirm |or |next "withermaw"
Staff of Sorrow: Impaan and Mopes |confirm |or |next "mopes"
Flamebreak Talisman: Unbound Spirit |confirm |or |next "spirit"
Bloody Claws and armor: Bloodmane |confirm |or |next "bloodmane"
Fist of Revelation or boots: Gortek |confirm |or |next "gortek"
|tip Choosing a target takes you to its section. Continue from there or select another target using the choices after each stop.
step
label "withermaw"
Defeat Withermaw near the beginning of the Hold.
collect Bloodfur Bulwark##280063 |n |only if itemcount(280063) == 0
Continue toward the Fallen Grove and Impaan. |confirm
step
label "mopes"
Check the area around Impaan after killing him for Mopes.
|tip If the rare is absent, mark the check done and move on. Take the eastern exit of the Fallen Grove toward Unbound Spirit.
collect Staff of Sorrow##280082 |n |only if itemcount(280082) == 0
Continue from Impaan toward Unbound Spirit. |confirm |or
Choose a different target. |confirm |or |next "choose_targets"
step
label "spirit"
Find Elder Bramblesnap in the side area and free Unbound Spirit.
|tip Protect Bramblesnap while he exposes each Profane Totem. After finishing the event, continue down toward the Depths of the Elders.
collect Flamebreak Talisman##280071 |n |only if itemcount(280071) == 0
Continue toward Elder Shaman Bloodmane. |confirm |or
Choose a different target. |confirm |or |next "choose_targets"
step
label "bloodmane"
Defeat Elder Shaman Bloodmane in the Depths of the Elders.
collect Bloody Claws of Attack##280068 |n |only if itemcount(280068) == 0
collect Shamanic Wristguards##280069 |n |only if itemcount(280069) == 0
collect Veilpiercer Girdle##280070 |n |only if itemcount(280070) == 0
Continue toward Blackmaw Behemoth. |confirm |or
Choose a different target. |confirm |or |next "choose_targets"
step
label "gortek"
Check around the ramp before Behemoth for Gortek the Apprentice.
|tip If Gortek is absent, continue to Clawbert, Blackmaw Behemoth and Varrox.
collect Fist of Revelation##280077 |n |only if itemcount(280077) == 0
collect Apprentice's Protective Treads##280078 |n |only if itemcount(280078) == 0
Continue to the end of the run. |confirm |or
Choose a different target. |confirm |or |next "choose_targets"
step
Finish the run with Blackmaw Behemoth and Varrox Bleakhoof. |confirm
|tip If you brought Blackmaw Reclamation, check for Varrox's head before leaving and return to Gatekeeper Rageroar for the ring.
step
Choose targets for another run after your group leaves and resets the instance. |confirm |or |next "choose_targets"
Finish for now. |confirm |or
]=])

Farm("Materials", "Righteous Orb", stratLive, "Clear the Scarlet Bastion. Prioritize Archivist Galford and loot the Scarlet packs.",
	"Righteous Orb##12811", "Use the Live-side route for the Scarlet mobs. The guide completes at one orb; continue runs to fill your order.")
Farm("Materials", "Felcloth", "Head up the trail into Jadefire Run. |goto Felwood/0 43.07,21.32",
	"Clear and loot the Jadefire satyrs at the top of the hill.",
	"Felcloth##14256", "Loop through the camps as the satyrs respawn. Mooncloth tailors can use the cloth directly or you can sell it.")
Farm("Materials", "Demonic Rune", "Head up the trail into Jadefire Run. |goto Felwood/0 43.07,21.32",
	"Clear the Jadefire Shadowstalkers and other Jadefire satyrs.",
	"Demonic Rune##12662", "Loot the satyrs for runes and Felcloth. Bear in mind that using a Demonic Rune consumes health.")
Farm("Materials", "Dark Rune", scholo, "Clear and loot the Scholomance trash rooms.",
	"Dark Rune##20520", "Take this along with the Spectral Researcher and boss farms. A Dark Rune trades health for mana when used.")
Farm("Materials", "Essence of Fire", "Head to Fire Plume Ridge in Un'Goro. |goto Un'Goro Crater/0 43.80,47.70",
	"Clear the Living Blazes and other fire elementals around the volcano.", "Essence of Fire##7078",
	"Loot while circling the lower slopes. Keep Elemental Fire and Heart of Fire if you use or sell them.")
Farm("Materials", "Essence of Water", "Head to the pools of Irontree Woods. |goto Felwood/0 48.90,24.70",
	"Clear Toxic Horrors around the pools.", "Essence of Water##7080",
	"Loop around the water and pick up respawns. Keep the Toxic Horror quest drops if you are also on Donova's quest chain.")
Farm("Materials", "Elemental Earth", "Head to the western rock elemental area in the Badlands. |goto Badlands/0 15.10,37.60",
	"Clear Lesser Rock Elementals and nearby Rock Elementals.", "Elemental Earth##7067",
	"Loop between packs while they respawn. If this camp is occupied, other rock elemental camps in the Badlands also have the reagent.")

Register(farms .. "Reputation\\Barkskin Burrow Recipes", "Unlock Dala Fairmaw and save Deadwood Tribal Beads for her recipes.", [=[
step
Find Brerufa outside Barkskin Burrow. |goto ##2482 20.60,71.60
accept Balance Through Strength##93952
|only if not haveq(93952) and not completedq(93952)
step
Defeat the Deadwood targets named in Balance Through Strength. |goto ##2482 33.20,67.10 |confirm
|tip Start with the hostile camps east of the burrow and follow the quest objectives.
|only if haveq(93952)
step
turnin Balance Through Strength##93952 |goto ##2482 20.60,71.60
|only if haveq(93952)
step
Work through the Barkskin quests and kill hostile Deadwood furbolgs for reputation and beads. |goto ##2482 33.20,67.10 |confirm
|tip Brerufa takes eight beads per Beads for Brerufa hand-in. Use spare beads for reputation and reserve enough for the purchase you want. Check your bank first if you saved beads on this character.
step
Return to Dala Fairmaw after reaching the standing for your recipe. |goto ##2482 21.00,78.60 |confirm
|tip Friendly: Sweetpaw Jam costs 5 beads. Honored: Lotus Claw and Mooncloth Reagent Bag cost 10 beads each. Exalted: Alchemist's Stone costs 10 beads.
]=])

local barkskinVendor = [=[
step
Visit Dala Fairmaw at Barkskin Burrow. |goto ##2482 21.00,78.60
]=]
Register(farms .. "Alchemy\\Alchemist's Stone", "Buy the Barkskin Burrow recipe at Exalted.", barkskinVendor .. [=[
collect Recipe: Alchemist's Stone##13517
|tip Save 10 Deadwood Tribal Beads for the purchase. Craft at an Alchemy Lab with Alchemy 275.
]=])
Register(farms .. "Tailoring\\Mooncloth Reagent Bag", "Buy the 18-slot reagent bag pattern at Honored.", barkskinVendor .. [=[
collect Pattern: Mooncloth Reagent Bag##254134
|tip Save 10 Deadwood Tribal Beads for the purchase. You need Tailoring 255 to learn the pattern.
]=])
Register(farms .. "Cooking\\Sweetpaw Jam", "Buy Dala Fairmaw's cooking recipe at Friendly.", barkskinVendor .. [=[
collect Recipe: Sweetpaw Jam##274415
|tip Save 5 Deadwood Tribal Beads for the purchase. Learn with Cooking 275.
]=])

Register(farms .. "Enchanting\\Lotus Claw", "Obtain the Forever-specific herbalism enchant formula from Dala Fairmaw.", [=[
step
Visit Dala Fairmaw at the Wisepaw camp. |goto ##2482 21.00,78.60
|tip Reach Honored with Barkskin Burrow and save 10 Deadwood Tribal Beads for the purchase.
collect Formula: Enchant Gloves - Lotus Claw##274424
|tip The formula binds on pickup and requires Enchanting 295. The enchant gives herbalists a chance to gather Death Lotus from other herbs in Hyjal.
]=])

Register(farms .. "Cooking\\Savory Stag Sliders", "Find the Forever leveling food recipe from Qia in Everlook.", [=[
step
Visit Qia in Everlook. |goto Winterspring/0 61.00,37.00
collect Recipe: Savory Stag Sliders##250173
|tip Buy it from her vendor stock. The recipe binds on pickup and requires Cooking 225. The food increases experience earned from kills while the buff is active.
]=])

Register(collectibles .. "Pets\\Tallstrider Hatchling", "Search southern Darkshore for Strider Clutchmother.", [=[
step
Search southern Darkshore for the rare. |goto Darkshore/0 34.82,87.31
kill Strider Clutchmother##2172 |n
collect Tallstrider Hatchling##284176
|tip Follow the possible spawn points south of Remtravel's Excavation.
|mapmarker Darkshore/0 38.80,93.80
|mapmarker Darkshore/0 41.20,90.60
step
use Tallstrider Hatchling##284176
]=])

Register(collectibles .. "Pets\\Minfernal", "Search the Shatter Scar Vale in Felwood for Immolatus.", [=[
step
Search the Shatter Scar Vale for the rare. |goto Felwood/0 43.10,41.40
kill Immolatus##7137 |n
collect Minfernal##284214
|tip The rare is an elite and patrols the valley. Bring help if needed.
|mapmarker Felwood/0 41.20,42.60
|mapmarker Felwood/0 46.00,39.20
step
use Minfernal##284214
]=])

Register(collectibles .. "Pets\\Spawn of Grubthor", "Check the southern Silithus spawn of the rare Grubthor.", [=[
step
Search southern Silithus around the reported spawn. |goto Silithus/0 44.40,80.80
kill Grubthor##14477 |n
collect Spawn of Grubthor##286604
|tip While waiting for the rare, check the nearby area. The pet requires level 50 to learn.
step
use Spawn of Grubthor##286604
]=])

Register(collectibles .. "Pets\\Worg Pup and Smolderweb Hatchling", "Get both Kibler pets in one Lower Blackrock Spire run.", [=[
step
Visit Kibler at Flame Crest before heading to Blackrock Mountain. |goto Burning Steppes/0 65.80,22.00
accept Kibler's Exotic Pets##4729 |only if not haveq(4729) and not completedq(4729)
accept En-Ay-Es-Tee-Why##4862 |only if not haveq(4862) and not completedq(4862)
|only if (not haveq(4729) and not completedq(4729)) or (not haveq(4862) and not completedq(4862))
step
Enter Lower Blackrock Spire with your group. |goto Searing Gorge/0 39.72,95.58 |confirm
|only if not ZygorGuidesViewer.ForeverCollectionsInInstance(229) and ((haveq(4729) and not readyq(4729)) or (haveq(4862) and not readyq(4862)))
step
Loot the Spire Spider Eggs in the spider area near Mother Smolderweb. |q 4862/1
|only if haveq(4862)
|tip Use /dm for Dungeon Crawler's map or /dj lbrs for the Forever Dungeon Journal.
step
Target a living Bloodaxe Worg Pup near Halycon and use Kibler's cage. |q 4729/1
|tip Ask the group to leave a pup alive until everyone with the quest has caught one.
|only if haveq(4729)
step
turnin Kibler's Exotic Pets##4729 |goto Burning Steppes/0 65.80,22.00 |only if haveq(4729)
turnin En-Ay-Es-Tee-Why##4862 |goto Burning Steppes/0 65.80,22.00 |only if haveq(4862)
|only if haveq(4729) or haveq(4862)
step
use Worg Carrier##12264 |only if itemcount(12264) > 0
use Smolderweb Carrier##12529 |only if itemcount(12529) > 0
|only if itemcount(12264,12529) > 0
]=])

Register(collectibles .. "Mounts\\Gray Warden Saber", "Reach Exalted with The Watchers to buy Nelanna's saber.", [=[
step
Meet Nelanna Keeneye outside the Barrow Deeps. |goto Winterspring/0 52.80,40.40 |confirm
|tip Join a Barrow Deeps raid to earn The Watchers reputation.
|only if not ZygorGuidesViewer.ForeverCollectionsInInstance(3052)
step
Clear raid trash while it still grants reputation, then work through available bosses with your group. |confirm
|tip Trash reputation stops at Friendly. Use your weekly boss kills for the later standings.
|tip Use /dm to open the raid map in Dungeon Crawler.
step
use Unsullied Owl Statuette##275985 |only if not haveq(97267)
accept Unsullied Owl Statuette##97267 |only if not haveq(97267)
turnin Unsullied Owl Statuette##97267 |goto Winterspring/0 52.80,40.40
|tip Turn it in to Thera Duskwhisper outside the raid. The statuette is optional and its hand-in is one-time.
|only if (itemcount(275985) > 0 or haveq(97267)) and not completedq(97267)
step
Check your standing with The Watchers and return to Nelanna at Exalted. |goto Winterspring/0 52.80,40.40
collect Gray Warden Saber Mount##280579
|tip Check the vendor price before buying. Continue boss kills on further raid resets if you still need reputation.
step
use Gray Warden Saber Mount##280579
]=])

if faction == "Alliance" or faction == "Horde" then
	local vendor = faction == "Alliance"
		and "Talk to Huey Sunnydale at Three Corners. |goto Redridge Mountains/0 8.50,72.10"
		or "Talk to Okamache west of the Crossroads. |goto The Barrens/0 49.70,28.80"
	Register(collectibles .. "Mounts\\Pack Kodo", "Turn in Waylaid Crates and save Merchant's Favor for the Pack Kodo.", "step\n" .. vendor .. [=[
 |confirm
|tip Ask the nearby supply officer about crate hand-ins. Fill Waylaid Crates before handing them in for Merchant's Favor.
step
Reach Exalted with the supply faction and save 6,000 Merchant's Favor. |confirm
|tip Alliance uses Azeroth Commerce Authority. Horde uses Durotar Supply and Logistics. Check the current vendor requirements and your currency before returning.
step
]=] .. vendor .. [=[

collect Reins of the Pack Kodo##262766
|tip Requires level 60 and 6,000 Merchant's Favor. Decide whether to spend the currency before buying the reins.
step
use Reins of the Pack Kodo##262766
]=])
end

Register(collectibles .. "Mounts\\Deathcharger's Reins", "Farm Baron Rivendare on the Undead side of Stratholme.", InstanceEntrance(stratUndead) .. [=[
step
kill Baron Rivendare##10440 |n
collect Deathcharger's Reins##13335
|tip Clear the ziggurats and finish Slaughter Square to reach Rivendare. The mount is a rare drop.
]=] .. InstanceHelp(stratUndead) .. [=[
step
use Deathcharger's Reins##13335
|tip Learning the mount requires level 60 and Journeyman Riding.
]=])

Register(collectibles .. "Toys\\Piccolo of the Flaming Fire", "Find Hearthsinger Forresten in Stratholme.", InstanceEntrance(stratLive) .. [=[
step
kill Hearthsinger Forresten##10558 |n
collect Piccolo of the Flaming Fire##13379
|tip Check the streets off the main route for the rare. If missing, check another spawn point or try another run.
]=] .. InstanceHelp(stratLive) .. [=[
|only if not hastoy(13379)
step
use Piccolo of the Flaming Fire##13379
'|complete hastoy(13379)
|only if not hastoy(13379)
]=])

# Zygor Forever Collections

Install the `ZygorForeverCollections` folder next to `ZygorGuidesViewerForever` under Forever's `Interface/AddOns`. The addon's TOC declares the viewer as a dependency. Guides register through the viewer when the addon loads. Zygor releases and the local library route can be updated independently.

- **Pets & Mounts → Forever Secrets** has Toys, Pets and Mounts. The longer chains resume from completed quests. The Spectral Bear checklist uses manual confirmations for the milestones shown in the Legacy panel.
- **Dungeon Guides → Forever Farming** has profession recipes, Gear, Raid Loot, Materials and Reputation. The waypoint takes you to the start of the farm. Inside dungeons, use the boss or pack named in the guide. The loot goal completes when you have the item. Choose when to reset a dungeon or move to the next farm.
- Alliance also gets Baby Crocolisk and Everlasting Silvermoon Shimmerwine. Pack Kodo uses the appropriate vendor for each faction.

## Exploration (Legacy: Explorer)

**Achievements → Exploration** has three guides: **Explore Kalimdor**, **Explore Eastern Kingdoms**, and **Explore Azeroth (Legacy: Explorer)**, which runs Kalimdor first, then the Eastern Kingdoms. Explore Azeroth on one character earns the Explorer Legacy Challenge (1 Legacy Point). The two continent achievements award no points of their own.

There is one step per zone and one waypoint per map area. The guide reads the live achievement criteria, so it skips explored areas and finished zones, leaving only what is missing, in route order. Criteria are matched on their map overlay ID, not their position in the list. Horde cities have a tip for Alliance characters, and Alliance cities have one for Horde characters.

`gen_explore.py` builds `ZygorForeverCollections/Explore.lua` from Forever's game tables on wago.tools (product `wowf`). It reads the zone criteria from `Achievement`/`CriteriaTree`/`Criteria`, takes each waypoint from the centre of the overlay's hit rect, and converts it to world yards with `UiMapAssignment`. Zones follow `ZONE_CHAIN`, a hand-picked chain of walkable neighbours. Within a zone, stops are ordered by nearest neighbour plus 2-opt, between the previous zone's last stop and the next zone. Each criterion still names an old map-art overlay. The script links that old art to the zone through shared areas, since Forever renamed some areas, for example Timbermaw Hold to Blackmaw Hold in Azshara. It stops if the chain and the game data disagree, for example after a new zone is added.

```powershell
python -I Tools/LocalAddOns/ZygorForever/gen_explore.py <csv folder> --build 1.60.1.NNNNN
& ./Tools/Run-Elune.ps1 -Script Tools/LocalAddOns/ZygorForever/test_explore.lua 'C:/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/ZygorGuidesViewerForever' Tools/LocalAddOns/ZygorForever/ZygorForeverCollections/Explore.lua
```

Each area's `|complete` sits on its own goal line, unlike the `'|complete` lines in `Guides.lua`. In Zygor's parser, a line that starts with `'` is a new goal without text. On its own line the waypoint goal would tick off on arrival, before the game reports the area discovered, and the arrow would move on too early. The test fails if the check moves off the goal.

Each area line also carries `|only if not` the same check, so it disappears from the list once discovered. When the step changes waypoint (`Step:CycleWaypoint` in the viewer), Zygor skips hidden goals, so the arrow goes to the next missing area instead of an explored one. A step whose goals are all hidden counts as complete, so the guide moves on to the next zone.

The test parses all three guides with the installed Zygor parser. It checks that every waypoint is on the map, and it serves criteria in shuffled order to check that areas, zones and earned achievements are skipped. Built from build 1.60.1.71542 (43 zones, 549 areas). In game, open the guide and check that the first step is a zone you have not finished and that the arrow points to a missing area. When the area is discovered, its line should disappear and the arrow should move to the next missing area.

## Inside instances

The entrance step hides as soon as the client reports the target instance ID. With [Dungeon Crawler Forever](https://www.curseforge.com/wow/addons/dungeon-crawler-forever), use `/dm` inside the instance to check floor maps, boss pins and any routes available for that wing. With [Forever Dungeon Journal](https://www.curseforge.com/wow/addons/forever-dungeon-journal), use the `/dj` shortcut shown in the loot step for the relevant encounter and loot list. The guide works with either addon installed or on its own. Blackrock Spire, Stratholme and Dire Maul share instance IDs between wings, so the guide names the intended wing on the loot step. Dungeon Crawler's map and pins are the in-instance navigation aid; the guide has no live turn-by-turn arrow inside instances.

After `/reload`, open **Hand of Justice** outside Blackrock Depths and check for the entrance arrow. Enter BRD and check that the guide moves to the Emperor goal. Open `/dm` for the map and `/dj brd` for the journal. **Felstriker** should show `/dj ubrs`, while **Robe of the Archmage** should show `/dj lbrs`.

## Combined runs and Gear Finder

- **Dungeon Guides → Forever Farming → Dungeon Runs → Blackrock Depths – Arena and Emperor** offers Arena only, Emperor only or both. Check group quest and Shadowforge Key needs first. Loot checks stay optional, so another arena boss or a missed drop never holds up the run.
- **Dungeon Guides → Forever Farming → Dungeon Runs → Blackmaw Hold – Rares and Loot** starts from Withermaw or jumps to the segment for Mopes, Unbound Spirit, Bloodmane or Gortek. Each segment shows its loot, and the guide brings up Blackmaw Reclamation before entry and at the final boss.
- In the regular **Zygor Gear Finder**, hover over a result's item icon. If Collections has a guide for that exact item, the tooltip offers **Alt-click**. That opens the farm guide in a Zygor tab, with its normal entrance or in-instance progression. The ordinary Gear Finder guide button still opens the original dungeon guide.
- Use the **Detention Block** and **Shadowforge City** floor choices in Dungeon Crawler for Arena and Emperor respectively. Dungeon Crawler 0.4.14 keeps boss selection and floor controls private. Use `/dm`, then click a boss pin or select the floor in its own interface.

Restart Forever after installing the new Gear Finder script. In BRD, choose **Arena only** and check that the guide offers to finish after the arena. Then choose **Emperor only** and check that it goes to the Grim Guzzler. In Blackmaw, pick **Staff of Sorrow** and advance even when Mopes is absent. In Gear Finder, Alt-click a covered item icon and confirm that the matching farm guide opens.

Several farms can be combined in one run.

| Route | Targets |
|---|---|
| BRD Ring of Law | Savage Gladiator Chain and the nearby Traveler's Symbols ledge |
| BRD Emperor | Hand of Justice and Ironfoe |
| Lower Blackrock Spire | Greater Fire Protection Potion and Ironfeather Leggings from the Firebrand Invokers, Robe of the Archmage from Pyromancers, Arcanite Reaper from Bannok Grimaxe |
| Upper Blackrock Spire | Felstriker and Dal'Rend's Sacred Charge from Rend, Flask of Chromatic Resistance from Gyth, Blackblade of Shahram and Flask of the Titans from Drakkisath |
| Scholomance | Lifestealing from Spectral Researchers, Flask of Supreme Power from Ras, Major Mana Potion and Robe of the Void from Gandling |
| Stratholme Live | Piccolo if Forresten is present, Righteous Orbs in the Bastion, Truefaith Vestments and Flask of Distilled Wisdom from Balnazzar |
| Stratholme Undead | Deathcharger's Reins and Runeblade of Baron Rivendare |
| Jadefire Run | Felcloth and Demonic Runes on the same loops |
| Blackmaw Hold | Bloodfur Bulwark from Withermaw, Flamebreak Talisman from Unbound Spirit, Bloody Claws of Attack from Bloodmane, and optional rare checks for Mopes and Gortek |
| Lower Blackrock Spire pets | Accept both Kibler quests before leaving Flame Crest. Loot the eggs on the way to Halycon, then cage a living worg pup |
| Barrow Deeps | Progress toward Gray Warden Saber while targeting Crystalstring Hornbow and Hexcalibur, plus the rarer Chillhowl's Dominion, Broodweaver's Sabatons and Warbelt of the Wildlord |
| Barkskin Burrow | Save beads for your chosen reward while working on reputation. Lotus Claw, Mooncloth Reagent Bag and Alchemist's Stone each take 10 beads at their respective standings |

## Data references

- [Blizzard's Alcaz entrance hand-in hotfix](https://news.blizzard.com/en-us/article/24315281/wow-forever-hotfixes-december-9-2026), [State Secrets variants](https://wowfwiki.com/wiki/State_Secrets), [Traveler's Symbols walkthrough](https://www.wowhead.com/forever/guide/travelers-symbols-toy-secret-walkthrough), and [An OOX of Your Own](https://www.wowhead.com/forever/quest=3721/an-oox-of-your-own).
- [Forever collectibles](https://www.wowhead.com/forever/guide/lotr-a-collectors-guide-to-wow-forever-34946), [Legacy Progress Track](https://www.wowhead.com/forever/legacy-calculator/A), and [Pack Kodo vendor data](https://www.wowhead.com/forever/item=262766/reins-of-the-pack-kodo).
- [Forever enchanting formulas](https://www.wowhead.com/forever/items/recipes/enchanting), [Forever alchemy recipes](https://www.wowhead.com/forever/items/recipes/alchemy/quality%3A2), [BRD loot](https://eqhammer.com/world-of-warcraft/blackrock-depths/), and [Forever Lower Blackrock Spire loot](https://www.wowhead.com/forever/guide/lower-blackrock-spire-dungeon-overview-location-rewards).
- [Blackmaw Hold loot](https://www.wowhead.com/forever/guide/blackmaw-hold-dungeon-overview-location-rewards), [Barrow Deeps loot](https://www.wowhead.com/forever/guide/raids/barrow-deeps/rewards-loot-item-levels), [Gray Warden Saber](https://www.wowhead.com/forever/item=280579/gray-warden-saber-mount), and [Barkskin Burrow reputation and purchases](https://www.icy-veins.com/wow-forever/barkskin-burrow-reputation-guide).
- [BRD route, key and Arena](https://www.icy-veins.com/wow-forever/blackrock-depths-guide) and [Blackmaw Reclamation](https://wowfwiki.com/wiki/Blackmaw_Reclamation).

## Verification

```powershell
& ./Tools/Run-Elune.ps1 -Script Tools/LocalAddOns/ZygorForever/test_collections.lua 'C:/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/ZygorGuidesViewerForever' Tools/LocalAddOns/ZygorForever/ZygorForeverCollections/Guides.lua
```

The test loads the installed Zygor parser and goal definitions with lightweight WoW and map stubs. It checks both faction catalogs and parses each guide. In Forever, restart the client if it has yet to discover the new addon. Then open **Crusader** and check the map arrow and recipe goal. Open **Alcaz Operative Insignia** and check that the first-boss instruction appears before accepting Mason's quest. On a character with completed OOX steps, check that **Mechanical Chicken** starts at the appropriate remaining stop.

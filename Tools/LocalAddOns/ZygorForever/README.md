# Zygor Forever local guides

Local tooling for the maintainer's own Zygor Guides Viewer (Forever) install. Not part of AzeriteUI and not shipped.

## Forever Reputation

Install the `ZygorForeverReputation` folder next to `ZygorGuidesViewerForever` under Forever's
`Interface/AddOns`. Open **Reputation Guides → Forever Reputation → Exalted Routes** and select a faction.
The menu is filtered to the player's side. **Limited or Unverified** lists the best available steps for factions with
a cap, an unavailable raid, or incomplete evidence. **Faction Index** covers the Legacy and PvP trackers.

The pack covers the 56 reputation-pane entries in Forever build **1.60.1.71619**. The client tables establish faction
IDs, race and side availability, and hard caps. Server quest rewards and kill cutoffs come from recent Forever
guides and live reports. The route titles follow the client faction names, and standings are read by faction ID.
Material steps for repeatables switch between farming, bank withdrawal and the turn-in as a batch becomes available.

### Live turn-in estimates

On repeatable steps with a documented payout, the guide calculates the reputation and whole turn-ins left to the
step's target. It uses your current standing and your trained Diplomat rank (2% per rank, up to 10%). It shows
the total materials needed, what's in your bags and personal bank, what to withdraw, what to gather, and how
many batches those materials cover. For example, the mote estimate ends at Honored and Frostsaber Provisions
ends at 1,500 into Neutral.

Open the bank to check its current contents. The guide marks Zygor's saved bank count when it falls back to one.
If the bank count is unknown, the shortage shows an upper estimate. Each listed alternative assumes you use
that turn-in alone. The result refreshes after other reputation gains, such as a quest reward, a boss kill or a
battleground objective. The estimate rounds fractional per-turn-in gains down and uses Diplomat as its only
bonus. Confirm the gain on one turn-in before buying materials in bulk. [Diplomat spell](https://www.wowhead.com/forever/spell=1225485/diplomat),
[Forever Legacy tree](https://foreverhead.com/legacy/1189).

The quest-chain pass checked the installed leveling, dungeon and reputation guides against Forever quest records.
An unlock step hides when its quest is complete. A step offered at a specific standing, such as Burrow Bonding,
appears when the character reaches that standing. Optional breadcrumbs and route choices are marked in the step text.

### Standing and turn-in audit

The review covers all 56 entries in the pack. Use gains with the lowest cutoff first if you intend to farm that
source. Preserve higher-rank rewards for the end of the farm. Turn in anything you need for access, a follow-up,
or an immediate reward when it is useful. Treat reported kill caps with conflicting evidence as a point to check
your own reputation gain. A client maximum establishes the highest possible bar, but a live farm also needs a
source that pays that far.

| Factions | Timing checked |
| --- | --- |
| Argent Dawn and Ravenholdt | Regular eligible dungeon trash and Syndicate kills respectively reach 11,999/12,000 Honored. After that, use optional Dawn quests, Scourgestones, scales or surplus tokens for Argent Dawn, and Heavy Junkboxes for Ravenholdt. For Argent Dawn shoulder enchant unlocks, reserve 10 tokens for Revered and 25 for Exalted if doing both. [Forever Argent Dawn cap and rewards](https://www.icy-veins.com/wow-forever/argent-dawn-reputation-guide), [Forever Ravenholdt guide](https://wowforever.be/reputations/ravenholdt/) |
| Darkmoon Faire | The first four material tiers close at 500, 1,100, 1,700 and 2,500 into Neutral. Use available reputation-paying material exchanges before decks. The reported material ceiling is 5,999 into Friendly, but the named More repeatables can give only tickets. Check one hand-in before buying materials in bulk. [Forever fair overview](https://www.wowhead.com/forever/guide/darkmoon-faire-event-overview-guide-location-dates-quests-rewards-wow-forever-35333), [Fair quest and reward table](https://wowfdb.com/events/darkmoon-faire/turn-ins/) |
| Kirin Tor and Earthen Ring | Do capped quests first, then the mote exchange up to Honored. Kirin Tor's Past Due, A Taste of Home and The Orphan chain belong before Honored. For eligible Undead Paladins, The Windshaper's Wrath belongs before Honored. Keep optional quests that pay at Honored for afterward. The Earthen Ring client maximum is 12,500 total. [Kirin Tor quest caps](https://www.zockify.com/forever/reputation/kirin-tor/), [Earthen Ring quest caps](https://www.zockify.com/forever/reputation/earthen-ring/) |
| The Watchers and Guardians of Hyjal | Use raid trash to Friendly when a trash group is available. Save the Watchers' owl statuette and optional higher-paying Hyjal quest turn-ins until then. Use the story or raid access quests as needed. [Watchers reputation guide](https://www.icy-veins.com/wow-forever/the-watchers-reputation-guide), [Guardians of Hyjal reputation guide](https://www.method.gg/wow-forever/guardians-of-hyjal-reputation-guide-and-all-item-rewards-in-wow-forever) |
| Timbermaw Hold, Barkskin Burrow and Nightclaw Druids | Timbermaw uses Blackmaw kills to Friendly and ordinary outdoor kills to Revered before spending saved items. Barkskin and Nightclaw use their one-time story and unlock quests first, including the Barkskin elder quests at Neutral and Friendly. [Timbermaw kill and exchange limits](https://www.icy-veins.com/wow-forever/timbermaw-hold-reputation-guide), [Barkskin route](https://www.zockify.com/forever/reputation/barkskin-burrow/), [Nightclaw route](https://www.wowhead.com/forever-ptr/guide/reputation/nightclaw-druids-quests-quartermaster-rewards) |
| Booty Bay, Ratchet, Gadgetzan, Everlook and Bloodsail Buccaneers | Use paying pirate kills and check spillover into the target town before spending unused goblin quest rewards. For a Bloodsail grind, save the one-time pirate quests until your last verified kill source if aiming as high as possible. Friendly is enough for the hat quest. Late kill and spillover caps need live confirmation. [Steamwheedle farm and quest guide](https://conquestcapped.com/guides/wow-forever/wow-forever-steamwheedle-reputations/), [Forever Bloodsail reward route](https://www.icy-veins.com/wow-forever/bloodsail-buccaneers-reputation-guide) |
| Stormwind, Ironforge, Gnomeregan Exiles, Darnassus, Orgrimmar, Darkspear Trolls, Thunder Bluff, Undercity, High Order and Windshapers | Finish relevant city and Skyborne quests and see which bars moved before buying cloth. Do the one-time cloth donations in order to open Additional Runecloth. [Forever capital and Skyborne reputation guide](https://www.zockify.com/forever/reputation/) |
| Gelkis and Magram | Use the unlock quests and paying rival kills, bridge to Honored with the cheapest available source, then do the Khan Jehn chain before bulk totem purchases. Reserve totems if buying recipes. [Centaur quests and rewards](https://www.zockify.com/forever/gelkis-magram-reputation/) |
| Azeroth Commerce Authority and Durotar Supply and Logistics | The trade introduction quests unlock better options as you progress. Turn in the introductions, then compare remaining writs and forged deliveries. [Trade faction route and gains](https://www.zockify.com/forever/reputation/trade-factions/) |
| Stormpike Guard, Frostwolf Clan, Silverwing Sentinels, Warsong Outriders, The League of Arathor, The Defilers, Theramore Expeditionary Force and Darkspear Raiders | Take the one-time and bracket quests while available. Spend surplus marks before the bag cap and keep what you need for gear. Classic Alterac Valley support turn-ins should not be stockpiled for faction rep. [Forever PvP guide](https://www.wowhead.com/forever/guide/pvp-overview-ranking-rewards), [Blizzard's Alterac Valley hotfixes](https://worldofwarcraft.blizzard.com/en-us/news/24315281/wow-forever-hotfixes-december-18-2026) |
| Wintersaber Trainers, Ravasaur Trainers and Shen'dralar | Use the repeatables as they open. Wintersaber and Ravasaur unlock faster choices at later standings. For Shen'dralar, use any available cheap books before buying repeatable Libram kits. [Forever mount guide](https://www.wowhead.com/forever/guide/lotr-a-collectors-guide-to-wow-forever-34946), [Forever Shen'dralar guide](https://www.wowhead.com/forever/guide/reputation/shendralar-reputation-faction-location-rewards) |
| Cenarion Circle, Thorium Brotherhood, Hydraxian Waterlords, Brood of Nozdormu and Zandalar Tribe | Cenarion Circle's Classic text repeatable is disabled. Save optional Cenarion quests only while an available kill source still pays. Test rare or dungeon kills for Hydraxian if desired. The old raid hand-ins, including the reported Molten Core-gated Thorium exchanges, need the relevant content to open. [Forever Cenarion Circle guide](https://www.icy-veins.com/wow-forever/cenarion-circle-reputation-guide), [Thorium quest availability report](https://us.forums.blizzard.com/en/wow/t/master-smith-burninate-not-offering-reputation-quest/2457484), [Blizzard's raid overview](https://worldofwarcraft.blizzard.com/en-us/news/24303009) |
| Powderfuse, Brotherhood of the Horse and Bolder'ok Clan | Do the available local quest chains and use the optional breadcrumbs on the way. A higher-rank farm that would make it worth holding these quests remains unverified. [Forever Powderfuse route](https://www.icy-veins.com/wow-forever/powderfuse-reputation-guide), [Brotherhood quest guide](https://www.wowhead.com/forever/guide/reputation/brotherhood-of-the-horse-overview-guide) |
| Syndicate, Wildhammer Clan, Shatterspear Trolls, Moro'gai, Emerald Wardens and Cenarion Scouts | The client has caps or the live repeatable route is unknown. The available evidence does not establish a standing at which saving turn-ins improves the result. [Faction data for build 71619](https://wago.tools/db2/Faction?build=1.60.1.71619), [Forever reputation catalog](https://wowforevertalents.com/reputations/) |
| Legacy Track and PvP Rank Points | These are system counters. Their rules do not supply a faction reputation turn-in order. [Forever reputation catalog](https://wowforevertalents.com/reputations/) |

### Routes and sources

| Factions | Route priorities and evidence |
| --- | --- |
| The Watchers | Trash to Friendly before boss kills and the one-time statuette. At Honored, the Brooch of the Wardens opens the last three bosses for the raid. [Icy Veins reputation guide](https://www.icy-veins.com/wow-forever/the-watchers-reputation-guide), [Blizzard's raid overview](https://worldofwarcraft.blizzard.com/en-us/news/24303009) |
| Guardians of Hyjal | Start The Dying God and follow the story through The Staff of the Mountain, Paying Back the Pact and Ve'han's Fall. Check Work Well Done, the research notes and the raid quests. Hyjal Summit trash pays to Friendly, and bosses pay thereafter. [Method reputation guide](https://www.method.gg/wow-forever/guardians-of-hyjal-reputation-guide-and-all-item-rewards-in-wow-forever), [Challenger of the Gods record](https://questing.wiki/wow-forever/quests/93521/), [raid entrance map](https://bytetavern.com/wow-forever-mount-hyjal/) |
| Barkskin Burrow | Balance Through Strength opens Beads for Brerufa. Do the burrow quest circuit and Open Season, then revisit the elders at Neutral and Friendly before the long farm. Reserve beads for purchases such as the Honored satchel. [Zockify quest route](https://www.zockify.com/forever/reputation/barkskin-burrow/), [Barkskin Beginnings record](https://questing.wiki/wow-forever/quests/94504/), [Burrow Bonding record](https://questing.wiki/wow-forever/quests/96666/) |
| Nightclaw Druids | Either Unnerving Silence or A Sacrifice in Vain leads to Mercy Falls on Deaf Ears. The current quest record requires five ears for that first turn-in. Finish it to unlock the five-ear repeatable, More Al'Aketh Ears. [Intro quest record](https://questing.wiki/wow-forever/quests/93165/), [repeatable quest record](https://www.wowhead.com/forever/quest=93459/more-alaketh-ears) |
| Timbermaw Hold | Use Blackmaw kills to Friendly and ordinary outdoor furbolgs to Revered. Unlock Legashi Horns by turning in The Legashi Threat. Use the corresponding Felwood or Winterspring starter before farming feathers or beads. Combine Winterfall with the Alliance mount route. [Icy Veins](https://www.icy-veins.com/wow-forever/timbermaw-hold-reputation-guide), [Legashi Horns record](https://www.wowhead.com/forever/quest=86747/legashi-horns), installed Forever Dungeon Journal |
| Gelkis and Magram | Start Carved Centaur Totems with Captain Pentigast or Gurda Wildmane, then complete your clan's Buying Friendship to unlock Economic Warfare. At Honored, do Valley of Bones through Khan Jehn for the one-time gain before the long farm. The other faction loses standing. [Zockify quest comparison](https://www.zockify.com/forever/gelkis-magram-reputation/), [Economic Warfare quest record](https://questing.wiki/wow-forever/quests/92811/), [player report of the late totem turn-ins](https://www.reddit.com/r/LowSodiumWow/comments/1xrrbig/the_magram_centaurs_really_like_me/) |
| Trade factions | Use the three introductory quests for 9,000 base reputation, then compare one-time writs with Forged Delivery Receipts. Batch writ destinations and use receipts as the repeatable alternative. [Zockify trade faction guide](https://www.zockify.com/forever/reputation/trade-factions/), [Blizzard hotfixes](https://worldofwarcraft.blizzard.com/en-us/news/24315281/wow-forever-hotfixes-december-18-2026) |
| Capitals and Skyborne | Use appropriate leveling quests before cloth, then donate 60 each of Wool, Silk, Mageweave and Runecloth to unlock the 20-Runecloth repeatable. The Skyborne have distinct quartermasters and quests. [Zockify reputation overview](https://www.zockify.com/forever/reputation/), [High Order quest record](https://everfor.gg/quests/99191/a-donation-of-wool/), [Windshapers quartermaster](https://questing.wiki/wow-forever/npcs/276171/), installed Zygor reputation guides |
| Battleground factions | Play objectives, pick up the first-win quests and spend surplus marks. Check Call to Arms in the calendar and reserve marks you need for gear. Alterac Valley uses the changed objective rewards. [Wowhead Forever PvP overview](https://www.wowhead.com/forever/guide/pvp-overview-ranking-rewards), [Blizzard hotfixes](https://worldofwarcraft.blizzard.com/en-us/news/24315281/wow-forever-hotfixes-december-18-2026) |
| Wintersaber and Ravasaur Trainers | Do their respective provision quests until the faster kill repeatable unlocks. Consider the elite repeatable with a group from Honored. [Wowhead Forever collector's guide](https://www.wowhead.com/forever/guide/lotr-a-collectors-guide-to-wow-forever-34946), [Zockify Ravasaur guide](https://www.zockify.com/forever/reputation/ravasaur-trainers/) |
| Argent Dawn, Darkmoon Faire, Ravenholdt and Shen'dralar | For the outdoor Dawn route, Clear the Way or Scarlet Diversions opens The Scourge Cauldrons. Pick up the Commission before killing undead. Preserve tokens and boxes, and verify your per-deck or per-Libram gain before bulk purchases. [Icy Veins Forever Argent Dawn guide](https://www.icy-veins.com/wow-forever/argent-dawn-reputation-guide), [Wowhead Classic reputations](https://www.wowhead.com/classic/guide/reputations-overview-hub-rewards), [Forever Shen'dralar guide](https://wowforever.be/reputations/shendralar/) |
| Bloodsail and Steamwheedle | Do Bloodsail first if aiming for both, then use neutral Southsea pirate camps to repair Cartel towns without killing Bloodsail. Check kill caps and spillover at each camp. The late Classic Jazzrik farm needs verification in Forever. [Forever Bloodsail guide](https://wowforever.be/reputations/bloodsail-buccaneers/), [Cartel vendor and farm guide](https://conquestcapped.com/guides/wow-forever/wow-forever-steamwheedle-reputations/) |
| Kirin Tor, Earthen Ring and Powderfuse | The early Dalaran and Blackfathom chains offer one-time reputation. The separate level-48 Unstable Magic quests open the repeatable for the player's faction. For Powderfuse, the Lost Shipping Crate is an optional Riverglades breadcrumb from Desolace. [Dalaran chain starter](https://db.icy-veins.com/wow-forever/quests/92432), [Earthen Ring mote starter](https://www.wowhead.com/forever/quest=98477/unstable-magic), [Powderfuse guide](https://www.icy-veins.com/wow-forever/powderfuse-reputation-guide) |
| Capped, gated or poorly documented factions | Earthen Ring and Syndicate have client caps. The Kirin Tor mote repeatable stops at Honored. Cenarion Circle's Classic Twilight Text repeatable is disabled. Powderfuse and the two Riverglades factions have quest routes. Thorium Brotherhood has conflicting reports about working turn-ins, and the original raid methods for Hydraxian, Zandalar and Brood depend on content absent from the opened raid schedule. [71619 faction catalog](https://wowforevertalents.com/reputations/), [Forever Faction DB2](https://wago.tools/db2/Faction?build=1.60.1.71619), [Cenarion Circle guide](https://www.icy-veins.com/wow-forever/cenarion-circle-reputation-guide), [Thorium Brotherhood player report](https://us.forums.blizzard.com/en/wow/t/thorium-brotherhood-quests-not-giving-reputation/2439225), [Blizzard's raid overview](https://worldofwarcraft.blizzard.com/en-us/news/24303009) |

### Verification

```powershell
$root = "Tools/LocalAddOns/ZygorForever"
$z = "C:/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns/ZygorGuidesViewerForever"
./Tools/Run-Elune.ps1 -Script "$root/test_reputation.lua" $z "$root/ZygorForeverReputation"
```

Restart the client for a first install or use `/reload` for updated Lua files. Open a centaur guide on a character
already Friendly and verify that an unfinished Buying Friendship still appears. After Balance Through Strength,
check that Barkskin's bead step switches from farm to Brerufa with eight beads in your bags and gives way to the
appropriate elder quest at Neutral or Friendly. At Friendly with The Watchers, check that the trash phase disappears
and the statuette turn-in is offered if you have the item or quest.

For the standing audit, check that Argent Dawn advances from ordinary dungeon kills at 11,999/12,000 Honored.
At Honored with Kirin Tor or Earthen Ring, the mote farm and the capped quests should disappear while the
remaining quest phase stays available. At the fair, check that a tier hides after its stated cutoff and check
the combat reputation message after one eligible material turn-in before buying the next batch.

For the estimate, open Barkskin Burrow at the bead repeatable. Check the displayed Diplomat bonus. Open the
bank and move enough beads into your bags for one batch. The guide should switch from withdrawal to turn-in
and your total shortage should stay the same. Turn in one batch and check the new estimates against the
change in the reputation pane.

## Library of Azeroth

Install the `ZygorForeverLibrary` folder next to `ZygorGuidesViewerForever` under Forever's `Interface/AddOns`.
Open **Leveling Guides → Library of Azeroth → Book Route** for your faction. The guide groups stops geographically,
with Kalimdor first, then Eastern Kingdoms and the faction library. Zygor handles travel between the waypoints.

The route uses Books Forever item IDs, quest IDs and coordinates, with location notes from Wowdee and quest titles
from ForeverLevelingBiS. The Alliance route has 35 pickups. Horde has 36, including *Archmage Theocritus' Research
Journal* at the Tower of Azora, for which a Horde turn-in is documented. Horde can check *Rumi of Gnomeregan* in
**Optional Leads** because sources disagree on faction access. A completed Rumi quest also counts toward Horde's
reward steps. Both factions have *A Luddite's Guide to Caring for Your Demonic Pet* and *The Liminal and the Arcane*
in **Optional Leads**. The guide treats the 35-book reward as conditional on completed book quests and the three
earlier rewards.

The December 20 cross-check used [Wowhead's reward quest and player reports](https://www.wowhead.com/forever/quest=84394/greater-friend-of-the-library),
[the recorded Theocritus hand-ins](https://www.youtube.com/watch?v=pAHm3wDztbg),
[the Rumi quest data](https://bindonforever.com/quest/79093),
[Library Guide Forever](https://github.com/coffeelover1010/library-guide-forever),
and [current reports on the cage key](https://us.forums.blizzard.com/en/wow/t/rusted-cage-key/2436820).

Regenerate from a Forever installation with all three source addons available:

```powershell
python -I Tools/LocalAddOns/ZygorForever/gen_library.py "C:/Program Files (x86)/World of Warcraft/_forever_/Interface/AddOns"
```

For in-game verification, reload or restart if WoW has not discovered the new addon. Open the faction route, check
the first missing book's arrow, and pick it up to confirm that the guide moves on. Open your bank if you have any
stored books and check that the withdrawal list updates. At the end, verify the NPCs for an ordinary book and a
level-60 book, and compare the reward quests offered with the guide's steps.

## Quest turn-ins and cleanup

The guides run in this order:

1. **Leveling Guides\Turn In Completed Quests -> Mount Hyjal (55-60)** (`gen_sweep.py`). It makes one step per quest
   giver from every `turnin` in the Alliance leveling and dungeon guides. A step is shown only when a quest in the log
   is finished (`ZygorGuidesViewer.SweepReady`). The route runs from Felwood through Kalimdor, then the Eastern
   Kingdoms, then Moonglade, and ends in Everlook.
2. **Leveling Guides\Quest Log and Item Cleanup -> Mount Hyjal (57-60)** (`gen_cleanup.py`). It reads the live
   quest log, bags and bank (`ZygorGuidesViewer.Cleanup`) and lists:
   - grey (trivial) or failed quests to abandon;
   - other unfinished quests, each with an Abandon or Keep choice;
   - quest items (item class 12) whose quests are all turned in, to destroy;
   - reputation turn-ins and items for quests not done, each with a Destroy or Keep choice. Bank items are handled
     at Izzy Coppergrab in Everlook.

   Quests and items from leveling guides that reach level 57 or higher are never listed. The same goes for guides
   without a level range (class quests, Ahn'Qiraj, keys), items still needed by a quest in the log, and items the
   guides hand in for experience (`expcollect`). Nothing is abandoned or destroyed by the addon: Zygor's own
   `abandon` goal abandons without confirmation (and also abandons quests Zygor marked "useless" earlier), so the
   guide uses text goals that complete once the player has done it.
3. Zygor's own **Mount Hyjal (58-60)**.

## Merge a new Zygor release

```powershell
python -I Tools\LocalAddOns\ZygorForever\merge_release.py "C:\Users\Jonas\Downloads\ZG Release 1.6.NNNNN Forever.rar"
```

The script extracts the release into a new temporary folder. It finds our local changes by comparing the install with
the pristine base, takes the release for every file we never changed, and three-way merges the rest. It then re-adds
the Autoload lines, regenerates both guides and runs luac and the guide tests. If everything is clean, it backs up
the install, installs, verifies every hash and makes the release the new pristine base. `--dry-run` stops before
installing.

On a conflict it stops with exit code 2, installs nothing and prints the staging folder. Resolve the
`<<<<<<< installed / ======= / >>>>>>> release` blocks there (keep our fixes; take concrete upstream fixes), then run
`merge_release.py --install <staging folder>`.

`test_merge.py` checks the script offline. It builds a synthetic newer release from the pristine base and merges it
into a temporary copy of the install, once clean and once with a conflict on our own Hyjal line. It takes about 1.5
minutes and never touches the live addon.

## Steps that list several things

Zygor's waypoint cycling skips hidden goals (`Step:CycleWaypoint`), and a step whose goals are all hidden counts as
complete. So in a step that lists several items, quests or areas, every line hides once it is done. The header,
`talk` line and tips carry the step's own condition (`|only if`), so they hide along with the last line, and the
arrow moves on by itself. A header without a condition would keep a finished step open. This applies to the bank and
multi-quest steps of the turn-in guide, the cleanup lists, the library withdrawals and the exploration guides.

## Regenerate after a Zygor merge (done by merge_release.py)

```powershell
$z = "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\ZygorGuidesViewerForever"
$lv = "$z\Guides-Forever\Leveling"
$lua = "C:\Program Files (x86)\Lua\5.1\lua.exe"
python -I Tools\LocalAddOns\ZygorForever\gen_sweep.py $z "$lv\ZygorLevelingAllianceTurninSweep.lua"
python -I Tools\LocalAddOns\ZygorForever\gen_cleanup.py $z "$lv\ZygorLevelingAllianceCleanup.lua"
& $lua Tools\LocalAddOns\ZygorForever\test_sweep.lua "$lv\ZygorLevelingAllianceTurninSweep.lua"
& $lua Tools\LocalAddOns\ZygorForever\test_cleanup.lua "$lv\ZygorLevelingAllianceCleanup.lua"
```

Zygor releases overwrite `Guides-Forever\Autoload.xml`. Add these two lines again after
`Leveling\ZygorLevelingAllianceCLASSIC.lua`:

```xml
<Script file="Leveling\ZygorLevelingAllianceTurninSweep.lua"/> <!-- local addition: turn-in sweep to Mount Hyjal -->
<Script file="Leveling\ZygorLevelingAllianceCleanup.lua"/> <!-- local addition: quest log and item cleanup -->
```

One hand edit in Zygor's own `Leveling\ZygorLevelingAllianceCLASSIC.lua` must also survive merges. In the Mount Hyjal
guide the turn-in reads `turnin A Cousin Abroad##92842 |goto Mount Hyjal/0 79.84,70.70 |only if haveq(92842)`. No
Zygor guide picks that breadcrumb up. Its giver is Argent Officer Pureheart (NPC 10840, Chillwind Camp, Western
Plaguelands 42.97,83.55, level 55), as listed in SpokenQuests' quest-to-NPC table. The sweep guide offers it only when
it stops in Western Plaguelands anyway.

The pristine copy of the last merged release, the base for the next three-way merge, is kept at
`_forever_\Interface\ZygorGuidesViewerForever.pristine-1.6.<rev>`. Replace it with the new release after each merge.

The tests load each generated guide under stubs, compile every condition and check the runtime decisions against
synthetic quest log, bag and bank states. They cannot show how Zygor renders or routes the steps, or whether the
client reports bank contents before the bank has been opened; check those in game.

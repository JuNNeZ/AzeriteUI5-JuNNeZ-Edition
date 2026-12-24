# Zygor Forever local guides

Local tooling for the maintainer's own Zygor Guides Viewer (Forever) install. Not part of AzeriteUI and not shipped.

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

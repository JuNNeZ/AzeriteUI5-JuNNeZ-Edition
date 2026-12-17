# Zygor Forever: turn-in sweep and cleanup guides

Local tooling for the maintainer's own Zygor Guides Viewer (Forever) install. Not part of AzeriteUI and not shipped.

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

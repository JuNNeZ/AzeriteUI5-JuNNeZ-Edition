
# Changelog

## A note on WoW 12.1 addon development

Retail 12.1 protects more combat, aura, cooldown, and unit data as secret values. Addons can often display those values only by handing them directly to Blizzard-owned widgets instead of reading or formatting them, which is why one visual layer may keep working while related text or logic disappears; safe fixes increasingly require narrow ownership boundaries between Blizzard and other addons.

Release note rule: each version entry must include only what changed since the previous release (delta-only).
Do not repeat older items from prior versions in newer entries.
Writing workflow: [Tools/CHANGELOG_GUIDE.md](Tools/CHANGELOG_GUIDE.md). Lead with player benefits, then explain substantial development work and remaining limits.


## 5.68.0-JuNNeZ (2026-12-29) - Who Can Resurrect

### Highlights

- **See which dead raid members can resurrect.** On the 25- and 40-player raid frames, a dead member now shows a small class icon at the left end of the empty health bar. Classes that can resurrect after a wipe have a gold ring; on Forever these are priests, paladins, shamans and druids. Turn the icon off, or show it only on classes that can resurrect, under `/az -> Unit Frames -> Raid Frames (25)` or `(40)` (requested by Neil).
- **See who has a resurrection waiting.** On party and 25- and 40-player raid frames, the resurrect icon turns green when the cast has ended and the player is still dead. It disappears when they are alive again, or after 60 seconds.

### Development

- Compared how other group frame addons show a waiting resurrection. The game only reports that a cast is running, so the green icon is worked out from the cast ending without being interrupted, including on clients that hide which spell another player is casting.

### Access and known limits

- Green is a best guess: the game does not say whether the resurrection was offered, or declined. After a declined one the icon stays green for up to 60 seconds, and instant resurrections may not show at all.
- The separate 5-player raid frames do not have these icons.
- Checked offline only. Still to confirm in game, on Retail and on Forever: how the icons look, and that a cancelled cast does not turn green. Restart the game after updating, since there is a new file.

## 5.67.0-JuNNeZ (2026-12-25) - Something Extra, Any Day

### Highlights

- **No need to wait for the holiday.** Type `/azgames`, or open `/az -> Themes` and press Seasonal games, and pick any of the little extras on any day of the year. Your seasonal settings and what you collect during the real holidays stay as they are. `/azgames stop` ends it, and so does combat.
- **Something extra, for February.** It arrives with the holiday in the game's own calendar and leaves with it. While it lasts, `/az -> Themes` can hide it or keep it still for each character.
- **February's hearts keep the right dates.** The hearts on your combat and target markers used to follow fixed dates that did not match the game. They now follow the holiday on your client and change back by themselves, without a reload.

### Development

- Built the menu so that a game you pick runs on top of the day's own season and keeps its own progress, separate from what the holidays remember.
- Fitted the new artwork to the real windows, so that it stays clear of text, buttons and the search field, and shares the windows politely when two holidays overlap. Dates come from the holiday tables of Retail and Forever, which differ.

### Access and known limits

- Checked offline only. Still to confirm in game, on Retail and on Forever: the menu, starting and stopping a game, how the February artwork fits around the crystal, orb, minimap and windows, and the change of markers in combat.
- Restart the game after updating, since there are new files. Retail's February dates are known for 2027 only and will be extended in a later update.

## 5.66.0-JuNNeZ (2026-12-24) - Something Extra, Again

### Highlights

- **Something extra, for when you take a break.** Go AFK, press ESC or log in, and get your hands cold. Good things come in threes. `/az -> Themes` has the switch while it lasts: off, on breaks or always outside combat.
- **If you are still playing when your New Year begins, look up.** It goes by your own clock, it is only for you, and it makes some noise at the volume of your sound effects.
- **It does not end with winter.** Every holiday in the calendar has something of its own to do. No spoilers.

### Development

- Built one shared engine for things that fall, settle, are thrown and break, so that a new season only needs its own rules and pictures. It follows the painted outline of the health bar, crystal and orb in every class theme.
- It is kept out of the way: your action buttons always get their clicks, everything is gone the moment combat starts, and it asks for less drawing while your cursor rests.

### Access and known limits

- Checked offline only, with every game played through by a scripted cursor. Still to confirm in game, on Retail and on Forever: how it starts and ends around AFK, the game menu and login, the sounds, how it fits the class theme borders, and the frame rate. Some of the holiday art is still being painted.

## 5.65.1-JuNNeZ (2026-12-23) - Vehicle and Override Bars on 12.1.7

### Highlights

- **Vehicle and override bars work again on 12.1.7.** In a vehicle, or on a special bar such as D.R.I.V.E.'s, the main action bar went empty. WoW 12.1.7 moved those special pages to new numbers, and AzeriteUI only knew the old ones. Bar 1 now uses whatever page the game reports, so it shows the vehicle or override actions again, and button 7 still gets you out of a vehicle. Your keybinds and settings are untouched. Thanks to the player who tracked this down and reported it.
- **No longer "Out of date" on 12.1.7.** The addon now declares 12.1.7 support, so the AddOns list no longer flags it and it loads without "Load out of date AddOns".

### Development

- Compared Blizzard's interface code for 12.1.0, 12.1.5 and 12.1.7 against AzeriteUI and its libraries, looking for removed functions, frames, events and settings and for data that has become secret. Apart from the two fixes above, nothing else needed changing. Page numbers like these come from the game itself, not from Blizzard's interface code, so only live play shows them.

### Access and known limits

- Checked offline only. Still to confirm in game: a vehicle, an override bar such as D.R.I.V.E., and keybinds on those bars, on Retail and on Forever.

## 5.65.0-JuNNeZ (2026-12-22) - Cast Targets, Interrupt Flash and Smarter Target Debuffs

### Highlights

- **See who an enemy is casting at.** The target castbar names the player its cast is aimed at, in their class colour, under the right end of the health bar. Toggle it in `/az -> Unit Frames -> Target -> Show who the cast is aimed at` (on by default).
- **Your castbar flashes when you are interrupted.** A red glow flashes behind your castbar when your own cast is interrupted, so a kick is hard to miss. Failed casts do not flash. Toggle it in `/az -> Unit Frames -> Castbar -> Flash when interrupted` (on by default).
- **Choose which debuffs your target shows.** `/az -> Unit Frames -> Target -> Debuffs to show`: All (as before, the default), Smart or Mine. Smart follows Blizzard's own target frame. It keeps your debuffs, important ones, debuffs not cast by players, crowd control, and other players' debuffs of a kind you can apply yourself. Mine shows only your own. This also works in combat.
- **Raid rows no longer cover names.** With the 25- or 40-player raid frames laid out in rows, each row's buff/debuff strip covered the names of the row below (reported by Neil). Rows now leave a small gap, so the 40-player layout is slightly taller. Columns are unchanged.
- **Smoother large-raid invites.** Above 25 players, roster, role and leader changes are now gathered over a tenth of a second and handled together, instead of one refresh each. A change of leader moves the crown without rebuilding the frames.
- **Something extra, now with a little more.**

### Development

- Built the Smart filter twice: once from Blizzard's own grouped filters, which the game checks itself and which therefore keep working in combat, and once for the scanning path older clients use. A client that cannot use the new filters falls back to All rather than hiding anything. Unreadable aura flags count as unset, so the filter shows a debuff rather than hiding it.
- The cast-target line uses the same game calls as the nameplates and hands names and colours straight to the text. In 12.x the game can keep these values hidden from addons, and they still display correctly.
- Traced the raid overlap to the row spacing. It placed each group 12px into the row above, which was harmless until the aura strip arrived in 5.60.0. The 40-player mover now also matches the real frame size.
- New regression tests for the target debuff modes and for the cast target and interrupt flash. Existing tests for the raid layouts and the seasonal extra were extended. Every test was run against the release tree.

### Access and known limits

- Checked offline only; nothing in this release has been confirmed in game yet. Still to check live: Smart on a raid boss in combat and against enemy players, the cast-target name on a casting target, the interrupt flash on the AzeriteUI theme and a class theme, raid rows in a 10- and a 40-player raid, and invites in a large raid. Every check still has to be made on Forever too.

## 5.64.0-JuNNeZ (2026-12-17) - Something Extra

### Highlights

- **Something extra.**

### Access and known limits

- Checked offline; Forever and parts of Retail are not yet confirmed in game.

## 5.63.2-JuNNeZ (2026-12-16) - Full Names and Group Heals on Forever

### Highlights

- **Forever: players show their full name.** The target frame and the unit tooltip showed only a first name, because Forever puts the surname where Retail puts the realm. Both now show first name and surname; the tooltip no longer treats the surname as a realm. Party, raid, focus and boss frames keep first names to stay narrow, and nameplates already had a full-name option.
- **Incoming heals on party and raid frames.** The green incoming-heal overlay could be missing on group frames while the player frame showed it (reported on Forever). The overlay recognised the bar's art by reading its texture path back from the game, and that answer did not always match; each bar now remembers the path it was given.

### Development

- Followed the heal overlay through the whole prediction path and compared it with how other UIs handle it, which pointed at the texture path read-back; the health prediction harness now covers a path in another spelling and a texture that reports only a file ID. The tooltip harness covers the Forever surname, and both new checks fail against the old code.

### Access and known limits

- Validated offline only. Still owed on Forever: a party and raid member's frame while someone heals them, and a player with a surname on the target frame (wide and with Target of Target shown) and in the tooltip. On Retail the target name must still show no realm.
- If group frames still show no incoming heals on Forever, `/azdebug healpred party1` while that member is being healed shows where it stops.

## 5.63.1-JuNNeZ (2026-12-15) - XP Ring and Empty Group Slots

### Highlights

- **The XP ring fills as you gain XP again.** Since 5.55.0 it could lag behind after a kill, a quest or a level-up, because the session XP rate took over the events that refresh the ring. Both now run from the same update, and the XP per hour in the ring's tooltip still works.
- **No more `UnitGUID` error when you change a Unit Frames setting.** With an empty group slot or party pet slot, changing a setting could raise `Functions.lua:1825: bad argument #1 to 'UnitGUID'`. Frames without a unit now skip the power update.
- **The Level art heading has its icon.** The heading under `/az -> Unit Frames -> Player` was the only one without one.

### Development

- A full pass over the offline test harnesses found the XP ring and the missing icon, and brought every harness back to passing: several had fallen behind later changes to the options panel, the nameplate settings and Chattynator.

### Access and known limits

- Validated offline only. Still owed in game: the XP ring after a kill and a level-up, and changing a Unit Frames setting with party pets and empty group slots.

## 5.63.0-JuNNeZ (2026-12-15) - Ticks, Pet Power and Interrupted Casts

### Highlights

- **New on Forever: energy and mana ticks** (`/az -> Unit Frames -> Player -> Show energy and mana ticks`, off by default). A spark climbs the Power Crystal or the Mana Orb and reaches the top when your next energy or mana tick is due. After you spend mana it climbs once in gold over the five-second rule. Ability costs do not reset it, and it hides at full mana and for rage.
- **New: a power bar on the pet frame** (`/az -> Unit Frames -> Pet -> Show pet power`, on by default). A thin bar under the pet's health shows its mana, focus or energy, such as a Warlock imp's mana. On Forever the hunter pet XP bar moves down under it.
- **You can see when your own cast is interrupted.** The player castbar used to hold a stopped cast in its normal colour with the timer frozen, so it looked finished. It now turns red for half a second and reads "Interrupted by" with the name of whoever interrupted you, or just "Interrupted"; a failed cast turns red too.
- **Single-Button Assistant shows the spell it suggests.** With Assisted Highlight off, the icon on our action bars could stay on an old suggestion. It now follows the suggestion within about a fifth of a second.
- **Offline group members grey out reliably.** Party and raid frames, their health and power colour, "Offline" text and range fade now also react to the game's party member enable and disable events, because the usual connection event is unreliable on WoW 12.
- **The extra action button cooldown shows in combat.** AzeriteUI no longer resizes Blizzard's cooldown on the extra action and zone ability buttons; the game only shows that cooldown in combat when no addon has resized it. The countdown numbers stay, and the dark swipe is off so it does not spill over the ring.

### Development

- Went through the unit frames for game answers that WoW 12 and Forever can hide from addons, such as who the leader is, a unit's role, phase, threat, class and GUID, and whether two units are the same. Leader, assistant, role, phase and threat icons, portraits, target and focus outlines, class power, runes, stagger, the extra mana bar, the resting icon, master looter, raid sorting, range fade and the `[group]` tag now treat a hidden answer as "no" or "unknown" instead of raising a Lua error. The checks follow what the current oUF does upstream.
- Compared each fix with other UIs first: DiabolicUI3 for the extra button cooldown, oUF and ElvUI for offline members, ElvUI's regen timing for the ticks, EllesmereUI for the Single-Button Assistant icon and Blizzard's own castbar for interrupts. The tick spark never reads your power, which Forever hides; it times ticks from power update events instead.
- Added offline test harnesses for each change. Each one fails against the previous release and catches deliberate breakages of the fix.

### Access and known limits

- Validated offline only; all of it is still owed in game. The ticks need checking on a Forever rogue or cat and a mana user, the pet power bar on an imp, a hunter pet and a ghoul, and the interrupted text against a mob's interrupt.
- In rated PvP and arena, where the game hides more, some icons and portraits may stay hidden or on their plain fallback rather than show wrong information.
- The interrupted castbar has no glow or shake yet; that waits for AzeriteUI art.

## 5.62.5-JuNNeZ (2026-12-14) - Party Updates and Micro Alerts

### Highlights

- **Party frames no longer stall on group changes.** Joining, zoning in with a group, a role check or a new leader could trip `script ran too long` in `Party.lua`. A burst of group changes now makes one update, spread over two frames, and each party frame's auras are no longer scanned twice.
- **Forever: micro alerts no longer taint the action bars.** AzeriteUI's tutorial cleanup closed every help tip, including Blizzard's "new abilities" alert on the Player Spells button. Closing that alert from addon code tainted state the spellbook reads before it updates the action bars, which could block actions after a new rank or talent. Blizzard now closes its own micro alerts; other tutorial tips are still closed for you.

### Development

- The taint path was rebuilt offline against Blizzard's own micro alert and help tip code in a taint-tracking Lua runtime: with the guard both the timer and the on-show cleanup leave the spellbook update secure, without it four checks fail. The party fix traced the reported stack to the roster events, which ran the secure header pass and every frame's refresh in one script.

### Access and known limits

- Validated offline only. Still owed in game: the party frames fill, sort and move the leader crown as before after a group change, and on Forever no blocked action calls follow a new ability alert and Player Spells.
- Raid frames handle group changes the same way and are unchanged until a report points there.

## 5.62.4-JuNNeZ (2026-12-14) - Dispels You Can Remove

### Highlights

- **Forever: the big debuff icon shows only what you can dispel.** Party, Raid 25 and Raid 40 now pick the dispellable debuff from the cure spells you know, the way Decursive does it. The game checks the debuff type itself, so this holds in combat. Forever's own "can dispel" flag had given Druids Magic debuffs they cannot remove. A Druid sees Curse once Remove Curse is learned and Poison once Cure or Abolish Poison is learned, without a `/reload`.
- **New: Big debuff: boss debuffs only when you can remove them** (`/az -> Group Frames -> Party`, `Raid (25)` and `Raid (40)`, off by default). Boss debuffs normally take the big icon whatever their type, because they are raid mechanics to watch. Turn this on if you only want to see the ones you can remove.
- **The raid aura row clears the corner dots.** The small row under Raid 25 and Raid 40 health bars sits 3px lower.

### Development

- WoW Forever hides aura details from addons during combat and encounters, so an addon cannot read a debuff's type there. The fix hands the type check to Blizzard's own aura display instead: a single dispel slot on the big icon, filtered by the dispel types your known cure spells cover, under the boss debuff so a boss debuff still wins. We compared Decursive, VuhDo and EllesmereUI, which handle Forever dispels the same way, and took the cure spell IDs from VuhDo's Forever table.

### Access and known limits

- Validated offline only; the Forever raid checks are still owed. `/azdebug dispel` (hover a party or raid frame) lists each debuff with its type and boss flag, each cure spell with its in-game name and whether you know it, and what the big icon may show.
- In combat on Forever, the dispel glow and the small aura row still follow the game's own flag, so they can still mark a Magic debuff for a Druid.
- Corner dots already show any spell in their list: "Gift of the Wild, Mark of the Wild" shows whichever is up. With "Only mine" on, only your own casts count.

## 5.62.3-JuNNeZ (2026-12-14) - Party Leader Crown

### Highlights

- **The party leader crown sits centred on top of the role icon.** The assistant marker uses the same placement on portrait-style party frames.

### Access and known limits

- Checked offline. The placement still needs an in-game check after `/reload` and a change of party leader.

## 5.62.2-JuNNeZ (2026-12-13) - Raid Aura Tooltips and Boss Debuffs

### Highlights

- **Hover raid auras for tooltips.** Raid 25 and Raid 40 now show buff and debuff descriptions on hover while clicks pass through to the raid frame. Icons are slightly larger, with the same small countdown font and no suffix on seconds.
- **Large boss debuffs in combat.** Party, Raid 25 and Raid 40 use Blizzard's aura display for boss-flagged debuffs when aura details are restricted. The existing priority-debuff switch controls the large icon.
- **Press and Hold Casting on Forever.** Regular action slots now handle key release so the client can apply its repeat-casting setting to spells such as Claw in Cat Form.

### Access and known limits

- Validated offline. The raid aura tooltips, large boss icon and hold-to-repeat casting still need in-game confirmation. The missing incoming-heal overlay is still under investigation.

### Internal

- `/azdebug healpred` now prints to chat and accepts a unit token, such as `/azdebug healpred raid3`. The opt-in `/aztaint` recorder also captures UI callbacks and recent level-up, spellbook and combat events around a block.

## 5.62.1-JuNNeZ (2026-12-12) - Mind Control on Forever

### Highlights

- **Action bar 1 no longer goes blank during Mind Control on Forever.** Controlling a mob emptied the main bar until the control ended. The bar now keeps your own actions, unless the game provides a page with the mob's actions, in which case it switches to that page. The mob's abilities appear on AzeriteUI's Pet Bar, where you can click them or use their keybinds.
- **No more "action blocked" error from party pets in combat.** On Forever, a player joining the party during combat with **Show party pets** on raised an `ADDON_ACTION_BLOCKED` error for `RegisterForClicks`. The pet frame now waits until combat ends to set up its clicks, as the party frames already do.

### Development

- Compared how Bartender4 and Dominos handle possession on Forever. Bartender4 also falls back to an empty page, and Dominos hides its pet bar during possession, so neither covers both ways Forever can hand out a mob's abilities. AzeriteUI now follows Blizzard's own Forever bar: it stays on the normal page when Mind Control brings no page of its own, or when that page has no actions.
- Added `/azdebug possess`. Run it during Mind Control: it shows which bar the game gives the mob's actions and which page bar 1 is on.
- The action bar test now runs the real page-switching code for each possession case on both clients. Retail behaviour is unchanged.

### Access and known limits

- Checked offline only. Mind Control in and out of combat, the Pet Bar's mob abilities and a party member joining during combat still need in-game confirmation on Forever.

## 5.62.0-JuNNeZ (2026-12-11) - Choose What Raid Frames Show

### Highlights

- **Choose what the 25- and 40-player raid frames show.** Each part now has its own switch: power bar, role icon, name, group number, Dead/Offline text, target outline, raid markers, leader icons, ready check and the resurrect icon, next to the existing aura and debuff switches. Health is always shown. Find them under `/az → Group Frames → Raid Frames (25)` or `(40)`.
- **"Nameplate only" in one click.** The **Nameplate only** button keeps health, power, role, name and group number and turns the rest off. Every part can still be switched back on afterwards, and **Show everything** turns them all on again.
- **Raid groups as rows or columns.** A 20-player raid along the top of a wide screen can now be four rows of five instead of four columns. Pick **Columns**, **Rows** or **Automatic** under `/az → Group Frames → Raid Frames (25)` or `(40)` → **Sorting** → **Group layout**. Automatic keeps the size's usual layout (columns for 25, rows for 40, or the healer preset's).
- **Raid aura timers no longer cover the icon.** The countdown on short buffs such as heal-over-time spells was too large for the small raid icons. It now uses a smaller font, as do the stack counts.

### Development

- The part switches are applied to every raid button, including buttons the game adds to the group later, and a switched-off role icon stays hidden when spec icons refresh.
- The chosen group layout is laid over the size's defaults and any layout preset, so the frames, the `/lock` mover box and the group placement all follow it.
- Found why the small aura text never got smaller: AzeriteUI had no outlined font below size 11, so the smaller sizes the aura code asked for came out empty. Added outlined fonts at sizes 8, 9 and 10 for every client alphabet.
- Extended the raid frame test with the row and column layouts, the healer preset and the mover shape. All new settings are translated into the ten supported languages.

### Access and known limits

- Checked offline only. The switches, both layouts in a real raid, a layout change during combat (applied after combat) and the smaller timer text still need in-game confirmation.
- The 5-player raid frames are unchanged. Blizzard's private boss-mechanic auras are always shown.

## 5.61.0-JuNNeZ (2026-12-10) - Party Pets and Wooden Art to Level 30

### Highlights

- **Party members' pets on the party frames.** Healers asked to see party pets, so each member can now show a small health bar for their pet. Enable it under `/az → Unit Frames → Party → Show party pets` (off by default). Click a pet to target it; right-click opens its menu.
- **Place the pets where you want them, and choose whose pets to show.** Put them below, above, left or right of their owner and nudge them with the X and Y sliders, or drag the **Party Pets** mover in `/lock` or Edit Mode. Untick classes under **Show pets of these classes** to hide, for example, warlock demons you do not plan to heal.
- **The wooden low-level art lasts until level 30.** It used to change at level 10. Set your own level under `/az → Unit Frames → Player → Level art → Wooden art below level`, or choose the player frame art yourself with **Player frame art** (Automatic, Low level (wooden), Mid level or Max level).
- **The party leader crown sits on the role plate.** It sat beside the plate and partly under it. It now sits on the plate's top right edge, above it.

### Development

- Built the pet frames from a secure template inside every party frame, so they follow their owner's unit and appear, disappear and change units in combat without addon code. The template is handed to the party header before it can build any frame. Forever, which has no secure snippets, sets up the pet frames the same way through the group header's insecure path.
- The pet mover measures the party frames rather than the screen, so it stays with the party frames when they move and writes the same values as the sliders.
- Rendered the role plate, role icon and crown at their in-game sizes to find why the crown looked misaligned: it was drawn on a layer below the plate. Three placements were compared before choosing one.
- Added an offline test of the pet placement, the class filter and the mover arithmetic, and extended the level art and options tests.

### Access and known limits

- Checked offline only. Pet frames, the mover, the crown and the level art still need in-game confirmation.
- The class filter is applied out of combat: a member who joins or changes during combat has their pet follow the filter once combat ends.
- The raid frame crown was not changed. Nothing was found offline, so a screenshot is needed.

## 5.60.1-JuNNeZ (2026-12-09) - Corner Spell Lists and Heal Prediction Readout

### Highlights

- **Corner spell lists keep notes you add.** An entry such as `21850 Rank 2 GotW` was refused, and the box emptied after you pressed Return. The leading ID is now kept and the note ignored. A spell name followed by a rank, such as `Rejuvenation (Rank 5)` or `Thorns Rank 6`, is also recognized. Entries that match no spell are still refused. Set the lists under `/az → Group Frames → Group Indicators`.
- **`/aztaint clear`** starts a fresh taint recording without turning the recorder on or off, so a new test begins with an empty report.

### Development

- Added `/azdebug healpred` to find why the incoming-heal overlay is missing on the 25-player raid frames on Forever while party frames show it. Hover a unit frame and run it. It lists each step between the frame and the drawn overlay: whether the element is active, the bar's shape and size, the healing incoming right now (hidden values stay hidden), and whether the overlay is shown and visible. Comparing a raid frame with a party frame during a heal shows where the raid frame stops.
- Reproduced the lost corner list with the real options controls before the fix: the refused entry was not saved, and the box emptied on its next refresh.

### Access and known limits

- Checked offline only. The missing incoming-heal overlay on the 25-player raid frames is not fixed yet; the readout is there to find the cause.

## 5.60.0-JuNNeZ (2026-12-09) - Raid Frame Auras and Forever Fixes

### Highlights

- **Buffs and debuffs on the 25- and 40-player raid frames.** Each member now has a row under the health bar. It shows your own short buffs, such as heal-over-time spells and shields, and dispellable, boss and other debuffs. Before, only the large center debuff appeared. Long raid buffs are left out so that your heals stay visible. Turn the row off under `/az → Group Frames → Raid Frames (25)` or `(40)` → **Show auras**. The icons ignore the mouse, so click-casting on the frames still works.
- **Corner dots recognize every spell rank on Forever.** Forever gives each rank of a spell its own ID, so a corner listing rank 1 of Rejuvenation missed the rank you actually cast. Each spell in a corner list now covers every rank you know, and newly learned ranks are picked up automatically. **Use my class's suggestions** on Forever now fills only spells that exist there.
- **Use surnames for titles on Forever nameplates.** Enable it under `/az → Nameplates → Names` when you use **First name only**. Players whose first name is a title, such as Sir or Doctor, then show their surname.
- **Forever action bars no longer break after opening the spellbook.** AzeriteUI closed Blizzard's micro-menu tips itself, which could block the action bars in combat after the spellbook was opened. The tips are now only made invisible and click-through, and Blizzard closes them itself.
- **More Settings keeps Forever Edit Mode open.** On Forever, choosing **More Settings** from a mover's quick settings opens the full AzeriteUI options above Edit Mode. Save or discard your Edit Mode changes with Blizzard's own buttons.

### Development

- Traced the intermittent Forever action-bar block to its source. `/aztaint on` starts an opt-in recorder that stays on across reloads. It records when Blizzard's action-bar fields first become tainted, and what happened just before. `/aztaint export` opens the report for copying, and `/aztaint off` stops recording. The first captured report pointed at the micro-menu tip handling. An isolated model of Blizzard's real tip and action-bar code confirmed that origin and the fix.
- Prepared the Target castbar for the Retail 12.2 PTR, which restricts how secret timer values may crop textures. Where that restriction applies, the castbar falls back to its native timer texture and keeps its fill direction and spark.
- The raid aura row uses the same client-side aura list as the party and 5-player raid frames, so it keeps updating in combat. Rank matching reads the spellbook, which lists every rank even when the spellbook window hides lower ones.

### Access and known limits

- All changes were checked offline. Placement of the raid aura row, click-casting through it, corner dots with higher ranks, and the Forever action-bar and Edit Mode fixes still need in-game confirmation.
- Corner dots match only the ranks your character knows. To track another healer's ranks with **Only mine** off, add their spell IDs.
- The missing incoming-heal overlay reported on Forever raid frames is still being investigated.

## 5.59.0-JuNNeZ (2026-12-06) - Role Layout Presets

### Highlights

- **Pick a layout for the role you play.** Open `/az → Layout Presets` and choose **Tank**, **Healer**, **Arena** or **Explorer**. Choose **Standard / DPS** to return to your usual layout. Use `/lock` to adjust the active preset's frame positions and links.
- **Switch layouts with your specialization.** Enable **Switch layout by specialization** on the Layout Presets page and assign a layout to each spec on your character. A manual selection lasts until your next spec change when automatic switching is enabled.
- **Try the recommended settings for each preset.** Tank can show Enemy Casts and who loose mobs are attacking. Healer can highlight dispellable debuffs. Arena can turn off Enemy Casts, and Explorer can fade the HUD during quiet moments.
- **Forever Mind Control controls.** AzeriteUI's Pet Bar can show the controlled creature's abilities when the game exposes them as pet actions. Use Blizzard's possession button to end Mind Control.

### Development

- The layouts fit existing frames into pixel-aligned slots. Healer has a horizontal party row and separate arrangements for 25- and 40-player raids. Arena mirrors the ally and enemy columns and keeps the allies in roster order.
- Preset adjustments and mover links are stored separately from Standard. Display changes refit the active layout, and layout switches requested during combat apply after combat.
- Forever uses Blizzard's possession bar for cancellation while AzeriteUI's exit button continues to handle vehicles and mounts. The Pet Bar refreshes as possession changes.

### Access and known limits

- Layout Presets are available with the Azerite HUD. Position the Objectives Tracker through Blizzard Edit Mode. The Arena minimap recommendation applies on Retail.
- Offline checks covered preset geometry, spec changes, combat deferral, group layout and possession visibility. In-game placement, Mind Control abilities and possession cancellation still need confirmation.

## 5.58.0-JuNNeZ (2026-12-04) - Crystal Rail and Battleground Raid Visibility

### Highlights

- **New Crystal Rail skin.** Choose it in **Themes → Personal Resource Display skin** for a violet crystal, brass accents, and a slot between health and power for your class resource when available. Reload to apply the skin.
- **Refined Personal Resource Display art.** Azerite Nameplate has tapered steel ends, Split Rail fills outward from its brass divider, and Combat Focus has a shorter frame with a centered health percentage. Saved Miniature HUD selections move to Azerite Nameplate on reload.
- **Hide AzeriteUI raid frames in battlegrounds.** Enable **Group Frames → Hide raid frames in battlegrounds** to hide all three raid layouts in battlegrounds. Dungeons and raids continue to follow your group-size settings. The switch is off by default.

### Development

- Rebuilt the rails and end fittings around matching fill contours. The fills use material from AzeriteUI's nameplates, player bars, and Tracked Bars. Blizzard's health, power, absorbs, and cost predictions continue to drive the display.
- Raid visibility rechecks the instance when you zone in. If combat lockdown delays a protected visibility change, it applies when combat ends.

### Access and known limits

- Offline checks covered full-fill alignment, end joints, skin migration, and raid visibility transitions. In-game rendering and combat behavior on Retail and Forever still need confirmation.

## 5.57.0-JuNNeZ (2026-12-03) - Personal Resource Display Skins

### Highlights

- **Style the health and resource bars beneath your character.** Under `/az → Themes → Personal Resource Display skin`, choose **Azerite Nameplate**, **Miniature HUD**, **Split Rail** or **Combat Focus**. Blizzard is the default. Your choice is saved per character and applies after `/reload`.
- **Move and preview the display in Blizzard's Edit Mode.** Use **Preview in Edit Mode** on the Themes page, then check **Personal Resource Display** to preview it at its saved position and adjust its layout.
- **Less raid UI work during roster updates.** The Raid / Party panel skips summary updates while folded or hidden and refreshes when reopened. Large raid frames avoid repeating the same layout settings on a single refresh.

### Development

- Split Rail puts health and primary power side by side, with class and alternate resources below. It reconciles layout changes after Blizzard updates the bars and defers restricted geometry until it can safely retry.
- Miniature HUD uses the active theme's cast-bar art when available. Combat Focus shows health as a percentage and falls back to Blizzard's text if the custom readout cannot render. The skins use Blizzard's existing health, power and prediction widgets.
- Raid marker buttons reuse their configuration until the marker mode changes. Group filters still apply while the panel is folded.

### Access and known limits

- Offline checks cover all four skins, Edit Mode preview, combat deferral, raid layout writes and panel refreshes. In-game rendering, PvP behavior and raid stutter measurements are pending on the applicable clients.

## 5.56.2-JuNNeZ (2026-11-30) - Party Aura Refresh

### Highlights

- Party frames refresh their native buff and debuff icons when a member changes range or becomes visible again. This helps auras reappear when the member returns during combat.

### Access and known limits

- The Forever Mark of the Wild investigation is ongoing. After a reload, start `/azdebug auracompare party1` with a nearby, buffed party member and check both comparison icons before pulling. If the normal icon disappears in combat, record both comparison rows before and after `/azdebug auracompare refresh`. Use `/azdebug auracompare off` after combat.
- Offline checks cover the refresh behavior. In-game verification on Retail and Forever is pending.

## 5.56.1-JuNNeZ (2026-11-29) - Static Party Portrait Fit

### Highlights

- Fixed a gap between static party portraits and the inner edge of the round frame. The portrait keeps its lowered center and now fills the ring, including the wider Hunter opening.

## 5.56.0-JuNNeZ (2026-11-29) - Compact Party Auras

### Highlights

- **Fit buffs and debuffs into the same row.** Enable **Compact aura layout** under `/az → Group Frames → Party Frames → Party Aura Row → Layout & Highlighting`. A lone debuff starts next to the frame. Separate rows are the default and keep their saved spacing.
- **Keep the first aura row closer to the party frame.** The starting edge stays in place when you resize icons or change how many fit per row. The growth setting chooses whether rows start below or above the frame.
- **Better portrait fit on round party frames.** Static portraits sit lower in the ring, and the smaller 3D viewport fits behind the foreground casing.

### Development

- Compact mode uses Blizzard's aura layout to pack and wrap visible icons. Existing filters and independent buff and debuff sizes apply. **Auras per row** sets the width from the larger icon size, so more small icons can fit.

### Access and known limits

- Offline checks covered the layout switch, the aura filters and portrait geometry. In-game confirmation of aura updates in combat and the portrait fit is pending on Retail and Forever.

## 5.55.2-JuNNeZ (2026-11-28) - Extra Abilities Mover

### Highlights

- You can move the skinned Extra Action Button again. Open Blizzard's **Edit Mode**, check **Extra Abilities**, drag the highlighted frame, and save.

### Access and known limits

- Offline checks passed. Dragging with an active ability still needs in-game confirmation.

## 5.55.1-JuNNeZ (2026-11-28) - Loot Toast Stacking Fix

### Highlights

- Fixed a UI error that could occur when several loot or reward notifications stacked downward and a toast appeared or expired.

### Access and known limits

- Offline checks cover alerts stacking in both directions on Retail and Forever. In-game confirmation is pending.

## 5.55.0-JuNNeZ (2026-11-27) - Flight Timer and Session XP

### Highlights

- **Track your flight on Forever.** Enable **Show flight timer** under `/az → Info Bar` to see the destination and elapsed time. Once you have completed a route, later flights in the same direction can show an estimate of the time remaining.
- **See how fast you are levelling.** Enable **Show session XP statistics** under `/az → Minimap`. After at least a minute and some XP earned, hover the Azerite XP ring to see XP per hour and the estimated time to your next level. Available on Retail and Forever.
- **Skip merchant automation for a visit.** Hold Shift while opening a merchant to skip automatic junk sales and repairs. You can reopen the merchant normally to use your usual settings. See `/az → Bags`.
- **Copy public guild note drafts.** In `/azguild`, open a member's Guild Actions and choose **Select note to copy**. Paste the draft in Blizzard's guild roster to apply it. Rank changes still use the existing review and confirmation.
- **Find your settings again after enabling a part.** The Info Bar and Retail Mythic+ pages come back when you re-enable their parts through `/az → Interface Parts`.

### Development

- Flight estimates use the last completed trip for each character and direction. Requesting early landing preserves the recorded time. Session XP sampling carries XP gains through a level-up.
- The Info Bar and Mythic+ settings follow the live state of their modules, so a page opened during a stop or start can safely refresh.

### Access and known limits

- The flight timer and session XP statistics are off by default. AzeriteUI's XP ring must be available for the XP tooltip.
- Offline checks cover both clients' options and the new travel, guild and merchant behavior. In-game confirmation remains pending.

## 5.54.0-JuNNeZ (2026-11-26) - Interface Parts and Advanced Settings

### Highlights

- **Choose which parts of AzeriteUI to use.** Open `/az → Interface Parts` for one list of switches, grouped by area. Hover a switch to outline the matching frame when it is visible. Switches shared with another options page edit the same setting, and the page can show which addon a part has stepped aside for.
- **See when a part needs a reload.** The Info Bar and the Mythic+ panel can be turned off immediately out of combat. Switches that need a reload say so. Turning off AzeriteUI's bags or experience and reputation bars restores Blizzard's controls after a reload.
- **Keep everyday options easy to find.** `/az → Settings → Appearance → Show advanced settings` starts off. Turn it on for controls such as aura filters, theme offsets and nameplate threat tuning. Your saved values continue to apply either way. Search can open an advanced setting directly, and **Changed** can still show or revert it.

### Development

- Interface Parts reuses the original options and their profile bindings, so previews, changed markers and reverts refer to the same setting. The live stop paths clean up their own timers and movers, and the Mythic+ panel restores the Blizzard tracker and banner visibility it changed.
- The main options window filters advanced rows at display time. Search, What's New links and mover links can reach them while the switch is off. The mover panel and classic dialogs keep their full controls.

### Access and known limits

- Part availability depends on the client and installed addons. Some switches need a reload, and the Blizzard replacement varies by part.
- The maintainer confirmed the advanced settings switch in game. Interface Parts was checked offline. Live replacement and reload checks remain open on Retail and Forever.

## 5.53.0-JuNNeZ (2026-11-25) - Enemy Casts and Castbar Sparks

### Highlights

- **See what every enemy is casting.** The new **Enemy Casts** list, a movable AzeriteUI castbar per caster, shows the spell and its time, the caster's raid marker, and who the spell is aimed at in their class color. Uninterruptible casts get the spiked casing and a grey fill, a cast aimed at you glows red, and your current target's cast has a gold outline. It lists your target, focus, bosses, arena opponents and every enemy with a nameplate, each once, or only your target. Out of combat, click a cast to target its caster. Turn it on under `/az -> Enemy Casts`; it is off by default.
- **Set it up without waiting for a pull.** In `/lock` and Edit Mode the empty list shows example casts in the same size and spacing as a full one. **Preview casts** sets how many, and the **Preview** switch on the Enemy Casts page shows the examples where the list sits while you change its width, number of casts or direction.
- **Every castbar has a spark.** Focus, party, arena, boss, pet, raid, target of target and the player cast bar, the alternate player frame and the nameplates now draw the spark on the moving edge of the cast, for every spell: casts, channels and empowered casts. Before, only the player and target frames had one, and it could disappear when the game kept the cast's progress hidden.
- **Choose the cast overlay's color.** **Custom castbar overlay color**, with a color and **Opacity**, recolors the cast shown over the health bars of the unit frames at once, also in combat. Off keeps each frame's own color. Find it under `/az -> Unit Frames`.

### Development

- The spark rides the edge of the bar's own fill, so it follows casts whose times the game keeps secret without reading them. One shared helper now gives every castbar the same spark, and the player and target frames fall back to it when no readable percentage exists.
- Enemy Casts was built around the game's protected values: spell names, icons, cast targets, raid markers and interrupt state are handed straight to the display and never read or compared. Clicking uses separate secure buttons that the game itself hides when combat starts, placed over the rows rather than attached to them, so the list keeps updating in combat. The rows reuse the player castbar, nameplate and aura art; the layout was checked against the rendered textures.
- New regression harnesses cover the spark on every bar direction, and the list's sources, order, highlights, protected values, click buttons in and out of combat, previews and default position. Existing castbar, nameplate, options and locale harnesses were updated and pass.

### Access and known limits

- **Clicking a cast to target works out of combat only.** In combat the game lets no addon change what a click targets, and the list re-sorts as casts come and go, so in combat the list is display-only.
- Enemies without a nameplate appear only as your target, focus, a boss or an arena opponent.
- Verified offline only. In-game confirmation on Retail and Forever is still owed for the sparks, the overlay color, and the Enemy Casts list, its clicks and previews.

## 5.52.0-JuNNeZ (2026-11-25) - Previews When Moving Frames

### Highlights

- **See empty frames while you move them.** In `/lock` and Edit Mode, a frame that is empty right now, such as the target frame without a target, party frames when you are alone or the cast bar, shows a faint preview of how it will look in your theme, so you can see whether it fits. Other empty frames show a plain outline. The eye on each frame hides or shows its preview, and the choice is saved per profile. Turn them all off with **Show previews of empty frames** under `/lock -> Moving Frames`.
- **Pick a frame hidden behind another.** Alt-click a frame in `/lock` or Edit Mode to select the next frame under the mouse; Alt-click again to go through the stack. When frames overlap, the selected one says so.
- **Clearer dragging.** The names and coordinates over the frames hide while you drag one, so you can see the frames themselves. A frame you selected earlier no longer stays on top when you select another.
- **The info bar hides with the minimap.** When the minimap is hidden by **Auto-Hide**, the zone, resting and clock line under it goes too and returns with the map.

### Development

- The frame previews reuse the bar tests' theme art, now built on any parent, and check every half second while the movers are open which frames are empty. They only draw over the movers and never touch the real frames, so they are safe in combat; new previews wait until combat ends.
- A new regression harness covers when a frame counts as empty, the eye and the saved choice.

### Access and known limits

- **Forever: Show your layer is removed.** Since a server hotfix on 2026-11-20, Forever hides the layer in creature IDs (each creature reports a different value), so the info bar can no longer read it. A saved setting is ignored.
- Confirmed in game by the maintainer.

## 5.51.0-JuNNeZ (2026-11-24) - More on Name-Only Plates

### Highlights

- **Guild names under player names.** Players shown as names only can show their guild under the name, such as `<Azeroth Guardians>`. Your own guild can be drawn in the guild chat color. Turn on **Show guild names** and **Highlight your own guild** under `/az -> Nameplates -> Friendly -> Friendly Players`; they work when friendly players, or enemy players you cannot attack, are shown as names.
- **Nicknames and friends on nameplates.** **Show nicknames** puts the nickname you gave a player in the Guild Manager (`/azguild`) in place of their name. **Mark your friends** adds a star before players on your friends list or Battle.net friends list. Both are off by default.
- **Health under names when it matters.** **Show health below** adds a thin health bar under a name-only player while their health is under the percentage you choose, also in combat. 0% (the default) never shows it.
- **Target marker size on names.** Plates shown as names only can use their own raid target icon size, set beside Target marker size. 0 keeps the current size.
- **Nickname levels stay current in chat.** A guild member who levelled while out of range no longer shows their old level, like `[37:Saky]` after reaching 39. AzeriteUI now uses the newest level from your guild roster and asks the game to refresh the roster when it reports changes.

### Development

- Guild, friend and health information can be protected by the game. AzeriteUI reads them only when they are readable and otherwise leaves the line, star or bar out. The health bar's visibility is handed to the game as a percentage, as the execute marker does, so it works in combat without reading the value.
- The nameplate regression harness gained checks for guild names, your own guild, nicknames, friend stars, protected names and health, and marker size. The Guild Manager harness gained checks for out-of-date levels and the roster refresh.

### Access and known limits

- In dungeons and raids the game draws friendly nameplates itself, so guild names, nicknames, stars and the health bar do not appear there.
- A level shown on a line already in chat is not changed; the next line shows the new one.
- Verified offline only, on Retail and Forever. In-game confirmation on both clients is still owed, including whether Forever supports the health bar.

## 5.50.2-JuNNeZ (2026-11-24) - Whole Names in Dungeons

### Highlights

- **Your group's full names in dungeons.** A long party or raid member name on the game's friendly nameplates could still end in "..." (for example "Sakuran Featherst..."). AzeriteUI now measures your group's names in the game's own nameplate font and makes the plates wide enough for the longest one, with the realm when you show realm names. The width updates when someone joins or leaves; in combat it waits until combat ends.

### Access and known limits

- Only group members are measured. Friendly NPCs such as follower companions, and players outside your group, still use the previous width. A wider plate also gives enemy plates a wider stacking box.
- Verified offline only, on Retail and Forever; the nameplate regression harness gained checks for long, secret and departing names. Confirmation in a dungeon with a long-named party member is still owed.

## 5.50.1-JuNNeZ (2026-11-23) - Item Compare on Controllers

### Highlights

- **Item compare works without Shift.** AzeriteUI hid the compare tooltips unless Shift was held, even with the game's **Always compare items** setting on. It now follows that setting like the default UI. On a controller, open your backpack's menu and tick **Toggle item compare** to see your equipped gear next to the item you hover. Shift still works as before. Requested by Ranforius.

### Access and known limits

- Verified offline only; the compare-tooltip regression harness gained a case for the setting without Shift. Confirmation with a controller on Forever and with a mouse on Retail is still owed.

## 5.50.0-JuNNeZ (2026-11-22) - Aura Picker, Tank Mana Warning and Clearer Options

### Highlights

- **Choose nameplate auras from a list.** `/az -> Nameplates -> Auras -> Choose auras` opens a window with every debuff you can pick: suggestions for your specialization (Retail) or class with each rank (Forever), group debuffs such as Sunder Armor or Mystic Touch, debuffs seen on your targets, and a searchable list for every class. Tick **Gold** for a gold border or **Only once** to show a debuff once however many players cast it. **Use recommended** fills both lists in one step after asking. Typing spell IDs by hand still works under the closed fold.
- **Tank mana warning.** As a tank in a group, turn on **Warn when your healer runs low on mana** under `/az -> Nameplates -> Enemies -> Threat Roles`. A yellow line shows while a healer is under 50% mana and a red one under 25%, as a reminder to slow down. Choose healers only or every mana user, pick a sound, and try it with Preview. Off by default.
- **A tidier options window.** Pages have clearer names and fewer bands, related pages are merged (Minimap and Info Bar, World Map and Objectives, Menus, Profiles and Sharing), and the Details, Zygor and Total RP 3 skins share a new **AddOn Skins** page. Nameplates is split into five tabs: General, Friendly, Enemies, Auras and Visibility. Old links still land on the right page. The day and night indicator and the top center widgets are now single choices, and "Do not style tooltips" reads **Style tooltips**.
- **Settings shown the right way round.** Sixteen switches, among them 24 Hour Mode, Use Local Time and the Explorer Mode fades, showed the opposite of what they stored, so the default looked changed and Revert saved the wrong value. The mover panel's "More settings" and What's New buttons now also open the right page on non-English clients.
- **AzeriteUI buttons as Masque skins.** With Masque installed, pick **AzeriteUI - Circle**, **Rounded**, **Square** or **Hex**, or a class theme's hex border such as **AzeriteUI Paladin - Hex**, for other addons' buttons.
- **Nameplate names.** Turn on **Use names only for enemy players you cannot attack** under `/az -> Nameplates -> Friendly -> Friendly Players` to show unflagged players of the other faction and their pets as names, like friendly players. Neutral NPCs you cannot attack now show their name in yellow instead of green.
- **Group loot rows.** Each roll button has a single rim, the vote count sits under its button where nothing covers it, and the timer looks like a small player cast bar.

### Development

- The aura picker reads and writes the same two lists as the spell ID fields, so profiles and exports are unchanged. The suggestions were checked spell by spell against the game's own spell tables: all 40 Retail specializations, and every Forever class with its separate rank IDs, where ticking a row adds your highest known rank and unticking removes every rank. Seen debuffs are collected only out of combat, only from you and your pet, and never from protected values.
- Other players' mana is protected in combat, so the warning lines are drawn by handing the game's mana percentage straight to the screen instead of reading it. The sound plays only when the value can be read, usually as combat ends. Without anyone in the Healer role, as on Forever, mana users are watched instead.
- The options window was reorganized from a navigation review: page keys no longer depend on the client language, merged pages keep their settings and saved values, and a new tool renamed about 250 labels to consistent capitalization in all ten languages. Translations were kept or rewritten where wording changed.
- New regression harnesses for the aura picker, the tank mana warning and the Masque skins, and new options checks for page links, moved pages, inverted switches and row order, were each tested by deliberately breaking the code they cover.

### Access and known limits

- Verified offline. The aura picker, tank mana warning, reorganized options pages and nameplate tabs, enemy player names and loot rows still need in-game confirmation on both clients. The Masque skins were confirmed working in game; their fit on other addons' bars is not yet checked in detail.
- If the engine does not make a nameplate for an enemy player you cannot attack, their name is the game's own and this setting cannot reach it.
- On Forever, aura collection now skips nameplate auras that the game protects, which stopped two errors seen out of combat.

## 5.49.0-JuNNeZ (2026-11-21) - Guild Nicknames, Favorites and Note Review

### Highlights

- **Nicknames in tooltips.** A player's tooltip shows the nickname you saved for them. Turn it off under `/az -> Guild & Nicknames -> Nicknames in tooltips`. Names the game protects in combat are left alone.
- **See who is around.** Get a chat line when a favorite person comes online on any character (`/az -> Guild & Nicknames -> Announce favorites coming online`). Guild home counts people inactive for 30 days or more (adjustable under `/az -> Guild & Nicknames`) and opens them as a list. Hovering a person in Members shows their characters, levels, last online, guild note and private note.
- **Clearer guild note review.** Under `/azguild -> Officer tools -> Review guild notes`, groups that already match are counted and hidden, clear suggestions come first, and overlapping mains or free text after a dash are flagged for review. Adding an alt keeps the existing nickname's capitalization. The Character pane now shows the public guild note with an **Edit guild note** shortcut, also for offline members when you may edit their note. **Use suggested note** in Guild actions fills in the note from your links (the nickname for a main, `nickname - alt` for an alt) for you to review.
- **One row per member on Forever.** A member saved both before and after realm names disappeared is listed once. **Merge old realm records** under `/azguild -> Data & sharing -> Backup / Share` folds those old entries into the live characters, with Undo.

### Development

- The Forever duplicate check behind the roster and the merge is now one shared rule, so a record is only merged when the roster would already treat it as the same character. Live values win, the old record only fills gaps, and a preview that has gone stale is refused.
- Favorite alerts compare consecutive rosters and only count a readable change from offline to online, so logins, guild changes and partial rosters announce nobody.
- Group loot and theme texts that were still English, and the new guild texts, are translated in all ten languages.
- The guild regression harnesses gained checks for the merge, tooltips, alerts, inactivity and note suggestions, and a deliberate-breakage pass confirmed they catch the new failure cases.

### Access and known limits

- Verified offline. Tooltip lines, favorite alerts, the inactive list and the Forever merge still need in-game confirmation. Export a backup with private notes before merging old realm records.
- With Total RP 3's tooltip enabled the nickname line goes to the hidden game tooltip and is not visible.

## 5.48.0-JuNNeZ (2026-11-21) - Total RP 3 Skin and Forever Fixes

### Highlights

- **Skin Total RP 3.** With TRP3 loaded, enable **Skin** under `/az -> Themes -> Total RP 3`. The optional skin covers the main window, controls, toolbar, target control, tooltips, and available map scan pins. The choice is saved per character.
- **Recover the guild roster on Forever.** `/azguild` can show members when the game returns an empty realm name. It reconnects saved nicknames and guild history when it can identify a single matching history.
- **Switch themes on Forever without the blocked reload dialog.** Confirm a different theme under `/az -> Themes`, then type `/reload` to apply it. Retail still reloads automatically.
- **Clearer nameplate colours and aura lists.** Neutral NPCs identified by the game use yellow when threat colouring does not take priority. Debuffs on both the highlight and once-only lists show as a single gold-bordered icon. The once-only list supports eight debuffs, and helpful auras keep their normal filtering.
- The optional group loot skin gives roll buttons a gold-toned bevel.

### Development

- The TRP3 skin follows the addon's own navigation and refreshes so reused controls pick up the current art. Tooltip styling preserves relationship colours, and shared dropdowns return to their original appearance when they are no longer being used by TRP3.
- Nameplates now clear hover and soft-target state when removed. Their target fading and widget updates do less repeated work, and a deferred refresh checks that the plate is still active before updating it.

### Access and known limits

- The skin was developed against Total RP 3 3.5.5. TRP3: Extended and roleplay nameplates are outside the skin's scope.
- Verified offline. Live skin rendering, Forever guild and theme behaviour, combat nameplates, and the group loot button art still need in-game confirmation.

## 5.47.2-JuNNeZ (2026-11-21) - Keep Character Settings on Forever

### Highlights

- Forever characters keep their AzeriteUI profile, theme choices and other character settings when the game hides or changes the realm name. AzeriteUI recovers identifiable older settings and keeps newer choices.

### Access and known limits

- The recovery runs when you log in. Older entries with ambiguous ownership stay in SavedVariables. Migration was verified offline with an affected Forever save and still needs in-game confirmation.

## 5.47.1-JuNNeZ (2026-11-20) - Addon List Title

### Highlights

- The addon list now shows Azerite UI 5.47 on Retail and Forever.

## 5.47.0-JuNNeZ (2026-11-20) - Nameplate Controls and Zygor Guide Readability

### Highlights

- Enemy nameplates now stack according to their visible size, including in dungeons with wide friendly names. Under `/az -> Nameplates -> Game settings` you can switch stacking bounds and adjust how quickly plates move apart.
- Under Nameplates -> Fading, dim other enemies while you have a target, enemies while you have no target, or enemies outside your chosen range. Set a minimum opacity or a different plate size for casting enemies.
- Show each enemy's contribution to Mythic+ forces inside its health bar, show who interrupted a cast under Enemy castbars, or enable unit levels beside names under Names.
- Under Nameplates -> Aura filters, choose spells to show only once per plate. Each specialization can also highlight its own list of spells with a gold border.
- Zygor's Field Journal guide now fits the parchment to the scrolling steps and adds wax artwork to coloured rows. Glass uses a translucent panel. Switch between them under `/az -> Themes -> Zygor`.

### Development

- Nameplate aura lists feed the game's own aura filters so it can select spells during combat. Unit levels appear when the game provides a readable level.
- Loot alerts now follow the AzeriteUI mover while Blizzard keeps control of its alert anchoring methods. This addresses a possible source of interference in a Forever party loot report.

### Access and known limits

- Visible-size stacking is enabled by default. The new fading, aura lists, forces and interrupter displays are opt-in. Range accuracy depends on the spells and items available to your character.
- In-game checks are pending for combat nameplates, guide rendering and the reported Forever action-bar errors after a party roll.

## 5.46.0-JuNNeZ (2026-11-20) - Dungeon Nameplates, Zygor Skins and Guild Keys

### Highlights

- **Choose how friendly nameplates look in dungeons, raids and delves.** In these places the game draws friendly nameplates itself. Under `/az -> Nameplates -> Dungeons and raids`, choose Never, Names only (players) or Always with health bars. You can also set their name size, hide your group's pets, totems and guardians there, and give the names AzeriteUI's outline and shadow. Your own game settings come back when you leave.
- **Friendly names are no longer cut short in dungeons.** Long names such as first name plus surname on Forever could end in "...". The game now gets a wider plate there, also when only friendly NPCs are shown, such as follower dungeon companions.
- **Skin Zygor's guide window.** Under `/az -> Themes -> Zygor`, pick Default, Forged, Glass or Field Journal. The choice is saved per character.
- **Open the Guild Manager with J.** Under `/az -> Guild & Nicknames -> Keybindings`, let Blizzard's guild key open the guild overview instead, or set a key of your own. Turning it off gives J back to Blizzard.
- **Guild Manager in your language.** All Guild Manager text is now translated in every supported language, Simplified Chinese included.
- **Clearer member cards.** Character and notes share one draft and one Save button, a character can be saved as its own main, and the guild header has new artwork.

### Development

- Studied how Plater and Platynator handle the game's own friendly nameplates. The game's name-only mode only covers players, so pets and NPCs keep a health bar there. Built on the settings the game does read, and saved the player's values per character so a reload or logout inside an instance does not lose them.
- Added Zygor skin artwork from the approved guide-window mockups. The skins follow Zygor's own header, toolbar and tabs and keep its coloured objective states.
- The guild keys use temporary override bindings, so your saved key bindings are never changed. Changes made in combat apply after combat.

### Access and known limits

- Verified offline on Retail and Forever. Dungeon nameplates, the Zygor skins and the guild keys still need in-game confirmation.
- In dungeons, pets and NPCs always keep the game's health bar; the game offers no names-only setting for them. AzeriteUI's nameplate font uses the game's own typeface, so the font option adds outline and shadow only.
- The dungeon name size also changes AzeriteUI's own plates when "Use Blizzard overall scale" is on.
- The Guild Manager translations other than English have not yet been reviewed by native speakers.

## 5.45.0-JuNNeZ (2026-11-20) - Options, Guild and Loot Navigation

### Highlights

- **Find your way around the Rounded options panel.** The Options and Settings tabs have distinct icons. Supported subheadings and nested tabs now show their own icons, as do the Appearance controls and What's New toggle under Settings.
- **Spot Guild Manager controls at a glance.** Open `/azguild` to see the search icon, icons for the Online and Favorites filters, and distinct icons for officer follow-up and guild note review.
- **Find loot roll controls together.** Under `/az -> Bags -> Group Loot`, find the available roll counts, skin settings and preview. The section title is available in all ten addon languages.

### Development

- Extended the shared icon sheets in Light and Dark. Guild Manager keeps icons drawn for its dark background when the options panel uses Light.

### Access and known limits

- Verified offline. Icon spacing, text fit, and theme switching still need in-game confirmation on Retail and Forever.

## 5.44.1-JuNNeZ (2026-11-20) - Player Aura and Party Layout Fixes

### Highlights

- **Long utility buffs can appear in the player aura row again.** At `/az -> Unit Frames -> Player`, turn off **Use AzeriteUI Stock Behavior** and enable **Show Long Utility Buffs** to allow long and permanent buffs through the duration filter. The other aura filters still apply. Thanks to Boghir for the report.
- **Debuffs no longer register right-click cancellation** in the top-right aura display or the native unit-frame aura rows. Buffs retain their existing right-click behavior. The fallback target aura layout applies debuff-type styling only where appropriate.
- **Party-only Raid 25 and Raid 40 layouts respect their five-player footprint.** With party visibility enabled and all raid sizes disabled, these layouts can use a single column.

### Access and known limits

- Verified offline. Live aura visibility, right-click behavior, and party layouts still need confirmation on Retail and Forever.

## 5.44.0-JuNNeZ (2026-11-19) - Group Loot Rolls and Solo Preview

### Highlights

- **See who rolled on group loot.** Enable **Show group loot roll choices** at `/az -> Bags` for counts on the roll buttons. Hover a button to see who chose it. When Transmog takes the Greed slot, its tooltip also lists Greed voters.
- **Give the loot window an AzeriteUI skin.** Enable **Use AzeriteUI loot roll skin** at `/az -> Bags` and reload. The compact rows use your Options panel's appearance, with an optional **Use active class theme for loot rolls** switch for class-theme frame art.
- **Try and place it solo.** **Preview loot rolls** under Bags opens two sample drops with timers and test votes. Use the **Alerts** mover in `/lock` or Edit Mode to see the stack at its saved position and move it.
- **Forever controller chat settings.** Preserve Blizzard's chat font-size list to address the reported input lock when opening a chat tab's settings with Y.

### Development

- The roll display reads Blizzard's loot history and matches it to visible drops. Counts stay hidden when simultaneous identical drops cannot be distinguished reliably.
- Added offline checks for loot-row reuse, layout preview placement, hover names, the native Forever chat settings path, and Chattynator's guild-tab filtering with nicknames enabled or disabled.

### Access and known limits

- The loot skin and roll counts apply to the mouse-and-keyboard loot window. The separate Forever controller loot window uses Blizzard's layout.
- The maintainer exercised the solo preview on Forever during development. Offline checks cover both supported clients. Real group loot events and the Forever Y-menu fix still need live confirmation.

## 5.43.0-JuNNeZ (2026-11-19) - Clearer Party Bars and Guild Manager Improvements

### Highlights

- **Party cast overlays clear in more cases.** The light casting layer clears when a cast or channel ends, including after zoning and when a party slot changes occupants. A new cast starts with fresh progress. The party overlay also has a fallback for missed empower-stop events when the full hold time is readable.
- **Forever controller XP bar.** Blizzard's extra XP bar stays hidden in native controller mode. XP is still shown on the AzeriteUI minimap ring, and Blizzard's native controller buttons keep their functions.
- **Guild Manager is easier to navigate.** Open it from the cog menu, use `/azguild`, or go to `/az -> Guild & Nicknames`. Sort members by name, rank, level, or last online. The overview counters open filtered lists, and unsaved edits can be saved or discarded before changing members.
- **Apply the Details skin from AzeriteUI.** Go to `/az -> Themes -> Details` to apply AzeriteUI Forged (Preview) to your Details windows. Turning the switch off restores the skin each window used before.

### Development

- Party overlays now clear stale cast state at start, stop, expiry and unit reassignment. Regression tests cover missed stop events, rejected timers and the full empower hold with late cast updates.
- The Guild Manager keeps characters grouped under their main while sorting, preserves drafts when changing pages, and adds shared class and rank dropdowns with clear and reset controls.
- The Details switch uses the meter's own skin selector. Details resets custom appearance settings when changing skins, so the switch asks for confirmation.

### Access and known limits

- Offline checks cover Retail and Forever. In-game checks are still pending for the party overlays, controller XP bar, Guild Manager changes and Details switch.

## 5.42.0-JuNNeZ (2026-11-17) - Guild Manager and Native Controller Support

### Highlights

- **Guild Manager (new).** Open it with `/azguild` or `/az -> Guild & Nicknames -> Open guild overview`. **Guild home** shows the message of the day, guild info, emblem and rank counts. **Members** groups characters into people through main/alt links, with favourites, filters (online, class, rank, missing nickname, unlinked), level-range search, private notes, last-online times and Whisper/Invite for the selected online character; offline members are listed in gray.
- **Guild crafting, history and follow-up.** The Guild Manager also has a searchable directory of your own characters' scanned recipes with a manual lookup of guild members who know a recipe, a history of changes AzeriteUI has seen in ranks, public notes, levels and the guild message, and officer follow-up for trial periods, planned absences and tasks with deadlines.
- **Guild note review, backup, sharing and actions.** Note review suggests main/alt links from public notes and saves nothing until you choose. Back up or import your nickname list, or send it to another online guild member, who reviews it before importing. Edit a public note or rank with permission checks and a confirmation that shows the exact change. Officer notes are never read or stored, and nothing is written to the guild without your confirmation.
- **Nicknames in chat with Chattynator.** Turn on **Chat nicknames** at `/az -> Guild & Nicknames` to show your chosen nickname instead of a character's name. Alts use their main's nickname, and each channel type (guild/officer, group, whisper, other) can show the nickname, nickname (character) or the original name. **Show levels with nicknames** adds the speaker's level. Player links still lead to the real character.
- **Native controller support on Forever.** AzeriteUI now follows Blizzard's selected controller interface automatically. Blizzard's controller bars keep every function (pages, modifiers, stance/possess, pet, radial flyouts, target bars, interact/inspect) and now wear AzeriteUI's backdrop and metal button rings. Toggle the look at `/az -> Action Bars -> Native controller -> AzeriteUI button art`. The target menu on the controller's menu button, the Quest Item Button's own keybinding and AzeriteUI's confirmation dialogs (D-pad, accept, cancel, ConsolePort's cursor) work with the controller too.
- **Keep your party frames with the controller.** With **party targeting** on in Blizzard's controller settings, the D-pad targets party members directly and your AzeriteUI party frames stay. Raids use Blizzard's frames for raid navigation.
- **Use Blizzard's bag controls.** `/az -> Bags -> Use Blizzard's bag controls` leaves Blizzard's bag bar, backpack and expand buttons alone after a reload, for controller navigation or another bag addon. Bag sorting, merchant and loot settings keep working.
- **Quest Item Button tooltip and fading.** Hovering the button shows the item tooltip and quest again, and **Only show on mouseover** at `/az -> Action Bars -> Quest Item Button` fades it until you point at it.
- **Legacy theme: levels and cast name.** Under Legacy, `/az -> Themes -> Show levels` puts levels before player, target and party names (on by default, saved per character). The player frame's cast name now starts at the left of the health bar, as in AzeriteUI 3.
- **Alternate player mana text stays visible.** The crystal's current value now shows while spending, at zero and while regenerating, with the correct range. Thanks to saekyz for the pull request.

### Development

- Built the Guild Manager as its own module with one window: navigation rail, options-style casing, and painted controls reused from AzeriteUI's existing button art. Guild text that the game restricts in combat is read after combat; this fixes a reported blocked-action error. Sharing uses addon whispers in small packets, with strict checks on what is received and a review step before import; private notes, favourites, history and follow-up never leave your computer. Chat nicknames use Chattynator's public interface only.
- Researched Blizzard's Forever controller source and ConsolePort before choosing an approach. The controller's buttons are wired to Blizzard's own bars, so AzeriteUI's bars cannot take over their functions safely. The AzeriteUI look is therefore drawn as extra textures on Blizzard's buttons, which follow every size the game gives them, and nothing in the button press path is touched. Party targeting by D-pad needs no frames, which is why your party frames can stay.
- Replaced Blizzard's popup for AzeriteUI's own questions with an owned confirmation service on Forever, so controller buttons pick an answer without triggering a game action at the same time. A held button cannot approve a newer question, and combat never accepts one.
- Selectively adopted proven parts of saekyz's pull request #7 after checking them against Forever and ConsolePort, and added regression tests for guild data, privacy and combat rules, sharing, crafting, controller ownership, party/raid gating, confirmations and the new button art. New text is translated into all ten languages.

### Access and known limits

- Verified offline; only the first Guild Manager version (overview and chat nicknames) has been confirmed in game. Live testing on Retail and Forever is still owed for the newer guild pages, controller behaviour in and out of combat, confirmations, bag controls, Legacy levels and the mana text.
- The Guild Manager depends on what the server sends: last-online times are rounded, crafting lookups can return nothing, and sharing needs both players online. Chat nicknames require Chattynator.
- In controller mode, Blizzard and Edit Mode decide the bars' layout, scale and button count. Your AzeriteUI bar layouts, fading and button shapes stay saved and come back in keyboard/mouse mode. Raid frames always stay Blizzard's in controller mode. With party targeting off, party frames do too. Changing either mode asks for a reload.
- With ConsolePort's bar module or Bartender4 enabled, that addon keeps the bars and the AzeriteUI button art is not applied.

## 5.41.1-JuNNeZ (2026-11-15) - Target Health Colour Fix in PvP

### Highlights

- **Target health colour fix for battlegrounds.** Secret class colours now go directly to the target preview texture, avoiding the status-bar colour setter implicated in the reported **Object did not allow secret** error. Ordinary target colours retain their existing shading.

### Access and known limits

- Verified offline with the real target colour callback, including mixed secret colour components and switching back to readable colours. Battleground combat and native rendering still need maintainer confirmation.

## 5.41.0-JuNNeZ (2026-11-15) - Separate Party Auras and Per-Bar Controls

### Highlights

- **Separate party buffs and debuffs, with independent sizes.** At `/az -> Group Frames -> Party Frames -> Layout & Highlighting`, use **Buff Size** and **Debuff Size** to resize each type independently. Buffs and debuffs now occupy separate areas below the portrait, with their own wrapping. Existing size choices are preserved when upgrading. Thanks to Neil for the request.
- **Hide the portrait debuff icon while keeping its highlight.** **Show Portrait Debuff Icon**, on the same party-frame page, controls the central priority-debuff icon independently of **Glow Frame For Dispellable Debuffs**. You can keep the coloured health-frame highlight without covering the portrait with an icon.
- **Choose range colouring and count text per action bar.** Each bar at `/az -> Action Bars` now has **Show Range Indicator** and **Show Item and Charge Counts**, both on by default. Turn them off for just the selected bar. Cooldown timers remain visible; unusable-action and low-resource colours still apply when range colouring is off. The count switch controls both item quantities and spell charges.
- **Hover nameplate auras for their description.** Buff and debuff icons on nameplates now accept mouseover and use the configured tooltip anchor. The existing tooltip restrictions still apply when the client hides aura information.
- **Death Knight health-frame fitting update (WIP).** The theme at `/az -> Themes -> Death Knight` receives revised health casings and dedicated target variants, fitted around the different player, target and boss fill shapes. Frame placement and functional fill textures are preserved. This is a preview revision, not approval of the complete theme.

### Development

- Split the party's native aura display into disjoint helpful and harmful containers with separate clipping and sizing. Both follow group-member changes and visibility settings without inspecting secret combat aura data. The scanning fallback also separates the two types; old relative debuff sizes initialize the new independent setting.
- Rebuilt Death Knight health rails from the retained original paintings through bounded resampling, with separate target geometry and matching threat halos. Added checks for gaps around the complete fill contour and at actual 1x/2x draw sizes, alongside source-replay checks that reject erased or substituted artwork. Endcap and complete-theme approval remain separate gates.
- Translated the new controls into all ten supported languages. Offline regressions cover independent sizes, separate aura categories, roster reuse, portrait-icon/highlight independence, per-bar isolation and combat-deferred button updates, alongside the existing options and client checks.

### Access and known limits

- Verified offline only. Party layout, tall or vertically arranged groups, combat rendering, tooltips, bar paging, Legacy/Masque appearance and client taint still need maintainer testing on Retail and Forever. No AI-controlled WoW testing was performed.
- Native party debuffs reserve their own area after the buff area, so they do not jump as buffs appear or disappear. Larger icons or extra rows can require more space between custom-positioned frames.
- Death Knight remains a WIP preview. The revised health rails do not approve the endcaps, cast sockets or full theme, and do not establish live visual acceptance.

## 5.40.0-JuNNeZ (2026-11-14) - Forever Nameplate Combo Points and Binding Repairs

### Highlights

- **Combo points on Forever nameplates.** Rogues and Druids in Cat Form can enable **Show Combo Points** at `/az -> Nameplates -> Visibility`. Small Azerite metal sockets and faceted crystals show each enemy's own points, including enemies you are no longer targeting when Forever supplies their count. Blue crystals mark ordinary points; the fifth lights gold. The option is off by default and specific to Forever.
- **Choose a readable combo-point size.** **Combo point size (%)**, directly below the switch, adjusts the row from 50-300% without a reload. Crystals, sockets and their visibility mask resize together, while names and auras move to leave room. Try 150-200% if the original compact size is too small. The size is saved per profile.
- **Pet and stance hover keybinding support.** `/kb` and Blizzard's Quick Keybind Mode now reach pet and stance buttons. Assigning, replacing and clearing bindings updates their labels, using the game's native pet and stance commands.
- **Target castbar fill and interrupt colours repaired.** The readable-progress fallback follows a native bar instead of resizing already scaled geometry. **Color Entire Target Castbar By State** is available again at `/az -> Unit Frames -> Target`; it uses a fresh readable cast/channel interrupt flag and keeps the normal colour when the game hides that information.

### Development

- Built per-enemy combo-point displays around Forever's target-bound API. Secret counts pass directly to native bars; a fill-driven mask hides empty non-target rows without addon comparisons. Transfers, target changes, form changes, death and recycled nameplates refresh the owning unit's data rather than preserving a stale snapshot.
- Extended offline checks for the actual combo-point module, options and name/aura anchors, including resizing and masked counts. Pet/stance bindings and target casts have focused regression coverage; the repaired full mutation suite now runs through the existing client checks instead of stopping at an outdated nameplate test pattern.
- Moved older complete release entries to `CHANGELOG_ARCHIVE.md`, retaining recent notes in game and updating the archive hint in all ten languages. Both packaging paths now check the release-note length before copying or uploading, preventing the earlier oversized-description failure from recurring.

### Access and known limits

- This release was verified offline. Forever's responses for non-target nameplate tokens, mask rendering, combat behaviour, actual key input and client taint still need maintainer testing; no AI-controlled WoW testing was performed.
- Combo points follow the count the game currently assigns to each mob. If Forever returns zero or withholds a non-target count, AzeriteUI clears it rather than inventing retained points. A secret-zero row can hide its artwork but keeps its small layout reservation, which scales with the selected size.

## 5.39.0-JuNNeZ (2026-11-13) - Clearer Settings, Totems and Combo Points

### Highlights

- **Greyed-out settings explain why.** At `/az -> Tooltips`, `/az -> Explorer Mode` and the affected Unit Frames controls, the help line names the setting or addon that makes a control unavailable. The explanation updates as you change settings and is translated in all ten supported languages.
- **Party dispel filters follow what you can remove.** At `/az -> Group Frames -> Party Frames`, **Only Show Dispellable Debuffs** no longer includes effects that only another group member can dispel on the scanning fallback. Boss and role-marked auras follow the party switches, and role-marked target auras match the native target row.
- **Totem visibility follows Blizzard's combat display.** Secret totem slots use Blizzard's own button visibility to distinguish real timers from empty squares. If another addon stops Blizzard's totem updates, AzeriteUI falls back to the slot's own presence instead of hiding new totems from old data.
- **Forever combo points follow the current target.** Rogue and cat Druid point visibility now uses the same target count as the fills, even when the player's power value disagrees. Clearing the target hides the display, and **Show Full Class Power Out of Combat** still controls full-set visibility at `/az -> Unit Frames -> Class Power`.
- **Details Forged fills and text repaired.** The **AzeriteUI Forged (Preview)** skin in Details' skin selector uses a material and mask that work with native bar progress, removes inherited spec icons, centres its title and gives values more clearance from the right edge. Damage Done shows the primary total; DPS views retain their primary rate.

### Development

- Replaced Forever's player-power visibility curves with target-count-fed masks. Regression checks cover the first layout after reload, target switches, empty slot backings, full-set fading and returning to readable counts without inspecting secret values.
- Compared the totem pool with Blizzard's secure pool implementation and tested the read-only post-hook in Elune. Added fallback checks for addons that unregister Blizzard's updates. This tests a reduced Lua security model rather than the game engine.
- Reworked the Details fill into a source-verified material tile and a separate full-coordinate functional mask. Integration checks run installed Details formatting and row layout code, including skin switching, title dragging and forwarding already formatted secret values unchanged.
- Kept disabled explanations outside the settings tables so the custom panel and both older options dialogs remain compatible. Offline checks cover reason precedence, refresh, translations and the real Retail/Forever option pages.

### Access and known limits

- New totem, combo-point, aura and settings behaviour is verified offline; in-game combat, taint, visuals and click-through still need maintainer confirmation on Retail and Forever.
- Details' repaired fill was confirmed in game during development. The final title placement, primary-value selection, resizing and skin-switching changes still need live review; Forged remains a preview.
- On Forever, lit secret combo points retain a half-opacity dark slot rim; their lit casing and fill remain bright. The complete mutation suite still stops at an unrelated outdated nameplate test pattern; the targeted regressions pass.

## 5.38.0-JuNNeZ (2026-11-13) - Class Themes, Quest Items and Threat Roles

### Highlights

- **Death Knight, Priest and Warlock themes to try.** Choose them at `/az -> Themes` for new health and cast casings, portraits, resource art and matching interface details. Each has its own health and cast ornaments and resource effects. All three ship as WIP previews.
- **A quest item button in AzeriteUI's own style.** At `/az -> Action Bars -> Quest Item Button`, choose tracked quests, zone and distance limits, and whether it borrows the Extra Action Button key. Move it with `/lock` or bind it with `/kb`. It also handles quests without a map position, including Monty's Rat Catcher's Flute. With ExtraQuestButton enabled, choose which addon should own the feature.
- **Healer and DPS threat modes join Tank mode.** `/az -> Nameplates -> Threat roles` offers automatic or manual roles, threat percentages, a warning threshold, group/dungeon/always scope, selectable sounds and optional screen flash, plate pulse and warning text. Tank percentages show the closest group member's threat while you hold a mob, or your own share when recovering it.
- **Let Masque skin the bars, and give Details matching artwork.** With Masque loaded, enable **Let Masque skin the buttons** at `/az -> Action Bars`, then reload to register action, pet and stance bars. In Details' own skin selector, choose **AzeriteUI Forged (Preview)** for the new painted header, angled row casings and faceted class-coloured fills, with quiet toolbar buttons.
- **Quest progress and optional everyday helpers.** Nameplates show objective counts beside the quest marker and can hide the marker when all objectives are done. `/az -> Bags` adds auto sell junk, auto repair with optional guild funds, and fast loot, all off by default. Repair can wait for the junk sale's gold. WoW Forever also gains a layer number on the Info Bar.
- **Fixes for bags, party frames and menus.** Bag slots keep their visibility and placement after swapping bags or dragging items; friendly name-only plates retain raid markers; stale party cast overlays clear. Empty totem squares are removed, Game Menu conflict choices persist, and party aura switches correctly separate your short buffs, raid buffs and dispellable/boss debuffs. Legacy hides player-art options it cannot use, Explorer Mode clarifies overlapping settings, and the XP ring respects the game's XP-bar disable rule.

### Development

- **Built complete class-theme packs and their fitting tools.** The new paintings are registered to native frame geometry, with theme-specific ornaments, tooltip/aura atlas assembly and offline layout checks. Priest and Warlock retain the maintainer's narrowly scoped 10-pixel fit exception; this does not establish live visual approval. Themes now also have navigation icons for their new sections.
- **Kept optional integrations within their owners' systems.** Masque receives registered button groups while AzeriteUI retains bindings and labels. Details keeps its combat data and window positions; the skin supplies painted media, an owned decorative header and masks that keep native fills inside the angled row casings. The quest button updates protected item attributes outside combat and yields its borrowed key to Blizzard's extra action.
- **Expanded regressions around the reported failures.** Offline checks exercise native bag relayout and combat deferral, cast expiry, aura-filter combinations, role detection and secret threat values, merchant sequencing, optional-addon load order and theme layout preservation. The options test stubs now include the addon-title helper used by the quest-button page.

### Access and known limits

- Quest objective counts and the friendly name-only raid-marker repair were confirmed on WoW Forever during development. The remaining changes still need maintainer testing in game on Retail and Forever; offline widgets cannot certify rendering, secure clicks, performance or client taint.
- Details Forged is a selectable artwork preview; assembled fit, skin-switch cleanup and combat rendering still need live confirmation.
- Death Knight remains a preview with failed production fitting/source gates. Priest and Warlock use the exact scoped fitting tolerance recorded during development. All three need complete assembled visual review in game.
- Threat text and alerts stand down when the game hides the required information. Forever's automatic healer detection, tank percentages and alert effects still need live confirmation.
- The layer display is inferred from readable NPC GUIDs outside combat and instances; two different NPCs must agree before it changes. Quest items without a map position are a fallback and are excluded by the zone-only filter. Masque proc highlights retain AzeriteUI's selected button shape.


## 5.37.3-JuNNeZ (2026-11-07) - Druid Mana Crystal on Forever

### Highlights

- **Druids on WoW Forever see their mana in Bear and Cat Form again.** The small secondary mana crystal beside the player power crystal never appeared on Forever. It now shows while you are shapeshifted and your mana is below full, and fades out at full mana, as on Retail. It can still be moved with `/lock` ("Player Secondary Mana Crystal").

### Development

- **Forever's own resource pairs.** The crystal followed Blizzard's list of which resources come with a second mana bar. Forever ships Retail's list (Astral Power, Insanity, Maelstrom), and none of those exist in Forever's classic content, so the crystal was always hidden. On Forever, AzeriteUI now pairs a Druid's Rage and Energy with mana itself. Retail still uses Blizzard's list.

### Access and known limits

- Confirmed in game on Forever in Bear Form, including moving it with `/lock`. Cat Form uses the same path but has not been checked in game yet.


## 5.37.2-JuNNeZ (2026-11-07) - Bag Addon Fixes and Readable Mana Text

### Highlights

- **W2UI's bag button shows again.** With W2UI's **Bag Buttons** module on, its backpack button and bag slots were invisible while AzeriteUI was enabled. AzeriteUI now leaves them to W2UI. AzeriteUI's own bag button (`/az -> Action Bars -> Micro Menu -> Show Bag Button`) still works beside it and opens W2UI's bags. Thanks to Luciful for the report.
- **No more invisible bag tooltips in the lower right.** With BetterBags, Baganator, AdiBags, ArkInventory, Bagnon, Combuctor or W2UI Bags, Blizzard's hidden bag slots still caught the mouse and showed bag tooltips over empty screen. They are now hidden properly.
- **Mana and power values above Lite+ effects.** With a Lite+ orb or crystal effect on (`/az -> Themes`), the effect was drawn over the mana or power value. The numbers now sit on top.

### Development

- **Read from the other addons' newest source.** W2UI 3.0.10 builds its bag bar from Blizzard's own bag bar, backpack button and bag slots, which AzeriteUI had been hiding. AzeriteUI now asks W2UI whether that module is on and stands aside while it is. The other six bag addons were checked the same way: none of them uses Blizzard's bag slots, so hiding the slots costs them nothing.

### Access and known limits

- Checked offline only so far, not yet confirmed in game.


## 5.37.1-JuNNeZ (2026-11-07) - Quick Keybind Mode on AzeriteUI Bars

### Highlights

- **Blizzard's Quick Keybind Mode works on AzeriteUI's action bars.** Open it from the Game Menu at `Options -> Keybindings -> Quick Keybind Mode`, hover one of our action buttons and press a key, mouse button or mouse wheel to bind it. Escape clears the button's binding. Blizzard's **Okay** keeps the new bindings and **Cancel** undoes them, as for Blizzard's own bars. Before, hovering our buttons in this mode did nothing.

### Development

- **Built on the binding tool the bars already use.** Blizzard's mode only reacts to Blizzard-built buttons, and wiring our buttons into it directly would let addon code interfere with Blizzard's keybinding and settings windows. Instead, while Blizzard's window is open, AzeriteUI runs the same binding mode as `/kb`, without its own window, and gives it the key pressed over our buttons first. Blizzard's windows are left untouched.

### Access and known limits

- Covers action bars 1-8. The pet and stance bars are not covered yet. They also cannot be bound with `/kb`, so use the game's Keybindings list for those.
- Checked offline only so far, not yet confirmed in game.


## 5.37.0-JuNNeZ (2026-11-07) - Tank Tools and Friendly NPC Names

### Highlights

- **Names only for friendly NPCs, with their title.** Turn on **Use names only for friendly NPCs** at `/az -> Nameplates -> Friendly NPCs` and friendly NPC nameplates show just their name in green, without a health bar. **Show NPC titles** (on by default) adds the line under the name, such as `<Innkeeper>` or `<Flight Master>`. The name size follows the friendly name size sliders under Friendly Players.
- **Tank mode for nameplates.** While you tank, threat colours mean something for a tank: mobs you hold stay calm, a mob about to be pulled from you warns, a mob someone else has stands out, and a mob held by another tank has its own blue. A mob you do not hold shows the name of the player it is attacking under its health bar, and an optional sound warns you when you lose a mob to someone who is not a tank. By default it turns on in a group when you have the Tank role or a tank specialization, or are in Bear Form, Dire Bear Form or Defensive Stance. Settings are at `/az -> Nameplates -> Tank mode`.
- **Threat percent on the target frame.** In a group, your threat on the target shows beside its name: 100% while you are tanking it, otherwise your share of the tank's threat. Switch it at `/az -> Unit Frames -> Target -> Show Threat Percent`.
- **Class colours for player nameplates, now with switches.** **Class colors for enemy players** (on, as before) and **Class colors for friendly players** (new, off) are at `/az -> Nameplates -> Colors`. Players whose class the game hides in PvP are now class coloured too, on nameplates and on the target, focus, target of target, party and raid frames.
- **Stance bar: one click, one form.** Clicking a form on the stance bar could enter it and leave it again straight away, because the click cast on both press and release. It now casts once, for clicks and for stance keybinds. Thanks to mariuschiarel for the report.
- **Import: Accept works after pasting.** At `/az -> Export & Import`, the Accept button stayed disabled after you pasted a settings string. It now enables a moment after you paste.

### Development

- **Threat read the way the game allows.** Tank mode and the threat percent read the game's threat and role answers, which can be secret values in restricted content. Each answer is checked before it is used, and the features simply stand down when the game hides them, falling back to the plain threat colours. The offline tests feed them hidden threat, hidden roles and hidden names to prove nothing breaks.
- **Hidden PvP classes, done as other nameplate addons do.** When the game hides a player's class, AzeriteUI now hands it to the game's own class colour lookup instead of giving up, the same approach Plater and Platynator use. The bundled unit frame library got the same fix that upstream oUF made. Hidden classes therefore get Blizzard's class colours, a slightly different shade from AzeriteUI's.
- **NPC titles come from the tooltip.** No game function returns an NPC's title, so it is read from the second line of the NPC's tooltip, skipping the level line, and remembered per NPC for the session.

### Access and known limits

- **Confirmed in game on WoW Forever:** names only for friendly NPCs and their titles. Not yet checked on Retail.
- **Checked offline only:** tank mode, threat percent, the class colour switches and hidden PvP classes, the stance bar fix and the Import fix.
- Tank mode, mob target names and threat percent stay off where the game keeps threat information secret.
- In dungeons and raids the game draws friendly nameplates itself, so names only for friendly NPCs does not apply there.
- Name-only NPCs do not show the quest marker, as with name-only players.


## 5.36.0-JuNNeZ (2026-11-06) - Hex Buttons and Lite+ for Every Class

### Highlights

- **Hex action buttons.** A new **Hex** choice joins Circle, Rounded and Square under `/az -> Action Bars -> Action Bar N -> Button Shape`, on the pet and stance bars, and for extra buttons under Extra Button Shape. Each class theme has its own painted hex rim (Hunter wood, Mage obsidian, Paladin silver and gold, Druid bark, Warrior leather, Rogue steel, Shaman copper), and the plain theme has dark gunmetal. Reload after choosing it. Circle stays the default, and Legacy ignores the shape.
- **Lite+ crystal and orb effects for every class (WIP).** New animated materials at `/az -> Themes -> Lite+`, three per class: Warrior (Forge, Valarjar, Battleheart), Rogue (Venom, Shadow, Nightblood), Shaman (Tides, Magma, Storm), Death Knight, Demon Hunter, Priest, Warlock, Monk and Evoker. Hunter now has a crystal effect, Mage has an orb effect, and Druid's Wildheart, Moonvein and Dreamsap also work on the orb. Each one has its own strength slider for the crystal and the orb, and they react to moving, mounting and combat.
- **Legacy: the mana bar no longer disappears in combat.** Under the Legacy HUD, the player's mana bar vanished as soon as combat started and often stayed gone afterwards. It now stays visible. This affected every mana user, on Retail and Forever. Thanks to Kgaa316 for the report.
- **Empty action slots show while you drag an action off a bar.** With Show empty buttons off, the empty slots appeared when you dragged a spell out of the spellbook, but not when you picked an action up off a bar. Now they appear for both.
- **WoW Forever fixes.** Right-clicking the minimap no longer raises an error, and its tracking menu opens again. Class power click-through should now let clicks pass through even when a click-casting addon such as Clique turns the mouse back on.
- **TacoTip tooltips: no second border.** With TacoTip enabled, a grey inner border sat inside our tooltip border and squeezed the health bar. It is hidden while AzeriteUI styles the tooltip and comes back when you turn our styling off. Our health bar texture is kept as well.

### Development

- **Original hex artwork, painted to one shared size.** The rims were painted for this release around a mathematical hex guide, with each class theme's existing materials as references. They are not taken from another skin. Every rim was then measured to the same height and a border thickness within about one pixel, and the build fails before replacing any art that misses those limits. Icon size was reduced after feedback that the first version looked too zoomed in.
- **A shared engine for the new Lite+ materials.** One provider drives all the new class materials. It draws inside the game's own resource fill and mask, so it never reads your power values, and it follows secret combat values without breaking. Effects that are hidden or set to zero stop updating entirely. Previews of each effect were rendered from the real Lua code at full, half and empty resource before shipping.
- **Root causes, not workarounds.** The Legacy fix stops a layering change meant for the Azerite orb from running under Legacy. The empty-slot fix asks the action button library whether a drag is in progress before hiding a slot. The Forever minimap fix gives our hidden tracking button the parts Forever's updated Blizzard code now expects.

### Access and known limits

- **All of this is checked offline only.** Hex buttons, the new Lite+ effects and the fixes still need to be confirmed in game on Retail and Forever.
- **The new Lite+ effects are previews (WIP)** and may still be repainted. Hex rims are painted separately per theme, so light and reflections differ slightly between them.
- The class power click-through cause on Forever is not yet proven in game. If clicks are still caught, please send a `/fstack` screenshot.


## 5.35.1-JuNNeZ (2026-10-31) - Blizzard Raid Bar Stays Hidden

### Highlights

- **Blizzard's raid bar stays hidden when you turn it off.** With **Show Blizzard Raid Bar** off at `/az -> Group Frames`, the bar could come back on every map change while your group was listed in the Premade Group Finder, until you switched the option on and off again. It now stays hidden, and the option is the only thing that decides. Thanks to Luciful for the report.

### Access and known limits

- If the game shows the bar during combat, it stays visible until combat ends, because it cannot be hidden safely before then.
- Checked offline only so far, not yet confirmed in game.


## 5.35.0-JuNNeZ (2026-10-31) - Raid Panel, Rogue and Shaman

### Highlights

- **A raid and party panel of AzeriteUI's own.** It shows member and role counts, raid group filters for AzeriteUI's large raid frames, target and ground markers, ready check, role check, a 10-second countdown, all assist, party/raid conversion, difficulty and ping permission menus, and leave buttons. It is on by default for grouped players, sits folded out at the left edge and moves with `/lock`. Settings are at `/az -> Group Frames -> Raid / Party panel`; `/azraidtools` previews it. Actions you have no rights for are disabled. Thanks to Luciful for the request.
- **Target markers lite: a small separate marker bar.** Off by default, and it works with the full panel switched off. Choose which markers it shows and in what order, as a row, a column or two rows. Left-click sets a marker, Shift-click sets a ground marker and the clear button removes all target markers, or all ground markers with Shift. Settings are at `/az -> Group Frames -> Target markers lite`; `/azmarkerlite` previews it once enabled.
- **Rogue theme (WIP): Venom & Steel.** Choose it at `/az -> Themes` or with `/azrogue on`. Health endcaps are Twin Guard, Serrated, Venom Vial or None, with a separate Venom Vial or None choice for the cast bar.
- **Shaman theme (WIP).** Choose it at `/az -> Themes` or with `/azshaman on`. Health endcaps are Maelstrom, Tides, Lava Totem or None, with a separate Ancestral Totem or None choice for the cast bar.
- **Something extra.**

### Development

- **The raid panel keeps Blizzard's panel out of it.** Markers use the game's own secure button actions, with no custom secure code and no changes to Blizzard's raid panel. Changes made in combat wait until it ends, and group administration is never replayed automatically. New steel and gold panel artwork was painted to match the toolbar, and all ten languages are translated.
- **Theme work focused on fit.** Both themes went through repeated in-game review and repainting of their casings, buttons and crystal holders, and the shared art checks now also verify source images and how crystal casings seat. Both also work with Lite+ crystal and orb mixes.
- **Crystal and orb casings stay in front.** Live testing showed the game lowering these casings during resource updates, so they now return to the correct layer afterwards, waiting for combat to end if needed.

### Access and known limits

- **Rogue and Shaman are unfinished previews.** Rogue's art still fails our own fit checks and its latest repair has not yet been seen in game. Some Shaman endcaps are earlier paintings that were never approved as final. Expect visible seams and further repainting.
- **The raid panel's look has had in-game review, but real marker clicks, administration actions and taint checks are not yet confirmed in game.** Target markers lite and everything on WoW Forever have been checked offline only.
- If you prefer Blizzard's own tools, switch the panel off on its options page.


## 5.34.1-JuNNeZ (2026-10-25) - More Consistent Tooltip Borders

### Highlights

- **More addon tooltips use the AzeriteUI border**, including world-map icon tooltips that use Blizzard's shared tooltip styling. Previously, only a fixed list of known tooltips received the skin. Thanks to Luciful for the report.

### Development

- **Broader coverage with exceptions for sensitive frames.** Compared other UIs' approaches before extending the existing styling hook. Embedded tooltips, forbidden frames and dropdown menus remain excluded. Offline tests cover addon tooltips appearing later, theme changes and restoring their original border when AzeriteUI tooltip styling is switched off.

### Access and known limits

- **Checked offline only; in-game rendering and taint checks on Retail and Forever are still needed.** Addons that draw their own tooltips without Blizzard's shared styling may still need separate support. MapNotes coverage has not yet been confirmed in game.


## 5.34.0-JuNNeZ (2026-10-24) - Hide the Activity Button

### Highlights

- **WoW Forever, China realms: hide the Activity button on the minimap.** The clock button on the left of the minimap (活动) opens Blizzard's event web page. Tick `/az -> Minimap -> Hide Activity Button` to remove it; untick it to bring it back where it was. It is off by default and only listed on the China client. Thanks to Dcryfm for the request and the /fstack.

### Development

- **Built from Blizzard's own code and other UIs.** Forever's minimap code shows the button only while there is an event link, which in practice means the China realms. ElvUI, QUI, EKMinimap, RealUI and EllesmereUI were checked first; AzeriteUI hides it the way ElvUI does, by moving it into a hidden frame, so Blizzard showing it again for a new event does not bring it back. A new offline test covers hiding, restoring, other regions and combat.

### Access and known limits

- **China realms on WoW Forever only.** The same hiding was confirmed in game on a China client with a one-line test command; the switch itself has not yet been tried there.


## 5.33.0-JuNNeZ (2026-10-24) - Hide the Day and Night Indicator

### Highlights

- **WoW Forever: hide the day and night icon on the minimap.** Until now, turning off `/az -> Minimap -> Day and Night Indicator` only swapped AzeriteUI's icon for Blizzard's. The new `/az -> Minimap -> Hide Day and Night Indicator` removes both, so the minimap ring stays clear. It is off by default, and the Day and Night Indicator switch is greyed out while the icon is hidden.

### Development

- **Hidden without breaking Blizzard's icon.** Blizzard's own indicator is made invisible rather than removed, so Edit Mode and the day/night change keep working underneath, and switching the option off brings back whichever icon you had chosen. The offline test for the indicator now covers hiding, including when the game cannot say whether it is day or night.

### Access and known limits

- **Forever only**, as Retail has no day and night cycle. Checked offline only; not yet confirmed in game.
- The switch is on the Minimap options page only, not in the frame settings that open when you click the minimap in `/lock`.


## 5.32.2-JuNNeZ (2026-10-24) - World Map Without Blocked Actions

### Highlights

- **No more "AzeriteUI tried to call a protected function" when you open the world map in combat.** AzeriteUI centres the large world map. With some addon combinations the game protects the map during combat and blocks that move. AzeriteUI now leaves the map where the game puts it, near the top of the screen, and centres it when combat ends. Without such an addon nothing changes, and the map still centres in combat. Thanks to the player who sent the BugGrabber report.
- **Turning the World Map option on or off no longer shrinks the open map twice.**

### Development

- **Every map move and resize checked, not only the one in the report.** Opening, maximizing, minimizing with the quest log, changing the UI scale and switching the option on or off all wait out combat when the map is protected, then apply what they skipped. A resize of an open map waits until the map closes, so the map is never drawn at the wrong size.
- **A new offline test** loads the real module against a world map that follows Blizzard's own code for opening, maximizing and closing, and fails whenever a call would be blocked in combat.

### Access and known limits

- **Checked offline only.** The fix has not yet been confirmed in game. Which addon protects the map in combat is still unknown.


## 5.32.1-JuNNeZ (2026-10-24) - Queue Eye Without Blocked Actions

### Highlights

- **No more "AzeriteUI tried to call a protected function" from the queue eye.** While you were in a queue, a change of action bar in combat (a vehicle, a quest or encounter bar, a form change) made Blizzard move the queue eye, and AzeriteUI's attempt to put it straight back on the minimap was blocked. It now waits until combat ends, so for the rest of that fight the eye can sit where Blizzard put it, near the bottom right of the screen. Thanks to the player who sent the BugGrabber report.

### Development

- **Compared with other UIs first.** ElvUI, FeelUI, GW2 UI, DiabolicUI, Bartender4 and Dominos all move the queue eye too, and none of them waits out combat. From ElvUI we took the check that skips the move when the eye is already in place.

### Access and known limits

- **Checked offline only.** The fix has not yet been confirmed in game.


## 5.32.0-JuNNeZ (2026-10-23) - Object Names Your Way, NPC Plates on the V Keys, and a Forever Sweep

### Highlights

- **Show object names, if you want them.** Since 5.31.4, gathering nodes, chests and other objects only show a name when the game's own settings ask for one, which usually means never. If you liked having them, `/az -> Nameplates -> Visibility -> Show object names` brings them back on mouseover, as your interact target or as your target. It is off by default.
- **Friendly NPC plates can follow the V keys.** On Retail and WoW Forever, Shift+V and Ctrl+V only switch friendly *player* plates, so vendors and quest givers stayed up. Tick `/az -> Nameplates -> Game settings -> Friendly NPCs follow Friendly players` and the NPC plates switch with them, as they do on Mists of Pandaria Classic. V (enemies) is unchanged.
- **WoW Forever: object names really are hidden now.** On Forever, 5.31.4 still named every object, because the "always show names" setting was applied to objects there, which the default plates never do. Thanks to Dcryfm and Luciful for the reports and readouts.
- **WoW Forever: totem timers.** Shamans and anyone with totem-slot summons get the totem row above the cast bar with countdowns, as on Retail. Forever's own totem bar only casts totems and never showed their time left.
- **WoW Forever: crowd control and roots on auras.** Polymorph, Sap, Fear, Entangling Roots, Shackle Undead, interrupts, immunities and the rest are now recognised by the ranks Forever actually uses, including Forever's new spells such as Chastise, Confounding Flash, Counterattack and the spider pet's Web.
- **Smaller fixes on both clients.** On Forever, the execute marker waits until you have learned Execute or Hammer of Wrath, and the Retail-only "Show while skyriding" bar option is gone. On both clients, the minimap's tracking button is styled again, Bartender4 keeps its queue eye, and Blizzard's alternate power bar (used by some encounters and quests) no longer risks missing its first appearance after login.

### Development

- **A sweep for one kind of mistake.** The object-name bug came from a flag that means "the modern engine" (true on Retail and Forever) being used as "Retail only". Every place in the addon that checks which client it runs on was reviewed against Blizzard's own Retail and Forever interface code, and each claimed problem was checked again by hand before fixing. That found the missing Forever totems, the skyriding option and a minimap override that had quietly replaced the real one. It also made Forever detection fall back on Forever's own project ID, not only the TOC marker.
- **Forever spell data from Forever itself.** The aura lists and execute ranks were checked against Forever's own game tables (spells, spell effects and what each class can learn), not Classic Era lists or memory. That showed that Forever adds new class spells and lacks a few Classic ones, and that Forever's Shadow Word: Death has no health limit, so it is not an execute.
- **Tests that run as Forever.** Several offline tests had been "pretending" to be Forever with flags the real client never has, so they passed while the bugs were there. They now use Forever's real flags, and the options tests can run as either client. New tests cover the aura lists and execute ranks per client.

### Access and known limits

- **Confirmed in game on the WoW Forever stress test:** hidden object names, Show object names, and Friendly NPCs follow Friendly players with the V keys.
- **Checked offline only:** Forever totem timers (and whether they overlap Forever's own totem bar), crowd control on Forever auras, the Forever execute marker, the minimap tracking button and Bartender4 queue eye, and the alternate power bar after login.

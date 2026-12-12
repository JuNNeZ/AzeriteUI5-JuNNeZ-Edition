# Ember Tales

Ember Tales is a local storytelling addon for World of Warcraft: Forever.
Its hundred and four stories are written in English for a long-lived kaldorei druid who has
listened to people on both sides of a war.

## Telling a story

1. Place the `EmberTales` folder directly in `_forever_/Interface/AddOns/`.
   Enable Ember Tales in the AddOns list and enter the world or run `/reload`.
2. Open `/tale` and click **Library** to choose a **Story** and a **Point of view**.
   The library shows a short description and the estimated reading time to the
   first stopping point. **I was there**
   assumes the druid was present. **I heard a tale** tells someone else's
   account. **I put it together** follows the clues he noticed and the
   questions they left him with.
   The **Road adventures** in the story dropdown start in **I was there** and
   follow errands the druid picked up while travelling. **Personal memories**
   collects his childhood and early druid training.
3. Click **Rehearse next**. The reading pause depends on the line's length,
   punctuation, and whether it was an emote. The bar shows time left. At zero, the next button is ready.
   Under **...**, use **Auto rehearsal** to let private rehearsal advance on its own.
   It waits while you pause, type an interlude or open either dropdown.
4. After the Hyjal line introducing the orc, click **Pause** and hover over
   **The orc's name** to preview the answer. Click it to use the answer, or type
   **Add your own reply**, write an interlude, choose **Say** or **Emote**, and click
   **Rehearse reply** or **Send reply**. An interlude leaves the
   next story line in place and gives the audience time to read the response.
5. Click **Resume**, wait for the pause to finish, and send the next line.
   Closing the window holds your place and the remaining pause.
6. Switch to **Live chat** to use `/say` and `/emote` with nearby players.
   Click **Send next** or assign **Tell next Ember Tales line** in WoW's Keybindings
   under **Ember Tales**. Outdoor speech requires a player input per line.
   The next live line is bookmarked per story, point of view and character
   across reloads. **Start over** resets the selected version in the current mode.
7. Open **...** and click **Leave the fire** for a farewell. In Live chat it says the
   line and closes the window. In Rehearsal it shows the line privately and
   leaves the window open.

## Character history

Use **Known only** in the Library to find stories with a link to this character's
progress. The library shows the matching quest, visited zone or defeated dungeon
boss. The point-of-view picker offers a suggested voice, and you can select any
voice yourself. A new story starts in the suggested voice. An existing selection
and its bookmark stay in place when the recommendation changes.

The addon checks completed quests and explored maps where the client has records.
Boss defeats are recorded while Ember Tales is enabled. A boss defeat is
evidence of a visit, and the matching quest is what can suggest the firsthand
version of a specific tale. For example, visiting Stratholme supports a tale
the druid heard, while handing in **Of Love and Family** supports the account
of returning the portrait. The personal scenes are still roleplay.

Character history is saved locally per character. Story associations are
maintained in StoryKnowledge.lua.

## Story modes and karaoke

The **Stories** setting in **...** switches between **Know everything** and
**Immersive**. Know everything opens the library to all voices. Immersive
requires a matching quest, zone or dungeon encounter and reserves **I was there**
for stories with a matching firsthand quest. A locked selection keeps its
bookmark. Select a known story or the suggested voice to continue.
You can also switch with `/tale mode immersive` and `/tale mode all`.

If your character completed the dungeons and their quests through The Drowned
City, turn on **… → Drowned City cleared**. Look for **Dungeon memories** in the
story picker, or search for a dungeon by name. The confirmation is saved per
character and applies to the 17 stories in this collection, including the four
Scarlet Monastery wings. A completed story quest can also unlock its memory
individually. Each story has **Round off** and **Tell more** endings.

Use **… → Scan history** or `/tale scan` to check this character's completed
story quests against WoW's API. If **Forever Dungeon Journal** is loaded, the
scan also reads completed runs from its character log. Every dungeon and wing
in the collection has an **I was there · Run** script for a completed run or its
tracked final encounter. Quests open their own first-person memories. Immersive
checks Alliance or Horde before offering a faction-specific quest. The
**Drowned City cleared** confirmation still unlocks run stories and compatible
original quest memories. The additional faction scripts check their own
quest turn-ins.

**… → Story voice** switches between **Character** and **Neutral**. Character
uses your faction where it changes the context, and race and class add short
observations to the dungeon run text. Neutral tells the same events without
those observations. The setting is per character and both use the same
bookmarks and endings.

The Library shows what the character knows from quests, runs, reading or manual
confirmation. **Suggested story** favours a relevant run from the last
30 minutes, then a known story near your present zone. It opens at the saved
position for that point of view.

Reach the final page of **The Scourge of Lordaeron** or **The Third Troll
Legend** to unlock its **I read it** perspective. These two titles are matched
in English. Ember Tales remembers the matched title on the character after the
book is opened in game. Open a previously read book again to register it.

**Karaoke** highlights the latest spoken line word by word during the reading
pause. The timing follows Ember Tales' pace, Pause and Resume. It is a local
reading guide for text you have already sent or rehearsed.

## Appearance

Open **...** and use **Theme** to choose **Hearthbound**, **Moonlit Grove**,
**Lanternwake**, **Folio** or **Classic**. The illustration, casing and controls change
immediately. The selection is saved per character.

Folio follows DialogueUI's Brown or Dark theme when DialogueUI is loaded. It uses
the installed addon's frames, controls and fonts. Reopen Ember Tales after
changing DialogueUI's theme. Folio uses its own parchment and bindings when
DialogueUI is unavailable. The three
illustrated themes have animated 3D art in the header. **Motion**
in the same menu switches between the animated scene and its still pose.
The setting is saved per character. The scenes animate while the window is open.

You can also use `/tale theme hearthbound`, `/tale theme moonlit`,
`/tale theme lanternwake`, `/tale theme folio` or `/tale theme classic`.

## Waiting for a boat or telling stories elsewhere

Click **By the fire** to switch to **Away from the fire**. The same story
continues from your current line, with gestures and endings adapted for a
dock, roadside stop, or other gathering. Fires that belong to the events of
the story still appear in the telling. **Read script** previews the selected
wording, **Ask the group** offers the audience question, and **Say goodbye**
chooses a farewell suited to the setting. Click **Away from the fire** to
switch back. Ember Tales remembers your setting per character across reloads.

## Finding a story and setting the pace

**Offer stories** prepares up to three stories you can tell in the current
mode. It favours a relevant story and your favourites when available.
In **Live chat**, click **Ask nearby** to mention the stories in `/say`.
Listeners can answer in `/say` with a topic, a title, or a phrase such as
“the one about the bandanas.” Numbers still work. A new choice from the
same listener replaces their previous vote. The counts are visible in Ember
Tales. Click any story to open it at its bookmark, then use **Send next** to
start telling. **Rehearse offer** shows the prompt locally.

The offer reads WoW's normal nearby chat events and works alongside
Chattynator. It listens for replies during the offer even when **Chat hints**
is off. Closing the offer discards the votes.

## Write and share stories

Open **… → Story Builder** or type `/tale builder`. Enter a title and add at
least one line in **Story**, **Round off**, and **Tell more**. Each line is one
manual turn. Write speech as plain text and actions as `/emote` lines. Saved
stories appear under **Player stories**. Use **Edit saved story** in the builder
to edit them. Changing a script resets that story's bookmark.

**Share draft** prepares text to copy. On the **Share** tab, **Export current
story** exports the selected perspective's main script and both endings.
Paste the full text into **Share** on the receiving character, choose **Load
pasted story**, review it, and save. Imported stories start with **Known: No**.
Set **Known: Yes** if the character can tell the story in Immersive. The
transfer carries the title, speech, and actions. Bookmarks, quest evidence,
alternate perspectives and audience replies stay with the original.

Type in **Find** to filter the story dropdown by title, region, or section.
Press Enter to select a single result or open the filtered list. **Save
favourite** marks the current story, and **Favourites only** narrows the same
list. Favourites are saved per character. **Pick for me** chooses another
story from the current filtered list, so it also works with your favourites.
It opens the selected story at its bookmark.

## Stories you've told

A story counts as told when you finish it in **Live chat**, including the
**Round off** or **Tell more** ending. Rehearsals never count. The Library shows
**Told once** or **Told 3 times** under the reading time. **Pick for me** chooses
stories this character hasn't told yet. Once every story in the current list has
been told, it picks from the ones told the fewest times, so the repertoire keeps
rotating. **Offer stories** does the same within your favourites and the rest. **Start over** keeps the count.
Type `/tale told` for a summary: how many stories this character has told
and which one was most recent. The log is saved per character.

When you close an offer you asked in **Live chat**, Ember Tales keeps the
audience's votes: how many votes each story got, how often it was offered and
how often it won outright (a tie has no winner). The Library shows **5 audience
votes** beside the told count, and `/tale told` lists the three audience
favourites. Your own replies, rehearsed offers and offers you never asked
don't count.

## Night fables

From 20:00 to 05:00 by the realm clock (the game's own day and night), the
druid reaches for a nursery tale. **Pick for me** turns into **Night fable** and
chooses one of the fireside fables in the current list. **Offer stories** keeps
one of its three places for a fable. Turn it off under **… → Night fables** or
with `/tale night off`. `/tale night` tells you whether it is evening.

## Next on the road

Some stories continue along the same road, for example the Remtravel fossil hunt
leading to Karna Remtravel's runaway robot, Linken's flame leading to the Videre
Elixir, and Hogger leading to Maybell and Tommy Joe. When you have told one of these to its
end, the window names the next story and **Pick for me** becomes **Next on the road**.
The links are listed in `StoryChains.lua`. In the Library, stories built on a real
quest carry a red wax seal, and every section heading has its own painted emblem.

Use **Camp view** to return to the compact telling view. It keeps the next line,
reading timer and available replies in view. Your draft stays in place when you
switch views. **Read script** temporarily opens the full manuscript. After a
reload the addon opens in private rehearsal. **Resume live** switches to the
saved live position for the selected story and point of view.

Under **...**, **Pace** cycles through **Natural**, **Brisk**, and **Leisurely**. Changing it
adjusts the current reading pause and the next lines, including a paused run.
Auto rehearsal waits while you type in the search field or open a menu.

## Round off or tell more

After the main story, you'll reach a natural stopping point. Use **Round off**
to queue one closing line or gesture, or **Tell more** for four extra lines
about what happened afterwards. Send the selected lines at the usual pace.
You can still answer a question or use your own interlude before choosing.
Auto rehearsal stops at the choice. Turn it back on if you want it to read
the ending. Live chat remembers both the ending you picked and your next line.

**Read script** opens a private view of the selected voice, both endings,
and the prepared replies. It marks the current next line and shows how
much time the reading pauses would take at your current pace. The estimate
excludes optional replies, interludes, and time waiting for a click.
Opening the script holds any running pause or auto rehearsal. Use **Back**
and **Resume** to continue a paused performance.

## Famous figures

The druid can tell seven stories about familiar Warcraft characters. **Read
script** shows the sources and a note on how he knows each account. The
first-person quest versions suit characters who made those journeys. In
the Illidan and Arthas stories, even the memory version recalls how the
druid learned the news and what he saw afterwards.

At the natural stopping point, **Ask the camp** offers an optional question
and pauses for answers. Hover over it to read the question first. **How do
you know?** is a separate prepared reply. When the audience is ready, pick
an ending and use **Resume**.

- *The Ring I Brought Tyrande* — Jer'kai's signet and Tyrande's request that the younger adventurers hear a tale. [Doling Justice](https://www.wowhead.com/forever/quest=2972/doling-justice)
- *The Portrait Behind the Moons* — the family portrait returned to Tirion Fordring. [Of Love and Family](https://www.wowhead.com/forever/quest=5848/of-love-and-family)
- *The Night Illidan Walked Free* — accounts of Illidan's release during the Third War. [Blizzard's Warcraft III recap](https://news.blizzard.com/en-gb/article/23679744/burning-crusade-classic-the-story-so-far)
- *When the Prince Came Home* — civilians' and guards' accounts of Arthas's return. [Forsaken Kingdom recap](https://news.blizzard.com/en-gb/article/24302500/warcraft-iii-reforged-forsaken-kingdom-what-s-next-panel-recap)
- *The Road Both Camps Took* — accounts of how Jaina and Thrall's alliance reached the people carrying water on Hyjal. [Warcraft III timeline](https://worldofwarcraft.blizzard.com/en-us/story/timeline/chapter-4)
- *The Stone Magni Asked For* — Magni Bronzebeard and the memorial for Sully Balloo. [A King's Tribute](https://www.wowhead.com/forever/quest=700/a-kings-tribute)
- *What Cairne Sent After the Horn* — a tauren hunter's account of Cairne's request, told in Moonglade with an interpreter. [Rites of the Earthmother](https://www.wowhead.com/forever/quest=776/rites-of-the-earthmother)

## Warcraft I–III

Find this category in the story picker or search for `WC1`, `WC2`, or `WC3`.
The first two wars work as histories the druid learnt from survivors and
veterans. In the Third War, the barrow and Cenarius stories also offer
firsthand versions from the edge of those events. **Read script** explains
what he saw, what he heard, and where the narrative uses invented RP details.

- *What They Called Rexxar* — the same conflict remembered from Theramore and from Durotar. [Blizzard's Rexxar history](https://hearthstone.blizzard.com/en-gb/news/11218304)
- *A Light in the Barrow* — an invented tale about helping the druids return during the Third War. [Warcraft III recap](https://news.blizzard.com/en-us/article/23229617/warcraft-iii-the-story-so-far)
- *The Grove After Cenarius* — what the druid saw after Grom Hellscream and the Warsong killed Cenarius. [Blizzard's original WoW manual](https://us.media.blizzard.com/manuals/wow/wow-classic-manual-enUS.pdf)
- *A Name for the Next Boat* — a survivor describes the evacuation after Stormwind fell in the First War. [Warcraft I timeline](https://worldofwarcraft.blizzard.com/en-us/story/timeline/chapter-1)
- *The Banner at Blackrock* — a veteran remembers hearing of Lothar's death and Turalyon taking command. [Warcraft II timeline](https://worldofwarcraft.blizzard.com/en-gb/story/timeline/chapter-2)
- *The Last Delivery to Karazhan* — a carter's family waits for word as rumours about Medivh and Khadgar spread. [Blizzard's Warcraft III recap](https://news.blizzard.com/en-us/article/23229617/warcraft-iii-the-story-so-far)
- *Alleria and the Far Bank* — a Lordaeron veteran remembers one of the high elf rangers who came to help in the Second War. [Blizzard's Warcraft III recap](https://news.blizzard.com/en-us/article/23229617/warcraft-iii-the-story-so-far)
- *Khadgar's Name in Stone* — a conversation by Stormwind's memorial about the expedition beyond the Dark Portal. [Beyond the Dark Portal](https://worldofwarcraft.blizzard.com/en-gb/story/timeline/chapter-03) and [Blizzard's Stormwind guide](https://news.blizzard.com/en-us/article/20142731/welcome-to-stormwind-a-guided-tour)
- *The Day Rexxar Brought Baine Home* — a tauren tells the druid in Moonglade about Baine's rescue. [Old Hatreds campaign transcript](https://warcraft.wiki.gg/wiki/Old_Hatreds_(WC3_Orc))

## Personal asides and chat hints

With **Personal asides: On**, some lines reveal a separate **Personal aside**
button. Hover to read the comment. Click it to say it, or keep telling the
story. An aside is available once per line. The toggle hides these buttons
whenever you want to stick to the main script.

**Chat hints** starts off. Turn it on in **Live chat** to match nearby
`/say` questions with replies to the line you just told. For example, after
Hyjal's reference to the orc, "What was the orc named?" suggests the line
about Gorak. A related question without an exact match may get a neutral
reply in the current point of view. "How do you know so many stories?"
suggests the druid's answer at any point. The suggestion shows who asked and
what they said. Hover over **Edit reply** to preview the answer. Click it to
open an editable draft with its language selected. Click **Send reply** when
ready. An existing draft stays in place.

The matcher runs locally while the window is open in Live chat with Chat
hints enabled. It skips your own messages, unreadable languages and secret chat
values. It keeps no chat history, sends no automatic replies, and uses no
external AI service.

## Darnassian

The druid sometimes uses a word or phrase such as *shan'do* or *Ishnu-alah*
within his usual speech. Lines marked **[Darnassian]** use WoW's Darnassian chat
language when your character speaks it. Listeners who don't know the language
see WoW's obfuscated text. On other characters, the story uses their default
language. Some replies are themselves Darnassian asides.

Under **...**, **Next speech** cycles through **Script**, **Darnassian**, and **Default**.
The preview shows the language that will be used for the upcoming spoken
line. The setting returns to **Script** after that line is delivered.
Prepared replies and custom interludes use their own language.

For your own interlude, click **Add your own reply**, write the line and click
the **Say** selector to choose **Darnassian** or **Emote**. **Send reply** sends
the edited text with the selected language or action. Choose **Say** for a
mixed-language line everyone who understands your default language can read.

For ordinary chat, `/tale language darnassian` switches the game's spoken
language in the current and main chat boxes. Type your next `/say` as usual.
Use `/tale language default` to switch back, `/tale language common` to choose
Common explicitly if your character knows it, or `/tale language` to check
the current setting. The command selects the game's language and leaves your
wording as entered. Prepared story lines keep their own language choices.

## Story sources

- *When Hyjal Burned* draws on the Forever quest [The Well of Eternity](https://www.wowhead.com/forever/quest=89473/the-well-of-eternity).
- *The Red Scarves* follows the stonemason lead and local investigation in [The Defias Brotherhood](https://www.wowhead.com/forever/quest=135/the-defias-brotherhood) and [Stoutmantle's follow-up](https://www.wowhead.com/forever/quest=142/the-defias-brotherhood).
- *The City Under the Ruins* draws on Blizzard's [Forsaken Kingdom announcement](https://news.blizzard.com/en-gb/article/24301511/wage-war-once-more-with-warcraft-iii-reforged-forsaken-kingdom) and [campaign recap](https://news.blizzard.com/en-gb/article/24302500/warcraft-iii-reforged-forsaken-kingdom-what-s-next-panel-recap).
- *The Schoolmaster's Name* uses the early leads in [The Legend of Stalvan](https://www.wowhead.com/forever/quest=68/the-legend-of-stalvan).
- *The Bridge That Held* uses the [attack on the Thandol Span](https://www.wowhead.com/forever/quest=631/the-thandol-span) and the [explosives cache](https://www.wowhead.com/forever/quest=633/the-thandol-span).
- *Anilia's Name* starts from the request in [Satyr Slaying!](https://www.wowhead.com/forever/quest=1032/satyr-slaying).

### Road adventures

- *Twelve Intact Scalps* starts with Wizbang's [Buzzbox 525](https://www.wowhead.com/forever/quest=1003/buzzbox-525) errand. The dwarf's separate request, the twelve intact scalps, and the nappy are the druid's own tale.
- *The King in a Barrel* follows the Wetlands cargo search in [Reclaiming Goods](https://www.wowhead.com/forever/quest=281/reclaiming-goods).
- *Supper for Jitters* follows [Jitters' Growling Gut](https://www.wowhead.com/forever/quest=5/jitters-growling-gut) through [Return to Jitters](https://www.wowhead.com/forever/quest=240/return-to-jitters).
- *All That for a Nap* is the druid's account of the trail to the [Cozy Sleeping Bag](https://www.wowhead.com/forever/quest=79976/this-must-be-the-place).
- *The Price of a Pie* comes from [Pie for Billy](https://www.wowhead.com/forever/quest=86/pie-for-billy).
- *Five Minutes to Anvilmar* comes from [Scalding Mornbrew Delivery](https://www.wowhead.com/forever/quest=3364/scalding-mornbrew-delivery).
- *Eight Vials of the Future* comes from [Gaseous Gold](https://www.wowhead.com/forever/quest=96063/gaseous-gold).
- *A Nest in the Branches* follows the search for Woodwyrd in [Word of the Woods](https://www.wowhead.com/forever/quest=93594/word-of-the-woods).
- *A Furbolg's Reflection* draws on [Raene's Cleansing](https://www.wowhead.com/forever/quest=1055/raenes-cleansing) and the return of Dartol's rod.
- *The Pig Called Princess* comes from Ma Stonefield's [Princess Must Die!](https://www.wowhead.com/forever/quest=88/princess-must-die)
- *The Druid Who Kept Falling Asleep* follows Kerlonian Evershade in [The Sleeper Has Awakened](https://www.wowhead.com/forever/quest=5321/the-sleeper-has-awakened).
- *A Picture of Gammerita* comes from [The Super Snapper FX](https://www.wowhead.com/forever/quest=2944/the-super-snapper-fx).
- *Five Rats and a Flute* comes from Monty's [Deeprun Rat Roundup](https://www.wowhead.com/forever/quest=6661/deeprun-rat-roundup).
- *What Mankrik Asked For* and *Winna's Kitten* start from the Horde quests [Lost in Battle](https://www.wowhead.com/forever/quest=4921/lost-in-battle) and [Corrupted Sabers](https://www.wowhead.com/forever/quest=4506/corrupted-sabers). The druid heard them from Horde travellers, so they open in **I heard a tale**, and a completed quest suggests that voice rather than **I was there**.

- *The Gnoll Everyone Warned Me About* comes from Marshal Dughan's [WANTED: "Hogger"](https://www.wowhead.com/forever/quest=176/wanted-hogger).
- *Watching the Tower of Althalaxx* comes from Elissa Starbreeze's [The Tower of Althalaxx](https://www.wowhead.com/forever/quest=965/the-tower-of-althalaxx).
- *The Kodo Kombobulator* comes from Smeed Scrabblescrew's [Kodo Roundup](https://www.wowhead.com/forever/quest=5561/kodo-roundup).
- *The Letter Dorius Dropped* follows the escort in [Suntara Stones](https://www.wowhead.com/forever/quest=3367/suntara-stones).
- *Taelan's Last Road* follows Taelan Fordring out of Hearthglen in [In Dreams](https://www.wowhead.com/forever/quest=5944/in-dreams).
- *A Druid with Thieves' Tools* comes from Lucius's lockbox in [Alther's Mill](https://www.wowhead.com/forever/quest=2282/althers-mill).

The 0.31 quest adventures live in `QuestAdventures.lua`, where each story
also carries its own endings, offer hook and quest link:

- *The Antidote for Iverron* (Shadowglen) comes from [Iverron's Antidote](https://www.wowhead.com/forever/quest=3521/iverrons-antidote).
- *Tallonkai's Dreamcatcher* (Teldrassil) comes from [Ferocitas the Dream Eater](https://www.wowhead.com/forever/quest=2459/ferocitas-the-dream-eater).
- *What I Owed the Council* (Teldrassil) comes from [Seek Redemption!](https://www.wowhead.com/forever/quest=489/seek-redemption).
- *The Bear That Followed Me Home* (Darkshore) comes from [Plagued Lands](https://www.wowhead.com/forever/quest=2118/plagued-lands).
- *The Absent-Minded Prospector* (Darkshore) comes from [The Absent Minded Prospector](https://www.wowhead.com/forever/quest=731/the-absent-minded-prospector).
- *Therylune's Sister* (Darkshore) comes from [Therylune's Escape](https://www.wowhead.com/forever/quest=945/therylunes-escape).
- *Elune's Tear on Iris Lake* (Ashenvale) comes from [Elune's Tear](https://www.wowhead.com/forever/quest=1033/elunes-tear).
- *Maybell and Tommy Joe* (Elwynn Forest) comes from [Young Lovers](https://www.wowhead.com/forever/quest=106/young-lovers).
- *Oats for Old Blanchy* (Westfall) comes from [Poor Old Blanchy](https://www.wowhead.com/forever/quest=151/poor-old-blanchy).
- *The Pages of Green Hills* (Stranglethorn Vale) comes from [The Green Hills of Stranglethorn](https://www.wowhead.com/forever/quest=338/the-green-hills-of-stranglethorn).
- *Ribs for Ragnar Thunderbrew* (Dun Morogh) comes from [Beer Basted Boar Ribs](https://www.wowhead.com/forever/quest=384/beer-basted-boar-ribs).
- *Are We There, Yeti?* (Winterspring) comes from [Are We There, Yeti?](https://www.wowhead.com/forever/quest=3783/are-we-there-yeti).
- *A-Me 01 Goes Home* (Un'Goro Crater) comes from [Chasing A-Me 01](https://www.wowhead.com/forever/quest=4245/chasing-a-me-01).
- *Linken's Golden Flame* (Un'Goro Crater) comes from [It's Dangerous to Go Alone](https://www.wowhead.com/forever/quest=3962/its-dangerous-to-go-alone).
- *The Videre Elixir* (Winterspring) comes from [The Videre Elixir](https://www.wowhead.com/forever/quest=3909/the-videre-elixir).
- *Freedom for the Sprite Darters* (Feralas) comes from [Freedom for All Creatures](https://www.wowhead.com/forever/quest=2969/freedom-for-all-creatures).
- *Galen's Strongbox* (Swamp of Sorrows) comes from [Galen's Escape](https://www.wowhead.com/forever/quest=1393/galens-escape).
- *Janice Felstone's Charm* (Western Plaguelands) comes from [Two Halves Become One](https://www.wowhead.com/forever/quest=5051/two-halves-become-one).
- *The Battle of Darrowshire* (Eastern Plaguelands) comes from [The Battle of Darrowshire](https://www.wowhead.com/forever/quest=5721/the-battle-of-darrowshire).
- *Marin's Elixir* (Tanaris) comes from [Noggenfogger Elixir](https://www.wowhead.com/forever/quest=2662/noggenfogger-elixir).

The quest IDs above were checked against Forever's own quest table (wago.tools,
build 1.60.1.71346) and Wowhead's Forever database. A completed quest makes the
story available in **Immersive** and **Known only**.

### Campfire moments

- *A Light Along the Shore* is an original story about keeping a lantern lit for someone out on the water.

- *The Other Side of the Fire* is about sharing a camp with a stranger in the Barrens.
- *The Rain in the Tin Cup* is about a small lesson on a wet evening in the Wetlands.
- *The Needle I Still Owe* is about a needle a dwarf prospector in the Badlands asked him to pass on.
- *Two Sets of Tracks* is about following footprints in the Winterspring snow that turn out to be his own.
- *The Kodo Who Wouldn't Cross* is about a caravan kodo in Thousand Needles that heard a flood coming.
- *The Price of Water in Gadgetzan* is about a goblin family's one free cup at the south gate.
- *The Empty Corner of the Map* is about a gnome mapmaker in Desolace who always left one corner blank.

### Personal memories

- *The Tree I Couldn't Hear* and *My Shan'do's Bad Knee* are original memories from his early years in Ashenvale.
- *The Bear Who Let Me Wait* draws on Dendrite Starblaze's [Great Bear Spirit](https://www.wowhead.com/forever/quest=5929/great-bear-spirit) assignment in Moonglade. The lesson's dialogue and personal recollections are original RP.
- *The Cat Above the Door*, *The Patient Who Said No*, and *The Seed in My Boot* are original stories about his training, learning to listen as a healer, and family in Ashenvale.
- *The Night I Fell into the Moonwell* is an original childhood memory from Ashenvale.
- *Breathing the Lake* is an original memory of his first try at an aquatic shape in Moonglade.
- *My Mother's Lantern Song* is an original memory of a song on Teldrassil with a verse for everyone away from home.
- *The Wolf I Tried to Be* is an original memory of trying to learn a shape no druid had taught him, in Stonetalon.

### Fireside fables

Search for `fable` to list them. These are kaldorei nursery tales as the druid
heard them. **I heard a tale** tells the fable. **I was there** recalls who first
told it to him, and **I put it together** is what he thinks it means. The fables
are original roleplay, not established Warcraft lore.

- *Why the Owl Asks Who* — how the owl was given its one word.
- *The Wisp Who Wanted a Name* — why wisps drift towards people resting in the woods.
- *Why the Stag Walks at Dusk* — the white stag who stood over a fawn in a storm.
- *Why the Turtle Carries Its Home* — the turtle who loved every shore.
- *The Moth Who Loved the Moon* — the moth who mistook a fire for the moon.
- *The River Who Kept Every Stone* — the river that wouldn't let anything go.

The new campfire, personal and fable stories are linked to the zones they
mention (Badlands, Winterspring, Ashenvale, Moonglade, Thousand Needles,
Tanaris, Desolace, Teldrassil, Stonetalon Mountains, Feralas, Felwood, Darkshore).
A visit to the zone makes them available in **Immersive** and **Known only**.

Every story also has a short hook and a one-word answer for **Ask nearby**, so
listeners can vote with a word such as `owl`, `kodo` or `lantern`.

The druid's conversations and personal anecdotes are original roleplay.
Gorak and Hargan are names used in the imagined Hyjal account.
The expressions are listed in the [Darnassian language reference](https://warcraft.wiki.gg/wiki/Darnassian_(language)).

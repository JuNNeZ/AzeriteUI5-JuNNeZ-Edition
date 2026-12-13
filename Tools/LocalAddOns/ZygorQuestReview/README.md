# Zygor Quest Review

This standalone addon compares your WoW quest log with the Zygor guides installed on the current client. It supports Retail and Forever and uses your existing Zygor installation.

Copy the entire `ZygorQuestReview` folder into the client's `Interface/AddOns` directory. Enable it alongside Zygor Guide Viewer, then run `/reload` and enter `/zqr`.

- Outside combat, left-click a quest to open its details in WoW's quest log. Right-click a quest to see its guide matches and use **Keep quest** directly in the panel. During combat, either click reviews the quest in the panel. The panel identifies current-guide steps, linked follow-up guides, dungeon guides and other guides. It also retains earlier and conditional references for review.
- **Quest name or ID** filters the current view by part of a title or an exact quest ID. Use the clear button in the search field to restore the full view.
- **Show candidates** displays the candidate count and filters to quests with no matching guide reference and no protection. Use `/zqr candidates` to open this view directly. **Keep quest** saves your choice on that character. Story, recurring, dungeon and raid quests, quests ready to turn in, and known Zygor quest-chain quests stay protected.
- **Abandon…** opens WoW's confirmation for that quest. Abandonment can reset quest progress or remove quest items. The panel checks the quest and current guide again when you click.
- **Rescan guides** rebuilds the index. The coverage line excludes unavailable guides and disables abandonment if an installed guide could not be scanned. A candidate means no match in the installed guide data. Custom or dynamically generated steps, unavailable guides, and prerequisites outside Zygor's data can still matter.

For a live check on each client, open a Zygor leveling guide and `/zqr candidates`. Click a candidate and check that WoW shows that quest's details. Reopen `/zqr` and check that the same quest is selected. Use **Show all quests** to repeat the click with a current, follow-up or dungeon match. Try **Keep quest** across a reload. Use a disposable quest to check that Cancel leaves it in the log and that accepting the confirmation removes the selected quest.

Offline regression checks run with `./Tools/Run-Elune.ps1 -Script Tools/Harness/zygor_quest_review_harness.lua`.

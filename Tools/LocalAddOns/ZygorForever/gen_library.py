"""Build the standalone Library of Azeroth guide from installed Forever addon data."""

import argparse
import re
from pathlib import Path


ROOT = Path(__file__).resolve().parent
ADDON = ROOT / "ZygorForeverLibrary"

# Zone sweeps start in Kalimdor, cross at Ratchet/Booty Bay, and end at the faction library.
# IDs here are items. The order groups neighboring stops and keeps both Blackrock books together.
NORTH_KALIMDOR = (209843, 228134, 228136, 220348)
SOUTH_KALIMDOR = (209851, 215817, 220346, 215683, 215822, 209846, 208800)
SOUTH_EK = (213165, 220353, 220345, 209849)
BLACKROCK = (220349, 228133, 220352)
NORTH_EK = (228132, 228141, 228140, 228138, 228135)
ROUTES = {
    "Alliance": (
        NORTH_KALIMDOR + (209847,) + SOUTH_KALIMDOR,
        SOUTH_EK + (209845, 203755, 203754) + BLACKROCK
        + (215820, 208860, 209850, 209848, 215816, 215815, 209844, 220350) + NORTH_EK,
    ),
    "Horde": (
        (207972, 220348, 228136, 228134, 209843, 209851, 215817, 220346,
         215683, 215822, 209846, 209847, 208800),
        SOUTH_EK + (203755, 209845) + BLACKROCK
        + (215820, 209850, 209848, 215816, 220350) + tuple(reversed(NORTH_EK))
        + (215815, 209844, 210177, 208185),
    ),
}
CONTACTS = {
    "Alliance": (1453, ("Garion Wendell", 211033, 49.0, 86.4), ("Jennea Cannon", 5497, 49.5, 85.84)),
    "Horde": (1458, ("Owen Thadd", 211022, 73.4, 33.0), ("Oran Snakewrithe", 7825, 73.06, 32.85)),
}
OPTIONAL = {
    215824: "Check the cage at Fallow Sanctuary only if you already have the Rusted Cage Key. Players still report that it fails to drop on live Forever.",
    220347: "Optional lead only: this Feralas book is in the game data, but its pickup in Forever is unconfirmed.",
}
# Pick the entrance for Wailing Caverns and the current-map Corin's Crossing coordinates.
SPOT_OVERRIDES = {
    208860: (1432, 35.6, 48.9),
    209846: (1413, 46.0, 36.5),
    228138: (1423, 47.3, 42.2),
    228140: (1423, 26.4, 15.1),
}
NOTES = {
    203754: "Use the Hall of Explorers in Ironforge. The Elwynn location is disputed.",
    208860: "Look upstairs in the Thelsamar inn. Older guides also list the Sentinel Hill inn.",
    209846: "Enter the outer Wailing Caverns cave. Look across from the instance portal behind the pillars.",
    220353: "Look among the rubble by the road. Nearby recorded spots are 55.4, 32.5 and 55.5, 32.2.",
    228133: "Enter Blackrock Mountain. Check the mine passage just past Lothos Riftwaker, outside Blackrock Depths.",
    228135: "Check inside Light's Hope Chapel. The tracker also lists 81.7, 57.8.",
    228138: "Check the ruined house by the lake at Corin's Crossing.",
    228140: "Search just before the Stratholme bridge, outside the instance. Watch for the elite patrol.",
}
REWARDS = ((10, 78150, 1), (20, 79536, 20), (25, 82208, 35), (35, 84394, 50))


def load_books(addons):
    source = (addons / "BooksForever/BooksForever.lua").read_text(encoding="utf-8-sig")
    descriptions = (addons / "Wowdee/Modules/Library.lua").read_text(encoding="utf-8-sig")
    quest_db = (addons / "ForeverLevelingBiS/Data/Quests.lua").read_text(encoding="utf-8-sig")
    quest_names = dict(re.findall(r'^\[(\d+)\]=\{name="([^"]+)"', quest_db, re.M))
    data = source.split("local BOOKS = {", 1)[1].split("\n}", 1)[0]
    detail_rows = descriptions.split("ns.LIBRARY_BOOKS = {", 1)[1].split("\n}", 1)[0]
    details = {}
    for row in re.split(r"\n    \{ quest = ", detail_rows)[1:]:
        item = int(re.search(r"item = (\d+)", row)[1])
        details[item] = (re.search(r'name = "([^"]+)"', row)[1], re.search(r'note = "([^"]+)"', row)[1])

    books = {}
    for name, item, quest, zone, x, y in re.findall(
        r'\{n="([^"]+)",\s*item=(\d+), quest=(\d+),\s*z=(\d+), x=([\d.]+), y=([\d.]+)', data
    ):
        item, quest, zone = int(item), int(quest), int(zone)
        spot = SPOT_OVERRIDES.get(item, (zone, float(x), float(y)))
        full_name, note = details[item]
        books[item] = (full_name or name, quest, quest_names.get(str(quest)), spot, NOTES.get(item, note))

    if len(books) != 40 or books.keys() != details.keys():
        raise ValueError("Book catalogs disagree. Review the current Forever data before regenerating.")
    if set().union(*(set(leg) for route in ROUTES.values() for leg in route), OPTIONAL) != books.keys():
        raise ValueError("The route does not account for every book in Books Forever.")
    for faction, route in ROUTES.items():
        items = route[0] + route[1]
        quests = {books[item][1] for item in items if books[item][2]}
        expected = 35 if faction == "Alliance" else 36
        if len(items) != expected or len(quests) != expected:
            raise ValueError(f"{faction} needs {expected} distinct pickup and hand-in records.")
    return books


def waypoint(spot):
    zone, x, y = spot
    return f"##{zone} {x:.2f},{y:.2f}"


def build_guides(faction, books):
    kalimdor, eastern = ROUTES[faction]
    items = kalimdor + eastern
    zone, librarian, trainer = CONTACTS[faction]
    bank = "Stormwind" if faction == "Alliance" else "Undercity"
    title = "Leveling Guides\\Library of Azeroth\\"

    def pickup(item):
        name, quest, _, spot, note = books[item]
        return [
            "step",
            f"collect {name}##{item} |goto {waypoint(spot)}",
            f"|tip {note}",
            f"|only if not completedq({quest}) and itemcount({item}) == 0 and itembanked({item}) == 0",
        ]

    def hand_in(name, quest, npc, eligible):
        npc_name, npc_id, x, y = npc
        where = waypoint((zone, x, y))
        active = f"haveq({quest})"
        return [
            "step",
            f"talk {npc_name}##{npc_id} |goto {where}",
            f"accept {name}##{quest} |only if not {active}",
            f"turnin {name}##{quest}",
            f"|only if not completedq({quest}) and ({active} or ({eligible}))",
        ]

    bank_conditions = [
        f"(itembanked({item}) > 0 and itemcount({item}) == 0 and not completedq({books[item][1]}))"
        for item in items
    ]
    any_banked = " or ".join(bank_conditions)
    # Each book line hides once withdrawn and the header hides with the last one: Zygor counts a step whose
    # lines are all hidden as complete, so the guide moves on by itself.
    main = [
        "step",
        f"Check the bank before leaving. Withdraw any library books you already stored in {bank} or another bank.",
        "Keep the books in your bags until the library hand-ins. |confirm",
        "step",
        f"Withdraw the following books from your bank: |only if {any_banked}",
    ]
    for item, condition in zip(items, bank_conditions):
        main.append(f"Withdraw {books[item][0]}. |only if {condition}")
    main.extend(["|only if " + any_banked])
    for item in kalimdor + eastern:
        main.extend(pickup(item))
    for item in items:
        _, quest, quest_name, _, _ = books[item]
        main.extend(hand_in(quest_name, quest, trainer if 84395 <= quest <= 84402 else librarian,
                            f"itemcount({item}) > 0"))
    counted_items = items + (208860,) if faction == "Horde" else items
    completed = ",".join(str(books[item][1]) for item in counted_items)
    for needed, quest, level in REWARDS:
        eligible = f"level >= {level} and countcompletedq({completed}) >= {needed}"
        if needed == 35:
            eligible += " and completedallq(78150,79536,82208)"
        name = "Friend of the Library" if needed == 10 else "Greater Friend of the Library"
        main.extend(hand_in(name, quest, trainer if needed == 35 else librarian, eligible))
    main.extend([
        "step",
        "Check the library for any rewards now available.",
        "If a book was missing, jump back to its pickup step. Open Optional Leads for the disputed finds. |confirm",
    ])

    optional = []
    if faction == "Horde":
        name, quest, quest_name, spot, _ = books[208860]
        optional.extend([
            "step",
            f"Check for {name} |goto {waypoint(spot)}",
            "|tip Try upstairs in the Thelsamar inn if you are in Loch Modan already. Quest records list Owen Thadd, but reports differ on Horde access.",
            "Continue if you find the book or want to skip this lead. |confirm",
            f"|only if not completedq({quest}) and itemcount(208860) == 0 and itembanked(208860) == 0",
        ])
        optional.extend(hand_in(quest_name, quest, librarian, "itemcount(208860) > 0"))
    for item, note in OPTIONAL.items():
        name, _, _, spot, _ = books[item]
        optional.extend(["step", f"Check for {name} |goto {waypoint(spot)}",
                         f"|tip {note}", "Continue when you are ready. |confirm"])
    return ((title + f"Book Route ({faction})", main), (title + f"Optional Leads ({faction})", optional))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("addons", type=Path, help="Forever Interface/AddOns directory")
    parser.add_argument("--output", type=Path, default=ADDON / "Library.lua")
    args = parser.parse_args()
    books = load_books(args.addons)
    out = ["-- Generated by gen_library.py from the installed Forever book and quest data.",
           "local viewer = ZygorGuidesViewer",
           "if not viewer or not viewer.RegisterGuide then return end",
           'local faction = UnitFactionGroup("player")']
    for index, faction in enumerate(ROUTES):
        branch = "if" if index == 0 else "elseif"
        out.append(f'{branch} faction == "{faction}" then')
        for title, lines in build_guides(faction, books):
            out.append(f"    viewer:RegisterGuide([=[{title}]=], {{ cataready = true, mopready = true }}, [=[")
            out.extend(lines)
            out.append("]=])")
    out.append("end")
    args.output.write_text("\n".join(out) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()

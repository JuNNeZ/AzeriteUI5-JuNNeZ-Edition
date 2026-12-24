"""Generate a Zygor guide that turns in every completed quest the Alliance guides know, then hands off to Mount Hyjal.

Usage: python -I gen_sweep.py <ZygorGuidesViewerForever root> <output .lua>
"""
import math
import re
import sys
from collections import OrderedDict
from pathlib import Path

ROOT = Path(sys.argv[1])
OUT = Path(sys.argv[2])
SOURCES = [
    ROOT / "Guides-Forever/Leveling/ZygorLevelingAllianceCLASSIC.lua",
    ROOT / "Guides-Forever/Dungeons/ZygorDungeonAllianceCLASSIC.lua",
]

# Travel order: Kalimdor from Felwood southwards, boat to the Eastern Kingdoms, then Teleport: Moonglade,
# Winterspring last because the Mount Hyjal guide starts in Everlook.
ROUTE = [
    "Felwood", "Darkshore", "Teldrassil", "Darnassus", "Ashenvale", "Azshara", "Stonetalon Mountains",
    "Desolace", "Shen'dralas", "Feralas", "Thousand Needles", "Tanaris", "Riverglades", "Un'Goro Crater",
    "Silithus", "The Barrens", "Dustwallow Marsh",
    "Wetlands", "Arathi Highlands", "Hillsbrad Foothills", "Alterac Mountains", "Silverpine Forest",
    "Tirisfal Glades", "The Hinterlands", "Western Plaguelands", "Eastern Plaguelands", "Loch Modan",
    "Dun Morogh", "Ironforge", "Badlands", "Searing Gorge", "Burning Steppes", "Redridge Mountains",
    "Elwynn Forest", "Stormwind City", "Westfall", "Duskwood", "Swamp of Sorrows", "Blasted Lands",
    "Stranglethorn Vale", "Zephras Isle",
    "Moonglade", "Winterspring",
]

GOTO = re.compile(r"\|goto (?:([A-Za-z' ]+?)(?:/\d+)? )?([\d.]+),([\d.]+)")
TURNIN = re.compile(r"^turnin (.+?)##(\d+)\b")
ACTOR = re.compile(r"^(talk|click|clicknpc) (.+?)$")


def guides(text):
    for m in re.finditer(r'RegisterGuide\("([^"]+)",\{.*?\},\[\[(.*?)\]\]\)', text, re.S):
        yield m.group(1), m.group(2)


def collect():
    found = OrderedDict()   # questid -> dict
    skipped = {}
    for src in SOURCES:
        text = src.read_bytes().decode("utf-8").replace("\r\n", "\n")
        for gname, body in guides(text):
            zone, last_xy = None, None
            for step in body.split("\nstep\n"):
                actor = None
                step_zone, step_xy = zone, None
                walks = False
                for raw in step.split("\n"):
                    line = raw.strip()
                    p = re.match(r"^path\s+([\d.]+),([\d.]+)", line)
                    if p and step_xy is None:
                        step_xy, walks = (float(p.group(1)), float(p.group(2))), True
                    if step_xy is None and last_xy is not None and line.startswith("turnin "):
                        step_xy = last_xy
                    g = GOTO.search(line)
                    if g:
                        if g.group(1):
                            zone = g.group(1).strip()
                        step_zone, step_xy = zone, (float(g.group(2)), float(g.group(3)))
                    a = ACTOR.match(line)
                    if a and "##" in line:
                        actor = line.split(" |")[0]
                    t = TURNIN.match(line)
                    if not t:
                        continue
                    qid = int(t.group(2))
                    if qid in found:
                        continue
                    if not g and step_xy is None:
                        skipped[qid] = (t.group(1), "no coordinates")
                        continue
                    z, xy = (zone, (float(g.group(2)), float(g.group(3)))) if g else (step_zone, step_xy)
                    if z not in ROUTE:
                        skipped[qid] = (t.group(1), f"zone {z}")
                        continue
                    found[qid] = dict(title=t.group(1), zone=z, xy=xy, actor=actor, guide=gname,
                                      walks=walks and not g)
                if step_xy is not None:
                    last_xy = step_xy
    return found, skipped


def order(quests):
    byzone = OrderedDict((z, []) for z in ROUTE)
    for qid, q in quests.items():
        byzone[q["zone"]].append((qid, q))
    ordered = []
    for zone, items in byzone.items():
        if not items:
            continue
        # Group quests that share a giver at the same spot, then walk nearest-neighbour from the first.
        groups = OrderedDict()
        for qid, q in items:
            key = (q["actor"], round(q["xy"][0]), round(q["xy"][1]))
            groups.setdefault(key, []).append((qid, q))
        pending = list(groups.values())
        current = pending.pop(0)
        route = [current]
        while pending:
            cx, cy = current[0][1]["xy"]
            pending.sort(key=lambda g: math.hypot(g[0][1]["xy"][0] - cx, g[0][1]["xy"][1] - cy))
            current = pending.pop(0)
            route.append(current)
        ordered.append((zone, route))
    return ordered


ITEMQ = re.compile(r"^(collect|get)\s+(?:\d+\s+)?(.+?)##(\d+)\b.*?\|q (\d+)")
BANKER = ("talk Izzy Coppergrab##13917", "Winterspring/0 61.46,36.97")


def collect_items():
    """item id -> (name, quest ids) for items the guides collect for a quest objective."""
    items = {}
    for src in SOURCES:
        text = src.read_bytes().decode("utf-8").replace("\r\n", "\n")
        for _, body in guides(text):
            for raw in body.split("\n"):
                m = ITEMQ.match(raw.strip())
                if m:
                    name, quests = items.setdefault(int(m.group(3)), (m.group(2).strip("_ "), set()))
                    quests.add(int(m.group(4)))
    return items


def cond(*qids):
    return "ZygorGuidesViewer.SweepReady(" + ",".join(str(q) for q in qids) + ")"


def render(ordered, items):
    out = []
    w = out.append
    w("-- Local addition (not from Zygor): turns in every completed quest the Alliance guides know,")
    w("-- then hands off to Mount Hyjal. Generated by Tools/LocalAddOns/ZygorForever/gen_sweep.py in the AzeriteUI repo; regenerate after merges.")
    w("local ZygorGuidesViewer=ZygorGuidesViewer")
    w("if not ZygorGuidesViewer then return end")
    w('if UnitFactionGroup("player")~="Alliance" then return end')
    w("")
    w("-- True when any given quest is in the log, not failed, and ready to hand in. Delivery quests")
    w("-- with no objectives count as ready, in case the client never flags them complete.")
    w("function ZygorGuidesViewer.SweepReady(...)")
    w("\tlocal byid = ZygorGuidesViewer.questsbyid")
    w("\tif not byid then return false end")
    w("\tfor i = 1, select('#', ...) do")
    w("\t\tlocal q = byid[(select(i, ...))]")
    w("\t\tif q and q.inlog and not q.failed and (q.complete or (q.goals and #q.goals == 0)) then return true end")
    w("\tend")
    w("\treturn false")
    w("end")
    w("")
    w("-- item -> quests that collect it. Objectives only count items in the bags, so a quest whose items sit")
    w("-- in the bank never shows as finished; the first stop takes them out.")
    w("ZygorGuidesViewer.SweepBankItems = {")
    for iid in sorted(items):
        w(f"\t[{iid}]={{{','.join(map(str, sorted(items[iid][1])))}}},")
    w("}")
    w("function ZygorGuidesViewer.SweepBankNeeded(...)")
    w("\tlocal byid = ZygorGuidesViewer.questsbyid")
    w("\tif not byid then return false end")
    w("\tfor i = 1, select('#', ...) do")
    w("\t\tlocal iid = select(i, ...)")
    w("\t\tif C_Item.GetItemCount(iid, true) > C_Item.GetItemCount(iid) then")
    w("\t\t\tfor _, qid in ipairs(ZygorGuidesViewer.SweepBankItems[iid] or {}) do")
    w("\t\t\t\tlocal q = byid[qid]")
    w("\t\t\t\tif q and q.inlog and not q.complete and not q.failed then return true end")
    w("\t\t\tend")
    w("\t\tend")
    w("\tend")
    w("\treturn false")
    w("end")
    w("")
    w('ZygorGuidesViewer:RegisterGuide("Leveling Guides\\\\Turn In Completed Quests -> Mount Hyjal (55-60)",{')
    w('description="Visits every quest giver where you have a finished quest waiting, Kalimdor first, then the Eastern Kingdoms, '
      'and ends in Everlook. Steps for quests you do not have finished are skipped automatically. Then continues with the quest log and item cleanup, and Mount Hyjal.",')
    w('next="Leveling Guides\\\\Quest Log and Item Cleanup -> Mount Hyjal (57-60)",')
    w('startlevel=55,')
    w('hardcore = true,')
    w("},[[")
    w("step")
    w("_NOTE:_")
    w("This guide only shows quest givers where a quest in your log is {g}finished{}.")
    w("|tip Steps for quests you do not have, or have not finished, are skipped automatically.")
    w("|tip Quests that no Zygor guide knows about are not covered. Check your quest log at the end.")
    w("Click Here to Continue |confirm")
    ids = sorted(items)
    for k in range(0, len(ids), 150):
        part = ids[k:k + 150]
        need = "ZygorGuidesViewer.SweepBankNeeded(" + ",".join(map(str, part)) + ")"
        # Done lines hide; the banker, header and tip hide with the last one, so the step ends (Zygor counts
        # a step whose lines are all hidden as complete) instead of waiting on lines that never finish.
        w("step")
        w(f"{BANKER[0]} |only if {need}")
        w(f"Take these quest items out of the bank |goto {BANKER[1]} |only if {need}")
        w(f"|tip Quests only count items in your bags. These belong to quests in your log. |only if {need}")
        for iid in part:
            w(f"Take _{items[iid][0]}_ out of the bank |complete itembanked({iid})==0 "
              f"|only if ZygorGuidesViewer.SweepBankNeeded({iid})")
        w("|only if " + need)
    total = 0
    for zone, route in ordered:
        if zone == "Western Plaguelands":
            # Breadcrumb into Mount Hyjal that no guide picks up (giver found via SpokenQuests' NPC table:
            # quest 92842 -> NPC 10840). Only offered when the sweep stops in this zone anyway.
            wpl = [qid for group in route for qid, _ in group]
            w("step")
            w("talk Argent Officer Pureheart##10840")
            w("accept A Cousin Abroad##92842 |goto Western Plaguelands/0 42.97,83.55")
            w("|tip Breadcrumb to Mount Hyjal. You turn it in at the start of the Mount Hyjal guide.")
            w("|only if level >= 55 and not haveq(92842) and not completedq(92842) and " + cond(*wpl))
        for group in route:
            ids = [qid for qid, _ in group]
            q0 = group[0][1]
            x, y = q0["xy"]
            # With several turn-ins, each hides once handed in; the giver and tip hide with the last one, so the
            # step ends and the arrow moves on instead of the step waiting on the talk line.
            shared = f" |only if {cond(*ids)}" if len(group) > 1 else ""
            w("step")
            if q0["actor"]:
                w(q0["actor"] + shared)
            for qid, q in group:
                line = f"turnin {q['title']}##{qid} |goto {zone}/0 {x:.2f},{y:.2f}"
                if len(group) > 1:
                    line += f" |only if {cond(qid)}"
                w(line)
                total += 1
            if any(q["walks"] for _, q in group):
                w("|tip Walks around nearby; follow the arrow and look for the quest giver." + shared)
            w("|only if " + cond(*ids))
    w("step")
    w("talk Innkeeper Vizzie##11118")
    w("|tip Inside the building.")
    w("home Everlook |goto Winterspring 61.36,38.83")
    w("step")
    w("_NOTE:_")
    w("All finished quests are turned in. Next: clean up your quest log and leftover quest items, then Mount Hyjal.")
    w("Click Here to Continue |confirm")
    w("]])")
    return "\r\n".join(out) + "\r\n", total


found, skipped = collect()
ordered = order(found)
items = collect_items()
text, total = render(ordered, items)
OUT.write_bytes(text.encode("utf-8"))
print(f"bank items checked: {len(items)}")
print(f"turn-ins: {total} in {sum(len(r) for _, r in ordered)} steps across {len(ordered)} zones")
print("zones:", ", ".join(f"{z}({sum(len(g) for g in r)})" for z, r in ordered))
reasons = {}
for qid, (title, why) in skipped.items():
    reasons.setdefault(why, []).append(f"{title}##{qid}")
for why, lst in sorted(reasons.items(), key=lambda kv: -len(kv[1])):
    print(f"skipped [{why}]: {len(lst)}  e.g. {', '.join(lst[:4])}")

"""Generate ZygorForeverCollections/Explore.lua: exploration routes for the Legacy "Explorer" challenge.

Forever's Legacy challenge "Explorer" (1 Legacy Point) needs Explore Azeroth on one character, which needs
Explore Eastern Kingdoms and Explore Kalimdor, which need every zone's "Explore <zone>" achievement. Each zone
achievement has one criterion per map overlay (criteria type 43, asset = WorldMapOverlay ID).

The route is computed from Forever's own game tables on wago.tools (product wowf):
  Achievement / CriteriaTree / Criteria  -> which overlays each zone needs
  WorldMapOverlay + UiMapXMapArt + UiMapArtStyleLayer -> where each overlay is on the zone map (hit rect centre)
  UiMapAssignment -> zone map to world coordinates, so the route can be measured in yards across zones

Zones follow a hand-picked travel chain per continent (ZONE_CHAIN, walkable neighbours); inside each zone the
stops are ordered nearest-neighbour + 2-opt between the previous zone's last stop and the next zone. The guide
reads the live criteria in game (ZygorGuidesViewer.ForeverExplored), so explored stops and finished zones are
skipped and only the missing ones remain, in route order.

Usage:
  python -I gen_explore.py <csv folder> [output.lua] [--build 1.60.1.NNNNN]
The csv folder is filled from wago.tools when a table is missing.
"""
import csv
import math
import os
import sys
import urllib.request

TABLES = ["Achievement", "CriteriaTree", "Criteria", "WorldMapOverlay", "UiMapXMapArt", "UiMapArt",
          "UiMapArtStyleLayer", "UiMap", "UiMapAssignment", "AreaTable"]
EXPLORE_EK, EXPLORE_KALIMDOR, EXPLORE_AZEROTH = 62353, 62355, 62053
CRITERIA_EXPLORE_AREA, CRITERIA_ACHIEVEMENT = "43", "8"

# Walkable order per continent (UiMap names). Every zone of the continent achievement must appear once.
ZONE_CHAIN = {
    EXPLORE_KALIMDOR: [
        "Teldrassil", "Darkshore", "Moonglade", "Winterspring", "Felwood", "Mount Hyjal", "Azshara", "Ashenvale",
        "Stonetalon Mountains", "Desolace", "Shen'dralas", "Feralas", "Mulgore", "The Barrens", "Durotar",
        "Dustwallow Marsh", "Thousand Needles", "Tanaris", "Un'Goro Crater", "Silithus",
    ],
    EXPLORE_EK: [
        "Blasted Lands", "Swamp of Sorrows", "Deadwind Pass", "Stranglethorn Vale", "Duskwood", "Westfall",
        "Elwynn Forest", "Redridge Mountains", "Riverglades", "Burning Steppes", "Searing Gorge", "Badlands",
        "Loch Modan", "Dun Morogh", "Wetlands", "Arathi Highlands", "Hillsbrad Foothills", "Alterac Mountains",
        "Silverpine Forest", "Tirisfal Glades", "Western Plaguelands", "Eastern Plaguelands", "The Hinterlands",
    ],
}

CAPITALS = {2: "Alliance", 4: "Horde"}  # AreaTable.FactionGroupMask


def fetch(folder, build):
    os.makedirs(folder, exist_ok=True)
    for t in TABLES:
        path = os.path.join(folder, t + ".csv")
        if os.path.exists(path):
            continue
        if not build:
            sys.exit(f"{path} is missing; pass --build 1.60.1.NNNNN to download it from wago.tools")
        url = f"https://wago.tools/db2/{t}/csv?build={build}"
        print("download", url)
        with urllib.request.urlopen(url) as r, open(path, "wb") as f:
            f.write(r.read())


def load(folder, name):
    with open(os.path.join(folder, name + ".csv"), encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


class Data:
    def __init__(self, folder):
        self.ach = {int(r["ID"]): r for r in load(folder, "Achievement")}
        self.tree = {int(r["ID"]): r for r in load(folder, "CriteriaTree")}
        self.kids = {}
        for r in self.tree.values():
            self.kids.setdefault(int(r["Parent"]), []).append(r)
        self.crit = {int(r["ID"]): r for r in load(folder, "Criteria")}
        self.overlay = {int(r["ID"]): r for r in load(folder, "WorldMapOverlay")}
        self.art_map = {int(r["UiMapArtID"]): int(r["UiMapID"]) for r in load(folder, "UiMapXMapArt")}
        # Exploration criteria still name the overlays of the old zone art; the current zone art (linked to the
        # UiMap) carries copies with new IDs and the same 1002x668 layout. Link each old art to the zone whose
        # current art shares most of its areas, and keep the old overlay's own hit rect.
        by_area = {}
        for r in self.overlay.values():
            if int(r["UiMapArtID"]) in self.art_map:
                for i in range(4):
                    if r[f"AreaID_{i}"] != "0":
                        by_area.setdefault(int(r[f"AreaID_{i}"]), self.art_map[int(r["UiMapArtID"])])
        votes = {}
        for r in self.overlay.values():
            art = int(r["UiMapArtID"])
            if art in self.art_map:
                continue
            for i in range(4):
                uimap = by_area.get(int(r[f"AreaID_{i}"]))
                if uimap:
                    votes.setdefault(art, {}).setdefault(uimap, 0)
                    votes[art][uimap] += 1
        for art, tally in votes.items():
            self.art_map[art] = max(tally, key=tally.get)
        styles = {int(r["ID"]): int(r["UiMapArtStyleID"]) for r in load(folder, "UiMapArt")}
        layers = {int(r["UiMapArtStyleID"]): (float(r["LayerWidth"]), float(r["LayerHeight"]))
                  for r in load(folder, "UiMapArtStyleLayer") if r["LayerIndex"] == "0"}
        self.art_size = {art: layers[style] for art, style in styles.items() if style in layers}
        self.map_name = {int(r["ID"]): r["Name_lang"] for r in load(folder, "UiMap")}
        self.region = {}
        for r in load(folder, "UiMapAssignment"):
            if r["OrderIndex"] == "0" and r["UiMin_0"] == "0" and r["UiMax_0"] == "1":
                self.region.setdefault(int(r["UiMapID"]), tuple(float(r[f"Region_{i}"]) for i in range(6)))
        self.area = {int(r["ID"]): r for r in load(folder, "AreaTable")}

    def children(self, achievement):
        root = int(self.ach[achievement]["Criteria_tree"])
        rows = sorted(self.kids.get(root, []), key=lambda r: (int(r["OrderIndex"]), int(r["ID"])))
        return [(r, self.crit[int(r["CriteriaID"])]) for r in rows]

    def stops(self, achievement):
        out = []
        for tree, crit in self.children(achievement):
            if crit["Type"] != CRITERIA_EXPLORE_AREA:
                raise SystemExit(f"achievement {achievement}: criteria {crit['ID']} is type {crit['Type']}")
            ov = self.overlay[int(crit["Asset"])]
            if int(ov["UiMapArtID"]) not in self.art_map:
                raise SystemExit(f"achievement {achievement}: overlay {crit['Asset']} has no zone map")
            art = int(ov["UiMapArtID"])
            width, height = self.art_size[art]
            left, right = float(ov["HitRectLeft"]), float(ov["HitRectRight"])
            top, bottom = float(ov["HitRectTop"]), float(ov["HitRectBottom"])
            if right <= left or bottom <= top:  # no hit rect: use the texture's centre
                left = float(ov["OffsetX"]); right = left + float(ov["TextureWidth"])
                top = float(ov["OffsetY"]); bottom = top + float(ov["TextureHeight"])
            x, y = (left + right) / 2 / width, (top + bottom) / 2 / height
            faction = None
            for i in range(4):
                area = self.area.get(int(ov[f"AreaID_{i}"]))
                if area and int(area["FactionGroupMask"]) in CAPITALS:
                    faction = CAPITALS[int(area["FactionGroupMask"])]
            out.append({
                "name": tree["Description_lang"], "overlay": int(crit["Asset"]), "map": self.art_map[art],
                "x": x, "y": y, "faction": faction,
            })
        return out

    def world(self, uimap, x, y):
        min_x, min_y, _, max_x, max_y, _ = self.region[uimap]
        return max_x - y * (max_x - min_x), max_y - x * (max_y - min_y)


def dist(a, b):
    return math.hypot(a[0] - b[0], a[1] - b[1])


def order_zone(points, start, finish):
    """Open path through points from anchor start to anchor finish (either may be None)."""
    left = list(range(len(points)))
    path = []
    here = start
    while left:
        nxt = min(left, key=lambda i: dist(here, points[i]) if here else (points[i][0], points[i][1]))
        path.append(nxt); left.remove(nxt); here = points[nxt]

    def cost(p):
        c = sum(dist(points[p[i]], points[p[i + 1]]) for i in range(len(p) - 1))
        if start: c += dist(start, points[p[0]])
        if finish: c += dist(points[p[-1]], finish)
        return c

    better = True
    while better:
        better = False
        for i in range(len(path) - 1):
            for j in range(i + 1, len(path)):
                cand = path[:i] + path[i:j + 1][::-1] + path[j + 1:]
                if cost(cand) < cost(path) - 1e-6:
                    path, better = cand, True
    return path


def build_route(data, continent):
    zones = {}
    for tree, crit in data.children(continent):
        if crit["Type"] != CRITERIA_ACHIEVEMENT:
            raise SystemExit(f"continent {continent}: criteria {crit['ID']} is not an achievement")
        zone_ach = int(crit["Asset"])
        stops = data.stops(zone_ach)
        zones[data.map_name[stops[0]["map"]]] = (zone_ach, stops)
    chain = ZONE_CHAIN[continent]
    if sorted(chain) != sorted(zones):
        raise SystemExit(f"ZONE_CHAIN for {continent} does not match the game data: "
                         f"missing {sorted(set(zones) - set(chain))}, unknown {sorted(set(chain) - set(zones))}")
    route, prev = [], None
    for n, name in enumerate(chain):
        zone_ach, stops = zones[name]
        pts = [data.world(s["map"], s["x"], s["y"]) for s in stops]
        nxt = None
        if n + 1 < len(chain):
            nstops = zones[chain[n + 1]][1]
            npts = [data.world(s["map"], s["x"], s["y"]) for s in nstops]
            nxt = (sum(p[0] for p in npts) / len(npts), sum(p[1] for p in npts) / len(npts))
        path = order_zone(pts, prev, nxt)
        route.append((name, zone_ach, [stops[i] for i in path]))
        prev = pts[path[-1]]
    return route


def lua_str(s):
    return '"' + s.replace("\\", "\\\\").replace('"', '\\"') + '"'


def guide_body(continent_name, route):
    lines = []
    for name, zone_ach, stops in route:
        lines.append("step")
        # Every line hides once explored: Zygor's waypoint cycling (Step:CycleWaypoint) skips hidden goals, so the
        # arrow moves on to the next missing area, and a step whose goals are all hidden counts as complete.
        lines.append(f"Explore the missing areas of {name}. |only if not ZygorGuidesViewer.ForeverZoneExplored({zone_ach})")
        for s in stops:
            cond = f"ZygorGuidesViewer.ForeverExplored({zone_ach},{s['overlay']})"
            # Inline on purpose: a separate "'|complete" line is a new goal in Zygor's parser, which would let the
            # waypoint tick off on arrival instead of on discovery.
            lines.append(f"Explore {s['name']} |goto {name}/0 {s['x'] * 100:.2f},{s['y'] * 100:.2f} |complete {cond} |only if not {cond}")
            if s["faction"]:
                lines.append(f"|tip {s['name']} is {'an' if s['faction'] == 'Alliance' else 'a'} {s['faction']} city. The area usually counts at its outskirts; "
                             f"keep clear of the guards. |only if UnitFactionGroup(\"player\") ~= \"{s['faction']}\" and not {cond}")
        lines.append(f"|only if not ZygorGuidesViewer.ForeverZoneExplored({zone_ach})")
    lines.append("step")
    lines.append(f"Explore {continent_name} is complete. |complete ZygorGuidesViewer.ForeverZoneExplored("
                 f"{EXPLORE_EK if continent_name == 'Eastern Kingdoms' else EXPLORE_KALIMDOR})")
    return "\n".join(lines) + "\n"


def write(out, data):
    kal = build_route(data, EXPLORE_KALIMDOR)
    ek = build_route(data, EXPLORE_EK)
    zone_names = {}
    for name, zone_ach, stops in kal + ek:
        zone_names[zone_ach] = name
    total = sum(len(s) for _, _, s in kal + ek)
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write("-- Generated by Tools/LocalAddOns/ZygorForever/gen_explore.py. Do not edit by hand.\n")
        f.write(f"-- {len(zone_names)} zones, {total} areas, from Forever game tables (wago.tools, product wowf).\n")
        f.write("local viewer = ZygorGuidesViewer\nif not viewer or not viewer.RegisterGuide then return end\n\n")
        f.write("""-- Criteria are matched by asset (the WorldMapOverlay ID), so their order in the achievement does not matter.
local cache = {}
local function CriteriaDone(zone, overlay)
	local num = GetAchievementNumCriteria(zone) or 0
	for i = 1, num do
		local ok, _, _, completed, _, _, _, _, asset = pcall(GetAchievementCriteriaInfo, zone, i)
		if ok and asset == overlay then return not not completed end
	end
	return nil
end

-- True when this character has explored the overlay for the zone achievement.
function viewer.ForeverExplored(zone, overlay)
	local key = zone * 100000 + overlay
	if cache[key] then return true end
	local done = CriteriaDone(zone, overlay)
	if done then cache[key] = true end
	return done or false
end

-- True when this character has every area of the zone (or continent) achievement.
function viewer.ForeverZoneExplored(achievement)
	local _, _, _, completed, _, _, _, _, _, _, _, _, wasEarnedByMe = GetAchievementInfo(achievement)
	if wasEarnedByMe then return true end
	local num = GetAchievementNumCriteria(achievement) or 0
	if num == 0 then return not not completed end
	for i = 1, num do
		local ok, _, _, done = pcall(GetAchievementCriteriaInfo, achievement, i)
		if not ok or not done then return false end
	end
	return true
end

local function Register(path, description, body)
	viewer:RegisterGuide("Achievement Guides\\\\Exploration\\\\" .. path,
		{ description = description, cataready = true, mopready = true }, body)
end

""")
        f.write("local KALIMDOR = [=[\n" + guide_body("Kalimdor", kal) + "]=]\n\n")
        f.write("local EASTERN_KINGDOMS = [=[\n" + guide_body("Eastern Kingdoms", ek) + "]=]\n\n")
        f.write('Register("Explore Kalimdor", "Visit every area of Kalimdor this character has not explored yet.", '
                "KALIMDOR)\n")
        f.write('Register("Explore Eastern Kingdoms", "Visit every area of the Eastern Kingdoms this character has not '
                'explored yet.", EASTERN_KINGDOMS)\n')
        f.write('Register("Explore Azeroth (Legacy: Explorer)", "Both continents for Explore Azeroth and the Legacy '
                'Explorer point: Kalimdor first, then the Eastern Kingdoms.", "step\\n'
                'Explore Azeroth on this character earns the Explorer Legacy Challenge (1 Legacy Point). Explored '
                'areas and finished zones are skipped. |confirm\\n|only if not ZygorGuidesViewer.ForeverZoneExplored('
                f'{EXPLORE_AZEROTH})\\n" .. KALIMDOR .. EASTERN_KINGDOMS .. "step\\nExplore Azeroth is complete. '
                f'|complete ZygorGuidesViewer.ForeverZoneExplored({EXPLORE_AZEROTH})\\n")\n')
    print(f"wrote {out}: {len(zone_names)} zones, {total} areas")
    for cont, route in (("Kalimdor", kal), ("Eastern Kingdoms", ek)):
        print(cont + ": " + " > ".join(f"{n} ({len(s)})" for n, _, s in route))


def main(argv):
    build = None
    if "--build" in argv:
        i = argv.index("--build"); build = argv[i + 1]; del argv[i:i + 2]
    if len(argv) < 2:
        sys.exit(__doc__)
    folder = argv[1]
    out = argv[2] if len(argv) > 2 else os.path.join(os.path.dirname(os.path.abspath(__file__)),
                                                     "ZygorForeverCollections", "Explore.lua")
    fetch(folder, build)
    write(out, Data(folder))


if __name__ == "__main__":
    main(sys.argv)

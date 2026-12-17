"""Offline test of merge_release.py against a copy of the installed addon and a synthetic newer release.

Usage: python -I test_merge.py
Needs the live install and the pristine base in `_forever_\\Interface`. Writes only to a temporary folder.
"""
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
INTERFACE = Path(r"C:\Program Files (x86)\World of Warcraft\_forever_\Interface")
ADDON = "ZygorGuidesViewerForever"
LIVE = INTERFACE / "AddOns" / ADDON
HYJAL = b"turnin A Cousin Abroad##92842 |goto Mount Hyjal/0 79.84,70.70"
ALLIANCE = "Guides-Forever/Leveling/ZygorLevelingAllianceCLASSIC.lua"
fails = []


def check(cond, msg):
    print(("  ok   " if cond else "  FAIL ") + msg)
    if not cond:
        fails.append(msg)


def edit(path, old, new):
    b = path.read_bytes()
    assert b.count(old) == 1, (path, old)
    path.write_bytes(b.replace(old, new))


def make_release(base, dest, mode):
    shutil.copytree(base, dest)
    ver = dest / "Ver.lua"
    ver.write_bytes(re.sub(rb"\$Revision: \d+ \$", b"$Revision: 37999 $", ver.read_bytes()))
    # an upstream change to a file we never touched
    edit(dest / "Bindings.xml", b"<Bindings>", b"<Bindings><!-- upstream 37999 -->")
    # an upstream change to our overlay file, far away from our own edits
    edit(dest / ALLIANCE, b'ZygorGuidesViewer.GuideMenuTier = "CLA"',
         b'ZygorGuidesViewer.GuideMenuTier = "CLA" -- upstream 37999')
    # upstream reshuffles Autoload.xml
    edit(dest / "Guides-Forever/Autoload.xml", b"<!-- INCLUDES -->", b"<!-- INCLUDES (37999) -->")
    if mode == "conflict":
        edit(dest / ALLIANCE, HYJAL + b"\r\n", HYJAL + b" |noobsolete\r\n")
    if mode == "regression":   # upstream drops a correct NPC id: merges cleanly, the lint must stop it
        edit(dest / "Guides-Forever/Dungeons/ZygorDungeonAllianceCLASSIC.lua",
             b"kill Withermaw##247195\r\n", b"kill Withermaw##\r\n")


def run(release, install_dir, base):
    r = subprocess.run([sys.executable, "-I", str(HERE / "merge_release.py"), str(release),
                        "--install-dir", str(install_dir), "--base", str(base)],
                       capture_output=True, text=True)
    print("\n".join("    | " + l for l in r.stdout.strip().splitlines()[-14:]))
    return r.returncode


bases = sorted(INTERFACE.glob(f"{ADDON}.pristine-1.6.*"))
assert bases, "no pristine base"
base = bases[-1]
tmp = Path(tempfile.mkdtemp(prefix="zygor-merge-test-"))
try:
    for mode in ("clean", "conflict", "regression"):
        print(f"case: {mode}")
        case = tmp / mode
        inst = case / "AddOns" / ADDON
        shutil.copytree(LIVE, inst)
        release = case / "release"
        make_release(base, release, mode)
        before = {p.relative_to(inst).as_posix(): p.read_bytes() for p in inst.rglob("*") if p.is_file()}
        code = run(release, inst, base)
        if mode != "clean":
            check(code == 2, f"stops with exit 2 on a {mode}")
            after = {p.relative_to(inst).as_posix(): p.read_bytes() for p in inst.rglob("*") if p.is_file()}
            check(after == before, f"install folder untouched on a {mode}")
            continue
        check(code == 0, "clean merge installs")
        al = (inst / ALLIANCE).read_bytes()
        check(HYJAL + b" |only if haveq(92842)" in al, "local Hyjal edit kept")
        check(b"-- upstream 37999" in al, "upstream change merged into our overlay file")
        check(b"upstream 37999" in (inst / "Bindings.xml").read_bytes(), "upstream change to untouched file")
        auto = (inst / "Guides-Forever/Autoload.xml").read_bytes()
        check(b"ZygorLevelingAllianceTurninSweep.lua" in auto and b"ZygorLevelingAllianceCleanup.lua" in auto
              and b"INCLUDES (37999)" in auto, "Autoload keeps local guides and takes upstream change")
        lv = inst / "Guides-Forever/Leveling"
        check((lv / "ZygorLevelingAllianceTurninSweep.lua").exists() and (lv / "ZygorLevelingAllianceCleanup.lua").exists(),
              "local guides present")
        check(b"$Revision: 37999 $" in (inst / "Ver.lua").read_bytes(), "version updated")
        check(any(p.name.startswith(f"{ADDON}.backup-1.6.37871-") for p in inst.parent.iterdir()), "backup made")
        check(not any(b"<<<<<<<" in p.read_bytes() for p in inst.rglob("*.lua")), "no merge markers")
finally:
    shutil.rmtree(tmp, ignore_errors=True)

live_ok = (LIVE / ALLIANCE).read_bytes().count(b"|only if haveq(92842)") == 1
check(live_ok, "live addon untouched by the test")
print("FAILED: " + "; ".join(fails) if fails else "ALL PASSED")
sys.exit(1 if fails else 0)

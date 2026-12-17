"""Merge a new Zygor Guides Viewer (Forever) release into the installed addon without losing local changes.

Usage:
  python -I merge_release.py "<path to ZG Release 1.6.NNNNN Forever.rar>" [--dry-run]
  python -I merge_release.py --install <staging dir>      # after resolving conflicts by hand

Steps:
  1. Extract the release into a new, empty work folder.
  2. Local changes = files where the installed addon differs from the saved pristine copy of the last
     merged release (`_forever_\\Interface\\ZygorGuidesViewerForever.pristine-1.6.<rev>`), plus files that only
     exist in the install (our generated guides).
  3. Files we never changed: take the release. Files we changed: three-way merge (installed, pristine, release)
     with `git merge-file`. Conflicts stop the run; the staging folder is left for resolving by hand.
  4. Re-add the Autoload.xml lines for the local guides, regenerate both guides, compile every Lua file,
     run the guide tests.
  5. Unless --dry-run: back up the install, copy the changed files in, verify every hash, and make the release
     the new pristine base.
"""
import argparse
import datetime
import hashlib
import re
import shutil
import subprocess
import sys
import tempfile
from collections import Counter
from pathlib import Path

HERE = Path(__file__).resolve().parent
INTERFACE = Path(r"C:\Program Files (x86)\World of Warcraft\_forever_\Interface")
ADDON = "ZygorGuidesViewerForever"
UNRAR = Path(r"C:\Program Files\WinRAR\UnRAR.exe")
LUA = Path(r"C:\Program Files (x86)\Lua\5.1\lua.exe")
LUAC = Path(r"C:\Program Files (x86)\Lua\5.1\luac.exe")
LEVELING = Path("Guides-Forever/Leveling")
AUTOLOAD = Path("Guides-Forever/Autoload.xml")
ANCHOR = '<Script file="Leveling\\ZygorLevelingAllianceCLASSIC.lua"/>'
LOCAL_GUIDES = [
    ("gen_sweep.py", "test_sweep.lua", "ZygorLevelingAllianceTurninSweep.lua",
     '<Script file="Leveling\\ZygorLevelingAllianceTurninSweep.lua"/> <!-- local addition: turn-in sweep to Mount Hyjal -->'),
    ("gen_cleanup.py", "test_cleanup.lua", "ZygorLevelingAllianceCleanup.lua",
     '<Script file="Leveling\\ZygorLevelingAllianceCleanup.lua"/> <!-- local addition: quest log and item cleanup -->'),
]
MARKER = re.compile(rb"^(<<<<<<< |=======\r?$|>>>>>>> )", re.M)
# Guide typos Zygor has shipped before. Only hits that are new compared with the current install block a merge:
# that catches upstream regressions of fixes we made (a three-way merge takes those silently).
LINT = {
    "doubled verb": re.compile(r"^(talk|accept|turnin|kill|click) \1 "),
    "misspelt verb": re.compile(r"^(acccept|acept|turnn|tunrin|Reachg) "),
    "empty id": re.compile(r"##(_|\s*$|\s*\|)"),
    "id without ##": re.compile(r"^(kill|talk|accept|turnin) [A-Za-z][^#|\n]*[A-Za-z']\d{3,}\b"),
}


def die(msg, code=1):
    print(f"STOP: {msg}")
    sys.exit(code)


def files(root):
    return {p.relative_to(root).as_posix(): p for p in root.rglob("*") if p.is_file()}


def digest(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()


def revision(root):
    m = re.search(r"\$Revision: (\d+) \$", (root / "Ver.lua").read_text(encoding="utf-8", errors="replace"))
    return int(m.group(1)) if m else None


def pristine_dirs():
    found = []
    for d in INTERFACE.glob(f"{ADDON}.pristine-1.6.*"):
        m = re.search(r"\.(\d+)$", d.name)
        if m and d.is_dir():
            found.append((int(m.group(1)), d))
    return sorted(found)


def extract(rar, work):
    out = work / "release"
    if rar.is_dir():                                      # an already extracted release (used by tests)
        shutil.copytree(rar, out / ADDON)
        return out / ADDON
    out.mkdir()
    if UNRAR.exists():
        r = subprocess.run([str(UNRAR), "x", "-o+", "-idq", str(rar), str(out) + "\\"])
    else:
        r = subprocess.run(["tar", "-xf", str(rar), "-C", str(out)])
    if r.returncode != 0:
        die(f"could not extract {rar}")
    root = out / ADDON
    if not (root / "Ver.lua").exists():
        die(f"{rar} does not contain {ADDON}/Ver.lua")
    return root


def stage(install, base, new, work):
    """Build the merged tree in work/merged. Returns (report dict, conflicts list)."""
    inst_f, base_f, new_f = files(install), files(base), files(new)
    merged = work / "merged"
    shutil.copytree(new, merged)
    report = {"upstream": [], "kept": [], "merged": [], "added_local": [], "removed_upstream": []}
    conflicts = []
    for rel, ip in sorted(inst_f.items()):
        bp, np_ = base_f.get(rel), new_f.get(rel)
        if bp is None:                                    # only in our install: a local addition
            if np_ is not None:
                if digest(ip) != digest(np_):
                    conflicts.append((rel, "added locally and by the release, with different content"))
                continue                                  # same content: the release copy is already staged
            dst = merged / rel
            dst.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(ip, dst)
            report["added_local"].append(rel)
            continue
        local = digest(ip) != digest(bp)
        if not local:
            if np_ is None:
                report["removed_upstream"].append(rel)
            elif digest(bp) != digest(np_):
                report["upstream"].append(rel)
            continue
        if np_ is None:
            conflicts.append((rel, "changed locally, removed by the release"))
            continue
        if digest(bp) == digest(np_):                     # release did not touch it: keep ours
            shutil.copy2(ip, merged / rel)
            report["kept"].append(rel)
            continue
        dst = merged / rel
        shutil.copy2(ip, dst)
        r = subprocess.run(["git", "merge-file", "-L", "installed", "-L", "base", "-L", "release",
                            str(dst), str(bp), str(np_)])
        if r.returncode < 0 or r.returncode > 127:
            die(f"git merge-file failed on {rel}")
        if r.returncode > 0:
            conflicts.append((rel, f"{r.returncode} conflict(s)"))
        else:
            report["merged"].append(rel)
    return report, conflicts


def ensure_autoload(merged):
    p = merged / AUTOLOAD
    text = p.read_bytes().decode("utf-8")
    if text.count(ANCHOR) != 1:
        die(f"{AUTOLOAD}: anchor line found {text.count(ANCHOR)} times; add the local guide lines by hand")
    added = []
    for _, _, guide, line in reversed(LOCAL_GUIDES):
        if guide in text:
            continue
        nl = "\r\n" if "\r\n" in text else "\n"
        indent = re.search(r"([ \t]*)" + re.escape(ANCHOR), text).group(1)
        text = text.replace(ANCHOR, ANCHOR + nl + indent + line, 1)
        added.append(guide)
    p.write_bytes(text.encode("utf-8"))
    return added


def lint(root):
    hits = Counter()
    for p in (root / "Guides-Forever").rglob("*.lua"):
        rel = p.relative_to(root).as_posix()
        for line in p.read_bytes().decode("utf-8", "replace").replace("\r", "").split("\n"):
            s = line.strip()
            for name, rx in LINT.items():
                if rx.search(s):
                    hits[(rel, name, s)] += 1
    return hits


def new_lint(merged, installed):
    return sorted((lint(merged) - lint(installed)).elements())


def check(merged):
    """Regenerate the local guides, compile every Lua file, run the guide tests. Returns error list."""
    errors = []
    for gen, test, guide, _ in LOCAL_GUIDES:
        out = merged / LEVELING / guide
        r = subprocess.run([sys.executable, "-I", str(HERE / gen), str(merged), str(out)], capture_output=True, text=True)
        print(f"  {gen}: {r.stdout.strip().splitlines()[0] if r.stdout.strip() else ''}")
        if r.returncode:
            errors.append(f"{gen}: {r.stderr.strip()[-400:]}")
            continue
        r = subprocess.run([str(LUA), str(HERE / test), str(out)], capture_output=True, text=True)
        print(f"  {test}: {(r.stdout or r.stderr).strip().splitlines()[0]}")
        if r.returncode:
            errors.append(f"{test}: {r.stderr.strip()[-400:]}")
    bad = 0
    for p in merged.rglob("*.lua"):
        if subprocess.run([str(LUAC), "-p", str(p)], capture_output=True).returncode:
            errors.append(f"luac: {p.relative_to(merged)}")
            bad += 1
    for p in merged.rglob("*"):
        if p.is_file() and p.suffix in (".lua", ".xml", ".toc") and MARKER.search(p.read_bytes()):
            errors.append(f"merge markers left in {p.relative_to(merged)}")
    print(f"  luac: {sum(1 for _ in merged.rglob('*.lua')) - bad} Lua files compile")
    return errors


def install(merged, target, release_root=None):
    live = target.resolve() == (INTERFACE / "AddOns" / ADDON).resolve()
    old_rev, new_rev = revision(target), revision(merged)
    backup_root = INTERFACE if live else target.parent
    backup = backup_root / f"{ADDON}.backup-1.6.{old_rev}-{datetime.date.today().isoformat()}"
    if backup.exists():
        die(f"backup folder already exists: {backup}")
    shutil.copytree(target, backup)
    if len(files(backup)) != len(files(target)):
        die("backup is incomplete; nothing installed")
    src, dst = files(merged), files(target)
    changed = [rel for rel, p in src.items() if rel not in dst or digest(p) != digest(dst[rel])]
    removed = [rel for rel in dst if rel not in src]
    for rel in changed:
        out = target / rel
        out.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src[rel], out)
    for rel in removed:
        (target / rel).unlink()
    after = files(target)
    mismatch = [rel for rel, p in src.items() if rel not in after or digest(p) != digest(after[rel])]
    if mismatch or len(after) != len(src):
        die(f"install verification failed ({len(mismatch)} mismatches); restore from {backup}")
    print(f"Installed 1.6.{new_rev}: {len(changed)} files written, {len(removed)} removed, "
          f"all {len(after)} hashes verified. Backup: {backup}")
    if live and release_root is not None:
        new_pristine = INTERFACE / f"{ADDON}.pristine-1.6.{revision(release_root)}"
        if not new_pristine.exists():
            shutil.copytree(release_root, new_pristine)
        for rev, d in pristine_dirs():
            if d != new_pristine:
                shutil.rmtree(d)
        print(f"Pristine base is now {new_pristine.name}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("rar", nargs="?")
    ap.add_argument("--dry-run", action="store_true", help="stage and check only; install nothing")
    ap.add_argument("--install", metavar="STAGING", help="install a staging folder resolved by hand")
    ap.add_argument("--install-dir", help="testing: merge into this folder instead of the live addon")
    ap.add_argument("--base", help="testing: use this pristine folder as the merge base")
    a = ap.parse_args()

    if a.install:
        work = Path(a.install)
        merged, release = work / "merged", work / "release" / ADDON
        ensure_autoload(merged)
        errors = check(merged)
        errors += [f"new guide typo ({n}) in {r}: {s[:100]}" for r, n, s in new_lint(merged, INTERFACE / "AddOns" / ADDON)]
        if errors:
            die("checks failed:\n  " + "\n  ".join(errors))
        install(merged, INTERFACE / "AddOns" / ADDON, release if release.exists() else None)
        return
    if not a.rar:
        ap.error("give the release .rar, or --install <staging>")

    installed = Path(a.install_dir) if a.install_dir else INTERFACE / "AddOns" / ADDON
    if a.base:
        base = Path(a.base)
    else:
        bases = pristine_dirs()
        if not bases:
            die("no pristine base folder found next to the addon")
        base = bases[-1][1]
    work = Path(tempfile.mkdtemp(prefix="zygor-merge-"))
    print(f"Work folder: {work}")
    release = extract(Path(a.rar), work)
    rb, rn, ri = revision(base), revision(release), revision(installed)
    print(f"Installed {ri}, pristine base {rb}, release {rn}")
    if ri != rb and not a.base:
        die(f"installed revision {ri} differs from the pristine base {rb}; find the right base first")
    if rn is None or rn <= rb:
        die(f"release {rn} is not newer than the installed {rb}")

    report, conflicts = stage(installed, base, release, work)
    for k, v in report.items():
        print(f"  {k}: {len(v)}" + (f"  ({', '.join(v)})" if v and k != "upstream" else ""))
    merged = work / "merged"
    if conflicts:
        print("Conflicts; resolve them in the staging folder, then run --install:")
        for rel, why in conflicts:
            print(f"  {merged / rel}: {why}")
        print(f'  python -I "{Path(__file__)}" --install "{work}"')
        sys.exit(2)
    added = ensure_autoload(merged)
    if added:
        print(f"  Autoload.xml: re-added {', '.join(added)}")
    errors = check(merged)
    errors += [f"new guide typo ({n}) in {r}: {s[:100]}" for r, n, s in new_lint(merged, installed)]
    if errors:
        print(f'Fix these in the staging folder, then: python -I "{Path(__file__)}" --install "{work}"')
        die("checks failed:\n  " + "\n  ".join(errors) + f"\n  staging left in {work}", 2)
    if a.dry_run:
        print(f"Dry run: nothing installed. Staging: {merged}")
        return
    install(merged, installed, release)


if __name__ == "__main__":
    main()

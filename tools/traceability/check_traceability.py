#!/usr/bin/env python3
"""Check behaviour -> test traceability. See ../SKILL.md. Stdlib only."""
import argparse, collections, re, sys
from pathlib import Path

ID = re.compile(r"\bB-[A-Z][A-Z0-9]{1,5}-\d{3}\b")
ROW = re.compile(r"^\|\s*(B-[^|\s]*)\s*\|(.*)\|\s*(ADR-\d{4}|-|)\s*\|\s*([a-z]+)\s*\|\s*$")
STATUSES = {"planned", "implemented", "deprecated"}
SKIP_DIRS = {".git", "node_modules", ".deps", "__pycache__"}


def parse_spec(path, errs):
    rows = {}
    for n, ln in enumerate(path.read_text().splitlines(), 1):
        if not ln.startswith("| B-"):
            continue
        m = ROW.match(ln)
        if not m:
            errs.append(f"{path}:{n}: cannot parse row (need | ID | text | ADR-NNNN or - | status |)")
            continue
        bid, text, adr, status = m.group(1), m.group(2).strip(), m.group(3), m.group(4)
        if not ID.fullmatch(bid):
            errs.append(f"{path}:{n}: malformed ID '{bid}' (want B-AREA-NNN)")
            continue
        if bid in rows:
            errs.append(f"{path}:{n}: duplicate ID {bid}")
        if status not in STATUSES:
            errs.append(f"{path}:{n}: {bid} has status '{status}', want one of {sorted(STATUSES)}")
        rows[bid] = {"text": text, "adr": adr, "status": status, "line": n}
    return rows


def scan_tests(root):
    found = collections.defaultdict(set)
    for p in root.rglob("*"):
        if p.is_file() and not (set(p.parts) & SKIP_DIRS):
            try:
                text = p.read_text()
            except (UnicodeDecodeError, OSError):
                continue
            for bid in set(ID.findall(text)):
                found[bid].add(str(p))
    return found


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("cmd", nargs="?", default="check", choices=["check", "new-id"])
    ap.add_argument("area", nargs="?")
    ap.add_argument("--spec", default="docs/BEHAVIOURS.md")
    ap.add_argument("--tests", default="tests")
    ap.add_argument("--adr", default="docs/adr")
    ap.add_argument("--strict", action="store_true", help="planned behaviours also need tests")
    ap.add_argument("--report", action="store_true")
    a = ap.parse_args()
    errs = []
    spec_path = Path(a.spec)
    if not spec_path.exists():
        sys.exit(f"spec not found: {spec_path}")
    rows = parse_spec(spec_path, errs)

    if a.cmd == "new-id":
        if not a.area or not re.fullmatch(r"[A-Z][A-Z0-9]{1,5}", a.area):
            sys.exit("usage: new-id AREA (2-6 capitals/digits)")
        used = [int(b.rsplit("-", 1)[1]) for b in rows if b.startswith(f"B-{a.area}-")]
        print(f"B-{a.area}-{max(used, default=0) + 1:03d}")
        return

    tests_dir = Path(a.tests)
    tests = scan_tests(tests_dir) if tests_dir.is_dir() else {}
    if not tests_dir.is_dir():
        errs.append(f"tests directory not found: {tests_dir}")
    adr_dir = Path(a.adr)
    for bid, r in rows.items():
        covered = bid in tests
        if r["status"] == "implemented" and not covered:
            errs.append(f"{bid}: implemented but no test mentions it")
        if a.strict and r["status"] == "planned" and not covered:
            errs.append(f"{bid}: planned and (strict) no test mentions it")
        if r["adr"] not in ("", "-"):
            num = r["adr"].split("-")[1]
            if adr_dir.is_dir() and not list(adr_dir.glob(f"{num}-*.md")):
                errs.append(f"{bid}: refers to {r['adr']} but no such ADR file in {adr_dir}")
    for bid, files in sorted(tests.items()):
        if bid not in rows:
            errs.append(f"{bid}: mentioned in {sorted(files)[0]} but not in {spec_path}")

    if a.report:
        by = collections.defaultdict(lambda: collections.Counter())
        for bid, r in rows.items():
            area = bid.split("-")[1]
            by[area][r["status"]] += 1
            by[area]["tested" if bid in tests else "untested"] += 1
        print(f"{'area':8} {'planned':>8} {'impl':>6} {'depr':>6} {'tested':>7} {'untested':>9}")
        for area, c in sorted(by.items()):
            print(f"{area:8} {c['planned']:8d} {c['implemented']:6d} {c['deprecated']:6d} {c['tested']:7d} {c['untested']:9d}")
    for e in errs:
        print("ERROR:", e)
    print(f"{len(rows)} behaviours, {len(tests)} referenced by tests, {len(errs)} problem(s)")
    sys.exit(1 if errs else 0)


if __name__ == "__main__":
    main()

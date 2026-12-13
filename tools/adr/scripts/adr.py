#!/usr/bin/env python3
"""ADR helper: new | index | status | check. Stdlib only. See ../SKILL.md."""
import argparse, datetime, os, re, subprocess, sys
from pathlib import Path

STATUSES = ["proposed", "accepted", "rejected", "deprecated", "superseded"]
TRANSITIONS = {
    "proposed": {"accepted", "rejected"},
    "accepted": {"deprecated", "superseded"},
    "rejected": set(), "deprecated": {"superseded"}, "superseded": set(),
}
FILE_RE = re.compile(r"^(\d{4})-([a-z0-9]+(?:-[a-z0-9]+)*)\.md$")
START, END = "<!-- adr-index:start -->", "<!-- adr-index:end -->"
TEMPLATE = Path(__file__).resolve().parent.parent / "templates" / "adr-template.md"


def adr_files(d):
    return sorted(p for p in d.glob("*.md") if FILE_RE.match(p.name))


def field(text, name):
    m = re.search(rf"^\* {name}:[ \t]*(.*)$", text, re.M)
    return m.group(1).strip() if m else None


def set_field(text, name, value):
    line = f"* {name}: {value}".rstrip()
    if re.search(rf"^\* {name}:.*$", text, re.M):
        return re.sub(rf"^\* {name}:.*$", line.replace("\\", "\\\\"), text, count=1, flags=re.M)
    raise SystemExit(f"field '{name}' not found")


def title(text):
    m = re.match(r"#\s+(.+)", text)
    return m.group(1).strip() if m else "(no title)"


def slug(t):
    s = re.sub(r"[^a-z0-9]+", "-", t.lower()).strip("-")
    if not s:
        raise SystemExit("title produces an empty slug")
    return s


def render_index(d):
    rows = ["| ADR | Title | Status |", "|---|---|---|"]
    for p in adr_files(d):
        t = p.read_text()
        num = FILE_RE.match(p.name).group(1)
        st = field(t, "Status") or "?"
        by = field(t, "Superseded by")
        if st == "superseded" and by:
            target = next((q.name for q in adr_files(d) if q.name.startswith(by + "-")), None)
            st = f"superseded by [{by}]({target})" if target else f"superseded by {by}"
        rows.append(f"| [{num}]({p.name}) | {title(t)} | {st} |")
    return "\n".join(rows)


def write_index(d):
    readme = d / "README.md"
    block = f"{START}\n{render_index(d)}\n{END}"
    if readme.exists() and START in readme.read_text() and END in readme.read_text():
        t = readme.read_text()
        new = re.sub(re.escape(START) + r".*?" + re.escape(END), lambda m: block, t, flags=re.S)
    else:
        new = ("# Architecture decision records\n\nDecisions are recorded with the `adr` workflow: one Markdown file per decision, "
               "numbered, written before implementation. Accepted ADRs are immutable; a changed decision gets a new ADR that supersedes the old one.\n\n"
               f"{block}\n")
    readme.write_text(new)
    return readme


def cmd_new(a):
    d = Path(a.dir); d.mkdir(parents=True, exist_ok=True)
    nums = [int(FILE_RE.match(p.name).group(1)) for p in adr_files(d)]
    n = max(nums, default=0) + 1
    path = d / f"{n:04d}-{slug(a.title)}.md"
    body = TEMPLATE.read_text()
    # Only these three tokens are filled in; every other {placeholder} is for the author to replace.
    for token, value in (("{title}", a.title), ("{date}", datetime.date.today().isoformat()),
                         ("{deciders}", os.environ.get("ADR_DECIDERS", "TBD"))):
        body = body.replace(token, value)
    path.write_text(body)
    write_index(d)
    print(path)


def cmd_index(a):
    print(write_index(Path(a.dir)))


def find(d, num):
    for p in adr_files(d):
        if p.name.startswith(f"{int(num):04d}-"):
            return p
    raise SystemExit(f"no ADR numbered {num}")


def cmd_status(a):
    d = Path(a.dir); p = find(d, a.number); t = p.read_text()
    cur = field(t, "Status")
    if a.new not in STATUSES:
        raise SystemExit(f"status must be one of {STATUSES}")
    if a.new not in TRANSITIONS.get(cur, set()):
        raise SystemExit(f"cannot move {p.name} from '{cur}' to '{a.new}' (allowed: {sorted(TRANSITIONS.get(cur, set())) or 'none'})")
    if a.new == "superseded":
        if not a.by:
            raise SystemExit("--by NNNN is required when superseding")
        q = find(d, a.by)
        if q == p:
            raise SystemExit("an ADR cannot supersede itself")
        t = set_field(t, "Superseded by", f"{int(a.by):04d}")
        q.write_text(set_field(q.read_text(), "Supersedes", f"{int(a.number):04d}"))
    t = set_field(t, "Status", a.new)
    p.write_text(t)
    write_index(d)
    print(f"{p.name}: {cur} -> {a.new}")


def git_show(path):
    r = subprocess.run(["git", "show", f"HEAD:{path}"], capture_output=True, text=True)
    return r.stdout if r.returncode == 0 else None


def strip_status_lines(t):
    return re.sub(r"^\* (Status|Superseded by|Supersedes):.*$", "", t, flags=re.M)


def cmd_check(a):
    d = Path(a.dir); errs = []
    if not d.is_dir():
        raise SystemExit(f"{d} not found")
    for p in d.glob("*.md"):
        if p.name != "README.md" and not FILE_RE.match(p.name):
            errs.append(f"{p.name}: file name must be NNNN-kebab-title.md")
    files = adr_files(d)
    nums = [int(FILE_RE.match(p.name).group(1)) for p in files]
    if nums != list(range(1, len(nums) + 1)):
        errs.append(f"numbers must be unique and contiguous from 0001, found {nums}")
    for p in files:
        t = p.read_text(); st = field(t, "Status")
        if not t.startswith("# "):
            errs.append(f"{p.name}: first line must be a '# Title' heading")
        if st not in STATUSES:
            errs.append(f"{p.name}: Status '{st}' is not one of {STATUSES}")
        if field(t, "Date") is None:
            errs.append(f"{p.name}: missing Date")
        by = field(t, "Superseded by")
        if st == "superseded":
            if not by:
                errs.append(f"{p.name}: superseded but 'Superseded by' is empty")
            else:
                try:
                    q = find(d, by)
                    if field(q.read_text(), "Supersedes") != f"{int(FILE_RE.match(p.name).group(1)):04d}":
                        errs.append(f"{q.name}: should say 'Supersedes: {FILE_RE.match(p.name).group(1)}'")
                except SystemExit as e:
                    errs.append(f"{p.name}: {e}")
        elif by:
            errs.append(f"{p.name}: has 'Superseded by' but status is '{st}'")
        if st == "accepted":
            chosen = re.search(r"^Chosen option:.*$", t, re.M)
            if not chosen:
                errs.append(f"{p.name}: accepted but has no 'Chosen option:' in Decision outcome")
            elif "{" in chosen.group(0):
                errs.append(f"{p.name}: accepted but the chosen option is still a template placeholder")
            # whole-line template placeholders such as '{Describe the situation...}' or '* {driver 1}'
            for ln in t.splitlines():
                if re.match(r"^(\* |- )?\{[^{}]+\}$", ln.strip()):
                    errs.append(f"{p.name}: accepted but still contains template placeholder: {ln.strip()[:50]}")
                    break
    readme = d / "README.md"
    if not readme.exists() or render_index(d) not in readme.read_text():
        errs.append("README.md index is stale: run 'index'")
    if a.immutable:
        for p in files:
            rel = str(p)
            old = git_show(rel)
            if old is None:
                continue
            if field(old, "Status") in ("accepted", "deprecated", "superseded"):
                if strip_status_lines(old) != strip_status_lines(p.read_text()):
                    errs.append(f"{p.name}: accepted ADR body changed; write a new ADR that supersedes it")
    for e in errs:
        print("ERROR:", e)
    print(f"{len(files)} ADRs checked, {len(errs)} problem(s)")
    sys.exit(1 if errs else 0)


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--dir", default="docs/adr")
    sp = ap.add_subparsers(dest="cmd", required=True)
    n = sp.add_parser("new"); n.add_argument("title"); n.set_defaults(f=cmd_new)
    i = sp.add_parser("index"); i.set_defaults(f=cmd_index)
    s = sp.add_parser("status"); s.add_argument("number"); s.add_argument("new"); s.add_argument("--by"); s.set_defaults(f=cmd_status)
    c = sp.add_parser("check"); c.add_argument("--immutable", action="store_true"); c.set_defaults(f=cmd_check)
    a = ap.parse_args(); a.f(a)


if __name__ == "__main__":
    main()

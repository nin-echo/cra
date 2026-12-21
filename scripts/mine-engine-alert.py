#!/usr/bin/env python3
"""mine-engine-alert.py [days]: has the engine lacked a Chrome security fix for more than <days> days (default 3)?

A fork builds on the engine upstream publishes (scripts/fetch-engine.sh), so it waits for upstream to follow Chrome.
Upstream's own check (scripts/engine-security.py) says so the hour a fix is missing; a day of that is normal. This one
exits 1 only once Chrome published the fix more than <days> days ago, which is when the fork's owner should know:
.github/workflows/mine.yml runs it daily and GitHub mails the failed run. docs/release.md, "A fork's engine".
"""
from datetime import datetime, timedelta, timezone
from pathlib import Path
import importlib.util
import os
import sys

ROOT = Path(__file__).resolve().parents[1]
spec = importlib.util.spec_from_file_location("engine_security", ROOT / "scripts/engine-security.py")
es = importlib.util.module_from_spec(spec)
sys.modules["engine_security"] = es  # dataclasses look their module up
spec.loader.exec_module(es)


def overdue(report, now: datetime, days: int) -> list:
    """The fixes the engine lacks that Chrome published more than `days` days before `now`."""
    return [f for f in report.open_fixes if f.post is None or now - f.post.published > timedelta(days=days)]


def main(argv: list) -> int:
    days = int(argv[1]) if len(argv) > 1 else 3
    data = os.environ.get("CRA_ENGINE_SECURITY_DATA")
    patches = Path(os.environ.get("CRA_ENGINE_PATCHES") or ROOT / "engine/chromium/patches")
    try:
        report = es.assess(es.Source(Path(data) if data else None), es.pinned_engine(), es.patched_bugs(patches))
    except es.Unreadable as error:
        print(error, file=sys.stderr)
        return 1
    now = datetime.now(timezone.utc)
    late = overdue(report, now, days)
    print(f"Engine: {es.show(report.engine)}. Chrome stable for Mac: {es.show(report.stable)}.")
    if not late:
        waiting = len(report.open_fixes)
        print(f"No security fix has been missing for more than {days} days"
              + (f" ({waiting} published more recently)." if waiting else "."))
        return 0
    print(f"Missing for more than {days} days:")
    for f in late:
        since = f"published {f.post.published:%d %b %Y}, {(now - f.post.published).days} days ago" if f.post else "undated"
        wild = "; exploited in the wild" if f.in_the_wild else ""
        fixed = f"; fixed in {es.show(f.fixed_in)}" if f.fixed_in else ""
        print(f"  {f.severity:8} {f.cve} {f.what}; {since}{wild}{fixed}")
    return 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))

#!/usr/bin/env python3
"""scripts/mine-engine-alert.py on Tests/Fixtures/EngineSecurity (Tests/test_engine_security.py says what is in it):
Chrome published CVE-2026-134401 on 23 Nov 2026 and the engine 159.0.8154.13 lacked it. A fork is told once that has
lasted more than three days, not before, and not at all on the build that has the fix."""
from datetime import datetime, timedelta, timezone
from pathlib import Path
import importlib.util
import os
import subprocess
import sys
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]
FIXTURES = ROOT / "Tests/Fixtures/EngineSecurity"

spec = importlib.util.spec_from_file_location("mine_engine_alert", ROOT / "scripts/mine-engine-alert.py")
alert = importlib.util.module_from_spec(spec)
spec.loader.exec_module(alert)
es = alert.es
POSTED = datetime(2026, 11, 23, 20, 52, 51, tzinfo=timezone.utc)  # 12:52 in California


class Overdue(unittest.TestCase):
    def setUp(self):
        self.report = es.assess(es.Source(FIXTURES), (159, 0, 8154, 13))

    def test_a_fix_missing_for_two_days_is_upstreams_usual_delay(self):
        self.assertTrue(self.report.open_fixes)
        self.assertEqual(alert.overdue(self.report, POSTED + timedelta(days=2), 3), [])

    def test_a_fix_missing_for_four_days_is_told(self):
        late = alert.overdue(self.report, POSTED + timedelta(days=4), 3)
        self.assertIn("CVE-2026-134401", [f.cve for f in late])

    def test_the_build_with_the_fix_has_nothing_to_tell(self):
        report = es.assess(es.Source(FIXTURES), (159, 0, 8154, 45))
        self.assertEqual(alert.overdue(report, POSTED + timedelta(days=400), 3), [])


class CommandLine(unittest.TestCase):
    def run_on(self, engine):
        patches = Path(tempfile.mkdtemp())  # an empty series: the fixtures predate Cra's own security patches
        (patches / "series").write_text("")
        env = dict(os.environ, ENGINE_VERSION=engine, CRA_ENGINE_SECURITY_DATA=str(FIXTURES),
                   CRA_ENGINE_PATCHES=str(patches))
        return subprocess.run([sys.executable, "-I", str(ROOT / "scripts/mine-engine-alert.py"), "3"], env=env,
                              capture_output=True, text=True, cwd=ROOT)

    def test_it_fails_and_names_the_fix_long_after_the_post(self):
        r = self.run_on("159.0.8154.13")
        self.assertEqual(r.returncode, 1, r.stdout + r.stderr)
        self.assertIn("CVE-2026-134401", r.stdout)
        self.assertIn("Critical", r.stdout)

    def test_it_passes_on_the_build_with_the_fix(self):
        r = self.run_on("159.0.8154.45")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)


if __name__ == "__main__":
    unittest.main()

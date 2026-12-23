"""Isolated future jobs: static only; never installed or promoted by this test."""
import json
import math
import pathlib
import unittest
from validate_levels import check

ROOT = pathlib.Path("tools/content/fixtures/future")
EXPECTED = [
    ("woodland_margin", 16, 110, 1, "estate"),
    ("estate_roundup", 17, 120, 2, "estate"),
    ("golden_hill", 18, 130, 3, "estate"),
    ("marsh_patrol", 19, 140, 2, "romney_marsh"),
    ("ditchside_gathering", 20, 150, 3, "romney_marsh"),
    ("tess_grand_trial", 21, 160, 4, "romney_marsh"),
]

class FutureFixtures(unittest.TestCase):
    def test_future_geometry_and_identity(self):
        ids = set()
        for name, order, count, gates, env in EXPECTED:
            with self.subTest(job=name):
                j = json.loads((ROOT / (name + ".json")).read_text())
                self.assertEqual((j["id"], j["order"], len(j["sheep"]), len(j["gates"]), j["environment"]),
                                 (name, order, count, gates, env))
                self.assertEqual(check(j)[0], [])
                self.assertEqual(j["gates"][-1]["id"], "pen_entry")
                self.assertEqual([s["trigger"] for s in j["tutorial"]], ["move", "gate", "win"])
                points = [s["p"] for s in j["sheep"]]
                self.assertGreaterEqual(min(math.dist(a,b) for i,a in enumerate(points) for b in points[:i]), 1.49)
                for s in j["sheep"]:
                    self.assertTrue(s["id"].startswith(name + "-"))
                    self.assertNotIn(s["id"], ids)
                    ids.add(s["id"])
        self.assertEqual(len(ids), 810)

if __name__ == "__main__":
    unittest.main()

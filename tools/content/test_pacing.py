"""Compare the installed short casts with archived longer routes."""
import json
import math
import pathlib
import unittest
from validate_levels import check

ROOT = pathlib.Path("tools/content/fixtures")
class PacingTests(unittest.TestCase):
    def test_alternatives(self):
        for name in ("downland_drive", "chalk_ridge", "three_gate_trial"):
            with self.subTest(job=name):
                original = json.loads((ROOT / "long_course" / (name + ".json")).read_text())
                variant = json.loads((pathlib.Path("content/levels") / (name + ".json")).read_text())
                self.assertEqual(check(variant)[0], [])
                # Same field, fence for fence. Only the cast and the words are shorter.
                free=("dog","sheep","objective","tutorial")
                self.assertEqual({k:v for k,v in original.items() if k not in free}, {k:v for k,v in variant.items() if k not in free})
                self.assertEqual([t["trigger"] for t in original["tutorial"]], [t["trigger"] for t in variant["tutorial"]])
                yaw={s["id"]:s["yaw"] for s in original["sheep"]}
                self.assertLess(len(variant["sheep"]), len(yaw))
                for s in variant["sheep"]: self.assertEqual(s["yaw"], yaw[s["id"]])
                p = [s["p"] for s in variant["sheep"]]
                self.assertGreaterEqual(min(math.dist(a,b) for i,a in enumerate(p) for b in p[:i]), 1.49)
                self.assertGreaterEqual(min(math.dist(a,variant["dog"]["p"]) for a in p), 6)
                gate=variant["gates"][0]
                mid=[(a+b)/2 for a,b in zip(gate["a"],gate["b"])]
                mean=lambda job: sum(math.dist(s["p"],mid) for s in job["sheep"])/len(job["sheep"])
                self.assertLess(mean(variant),0.65*mean(original))

if __name__ == "__main__":
    unittest.main()

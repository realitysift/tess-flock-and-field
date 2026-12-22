"""TF v1.1 campaign data tests; static only, no engine."""
import json, pathlib, unittest
from validate_levels import check
ACTIVE=pathlib.Path("content/levels")
CANDIDATES=pathlib.Path("tools/content/fixtures/candidates")
TRIGGERS={"move","look","approach","release","gather","focus","bark","nip","gate","win"}
def load(folder):
    return [json.loads(p.read_text()) for p in sorted(folder.glob("*.json"))]
class CampaignTests(unittest.TestCase):
    def test_active_tutorial_contract(self):
        for j in load(ACTIVE):
            with self.subTest(job=j["id"]):
                self.assertIn(j.get("environment"),{"offham","mereworth","faversham"})
                steps=j["tutorial"]
                self.assertEqual(len({s["id"] for s in steps}),len(steps))
                for s in steps:
                    self.assertEqual(set(s),{"id","text","trigger"})
                    self.assertTrue(s["text"].strip())
                    self.assertIn(s["trigger"],TRIGGERS)
                if j["order"] <= 4:
                    self.assertTrue(steps)
                    self.assertEqual(steps[-1]["trigger"],"win")
    def test_active_geometry(self):
        for j in load(ACTIVE):
            with self.subTest(job=j["id"]):
                self.assertEqual(check(j)[0],[])
    def test_candidate_geometry(self):
        for j in load(CANDIDATES):
            with self.subTest(job=j["id"]):
                self.assertEqual(check(j)[0],[])
    def test_campaign_identity_and_order(self):
        # A promoted candidate must be removed from the fixture folder.
        jobs=load(ACTIVE)+load(CANDIDATES)
        self.assertEqual(len({j["id"] for j in jobs}),len(jobs))
        self.assertEqual(sorted(j["order"] for j in jobs),list(range(1,len(jobs)+1)))
        ids=[s["id"] for j in jobs for s in j["sheep"]]
        self.assertEqual(len(set(ids)),len(ids))
if __name__=="__main__":
    unittest.main()

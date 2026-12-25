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
                self.assertIn(j.get("environment"),{"offham","mereworth","faversham","weald","north_downs","estate","romney_marsh"})
                steps=j["tutorial"]
                self.assertEqual(len({s["id"] for s in steps}),len(steps))
                for s in steps:
                    self.assertEqual(set(s),{"id","text","trigger"})
                    self.assertTrue(s["text"].strip())
                    self.assertIn(s["trigger"],TRIGGERS)
                if j["order"] <= 7:
                    self.assertTrue(steps)
                    self.assertEqual(steps[-1]["trigger"],"win")
    def test_active_geometry(self):
        for j in load(ACTIVE):
            with self.subTest(job=j["id"]):
                self.assertEqual(check(j)[0],[])
    def test_active_meadow_guidance(self):
        for j in load(ACTIVE):
            if j["id"] in {"orchard_edge", "long_meadow"}:
                with self.subTest(job=j["id"]):
                    self.assertEqual([s["trigger"] for s in j["tutorial"]], ["gather", "gate", "win"])
                    self.assertIn("pen", j["tutorial"][-1]["text"])
    def test_orchard_progression(self):
        jobs={j["id"]:j for j in load(ACTIVE)+load(CANDIDATES)}
        for key, order, count, gates in [("orchard_rows",7,32,1),("the_turning_gate",8,38,2),("orchard_sweep",9,46,2)]:
            if key not in jobs: continue
            j=jobs[key]
            with self.subTest(job=key):
                self.assertEqual((j["order"],len(j["sheep"]),len(j["gates"])),(order,count,gates))
                self.assertEqual(j["environment"],"faversham")
                self.assertEqual([s["trigger"] for s in j["tutorial"]],["gather","gate","win"])
    def test_weald_progression(self):
        jobs={j["id"]:j for j in load(ACTIVE)+load(CANDIDATES)}
        expected=[("valley_gathering",10,54,1),("streamside_drive",11,62,2),("hill_and_hollow",12,70,3)]
        for key,order,count,gates in expected:
            self.assertIn(key,jobs)
            j=jobs[key]
            with self.subTest(job=key):
                self.assertEqual((j["order"],len(j["sheep"]),len(j["gates"])),(order,count,gates))
                self.assertEqual(j["environment"],"weald")
                self.assertEqual(j["gates"][-1]["id"],"pen_entry")
                self.assertEqual([s["trigger"] for s in j["tutorial"]],["move","gate","win"])
    def test_north_downs_progression(self):
        jobs={j["id"]:j for j in load(ACTIVE)+load(CANDIDATES)}
        expected=[("downland_drive",13,80,1),("chalk_ridge",14,90,2),("three_gate_trial",15,100,3)]
        for key,order,count,gates in expected:
            self.assertIn(key,jobs)
            j=jobs[key]
            with self.subTest(job=key):
                self.assertEqual((j["order"],len(j["sheep"]),len(j["gates"])),(order,count,gates))
                self.assertEqual(j["environment"],"north_downs")
                self.assertEqual(j["farm"],"North Downs Chalk Farm")
                self.assertEqual(j["gates"][-1]["id"],"pen_entry")
                self.assertEqual([s["trigger"] for s in j["tutorial"]],["move","gate","win"])
                self.assertIn("pen",j["tutorial"][-1]["text"])
    def test_last_farms_progression(self):
        jobs={j["id"]:j for j in load(ACTIVE)}
        self.assertEqual(sorted(j["order"] for j in jobs.values()),list(range(1,22)))
        expected=[("woodland_margin",16,110,1,"estate"),("estate_roundup",17,120,2,"estate"),
                  ("golden_hill",18,130,3,"estate"),("marsh_patrol",19,140,2,"romney_marsh"),
                  ("ditchside_gathering",20,150,3,"romney_marsh"),("tess_grand_trial",21,160,4,"romney_marsh")]
        for key,order,count,gates,farm in expected:
            j=jobs[key]
            with self.subTest(job=key):
                self.assertEqual((j["order"],len(j["sheep"]),len(j["gates"]),j["environment"]),(order,count,gates,farm))
                self.assertEqual(j["gates"][-1]["id"],"pen_entry")
                staged=[s["start_stage"] for s in j["sheep"] if "start_stage" in s]
                if gates>2:
                    # Every paddock starts with its own group.
                    self.assertEqual(len(staged),count)
                    self.assertEqual(set(staged),set(range(gates)))
                else: self.assertEqual(staged,[])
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

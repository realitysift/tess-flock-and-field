"""Regression fixtures: prove audit detects known malformed levels."""
import copy, json, pathlib, unittest
from validate_levels import check
BASE=json.loads(pathlib.Path("content/levels/first_paddock.json").read_text())
class TestStaticValidation(unittest.TestCase):
 def test_clean(self):
  errors,m=check(BASE); self.assertEqual(errors,[]);self.assertEqual(m["sheep"],6)
 def test_duplicate_id(self):
  j=copy.deepcopy(BASE);j["sheep"][1]["id"]=j["sheep"][0]["id"]
  self.assertTrue(any("duplicate sheep" in e for e in check(j)[0]))
 def test_blocked_spawn(self):
  j=copy.deepcopy(BASE);j["sheep"][0]["p"]=[-25,0]
  self.assertTrue(any("blocked sheep spawn" in e for e in check(j)[0]))
 def test_fence_across_gate(self):
  j=copy.deepcopy(BASE);j["fences"].append({"a":[-3,-10],"b":[3,-10]})
  e,m=check(j);self.assertTrue(any("obstructed gate" in x for x in e));self.assertEqual(m["pen_slots"],0)
 def test_too_narrow(self):
  j=copy.deepcopy(BASE);j["gates"][0]["b"]=[-2,-10]
  self.assertTrue(any("narrow gate" in e for e in check(j)[0]))
 def test_isolated_sheep(self):
  j=copy.deepcopy(BASE);j["fences"].append({"a":[-25,10],"b":[25,10]})
  self.assertTrue(any("unreachable sheep" in e for e in check(j)[0]))
if __name__=="__main__":unittest.main()

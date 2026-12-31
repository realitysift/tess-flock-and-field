"""Audit the starts using the five-metre neighbour radius in Flock.sample_group."""
import json
from math import dist
from pathlib import Path
import unittest


def groups(sheep):
    loose = [s["p"] for s in sheep]
    while loose:
        group = [loose.pop()]
        # A chain of close pairs is already one flock, even if its ends are far apart.
        for point in group:
            for other in loose.copy():
                if dist(point, other) <= 5:
                    loose.remove(other)
                    group.append(other)
        yield len(group)


class Gathering(unittest.TestCase):
    def test_scattered_flock(self):
        for path in sorted(Path("content/levels").glob("*.json")):
            with self.subTest(level=path.stem):
                job = json.loads(path.read_text())
                sizes = list(groups(job["sheep"]))
                self.assertLessEqual(max(sizes), 4)
                self.assertTrue({1, 2, 3}.issubset(sizes), sizes)
                if job["order"] >= 10:
                    self.assertGreaterEqual(len(sizes), 8)
                for sheep in job["sheep"]:
                    self.assertGreater(dist(sheep["p"], job["dog"]["p"]), 7.56)

    def test_downland_wings(self):
        job = json.loads(Path("content/levels/downland_drive.json").read_text())
        x = [sheep["p"][0] for sheep in job["sheep"]]
        gate = job["gates"][0]
        self.assertGreaterEqual(sum(u < gate["a"][0] for u in x), 6)
        self.assertGreaterEqual(sum(u > gate["b"][0] for u in x), 6)

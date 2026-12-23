"""Negative and positive controls for the last-field emulator log parser."""
import contextlib
import io
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from heavy_trace import verify, earned


class Trace(unittest.TestCase):
    def test_evidence(self):
        with TemporaryDirectory() as root:
            path = Path(root) / "fixture.json"
            ids = [json.loads(f.read_text())["id"] for f in Path("content/levels").glob("*.json")]
            fixture = {"version":1,"best":dict.fromkeys(ids,1),"settings":{"hints":True,"quality":"balanced"}}
            path.write_text(json.dumps(fixture))
            last, _ = earned(path)
            log = f"""Fields screen title job first_paddock ticks 0 distance 0
Fields screen active job {last} ticks 0 distance 0
Fields controls {last} 5 1 .88 0 0
Fields controls {last} 35 2 0 0 4
Fields controls {last} 55 0 0 0 4
Fields draws {last} balanced n 80 p50_us 340000 p95_us 560000 above_50ms 80
Fields screen paused job {last} ticks 180 distance 4"""
            with contextlib.redirect_stdout(io.StringIO()):
                verify(path,log)
                for before, after in [("paused","results"),("title","paused"),("35 2","35 1"),
                                      ("5 1 ","5 0 "),("55 0","55 2"),("distance 4","distance 0"),
                                      ("n 80","n 9"),("560000","120000"),("active job "+last,"active job other")]:
                    with self.subTest(before=before), self.assertRaises(ValueError):
                        verify(path,log.replace(before,after))
                fixture["best"].pop(last)
                path.write_text(json.dumps(fixture))
                with self.assertRaises(ValueError):
                    verify(path,log)

if __name__ == "__main__":
    unittest.main()

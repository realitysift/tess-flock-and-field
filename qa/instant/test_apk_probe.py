import importlib.util, pathlib, tempfile, unittest, zipfile
MODULE=pathlib.Path(__file__).resolve().parents[2]/"tools/qa/apk_probe.py"
spec=importlib.util.spec_from_file_location("apk_probe",MODULE)
apk_probe=importlib.util.module_from_spec(spec); spec.loader.exec_module(apk_probe)
class ProbeTests(unittest.TestCase):
    def test_missing(self):
        with tempfile.TemporaryDirectory() as t:
            self.assertEqual(apk_probe.probe(pathlib.Path(t)/"absent.apk")["structural_status"],"FAIL")
    def test_fake(self):
        with tempfile.TemporaryDirectory() as t:
            p=pathlib.Path(t)/"fake.apk"; p.write_text("not a zip")
            self.assertEqual(apk_probe.probe(p)["structural_status"],"FAIL")
    def test_html_zip(self):
        with tempfile.TemporaryDirectory() as t:
            p=pathlib.Path(t)/"fake.apk"
            with zipfile.ZipFile(p,"w") as z: z.writestr("index.html","fake")
            self.assertEqual(apk_probe.probe(p)["structural_status"],"FAIL")
    def test_minimum_fixture(self):
        with tempfile.TemporaryDirectory() as t:
            p=pathlib.Path(t)/"fixture.apk"
            with zipfile.ZipFile(p,"w") as z:
                z.writestr("AndroidManifest.xml",b"\x03\x00\x08\x00")
                z.writestr("classes.dex",b"fixture");z.writestr("lib/arm64-v8a/libtest.so",b"fixture")
                z.writestr("assets/project.binary",b"fixture")
            r=apk_probe.probe(p)
            self.assertEqual(r["structural_status"],"PASS")
            self.assertEqual(r["installation_status"],"NOT RUN")
            self.assertEqual(r["signature_status"],"NOT RUN")
if __name__=="__main__": unittest.main()

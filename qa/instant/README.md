# TF-04 pilot — UX / QA
Baseline: 7d4716425705ddfa3fd2ff571a599b9d085b1904, Godot 4.8 Compatibility contract from issue #7.
Run from a clean integrated Godot project:
```
godot --headless --path . --check-only --script game/ui/hud.gd
godot --headless --path . --script qa/instant/hud_smoke.gd
python3 -m unittest discover -s qa/instant -p test_apk_probe.py -v
python3 tools/qa/apk_probe.py /private/path/to/candidate.apk
```
On 22 Dec, the HUD compile and 8 checks passed in an isolated local minimal Godot project (not canonical integrated runtime). Four probe fixture tests passed. The fake minimum ZIP fixture deliberately tests only archive structure; it is **not** a valid signed or runnable Android app. Real APK, Android install, physical multitouch, visual screen review, lifecycle and progression NOT RUN. GitHub connector verified source baseline; direct clone failed SSL. No private refs included.
HUD pilot has title, jobs, Tess selector, settings (supported snapshot keys only), pause/confirm/retry and results, real count/availability/command wiring. Await actual jobs/settings shapes and title/dog preview integration. No new engine or input owner. Lower-left area deliberately reserved for lead joystick. No audio yet. 

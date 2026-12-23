"""Check observed controller states from rendered draws in one fresh process."""
import math
import re
import sys
from pathlib import Path


def verify(log):
    events = []
    for line in log.splitlines():
        match = re.search(r"Fields controls market_garden (\d+) (\d+) ([^ ]+) ([^ ]+) ([^ ]+)", line)
        if not match:
            continue
        tick, mask, axis, yaw, distance = match.groups()
        row = (int(tick), int(mask), float(axis), float(yaw), float(distance))
        if not all(map(math.isfinite, row)):
            raise ValueError("invalid sample")
        events.append(row)
    print("Observed Market Garden controls", events)
    # Require ordered, distinct draws including movement and turn, not just
    # a successful Android input call. Minor batching differences are fine.
    def take(after, mask, low, high):
        for tick, bits, axis, yaw, distance in events:
            if tick > after and bits == mask and low <= axis <= high:
                return tick, yaw, distance
        raise ValueError(f"Missing controls mask {mask} after tick {after}")
    start, angle, origin = take(-1, 3, .38, .48)
    full, _, _ = take(start, 7, .96, 1.001)
    orbit_up, end, travel = take(full, 5, .96, 1.001)
    sprint_up, _, _ = take(orbit_up, 1, .38, .48)
    released, _, _ = take(sprint_up, 0, 0, 0)
    turn = math.remainder(end - angle, math.tau)
    if not -.98 <= turn <= -.66 or travel - origin <= .25:
        raise ValueError(f"Orbit or movement missing {turn} rad {travel-origin} m")
    print(f"ANDROID_GESTURE walk, orbit, sprint, separate lifts and neutral. "
          f"Turn {turn:.3f} rad, travel {travel-origin:.2f} m, release tick {released}")


if __name__ == "__main__":
    verify(Path(sys.argv[1]).read_text(errors="replace"))

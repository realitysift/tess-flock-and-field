"""Require one uninterrupted Android PID, followed by a real cold launch."""
import re
import sys
from pathlib import Path

def verify(log):
    rows = re.findall(r'I/godot\s*\(\s*(\d+)\): Fields screen (\w+) job (\w+)', log)
    if [r[1] for r in rows] != ['title','active','paused','active','results','title']:
        raise ValueError(f'Unexpected lifecycle {rows}')
    if any(r[2] != 'first_paddock' for r in rows):
        raise ValueError('Unexpected start job')
    if len({r[0] for r in rows[:-1]}) != 1 or rows[-1][0] == rows[0][0]:
        raise ValueError(f'Wrong process continuity {rows}')
    print('One process through victory, cold relaunch verified', rows[0][0], rows[-1][0])

if __name__ == '__main__':
    verify(Path(sys.argv[1]).read_text(errors='replace'))

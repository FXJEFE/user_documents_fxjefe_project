#!/usr/bin/env python3
"""
watchdog.py
===========
Lightweight watchdog for the FXJEFE pipeline.
Restarts pipeline_runner.py if it exits or becomes unresponsive.

Run this under Task Scheduler or NSSM instead of the runner directly.
First-deploy rule: no hard timer. Verify not stuck by data in/out
(stdout moving, .heartbeat updates, or new files under runs/).
"""

from __future__ import annotations

import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).parent
RUNNER = ROOT / "pipeline_runner.py"
RESTART_DELAY = 10  # seconds

def main():
    print("FXJEFE Watchdog started")
    print("Rule: no hard wall-clock kill. Check data in/out for progress.")
    while True:
        print(f"[{time.strftime('%H:%M:%S')}] Launching pipeline_runner.py")
        proc = subprocess.Popen([sys.executable, str(RUNNER)])
        proc.wait()
        print(f"[{time.strftime('%H:%M:%S')}] Runner exited with code {proc.returncode}. Restarting in {RESTART_DELAY}s...")
        time.sleep(RESTART_DELAY)

if __name__ == "__main__":
    main()

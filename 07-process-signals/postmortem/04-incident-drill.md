# Postmortem: timed incident drill, zombies growing

Date: 2026-12-01. Ubuntu 24.04 only. I didn't run this on Rocky.

I ran the drill after the script printed "Zombies are growing." My first run ended by the 300-second cap and I never sent a signal, so I reran it.

On the rerun the `Z` filter showed 20 zombie python3 processes, all with PPID 23700. `ps -p 23700` showed a python3 in state `S`, and `/tmp/incidentlab/parent.pid` held 23700.

I sent TERM to 23700 and waited one second. The second `Z` filter printed nothing. I removed `parent.pid` with `rm -v` and the folder with `rmdir`. A later `pgrep` showed no python3 of mine, only a system service.

Time: not measured. I did not use the stopwatch, so the drill was not timed.

I did not say which signal I would send or predict the result before I sent it. I checked the PID before the signal and waited a second before the check.

Not tested: who reaped the zombies, Rocky, a stopwatch time, and a drill with thousands of zombies.

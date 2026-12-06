# Postmortem: timed incident drill, zombies growing

Date: 2026-12-01. Ubuntu 24.04 only. I didn't run this on Rocky.

I ran the drill after the script printed "Zombies are growing." My first run ended by the 300-second cap and I never sent a signal, so I reran it.

On the rerun the `Z` filter showed 20 zombie python3 processes, all with PPID 23700. `ps -p 23700` showed a python3 in state `S`, and `/tmp/incidentlab/parent.pid` held 23700.

I sent TERM to 23700 and waited one second. The second `Z` filter printed nothing. I removed `parent.pid` with `rm -v` and the folder with `rmdir`. A later `pgrep` showed no python3 of mine, only a system service.

Time: not measured. I did not use the stopwatch, so the drill was not timed.

I did not say which signal I would send or predict the result before I sent it. I checked the PID before the signal and waited a second before the check.

Not tested: who reaped the zombies, Rocky, a stopwatch time, and a drill with thousands of zombies.

Third run, 2026-12-02, with the phone stopwatch: 04:42.35, from just before I started the script to after the final checks. I did not time the phases separately, so I can't say where the time went. From my write-up, not from a kept paste: 13 zombies at my first check, all with PPID 3192, and parent.pid held 3192. I said TERM and what I expected before I sent it, then waited one second, and the Z filter printed nothing. The pasted output shows pgrep listing only PID 1054, the unattended-upgrades service, then parent.pid removed, /tmp/incidentlab gone and no Z rows. I did not observe who reaped the zombies.

Fourth run, 2026-12-05, on Rocky 10.3, with the phone stopwatch: 03:52.33. The Z filter showed 9 zombies, all with PPID 26570. ps -p 26570 showed a python3 in state S with PPID 2850, and I did not read what 2850 is. parent.pid held 26570. I ran sudo kill -TERM 26570. My pasted write-up showed the PID as 2657026570, but bash history and the sudo journal both show 26570. I don't know why I used sudo, since the process was mine. Afterwards ps -p printed only the header and the Z filter printed nothing, and I removed parent.pid and the folder. I did not state my signal or what I expected before I sent it, and I did not observe who reaped the zombies.

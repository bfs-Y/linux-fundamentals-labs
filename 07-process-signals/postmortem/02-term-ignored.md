# Postmortem: process ignores TERM, only KILL stops it

Date: 2026-11-28. Ubuntu 24.04 only. I didn't run this on Rocky.

I started a python3 process that sets SIGTERM and SIGHUP to ignored, then sent it TERM. The output showed `SigIgn: 0000000001005007` before the TERM, and after the TERM the process was still there with `State: S (sleeping)`. The script printed "TERM was sent and the process is still alive, so TERM is ignored".

The fix reads the PID from the lab folder, checks that the name is python3, sends TERM, shows the process is still alive, then sends KILL. After the KILL the output showed no status lines for that PID, and the script printed "alive after TERM, gone after KILL, lab removed". `/tmp/termlab` was gone and `pgrep` found no python3.

The header of the break first said INT still works. The mask has the INT bit set (SIGINT is signal 2 in `kill -l`), so I changed the header. I never sent INT to this process.

If you take this over: when TERM does nothing, read `SigIgn:` in `/proc/<pid>/status` before you reach for KILL. KILL can't be caught, so the process gets no chance to clean up.

Not tested: whether INT stops it, why INT is ignored, what `SigCgt` shows, Rocky, and a process in D state.

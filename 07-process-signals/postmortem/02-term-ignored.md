# Postmortem: process ignores TERM, only KILL stops it

Date: Ubuntu 2026-11-28, Rocky 2026-11-30. Ubuntu 24.04 and Rocky 10.

I started a python3 process that sets SIGTERM and SIGHUP to ignored, then sent it TERM. Before the TERM the output showed `SigIgn: 0000000001005007`, and after it the process was still there in state `S`. The script printed "TERM was sent and the process is still alive, so TERM is ignored". Rocky showed the same mask and the same result.

The fix reads the PID from the lab folder, checks the name is python3, sends TERM, shows the process is still alive, then sends KILL. After the KILL there were no status lines for that PID, and the script printed "alive after TERM, gone after KILL, lab removed". `/tmp/termlab` was gone and `pgrep` found no python3.

I had first written in the break script that INT still works. The mask has the INT bit set (SIGINT is signal 2 in `kill -l`), so I fixed the header. I never sent INT to this process.

If you take this over: when TERM does nothing, read `SigIgn:` in `/proc/<pid>/status` before you reach for KILL. KILL can't be caught, so the process gets no chance to clean up.

Not tested: whether INT stops it, why INT is ignored, what `SigCgt` shows, and a process in D state.

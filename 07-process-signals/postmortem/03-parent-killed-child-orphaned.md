# Postmortem: parent killed with SIGKILL, child keeps running

Date: Ubuntu 2026-11-27, Rocky 2026-11-30. Ubuntu 24.04 and Rocky 10.

I started a bash parent with a `sleep 60` child and killed the parent with SIGKILL. The child didn't die with it. On Ubuntu its `PPid:` went from 11174 to 1669 and `State:` stayed `S`. On Rocky it went from 5792 to 2845. Both times the script printed "orphaned, not killed". `/proc/1669/status` and `/proc/2845/status` showed `systemd`, `PPid: 1`, `Uid: 1000`, a systemd owned by my user, not PID 1.

For the fix I gave the parent a TERM trap that kills the child and waits, and I sent TERM instead of KILL. The output showed neither the new parent nor its child afterwards (11206 and 11208 on Ubuntu, 5818 and 5820 on Rocky). `/tmp/orphanlab` was gone and no `sleep` was left. The fix also found the old orphan still alive under its new parent before it did anything.

If you take this over: when a child outlives a parent that was killed, read `PPid:` in `/proc/<pid>/status` to see who took it over. KILL gave the parent no chance to clean up. The TERM trap did.

Not tested: whether the fix's TERM or the 60-second cap ended the old orphan, whether the trap really fired, and whether the adopting systemd set the subreaper attribute.

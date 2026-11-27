# Postmortem: parent killed with SIGKILL, child keeps running

Date: 2026-11-27. Ubuntu 24.04 only. I didn't run this on Rocky.

I started a bash parent with a `sleep 60` child, then killed the parent with SIGKILL. The child didn't die with it. The output showed its `PPid:` change from 11174 (the parent) to 1669, and `State:` stayed `S (sleeping)` before and after. The script printed "orphaned, not killed". I read `/proc/1669/status` afterwards and it showed `systemd`, `PPid: 1`, `Uid: 1000`.

For the fix I gave the parent a TERM trap that kills the child and waits, and I sent TERM instead of KILL. After that the output showed neither the new parent (11206) nor its child (11208). `/tmp/orphanlab` was gone and `pgrep` found no `sleep`. The old orphan 11176 was still alive with `PPid: 1669` when the fix script checked it.

If you take this over: when a child is still running after its parent was killed, look at `PPid:` in `/proc/<pid>/status` to see who adopted it. KILL gave the parent no chance to clean up. The TERM trap did.

Not tested: I don't know whether the TERM or the 60-second cap ended the old orphan, whether the trap really fired, or whether 1669 set the subreaper attribute. I also didn't test Rocky or half-written data.

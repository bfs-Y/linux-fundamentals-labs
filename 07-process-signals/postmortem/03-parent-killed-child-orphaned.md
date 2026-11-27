# Postmortem: parent killed with SIGKILL, child keeps running

Date: 2026-11-27. Ubuntu 24.04 only. I did not run this on Rocky.

I started a parent bash with a `sleep 60` child and killed the parent with SIGKILL. The child kept running. The output showed its `PPid:` change from 11174, the parent, to 1669, with `State: S (sleeping)` before and after, and the script printed "orphaned, not killed". I then read `/proc/1669/status`, and it showed `systemd`, `PPid: 1`, `Uid: 1000`.

For the fix, the parent has a TERM trap that kills the child and waits, and I send TERM instead of KILL. After the TERM the output showed neither the new parent (11206) nor its child (11208). `/tmp/orphanlab` was gone and `pgrep` found no `sleep`. The old orphan 11176 was still alive with `PPid: 1669` when the fix script looked at it.

If you take this over: when a child outlives a parent that was killed, read `PPid:` in `/proc/<pid>/status` to see who took it over. SIGKILL gives the parent no chance to clean up, and the TERM trap gave it one.

Not tested: I don't know whether the TERM or the 60-second cap ended the old orphan, whether the trap actually fired, or whether 1669 set the subreaper attribute. I did not test Rocky or half-written data.

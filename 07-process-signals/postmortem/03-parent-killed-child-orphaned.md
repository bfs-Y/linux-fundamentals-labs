# Postmortem: parent killed with SIGKILL, child keeps running

Date: 2026-11-27. Ubuntu 24.04 only. Rocky was not run.

A parent `bash -c` was started with a `sleep 60` child and then killed with SIGKILL. The child kept running.

The output showed the child's `PPid:` change from `11174`, the parent, to `1669`, with `State: S (sleeping)` before and after, and the script printed "orphaned, not killed". `/proc/1669/status` showed `systemd`, `PPid: 1`, `Uid: 1000`.

The fix starts a parent with a TERM trap that kills its child and waits, then sends TERM instead of KILL. After the TERM, the output showed neither the new parent (`11206`) nor its child (`11208`), `/tmp/orphanlab` was gone and no `sleep` was left. The old orphan `11176` was alive with `PPid: 1669` before the fix signalled it.

For whoever takes over: when a child outlives its killed parent, read `PPid:` in `/proc/<pid>/status` to see who adopted it, and check what the parent would have cleaned up if it had been stopped with TERM.

Not tested: whether the TERM or the 60-second cap ended the old orphan, whether the trap fired, whether `1669` set the subreaper attribute, Rocky, and half-written data.

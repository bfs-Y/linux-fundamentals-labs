# Postmortem: parent never waits, zombies pile up

Date: 2026-11-28. Ubuntu 24.04 only. I didn't run this on Rocky.

I started a python3 parent that forks five children and never calls wait(). The output showed five `Z+` rows, 13010 to 13014, all with PPID 13008, and the script printed "5 zombies, all children of 13008".

The fix reads the parent's PID from the lab folder, checks that the name is python3 and that zombies sit under it, then sends TERM to the parent. The output showed the same five zombies before, and only the header after. The script printed "5 zombies before, none after, the parent is gone, lab removed". `/tmp/zombielab` was gone and `pgrep` found no python3.

I never sent a signal to a zombie. It has already exited, so the fix goes at the parent. In an earlier run the output showed the parent's PPid as 1666, a systemd owned by my user, after the break script had exited.

If you take this over: find the zombies with `ps`, read their PPID, and deal with that parent. The Z entries are not the problem.

Not tested: who reaped the zombies, whether TERM or the 60-second cap ended the parent, a signal sent to a zombie, and Rocky.

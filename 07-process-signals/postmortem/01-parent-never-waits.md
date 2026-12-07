# Postmortem: parent never waits, zombies pile up

Date: Ubuntu 2026-11-28, Rocky 2026-11-30. Ubuntu 24.04 and Rocky 10.

I started a python3 parent that forks five children and never calls wait(). On Ubuntu the output showed five `Z+` rows, 13010 to 13014, all with PPID 13008, and the script printed "5 zombies, all children of 13008". On Rocky it was 5608 to 5612 under 5606. Same shape both times.

The fix reads the parent's PID from the lab folder, checks it is a python3 with zombies under it, and sends it TERM. The output showed the five zombies before and only the header after, on both machines. `/tmp/zombielab` was gone and `pgrep` found no python3. I never sent a signal to a zombie, because it has already exited. The parent is the thing to stop.

On an earlier Ubuntu run the parent's PPid was 1666, a systemd owned by my user, after the break script had exited. I did not read the parent's PPID on Rocky.

If you take this over: find the zombies with ps, read their PPID, and deal with that parent. The Z rows are not the problem.

Not tested: who reaped the zombies, whether TERM or the 60-second cap ended the parent, and a signal sent to a zombie.

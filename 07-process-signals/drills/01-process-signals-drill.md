# 07 - Process Signals: Drill

1. A parent never calls `wait()` and `ps` shows `Z` rows. What do you do, and why not signal the zombie?

The zombie has already exited, so there is nothing left to stop. On Ubuntu the break printed five `Z+` rows, 13010 to 13014, all with PPID 13008. On Rocky it was 5608 to 5612 under 5606. The fix looked at the parent, checked it was a python3 with zombies under it, and sent it TERM. Both times the output showed the same five before and only the header after. I never sent a signal to a zombie. I did not test who reaped them, or whether TERM or the 60-second cap ended the parent.

2. TERM does nothing to a process. What do you read first, and what do you do next?

I read `SigIgn:` in `/proc/<pid>/status`. It showed `0000000001005007` on Ubuntu and on Rocky, and after the TERM the process was still there in state `S`. Then KILL, as the last resort. `man 7 signal` says SIGKILL and SIGSTOP cannot be caught, blocked, or ignored, and after the KILL the process was gone. I did not test INT, what `SigCgt` shows, or a process in `D` state.

3. A parent was killed and its child kept running. Who owns the child now, and how do you see it?

I read `PPid:` in `/proc/<pid>/status`. After SIGKILL on the parent, the child's PPid went from 11174 to 1669 on Ubuntu and from 5792 to 2845 on Rocky, and its state stayed `S`. Both adopters showed `systemd`, `PPid: 1`, `Uid: 1000`, a systemd owned by my user and not PID 1. The `prctl` man page says an orphan goes to the nearest living ancestor subreaper. I did not test whether either of them set that attribute.

4. A script's TERM trap has no `exit`. What happens after the handler runs? What changes if the long command runs in the foreground instead of under `wait`?

The script carries on after the handler. In my `bash -c` test the output showed `got TERM` and then `after wait, still running`. With nothing after `wait`, bash reported `Exit 143`. With a foreground `sleep 20` the trap fired at 20 seconds, after the sleep ended. With the sleep in the background and `wait`, it fired at 2. I only ran this on Ubuntu, and I did not test a trap in a script file with another kind of foreground command.

5. `fork()` fails but `pid_max` is far from full. Which two numbers do you compare, and where do you read them?

On Ubuntu `pid_max` was 4194304 with about 223 processes, so that was not the limit. I would compare `ulimit -u` (11511) with my user's process count from `ps`. I would also compare the cgroup `pids.max` (3453 for my terminal tab) with `pids.current` (2), read from the path in `/proc/$$/cgroup` under `/sys/fs/cgroup`. I did not test hitting any limit, whether threads count toward them, or any of this on Rocky.

6. After `kill -STOP`, a `grep` read `R` and `ps` read `T`. What does that tell you about reading state right after `kill`?

`kill` returns once the signal is sent, not once the process has acted on it, so a state read right after can be stale. The first `grep` printed `R (running)` and the `ps` a moment later printed `T`. After `kill -CONT` the `grep` read `S`. I did not measure how long the delay was.

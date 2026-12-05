# 07 - Process Signals

I ran this module on Ubuntu 24.04 with throwaway processes under /tmp.
The main things I learned: killing a parent does not kill its children,
a trap only helps if the process can run it, and a state read right
after `kill` can be stale.

## What I covered

- Process states. `/proc/<pid>/status` showed `S` for my shell and for
  systemd, and `ps` listed itself as `R+`. A zombie showed as `Z`, and
  it went away when its parent exited. I never sent a signal to one.
- Orphans. A child whose parent died was adopted by a systemd owned by
  my user (1768, 14050, 1669, 1666), not by PID 1. The `prctl` man page
  describes subreapers. I didn't read the attribute itself.
- Signals. SIGSTOP showed `T` and SIGCONT brought `S` back. Ctrl+C gave
  exit 130 and cancelled the rest of the line. `man 7 signal` says
  SIGKILL and SIGSTOP can't be caught or ignored. `nohup` set one bit in
  `SigIgn:`. I didn't close a terminal to test it.
- Traps. A trap that only echoes lets the script carry on. With a
  foreground `sleep 20` the trap ran at 20 seconds, and with the sleep
  in the background and `wait` it ran at 2.
- A lock file. After SIGTERM the EXIT trap removed it. After SIGKILL it
  stayed, and the next run refused.
- Limits. `pid_max` was 4194304, `ulimit -u` was 11511 and my terminal
  tab's cgroup `pids.max` was 3453. I never hit any of them.
- Three break and fix pairs: a parent that never waits, a process that
  ignores TERM, and a killed parent that orphans its child.

## What's in this folder

- `test-log.md`: what I ran and what it printed.
- `break/`: `01-parent-never-waits.sh`, `02-term-ignored.sh` and
  `03-parent-killed-child-orphaned.sh`, plus `04-incident-drill.sh`, a timed drill with no fix partner. I clean its folder by hand.
- `fix/`: one repair for each break, with the same numbers.
- `postmortem/`: a write-up for each pair, and one for the incident drill.
- `drills/`: questions with answers.

## Not finished

- I ran the three pairs on Ubuntu and on Rocky. The output matched, apart
  from the PIDs. I did not run Rocky for the earlier experiments (07-A to 07-H).
- I only checked SIGHUP as a setting, and I did not close a terminal to
  test it. SIGTERM on a stopped process and half-written data after TERM
  and KILL are in the test-log (07-R and 07-S).
- I don't know whether TERM or the 60-second cap ended the old orphan,
  or who reaped the zombies.
- I didn't check `/etc/security/limits.d` for the old `ulimit -u 50`
  edit.
- I ran the timed incident drill on Ubuntu and on Rocky. On Ubuntu the first run ended by its 300-second cap and the rerun passed with TERM. The stopwatch runs took 04:42.35 on Ubuntu and 03:52.33 on Rocky by my phone, with no per-phase timing.

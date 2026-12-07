## 07-A baseline and /proc (Ubuntu)
- ps -eo pid,ppid,stat,comm | awk 'NR==1 || $3 ~ /Z/' printed only the header, so there were no zombies. That is my baseline. An empty result alone could not tell me whether the filter worked.
- /proc has numbered folders. My shell was PID 2876: Name bash, State S (sleeping), PPid 2869. /proc/1 was systemd, State S, PPid 0.
- ps listed itself: PID 11645, PPID 2876 (my shell), STAT R+. About 223 numbered folders in /proc at that moment.
- The grep for ps and bash also matched psimon and kerneloops. psimon had PPID 2. I don't know what PID 2 is on this VM.
- Not tested: Rocky.

## 07-B first zombie and its parent exiting (Ubuntu)
- A python3 parent (12300) forked one child and slept 20 seconds. The filter showed one row: 12302, PPID 12300, STAT Z, python3. That was my first real zombie.
- After the parent exited (bash printed "Done"), the filter printed only the header. I never sent a signal to 12302.
- Not tested: who removed the zombie. I did not check. Not tested: sending a signal to a zombie.

## 07-C orphan and the user-owned systemd (Ubuntu)
- A parent (12430) forked a child that slept 15 seconds and exited at once. The child, 12432, was state S with PPID 1768, not 1.
- /proc/1768/status showed Name systemd, PPid 1, Uid 1000 in all four columns. grep -i reaper on /proc/1768/status and /proc/1/status found nothing (exit 1).
- man 2 prctl lists PR_SET_CHILD_SUBREAPER (since Linux 3.4) and says an orphan goes to the nearest still living ancestor subreaper. Later orphans went to 14050 and 1669, also systemd with Uid 1000.
- Not tested: whether 1768 set the subreaper attribute. I don't know why the PID differs between sessions.

## 07-D SIGSTOP, SIGCONT, SIGINT and TERM (Ubuntu)
- A sleep 120 child of my shell: State S. A first run hit "No such process" probably because it had already ended. Rerun with a guard (comm sleep, PPID equal to $$): after kill -STOP, ps showed STAT T and bash printed "Stopped". After kill -CONT, State was S.
- The grep right after kill -STOP printed State R (running), and ps a moment later printed T. kill returns when the signal is sent, not when the process has acted on it. I did not measure the delay.
- kill -TERM on a sleep: bash printed "Terminated", and ps found nothing a second later.
- Ctrl+C on a foreground sleep 120: exit code 130. The echo after the semicolon on the same line did not run. The next line I typed did. I don't know the mechanism.
- man 7 signal line 287: SIGKILL and SIGSTOP cannot be caught, blocked, or ignored.
- Not tested: SIGTERM on a stopped process, SIGHUP from a real terminal close.

## 07-E nohup and SigIgn (Ubuntu)
- A plain sleep showed SigIgn 0000000000000000. nohup sleep showed 0000000000000001.
- That is a setting, not an event. I never closed a terminal, so I did not test whether it survives.

## 07-F trap, foreground against wait (Ubuntu)
- bash -c with a TERM trap that only echoed, sleep 30 in the background, then wait: after TERM the output showed "got TERM" and then "Exit 143". With an echo after wait, it printed "after wait, still running" and bash reported "Done".
- A foreground sleep 20 with a TERM trap: the trap fired at 20, after the sleep ended. With the sleep in the background and wait, a trap that killed the child and exited fired at 2.
- Not tested: a trap inside a script file with a different foreground command, Rocky.

## 07-G lock file after TERM and after KILL (Ubuntu)
- A throwaway script wrote /tmp/demo.lock, then slept, with an EXIT trap that removed the lock. After SIGTERM the lock was gone. After SIGKILL it stayed: 6 bytes, holding PID 15301, which no longer existed. A second run printed "refusing: /tmp/demo.lock exists".
- I re-checked the PID with ps -p, then removed the lock by hand.
- Killing the script with SIGKILL while it ran a one-second sleep: the sleep was gone a second later. The test was too short to tell whether it was killed or had ended. I don't know which.
- A bash -c parent with a sleep 60 child, parent killed with SIGKILL: the child survived with PPID 14050, a systemd with Uid 1000. With a TERM trap that killed the child, waited and exited 0, parent and child were both gone and bash printed "Done". With no trap, SIGTERM left the child alive, and bash printed "Terminated".
- Not tested: half-written data after a forced kill.

## 07-H the three limits (Ubuntu)
- pid_max was 4194304, with about 223 processes. ulimit -u was 11511, soft and hard.
- My terminal tab's cgroup (path from /proc/$$/cgroup) had pids.max 3453 and pids.current 2. /sys/fs/cgroup/user.slice/pids.max was max.
- I never hit any of them. I did not test whether threads count, or Rocky. I don't know why the numbers differ.

## 07-I pair 01 parent never waits (Ubuntu, 2026-11-28)
- break/01 started a python3 parent that forked five children and never waited. It printed five Z+ rows, 13010 to 13014, all with PPID 13008, and "RESULT: 5 zombies, all children of 13008". parent.pid held 13008.
- fix/01 listed the same five under 13008, sent TERM to the parent, and the After block printed only the header. "RESULT: 5 zombies before, none after, the parent is gone, lab removed". /tmp/zombielab was gone and pgrep found no python3.
- An earlier run showed the parent's PPID as 1666, a systemd with Uid 1000, after the break script had exited.
- Not tested: who reaped the zombies, whether TERM or the 60-second cap ended the parent, a signal sent to a zombie, Rocky.

## 07-J pair 02 TERM ignored (Ubuntu, 2026-11-28)
- break/02 started a python3 that ignores TERM and HUP. Before: State S, SigIgn 0000000001005007. After the TERM it was still alive, State S. "RESULT: TERM was sent and the process is still alive, so TERM is ignored".
- The mask has the INT bit set, so the old header line "INT still works" was wrong and I changed it. I never sent INT to this process.
- fix/02 showed the same SigIgn, sent TERM, the process was still alive, then KILL. "RESULT: alive after TERM, gone after KILL, lab removed". /tmp/termlab was gone and pgrep found no python3.
- Not tested: INT, why INT is ignored, SigCgt, a process in D state, Rocky.

## 07-K pair 03 orphaned child (Ubuntu, 2026-11-27)
- break/03 killed a bash parent (11174) with SIGKILL. The child, a sleep 60, was State S with PPid 11174 before and PPid 1669 after. "RESULT: the child is alive and now belongs to PID 1669, so it was orphaned, not killed".
- /proc/1669/status showed systemd, PPid 1, Uid 1000.
- fix/03 saw the old orphan alive with PPid 1669, then started a parent with a TERM trap and sent it TERM. Parent 11206 and child 11208 were both gone. "RESULT: the trapped parent and its child are both gone, lab removed". /tmp/orphanlab was gone and no sleep was left.
- Not tested: whether the old orphan ended from the fix's TERM or its 60-second cap, whether the trap fired, whether 1669 set the subreaper attribute, Rocky.

## 07-L pair 01 on Rocky (Rocky, 2026-11-30)
- break/01 printed five Z+ rows, 5608 to 5612, all with PPID 5606, and "RESULT: 5 zombies, all children of 5606".
- fix/01 listed the same five, and the After block printed only the header. "RESULT: 5 zombies before, none after, the parent is gone, lab removed". /tmp/zombielab was gone and pgrep found no python3. Apart from the PIDs the output matched Ubuntu.
- Not tested: who reaped the zombies, whether TERM or the 60-second cap ended the parent. I did not read the parent's PPID on Rocky.

## 07-M pair 02 on Rocky (Rocky, 2026-11-30)
- break/02 showed State S and SigIgn 0000000001005007, the same value as Ubuntu. After the TERM it was still alive. "RESULT: TERM was sent and the process is still alive, so TERM is ignored".
- fix/02 showed the same SigIgn, then KILL. "RESULT: alive after TERM, gone after KILL, lab removed". pgrep found no python3.
- Not tested: INT, SigCgt, a process in D state.

## 07-N pair 03 on Rocky (Rocky, 2026-11-30)
- break/03: the child, a sleep 60, was State S with PPid 5792 before the kill. After SIGKILL on the parent it was State S with PPid 2845, not 1. "RESULT: the child is alive and now belongs to PID 2845, so it was orphaned, not killed".
- fix/03 saw the old orphan (5794) alive with PPid 2845, started a parent (5818) with a child (5820), sent TERM, and both were gone. "RESULT: the trapped parent and its child are both gone, lab removed". No sleep was left.
- /proc/2845/status showed systemd, PPid 1, Uid 1000, the same kind of adopter as on Ubuntu. Not tested: whether the old orphan ended from the fix's TERM or its 60-second cap, whether the trap fired.

## 07-O timed incident drill (Ubuntu, 2026-12-01)
- break/04 started a python3 parent that forks 20 children, one every 2 seconds, and printed only "Zombies are growing." First run: the Z filter showed 20 rows, all with PPID 23601. ps -p 23601 showed python3, State S, PPID 1666, and parent.pid held 23601. I never sent a signal. By the next check the parent was gone and so were the zombies, so the 300-second cap ended it. That run does not count as a fix.
- Rerun: 20 Z rows, all with PPID 23700. ps -p 23700 showed python3, State S, PPID 1666, and parent.pid held 23700. I sent kill -TERM 23700, waited one second, and the Z filter printed nothing. pgrep showed only PID 1035, unattended-upgrade-shutdown, a system service. I removed parent.pid with rm -v and the folder with rmdir, and ls said it was gone.
- I did not say which signal I would send or what I expected before I sent it.
- Not tested: who reaped the zombies, Rocky. Time: not measured, I did not use the stopwatch.

## 07-P timed incident drill, stopwatch run (Ubuntu, 2026-12-02)
- Phone stopwatch: 04:42.35. I started it just before running break/04-incident-drill.sh and stopped it after the final checks. I did not time the phases separately, so I can't say where the time went.
- From my write-up, not from a kept paste: 13 zombies at my first check, all with PPID 3192, parent.pid held 3192, I sent kill -TERM 3192, and the Z filter printed nothing a second later. I don't have the terminal output for that part.
- From the pasted output: pgrep -a -f python3 showed only PID 1054, unattended-upgrade-shutdown, a system service. rm -v removed parent.pid, rmdir ran without an error, ls said /tmp/incidentlab was gone, and the Z filter printed nothing.
- I said TERM and what I expected before I sent it.
- Not tested: who reaped the zombies, Rocky.

## 07-Q limits.d check for the old ulimit -u 50 (Ubuntu)
- /etc/security/limits.d/ held 10-gamemode.conf (@gamemode - nice -10) and 25-pw-rlimits.conf (PipeWire: rtprio 95, nice -19, memlock 4194304 for @pipewire). Neither mentions nproc.
- grep -rn -i nproc on limits.conf and limits.d matched only commented example lines in limits.conf (42, 60 to 63). So there is no active nproc line in those files, which fits ulimit -u being 11511 in my shell.
- /etc/pam.d/common-session has no pam_limits line. pam_limits.so is in 14 other PAM files, including sshd, login, su, sudo and cron, so limits files are applied at login.
- I don't know whether I reverted the old ulimit -u 50 edit or lost it with a snapshot revert. The files can't tell me.
- Not tested: Rocky.

## 07-R SIGTERM on a stopped process (Ubuntu)
- A sleep 120, child of my shell, guarded on comm and PPID. After kill -STOP it read State T (stopped). After kill -TERM and a one-second wait it still read State T.
- After kill -CONT the /proc entry was gone, bash printed "Terminated", and pgrep found no sleep. So the old note that a stopped process needs KILL was wrong for this one: it ended after CONT with no KILL.
- I think the TERM stayed pending until CONT, but the output shows the state and the Terminated message, not the signal queue. I did not read ShdPnd. The Terminated line printed before "after CONT:", and I don't know the exact moment it died.
- Not tested: a process that traps TERM, KILL on a stopped process, Rocky.

## 07-S half-written data after TERM and after KILL (Ubuntu)
- A throwaway script under /tmp wrote "header", then ten rows one second apart, then "END". It had a TERM trap that removed the file and exited 1, and the sleep ran in the background under wait. I signalled it about 4 seconds in, guarded on comm bash and PPID.
- TERM: bash reported "Exit 1", ps showed no row, and /tmp/halflab was empty (total 0), so the trap removed out.dat. The folder stayed until my cleanup removed it.
- KILL: bash reported "Killed", and out.dat stayed, 37 bytes, holding header and row 1 to row 5, with no END line. No trap could run.
- So a reader of that file could not tell "finished" from "killed" unless it checks for END. I did not test a real reader.
- No sleep was left afterwards (pgrep exit 1). I don't know whether the last sleep died with the script or ended on its own.
- Not tested: a trap while a foreground command runs, Rocky.

## 07-T timed incident drill on Rocky (Rocky 10.3, 2026-12-05)
- /etc/os-release said Rocky Linux 10.3, hostname rockylab. break/04 printed "Zombies are growing." The Z filter showed 9 rows, 26572 to 26580, all with PPID 26570. ps -p 26570 showed python3, State S, PPID 2850, 34 seconds elapsed, and parent.pid held 26570. I did not read what 2850 is.
- I ran sudo kill -TERM 26570. My pasted write-up showed the PID as 2657026570, which was paste damage. Bash history (line 995) shows sudo kill -TERM 26570, and the sudo journal at 02:06:06 shows COMMAND=/bin/kill -TERM 26570. I don't know why I used sudo, since the process was mine.
- Afterwards ps -p 26570 printed only the header and the Z filter printed nothing. The parent had 34 seconds elapsed at my check, so I think the TERM ended it and not the 300-second cap. That is arithmetic from etime, not an observation.
- Cleanup: rm -v removed parent.pid, rmdir ran without an error, and the folder was verified gone. Stopwatch: 03:52.33 on my phone.
- I did not state my signal or what I expected before I sent it. Not tested: who reaped the zombies, a larger count.

## 07-U SIGHUP sent by kill, plain sleep against nohup (Ubuntu, 2026-12-06)
- Two sleeps, children of my shell (2792): a plain sleep 600 (18157) and nohup sleep 601 (18158), each guarded on comm and PPID. SigIgn was 0000000000000000 for the plain one and 0000000000000001 for the nohup one.
- After kill -HUP, bash printed "Hangup" for the plain sleep and ps showed no row. The nohup sleep was still there, State S. A later kill -TERM ended it ("Terminated"), so nohup ignores HUP and not TERM.
- This was HUP sent by kill, not a real terminal close. I never closed the window: three checks in a row printed the same shell PID, so I did not test the terminal and shell sending HUP to the session.
- I don't know why my first pair (18102, 18103) showed as alive in one pgrep and was skipped by the guard later. Not tested: a real window close, Rocky.

## 07-V SIGHUP, window close attempt (Ubuntu, 2026-12-07)
- In shell 2792 I started a plain sleep 900 (19475) and nohup sleep 901 (19476) and wrote their PIDs to /tmp/hup-pids.txt. I then closed a window and opened a new terminal, where my shell was 19490.
- Both sleeps were still alive, State S, with PPID 2792. ps showed shell 2792 still running as bash on pts/0, state Ss, PPID 2785, and /dev/pts listed 0 and 2. So the shell that owned the sleeps never exited.
- That means this was not a real terminal close. I don't know which window I closed, or why pts/0 stayed alive.
- I ended both sleeps with kill -TERM and removed /tmp/hup-pids.txt. pgrep found nothing afterwards.
- Not tested: a real window close that ends the owning shell, Rocky.

## Not re-tested from the old log
- The old log described a fork bomb with ulimit -u 50, edits to /etc/security/limits.conf and PAM, and an nginx reload with SIGHUP. I did not repeat any of them here.
- /etc/security/limits.conf had no active line. I did not check /etc/security/limits.d.

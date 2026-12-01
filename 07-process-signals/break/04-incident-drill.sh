#!/bin/bash
# 07-process-signals/break/04-incident-drill.sh
#
# Timed drill. A python3 parent forks 20 children, one every 2 seconds, and
# never waits for them, so zombies pile up while I work. The script says
# nothing about the cause. The parent ends by itself after 5 minutes, so
# nothing here can run forever. No sudo needed. Cleanup is up to me: I use
# the same steps as fix/01-reap-the-zombie.sh, but the state folder is
# /tmp/incidentlab, so I remove it by hand when I am done.

set -u

DIR=/tmp/incidentlab
COUNT=20

[ -e "$DIR" ] && { echo "$DIR already exists. Remove it first."; exit 1; }
mkdir "$DIR"

python3 -c "
import os, time
open('$DIR/parent.pid', 'w').write(str(os.getpid()))
for i in range($COUNT):
    if os.fork() == 0:
        os._exit(0)
    time.sleep(2)
time.sleep(300 - 2 * $COUNT)
" &
echo "Zombies are growing."

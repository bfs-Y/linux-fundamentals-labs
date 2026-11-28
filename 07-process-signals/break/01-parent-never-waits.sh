#!/bin/bash
# 07-process-signals/break/01-parent-never-waits.sh
#
# A parent forks children and never calls wait(), so each finished child
# stays behind as a zombie (state Z) until the parent exits. Leaves one
# python3 parent sleeping for 60 seconds until
# fix/01-reap-the-zombie.sh runs. No sudo needed. The parent ends by
# itself after 60 seconds, so nothing here can run forever.

set -u

DIR=/tmp/zombielab
COUNT=5

[ -e "$DIR" ] && { echo "$DIR already exists. Run fix/01-reap-the-zombie.sh first."; exit 1; }
mkdir "$DIR"

python3 -c "
import os, time
for i in range($COUNT):
    if os.fork() == 0:
        os._exit(0)
open('$DIR/parent.pid', 'w').write(str(os.getpid()))
time.sleep(60)
" &
PARENT=$!
sleep 1
echo "Before. The zombies and their parent:"
ps -eo pid,ppid,stat,comm | awk -v p=$PARENT 'NR==1 || $2==p'
ZCOUNT=$(ps -eo ppid=,stat= | awk -v p=$PARENT '$1==p && $2 ~ /Z/' | wc -l)
if [ "$ZCOUNT" -eq "$COUNT" ]; then
    echo "RESULT: $ZCOUNT zombies, all children of $PARENT"
else
    echo "RESULT: unexpected, read the output above"
fi

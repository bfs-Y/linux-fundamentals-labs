#!/bin/bash
# 07-process-signals/fix/01-reap-the-zombie.sh
#
# Fix for break/01-parent-never-waits.sh. The zombies were never wrong. Their
# parent never calls wait(), and a zombie goes away when its parent exits.
# I stop the parent with TERM, check that the zombies are gone, and remove
# the lab folder only if the parent is gone too.

set -u

DIR=/tmp/zombielab

[ -d "$DIR" ] || { echo "$DIR not found. Run break/01 first."; exit 1; }
[ -f "$DIR/parent.pid" ] || { echo "parent.pid missing."; exit 1; }
PARENT=$(cat "$DIR/parent.pid")

if [ "$(ps -o comm= -p $PARENT)" != python3 ]; then
    echo "RESULT: PID $PARENT is not a python3, nothing was signaled"
    exit 1
fi

echo "Before. The zombies under $PARENT:"
ps -eo pid,ppid,stat,comm | awk -v p=$PARENT 'NR==1 || ($2==p && $3 ~ /Z/)'
BEFORE=$(ps -eo ppid=,stat= | awk -v p=$PARENT '$1==p && $2 ~ /Z/' | wc -l)
if [ "$BEFORE" -eq 0 ]; then
    echo "RESULT: no zombies under $PARENT, nothing to fix"
    exit 1
fi

kill -TERM $PARENT
sleep 1

echo "After. The zombies under $PARENT:"
ps -eo pid,ppid,stat,comm | awk -v p=$PARENT 'NR==1 || ($2==p && $3 ~ /Z/)'
AFTER=$(ps -eo ppid=,stat= | awk -v p=$PARENT '$1==p && $2 ~ /Z/' | wc -l)
if [ "$AFTER" -eq 0 ] && [ ! -d "/proc/$PARENT" ]; then
    RESULT="$BEFORE zombies before, none after, the parent is gone"
else
    RESULT="unexpected, read the output above"
fi

if [ ! -d "/proc/$PARENT" ]; then
    rm -f "$DIR/parent.pid"
    rmdir "$DIR" && LAB="lab removed" || LAB="lab folder kept, rmdir failed"
else
    LAB="lab folder kept"
fi
echo "RESULT: $RESULT, $LAB"

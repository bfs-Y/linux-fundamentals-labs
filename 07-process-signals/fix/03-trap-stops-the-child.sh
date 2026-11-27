#!/bin/bash
# 07-process-signals/fix/03-trap-stops-the-child.sh
#
# Fix for break/03-parent-killed-child-orphaned.sh. The parent was killed with
# SIGKILL, so it could not stop its child. Here the parent has a TERM trap that
# kills the child and waits, then I send TERM instead of KILL. It also removes
# the orphan the break left behind, but only if it still looks like my sleep.

set -u

DIR=/tmp/orphanlab

[ -d "$DIR" ] || { echo "$DIR not found. Run break/03 first."; exit 1; }
[ -f "$DIR/child.pid" ] || { echo "child.pid missing, nothing to clean."; exit 1; }
OLD=$(cat "$DIR/child.pid")

if [ -d "/proc/$OLD" ] && [ "$(ps -o comm= -p $OLD)" = sleep ] && [ "$(ps -o ppid= -p $OLD | tr -d ' ')" != "$$" ]; then
    echo "Before. The old orphan:"
    grep -E '^(Name|State|PPid):' /proc/$OLD/status
    kill -TERM $OLD
    sleep 1
else
    echo "The old child is already gone."
fi

bash -c 'sleep 60 & K=$!; echo $K > '"$DIR"'/new-child.pid; trap "kill $K; wait $K; exit 0" TERM; wait $K' &
NEWPARENT=$!
sleep 1
NEWCHILD=$(cat "$DIR/new-child.pid" 2>/dev/null)
[ -n "$NEWCHILD" ] || { echo "the new child did not start"; exit 1; }

echo "Before. The new parent and child:"
ps -o pid,ppid,stat,comm -p $NEWPARENT,$NEWCHILD

if [ "$(ps -o comm= -p $NEWPARENT)" = bash ] \
   && [ "$(ps -o ppid= -p $NEWPARENT | tr -d ' ')" = "$$" ] \
   && [ "$(ps -o ppid= -p $NEWCHILD | tr -d ' ')" = "$NEWPARENT" ]; then
    kill -TERM $NEWPARENT
else
    echo "RESULT: guard failed, nothing was signaled"
    exit 1
fi

sleep 1
wait $NEWPARENT 2>/dev/null
echo "After. The new parent and child:"
ps -o pid,ppid,stat,comm -p $NEWPARENT,$NEWCHILD

if [ ! -d "/proc/$NEWPARENT" ] && [ ! -d "/proc/$NEWCHILD" ]; then
    RESULT="the trapped parent and its child are both gone"
else
    RESULT="unexpected, read the output above"
fi

if [ ! -d "/proc/$NEWPARENT" ] && [ ! -d "/proc/$NEWCHILD" ] && [ ! -d "/proc/$OLD" ]; then
    rm -f "$DIR/child.pid" "$DIR/parent.pid" "$DIR/new-child.pid"
    rmdir "$DIR" && LAB="lab removed" || LAB="lab folder kept, rmdir failed"
else
    LAB="lab folder kept"
fi
echo "RESULT: $RESULT, $LAB"

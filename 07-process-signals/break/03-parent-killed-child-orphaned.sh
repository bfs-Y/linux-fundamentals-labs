#!/bin/bash
# 07-process-signals/break/03-parent-killed-child-orphaned.sh
#
# A parent that is killed with SIGKILL cannot run any cleanup, so the child
# it started keeps running under a new parent. Leaves one sleep 60 running
# until fix/03-trap-stops-the-child.sh runs. No sudo needed. The sleep ends
# by itself after 60 seconds, so nothing here can run forever.

set -u

DIR=/tmp/orphanlab

[ -e "$DIR" ] && { echo "$DIR already exists. Run fix/03-trap-stops-the-child.sh first."; exit 1; }
mkdir "$DIR"

bash -c 'sleep 60 & echo $! > '"$DIR"'/child.pid; wait' &
PARENT=$!
echo "$PARENT" > "$DIR/parent.pid"
sleep 1
CHILD=$(cat "$DIR/child.pid" 2>/dev/null)
[ -n "$CHILD" ] || { echo "the child did not start"; exit 1; }

echo "Before the kill. The child's status:"
grep -E '^(Name|State|PPid):' /proc/$CHILD/status

if [ "$(ps -o comm= -p $PARENT)" = bash ] \
   && [ "$(ps -o ppid= -p $PARENT | tr -d ' ')" = "$$" ] \
   && [ "$(ps -o ppid= -p $CHILD | tr -d ' ')" = "$PARENT" ]; then
    kill -KILL $PARENT
else
    echo "RESULT: guard failed, nothing was signaled"
    exit 1
fi

sleep 1
echo "After the kill. The child's status:"
STATE=none
NEWPPID=none
if [ -d "/proc/$CHILD" ]; then
    grep -E '^(Name|State|PPid):' /proc/$CHILD/status
    STATE=$(awk '/^State:/ {print $2}' /proc/$CHILD/status)
    NEWPPID=$(awk '/^PPid:/ {print $2}' /proc/$CHILD/status)
fi

if [ -d "/proc/$CHILD" ] && [ "$STATE" != Z ] && [ "$NEWPPID" != "$PARENT" ]; then
    echo "RESULT: the child is alive and now belongs to PID $NEWPPID, so it was orphaned, not killed"
else
    echo "RESULT: unexpected, read the output above"
fi

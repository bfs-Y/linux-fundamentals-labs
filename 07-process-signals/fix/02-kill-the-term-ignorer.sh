#!/bin/bash
# 07-process-signals/fix/02-kill-the-term-ignorer.sh
#
# Fix for break/02-term-ignored.sh. The process ignores TERM, so TERM changes
# nothing. I show that, then use KILL as the last resort, and check that the
# process is really gone before I remove the lab folder.

set -u

DIR=/tmp/termlab

[ -d "$DIR" ] || { echo "$DIR not found. Run break/02 first."; exit 1; }
[ -f "$DIR/pid" ] || { echo "pid missing."; exit 1; }
PID=$(cat "$DIR/pid")

if [ "$(ps -o comm= -p $PID)" != python3 ]; then
    echo "RESULT: PID $PID is not a python3, nothing was signaled"
    exit 1
fi

echo "Before. The process and its ignored signals:"
grep -E '^(Name|State|SigIgn):' /proc/$PID/status

kill -TERM $PID
sleep 1
echo "After the TERM. The process:"
if [ ! -d "/proc/$PID" ]; then
    echo "RESULT: unexpected, TERM already ended the process, nothing to show"
    rm -f "$DIR/pid"; rmdir "$DIR"
    exit 1
fi
grep -E '^(Name|State):' /proc/$PID/status

kill -KILL $PID
sleep 1
echo "After the KILL. The process:"
if [ ! -d "/proc/$PID" ]; then
    RESULT="alive after TERM, gone after KILL"
else
    RESULT="unexpected, still alive after KILL, read the output above"
fi

if [ ! -d "/proc/$PID" ]; then
    rm -f "$DIR/pid"
    rmdir "$DIR" && LAB="lab removed" || LAB="lab folder kept, rmdir failed"
else
    LAB="lab folder kept"
fi
echo "RESULT: $RESULT, $LAB"

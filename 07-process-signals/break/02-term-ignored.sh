#!/bin/bash
# 07-process-signals/break/02-term-ignored.sh
#
# A process that ignores SIGTERM and SIGHUP cannot be stopped politely. TERM
# does nothing, and KILL is the last resort. Leaves one
# python3 process running for up to 60 seconds until
# fix/02-kill-the-term-ignorer.sh runs. No sudo needed. The process ends by
# itself after 60 seconds, so nothing here can run forever.

set -u

DIR=/tmp/termlab

[ -e "$DIR" ] && { echo "$DIR already exists. Run fix/02-kill-the-term-ignorer.sh first."; exit 1; }
mkdir "$DIR"

python3 -c "
import signal, time, os
signal.signal(signal.SIGTERM, signal.SIG_IGN)
signal.signal(signal.SIGHUP, signal.SIG_IGN)
open('$DIR/pid', 'w').write(str(os.getpid()))
time.sleep(60)
" &
PID=$!
sleep 1
echo "Before. The process and its ignored signals:"
grep -E '^(Name|State|SigIgn):' /proc/$PID/status

if [ "$(ps -o comm= -p $PID)" = python3 ] && [ "$(ps -o ppid= -p $PID | tr -d ' ')" = "$$" ]; then
    kill -TERM $PID
else
    echo "RESULT: guard failed, nothing was signaled"
    exit 1
fi

sleep 1
echo "After the TERM. The process:"
if [ -d "/proc/$PID" ]; then
    grep -E '^(Name|State):' /proc/$PID/status
    echo "RESULT: TERM was sent and the process is still alive, so TERM is ignored"
else
    echo "RESULT: unexpected, the process is gone after TERM"
fi

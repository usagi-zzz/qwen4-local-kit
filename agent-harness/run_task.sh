#!/bin/bash
# Unattended coding-agent loop (runs INSIDE the container).
# Keeps restarting Qwen Code in "segments" until the time budget is used up; snapshots the project after each segment.
#   /w      project folder (bind mount)      /snap   logs + snapshots (bind mount)
# Usage: run_task.sh <minutes>
# Env:   LLM_BASE_URL (default http://172.17.0.1:11434/v1 = host llama-server seen from Docker), SERVE_PORT (default 8321)
MIN=${1:-360}; B=${LLM_BASE_URL:-http://172.17.0.1:11434/v1}; LOG=/snap/run.log; PORT=${SERVE_PORT:-8321}
cd /w && (npx --yes http-server -p $PORT -s -c-1 > /tmp/http.log 2>&1 &); sleep 1   # web projects: serve for headless tests
END=$(( $(date +%s) + MIN*60 )); echo "$(date '+%F %T') start ($MIN min)" >> $LOG
P="Read AGENTS.md, TASK.md and PROGRESS.md first. This is an ongoing project; PROGRESS.md lists what is done. Continue in TASK.md priority order, verify each item and update PROGRESS.md after each one. The user is away: do not ask questions, keep working until time runs out."
n=0
while [ $(date +%s) -lt $END ]; do
  REM=$(( END - $(date +%s) )); n=$((n+1)); echo "$(date '+%F %T') segment $n (${REM}s left)" >> $LOG
  timeout $REM env OPENAI_BASE_URL=$B OPENAI_API_KEY=none OPENAI_MODEL=qwen4 qwen --yolo -m qwen4 "$P" >> /snap/agent_out.log 2>&1 < /dev/null
  echo "$(date '+%F %T') segment $n ended rc=$?" >> $LOG
  tar czf /snap/snap_$(date +%H%M)_$n.tgz -C /w --exclude=node_modules . 2>/dev/null
  P="Continue (unattended, about $(( (END-$(date +%s))/60 )) min left): read PROGRESS.md and TASK.md, do the next unfinished item, verify it, update PROGRESS.md. Do not ask questions."
  sleep 3
done
echo "$(date '+%F %T') time is up" >> $LOG

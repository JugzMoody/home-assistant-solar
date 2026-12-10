#!/bin/sh
# Restart Home Assistant if it stops answering HTTP (e.g. hung during shutdown).
# Runs on the DiskStation from DSM Task Scheduler as root, every minute.
# See host/README.md.
URL="http://127.0.0.1:8123/manifest.json"
NAME="homeassistant-home-assistant-1"
DOCKER=/usr/local/bin/docker
STATE=/tmp/ha-watchdog.fails
LIMIT=5        # consecutive failures before restarting (5 x 1 min = ~5 min)
LOG=/volume1/docker/ha-watchdog.log

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" >> "$LOG"; }

# Do nothing if the container is deliberately stopped.
[ "$($DOCKER inspect -f '{{.State.Running}}' "$NAME" 2>/dev/null)" = "true" ] || exit 0

if curl -fsS -m 10 -o /dev/null "$URL"; then
  rm -f "$STATE"
  exit 0
fi

n=$(( $(cat "$STATE" 2>/dev/null || echo 0) + 1 ))
echo "$n" > "$STATE"
log "HA health check failed ($n/$LIMIT)"

if [ "$n" -ge "$LIMIT" ]; then
  log "HA unresponsive, restarting $NAME"
  $DOCKER restart -t 30 "$NAME"
  rm -f "$STATE"
fi

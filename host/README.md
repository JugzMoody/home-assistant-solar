# Host (DiskStation) files

Files that run on the Synology DiskStation itself, not inside Home Assistant.
Kept here as a backup and a record of how they are set up.

## ha-watchdog.sh

Restarts the Home Assistant container if it stops answering.

**Why (2026-12-10):** HA hung during PowerSync's 3 am auto-update restart. It
logged "stopped" but the process never exited, so Docker's restart policy did
nothing and HA stayed down until a manual restart at 08:56. The container was
not created by a compose project, so a Docker `healthcheck` + autoheal would
have meant recreating it. This script does the same job from the host.

**What it does:** every minute it requests `http://127.0.0.1:8123/manifest.json`
(no login needed). After 5 failures in a row (about 5 minutes) it runs
`docker restart -t 30 homeassistant-home-assistant-1`. It does nothing if the
container is deliberately stopped. A normal HA restart (~50 s) never trips it.

**Install:**
1. Copy to `/volume1/docker/ha-watchdog.sh` and `chmod +x` it.
2. DSM Control Panel -> Task Scheduler -> Create -> Scheduled Task ->
   User-defined script. User: `root`. Schedule: daily, repeat every 1 minute.
   Command: `/volume1/docker/ha-watchdog.sh`.

**Log:** `/volume1/docker/ha-watchdog.log` (failures and restarts only). DSM did
not route `logger` output to `/var/log/messages`, hence the file.

**Test:** `docker pause homeassistant-home-assistant-1`, wait ~5 minutes, and
check the log shows the failures and a restart. (`docker unpause` if it doesn't.)
Tested 2026-12-10: restarted HA at 10:04.

**Tuning:** if it ever restarts HA during a slow upgrade, raise `LIMIT` to 10.

The script must keep LF line endings (see `.gitattributes`); a Windows CRLF
copy fails on the DiskStation.

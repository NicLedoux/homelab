#!/bin/bash
# rsync-backup.sh — Nightly SSD-to-NAS rsync backup with per-folder status tracking.
#
# Runs each rsync independently (a failure in one folder does NOT skip the rest),
# logs verbose rsync output to a persistent log file, and prints a short summary
# to stdout so cron can email it via MAILTO.
#
# Place at: /root/rsync-backup.sh  (Proxmox host, root crontab)
# Make executable: chmod +x /root/rsync-backup.sh
#
# Crontab line:
#   MAILTO=admin@example.com
#   0 2 * * * /root/rsync-backup.sh
#
# Test without changing anything:  DRY_RUN=1 /root/rsync-backup.sh
#
# Change log: added plex-config (minus Plex's Cache folder) and nextcloud.
#   Those two are VERSIONED: anything rsync would overwrite or delete on the NAS
#   is moved to ${NAS}/_versions/<date>/<folder>/ first and kept KEEP_DAYS days,
#   so a deleted file or a corrupted Plex database isn't silently mirrored over
#   the only good copy. Media folders stay plain mirrors (large, rarely edited).
# Change log: also exclude Plex's Drivers/ folder (symlinks fail on CIFS).
# Change log: added --inplace (CIFS was discarding mtimes -> nightly full re-copies).

set -u

SSD="/mnt/pve/SSD870"
NAS="/mnt/nas"
LOGFILE="/root/rsync-nightly.log"

# Folders to sync (source subdirectory = destination subdirectory)
FOLDERS="audiobooks podcasts music ebooks comics immich plex-config nextcloud"

# Folders that keep dated copies of changed/deleted files
VERSIONED="plex-config nextcloud"
VERSIONS_DIR="${NAS}/_versions"
KEEP_DAYS=14
TODAY=$(date +%F)

DRY_RUN="${DRY_RUN:-0}"

FAILED=""
SUCCEEDED=""
TOTAL=0
FAIL_COUNT=0

echo "--- $(date '+%Y-%m-%d %H:%M:%S') --- rsync-backup start (dry_run=${DRY_RUN}) ---" >> "$LOGFILE"

SECONDS=0

for FOLDER in $FOLDERS; do
    TOTAL=$((TOTAL + 1))

    # --inplace: write straight into the NAS file instead of temp-file + rename.
    # On this CIFS mount the normal method loses the mtime rsync sets (the NAS
    # copy ends up stamped with the copy time), so every copied file looked
    # "changed" the next night and was re-sent (~210 GB/night). Tested 2026-11-07:
    # only --inplace kept the original time. Works with --backup/--backup-dir.
    ARGS=(-a --delete --inplace --log-file="$LOGFILE")
    [ "$DRY_RUN" = "1" ] && ARGS+=(--dry-run)

    # Per-folder extras
    case "$FOLDER" in
        plex-config)
            # Plex's backup guidance: the Cache directory can be excluded.
            # Drivers/ holds GPU runtime libraries (icr-* = Intel compute runtime)
            # that Plex downloads itself. They contain symlinks, which the CIFS
            # NAS mount can't create (rsync exit 23), and aren't worth backing up.
            ARGS+=(--exclude='Plex Media Server/Cache/')
            ARGS+=(--exclude='Plex Media Server/Drivers/')
            ;;
    esac

    # Versioned folders: move replaced/deleted files aside instead of losing them
    case " $VERSIONED " in
        *" $FOLDER "*)
            ARGS+=(--backup --backup-dir="${VERSIONS_DIR}/${TODAY}/${FOLDER}")
            ;;
    esac

    rsync "${ARGS[@]}" "${SSD}/${FOLDER}/" "${NAS}/${FOLDER}/"
    RC=$?
    if [ $RC -eq 0 ]; then
        SUCCEEDED="${SUCCEEDED} ${FOLDER}"
    else
        FAILED="${FAILED} ${FOLDER}(exit=${RC})"
        FAIL_COUNT=$((FAIL_COUNT + 1))
    fi
done

# Prune version sets older than KEEP_DAYS (folder names are YYYY-MM-DD, so a
# plain string comparison against the cutoff date is enough)
if [ "$DRY_RUN" != "1" ] && [ -d "$VERSIONS_DIR" ]; then
    CUTOFF=$(date -d "-${KEEP_DAYS} days" +%F)
    for D in "$VERSIONS_DIR"/????-??-??; do
        [ -d "$D" ] || continue
        if [[ "$(basename "$D")" < "$CUTOFF" ]]; then
            rm -rf -- "$D" && echo "pruned $(basename "$D")" >> "$LOGFILE"
        fi
    done
fi

# Format elapsed time
MINS=$((SECONDS / 60))
SECS=$((SECONDS % 60))
if [ $MINS -gt 0 ]; then
    ELAPSED="${MINS}m ${SECS}s"
else
    ELAPSED="${SECS}s"
fi

TIMESTAMP=$(date '+%Y-%m-%d %H:%M:%S')

echo "--- ${TIMESTAMP} --- rsync-backup end (${ELAPSED}) ---" >> "$LOGFILE"

# Print summary to stdout for cron to email
if [ $FAIL_COUNT -eq 0 ]; then
    echo "[${TIMESTAMP}] [OK] SSD→NAS backup — all ${TOTAL} folders synced in ${ELAPSED}"
else
    echo "[${TIMESTAMP}] [FAILED] SSD→NAS backup — ${FAIL_COUNT}/${TOTAL} folders failed after ${ELAPSED}"
    echo ""
    echo "  Failed:${FAILED}"
    echo "  Succeeded:${SUCCEEDED}"
    echo ""
    echo "  Check log: ${LOGFILE}"
    exit 1
fi

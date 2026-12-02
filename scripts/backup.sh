#!/bin/bash
set -euo pipefail
PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin

TIMESTAMP="$(date +"%Y-%m-%d %H:%M")"
ARCHIVE="/tmp/backup-$TIMESTAMP.tar.gz"
BUCKET="s3://backup-pipeline-storage/backups/backup-$TIMESTAMP.tar.gz"
LOG_FILE="/var/log/backup.log"

tar -czf "$ARCHIVE" -C /var/app data

if aws s3 cp "$ARCHIVE" "$BUCKET"; then
    echo "$(date +"%Y-%m-%d %H:%M") - SUCCESS: Uploaded backup-$TIMESTAMP.tar.gz" >> "$LOG_FILE"
    rm -f "$ARCHIVE"
else
    echo "$(date +"%Y-%m-%d %H:%M") - FAILED: Could not upload backup-$TIMESTAMP.tar.gz" >> "$LOG_FILE"
    exit 1
fi

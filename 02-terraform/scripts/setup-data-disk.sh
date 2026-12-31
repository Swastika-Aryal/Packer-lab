#!/usr/bin/env bash
set -euo pipefail

DEVICE="/dev/disk/azure/scsi1/lun0"
VOLUME_GROUP="vg_data"
LOGICAL_VOLUME="lv_data"
MOUNT_POINT="/mnt/data"
REPORT_FILE="/var/log/disk-usage.txt"

for attempt in $(seq 1 120); do
  if [ -b "$DEVICE" ]; then
    break
  fi
  echo "Waiting for Azure data disk at $DEVICE (attempt $attempt/120)."
  sleep 5
done

if [ ! -b "$DEVICE" ]; then
  echo "Azure data disk did not appear at $DEVICE." >&2
  exit 1
fi

if ! pvs --noheadings "$DEVICE" >/dev/null 2>&1; then
  if [ -n "$(wipefs --no-act "$DEVICE")" ]; then
    echo "Refusing to overwrite existing disk signatures on $DEVICE." >&2
    exit 1
  fi
  pvcreate "$DEVICE"
fi

if ! vgs "$VOLUME_GROUP" >/dev/null 2>&1; then
  vgcreate "$VOLUME_GROUP" "$DEVICE"
fi

if ! lvs "$VOLUME_GROUP/$LOGICAL_VOLUME" >/dev/null 2>&1; then
  lvcreate --extents 100%FREE --name "$LOGICAL_VOLUME" "$VOLUME_GROUP"
fi

LOGICAL_VOLUME_PATH="/dev/$VOLUME_GROUP/$LOGICAL_VOLUME"
if ! blkid "$LOGICAL_VOLUME_PATH" >/dev/null 2>&1; then
  mkfs.ext4 "$LOGICAL_VOLUME_PATH"
fi

mkdir -p "$MOUNT_POINT"
FILESYSTEM_UUID=$(blkid --match-tag UUID --output value "$LOGICAL_VOLUME_PATH")
if ! grep -Fq "UUID=$FILESYSTEM_UUID " /etc/fstab; then
  printf 'UUID=%s %s ext4 defaults,nofail 0 2\n' \
    "$FILESYSTEM_UUID" "$MOUNT_POINT" >> /etc/fstab
fi

if ! mountpoint --quiet "$MOUNT_POINT"; then
  mount "$MOUNT_POINT"
fi

{
  printf 'Data disk usage report\n'
  printf 'Generated: %s\n\n' "$(date --iso-8601=seconds)"
  df -h "$MOUNT_POINT"
} > "$REPORT_FILE"

echo "Mounted LVM data disk at $MOUNT_POINT; report saved to $REPORT_FILE."

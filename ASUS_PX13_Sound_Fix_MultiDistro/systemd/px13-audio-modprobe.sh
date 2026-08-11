#!/usr/bin/env bash
set -uo pipefail

log() { echo "px13-audio-modprobe: $*"; }

log "Starting TAS2783 audio module reset for safe firmware reload..."

# Stop PipeWire gracefully to prevent device busy errors
for uid in $(loginctl list-users --no-legend | awk '{print $1}'); do
  runtime_dir="/run/user/$uid"
  user_name="$(id -nu "$uid" 2>/dev/null)" || continue
  [ -d "$runtime_dir" ] || continue
  log "Stopping pipewire for uid $uid"
  sudo -u "$user_name" XDG_RUNTIME_DIR="$runtime_dir" systemctl --user stop wireplumber pipewire pipewire-pulse 2>/dev/null || true
done

sleep 1

# Safely unbind the specific tas2783 driver from the SoundWire bus instead of the whole PCI device
for sdw_dev in /sys/bus/soundwire/drivers/slave-tas2783/sdw:*; do
  if [ -d "$sdw_dev" ]; then
    dev_name=$(basename "$sdw_dev")
    log "Unbinding $dev_name from slave-tas2783"
    echo "$dev_name" > /sys/bus/soundwire/drivers/slave-tas2783/unbind 2>/dev/null || true
  fi
done

# Reload the kernel module to force a fresh ACPI probe and firmware download
rmmod snd_soc_tas2783_sdw 2>/dev/null || log "Warning: could not rmmod tas2783 (maybe in use)"
sleep 1
modprobe snd_soc_tas2783_sdw || log "Failed to modprobe tas2783"

# Rebind devices if they didn't auto-bind
for sdw_dev in /sys/bus/soundwire/devices/sdw:*:0102:0000:01:*; do
  if [ -d "$sdw_dev" ] && [ ! -L "$sdw_dev/driver" ]; then
    dev_name=$(basename "$sdw_dev")
    log "Rebinding $dev_name to slave-tas2783"
    echo "$dev_name" > /sys/bus/soundwire/drivers/slave-tas2783/bind 2>/dev/null || true
  fi
done

log "Waiting 5 seconds for TAS2783 firmware download..."
sleep 5

# Restart PipeWire
for uid in $(loginctl list-users --no-legend | awk '{print $1}'); do
  runtime_dir="/run/user/$uid"
  user_name="$(id -nu "$uid" 2>/dev/null)" || continue
  [ -d "$runtime_dir" ] || continue
  log "Starting pipewire for uid $uid"
  sudo -u "$user_name" XDG_RUNTIME_DIR="$runtime_dir" systemctl --user start wireplumber pipewire pipewire-pulse 2>/dev/null || true
done

log "Reset complete."

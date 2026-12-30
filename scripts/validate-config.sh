#!/usr/bin/env bash
set -Eeuo pipefail

kernel_dir=${1:?usage: validate-config.sh KERNEL_SOURCE CONFIG}
config_file=${2:?usage: validate-config.sh KERNEL_SOURCE CONFIG}

symbols=(
  MODULES
  TUN
  CFG80211
  CFG80211_WEXT
  MAC80211
  MAC80211_MESH
  USB_NET_DRIVERS
  ATH9K_HTC
  RTL8187
  RTL8812AU
  HID_GENERIC
  USB_CONFIGFS
  USB_CONFIGFS_NCM
  USB_CONFIGFS_F_HID
  BT_HCIBTUSB
  MEDIA_SDR_SUPPORT
)

if [[ ! -f "$config_file" ]]; then
  printf 'Generated config not found: %s\n' "$config_file" >&2
  exit 2
fi

printf 'CONFIG\tSTATUS\tVALUE\n'
for symbol in "${symbols[@]}"; do
  if ! grep -RqsE "^(menuconfig|config)[[:space:]]+$symbol([[:space:]]|$)" \
    "$kernel_dir" --include='Kconfig*' --exclude-dir=.git --exclude-dir=out-base --exclude-dir=out-nethunter; then
    printf 'CONFIG_%s\tNOT PRESENT\t-\n' "$symbol"
    continue
  fi

  value=$(grep -E "^CONFIG_${symbol}=" "$config_file" | tail -n 1 || true)
  if [[ "$value" == "CONFIG_${symbol}=y" ]]; then
    printf 'CONFIG_%s\tBUILTIN\ty\n' "$symbol"
  elif [[ "$value" == "CONFIG_${symbol}=m" ]]; then
    printf 'CONFIG_%s\tMODULE\tm\n' "$symbol"
  elif grep -q "^# CONFIG_${symbol} is not set$" "$config_file" || [[ -z "$value" ]]; then
    printf 'CONFIG_%s\tDISABLED\tn\n' "$symbol"
  else
    printf 'CONFIG_%s\tDISABLED\t%s\n' "$symbol" "${value#*=}"
  fi
done

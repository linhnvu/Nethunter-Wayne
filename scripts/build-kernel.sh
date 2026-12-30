#!/usr/bin/env bash
set -Eeuo pipefail

profile=${1:?usage: build-kernel.sh BASE|NETHUNTER KERNEL_SOURCE ARTIFACT_DIR}
kernel_dir=${2:?usage: build-kernel.sh BASE|NETHUNTER KERNEL_SOURCE ARTIFACT_DIR}
artifact_dir=${3:?usage: build-kernel.sh BASE|NETHUNTER KERNEL_SOURCE ARTIFACT_DIR}

case "$profile" in
  BASE)
    output_name=out-base
    localversion=
    ;;
  NETHUNTER)
    output_name=out-nethunter
    localversion=-NetHunter
    ;;
  *)
    printf 'Unknown build profile: %s\n' "$profile" >&2
    exit 2
    ;;
esac

if [[ ! -f "$kernel_dir/Makefile" || ! -f "$kernel_dir/arch/arm64/configs/wayne_defconfig" ]]; then
  printf 'Kernel source or wayne_defconfig not found in %s\n' "$kernel_dir" >&2
  exit 2
fi

grep -Eq '^VERSION[[:space:]]*=[[:space:]]*4$' "$kernel_dir/Makefile"
grep -Eq '^PATCHLEVEL[[:space:]]*=[[:space:]]*4$' "$kernel_dir/Makefile"
grep -Eq '^SUBLEVEL[[:space:]]*=[[:space:]]*302$' "$kernel_dir/Makefile"

mkdir -p "$artifact_dir"
log_file="$artifact_dir/build.log"
out_dir="$kernel_dir/$output_name"
config_file="$out_dir/.config"
config_tool="$kernel_dir/scripts/config"
repository_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
patch_file="$repository_root/patches/0001-wayne-gcc15-compat.patch"
patch_source_sha=2e69f2ae550dcfbde1ffb6daa11492762b122191
: > "$log_file"

run_logged() {
  "$@" 2>&1 | tee -a "$log_file"
}

source_sha=$(git -C "$kernel_dir" rev-parse HEAD)
{
  printf 'Profile: %s\n' "$profile"
  printf 'Kernel source commit: %s\n' "$source_sha"
  printf 'Kernel version: 4.4.302\n'
  printf 'Defconfig: wayne_defconfig\n'
  printf 'Cross compiler: %s\n' "$(aarch64-linux-gnu-gcc -dumpfullversion)"
  printf 'ARM32 cross compiler: %s\n' "$(arm-linux-gnueabi-gcc -dumpfullversion)"
  printf 'Non-fatal legacy warnings: address,array-compare,dangling-pointer (warnings remain visible)\n'
} | tee -a "$log_file"
if [[ -n "${GITHUB_OUTPUT:-}" ]]; then
  printf 'source_sha=%s\n' "$source_sha" >> "$GITHUB_OUTPUT"
fi

if [[ "$source_sha" != "$patch_source_sha" ]]; then
  printf 'Compatibility patch is verified only for source %s (got %s).\n' \
    "$patch_source_sha" "$source_sha" | tee -a "$log_file" >&2
  exit 2
fi

printf 'Applying compatibility patch patches/0001-wayne-gcc15-compat.patch\n' |
  tee -a "$log_file"
if ! git -C "$kernel_dir" apply --check "$patch_file" 2>&1 | tee -a "$log_file"; then
  printf 'Kernel compatibility patch did not apply cleanly; refusing to build.\n' |
    tee -a "$log_file" >&2
  exit 2
fi
run_logged git -C "$kernel_dir" apply "$patch_file"

run_logged make -C "$kernel_dir" O="$out_dir" ARCH=arm64 wayne_defconfig

if [[ "$profile" == NETHUNTER ]]; then
  bool_symbols=(
    USB
    WLAN
    WLAN_VENDOR_ATHEROS
    WLAN_VENDOR_REALTEK
    RFKILL
    TUN
    CFG80211
    CFG80211_WEXT
    MAC80211
    MAC80211_MESH
    USB_NET_DRIVERS
    HID
    HID_GENERIC
    USB_CONFIGFS
    USB_CONFIGFS_NCM
    USB_CONFIGFS_F_HID
    BT
    BT_HCIBTUSB
    MEDIA_SUPPORT
    MEDIA_SDR_SUPPORT
    ATH9K_HTC
    RTL8187
  )

  for symbol in "${bool_symbols[@]}"; do
    if grep -RqsE "^(menuconfig|config)[[:space:]]+$symbol([[:space:]]|$)" \
      "$kernel_dir" --include='Kconfig*' --exclude-dir=.git --exclude-dir=out-base --exclude-dir=out-nethunter; then
      "$config_tool" --file "$config_file" --enable "$symbol"
    else
      printf 'Kconfig symbol not present: CONFIG_%s\n' "$symbol" | tee -a "$log_file"
    fi
  done

  run_logged make -C "$kernel_dir" O="$out_dir" ARCH=arm64 olddefconfig
  baseline_out="$kernel_dir/out-base-reference"
  run_logged make -C "$kernel_dir" O="$baseline_out" ARCH=arm64 wayne_defconfig
  if diff -u "$baseline_out/.config" "$config_file" > "$artifact_dir/config-diff.txt"; then
    :
  else
    diff_status=$?
    if [[ "$diff_status" -ne 1 ]]; then
      exit "$diff_status"
    fi
  fi
elif [[ "$profile" == BASE ]]; then
  run_logged make -C "$kernel_dir" O="$out_dir" ARCH=arm64 savedefconfig
  if ! diff -u "$kernel_dir/arch/arm64/configs/wayne_defconfig" "$out_dir/defconfig" \
    > "$artifact_dir/savedefconfig-diff.txt"; then
    printf 'BASE savedefconfig differs from wayne_defconfig; inspect the diff artifact.\n' | tee -a "$log_file"
    exit 1
  fi
fi

scripts/validate-config.sh "$kernel_dir" "$config_file" | tee "$artifact_dir/config-status.txt"

jobs=${BUILD_JOBS:-$(nproc)}
cross_compile=${CROSS_COMPILE:-"ccache aarch64-linux-gnu-"}
cross_compile_arm32=${CROSS_COMPILE_ARM32:-arm-linux-gnueabi-}
build_args=(
  -C "$kernel_dir"
  "-j$jobs"
  "O=$out_dir"
  ARCH=arm64
  SUBARCH=arm64
  "CROSS_COMPILE=$cross_compile"
  "CROSS_COMPILE_ARM32=$cross_compile_arm32"
  "KCFLAGS=-Wno-error=address -Wno-error=array-compare -Wno-error=dangling-pointer"
  "LOCALVERSION=$localversion"
  Image.gz-dtb
  modules
)
run_logged make "${build_args[@]}"
run_logged make -C "$kernel_dir" O="$out_dir" ARCH=arm64 \
  INSTALL_MOD_PATH="$out_dir/modules_stage" modules_install

#!/usr/bin/env bash
set -Eeuo pipefail

profile=${1:?usage: package-artifacts.sh PROFILE KERNEL_SOURCE ARTIFACT_DIR BUILD_RESULT}
kernel_dir=${2:?usage: package-artifacts.sh PROFILE KERNEL_SOURCE ARTIFACT_DIR BUILD_RESULT}
artifact_dir=${3:?usage: package-artifacts.sh PROFILE KERNEL_SOURCE ARTIFACT_DIR BUILD_RESULT}
build_result=${4:?usage: package-artifacts.sh PROFILE KERNEL_SOURCE ARTIFACT_DIR BUILD_RESULT}

out_dir="$kernel_dir/out-${profile,,}"
mkdir -p "$artifact_dir"

if [[ -f "$out_dir/.config" ]]; then
  mkdir -p "$artifact_dir/config"
  cp "$out_dir/.config" "$artifact_dir/config/kernel.config"
fi

if [[ -f "$artifact_dir/config-status.txt" ]]; then
  cp "$artifact_dir/config-status.txt" "$artifact_dir/config/config-status.txt"
fi

if [[ -d "$out_dir/arch/arm64/boot" ]]; then
  while IFS= read -r -d '' file; do
    relative=${file#"$out_dir/arch/arm64/boot/"}
    destination="$artifact_dir/kernel/boot/$relative"
    mkdir -p "$(dirname "$destination")"
    cp "$file" "$destination"
  done < <(
    find "$out_dir/arch/arm64/boot" -type f \
      \( -name 'Image' -o -name 'Image.gz' -o -name 'Image.gz-dtb' -o -name '*.dtb' -o -name '*.dtbo' \) \
      -print0
  )
fi

if [[ -d "$out_dir/modules_stage" ]]; then
  mkdir -p "$artifact_dir/modules"
  cp -a "$out_dir/modules_stage/." "$artifact_dir/modules/"
fi

source_commit=UNAVAILABLE
if git -C "$kernel_dir" rev-parse --verify HEAD >/dev/null 2>&1; then
  source_commit=$(git -C "$kernel_dir" rev-parse HEAD)
fi
cross_compiler=UNAVAILABLE
arm32_cross_compiler=UNAVAILABLE
if [[ -f "$artifact_dir/build.log" ]]; then
  cross_compiler=$(sed -n 's/^Cross compiler: //p' "$artifact_dir/build.log" | head -n 1)
  arm32_cross_compiler=$(sed -n 's/^ARM32 cross compiler: //p' "$artifact_dir/build.log" | head -n 1)
  cross_compiler=${cross_compiler:-UNAVAILABLE}
  arm32_cross_compiler=${arm32_cross_compiler:-UNAVAILABLE}
fi

kernel_image_count=0
device_tree_count=0
if [[ -d "$artifact_dir/kernel/boot" ]]; then
  kernel_image_count=$(find "$artifact_dir/kernel/boot" -type f \
    \( -name 'Image' -o -name 'Image.gz' -o -name 'Image.gz-dtb' \) | wc -l)
  device_tree_count=$(find "$artifact_dir/kernel/boot" -type f \
    \( -name '*.dtb' -o -name '*.dtbo' \) | wc -l)
fi

cat > "$artifact_dir/build-manifest.txt" <<EOF
repository=LineageOS/android_kernel_xiaomi_sdm660
source_commit=$source_commit
kernel_version=4.4.302
architecture=arm64
defconfig=wayne_defconfig
profile=$profile
build_result=$build_result
cross_compiler_gcc=$cross_compiler
arm32_cross_compiler_gcc=$arm32_cross_compiler
kernel_images=$kernel_image_count
dtb_dtbo_files=$device_tree_count
anykernel3_zip=NOT_BUILT (packaging source and boot method are unverified)
device_validation=CI BUILD - NOT YET DEVICE TESTED
EOF

if [[ "$kernel_image_count" -eq 0 ]]; then
  printf 'kernel_image_status=NOT_FOUND\n' >> "$artifact_dir/build-manifest.txt"
fi

(
  cd "$artifact_dir"
  find . -type f ! -name SHA256SUMS -print0 |
    sort -z |
    xargs -0 -r sha256sum > SHA256SUMS
)

if [[ -n "${GITHUB_STEP_SUMMARY:-}" ]]; then
  {
    printf '\n## Wayne kernel build: %s\n\n' "$profile"
    printf -- '- Build result: `%s`\n' "$build_result"
    printf -- '- Kernel source commit: `%s`\n' "$source_commit"
    printf -- '- Kernel image files: `%s`\n' "$kernel_image_count"
    printf -- '- DTB/DTBO files: `%s`\n' "$device_tree_count"
    printf -- '- AnyKernel3: not built; packaging/install method is unverified\n'
    printf -- '- Device status: CI BUILD - NOT YET DEVICE TESTED\n'
    if [[ -f "$artifact_dir/config-status.txt" ]]; then
      printf '\n### NetHunter configuration status\n\n```text\n'
      cat "$artifact_dir/config-status.txt"
      printf '```\n'
    fi
  } >> "$GITHUB_STEP_SUMMARY"
fi

if [[ "$build_result" == success && "$kernel_image_count" -eq 0 ]]; then
  printf 'Build step succeeded but no kernel image was found.\n' >&2
  exit 1
fi

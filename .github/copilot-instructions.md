# Project Overview & Architecture
- **Target Device:** Xiaomi Mi 6X (`wayne`), Qualcomm Snapdragon 660 (`sdm660`), architecture `arm64`.
- **Goal:** Build a complete Kali NetHunter kernel packaged as a flashable AnyKernel3 `.zip`.
- **Key Paths:**
  - Defconfig: `arch/arm64/configs/wayne_defconfig`
  - NetHunter patches: `patches/` (apply sequentially via `git apply`)
  - CI Workflows: `.github/workflows/`

# Build & Validation Commands
Before opening a Pull Request, validate config syntax and compilation changes using:
- **Configure:** `make O=out ARCH=arm64 wayne_defconfig`
- **Check Config Changes:** `make O=out ARCH=arm64 savedefconfig` (compare against `wayne_defconfig` to ensure no unintended driver drops)
- **Test Compile Single Subsystem (fast check):** `make O=out ARCH=arm64 SUBARCH=arm64 CC=clang CROSS_COMPILE=aarch64-linux-gnu- drivers/net/wireless/`

# NetHunter Kernel Requirements
When modifying `wayne_defconfig` or Kconfig files, preserve and enable these core NetHunter features:
- **Wi-Fi Monitor Mode & Injection:** `CONFIG_CFG80211_WEXT=y`, `CONFIG_MAC80211=y`, `CONFIG_MAC80211_MESH=y`
- **External USB Wi-Fi Adapters (e.g., AR9271, RTL8812AU):** `CONFIG_USB_NET_DRIVERS=y`, `CONFIG_ATH9K_HTC=y`, `CONFIG_RTL8187=y`, `CONFIG_RTL8812AU=y`
- **USB HID (BadUSB / Keyboard & Mouse emulation):** `CONFIG_HID_GENERIC=y`, `CONFIG_USB_CONFIGFS_F_HID=y`
- **Bluetooth & SDR/RF:** `CONFIG_BT_HCIBTUSB=y`, `CONFIG_MEDIA_SDR_SUPPORT=y`

# Strict Constraints & Guardrails
- **Do NOT upgrade toolchain versions automatically:** Legacy `sdm660` kernels fail with modern Clang warnings treated as errors. Keep pinned Clang/GCC versions in `.github/workflows/`.
- **Do NOT alter core hardware Device Trees (`arch/arm64/boot/dts/qcom/`):** Specifically avoid breaking USB OTG/peripheral power delivery, charging, or internal `qcacld-3.0` Wi-Fi drivers.
- **Patch Conflict Resolution:** When applying `.patch` files causes `.rej` conflicts, inspect the surrounding C code and merge the NetHunter logic manually rather than deleting existing Qualcomm vendor hooks.
- **GitHub Actions Runner Disk Limit:** Any workflow changes must retain the disk cleanup step (removing `/usr/share/dotnet`, `/opt/ghc`, `/usr/local/lib/android`) before cloning toolchains.

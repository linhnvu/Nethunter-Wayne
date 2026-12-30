# Wayne NetHunter kernel build

## Verified repository and source

- Automation repository: `linhnvu/Nethunter-Wayne`, target branch `lineage-18.1`.
- The automation repository does not contain the kernel tree, a `patches/` directory, or AnyKernel3 packaging sources.
- Kernel source: `https://github.com/LineageOS/android_kernel_xiaomi_sdm660`.
- Audited source ref: `2e69f2ae550dcfbde1ffb6daa11492762b122191` (the `lineage-18.1` branch at audit time).
- Kernel Makefile reports Linux `4.4.302`; architecture is `arm64`; defconfig is `arch/arm64/configs/wayne_defconfig`.
- Existing workflows build `Image.gz-dtb` and modules. This output target is retained; no boot image or device-tree format is changed.
- The historical workflow resolves the ARM64 and ARM32 cross compilers to GCC `15.2.0`. The replacement workflow checks that exact compiler version before building. No successful historical run was found.
- CI confirmed GCC 15.2.0 promotes legacy `address`, `array-compare`, and `dangling-pointer` diagnostics in `kernel/cpu.c`, `mm/page_alloc.c`, and the semaphore/list code to errors. The build downgrades only those three warning classes; messages remain in the full logs, and all other diagnostics retain their normal severity.

## Existing configuration and CI findings

The checked-in `wayne_defconfig` explicitly enables `CONFIG_MODULES`, `CONFIG_CFG80211`, `CONFIG_TUN`, `CONFIG_USB_CONFIGFS`, `CONFIG_USB_CONFIGFS_NCM`, and `CONFIG_USB_CONFIGFS_F_HID`. Kconfig declarations for `MAC80211`, `MAC80211_MESH`, `ATH9K_HTC`, `BT_HCIBTUSB`, and `MEDIA_SDR_SUPPORT` exist in the audited source; the generated `.config` is authoritative for each build and is reported as `BUILTIN`, `MODULE`, `DISABLED`, or `NOT PRESENT`.

No `RTL8812AU` symbol or matching driver path was found in the audited kernel tree. It is not fetched or enabled by this workflow. Enabling a config symbol alone does not establish monitor mode, injection, firmware availability, USB controller support, or hardware operation.

GitHub Actions history contains repeated failed builds. A representative log reports undeclared `IEEE80211_BAND_*` identifiers in wireless code after an earlier workflow attempted broad `sed` substitutions. The exact source/API mismatch remains unverified; this pipeline does not perform global identifier substitutions.

Run `52695733450` exposed misleading-indentation diagnostics in camera regulator cleanup/control and the NETHUNTER QDSP AMR-WB+ ioctl. The compatibility patch scopes the regulator error exit and cleanup to their intended conditions, and scopes the AMR-WB+ reset while leaving its switch `break` unconditional. Run `52697733895` passed those sites and found further GCC errors in camera ISP cleanup, AMR-WB input error handling, and VIDC buffer declarations/conditional expressions. Those fixes align cleanup outside the loop, scope `-EFAULT` to failed user copies, match the VIDC prototype to its enum definition, and expand GNU omitted-middle conditionals without changing their behavior. Run `52699505958` passed those sites and found six-byte MAC comparisons using an eight-byte helper plus a camera probe condition that compared, rather than assigned, the media-entity initialization result. Run `52701586331` confirmed the camera fix and reported additional overreads from the LACP MAC comparison macro. The compatibility patch now uses six-byte MAC comparison helpers throughout bonding and assigns/checks the initialization result; another CI run is required to confirm these fixes and may reveal further diagnostics. Earlier runs also exposed diagnostics in Qualcomm audio, diag, crypto, QDSP, I2C, fingerprint, sensor, WLED, and DVB code, plus stale 60 GHz mac80211 enum names. The source-SHA-gated patch applies only to `2e69f2ae550dcfbde1ffb6daa11492762b122191`; other refs or conflicts fail closed. Device-tree and boot-format files are not modified.

## Build and artifact behavior

The canonical workflow builds `BASE` and `NETHUNTER` separately with `out-base` and `out-nethunter`, using the pinned kernel commit by default. Manual runs may select another source ref; the checked-out SHA is recorded in artifacts.

Artifacts contain available kernel images, DTB/DTBO files, installed modules, generated config, config status, build log, manifest, and SHA-256 checksums. Files are included only if the build actually produced them. Artifacts are retained for 14 days.

AnyKernel3 packaging is **UNVERIFIED**: the repository has no AnyKernel3 source, no pinned package revision, and no verified Wayne boot partition/install method. Therefore, no flashable ZIP is produced. The former workflow's assumed block path is intentionally not reused. No device is flashed; CI output is not proof of bootability.

## Workflow security

The workflow grants only `contents: read`, disables persisted checkout credentials, pins each external GitHub Action to a commit, and uses no repository secrets or write-capable credentials. Pull-request runs therefore only build and upload artifacts; they cannot modify repository contents.

Builds are not hardware validated. Review any suggested kernel source patch and confirm packaging/install details before creating a flashable archive or testing on a device.

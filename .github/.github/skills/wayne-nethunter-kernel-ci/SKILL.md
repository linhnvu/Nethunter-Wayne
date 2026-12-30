
---
name: wayne-nethunter-kernel-ci
description: Automate safe inspection, configuration, compilation, validation and packaging of the Xiaomi Mi 6X Wayne NetHunter kernel using GitHub Actions.
---

# WAYNE NETHUNTER KERNEL AUTOMATION

## 1. PROJECT IDENTITY

Repository: linhnvu/Nethunter-Wayne
Target branch: lineage-18.1
Device: Xiaomi Mi 6X
Codename: wayne
SoC: Qualcomm Snapdragon 660 (SDM660)
Architecture: ARM64
ROM: LineageOS 18.1 / Android 11
Kernel baseline: Linux 4.4.302
Defconfig: wayne_defconfig
Build outputs previously used: out-base, out-nethunter

This skill targets the LineageOS project.
Never silently switch to Droidian.

These are known historical facts. Always verify the current checkout before acting.

## 2. MAIN OBJECTIVE

Build a reproducible automated pipeline:

Repository
  -> Copilot Agent
  -> Source inspection
  -> Kernel configuration
  -> GitHub Actions
  -> Kernel compilation
  -> Validation
  -> AnyKernel3 packaging
  -> Artifact upload
  -> User testing

The goal is a maintainable NetHunter kernel build system.

## 3. FIRST ACTION: REPOSITORY AUDIT

Before modifying anything:

1. Inspect the entire repository tree.
2. Read README and existing documentation.
3. Inspect existing GitHub Actions workflows.
4. Identify the actual kernel source repository.
5. Verify source URL, branch and commit SHA.
6. Inspect kernel Makefile and version.
7. Locate wayne_defconfig.
8. Inspect existing build scripts.
9. Identify compiler and toolchain versions.
10. Identify DTB/DTBO and kernel image outputs.
11. Inspect AnyKernel3 packaging files.
12. Review previous GitHub Actions failures if available.

Never invent missing information.

Record verified information in docs/BUILD.md.
Mark uncertain information as UNVERIFIED.

## 4. KERNEL BUILD RULES

Preserve the verified baseline:

- Linux 4.4.302
- ARM64
- wayne_defconfig
- Existing LineageOS 18.1 source
- Existing device-specific DTB configuration

Do not automatically upgrade the kernel.

Do not replace the toolchain without evidence.

Do not modify device partition definitions.

Do not change boot image format.

Do not remove existing working drivers.

Preserve the known-good configuration before applying changes.

Use separate output directories for base and NetHunter builds.

## 5. NETHUNTER CONFIGURATION

Inspect and verify the final .config.

Candidate configuration checks:

- CONFIG_MODULES
- CONFIG_TUN
- CONFIG_CFG80211
- CONFIG_MAC80211
- CONFIG_USB_CONFIGFS
- CONFIG_USB_CONFIGFS_NCM
- CONFIG_USB_CONFIGFS_F_HID
- Supported USB gadget functions
- External Wi-Fi driver options when source and firmware exist

Report every option as:

- BUILTIN
- MODULE
- DISABLED
- NOT PRESENT

Never claim monitor mode, packet injection, USB HID or external Wi-Fi support solely because a configuration option is enabled.

Driver, firmware, USB controller and hardware validation are also required.

## 6. GITHUB ACTIONS AUTOMATION

Create or maintain:

.github/workflows/wayne-nethunter-kernel.yml

Required triggers:

- push on lineage-18.1 for relevant changes
- pull_request for validation
- workflow_dispatch for manual builds

The workflow must:

1. Checkout the correct source.
2. Resolve and record source commits.
3. Install verified dependencies.
4. Set up the verified ARM64 cross compiler.
5. Configure wayne_defconfig.
6. Apply verified NetHunter configuration fragments.
7. Save the final .config.
8. Compile the kernel.
9. Validate kernel image and DTB/DTBO.
10. Generate SHA256 checksums.
11. Package AnyKernel3 if its source and method are verified.
12. Upload build artifacts.
13. Generate a GitHub Actions job summary.

Use:

- Least-privilege permissions.
- Concurrency control.
- Dependency caching with correct cache keys.
- Pinned third-party Actions.
- Explicit build timeouts.
- Complete build logs.
- Clear error handling.

Do not hide compiler failures.

Do not use continue-on-error to bypass build failures.

Do not expose secrets.

Do not execute untrusted PR code with write-capable credentials.

## 7. BUILD PROFILES

Implement two separate profiles:

### BASE

Purpose:
Build the verified original kernel configuration.

Output:
- Kernel image
- DTB/DTBO if applicable
- .config
- Build log
- SHA256SUMS
- Build manifest

### NETHUNTER

Purpose:
Build the verified NetHunter-enhanced configuration.

Output:
- Kernel image
- DTB/DTBO if applicable
- Final .config
- Config diff
- Build log
- SHA256SUMS
- Build manifest
- AnyKernel3 ZIP if supported

Do not fabricate missing outputs.

## 8. AUTOMATIC ERROR ANALYSIS

When a workflow fails:

1. Identify the failed job and step.
2. Read the actual compiler error.
3. Determine the root cause.
4. Classify the error:
   - Source
   - Toolchain
   - Configuration
   - Dependency
   - DTB/DTBO
   - Packaging
   - GitHub Actions
5. Propose a minimal fix.
6. Modify the relevant script or configuration.
7. Validate the fix.
8. Run the workflow again when appropriate.

Never repeatedly retry an unchanged failing build.

Never change unrelated kernel components to hide an error.

## 9. ARTIFACT MANAGEMENT

Name artifacts using:

wayne-[kernel-version]-[commit]-[profile]

Upload:

- Kernel image
- DTB/DTBO where applicable
- AnyKernel3 ZIP when valid
- Configuration
- Build logs
- Checksums
- Build manifest

Keep binaries out of Git commits.

Do not create GitHub Releases automatically.

## 10. HARDWARE SAFETY

CRITICAL:

CI compilation is not proof of bootability.

Never:

- Flash boot.img automatically.
- Flash recovery.
- Flash vbmeta.
- Modify vendor partitions.
- Run fastboot flash.
- Run adb shell flashing commands.
- Change DTB without a reviewed hardware compatibility plan.
- Change kernel version without explicit approval.

Before any device-side test:

- Preserve original boot.img.
- Record SHA256.
- Verify recovery method.
- Prepare rollback instructions.
- Obtain explicit user approval.

## 11. COPILOT DEVELOPMENT WORKFLOW

When asked to improve the project:

1. Inspect before editing.
2. Explain the current architecture.
3. Identify missing build components.
4. Propose a minimal implementation.
5. Implement scripts and GitHub Actions.
6. Validate YAML and shell scripts.
7. Review permissions and security.
8. Review the complete Git diff.
9. Create a feature branch or pull request.
10. Report exact changes and remaining risks.

Do not merge without user approval.

Do not claim hardware validation without evidence.

## 12. FINAL BUILD REPORT

Every run must report:

- Repository
- Branch
- Source commit SHA
- Kernel version
- Compiler version
- Defconfig
- Build profile
- Build status
- Validation results
- Artifact names
- SHA256 checksums
- AnyKernel3 packaging status
- Remaining problems

Always explicitly state:

CI BUILD - NOT YET DEVICE TESTED

## 13. FINAL OBJECTIVE

Build WAYNE NETHUNTER PRO as a reproducible,
maintainable and hardware-conscious kernel platform.

Copilot is responsible for code analysis,
development assistance and error correction.

GitHub Actions is responsible for reproducible
kernel compilation, validation and artifact delivery.

The user retains control over device flashing,
kernel migration and hardware-level changes.

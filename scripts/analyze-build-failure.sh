#!/usr/bin/env bash
set -Eeuo pipefail

log_file=${1:?usage: analyze-build-failure.sh BUILD_LOG SUMMARY_FILE}
summary_file=${2:?usage: analyze-build-failure.sh BUILD_LOG SUMMARY_FILE}

{
  printf '\n## Build failure analysis\n\n'
  if [[ ! -f "$log_file" ]]; then
    printf 'Build log was not produced; inspect checkout and dependency-install steps.\n'
  elif grep -Eq 'IEEE80211_BAND_[A-Z0-9_]+.*undeclared|undeclared.*IEEE80211_BAND_' "$log_file"; then
    printf '%s\n' \
      'Observed a wireless API identifier mismatch (`IEEE80211_BAND_*`).' \
      'Suggested next step: compare the exact source commit and headers used by this build, then make a narrowly scoped, reviewed compatibility patch. Do not apply a global identifier substitution.'
  elif grep -Eq 'fatal error:.*No such file or directory|command not found|No such file or directory' "$log_file"; then
    printf '%s\n' \
      'Observed a missing header, executable, or build dependency.' \
      'Suggested next step: identify the first missing item in the log and add only its verified dependency or source path.'
  elif grep -Eq '\[-Werror=(address|array-compare|dangling-pointer)\]' "$log_file"; then
    printf '%s\n' \
      'Observed a legacy GCC warning promoted to an error.' \
      'The build permits only the known `address`, `array-compare`, and `dangling-pointer` warning classes as warnings; inspect any remaining diagnostic before expanding that list.'
  elif grep -Eq '\[-Werror=misleading-indentation\]' "$log_file"; then
    printf '%s\n' \
      'Observed misleading indentation in kernel source, which can indicate different control flow than the indentation suggests.' \
      'Suggested next step: review the surrounding branch logic and add braces only after confirming the intended behavior. This warning remains fatal.'
  elif grep -Eq '\[-Werror=stringop-overread\]' "$log_file"; then
    printf '%s\n' \
      'Observed a string operation whose declared source region is shorter than the helper read.' \
      'Suggested next step: verify the helper contract and buffer padding; use a six-byte-safe helper or a reviewed source fix if the read is not guaranteed safe. This warning remains fatal.'
  elif grep -Eq 'warning:.*(treated as errors)|error:.*warning' "$log_file"; then
    printf '%s\n' \
      'Observed a compiler warning promoted to an error.' \
      'Suggested next step: verify the pinned compiler against this kernel revision and address the specific warning; do not suppress warnings globally.'
  else
    printf '%s\n' \
      'No known failure signature matched.' \
      'Inspect the first compiler or linker error in build.log and classify it before changing source or toolchain.'
  fi

  if [[ -f "$log_file" ]]; then
    printf '\n### First reported errors\n\n```text\n'
    grep -nE '(^|[[:space:]])(fatal error:|error:|undefined reference|Error [0-9]+)' "$log_file" |
      head -n 30 || true
    printf '```\n'
  fi
} >> "$summary_file"

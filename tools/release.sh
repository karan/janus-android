#!/bin/bash
# Tags a Janus Android release: bumps versionName/versionCode, commits, tags v<version> with the release notes, and
# pushes the commit/tag to origin (CodeFloe). CodeFloe CI builds, tests, signs the APK and publishes it to CodeFloe and
# the public GitHub fork mirror.
#
#   tools/release.sh <version> [--notes <file>]      e.g. tools/release.sh 1.1.0
#
# Version codes are 100000 + major·10000 + minor·100 + patch (1.0.0 → 110000), above the KDE Connect codes earlier
# builds had, so they install over them.
set -euo pipefail
cd "$(dirname "$0")/.."
version="${1:?usage: tools/release.sh <version> [--notes <file>]}"; shift
notes=""
while [ $# -gt 0 ]; do
  case "$1" in
    --notes) notes="${2:?--notes needs a file}"; shift ;;
    *) echo "unknown option $1" >&2; exit 1 ;;
  esac
  shift
done
[[ "$version" =~ ^([0-9]+)\.([0-9]+)\.([0-9]+)$ ]] || { echo "version must look like 1.2.3" >&2; exit 1; }
code=$((100000 + BASH_REMATCH[1] * 10000 + BASH_REMATCH[2] * 100 + BASH_REMATCH[3]))
[ -z "$(git status --porcelain)" ] || { echo "commit or stash your changes first" >&2; exit 1; }
git rev-parse -q --verify "refs/tags/v$version" >/dev/null && { echo "v$version already exists" >&2; exit 1; }
if [ -n "$notes" ]; then [ -f "$notes" ] || { echo "notes file not found: $notes" >&2; exit 1; }; fi

perl -pi -e "s/versionCode = [0-9]+/versionCode = $code/; s/versionName = \"[^\"]+\"/versionName = \"$version\"/" build.gradle.kts
git diff --quiet || git commit -qam "Janus $version"
if [ -n "$notes" ]; then
  git tag -a "v$version" -F "$notes"
else
  git tag -a "v$version" -m "Janus $version"
fi
git push origin HEAD "v$version"
echo "Pushed v$version to CodeFloe; CI will build and publish the release."
echo "GitHub mirror: https://github.com/karan/janus-android/releases/tag/v$version"
echo "CodeFloe: https://codefloe.com/karan/janus-android/releases/tag/v$version"

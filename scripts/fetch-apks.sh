#!/usr/bin/env bash
# Downloads the APKs of each app's latest GitHub release (see apps.txt) into repo/.
# Files are renamed to <repo>-<tag>-<asset> so identical asset names don't collide.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p repo
DEFAULT_GH_TOKEN="${GH_TOKEN:-}"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
# Private repos can have their own read-only token (see README); the others use GH_TOKEN.
token_for() {
  case "$1" in
    Powerkrieger/LinuxFitTrainer) echo "${LINUX_FIT_TRAINER_RELEASE_TOKEN:-}" ;;
  esac
}
grep -vE '^\s*(#|$)' apps.txt | while read -r repo assets; do
  t=$(token_for "$repo"); t="${t:-$DEFAULT_GH_TOKEN}"
  if [ -n "$t" ]; then export GH_TOKEN="$t"; else unset GH_TOKEN; fi
  tag=$(gh release view -R "$repo" --json tagName -q .tagName 2>/dev/null) || { echo "skip $repo: no release"; continue; }
  have=$(gh release view "$tag" -R "$repo" --json assets -q '.assets[].name')
  for asset in $assets; do
    # Lists may name an asset that only newer or older releases have (e.g. after a rename).
    grep -qxF "$asset" <<<"$have" || { echo "skip ${repo#*/} $tag: no $asset"; continue; }
    gh release download "$tag" -R "$repo" -p "$asset" -D "$tmp" --clobber
    mv "$tmp/$asset" "repo/${repo#*/}-$tag-$asset"
    echo "got ${repo#*/} $tag $asset"
  done
done

# MathKopf is built from a private GitLab and published on powerizzle, not GitHub, so it isn't in
# apps.txt. Two packages from the same code: the hand-entry build (de.powerizzle.mathkopf, the same
# APK the website serves) and the recognition build (de.powerizzle.mathkopf.recognition).
mk="https://math-doko.powerizzle.de/download"
curl -fsSL -o "repo/mathkopf.apk"             "$mk/mathkopf.apk"             && echo "got mathkopf (slim)"
curl -fsSL -o "repo/mathkopf-recognition.apk" "$mk/mathkopf-recognition.apk" && echo "got mathkopf (recognition)"

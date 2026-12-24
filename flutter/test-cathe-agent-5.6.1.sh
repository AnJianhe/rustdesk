#!/bin/bash
set -eu
base="$(cd "$(dirname "$0")/assets/cathe" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
sed '/^main() {/,$d' "$base/reset-macos.sh" > "$tmp/functions.sh"
source "$tmp/functions.sh"
trap 'rm -rf "$tmp"' EXIT

grep -Fq 'AGENT_VERSION="5.6.1"' "$base/rent-agent.sh"
grep -Fq 'RESET_SCRIPT_VERSION="reset-2026-12-24-protect-remote"' "$base/rent-agent.sh"
grep -Fq 'RESET_VERSION="reset-2026-12-24-protect-remote"' "$base/reset-macos.sh"

for p in \
  "/Users/rent/Library/Application Support/UURemote/auth.json" \
  "/Users/rent/Library/Application Support/UURemoteUpdater/state.db" \
  "/Users/rent/Library/Preferences/com.netease.uuremote.plist" \
  "/Users/rent/Library/Caches/com.netease.uuremote.helper/cache" \
  "/Users/rent/Library/Preferences/com.carriez.RustDesk/RustDesk2.toml" \
  "/Users/Shared/UURemote" \
  "/Users/rent/Downloads/RustDesk-1.5.5.dmg" \
  "/Applications/RustDesk.app" \
  "/Users/rent/Applications/UURemote.app"; do
  is_remote_preserved_path "$p"
done

home="$tmp/home"
mkdir -p "$home/Library/Application Support/UURemote" "$home/Library/Keychains" \
  "$home/Library/Cookies" "$home/Library/WebKit" "$home/Library/Safari" "$home/.config/rustdesk" \
  "$home/.config/ordinary" \
  "$home/Library/Containers/com.apple.Safari" "$home/Downloads" "$home/Documents" \
  "$home/Movies/TV" "$home/Music/Music" "$home/Applications/UURemote.app" \
  "$home/Pictures/Photos Library.photoslibrary"
touch "$home/Library/Keychains/login.keychain-db" "$home/Library/Cookies/Cookies.binarycookies" \
  "$home/Library/WebKit/state.db" "$home/.config/rustdesk/config.toml" \
  "$home/.config/ordinary/settings.json" "$home/Library/Application Support/UURemote/auth.json" \
  "$home/Library/Safari/history.db" "$home/Downloads/private.txt" \
  "$home/Downloads/RustDesk-1.5.5.dmg" "$home/Documents/RustDesk.txt" \
  "$home/Documents/notes.txt" "$home/Music/Music/keep.txt" "$home/Movies/TV/keep.txt" \
  "$home/Pictures/Photos Library.photoslibrary/keep.txt" "$home/Applications/UURemote.app/Info.plist"
WIPE_USER_DATA=1
collect_candidates "$home"
joined="$(printf '%s\n' "${CANDIDATES[@]:-}")"
for p in "$home/Library/Keychains/login.keychain-db" "$home/Library/Cookies/Cookies.binarycookies" \
  "$home/Library/WebKit/state.db" "$home/.config/rustdesk/config.toml" \
  "$home/Library/Application Support/UURemote/auth.json" \
  "$home/Downloads/RustDesk-1.5.5.dmg" "$home/Documents/RustDesk.txt" "$home/Applications/UURemote.app"; do
  if printf '%s\n' "$joined" | grep -Fqx -- "$p"; then
    echo "remote data must not become a cleanup candidate: $p" >&2
    exit 1
  fi
done
for p in "$home/Library/Safari" "$home/Downloads/private.txt" "$home/Documents/notes.txt" "$home/Music/Music" "$home/.config/ordinary"; do
  if ! printf '%s\n' "$joined" | grep -Fqx -- "$p"; then
    echo "ordinary cleanup candidate missing: $p" >&2
    exit 1
  fi
done
if grep -Eq '/Library/(Keychains|Cookies|WebKit)' <<EOF
$joined
EOF
then
  echo "shared login stores must not become cleanup candidates" >&2
  exit 1
fi
echo "agent 5.6.1 remote-data protection tests passed"

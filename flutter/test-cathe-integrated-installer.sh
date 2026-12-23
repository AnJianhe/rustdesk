#!/bin/bash
set -eu
base="$(cd "$(dirname "$0")/assets/cathe" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
sed '/^# ---------- 主流程 ----------/,$d' "$base/provision-cathe.command" > "$tmp/functions.sh"
source "$tmp/functions.sh"
grep -Fq 'IPC_PATH="${CATHE_IPC_PATH:-/tmp/RustDesk-$(id -u)/ipc}"' "$tmp/functions.sh"
SCRIPT_DIR="$base"
uname() { case "$1" in -s) echo Darwin;; -m) echo arm64;; esac; }
sw_vers() { echo 14.0; }
id() { case "$1" in -un) echo tester;; -u) echo 501;; -Gn) echo admin;; esac; }
ioreg() { :; }
CATHE_APPLICATIONS_DIR="$tmp/Applications"
HOME="$tmp/home"
app="$CATHE_APPLICATIONS_DIR/RustDesk.app"
mkdir -p "$HOME" "$app/Contents/MacOS" "$app/Contents/Frameworks/App.framework/Resources/flutter_assets/assets/cathe"
printf '#!/bin/sh\nexit 0\n' > "$app/Contents/MacOS/RustDesk"
chmod +x "$app/Contents/MacOS/RustDesk"
if preflight; then
  echo 'missing integrated app asset must fail preflight' >&2
  exit 1
fi
cp "$base/provision-cathe.command" "$app/Contents/Frameworks/App.framework/Resources/flutter_assets/assets/cathe/provision-cathe.command"
preflight
verify_handover_script "$base/handover-macos.sh" "内嵌副本"
cp "$base/handover-macos.sh" "$tmp/tampered-handover.sh"
printf '\n# tampered\n' >> "$tmp/tampered-handover.sh"
if verify_handover_script "$tmp/tampered-handover.sh" "篡改测试" >/dev/null 2>&1; then
  echo 'tampered handover script must fail checksum verification' >&2
  exit 1
fi
grep -Fq "'handover-macos.sh'" "$(dirname "$0")/lib/desktop/widgets/cathe_installer_card.dart"
open() { return 0; }
wait_for_ipc() { return 0; }
RUSTDESK_APP="$tmp/Applications/RustDesk.app"
install_rustdesk
[[ "${STATUS_STATES[1]}" == passed ]]
[[ "${STATUS_NOTES[1]}" == *"不下载或替换应用"* ]]
wait_for_ipc() { return 1; }
if install_rustdesk; then
  echo 'missing IPC must fail' >&2
  exit 1
fi
[[ "${STATUS_STATES[2]}" == FAILED ]]
# Bash 3.2 can merge adjacent multibyte bytes into a bare variable name.
lc_all=C grep -Eq '\$[A-Za-z_][A-Za-z0-9_]*[^ -~]' "$base/provision-cathe.command" && { echo 'ambiguous variable boundary' >&2; exit 1; }
cmp -s "$base/provision-cathe.command" "$base/provision-cathe.sh"
HOME_DIR="$tmp/env-home"
mkdir -p "$HOME_DIR"
ENROLLED_DEVICE_ID="test-device"
ENROLL_TOKEN="0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
TENANT_AUTOLOGIN=1
TENANT_PASSWORD="tenant-test-password"
WINDOWS_FS_TEST=1
write_env_file >/dev/null
grep -Fqx 'RESET_HANDOVER=1' "$HOME_DIR/.rent-agent/rent-agent.env"
grep -Fqx 'RESET_AUTOLOGIN=1' "$HOME_DIR/.rent-agent/rent-agent.env"
grep -Fqx 'RESET_TARGET_USER=rent' "$HOME_DIR/.rent-agent/rent-agent.env"
grep -Fqx 'RESET_TARGET_PASSWORD=tenant-test-password' "$HOME_DIR/.rent-agent/rent-agent.env"
grep -Fq 'cathe-rentagent-handover' "$base/provision-cathe.command"
echo 'integrated installer tests passed'
# RustDesk login agent is a one-shot open, validated and loaded without replacing the app.
WORK_DIR="$tmp/work"
LAUNCH_AGENTS_DIR="$tmp/LaunchAgents"
CURRENT_UID=501
mkdir -p "$WORK_DIR" "$LAUNCH_AGENTS_DIR"
plutil() { return 0; }
launchctl() { echo "$*" >> "$tmp/launchctl.calls"; return 0; }
install_rustdesk_login_agent
startup="$LAUNCH_AGENTS_DIR/com.cathe.rustdesk.login.plist"
grep -Fq '<string>com.cathe.rustdesk.login</string>' "$startup"
grep -Fq '<string>/usr/bin/open</string><string>-g</string>' "$startup"
grep -Fq "<string>$RUSTDESK_APP</string>" "$startup"
grep -Fq 'bootstrap gui/501' "$tmp/launchctl.calls"
sed '/^# ---------- 主流程 ----------/,$d' "$base/handover-macos.sh" > "$tmp/handover-functions.sh"
source "$tmp/handover-functions.sh"
build_exclusions
is_excluded_app RustDesk || { echo 'handover must preserve RustDesk' >&2; exit 1; }
EMITTED=1
echo 'startup and handover tests passed'

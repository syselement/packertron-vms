#!/usr/bin/env bats

load helpers

setup() {
  CUSTOMIZE_SCRIPT="$BATS_TEST_DIRNAME/../03-customize-system.sh"

  # shellcheck source=../03-customize-system.sh
  source "$CUSTOMIZE_SCRIPT"

  SYSTEM_KEYRING_DIR="$BATS_TEST_TMPDIR/usr/share/keyrings"
  APT_SOURCES_DIR="$BATS_TEST_TMPDIR/etc/apt/sources.list.d"
  APT_TRUSTED_KEY_DIR="$BATS_TEST_TMPDIR/etc/apt/trusted.gpg.d"
  SYSTEMD_RUNTIME_DIR="$BATS_TEST_TMPDIR/run/systemd/system"
  SYSTEMD_CONFIG_DIR="$BATS_TEST_TMPDIR/etc/systemd/system"
  LOCAL_BIN_DIR="$BATS_TEST_TMPDIR/usr/local/bin"
  mkdir -p "$SYSTEM_KEYRING_DIR" "$APT_SOURCES_DIR" "$APT_TRUSTED_KEY_DIR"

  info() {
    printf 'INFO: %s\n' "$*"
  }

  ok() {
    printf 'OK: %s\n' "$*"
  }

  warn() {
    printf 'WARN: %s\n' "$*"
  }
}

@test "customization script can be sourced without initializing provisioning" {
  declare -F main >/dev/null
  declare -F initialize_runtime >/dev/null
  declare -F section >/dev/null
  declare -F install_package_array >/dev/null
  declare -F install_virtualization_stack >/dev/null
  [[ -z "$USER_NAME" ]]
  [[ -z "$ARCH" ]]
}

@test "logger renders message content literally" {
  t_reset=""

  run log "INFO" "" 'literal \n and %s content'

  [[ "$status" -eq 0 ]]
  [[ "$output" == *' INFO  literal \n and %s content' ]]
}

@test "major section logger uses a strong ANSI-free delimiter without terminal colors" {
  t_bold=""
  t_cyan=""
  t_reset=""

  run section "Repositories"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *" STEP  ==================== Repositories ====================" ]]
  [[ "$output" != *" WARN "* ]]
  [[ "$output" != *$'\e['* ]]
}

@test "manual step logger remains visually lighter than a major section" {
  t_bold=""
  t_cyan=""
  t_reset=""

  run manual_step "1. SSH private key"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *" STEP  --- 1. SSH private key ---" ]]
  [[ "$output" == *$'\n    ------------------------------------------------------------\n'* ]]
  [[ "$output" != *"===================="* ]]
  [[ "$output" != *$'\e['* ]]
}

@test "manual setup instructions use clean unprefixed body lines" {
  UBUNTU_VARIANT="desktop"
  USER_NAME="$(id -un)"

  run show_manual_setup_hints

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"STEP  ==================== Manual Post-Install Setup ===================="* ]]
  [[ "$output" == *"STEP  --- 1. Fingerprint login ---"* ]]
  [[ "$output" == *"STEP  --- 11. WireGuard connection ---"* ]]
  [[ "$output" == *"STEP  --- 12. Cockpit web console ---"* ]]
  [[ "$output" == *"STEP  --- 13. Clone Git repositories over SSH ---"* ]]
  [[ "$output" == *"STEP  --- 14. Virtualization ---"* ]]
  [[ "$output" == *"STEP  --- 15. Kubernetes command-line tools ---"* ]]
  [[ "$output" == *"STEP  --- 16. Syncthing ---"* ]]
  [[ "$output" == *"STEP  --- 17. Claude Code ---"* ]]
  [[ "$output" == *"STEP  --- 18. iximiuz Labs control (labctl) ---"* ]]
  [[ "$output" == *"STEP  --- 19. GitHub CLI (gh) ---"* ]]
  [[ "$output" == *'$ gh auth login'* ]]
  [[ "$output" == *"STEP  --- 20. cv4pve-vdi (Proxmox VE VDI client) ---"* ]]
  [[ "$output" == *'$ pveum role add CV4PVEVDI -privs "VM.Audit VM.Console VM.PowerMgmt VM.GuestAgent.Audit"'* ]]
  [[ "$output" == *'$ pveum acl modify /vms -user vdi@pve -role CV4PVEVDI'* ]]
  [[ "$(grep -c '^    ------------------------------------------------------------$' <<<"$output")" -eq 20 ]]
  [[ "$(grep -ci '^    .*documentation: https://' <<<"$output")" -eq 25 ]]
  [[ "$output" != *"/18"* ]]
  [[ "$output" == *"sudo nmcli connection import type wireguard file /etc/wireguard/wg0.conf"* ]]
  [[ "$output" == *"Visit: https://localhost:9443/"* ]]
  [[ "$output" == *"This applies the new libvirt group membership."* ]]
  [[ "$output" == *"http://127.0.0.1:8384/"* ]]
  [[ "$output" == *"systemctl --user status syncthing.service"* ]]
  [[ "$output" == *"Start a new shell so ~/.local/bin is available"* ]]
  [[ "$output" == *'$ claude /config'* ]]
  [[ "$output" == *'$ labctl --version'* ]]
  [[ "$output" == *'$ labctl auth login'* ]]
  [[ "$output" == *'$ kubectl version --client'* ]]
  [[ "$output" == *'$ helm version'* ]]
  [[ "$output" == *'$ k9s version'* ]]
  [[ "$output" == *'$ kubectx --help'* ]]
  [[ "$output" == *'$ kubens --help'* ]]
  [[ "$output" == *"https://github.com/iximiuz/labctl"* ]]
  [[ "$output" == *"https://code.visualstudio.com/docs/configure/settings-sync"* ]]
  [[ "$output" == *"https://cockpit-project.org/running.html"* ]]
  [[ "$output" == *"https://docs.syncthing.net/"* ]]
  [[ "$output" == *"https://code.claude.com/docs/en/overview"* ]]
  [[ "$output" == *$'\n    Open: Settings -> System -> Users -> Fingerprint Login'* ]]
  [[ "$output" == *$'\n    • Name: Home folder\n    Command: GNOME built-in launcher\n    Shortcut: Super+E'* ]]
  [[ "$output" == *$'\n    • Name: Launch terminal\n    Command: GNOME built-in launcher\n    Shortcut: Alt+T'* ]]
  [[ "$output" == *$'\n    • Name: Flameshot\n    Command: script --quiet --command'* ]]
  [[ "$output" == *$'\n    Shortcut: Shift+Alt+S'* ]]
  [[ "$output" == *$'\n    • Name: Smile\n    Command: flatpak run it.mijorus.smile\n    Shortcut: Super+.'* ]]
  [[ "$output" == *$'\n    • Name: Claude new chat'* ]]
  [[ "$(grep -c '^    ----------------------------------------$' <<<"$output")" -eq 4 ]]
  [[ "$output" == *$'\n    Command: claude-desktop claude://claude.ai/new'* ]]
  [[ "$output" == *$'\n    Shortcut: Ctrl+Alt+Space'* ]]
  [[ "$output" != *"Print or Shift+Alt+S"* ]]
  [[ "$output" != *"Super+Comma"* ]]
  [[ "$output" != *" INFO  "* ]]
  [[ "$output" != *" WARN "* ]]
}

@test "Server manual setup uses headless virtualization instructions" {
  UBUNTU_VARIANT="server"
  USER_NAME="$(id -un)"

  run show_manual_setup_hints

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"STEP  --- 1. SSH private key ---"* ]]
  [[ "$output" == *"STEP  --- 6. Virtualization ---"* ]]
  [[ "$output" == *"STEP  --- 7. Kubernetes command-line tools ---"* ]]
  [[ "$output" == *"STEP  --- 8. Syncthing ---"* ]]
  [[ "$output" == *"STEP  --- 9. Claude Code ---"* ]]
  [[ "$output" == *"STEP  --- 10. iximiuz Labs control (labctl) ---"* ]]
  [[ "$output" == *"STEP  --- 11. GitHub CLI (gh) ---"* ]]
  [[ "$output" == *'$ gh auth status'* ]]
  [[ "$output" == *'$ claude /config'* ]]
  [[ "$output" == *'$ labctl auth login'* ]]
  [[ "$output" == *"Manage this headless host with virsh or a remote virt-manager client."* ]]
  [[ "$output" != *'$ virt-manager --connect qemu:///system'* ]]
  [[ "$output" != *"Fingerprint login"* ]]
  [[ "$output" != *"Keyboard shortcuts"* ]]
  [[ "$output" != *"Brave"* ]]
  [[ "$output" != *"Obsidian"* ]]
  [[ "$output" != *"Telegram"* ]]
  [[ "$output" != *"cv4pve-vdi"* ]]
}

@test "external downloads use bounded transfer settings" {
  local curl_record="$BATS_TEST_TMPDIR/curl-record"

  curl() {
    printf '%s\n' "$@" >"$curl_record"
  }

  fetch_file "https://example.invalid/test" "$BATS_TEST_TMPDIR/download"

  grep -Fxq -- '--connect-timeout' "$curl_record"
  grep -Fxq -- '--max-time' "$curl_record"
  grep -Fxq -- '--speed-limit' "$curl_record"
  grep -Fxq -- '--speed-time' "$curl_record"
  grep -Fxq -- '--retry' "$curl_record"
}

@test "APT, Snap, and Homebrew network operations are bounded" {
  local apt_record="$BATS_TEST_TMPDIR/apt-record"

  apt-get() {
    printf '%s\n' "$@" >"$apt_record"
  }

  run_apt_get update

  grep -Fxq 'Acquire::Retries=3' "$apt_record"
  grep -Fxq 'Acquire::http::Timeout=30' "$apt_record"
  grep -Fxq 'Acquire::https::Timeout=30' "$apt_record"
  grep -Fq 'timeout --foreground 15m snap refresh' "$CUSTOMIZE_SCRIPT"
  grep -Fq 'timeout --foreground --kill-after=10s 15m' "$CUSTOMIZE_SCRIPT"
}

@test "provisioning logs enforce mode 0600 before capture" {
  local scripts_dir="$BATS_TEST_DIRNAME/.."

  # 02 and 03 both open their log through start_log_file in lib/logging.sh.
  grep -Fq 'install -m 0600 /dev/null "$LOG_FILE"' "$scripts_dir/lib/logging.sh"
  grep -Fq 'start_log_file' "$scripts_dir/02-provision-system.sh"
  grep -Fq 'start_log_file' "$scripts_dir/03-customize-system.sh"
  grep -Fq 'chmod 0600 "$LOG_FILE"' "$scripts_dir/90-bootstrap-baremetal.sh"
  grep -Fq 'chmod 0600 "$LOG_FILE"' "$scripts_dir/autoinstall-desktop.yaml"
  grep -Fq 'chmod 0600 "$LOG_FILE"' "$scripts_dir/autoinstall-server.yaml"
}

@test "requested APT and Flatpak packages remain organized by scope" {
  [[ " ${COMMON_PACKAGES[*]} " == *" cockpit "* ]]
  [[ " ${COMMON_PACKAGES[*]} " != *" helm "* ]]
  [[ " ${COMMON_PACKAGES[*]} " != *" kubectx "* ]]
  [[ " ${KUBERNETES_APT_PACKAGES[*]} " == *" helm "* ]]
  [[ " ${KUBERNETES_APT_PACKAGES[*]} " == *" kubectx "* ]]
  [[ " ${HOMEBREW_PACKAGES[*]} " == *" derailed/k9s/k9s "* ]]
  [[ " ${HOMEBREW_PACKAGES[*]} " == *" markdownlint-cli2 "* ]]
  [[ " ${HOMEBREW_PACKAGES[*]} " == *" nklmilojevic/sofka/sofka "* ]]
  local tool
  for tool in actionlint gitleaks zizmor; do
    [[ " ${HOMEBREW_PACKAGES[*]} " == *" ${tool} "* ]]
  done
  for tool in cloud-init libxml2-utils xorriso yamllint; do
    [[ " ${COMMON_PACKAGES[*]} " == *" ${tool} "* ]]
  done
  [[ " ${IAC_APT_PACKAGES[*]} " == " packer tofu " ]]
  [[ " ${COMMON_PACKAGES[*]} " == *" syncthing "* ]]
  [[ " ${COMMON_PACKAGES[*]} " == *" tailscale "* ]]
  # The netwatchlabs TUIs are all in homebrew-core with an x86_64_linux
  # bottle, so they are formulae rather than taps.
  for tool in diskwatch netwatch syswatch; do
    [[ " ${HOMEBREW_PACKAGES[*]} " == *" ${tool} "* ]]
  done
  [[ " ${COMMON_PACKAGES[*]} " != *" rdap "* ]]
  [[ " ${RELEASE_OPTIONAL_PACKAGES[*]} " == *" rdap "* ]]
  # rustnet comes only from a PPA, so it is availability-checked too.
  [[ " ${COMMON_PACKAGES[*]} " != *" rustnet "* ]]
  [[ " ${RELEASE_OPTIONAL_PACKAGES[*]} " == *" rustnet "* ]]
  [[ " ${DESKTOP_PACKAGES[*]} " == *" claude-desktop "* ]]
  [[ " ${DESKTOP_PACKAGES[*]} " == *" meld "* ]]
  [[ " ${DESKTOP_PACKAGES[*]} " == *" mkvtoolnix "* ]]
  [[ " ${DESKTOP_PACKAGES[*]} " == *" mkvtoolnix-gui "* ]]
  [[ " ${DESKTOP_PACKAGES[*]} " == *" pcscd "* ]]
  [[ " ${DESKTOP_PACKAGES[*]} " == *" typora "* ]]
  [[ " ${FLATPAK_PACKAGES[*]} " == *" org.cryptomator.Cryptomator "* ]]
  [[ " ${FLATPAK_PACKAGES[*]} " == *" it.mijorus.smile "* ]]
  [[ " ${FLATPAK_PACKAGES[*]} " == *" org.jdownloader.JDownloader "* ]]
  [[ " ${VIRTUALIZATION_HOST_PACKAGES[*]} " == *" cockpit-machines "* ]]
  [[ " ${VIRTUALIZATION_HOST_PACKAGES[*]} " == *" libvirt-daemon-system "* ]]
  [[ " ${VIRTUALIZATION_HOST_PACKAGES[*]} " != *" virt-manager "* ]]
  [[ " ${VIRTUALIZATION_DESKTOP_PACKAGES[*]} " == *" virt-manager "* ]]
  [[ " ${VIRTUALIZATION_DESKTOP_PACKAGES[*]} " != *" cockpit-machines "* ]]
  [[ " ${VIRTUALIZATION_HOST_PACKAGES[*]} " != *" qemu-kvm "* ]]
}

cv4pve_vdi_fixture() {
  # Builds a release archive and metadata whose digest is "$1": "match" for
  # the archive's real SHA-256, "wrong" for a mismatch, "none" for no digest.
  # $2 names the archive entry, cv4pve-vdi unless a test wants another.
  local digest_mode="$1"
  local entry="${2:-cv4pve-vdi}"
  local digest

  CV4PVE_FIXTURE_DIR="$BATS_TEST_TMPDIR/cv4pve-fixture"
  mkdir -p "$CV4PVE_FIXTURE_DIR/content"
  printf '#!/usr/bin/env bash\nprintf cv4pve-vdi\n' >"$CV4PVE_FIXTURE_DIR/content/$entry"
  (cd "$CV4PVE_FIXTURE_DIR/content" && zip -q ../release.zip "$entry")

  case "$digest_mode" in
    match) digest="sha256:$(sha256sum "$CV4PVE_FIXTURE_DIR/release.zip" | awk '{print $1}')" ;;
    wrong) digest="sha256:$(printf '%064d' 0)" ;;
    none) digest="" ;;
  esac
  jq -n --arg digest "$digest" '{
    tag_name: "v1.7.1",
    assets: [{
      name: "cv4pve-vdi-linux-x64.zip",
      browser_download_url: "https://github.com/Corsinvest/cv4pve-vdi/releases/download/v1.7.1/cv4pve-vdi-linux-x64.zip",
      digest: (if $digest == "" then null else $digest end)
    }]
  }' >"$CV4PVE_FIXTURE_DIR/release.json"

  ARCH="amd64"
  CV4PVE_VDI_INSTALL_DIR="$BATS_TEST_TMPDIR/opt/cv4pve-vdi"
  CV4PVE_VDI_DESKTOP_FILE="$BATS_TEST_TMPDIR/usr/local/share/applications/cv4pve-vdi.desktop"
  CV4PVE_DOWNLOAD_RECORD="$BATS_TEST_TMPDIR/cv4pve-downloads"

  fetch_file() {
    printf '%s\n' "$1" >>"$CV4PVE_DOWNLOAD_RECORD"
    case "$1" in
      https://api.github.com/repos/Corsinvest/cv4pve-vdi/releases/latest)
        cp "$CV4PVE_FIXTURE_DIR/release.json" "$2"
        ;;
      https://github.com/Corsinvest/cv4pve-vdi/releases/download/*)
        cp "$CV4PVE_FIXTURE_DIR/release.zip" "$2"
        ;;
      *)
        return 2
        ;;
    esac
  }
}

@test "cv4pve-vdi installs the digest-verified binary and skips an identical rerun" {
  cv4pve_vdi_fixture match

  run install_cv4pve_vdi

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"cv4pve-vdi 1.7.1 installed"* ]]
  [[ -x "$CV4PVE_VDI_INSTALL_DIR/cv4pve-vdi" ]]
  [[ "$(readlink "$LOCAL_BIN_DIR/cv4pve-vdi")" == "$CV4PVE_VDI_INSTALL_DIR/cv4pve-vdi" ]]
  [[ "$(<"$CV4PVE_VDI_INSTALL_DIR/.packertron-version")" == "1.7.1" ]]
  grep -Fqx "Exec=$CV4PVE_VDI_INSTALL_DIR/cv4pve-vdi" "$CV4PVE_VDI_DESKTOP_FILE"
  [[ -z "$(find "$CV4PVE_VDI_INSTALL_DIR" -name 'cv4pve-vdi.tmp.*' -print -quit)" ]]

  run install_cv4pve_vdi

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"cv4pve-vdi 1.7.1 already installed, skipping"* ]]
  [[ "$(grep -c '/releases/download/' "$CV4PVE_DOWNLOAD_RECORD")" -eq 1 ]]
}

@test "cv4pve-vdi rejects an archive that does not match its published digest" {
  cv4pve_vdi_fixture wrong

  run install_cv4pve_vdi

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"SHA-256 verification failed for cv4pve-vdi v1.7.1 archive"* ]]
  [[ ! -e "$CV4PVE_VDI_INSTALL_DIR/cv4pve-vdi" ]]
  [[ ! -e "$LOCAL_BIN_DIR/cv4pve-vdi" ]]
}

@test "cv4pve-vdi refuses a release with no published digest" {
  cv4pve_vdi_fixture none

  run install_cv4pve_vdi

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"GitHub published no SHA-256 digest for cv4pve-vdi-linux-x64.zip"* ]]
  [[ "$(grep -c '/releases/download/' "$CV4PVE_DOWNLOAD_RECORD" || true)" -eq 0 ]]
  [[ ! -e "$CV4PVE_VDI_INSTALL_DIR/cv4pve-vdi" ]]
}

@test "cv4pve-vdi rejects an archive that holds anything but its binary" {
  cv4pve_vdi_fixture match not-cv4pve-vdi

  run install_cv4pve_vdi

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"archive must contain only the cv4pve-vdi binary"* ]]
  [[ ! -e "$CV4PVE_VDI_INSTALL_DIR/cv4pve-vdi" ]]
}

@test "cv4pve-vdi upgrades when the marker names an older release" {
  cv4pve_vdi_fixture match
  mkdir -p "$CV4PVE_VDI_INSTALL_DIR"
  printf '1.6.0\n' >"$CV4PVE_VDI_INSTALL_DIR/.packertron-version"

  run install_cv4pve_vdi

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"cv4pve-vdi 1.7.1 installed"* ]]
  [[ "$(<"$CV4PVE_VDI_INSTALL_DIR/.packertron-version")" == "1.7.1" ]]
  [[ "$(grep -c '/releases/download/' "$CV4PVE_DOWNLOAD_RECORD")" -eq 1 ]]
}

@test "cv4pve-vdi replaces a hand-installed binary at both paths" {
  cv4pve_vdi_fixture match
  mkdir -p "$LOCAL_BIN_DIR" "$(dirname "$CV4PVE_VDI_INSTALL_DIR")"
  printf 'hand-installed\n' >"$LOCAL_BIN_DIR/cv4pve-vdi"
  printf 'hand-installed\n' >"$CV4PVE_VDI_INSTALL_DIR"

  run install_cv4pve_vdi

  [[ "$status" -eq 0 ]]
  [[ -d "$CV4PVE_VDI_INSTALL_DIR" && -x "$CV4PVE_VDI_INSTALL_DIR/cv4pve-vdi" ]]
  [[ "$(readlink "$LOCAL_BIN_DIR/cv4pve-vdi")" == "$CV4PVE_VDI_INSTALL_DIR/cv4pve-vdi" ]]
  [[ -z "$(find "$(dirname "$CV4PVE_VDI_INSTALL_DIR")" "$LOCAL_BIN_DIR" -name '*.pre-packertron')" ]]

  run install_cv4pve_vdi

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"already installed, skipping"* ]]
}

@test "kubectl installs the checksum-verified stable binary and skips an identical rerun" {
  local download_record="$BATS_TEST_TMPDIR/kubectl-downloads"

  fetch_file() {
    printf '%s\n' "$1" >>"$download_record"
    case "$1" in
      "$KUBECTL_STABLE_URL")
        printf 'v1.36.2\n' >"$2"
        ;;
      */kubectl)
        cat >"$2" <<'KUBECTL'
#!/usr/bin/env bash
printf '{"clientVersion":{"gitVersion":"v1.36.2"}}\n'
KUBECTL
        ;;
      */kubectl.sha256)
        sha256sum "${2%.sha256}" | awk '{print $1}' >"$2"
        ;;
      *)
        return 2
        ;;
    esac
  }

  run install_kubectl

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"kubectl v1.36.2 installed"* ]]
  [[ -x "$LOCAL_BIN_DIR/kubectl" ]]

  run install_kubectl

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"kubectl v1.36.2 already installed, skipping"* ]]
  [[ "$(grep -c '/kubectl$' "$download_record")" -eq 1 ]]
  [[ "$(grep -c '/kubectl.sha256$' "$download_record")" -eq 1 ]]
}

@test "kubectl is staged beside its target and moved into place" {
  local move_record="$BATS_TEST_TMPDIR/kubectl-move-record"

  fetch_file() {
    case "$1" in
      "$KUBECTL_STABLE_URL") printf 'v1.36.2\n' >"$2" ;;
      */kubectl)
        cat >"$2" <<'KUBECTL'
#!/usr/bin/env bash
printf '{"clientVersion":{"gitVersion":"v1.36.2"}}\n'
KUBECTL
        ;;
      */kubectl.sha256) sha256sum "${2%.sha256}" | awk '{print $1}' >"$2" ;;
      *) return 2 ;;
    esac
  }

  mv() {
    printf '%s\n' "$*" >>"$move_record"
    command mv "$@"
  }

  install -d -m 0755 "$LOCAL_BIN_DIR"
  printf '#!/usr/bin/env bash\nprintf stale\n' >"$LOCAL_BIN_DIR/kubectl"
  chmod 0755 "$LOCAL_BIN_DIR/kubectl"

  run install_kubectl

  [[ "$status" -eq 0 ]]
  # The binary must arrive by rename from a staging file next to the target.
  # `install` writing straight to the destination unlinks it first, so an
  # interrupt would leave nothing usable at the path.
  grep -Eq "^-f -- ${LOCAL_BIN_DIR}/kubectl\.tmp\.[A-Za-z0-9]+ ${LOCAL_BIN_DIR}/kubectl$" \
    "$move_record"
  # No staging file may survive the install.
  [[ -z "$(find "$LOCAL_BIN_DIR" -name 'kubectl.tmp.*' -print -quit)" ]]
  [[ -x "$LOCAL_BIN_DIR/kubectl" ]]
}

@test "kubectl rejects a binary that does not match the published checksum" {
  fetch_file() {
    case "$1" in
      "$KUBECTL_STABLE_URL") printf 'v1.36.2\n' >"$2" ;;
      */kubectl) printf 'invalid binary\n' >"$2" ;;
      */kubectl.sha256) printf '%064d\n' 0 >"$2" ;;
      *) return 2 ;;
    esac
  }

  run install_kubectl

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"SHA-256 verification failed for kubectl v1.36.2"* ]]
  [[ ! -e "$LOCAL_BIN_DIR/kubectl" ]]
}

@test "Desktop virtualization installs the native QEMU host and virt-manager" {
  ARCH="amd64"
  UBUNTU_VARIANT="desktop"

  install_package_array() {
    printf '<%s>\n' "$@"
  }

  run install_virtualization_stack

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"<cockpit-machines>"* ]]
  [[ "$output" == *"<cpu-checker>"* ]]
  [[ "$output" == *"<libvirt-daemon-system>"* ]]
  [[ "$output" == *"<qemu-system-x86>"* ]]
  [[ "$output" == *"<virt-manager>"* ]]
  [[ "$output" != *"<qemu-kvm>"* ]]
}

@test "Server virtualization installs libvirt and native QEMU without virt-manager" {
  ARCH="amd64"
  UBUNTU_VARIANT="server"

  install_package_array() {
    printf '<%s>\n' "$@"
  }

  run install_virtualization_stack

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"<cockpit-machines>"* ]]
  [[ "$output" == *"<libvirt-daemon-system>"* ]]
  [[ "$output" == *"<qemu-system-x86>"* ]]
  [[ "$output" != *"<virt-manager>"* ]]
}

@test "virtualization rerun skips packages that are already installed" {
  local query_record="$BATS_TEST_TMPDIR/virtualization-query-record"
  ARCH="amd64"
  UBUNTU_VARIANT="desktop"

  dpkg-query() {
    printf '%s\n' "${@: -1}" >>"$query_record"
    printf 'install ok installed'
  }
  run_apt_get() {
    printf 'unexpected package installation: %s\n' "$*" >&2
    return 99
  }

  run install_virtualization_stack

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"virtualization: all packages already installed"* ]]
  [[ "$output" != *"unexpected package installation"* ]]
  grep -Fqx "cockpit-machines" "$query_record"
  grep -Fqx "libvirt-daemon-system" "$query_record"
  grep -Fqx "qemu-system-x86" "$query_record"
  grep -Fqx "virt-manager" "$query_record"
}

@test "virtualization rejects an unsupported architecture clearly" {
  ARCH="unsupported"
  UBUNTU_VARIANT="server"

  install_package_array() {
    printf 'unexpected package installation\n' >&2
    return 99
  }

  run install_virtualization_stack

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"virtualization is not configured for architecture unsupported"* ]]
  [[ "$output" != *"unexpected package installation"* ]]
}

@test "target-user helper provides the resolved identity and home" {
  TARGET_USER="testuser"
  TARGET_HOME="/home/testuser"
  TARGET_UID="1234"
  TARGET_GROUP="testgroup"

  sudo() {
    printf '<%s>\n' "$@"
  }

  run run_as_target_user command-name argument

  [[ "$status" -eq 0 ]]
  [[ "$output" == *'<-u>'*'<testuser>'* ]]
  [[ "$output" == *'<-g>'*'<testgroup>'* ]]
  [[ "$output" == *'<HOME=/home/testuser>'* ]]
  [[ "$output" == *'<TARGET_USER=testuser>'* ]]
  [[ "$output" == *'<TARGET_HOME=/home/testuser>'* ]]
  [[ "$output" == *'<TARGET_UID=1234>'* ]]
  [[ "$output" == *'<TARGET_GROUP=testgroup>'* ]]
  [[ "$output" == *'<command-name>'*'<argument>'* ]]
}

@test "GNOME helper uses the target user's existing D-Bus session" {
  TARGET_UID="1234"

  gnome_user_bus_available() {
    return 0
  }
  run_as_target_user() {
    printf '<%s>\n' "$@"
  }

  run run_as_gnome_user command-name argument

  [[ "$status" -eq 0 ]]
  [[ "$output" == *'<XDG_RUNTIME_DIR=/run/user/1234>'* ]]
  [[ "$output" == *'<DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1234/bus>'* ]]
  [[ "$output" == *'<command-name>'*'<argument>'* ]]
  [[ "$output" != *'<dbus-run-session>'* ]]
}

@test "GNOME helper uses one temporary D-Bus session during automation" {
  TARGET_UID="1234"

  gnome_user_bus_available() {
    return 1
  }
  run_as_target_user() {
    printf '<%s>\n' "$@"
  }

  run run_as_gnome_user command-name argument

  [[ "$status" -eq 0 ]]
  [[ "$output" == *'<dbus-run-session>'*'<-->'*'<command-name>'*'<argument>'* ]]
  [[ "$output" != *'<DBUS_SESSION_BUS_ADDRESS='* ]]
}

@test "wallpaper preparation uses the script-local asset without repository synchronization" {
  local source_file="$BATS_TEST_DIRNAME/../ubuntu-wallpaper.png"

  use_target_user

  git() {
    printf 'unexpected wallpaper repository synchronization\n' >&2
    return 99
  }

  run configure_desktop_wallpaper

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"GNOME wallpaper file ready"* ]]
  [[ "$output" != *"unexpected wallpaper repository synchronization"* ]]
  cmp -s "$source_file" "$TARGET_HOME/.config/background"
}

@test "GNOME preferences persist dock position and enable installed user extensions" {
  local fake_bin="$BATS_TEST_TMPDIR/bin"
  local settings_dir="$BATS_TEST_TMPDIR/settings"
  local command_log="$BATS_TEST_TMPDIR/gsettings.log"

  TARGET_HOME="$BATS_TEST_TMPDIR"

  mkdir -p \
    "$fake_bin" \
    "$settings_dir" \
    "$BATS_TEST_TMPDIR/.local/share/gnome-shell/extensions/dim-background-windows@stephane-13.github.com/schemas" \
    "$BATS_TEST_TMPDIR/.local/share/gnome-shell/extensions/system-monitor-panel@naimur" \
    "$BATS_TEST_TMPDIR/.local/share/gnome-shell/extensions/hide-universal-access@akiirui.github.io" \
    "$BATS_TEST_TMPDIR/.local/share/gnome-shell/extensions/smile-extension@mijorus.it"

  cat >"$fake_bin/gsettings" <<'FAKE_GSETTINGS'
#!/usr/bin/env bash
set -euo pipefail

if [[ "$1" == "--schemadir" ]]; then
  shift 2
fi

command="$1"
schema="${2:-}"
key="${3:-}"
safe_schema="${schema//\//_}"
safe_schema="${safe_schema//:/_}"
state_file="${FAKE_SETTINGS_DIR}/${safe_schema}.${key}"

case "$command" in
  list-schemas)
    printf '%s\n' \
      org.gnome.desktop.interface \
      org.gnome.desktop.background \
      org.gnome.shell.extensions.dash-to-dock \
      org.gnome.desktop.notifications \
      org.gnome.desktop.screensaver \
      org.gnome.desktop.session \
      org.gnome.system.location \
      org.gnome.settings-daemon.plugins.color \
      org.gnome.desktop.sound \
      org.gnome.settings-daemon.plugins.power \
      org.gnome.settings-daemon.plugins.media-keys \
      org.freedesktop.ibus.panel.emoji \
      org.gnome.shell.extensions.ding \
      org.gnome.desktop.peripherals.touchpad \
      org.gnome.shell.extensions.dim-background-windows \
      org.gnome.shell
    ;;
  list-keys)
    printf '%s\n' \
      color-scheme document-font-name font-name gtk-theme monospace-font-name \
      show-battery-percentage text-scaling-factor picture-uri picture-uri-dark picture-options \
      click-action dash-max-icon-size \
      dock-position extend-height show-trash show-in-lock-screen lock-delay \
      lock-enabled ubuntu-lock-on-suspend idle-delay enabled night-light-enabled \
      night-light-schedule-automatic night-light-schedule-from night-light-schedule-to \
      night-light-temperature allow-volume-above-100-percent power-button-action \
      show-home natural-scroll favorite-apps disable-user-extensions \
      enabled-extensions disabled-extensions brightness saturation \
      custom-keybindings hotkey home terminal name command binding
    ;;
  writable)
    printf 'true\n'
    ;;
  get)
    if [[ -f "$state_file" ]]; then
      cat "$state_file"
    elif [[ "$key" == "dock-position" ]]; then
      printf "'BOTTOM'\n"
    elif [[ "$key" == "enabled-extensions" || "$key" == "disabled-extensions" ]]; then
      printf '@as []\n'
    elif [[ "$schema" == "org.gnome.settings-daemon.plugins.media-keys" && "$key" == "custom-keybindings" ]]; then
      printf "['/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom2/', '/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom7/']\n"
    elif [[ "$schema" == "org.freedesktop.ibus.panel.emoji" && "$key" == "hotkey" ]]; then
      printf "['<Super>period', '<Super>semicolon']\n"
    elif [[ "$schema" == *"custom2/" && "$key" == "name" ]]; then
      printf "'Unrelated shortcut'\n"
    elif [[ "$schema" == *"custom2/" && "$key" == "command" ]]; then
      printf "'leave-me-alone'\n"
    elif [[ "$schema" == *"custom2/" && "$key" == "binding" ]]; then
      printf "'<Alt>u'\n"
    elif [[ "$schema" == *"custom7/" && "$key" == "name" ]]; then
      printf "'Flameshot'\n"
    elif [[ "$schema" == *"custom7/" && "$key" == "command" ]]; then
      printf "'stale-flameshot-command'\n"
    elif [[ "$schema" == *"custom7/" && "$key" == "binding" ]]; then
      printf "'<Alt>f'\n"
    elif [[ "$schema" == org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:* ]]; then
      printf "''\n"
    else
      printf 'false\n'
    fi
    ;;
  set)
    printf '%s\t%s\t%s\n' "$schema" "$key" "$4" >>"$FAKE_GSETTINGS_LOG"
    printf '%s\n' "$4" >"$state_file"
    ;;
  *)
    exit 2
    ;;
esac
FAKE_GSETTINGS
  chmod +x "$fake_bin/gsettings"

  gnome_user_bus_available() {
    return 1
  }
  run_as_gnome_user() {
    HOME="$BATS_TEST_TMPDIR" \
      PATH="$fake_bin:$PATH" \
      FAKE_SETTINGS_DIR="$settings_dir" \
      FAKE_GSETTINGS_LOG="$command_log" \
      "$@"
  }

  run apply_gnome_preferences

  [[ "$status" -eq 0 ]]
  grep -Fq $'org.gnome.shell.extensions.dash-to-dock\tdock-position\t\x27BOTTOM\x27' "$command_log"
  grep -Fq $'org.gnome.desktop.background\tpicture-uri\t\x27file://' "$command_log"
  grep -Fq $'org.gnome.shell.extensions.dim-background-windows\tbrightness\t0.8' "$command_log"
  grep -Fq $'org.gnome.shell.extensions.dim-background-windows\tsaturation\t1.0' "$command_log"
  grep -Fq 'dim-background-windows@stephane-13.github.com' \
    "$settings_dir/org.gnome.shell.enabled-extensions"
  grep -Fq 'hide-universal-access@akiirui.github.io' \
    "$settings_dir/org.gnome.shell.enabled-extensions"
  grep -Fq 'smile-extension@mijorus.it' \
    "$settings_dir/org.gnome.shell.enabled-extensions"
  grep -Fq $'org.gnome.settings-daemon.plugins.media-keys\thome\t[\x27<Super>e\x27]' "$command_log"
  grep -Fq $'org.gnome.settings-daemon.plugins.media-keys\tterminal\t[\x27<Alt>t\x27]' "$command_log"
  grep -Fq $'org.freedesktop.ibus.panel.emoji\thotkey\t@as []' "$command_log"
  grep -Fq $'custom7/\tcommand\t\x27script --quiet --command "/usr/bin/flameshot gui --clipboard --path ' "$command_log"
  grep -Fq $'custom7/\tbinding\t\x27<Shift><Alt>s\x27' "$command_log"
  grep -Fq $'custom0/\tname\t\x27Smile\x27' "$command_log"
  grep -Fq $'custom0/\tcommand\t\x27flatpak run it.mijorus.smile\x27' "$command_log"
  grep -Fq $'custom1/\tname\t\x27Claude new chat\x27' "$command_log"
  grep -Fq $'custom1/\tbinding\t\x27<Control><Alt>space\x27' "$command_log"
  ! grep -Fq $'custom2/\t' "$command_log"
  [[ "$output" == *"VERIFY shortcut name=Flameshot"* ]]
  [[ "$output" == *"VERIFY shortcut name=Smile command=flatpak run it.mijorus.smile binding=<Super>period"* ]]
  [[ "$output" == *"VERIFY shortcut name=Claude new chat command=claude-desktop claude://claude.ai/new binding=<Control><Alt>space"* ]]
  [[ "$output" == *"VERIFY launcher Home folder binding=['<Super>e']"* ]]
  [[ "$output" == *"VERIFY launcher Launch terminal binding=['<Alt>t']"* ]]
  [[ "$output" == *"VERIFY IBus emoji hotkey=@as []"* ]]

  local custom_paths_file="$settings_dir/org.gnome.settings-daemon.plugins.media-keys.custom-keybindings"
  local custom_paths_before
  custom_paths_before="$(<"$custom_paths_file")"
  [[ "$custom_paths_before" == "['/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom2/', '/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom7/', '/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom0/', '/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/custom1/']" ]]

  : >"$command_log"
  run apply_gnome_preferences

  [[ "$status" -eq 0 ]]
  [[ "$(<"$custom_paths_file")" == "$custom_paths_before" ]]
  ! grep -Fq 'org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:' "$command_log"
  ! grep -Fq $'org.freedesktop.ibus.panel.emoji\thotkey\t' "$command_log"
}

@test "GNOME extension download is staged, validated, and installed as the target user" {
  local command_record="$BATS_TEST_TMPDIR/extension-command"
  local validation_record="$BATS_TEST_TMPDIR/extension-validation"
  local uuid="test-extension@example.com"

  use_target_user

  command() {
    if [[ "$1" == "-v" ]]; then
      return 0
    fi
    builtin command "$@"
  }
  fetch_file() {
    printf 'staged extension\n' >"$2"
  }
  validate_zip_archive() {
    printf '%s|%s\n' "$1" "$2" >"$validation_record"
  }
  validate_gnome_extension_archive() {
    printf '%s\n' "$2" >>"$validation_record"
  }
  run_as_target_user() {
    printf '%s\n' "$*" >"$command_record"
    mkdir -p "$TARGET_HOME/.local/share/gnome-shell/extensions/$uuid"
    printf '{"uuid":"%s"}\n' "$uuid" \
      >"$TARGET_HOME/.local/share/gnome-shell/extensions/$uuid/metadata.json"
  }

  run install_gnome_extension_from_zip \
    "Test Extension" "$uuid" "https://example.invalid/extension.zip"

  [[ "$status" -eq 0 ]]
  grep -Fq 'gnome-extensions install --force' "$command_record"
  grep -Fq "$uuid" "$validation_record"
  [[ "$output" == *"Test Extension extension installed for ${TARGET_USER}"* ]]

  fetch_file() {
    printf 'unexpected extension download\n' >&2
    return 99
  }
  run_as_target_user() {
    printf 'unexpected extension reinstall\n' >&2
    return 99
  }
  run install_gnome_extension_from_zip \
    "Test Extension" "$uuid" "https://example.invalid/extension.zip"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"already installed and verified, skipping"* ]]
  [[ "$output" != *"unexpected extension"* ]]
}

@test "Dim Background Windows uses the pinned stable GNOME Extensions bundle" {
  TARGET_USER="testuser"

  install_gnome_extension_from_zip() {
    printf '<%s>\n' "$@"
  }
  compile_gnome_extension_schemas() {
    printf '<compile:%s>\n' "$*"
  }

  for VERSION_ID in 24.04 26.04; do
    run install_dim_background_windows_extension "$TARGET_USER"

    [[ "$status" -eq 0 ]]
    [[ "$output" == *'<Dim Background Windows>'* ]]
    [[ "$output" == *'<dim-background-windows@stephane-13.github.com>'* ]]
    [[ "$output" == *'<https://extensions.gnome.org/download-extension/dim-background-windows@stephane-13.github.com.shell-extension.zip?version_tag=70012>'* ]]
    [[ "$output" == *'<compile:Dim Background Windows dim-background-windows@stephane-13.github.com>'* ]]
  done
}

@test "Smile complementary extension uses the active GNOME 45 through 50 bundle" {
  TARGET_USER="testuser"

  install_gnome_extension_from_zip() {
    printf '<%s>\n' "$@"
  }

  for VERSION_ID in 24.04 26.04; do
    run install_smile_complementary_extension "$TARGET_USER"

    [[ "$status" -eq 0 ]]
    [[ "$output" == *'<Smile complementary>'* ]]
    [[ "$output" == *'<smile-extension@mijorus.it>'* ]]
    [[ "$output" == *'<https://extensions.gnome.org/review/download/70078.shell-extension.zip>'* ]]
  done
}

@test "GNOME extension schemas compile once and remain target-owned" {
  local uuid="test-extension@example.com"
  local schema_dir
  local compile_record="$BATS_TEST_TMPDIR/schema-compile.log"

  use_target_user
  schema_dir="$TARGET_HOME/.local/share/gnome-shell/extensions/$uuid/schemas"

  mkdir -p "$schema_dir"
  printf '<schemalist/>\n' >"$schema_dir/org.example.gschema.xml"

  command() {
    if [[ "$1" == "-v" && "$2" == "glib-compile-schemas" ]]; then
      return 0
    fi
    builtin command "$@"
  }
  run_as_target_user() {
    printf '%s\n' "$*" >>"$compile_record"
    touch "$schema_dir/gschemas.compiled"
  }

  run compile_gnome_extension_schemas "Test Extension" "$uuid"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Test Extension extension schemas compiled"* ]]
  [[ "$(<"$compile_record")" == "glib-compile-schemas $schema_dir" ]]

  run compile_gnome_extension_schemas "Test Extension" "$uuid"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"schemas already compiled"* ]]
  [[ "$(wc -l <"$compile_record")" -eq 1 ]]
}

@test "failed GNOME extension download does not invoke the target installer" {
  use_target_user
  mkdir -p "$TARGET_HOME/.local/share/gnome-shell/extensions/test-extension@example.com"
  printf 'preserve me\n' >"$TARGET_HOME/.local/share/gnome-shell/extensions/test-extension@example.com/local-state"

  command() {
    if [[ "$1" == "-v" ]]; then
      return 0
    fi
    builtin command "$@"
  }
  fetch_file() {
    return 28
  }
  run_as_target_user() {
    printf 'unexpected target installer\n' >&2
    return 99
  }

  run install_gnome_extension_from_zip \
    "Test Extension" "test-extension@example.com" "https://example.invalid/extension.zip"

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"failed downloading Test Extension extension"* ]]
  [[ "$output" != *"unexpected target installer"* ]]
  [[ "$(<"$TARGET_HOME/.local/share/gnome-shell/extensions/test-extension@example.com/local-state")" == "preserve me" ]]
}

@test "APT package helper skips packages that are already installed" {
  dpkg-query() {
    printf 'install ok installed\n'
  }
  apt-get() {
    printf 'unexpected apt invocation\n' >&2
    return 99
  }

  run install_package_array "test" installed-package

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"all packages already installed"* ]]
  [[ "$output" != *"unexpected apt invocation"* ]]
}

@test "APT package helper installs only missing packages with lock handling" {
  dpkg-query() {
    if [[ "${*: -1}" == "installed-package" ]]; then
      printf 'install ok installed\n'
      return 0
    fi
    return 1
  }
  apt-get() {
    printf 'apt-get arguments: %s\n' "$*"
  }

  run install_package_array "test" installed-package missing-package

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"DPkg::Lock::Timeout=300"* ]]
  [[ "$output" == *"missing-package"* ]]
  [[ "$output" != *"install -y -qq installed-package"* ]]
}

@test "APT package helper propagates installation failure" {
  dpkg-query() {
    return 1
  }
  apt-get() {
    return 42
  }

  run install_package_array "test" required-package

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"failed installing test packages: required-package"* ]]
  [[ "$output" != *"package installation completed"* ]]
}

@test "release-optional packages skip entries unavailable on Ubuntu 24.04" {
  VERSION_ID="24.04"
  apt-cache() {
    return 1
  }
  install_package_array() {
    printf 'unexpected package installation\n' >&2
    return 99
  }

  run install_available_package_array "release-optional" rdap

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"rdap is unavailable for Ubuntu 24.04; skipping"* ]]
  [[ "$output" != *"unexpected package installation"* ]]
}

@test "unavailable packages are summarised as a warning, not just an info line" {
  VERSION_ID="24.04"
  apt-cache() {
    [[ "$2" != "hardinfo2" ]]
  }
  install_package_array() {
    printf 'installing: %s\n' "$*"
  }

  run install_available_package_array "Desktop" gparted hardinfo2 meld

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"WARN: Desktop: skipped 1 unavailable package(s): hardinfo2"* ]]
  [[ "$output" == *"installing: Desktop gparted meld"* ]]
}

@test "Desktop packages tolerate an entry missing from this release" {
  # DESKTOP_PACKAGES is shared across releases, so a package that entered
  # Ubuntu after 24.04 must not abort the entire customization run.
  VERSION_ID="24.04"
  apt-cache() {
    return 1
  }
  install_package_array() {
    printf 'unexpected package installation\n' >&2
    return 99
  }

  run install_available_package_array "Desktop" "${DESKTOP_PACKAGES[@]}"

  [[ "$status" -eq 0 ]]
  [[ "$output" != *"unexpected package installation"* ]]
  [[ "$output" == *"WARN: Desktop: skipped ${#DESKTOP_PACKAGES[@]} unavailable package(s)"* ]]
}

@test "release-optional packages install entries available on Ubuntu 26.04" {
  local install_record="$BATS_TEST_TMPDIR/install-record"

  VERSION_ID="26.04"
  apt-cache() {
    return 0
  }
  install_package_array() {
    printf '%s\n' "$*" >"$install_record"
  }

  install_available_package_array "release-optional" rdap

  [[ "$(<"$install_record")" == "release-optional rdap" ]]
}

@test "RustNet PPA is added on every series upstream builds for" {
  # Upstream builds 22.04, 24.04 and 26.04 only, because the crate needs rustc
  # 1.88. Unlike fastfetch, 26.04 still needs the PPA.
  local log="$BATS_TEST_TMPDIR/ppa-log" record="$BATS_TEST_TMPDIR/recorded" series

  add-apt-repository() { printf 'deb domcyrus/rustnet\n' >"$APT_SOURCES_DIR/rustnet-${VERSION_ID}.list"; }
  apt_transaction_record_created_file() { printf '%s\n' "$1" >>"$record"; }

  for series in 22.04 24.04 26.04; do
    VERSION_ID="$series"
    APT_SOURCES_CHANGED=false
    rm -f "$APT_SOURCES_DIR"/rustnet-*.list

    # Not "run": APT_SOURCES_CHANGED is assigned in the function's own shell,
    # and a subshell would discard the flag main() reads.
    ensure_rustnet_ppa >"$log"

    grep -Fq "added RustNet PPA for Ubuntu ${series}" "$log"
    [[ "$APT_SOURCES_CHANGED" == true ]]
    grep -Fq "rustnet-${series}.list" "$record"
  done
}

@test "RustNet PPA is left alone when it is already configured" {
  VERSION_ID="24.04"
  APT_SOURCES_CHANGED=false
  printf 'deb domcyrus/rustnet\n' >"$APT_SOURCES_DIR/rustnet.list"
  add-apt-repository() { printf 'unexpected add-apt-repository\n' >&2; return 99; }

  run ensure_rustnet_ppa

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"RustNet PPA already present"* ]]
  [[ "$output" != *unexpected* ]]
  [[ "$APT_SOURCES_CHANGED" == false ]]
}

@test "RustNet PPA failures warn rather than failing the run" {
  # Both an unsupported series and an add-apt-repository that fails must cost
  # the package, not the whole customization run.
  apt_transaction_record_created_file() { printf 'unexpected recording\n' >&2; return 99; }
  add-apt-repository() { printf 'unexpected add-apt-repository\n' >&2; return 99; }

  VERSION_ID="20.04"
  APT_SOURCES_CHANGED=false

  run ensure_rustnet_ppa

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"WARN: the RustNet PPA has no build for Ubuntu 20.04; skipping rustnet"* ]]
  [[ "$output" != *unexpected* ]]

  VERSION_ID="24.04"
  add-apt-repository() { return 1; }

  run ensure_rustnet_ppa

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"WARN: failed to add RustNet PPA; rustnet will be skipped"* ]]
  [[ "$output" != *unexpected* ]]
  [[ "$APT_SOURCES_CHANGED" == false ]]
}

@test "Cockpit socket helper configures and restarts an already active socket" {
  mkdir -p "$SYSTEMD_RUNTIME_DIR"

  systemctl() {
    case "$1" in
      cat) return 0 ;;
      is-enabled | is-active | daemon-reload | restart) return 0 ;;
      *)
        printf 'unexpected Cockpit socket mutation: %s\n' "$*" >&2
        return 99
        ;;
    esac
  }

  run configure_cockpit_socket

  [[ "$status" -eq 0 ]]
  [[ "$(<"$SYSTEMD_CONFIG_DIR/cockpit.socket.d/listen.conf")" == $'[Socket]\nListenStream=\nListenStream=9443' ]]
  [[ "$output" == *"Cockpit configured to listen on port 9443"* ]]
  [[ "$output" != *"unexpected Cockpit socket mutation"* ]]
}

@test "Cockpit socket helper loads the port drop-in before starting a stopped socket" {
  local command_record="$BATS_TEST_TMPDIR/cockpit-systemctl-record"
  mkdir -p "$SYSTEMD_RUNTIME_DIR"

  systemctl() {
    printf '%s\n' "$*" >>"$command_record"
    case "$1" in
      cat | enable | start | daemon-reload | restart) return 0 ;;
      is-enabled | is-active) return 1 ;;
      *) return 2 ;;
    esac
  }

  run configure_cockpit_socket

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Cockpit socket enabled and active"* ]]
  grep -Fqx 'enable cockpit.socket' "$command_record"
  grep -Fqx 'start cockpit.socket' "$command_record"
  # The reload has to precede the start, or the socket briefly comes up on the
  # stock port 9090 before anything moves it to 9443.
  [[ "$(grep -nFx 'daemon-reload' "$command_record" | cut -d: -f1)" -lt \
    "$(grep -nFx 'start cockpit.socket' "$command_record" | cut -d: -f1)" ]]
  # A socket started with the drop-in already loaded needs no bounce.
  ! grep -Fq 'restart cockpit.socket' "$command_record"
}

@test "Cockpit socket helper leaves an already configured socket untouched" {
  local command_record="$BATS_TEST_TMPDIR/cockpit-converged-record"
  mkdir -p "$SYSTEMD_RUNTIME_DIR" "$SYSTEMD_CONFIG_DIR/cockpit.socket.d"
  printf '[Socket]\nListenStream=\nListenStream=9443\n' \
    >"$SYSTEMD_CONFIG_DIR/cockpit.socket.d/listen.conf"

  systemctl() {
    printf '%s\n' "$*" >>"$command_record"
    case "$1" in
      cat | is-enabled | is-active) return 0 ;;
      *) return 2 ;;
    esac
  }

  run configure_cockpit_socket

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Cockpit already listens on port 9443"* ]]
  ! grep -Fq 'daemon-reload' "$command_record"
  ! grep -Fq 'restart cockpit.socket' "$command_record"
}

@test "Cockpit socket activation is deferred when systemd is not running" {
  local command_record="$BATS_TEST_TMPDIR/cockpit-deferred-record"

  systemctl() {
    printf '%s\n' "$*" >>"$command_record"
    case "$1" in
      cat | enable) return 0 ;;
      is-enabled) return 1 ;;
      *) return 99 ;;
    esac
  }

  run configure_cockpit_socket

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Cockpit socket activation is deferred until boot"* ]]
  [[ "$(<"$SYSTEMD_CONFIG_DIR/cockpit.socket.d/listen.conf")" == $'[Socket]\nListenStream=\nListenStream=9443' ]]
  grep -Fqx 'enable cockpit.socket' "$command_record"
  ! grep -Fq 'start cockpit.socket' "$command_record"
}

@test "Syncthing user service is enabled and started when the user manager is available" {
  local command_record="$BATS_TEST_TMPDIR/syncthing-systemctl-record"
  TARGET_USER="$(id -un)"
  TARGET_UID="$(id -u)"

  command() {
    [[ "$1" == "-v" && "$2" == "systemctl" ]]
  }
  target_user_systemd_available() {
    return 0
  }
  run_as_target_user() {
    printf '%s\n' "$*" >>"$command_record"
  }

  configure_syncthing_service

  grep -Fq 'systemctl --user enable syncthing.service' "$command_record"
  grep -Fq 'systemctl --user start syncthing.service' "$command_record"
}

@test "Syncthing user service defers startup when the user manager is unavailable" {
  local command_record="$BATS_TEST_TMPDIR/syncthing-deferred-record"
  TARGET_USER="$(id -un)"
  TARGET_UID="$(id -u)"
  TARGET_GROUP="$(id -gn)"
  TARGET_HOME="$BATS_TEST_TMPDIR/home"
  SYSTEMD_USER_UNIT_DIR="$BATS_TEST_TMPDIR/usr/lib/systemd/user"
  mkdir -p "$TARGET_HOME" "$SYSTEMD_USER_UNIT_DIR"
  touch "$SYSTEMD_USER_UNIT_DIR/syncthing.service"

  command() {
    [[ "$1" == "-v" && "$2" == "systemctl" ]]
  }
  run_as_target_user() {
    "$@"
  }
  target_user_systemd_available() {
    return 1
  }

  run configure_syncthing_service

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"startup is deferred until login"* ]]
  [[ ! -e "$command_record" ]]
  [[ "$(readlink -- "$TARGET_HOME/.config/systemd/user/default.target.wants/syncthing.service")" == "$SYSTEMD_USER_UNIT_DIR/syncthing.service" ]]

  run configure_syncthing_service

  [[ "$status" -eq 0 ]]
  [[ "$(find "$TARGET_HOME/.config/systemd/user/default.target.wants" -type l | wc -l)" -eq 1 ]]
}

@test "Cryptomator FUSE configuration writes only the required rules and reloads AppArmor" {
  local parser_record="$BATS_TEST_TMPDIR/apparmor-parser-record"
  APPARMOR_PROFILE_DIR="$BATS_TEST_TMPDIR/etc/apparmor.d"
  mkdir -p "$APPARMOR_PROFILE_DIR/local"
  printf '# fusermount3 profile\n' >"$APPARMOR_PROFILE_DIR/fusermount3"
  printf '# preserve existing local rule\n' >"$APPARMOR_PROFILE_DIR/local/fusermount3"

  apparmor_parser() {
    printf '%s\n' "$*" >>"$parser_record"
  }

  configure_cryptomator_fuse_access
  configure_cryptomator_fuse_access

  [[ "$(wc -l <"$APPARMOR_PROFILE_DIR/local/fusermount3")" -eq 2 ]]
  ! grep -Fq '# preserve existing local rule' "$APPARMOR_PROFILE_DIR/local/fusermount3"
  [[ "$(grep -Fxc 'unix (receive, send) type=stream peer=(label=bwrap),' "$APPARMOR_PROFILE_DIR/local/fusermount3")" -eq 1 ]]
  [[ "$(grep -Fxc 'unix (receive, send) type=stream peer=(label=unpriv_bwrap),' "$APPARMOR_PROFILE_DIR/local/fusermount3")" -eq 1 ]]
  [[ "$(grep -Fxc -- "-r $APPARMOR_PROFILE_DIR/fusermount3" "$parser_record")" -eq 2 ]]
}

@test "Cryptomator FUSE configuration creates only the local file when the parent profile is missing" {
  local parser_record="$BATS_TEST_TMPDIR/apparmor-missing-profile-record"
  APPARMOR_PROFILE_DIR="$BATS_TEST_TMPDIR/etc/apparmor.d"
  mkdir -p "$APPARMOR_PROFILE_DIR"

  apparmor_parser() {
    printf 'unexpected parser call: %s\n' "$*" >"$parser_record"
    return 99
  }

  run configure_cryptomator_fuse_access

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"parent profile is unavailable"* ]]
  [[ ! -e "$APPARMOR_PROFILE_DIR/fusermount3" ]]
  grep -Fqx 'unix (receive, send) type=stream peer=(label=bwrap),' "$APPARMOR_PROFILE_DIR/local/fusermount3"
  grep -Fqx 'unix (receive, send) type=stream peer=(label=unpriv_bwrap),' "$APPARMOR_PROFILE_DIR/local/fusermount3"
  [[ ! -e "$parser_record" ]]
}

@test "Libvirt configuration skips existing access and active socket state" {
  TARGET_USER="testuser"
  mkdir -p "$SYSTEMD_RUNTIME_DIR"

  getent() {
    [[ "$1" == "group" && "$2" == "libvirt" ]]
  }
  id() {
    [[ "$1" == "-nG" && "$2" == "$TARGET_USER" ]]
    printf 'testgroup libvirt\n'
  }
  usermod() {
    printf 'unexpected libvirt group mutation\n' >&2
    return 99
  }
  systemctl() {
    case "$1" in
      cat | is-enabled | is-active) return 0 ;;
      *)
        printf 'unexpected Libvirt socket mutation: %s\n' "$*" >&2
        return 99
        ;;
    esac
  }

  run configure_libvirt

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"already a member of the libvirt group"* ]]
  [[ "$output" == *"Libvirt socket already enabled and active"* ]]
  [[ "$output" != *"unexpected"* ]]
}

@test "Libvirt configuration adds only missing target-user membership" {
  local usermod_record="$BATS_TEST_TMPDIR/libvirt-usermod-record"
  TARGET_USER="testuser"
  mkdir -p "$SYSTEMD_RUNTIME_DIR"

  getent() {
    [[ "$1" == "group" && "$2" == "libvirt" ]]
  }
  id() {
    [[ "$1" == "-nG" && "$2" == "$TARGET_USER" ]]
    printf 'testgroup\n'
  }
  usermod() {
    printf '%s\n' "$*" >"$usermod_record"
  }
  systemctl() {
    case "$1" in
      cat | is-enabled | is-active) return 0 ;;
      *) return 99 ;;
    esac
  }

  run configure_libvirt

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"added testuser to the libvirt group"* ]]
  [[ "$(<"$usermod_record")" == "-aG libvirt testuser" ]]
}

@test "a libvirt socket that fails to start leaves no group membership behind" {
  local usermod_record="$BATS_TEST_TMPDIR/libvirt-failed-usermod-record"
  TARGET_USER="testuser"
  mkdir -p "$SYSTEMD_RUNTIME_DIR"

  getent() {
    [[ "$1" == "group" && "$2" == "libvirt" ]]
  }
  id() {
    printf 'testgroup\n'
  }
  usermod() {
    printf '%s\n' "$*" >"$usermod_record"
  }
  systemctl() {
    case "$1" in
      cat | is-enabled) return 0 ;;
      is-active) return 1 ;;
      start) return 1 ;;
      *) return 99 ;;
    esac
  }

  run configure_libvirt

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"failed starting Libvirt socket"* ]]
  # The privilege grant is persistent; it must not outlive a daemon that never
  # came up.
  [[ ! -e "$usermod_record" ]]
}

@test "Libvirt configuration enables only its local Unix socket" {
  local command_record="$BATS_TEST_TMPDIR/libvirt-systemctl-record"
  TARGET_USER="testuser"
  mkdir -p "$SYSTEMD_RUNTIME_DIR"

  getent() {
    [[ "$1" == "group" && "$2" == "libvirt" ]]
  }
  id() {
    printf 'testgroup libvirt\n'
  }
  systemctl() {
    printf '%s\n' "$*" >>"$command_record"
    case "$1" in
      cat | enable | start) return 0 ;;
      is-enabled | is-active) return 1 ;;
      *) return 2 ;;
    esac
  }

  run configure_libvirt

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Libvirt socket enabled and active"* ]]
  grep -Fqx 'enable libvirtd.socket' "$command_record"
  grep -Fqx 'start libvirtd.socket' "$command_record"
  ! grep -Eq 'libvirtd-(tcp|tls)\\.socket' "$command_record"
}

@test "virtualization validation defers services and tolerates missing KVM" {
  KVM_DEVICE="$BATS_TEST_TMPDIR/missing-kvm"
  SYSTEMD_RUNTIME_DIR="$BATS_TEST_TMPDIR/missing-systemd"

  kvm-ok() {
    return 1
  }
  virsh() {
    printf 'unexpected virsh invocation\n' >&2
    return 99
  }

  run validate_virtualization_stack

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"KVM hardware acceleration is unavailable"* ]]
  [[ "$output" == *"libvirt connection validation is deferred until boot"* ]]
  [[ "$output" != *"unexpected virsh invocation"* ]]
}

@test "Desktop virtualization validation checks local service without changing networks" {
  local virsh_record="$BATS_TEST_TMPDIR/virtualization-virsh-record"
  KVM_DEVICE="/dev/null"
  UBUNTU_VARIANT="desktop"
  mkdir -p "$SYSTEMD_RUNTIME_DIR"

  virt-manager() {
    return 0
  }
  virsh() {
    printf '%s\n' "$*" >>"$virsh_record"
    if [[ "$*" == *" net-info default" ]]; then
      printf 'Name: default\nActive: no\n'
    fi
  }

  run validate_virtualization_stack

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"KVM hardware acceleration is available"* ]]
  [[ "$output" == *"local qemu:///system libvirt connection verified"* ]]
  [[ "$output" == *"Virtual Machine Manager installation verified"* ]]
  [[ "$output" == *"default network is defined but inactive"* ]]
  grep -Fqx -- '--connect qemu:///system list --all' "$virsh_record"
  grep -Fqx -- '--connect qemu:///system net-info default' "$virsh_record"
  ! grep -Eq 'net-(start|autostart)' "$virsh_record"
}

@test "virtualization validation fails on an unusable local libvirt service" {
  KVM_DEVICE="/dev/null"
  UBUNTU_VARIANT="server"
  mkdir -p "$SYSTEMD_RUNTIME_DIR"

  virsh() {
    return 1
  }

  run validate_virtualization_stack

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"cannot connect to the local qemu:///system libvirt service"* ]]
}

@test "Snap package helper skips an installed package" {
  snap() {
    if [[ "$1" == "list" ]]; then
      return 0
    fi
    printf 'unexpected snap mutation: %s\n' "$*" >&2
    return 99
  }

  run install_snap_package discord "Discord"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"already installed, skipping"* ]]
  [[ "$output" != *"unexpected snap mutation"* ]]
}

@test "a kernel upgrade during a deferred run is reported, not left silent" {
  REBOOT_REQUIRED_FILE="$BATS_TEST_TMPDIR/reboot-required"
  REBOOT_AT_END="false"
  printf 'placeholder\n' >"$REBOOT_REQUIRED_FILE"
  printf 'linux-image-generic\n' >"${REBOOT_REQUIRED_FILE}.pkgs"

  run report_pending_reboot

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"WARN: a reboot is required to finish installing: linux-image-generic"* ]]
  [[ "$output" == *"WARN: reboot when convenient: sudo systemctl reboot"* ]]
}

@test "a run with no pending reboot says so" {
  REBOOT_REQUIRED_FILE="$BATS_TEST_TMPDIR/absent-reboot-required"
  REBOOT_AT_END="false"

  run report_pending_reboot

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"no reboot is pending"* ]]
  [[ "$output" != *"WARN:"* ]]
}

@test "snap mutations are bounded by a timeout" {
  local recorded="$BATS_TEST_TMPDIR/timeout-arguments"

  timeout() {
    printf '%s\n' "$*" >"$recorded"
  }

  run_snap install example

  [[ "$(<"$recorded")" == "--foreground --kill-after=30s 15m snap install example" ]]
}

@test "Snap package helper installs a missing package once" {
  snap() {
    case "$1" in
      list) return 1 ;;
      install)
        printf 'snap install arguments: %s\n' "$*"
        return 0
        ;;
      *) return 2 ;;
    esac
  }
  # run_snap goes through the real timeout binary, which cannot see a stubbed
  # snap function. Assert the wrapper's shape, then dispatch to the stub.
  timeout() {
    [[ "$1" == "--foreground" ]] || return 90
    shift 3
    "$@"
  }

  run install_snap_package telegram-desktop "Telegram Desktop"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"snap install arguments: install telegram-desktop"* ]]
  [[ "$output" == *"Telegram Desktop snap installed"* ]]
}

@test "Snap package helper reports installation failure" {
  snap() {
    return 1
  }
  timeout() {
    [[ "$1" == "--foreground" ]] || return 90
    shift 3
    "$@"
  }

  run install_snap_package postman "Postman"

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"failed installing Postman snap (postman)"* ]]
  [[ "$output" != *"Postman snap installed"* ]]
}

@test "a Snap installation that times out is reported as a failure" {
  snap() {
    printf 'unexpected direct snap invocation\n' >&2
    return 99
  }
  # 124 is what timeout returns when it kills the command.
  timeout() {
    return 124
  }

  run install_snap_package postman "Postman"

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"or the operation timed out"* ]]
  [[ "$output" != *"unexpected direct snap invocation"* ]]
}

@test "Flameshot writes one exact target-owned configuration and skips an identical rerun" {
  local config_file
  local first_inode

  use_target_user
  config_file="$TARGET_HOME/.config/flameshot/flameshot.ini"
  mkdir -p "$TARGET_HOME"

  run configure_flameshot
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Flameshot configured"* ]]
  [[ "$(stat -c '%U:%G:%a' "$config_file")" == "$TARGET_USER:$TARGET_GROUP:644" ]]
  grep -Fxq "savePath=${TARGET_HOME}/Pictures/flameshot" "$config_file"
  [[ "$(grep -Fc '[General]' "$config_file")" -eq 1 ]]
  first_inode="$(stat -c '%i' "$config_file")"

  run configure_flameshot
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Flameshot already configured, skipping"* ]]
  [[ "$(stat -c '%i' "$config_file")" == "$first_inode" ]]
  [[ ! -e "${config_file}.packertron.bak" ]]
}

@test "changed target configuration is backed up once and replaced atomically" {
  local destination_file="$BATS_TEST_TMPDIR/home/.config/test/config"
  local source_file="$BATS_TEST_TMPDIR/expected-config"

  use_target_user
  mkdir -p "$(dirname "$destination_file")"
  printf 'old configuration\n' >"$destination_file"
  printf 'expected configuration\n' >"$source_file"
  chmod 0600 "$destination_file"

  run install_target_config_file "$source_file" "$destination_file" "test application"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"preserved previous test application configuration"* ]]
  [[ "$(<"$destination_file")" == "expected configuration" ]]
  [[ "$(<"${destination_file}.packertron.bak")" == "old configuration" ]]
  [[ "$(stat -c '%U:%G:%a' "$destination_file")" == "$TARGET_USER:$TARGET_GROUP:644" ]]

  printf 'another local change\n' >"$destination_file"
  run install_target_config_file "$source_file" "$destination_file" "test application"
  [[ "$status" -eq 0 ]]
  [[ "$(<"${destination_file}.packertron.bak")" == "old configuration" ]]
}

@test "failed atomic activation preserves the existing target configuration" {
  local destination_file="$BATS_TEST_TMPDIR/home/.config/test/config"
  local source_file="$BATS_TEST_TMPDIR/expected-config"

  use_target_user
  mkdir -p "$(dirname "$destination_file")"
  printf 'existing configuration\n' >"$destination_file"
  printf 'expected configuration\n' >"$source_file"

  mv() {
    return 42
  }

  run install_target_config_file "$source_file" "$destination_file" "test application"

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"failed activating test application configuration"* ]]
  [[ "$(<"$destination_file")" == "existing configuration" ]]
}

@test "Terminator exact configuration is idempotent" {
  local config_file
  local first_inode

  use_target_user
  config_file="$TARGET_HOME/.config/terminator/config"
  mkdir -p "$TARGET_HOME"

  configure_terminator
  first_inode="$(stat -c '%i' "$config_file")"

  run configure_terminator

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Terminator already configured, skipping"* ]]
  [[ "$(stat -c '%i' "$config_file")" == "$first_inode" ]]
  grep -Fxq '    font = JetBrainsMono Nerd Font Mono 16' "$config_file"
  [[ ! -e "${config_file}.packertron.bak" ]]
}

@test "Ubuntu 26 Terminator default is written through the target-user helper only when changed" {
  local config_file
  local first_inode

  use_target_user
  VERSION_ID="26.04"
  TERMINATOR_DESKTOP_FILE="$BATS_TEST_TMPDIR/terminator.desktop"
  config_file="$TARGET_HOME/.config/ubuntu-xdg-terminals.list"
  mkdir -p "$TARGET_HOME/.config"
  printf '[Desktop Entry]\n' >"$TERMINATOR_DESKTOP_FILE"
  printf '%s\n' org.gnome.Console.desktop terminator.desktop >"$config_file"

  command() {
    if [[ "$1" == "-v" && "$2" == "terminator" ]]; then
      printf '/usr/bin/terminator\n'
      return
    fi
    builtin command "$@"
  }
  run_as_target_user() {
    local target_group="$TARGET_GROUP"
    local target_home="$TARGET_HOME"
    local target_uid="$TARGET_UID"
    local target_user="$TARGET_USER"

    HOME="$target_home" \
      USER="$target_user" \
      LOGNAME="$target_user" \
      TARGET_HOME="$target_home" \
      TARGET_UID="$target_uid" \
      TARGET_GROUP="$target_group" \
      "$@"
  }

  run configure_terminator_as_default "$TARGET_USER"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Terminator configured as default terminal"* ]]
  [[ "$(sed -n '1p' "$config_file")" == "terminator.desktop" ]]
  [[ "$(grep -Fc terminator.desktop "$config_file")" -eq 1 ]]
  grep -Fxq org.gnome.Console.desktop "$config_file"
  first_inode="$(stat -c '%i' "$config_file")"

  run configure_terminator_as_default "$TARGET_USER"
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"already configured as default terminal"* ]]
  [[ "$(stat -c '%i' "$config_file")" == "$first_inode" ]]
}

@test "Starship installer output stays quiet on success" {
  export STARSHIP_TEST_MARKER="$BATS_TEST_TMPDIR/starship-installed"

  command() {
    if [[ "$1" == "-v" && "$2" == "starship" && ! -f "$STARSHIP_TEST_MARKER" ]]; then
      return 1
    fi
    builtin command "$@"
  }
  curl() {
    local output_file=""

    while (($# > 0)); do
      if [[ "$1" == "--output" ]]; then
        output_file="$2"
        shift 2
      else
        shift
      fi
    done

    printf '#!/usr/bin/env sh\nprintf "verbose installer instructions\\n"\ntouch "$STARSHIP_TEST_MARKER"\n' >"$output_file"
  }
  starship() {
    printf 'starship test-version\n'
  }

  run install_starship

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Starship installed"* ]]
  [[ "$output" != *"verbose installer instructions"* ]]
}

@test "existing Starship skips the installer download" {
  starship() {
    printf 'starship test-version\n'
  }
  curl() {
    printf 'unexpected Starship download\n' >&2
    return 99
  }

  run install_starship

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"starship test-version already installed, skipping"* ]]
  [[ "$output" != *"unexpected Starship download"* ]]
}

@test "Claude Code native installer runs as the target user and verifies the binary" {
  use_target_user "$BATS_TEST_TMPDIR/home/$(id -un)"
  mkdir -p "$TARGET_HOME/.local/bin"
  chmod 0700 "$TARGET_HOME/.local"
  chmod 0711 "$TARGET_HOME/.local/bin"

  fetch_file() {
    [[ "$1" == "https://claude.ai/install.sh" ]]
    cat >"$2" <<'INSTALLER'
#!/usr/bin/env bash
set -euo pipefail
mkdir -p "$HOME/.local/bin"
cat >"$HOME/.local/bin/claude" <<'CLAUDE'
#!/usr/bin/env bash
printf 'test-version (Claude Code)\n'
CLAUDE
chmod +x "$HOME/.local/bin/claude"
INSTALLER
  }
  run_as_target_user() {
    local argument installer_file=""
    for argument in "$@"; do
      if [[ "$argument" == */install.sh ]]; then
        installer_file="$argument"
      fi
    done
    if [[ -n "$installer_file" ]]; then
      [[ "$*" == "timeout --foreground --kill-after=10s 10m bash $installer_file" ]]
      [[ "$(stat -c '%a' "$(dirname -- "$installer_file")")" == "755" ]]
      [[ "$(stat -c '%a' "$installer_file")" == "644" ]]
    fi
    HOME="$TARGET_HOME" USER="$TARGET_USER" LOGNAME="$TARGET_USER" "$@"
  }

  run install_claude_code

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Claude Code test-version (Claude Code) installed for ${TARGET_USER}"* ]]
  [[ -x "$TARGET_HOME/.local/bin/claude" ]]
  [[ "$(stat -c '%a' "$TARGET_HOME/.local")" == "700" ]]
  [[ "$(stat -c '%a' "$TARGET_HOME/.local/bin")" == "711" ]]
  [[ -d "$TARGET_HOME/.claude/downloads" ]]
  [[ "$(stat -c '%U:%G' "$TARGET_HOME/.claude/downloads")" == "$(id -un):$(id -gn)" ]]
}

@test "existing Claude Code installation skips the native installer" {
  TARGET_USER="testuser"
  TARGET_HOME="$BATS_TEST_TMPDIR/home/testuser"
  TARGET_UID="1000"
  TARGET_GROUP="testgroup"
  mkdir -p "$TARGET_HOME/.local/bin"
  cat >"$TARGET_HOME/.local/bin/claude" <<'CLAUDE'
#!/usr/bin/env bash
printf 'existing-version (Claude Code)\n'
CLAUDE
  chmod +x "$TARGET_HOME/.local/bin/claude"

  fetch_file() {
    printf 'unexpected Claude Code installer download\n' >&2
    return 99
  }
  run_as_target_user() {
    HOME="$TARGET_HOME" USER="$TARGET_USER" LOGNAME="$TARGET_USER" "$@"
  }

  run install_claude_code

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"existing-version (Claude Code) already installed, skipping"* ]]
  [[ "$output" != *"unexpected Claude Code installer download"* ]]
}

@test "labctl installer runs as the target user and verifies the binary" {
  use_target_user "$BATS_TEST_TMPDIR/home/$(id -un)"
  mkdir -p "$TARGET_HOME"

  fetch_file() {
    [[ "$1" == "https://labs.iximiuz.com/cli/install.sh" ]]
    cat >"$2" <<'INSTALLER'
#!/usr/bin/env bash
set -euo pipefail
[[ "$PWD" == "$HOME" ]]
mkdir -p "$HOME/.iximiuz/labctl/bin"
cat >"$HOME/.iximiuz/labctl/bin/labctl" <<'LABCTL'
#!/usr/bin/env bash
printf 'labctl test-version\n'
LABCTL
chmod +x "$HOME/.iximiuz/labctl/bin/labctl"
INSTALLER
  }
  run_as_target_user() {
    HOME="$TARGET_HOME" USER="$TARGET_USER" LOGNAME="$TARGET_USER" "$@"
  }

  run install_labctl

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"labctl test-version installed for ${TARGET_USER}"* ]]
  [[ -x "$TARGET_HOME/.iximiuz/labctl/bin/labctl" ]]
}

@test "existing labctl installation skips the installer" {
  TARGET_USER="testuser"
  TARGET_HOME="$BATS_TEST_TMPDIR/home/testuser"
  TARGET_UID="1000"
  TARGET_GROUP="testgroup"
  mkdir -p "$TARGET_HOME/.iximiuz/labctl/bin"
  cat >"$TARGET_HOME/.iximiuz/labctl/bin/labctl" <<'LABCTL'
#!/usr/bin/env bash
printf 'labctl existing-version\n'
LABCTL
  chmod +x "$TARGET_HOME/.iximiuz/labctl/bin/labctl"

  fetch_file() {
    printf 'unexpected labctl installer download\n' >&2
    return 99
  }
  run_as_target_user() {
    HOME="$TARGET_HOME" USER="$TARGET_USER" LOGNAME="$TARGET_USER" "$@"
  }

  run install_labctl

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"labctl existing-version already installed, skipping"* ]]
  [[ "$output" != *"unexpected labctl installer download"* ]]
}

@test "Zed official installer runs as the target user and skips a healthy rerun" {
  local desktop_file
  local installer_file=""

  ARCH="amd64"
  use_target_user "$BATS_TEST_TMPDIR/home/$(id -un)"
  desktop_file="$TARGET_HOME/.local/share/applications/dev.zed.Zed.desktop"
  mkdir -p "$TARGET_HOME/.local"
  chmod 0700 "$TARGET_HOME/.local"

  fetch_file() {
    [[ "$1" == "$ZED_INSTALL_URL" ]]
    installer_file="$2"
    cat >"$2" <<'ZED_INSTALLER'
#!/bin/sh
set -eu
mkdir -p "$HOME/.local/bin" "$HOME/.local/share/applications" "$HOME/.local/zed.app/bin"
cat >"$HOME/.local/zed.app/bin/zed" <<'ZED_BIN'
#!/bin/sh
printf 'Zed test-version\n'
ZED_BIN
chmod 0755 "$HOME/.local/zed.app/bin/zed"
ln -sf "$HOME/.local/zed.app/bin/zed" "$HOME/.local/bin/zed"
printf '[Desktop Entry]\nExec=%s/.local/zed.app/bin/zed\n' "$HOME" \
  >"$HOME/.local/share/applications/dev.zed.Zed.desktop"
ZED_INSTALLER
  }
  run_as_target_user() {
    if [[ "$*" == *"install.sh"* ]]; then
      [[ "$(stat -c '%a' "$(dirname -- "$installer_file")")" == "755" ]] || return 98
      [[ "$(stat -c '%a' "$installer_file")" == "644" ]] || return 99
    fi
    HOME="$TARGET_HOME" USER="$TARGET_USER" LOGNAME="$TARGET_USER" "$@"
  }

  run install_zed

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Zed test-version installed for ${TARGET_USER}"* ]]
  [[ -x "$TARGET_HOME/.local/bin/zed" ]]
  [[ -x "$TARGET_HOME/.local/zed.app/bin/zed" ]]
  [[ -f "$desktop_file" ]]
  [[ "$(stat -c '%a' "$TARGET_HOME/.local")" == "700" ]]

  fetch_file() {
    printf 'unexpected Zed installer download\n' >&2
    return 99
  }

  run install_zed

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Zed test-version already installed for ${TARGET_USER}, skipping"* ]]
  [[ "$output" != *"unexpected Zed installer download"* ]]
}

@test "installed tldr skips pipx mutation" {
  run_as_target_user() {
    if [[ "$*" == "pipx list --short" ]]; then
      printf 'tldr 3.4.0\n'
      return
    fi
    printf 'unexpected pipx mutation: %s\n' "$*" >&2
    return 99
  }

  run install_tldr_pipx

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"tldr already installed via pipx, skipping"* ]]
  [[ "$output" != *"unexpected pipx mutation"* ]]
}

@test "complete fzf installation skips checkout and installer mutations" {
  local test_home="$BATS_TEST_TMPDIR/home"

  mkdir -p "$test_home/.fzf/.git" "$test_home/.fzf/bin"
  touch "$test_home/.fzf.bash" "$test_home/.fzf/bin/fzf"
  chmod +x "$test_home/.fzf/bin/fzf"

  user_home() {
    printf '%s\n' "$test_home"
  }
  sudo() {
    printf 'unexpected fzf mutation: %s\n' "$*" >&2
    return 99
  }

  run install_fzf_for_user testuser

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"fzf already installed for testuser, skipping"* ]]
  [[ "$output" != *"unexpected fzf mutation"* ]]
}

@test "fzf clone has total and low-speed timeouts" {
  local test_home="$BATS_TEST_TMPDIR/home"
  local timeout_record="$BATS_TEST_TMPDIR/timeout-record"

  mkdir -p "$test_home"
  user_home() {
    printf '%s\n' "$test_home"
  }
  timeout() {
    printf '%s\n' "$@" >"$timeout_record"
    return 124
  }

  run install_fzf_for_user testuser

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"fzf clone failed or timed out for testuser"* ]]
  grep -Fxq -- '--foreground' "$timeout_record"
  grep -Fxq '180' "$timeout_record"
  grep -Fxq 'http.lowSpeedLimit=1024' "$timeout_record"
  grep -Fxq 'http.lowSpeedTime=30' "$timeout_record"
}

@test "Desktop target receives full updateos while root receives system-only updateos" {
  local root_home="$BATS_TEST_TMPDIR/root"
  local target_home="$BATS_TEST_TMPDIR/desktop-user"

  TARGET_USER="desktop-user"
  UBUNTU_VARIANT="desktop"
  mkdir -p "$root_home" "$target_home"

  user_home() {
    if [[ "$1" == "$TARGET_USER" ]]; then
      printf '%s\n' "$target_home"
    else
      printf '%s\n' "$root_home"
    fi
  }
  ensure_bat_symlink_for_user() { return 0; }
  sudo() {
    [[ "$1" == "-u" ]]
    shift 2
    [[ "$1" == "-H" ]]
    shift
    "$@"
  }

  configure_bash_for_user "$TARGET_USER"
  configure_bash_for_user root

  grep -Fq 'apt -y autoremove"; sudo snap refresh; sudo flatpak update --system -y; flatpak update --user -y; brew upgrade -y' "$target_home/.bash_aliases"
  grep -Fxq "alias vdi='cv4pve-vdi'" "$target_home/.bash_aliases"
  grep -Fq 'export PATH="$PATH:$HOME/.iximiuz/labctl/bin"' "$target_home/.bashrc"
  grep -Fq 'source <(labctl completion bash)' "$target_home/.bashrc"
  if grep -Fq 'snap refresh' "$root_home/.bash_aliases" ||
    grep -Fq 'flatpak update' "$root_home/.bash_aliases" ||
    grep -Fq 'brew upgrade' "$root_home/.bash_aliases"; then
    return 1
  fi
}

@test "Server target receives system-only updateos" {
  local target_home="$BATS_TEST_TMPDIR/server-user"

  TARGET_USER="server-user"
  UBUNTU_VARIANT="server"
  mkdir -p "$target_home"

  user_home() { printf '%s\n' "$target_home"; }
  ensure_bat_symlink_for_user() { return 0; }
  sudo() {
    [[ "$1" == "-u" ]]
    shift 2
    [[ "$1" == "-H" ]]
    shift
    "$@"
  }

  configure_bash_for_user "$TARGET_USER"

  grep -Fq 'apt update && apt -y upgrade && apt -y autoremove"' "$target_home/.bash_aliases"
  if grep -Fq 'snap refresh' "$target_home/.bash_aliases" ||
    grep -Fq 'flatpak update' "$target_home/.bash_aliases" ||
    grep -Fq 'brew upgrade' "$target_home/.bash_aliases"; then
    return 1
  fi
}

@test "Nerd Font detection does not reinstall a matched font" {
  use_target_user

  user_home() {
    printf '%s\n' "$BATS_TEST_TMPDIR/home"
  }
  run_as_target_user() {
    if [[ "$*" == *"fc-match"* ]]; then
      printf 'JetBrainsMono Nerd Font,JetBrainsMono NFM\n'
      return
    fi
    printf 'unexpected font mutation: %s\n' "$*" >&2
    return 99
  }

  run install_jetbrainsmono_nerd_font_for_user "$TARGET_USER"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Nerd Font already installed for ${TARGET_USER}, skipping"* ]]
  [[ "$output" != *"unexpected font mutation"* ]]
}

@test "failed Nerd Font metadata download preserves the existing font directory" {
  use_target_user
  mkdir -p "$TARGET_HOME/.local/share/fonts"
  printf 'existing font\n' >"$TARGET_HOME/.local/share/fonts/existing.ttf"

  user_home() {
    printf '%s\n' "$TARGET_HOME"
  }
  run_as_target_user() {
    if [[ "$*" == *"fc-match"* ]]; then
      printf 'DejaVu Sans\n'
      return
    fi
    printf 'unexpected font installer\n' >&2
    return 99
  }
  fetch_file() {
    return 28
  }

  run install_jetbrainsmono_nerd_font_for_user "$TARGET_USER"

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"failed downloading JetBrainsMono Nerd Font release metadata"* ]]
  [[ "$output" != *"unexpected font installer"* ]]
  [[ "$(<"$TARGET_HOME/.local/share/fonts/existing.ttf")" == "existing font" ]]
}

@test "failed Obsidian metadata download preserves the installed snap" {
  local snap_record="$BATS_TEST_TMPDIR/snap-record"

  VERSION_ID="26.04"

  dpkg() {
    if [[ "$1" == "--print-architecture" ]]; then
      printf 'amd64\n'
      return
    fi
    return 2
  }
  snap() {
    if [[ "$1" == "list" && "$2" == "obsidian" ]]; then
      return 0
    fi
    printf '%s\n' "$*" >>"$snap_record"
  }
  fetch_file() {
    return 28
  }

  run install_obsidian

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"failed downloading Obsidian release metadata"* ]]
  [[ ! -e "$snap_record" ]]
}

@test "Obsidian selects the newest stable release containing an AMD64 Debian package" {
  local install_record="$BATS_TEST_TMPDIR/install-record"

  ARCH="amd64"
  dpkg() {
    if [[ "$1" == "--print-architecture" ]]; then
      printf 'amd64\n'
      return
    fi
    if [[ "$1" == "--compare-versions" ]]; then
      command dpkg "$@"
      return
    fi
    return 2
  }
  dpkg-query() {
    [[ -e "$install_record" ]] && printf '1.13.7\n'
  }
  dpkg-deb() {
    case "$1" in
      --info) return 0 ;;
      -f)
        case "$3" in
          Package) printf 'obsidian\n' ;;
          Architecture) printf 'amd64\n' ;;
          Version) printf '1.13.7\n' ;;
        esac
        ;;
    esac
  }
  snap() {
    return 1
  }
  fetch_file() {
    if [[ "$1" == *"/releases?per_page="* ]]; then
      # v1.13.8 shipped nothing but an Android .apk, so the newest release is
      # not the newest one with a Debian package.
      obsidian_releases_json v1.13.8,apk v1.13.7 >"$2"
      return
    fi
    [[ "$1" == *"v1.13.7/obsidian_1.13.7_amd64.deb" ]] || return 98
    printf 'test Debian package\n' >"$2"
  }
  verify_github_asset_digest() {
    [[ "$2" == "sha256:test" ]]
  }
  run_apt_get() {
    printf '%s\n' "$*" >"$install_record"
  }

  run install_obsidian

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"downloading Obsidian v1.13.7 for amd64"* ]]
  [[ "$output" != *"downloading Obsidian v1.13.8"* ]]
  # The log says which release was skipped and why, so a stale-looking install
  # is explained without going to the API by hand.
  [[ "$output" == *"Obsidian v1.13.8 has no Debian package; using v1.13.7"* ]]
  [[ "$(<"$install_record")" == *"obsidian_1.13.7_amd64.deb"* ]]
}

@test "Obsidian pages past a full page of mobile-only releases to reach the package" {
  local command_record="$BATS_TEST_TMPDIR/obsidian-paging-record"
  local install_record="$BATS_TEST_TMPDIR/obsidian-paging-install"

  dpkg() {
    case "$1" in
      --print-architecture) printf 'amd64\n' ;;
      --compare-versions) command dpkg "$@" ;;
      *) return 2 ;;
    esac
  }
  dpkg-query() { [[ -e "$install_record" ]] && printf '1.9.14\n'; }
  dpkg-deb() {
    case "$1" in
      --info) return 0 ;;
      -f)
        case "$3" in
          Package) printf 'obsidian\n' ;;
          Architecture) printf 'amd64\n' ;;
          Version) printf '1.9.14\n' ;;
        esac
        ;;
    esac
  }
  snap() { return 1; }
  # A whole page carrying no Debian package is the failure this paging exists
  # for: reading one short page is what broke the Termix install twice, and
  # Obsidian publishes mobile-only point releases into the same repository.
  fetch_file() {
    printf '%s\n' "$1" >>"$command_record"
    case "$1" in
      *"/releases?per_page="*"page=1")
        jq -n '[range(100) | {
          tag_name: "v1.10.\(.)", draft: false, prerelease: false,
          assets: [{name: "Obsidian-1.10.\(.).apk", browser_download_url: "https://example.invalid/apk"}]
        }]' >"$2"
        ;;
      *"/releases?per_page="*"page=2") obsidian_releases_json v1.9.14 >"$2" ;;
      *"/releases?per_page="*) printf '[]\n' >"$2" ;;
      *) printf 'test Debian package\n' >"$2" ;;
    esac
  }
  verify_github_asset_digest() { return 0; }
  run_apt_get() { printf '%s\n' "$*" >"$install_record"; }

  run install_obsidian

  [[ "$status" -eq 0 ]]
  grep -Fq 'page=2' "$command_record"
  grep -Fq 'v1.9.14/obsidian_1.9.14_amd64.deb' "$command_record"
  # The apk-only releases must not be mistaken for a usable newer release.
  [[ "$output" != *"downloading Obsidian v1.10."* ]]
}

@test "Obsidian reports how deep it searched when no release carries a package" {
  local command_record="$BATS_TEST_TMPDIR/obsidian-depth-record"

  dpkg() {
    [[ "$1" == "--print-architecture" ]] && printf 'amd64\n' && return
    return 2
  }
  dpkg-query() { return 1; }
  snap() { return 1; }
  fetch_file() {
    printf '%s\n' "$1" >>"$command_record"
    obsidian_releases_json v1.13.8,apk v1.13.6,draft v1.13.4,prerelease >"$2"
  }

  run install_obsidian

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"no stable Obsidian Debian package for amd64"* ]]
  # The message says how deep the search went, so the next failure of this
  # kind is diagnosable from the log alone.
  [[ "$output" == *"in the newest 3 releases"* ]]
  # A short page is the last one, so there is no reason to ask for another.
  [[ "$(grep -c 'releases?per_page=' "$command_record")" -eq 1 ]]
}

@test "Obsidian accepts the hyphenated package name upstream used until 1.6.x" {
  local install_record="$BATS_TEST_TMPDIR/obsidian-legacy-install"

  dpkg() {
    case "$1" in
      --print-architecture) printf 'amd64\n' ;;
      --compare-versions) command dpkg "$@" ;;
      *) return 2 ;;
    esac
  }
  dpkg-query() { [[ -e "$install_record" ]] && printf '1.6.5\n'; }
  dpkg-deb() {
    case "$1" in
      --info) return 0 ;;
      -f)
        case "$3" in
          Package) printf 'obsidian\n' ;;
          Architecture) printf 'amd64\n' ;;
          Version) printf '1.6.5\n' ;;
        esac
        ;;
    esac
  }
  snap() { return 1; }
  # Matching "_amd64.deb" rather than "amd64.deb" would make this release look
  # like one with no package at all, and paging would then walk past a good
  # release to install something older.
  fetch_file() {
    if [[ "$1" == *"/releases?per_page="* ]]; then
      obsidian_releases_json v1.6.5,legacy >"$2"
      return
    fi
    [[ "$1" == *"v1.6.5/obsidian-1.6.5-amd64.deb" ]] || return 98
    printf 'test Debian package\n' >"$2"
  }
  verify_github_asset_digest() { return 0; }
  run_apt_get() { printf '%s\n' "$*" >"$install_record"; }

  run install_obsidian

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"downloading Obsidian v1.6.5 for amd64"* ]]
  [[ "$(<"$install_record")" == *"obsidian-1.6.5-amd64.deb"* ]]
}

@test "correct bat symlink is left unchanged" {
  local test_home="$BATS_TEST_TMPDIR/home"

  mkdir -p "$test_home/.local/bin"
  ln -s /usr/bin/batcat "$test_home/.local/bin/bat"
  sudo() {
    printf 'unexpected bat symlink mutation: %s\n' "$*" >&2
    return 99
  }

  run ensure_bat_symlink_for_user testuser "$test_home"

  [[ "$status" -eq 0 ]]
  [[ -z "$output" ]]
  [[ "$(readlink -- "$test_home/.local/bin/bat")" == "/usr/bin/batcat" ]]
}

@test "matching Git configuration is not rewritten" {
  local expected_config="$BATS_TEST_TMPDIR/expected.gitconfig"

  use_target_user

  HOME="$TARGET_HOME" git config --global user.name syselement
  HOME="$TARGET_HOME" git config --global user.email 81392234+syselement@users.noreply.github.com
  HOME="$TARGET_HOME" git config --global pull.rebase true
  HOME="$TARGET_HOME" git config --global rebase.autoStash true
  cp "$TARGET_HOME/.gitconfig" "$expected_config"

  run_as_target_user() {
    HOME="$TARGET_HOME" "$@"
  }

  run configure_git_for_user "$TARGET_USER"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Git already configured for ${TARGET_USER}, skipping"* ]]
  cmp -s "$expected_config" "$TARGET_HOME/.gitconfig"
}

@test "existing Homebrew skips installer prerequisites and verifies ownership" {
  use_target_user
  HOMEBREW_PREFIX="$BATS_TEST_TMPDIR/homebrew"

  mkdir -p "$TARGET_HOME" "$HOMEBREW_PREFIX/bin"
  cat >"$HOMEBREW_PREFIX/bin/brew" <<'FAKE_BREW'
#!/usr/bin/env bash
case "$1" in
  --prefix) printf '%s\n' "$FAKE_BREW_PREFIX" ;;
  --version) printf 'Homebrew test-version\n' ;;
  *) exit 2 ;;
esac
FAKE_BREW
  chmod +x "$HOMEBREW_PREFIX/bin/brew"

  apt-get() {
    printf 'unexpected prerequisite installation\n' >&2
    return 99
  }
  fetch_file() {
    printf 'unexpected installer download\n' >&2
    return 99
  }
  run_as_target_user() {
    HOME="$TARGET_HOME" FAKE_BREW_PREFIX="$HOMEBREW_PREFIX" "$@"
  }
  homebrew_cpu_is_supported() {
    return 0
  }

  run install_homebrew_for_user

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"skipping installer prerequisites"* ]]
  [[ "$output" == *"Homebrew test-version installed and verified"* ]]
  grep -Fqx "eval \"\$(${HOMEBREW_PREFIX}/bin/brew shellenv)\"" "$TARGET_HOME/.bashrc"
  [[ "$output" != *"unexpected prerequisite installation"* ]]
  [[ "$output" != *"unexpected installer download"* ]]
}

@test "Homebrew installer is staged and verbose success output stays quiet" {
  local brew_template="$BATS_TEST_TMPDIR/brew-template"
  local download_record="$BATS_TEST_TMPDIR/download-record"
  local execution_record="$BATS_TEST_TMPDIR/execution-record"

  use_target_user
  HOMEBREW_PREFIX="$BATS_TEST_TMPDIR/homebrew"

  mkdir -p "$TARGET_HOME"
  cat >"$brew_template" <<'FAKE_BREW'
#!/usr/bin/env bash
case "$1" in
  --prefix) printf '%s\n' "$FAKE_BREW_PREFIX" ;;
  --version) printf 'Homebrew staged-test\n' ;;
  *) exit 2 ;;
esac
FAKE_BREW
  chmod +x "$brew_template"

  dpkg-query() {
    printf 'install ok installed\n'
  }
  apt-get() {
    printf 'unexpected prerequisite installation\n' >&2
    return 99
  }
  fetch_file() {
    printf '%s\n' "$2" >"$download_record"
    cat >"$2" <<'FAKE_INSTALLER'
#!/usr/bin/env bash
set -euo pipefail
mkdir -p "$FAKE_BREW_PREFIX/bin"
cp "$FAKE_BREW_TEMPLATE" "$FAKE_BREW_PREFIX/bin/brew"
chmod +x "$FAKE_BREW_PREFIX/bin/brew"
printf 'verbose Homebrew installer output\n'
FAKE_INSTALLER
  }
  run_as_target_user() {
    printf '%s\n' "$*" >>"$execution_record"
    HOME="$TARGET_HOME" \
      FAKE_BREW_PREFIX="$HOMEBREW_PREFIX" \
      FAKE_BREW_TEMPLATE="$brew_template" \
      "$@"
  }
  homebrew_cpu_is_supported() {
    return 0
  }

  run install_homebrew_for_user

  [[ "$status" -eq 0 ]]
  [[ "$(<"$download_record")" == */install.sh ]]
  grep -Eq 'env NONINTERACTIVE=1 /bin/bash .*/install\.sh' "$execution_record"
  [[ "$output" == *"Homebrew staged-test installed and verified"* ]]
  [[ "$output" != *"verbose Homebrew installer output"* ]]
  [[ "$output" != *"unexpected prerequisite installation"* ]]
}

@test "Homebrew skips unsupported CPUs before changing the system" {
  use_target_user
  HOMEBREW_PREFIX="$BATS_TEST_TMPDIR/homebrew"

  homebrew_cpu_is_supported() {
    return 1
  }
  install_package_array() {
    printf 'unexpected prerequisite installation\n' >&2
    return 99
  }
  fetch_file() {
    printf 'unexpected installer download\n' >&2
    return 99
  }

  run install_homebrew_for_user

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"skipping Homebrew"* ]]
  [[ "$output" != *"unexpected prerequisite installation"* ]]
  [[ "$output" != *"unexpected installer download"* ]]
  [[ ! -e "$HOMEBREW_PREFIX" ]]
}

@test "incomplete Homebrew installation reruns the staged installer" {
  local brew_template="$BATS_TEST_TMPDIR/repaired-brew"

  use_target_user
  HOMEBREW_PREFIX="$BATS_TEST_TMPDIR/homebrew"

  mkdir -p "$TARGET_HOME" "$HOMEBREW_PREFIX/bin"
  printf '#!/usr/bin/env bash\nexit 1\n' >"$HOMEBREW_PREFIX/bin/brew"
  chmod +x "$HOMEBREW_PREFIX/bin/brew"
  cat >"$brew_template" <<'FAKE_BREW'
#!/usr/bin/env bash
case "$1" in
  --prefix) printf '%s\n' "$FAKE_BREW_PREFIX" ;;
  --version) printf 'Homebrew repaired-test\n' ;;
  *) exit 2 ;;
esac
FAKE_BREW
  chmod +x "$brew_template"

  dpkg-query() {
    printf 'install ok installed\n'
  }
  fetch_file() {
    cat >"$2" <<'FAKE_INSTALLER'
#!/usr/bin/env bash
set -euo pipefail
cp "$FAKE_BREW_TEMPLATE" "$FAKE_BREW_PREFIX/bin/brew"
chmod +x "$FAKE_BREW_PREFIX/bin/brew"
FAKE_INSTALLER
  }
  run_as_target_user() {
    HOME="$TARGET_HOME" \
      FAKE_BREW_PREFIX="$HOMEBREW_PREFIX" \
      FAKE_BREW_TEMPLATE="$brew_template" \
      "$@"
  }
  homebrew_cpu_is_supported() {
    return 0
  }

  run install_homebrew_for_user

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"installation is incomplete; rerunning the installer"* ]]
  [[ "$output" == *"Homebrew repaired-test installed and verified"* ]]
}

@test "Homebrew package workflow installs K9s once after Homebrew is available" {
  local brew_record="$BATS_TEST_TMPDIR/brew-packages"
  local brew_state="$BATS_TEST_TMPDIR/k9s-installed"
  use_target_user
  HOMEBREW_PREFIX="$BATS_TEST_TMPDIR/homebrew"

  mkdir -p "$TARGET_HOME" "$HOMEBREW_PREFIX/bin"
  cat >"$HOMEBREW_PREFIX/bin/brew" <<'FAKE_BREW'
#!/usr/bin/env bash
case "$1" in
  --prefix) printf '%s\n' "$FAKE_BREW_PREFIX" ;;
  --version) printf 'Homebrew test-version\n' ;;
  list) [[ -f "$FAKE_BREW_STATE" ]] ;;
  install)
    [[ "$2" == "derailed/k9s/k9s" ]]
    printf '%s\n' "$2" >>"$FAKE_BREW_RECORD"
    touch "$FAKE_BREW_STATE"
    ;;
  *) exit 2 ;;
esac
FAKE_BREW
  chmod +x "$HOMEBREW_PREFIX/bin/brew"

  run_as_target_user() {
    HOME="$TARGET_HOME" \
      FAKE_BREW_PREFIX="$HOMEBREW_PREFIX" \
      FAKE_BREW_RECORD="$brew_record" \
      FAKE_BREW_STATE="$brew_state" \
      "$@"
  }

  run install_homebrew_package_array "managed" derailed/k9s/k9s

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Homebrew package derailed/k9s/k9s installed"* ]]
  [[ "$(<"$brew_record")" == "derailed/k9s/k9s" ]]

  run install_homebrew_package_array "managed" derailed/k9s/k9s

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Homebrew package derailed/k9s/k9s already installed, skipping"* ]]
  [[ "$(wc -l <"$brew_record")" -eq 1 ]]
}

@test "Homebrew package installation retries a transient failure" {
  # Homebrew sometimes dies with "Broken pipe" while pouring a bottle, and the
  # identical command then succeeds.
  local brew_record="$BATS_TEST_TMPDIR/brew-packages"
  local brew_state="$BATS_TEST_TMPDIR/k9s-installed"
  TARGET_USER="$(id -un)"
  TARGET_HOME="$BATS_TEST_TMPDIR/home"
  HOMEBREW_PREFIX="$BATS_TEST_TMPDIR/homebrew"
  HOMEBREW_INSTALL_ATTEMPTS=3

  mkdir -p "$TARGET_HOME" "$HOMEBREW_PREFIX/bin"
  cat >"$HOMEBREW_PREFIX/bin/brew" <<'FAKE_BREW'
#!/usr/bin/env bash
case "$1" in
  --prefix) printf '%s\n' "$FAKE_BREW_PREFIX" ;;
  --version) printf 'Homebrew test-version\n' ;;
  list) [[ -f "$FAKE_BREW_STATE" ]] ;;
  install)
    printf '%s\n' "$2" >>"$FAKE_BREW_RECORD"
    if [[ "$(wc -l <"$FAKE_BREW_RECORD")" -lt 2 ]]; then
      printf 'Error: %s: Broken pipe\n' "$2" >&2
      exit 1
    fi
    touch "$FAKE_BREW_STATE"
    ;;
  *) exit 2 ;;
esac
FAKE_BREW
  chmod +x "$HOMEBREW_PREFIX/bin/brew"

  sleep() { :; }
  run_as_target_user() {
    HOME="$TARGET_HOME" \
      FAKE_BREW_PREFIX="$HOMEBREW_PREFIX" \
      FAKE_BREW_RECORD="$brew_record" \
      FAKE_BREW_STATE="$brew_state" \
      "$@"
  }

  run install_homebrew_package_array "managed" derailed/k9s/k9s

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"attempt 1 failed; retrying"* ]]
  [[ "$output" == *"Homebrew package derailed/k9s/k9s installed"* ]]
  [[ "$(wc -l <"$brew_record")" -eq 2 ]]
}

@test "Homebrew package installation gives up after the configured attempts" {
  local brew_record="$BATS_TEST_TMPDIR/brew-packages"
  TARGET_USER="$(id -un)"
  TARGET_HOME="$BATS_TEST_TMPDIR/home"
  HOMEBREW_PREFIX="$BATS_TEST_TMPDIR/homebrew"
  HOMEBREW_INSTALL_ATTEMPTS=2

  mkdir -p "$TARGET_HOME" "$HOMEBREW_PREFIX/bin"
  cat >"$HOMEBREW_PREFIX/bin/brew" <<'FAKE_BREW'
#!/usr/bin/env bash
case "$1" in
  --prefix) printf '%s\n' "$FAKE_BREW_PREFIX" ;;
  --version) printf 'Homebrew test-version\n' ;;
  list) exit 1 ;;
  install)
    printf '%s\n' "$2" >>"$FAKE_BREW_RECORD"
    exit 1
    ;;
  *) exit 2 ;;
esac
FAKE_BREW
  chmod +x "$HOMEBREW_PREFIX/bin/brew"

  sleep() { :; }
  run_as_target_user() {
    HOME="$TARGET_HOME" \
      FAKE_BREW_PREFIX="$HOMEBREW_PREFIX" \
      FAKE_BREW_RECORD="$brew_record" \
      "$@"
  }

  run install_homebrew_package_array "managed" "${HOMEBREW_PACKAGES[@]}"

  [[ "$status" -eq 1 ]]
  [[ "$output" == *"failed or timed out after 2 attempts"* ]]
  [[ "$(wc -l <"$brew_record")" -eq 2 ]]
}

@test "the netwatchlabs TUIs are linked where sudo can find them" {
  # Homebrew's prefix is not on sudo's secure_path, so "sudo diskwatch"
  # reports command not found until the tool is reachable from LOCAL_BIN_DIR.
  local tool

  HOMEBREW_PREFIX="$BATS_TEST_TMPDIR/homebrew"
  mkdir -p "$HOMEBREW_PREFIX/bin"
  for tool in "${HOMEBREW_LINKED_TOOLS[@]}"; do
    printf '#!/bin/sh\n' >"$HOMEBREW_PREFIX/bin/$tool"
    chmod +x "$HOMEBREW_PREFIX/bin/$tool"
  done

  run link_homebrew_tools_for_sudo

  [[ "$status" -eq 0 ]]
  for tool in "${HOMEBREW_LINKED_TOOLS[@]}"; do
    [[ "$(readlink "$LOCAL_BIN_DIR/$tool")" == "$HOMEBREW_PREFIX/bin/$tool" ]]
  done
}

@test "a tool Homebrew did not install is skipped rather than linked to nothing" {
  HOMEBREW_PREFIX="$BATS_TEST_TMPDIR/homebrew"
  mkdir -p "$HOMEBREW_PREFIX/bin"
  printf '#!/bin/sh\n' >"$HOMEBREW_PREFIX/bin/syswatch"
  chmod +x "$HOMEBREW_PREFIX/bin/syswatch"

  run link_homebrew_tools_for_sudo

  [[ "$status" -eq 0 ]]
  [[ -L "$LOCAL_BIN_DIR/syswatch" ]]
  [[ ! -e "$LOCAL_BIN_DIR/diskwatch" ]]
  [[ "$output" == *"diskwatch is not installed through Homebrew"* ]]
}

@test "an existing link is left alone, so a rerun changes nothing" {
  HOMEBREW_PREFIX="$BATS_TEST_TMPDIR/homebrew"
  mkdir -p "$HOMEBREW_PREFIX/bin"
  printf '#!/bin/sh\n' >"$HOMEBREW_PREFIX/bin/netwatch"
  chmod +x "$HOMEBREW_PREFIX/bin/netwatch"
  link_homebrew_tools_for_sudo >/dev/null

  run link_homebrew_tools_for_sudo

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"netwatch already reachable"* ]]
  [[ "$(readlink "$LOCAL_BIN_DIR/netwatch")" == "$HOMEBREW_PREFIX/bin/netwatch" ]]
}

@test "a hand-installed binary at the link path is not replaced" {
  HOMEBREW_PREFIX="$BATS_TEST_TMPDIR/homebrew"
  mkdir -p "$HOMEBREW_PREFIX/bin" "$LOCAL_BIN_DIR"
  printf '#!/bin/sh\n' >"$HOMEBREW_PREFIX/bin/netwatch"
  chmod +x "$HOMEBREW_PREFIX/bin/netwatch"
  printf 'hand-installed\n' >"$LOCAL_BIN_DIR/netwatch"

  run link_homebrew_tools_for_sudo

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"refusing to replace"* ]]
  [[ "$(<"$LOCAL_BIN_DIR/netwatch")" == "hand-installed" ]]
}

@test "quiet command helper replays output only on failure" {
  noisy_success() {
    printf 'successful noise\n'
  }
  noisy_failure() {
    printf 'actionable failure\n' >&2
    return 23
  }

  run run_quiet_command "test command" noisy_success
  [[ "$status" -eq 0 ]]
  [[ -z "$output" ]]

  run run_quiet_command "test command" noisy_failure
  [[ "$status" -eq 23 ]]
  [[ "$output" == *"test command: actionable failure"* ]]
}

@test "GitHub asset digest helper accepts a match and rejects a mismatch" {
  local asset_file="$BATS_TEST_TMPDIR/asset"
  local digest

  printf 'verified asset\n' >"$asset_file"
  digest="$(sha256sum "$asset_file")"
  digest="${digest%% *}"

  run verify_github_asset_digest "$asset_file" "sha256:${digest}" "test asset"
  [[ "$status" -eq 0 ]]
  [[ -z "$output" ]]

  run verify_github_asset_digest \
    "$asset_file" \
    'sha256:0000000000000000000000000000000000000000000000000000000000000000' \
    "test asset"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"SHA-256 verification failed for test asset"* ]]
}

@test "validated downloaded DEB skips an installed equal version" {
  local package_dir="$BATS_TEST_TMPDIR/package"
  local deb_file="$BATS_TEST_TMPDIR/test-package.deb"

  ARCH="amd64"
  mkdir -p "$package_dir/DEBIAN"
  cat >"$package_dir/DEBIAN/control" <<'EOF'
Package: test-package
Version: 1.2.3-1
Architecture: amd64
Maintainer: Test <test@example.invalid>
Description: Test package
EOF
  dpkg-deb --build "$package_dir" "$deb_file" >/dev/null

  dpkg-query() {
    printf '1.2.3-1\n'
  }
  run_apt_get() {
    printf 'unexpected APT installation\n' >&2
    return 99
  }

  run install_debian_package "$deb_file" "test-package" "Test package"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"already installed, skipping"* ]]
  [[ "$output" != *"unexpected APT installation"* ]]
}

@test "GitHub DEB installer selects one architecture-specific asset" {
  local install_record="$BATS_TEST_TMPDIR/install-record"
  local download_record="$BATS_TEST_TMPDIR/download-record"

  fetch_file() {
    if [[ "$1" == *"/releases/latest" ]]; then
      cat >"$2" <<'EOF'
{
  "tag_name": "1.5.0",
  "assets": [
    {
      "name": "rustdesk-1.5.0-x86_64-sciter.deb",
      "browser_download_url": "https://github.com/rustdesk/rustdesk/releases/download/1.5.0/rustdesk-1.5.0-x86_64-sciter.deb",
      "digest": "sha256:cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc"
    },
    {
      "name": "rustdesk-1.5.0-x86_64.deb",
      "browser_download_url": "https://github.com/rustdesk/rustdesk/releases/download/1.5.0/rustdesk-1.5.0-x86_64.deb",
      "digest": "sha256:aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"
    },
    {
      "name": "rustdesk-unattended-wayland-1.5.0-x86_64.deb",
      "browser_download_url": "https://github.com/rustdesk/rustdesk/releases/download/1.5.0/rustdesk-unattended-wayland-1.5.0-x86_64.deb",
      "digest": "sha256:dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd"
    },
    {
      "name": "rustdesk-1.5.0-aarch64.deb",
      "browser_download_url": "https://github.com/rustdesk/rustdesk/releases/download/1.5.0/rustdesk-1.5.0-aarch64.deb",
      "digest": "sha256:bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    }
  ]
}
EOF
    else
      printf '%s\n' "$1" >>"$download_record"
      printf 'test package\n' >"$2"
    fi
  }
  verify_github_asset_digest() {
    return 0
  }
  dpkg-query() {
    return 1
  }
  install_debian_package() {
    printf '%s|%s|%s\n' "$1" "$2" "$3" >"$install_record"
  }

  ARCH=amd64
  run install_rustdesk

  [[ "$status" -eq 0 ]]
  [[ "$(<"$download_record")" == "https://github.com/rustdesk/rustdesk/releases/download/1.5.0/rustdesk-1.5.0-x86_64.deb" ]]
  [[ "$(<"$install_record")" == *"/package.deb|rustdesk|RustDesk" ]]

  rm -f "$download_record"
  ARCH=arm64
  run install_rustdesk

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"not configured for arm64; skipping"* ]]
  [[ ! -e "$download_record" ]]
}

@test "GitHub DEB installer still fails on an ambiguous suffix" {
  fetch_file() {
    cat >"$2" <<'EOF'
{
  "tag_name": "1.5.0",
  "assets": [
    { "name": "rustdesk-1.5.0-x86_64.deb", "browser_download_url": "https://github.com/a/b/releases/download/1.5.0/rustdesk-1.5.0-x86_64.deb" },
    { "name": "rustdesk-unattended-wayland-1.5.0-x86_64.deb", "browser_download_url": "https://github.com/a/b/releases/download/1.5.0/rustdesk-unattended-wayland-1.5.0-x86_64.deb" }
  ]
}
EOF
  }
  dpkg-query() {
    return 1
  }

  run install_latest_github_debian_package "rustdesk/rustdesk" "-x86_64.deb" "rustdesk" "RustDesk"

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"expected one RustDesk package release asset matching -x86_64.deb, found 2"* ]]
}

@test "balenaEtcher uses the latest official AMD64 Debian release" {
  install_latest_github_debian_package() {
    printf '<%s>\n' "$@"
  }

  run install_balena_etcher

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"<balena-io/etcher>"* ]]
  [[ "$output" == *"<_amd64.deb>"* ]]
  [[ "$output" == *"<balena-etcher>"* ]]
  [[ "$output" == *"<balenaEtcher>"* ]]
}

@test "ChatGPT uses the official latest AMD64 Debian package" {
  dpkg-query() {
    return 1
  }
  install_downloaded_debian_package() {
    printf '<%s>\n' "$@"
  }

  CHATGPT_DEB_URL="https://persistent.oaistatic.com/codex-app-prod/linux/deb/latest/chatgpt_amd64.deb"

  run install_chatgpt

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"<${CHATGPT_DEB_URL}>"* ]]
  [[ "$output" == *"<chatgpt>"* ]]
  [[ "$output" == *"<ChatGPT>"* ]]
}

@test "current ChatGPT installation checks package metadata without downloading the full DEB" {
  local package_dir="$BATS_TEST_TMPDIR/chatgpt-package"
  local package_file="$BATS_TEST_TMPDIR/chatgpt.deb"

  ARCH="amd64"
  mkdir -p "$package_dir/DEBIAN"
  cat >"$package_dir/DEBIAN/control" <<'EOF'
Package: chatgpt
Version: 26.818.41705
Architecture: amd64
Maintainer: Test <test@example.invalid>
Description: ChatGPT test package
EOF
  dpkg-deb -Zxz --build "$package_dir" "$package_file" >/dev/null
  # Built with xz here and with gzip in the Termius test below, so the metadata
  # read cannot regress to assuming one control-member compression.

  dpkg-query() {
    printf '26.818.41705\n'
  }
  fetch_file_range() {
    [[ "$1" == "$CHATGPT_DEB_URL" ]]
    [[ "$2" == "0-65535" ]]
    cp "$package_file" "$3"
  }
  install_downloaded_debian_package() {
    printf 'unexpected full ChatGPT download\n' >&2
    return 99
  }

  run install_chatgpt

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"ChatGPT 26.818.41705 already installed, skipping"* ]]
  [[ "$output" != *"unexpected full ChatGPT download"* ]]
}

@test "current Termius installation is detected from a gzip control member without a full download" {
  local package_dir="$BATS_TEST_TMPDIR/termius-package"
  local package_file="$BATS_TEST_TMPDIR/termius.deb"

  ARCH="amd64"
  mkdir -p "$package_dir/DEBIAN"
  cat >"$package_dir/DEBIAN/control" <<'EOF'
Package: termius-app
Version: 9.43.1
Architecture: amd64
Maintainer: Test <test@example.invalid>
Description: Termius test package
EOF
  # Termius really does ship control.tar.gz while ChatGPT ships control.tar.xz.
  dpkg-deb -Zgzip --build "$package_dir" "$package_file" >/dev/null

  dpkg-query() {
    printf '9.43.1\n'
  }
  fetch_file_range() {
    [[ "$2" == "0-65535" ]]
    cp "$package_file" "$3"
  }
  install_downloaded_debian_package() {
    printf 'unexpected full Termius download\n' >&2
    return 99
  }

  run install_termius

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Termius 9.43.1 already installed, skipping"* ]]
  [[ "$output" != *"unexpected full Termius download"* ]]
}

@test "Termius is skipped on unsupported architectures" {
  ARCH="arm64"
  install_latest_url_debian_package() {
    printf 'unexpected Termius installation\n' >&2
    return 99
  }

  run install_termius

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"only configured for amd64"* ]]
}

@test "Clockify uses the official latest AMD64 Debian package" {
  install_latest_url_debian_package() {
    printf '<%s>\n' "$@"
  }

  CLOCKIFY_DEB_URL="https://clockify.me/downloads/Clockify_Setup_x64.deb"

  run install_clockify

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"<${CLOCKIFY_DEB_URL}>"* ]]
  [[ "$output" == *"<clockify>"* ]]
  [[ "$output" == *"<Clockify>"* ]]
}

@test "Strawberry selects the latest stable AMD64 package for the Ubuntu codename" {
  local install_record="$BATS_TEST_TMPDIR/strawberry-install"

  ARCH="amd64"
  CODENAME="resolute"
  dpkg-query() {
    return 1
  }
  fetch_file() {
    case "$1" in
      "${STRAWBERRY_FILES_URL}/")
        cat >"$2" <<'EOF'
<a href="strawberry_1.2.26-resolute_amd64.deb">old</a>
<a href="strawberry_1.2.27-noble_amd64.deb">other Ubuntu release</a>
<a href="strawberry_1.2.27rc1-resolute_amd64.deb">release candidate</a>
<a href="strawberry_1.2.27-resolute_amd64.deb">latest</a>
EOF
        ;;
      "${STRAWBERRY_FILES_URL}/strawberry_1.2.27-resolute_amd64.deb")
        printf 'Strawberry test package\n' >"$2"
        ;;
      *) return 98 ;;
    esac
  }
  install_debian_package() {
    printf '%s|%s|%s\n' "$1" "$2" "$3" >"$install_record"
  }

  run install_strawberry

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"downloading Strawberry 1.2.27 for Ubuntu resolute"* ]]
  [[ "$output" == *"does not publish a SHA-256 checksum"* ]]
  [[ "$(<"$install_record")" == *"/package.deb|strawberry|Strawberry" ]]
}

@test "current Strawberry package skips package and checksum downloads" {
  local download_record="$BATS_TEST_TMPDIR/strawberry-downloads"

  ARCH="amd64"
  CODENAME="noble"
  dpkg-query() {
    printf '1.2.27\n'
  }
  fetch_file() {
    printf '%s\n' "$1" >>"$download_record"
    if [[ "$1" == "${STRAWBERRY_FILES_URL}/" ]]; then
      printf '<a href="strawberry_1.2.27-noble_amd64.deb">latest</a>\n' >"$2"
      return
    fi
    return 99
  }
  install_debian_package() {
    printf 'unexpected Strawberry installation\n' >&2
    return 99
  }

  run install_strawberry

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Strawberry 1.2.27 already installed, skipping"* ]]
  [[ "$(wc -l <"$download_record")" -eq 1 ]]
}

@test "current GitHub DEB release skips the asset download" {
  dpkg-query() {
    printf '1.2.3-1\n'
  }
  fetch_file() {
    if [[ "$1" == *"/releases/latest" ]]; then
      printf '{"tag_name":"v1.2.3","assets":[]}\n' >"$2"
      return
    fi
    printf 'unexpected GitHub asset download\n' >&2
    return 99
  }
  install_debian_package() {
    printf 'unexpected package installation\n' >&2
    return 99
  }

  run install_latest_github_debian_package \
    "example/project" \
    "-amd64.deb" \
    "example-package" \
    "Example"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"already matches latest release 1.2.3, skipping download"* ]]
  [[ "$output" != *"unexpected GitHub asset download"* ]]
  [[ "$output" != *"unexpected package installation"* ]]
}

@test "current target-user Termix Flatpak skips bundle download" {
  ARCH="amd64"
  TARGET_USER="testuser"

  flatpak() {
    if [[ "$1" == "list" ]]; then
      printf 'com.karmaa.termix\t2.6.0\n'
    fi
    return 0
  }
  run_as_target_user() {
    "$@"
  }
  fetch_file() {
    if [[ "$1" == *"/releases?per_page="* ]]; then
      termix_releases_json v2.6.0 >"$2"
      return
    fi
    printf 'unexpected Termix bundle download\n' >&2
    return 99
  }

  run install_termix

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Termix Flatpak 2.6.0 already matches latest release 2.6.0, skipping"* ]]
  [[ "$output" != *"unexpected Termix bundle download"* ]]
}

@test "older target-user Termix Flatpak is updated from the latest GitHub bundle" {
  local command_record="$BATS_TEST_TMPDIR/termix-update-command-record"
  local version_file="$BATS_TEST_TMPDIR/termix-version"

  ARCH="amd64"
  TARGET_USER="testuser"
  printf '2.5.1\n' >"$version_file"

  flatpak() {
    printf '%s\n' "$*" >>"$command_record"
    case "$1" in
      info)
        ;;
      list)
        printf 'com.karmaa.termix\t%s\n' "$(<"$version_file")"
        ;;
      install)
        [[ "$*" == *"--or-update"* ]]
        printf '2.6.0\n' >"$version_file"
        ;;
      *)
        return 2
        ;;
    esac
  }
  run_as_target_user() {
    "$@"
  }
  fetch_file() {
    if [[ "$1" == *"/releases?per_page="* ]]; then
      termix_releases_json v2.6.0,digest=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa >"$2"
    else
      printf 'test Flatpak bundle\n' >"$2"
    fi
  }
  verify_github_asset_digest() {
    return 0
  }

  run install_termix

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"updating Termix Flatpak from 2.5.1 to 2.6.0 for testuser"* ]]
  [[ "$output" == *"Termix Flatpak updated to 2.6.0 for testuser"* ]]
  grep -Fq 'list --user --app --columns=application,version' "$command_record"
  grep -Fq 'install --user --noninteractive --or-update -y' "$command_record"
  ! grep -Fq -- '--show-version' "$command_record"
}

@test "Termix bundle is installed before its application ID is verified" {
  local command_record="$BATS_TEST_TMPDIR/termix-command-record"
  local installed_marker="$BATS_TEST_TMPDIR/termix-installed"

  ARCH="amd64"
  TARGET_USER="testuser"

  flatpak() {
    printf '%s\n' "$*" >>"$command_record"
    case "$1" in
      info)
        [[ -e "$installed_marker" ]] || return 1
        ;;
      list)
        [[ -e "$installed_marker" ]] || return 1
        printf 'com.karmaa.termix\t2.6.0\n'
        ;;
      install)
        touch "$installed_marker"
        ;;
      *)
        return 2
        ;;
    esac
  }
  run_as_target_user() {
    "$@"
  }
  fetch_file() {
    if [[ "$1" == *"/releases?per_page="* ]]; then
      termix_releases_json v2.6.0,digest=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa >"$2"
    else
      printf 'test Flatpak bundle\n' >"$2"
    fi
  }
  verify_github_asset_digest() {
    return 0
  }

  run install_termix

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Termix Flatpak 2.6.0 installed for testuser"* ]]
  grep -Fq 'install --user --noninteractive --or-update -y' "$command_record"
  ! grep -Fq -- '--show-ref' "$command_record"
}

@test "Termix uses the newest release whose Flatpak bundle has finished uploading" {
  local command_record="$BATS_TEST_TMPDIR/termix-upload-command-record"
  local installed_marker="$BATS_TEST_TMPDIR/termix-upload-installed"

  ARCH="amd64"
  TARGET_USER="testuser"

  flatpak() {
    printf '%s\n' "$*" >>"$command_record"
    case "$1" in
      info)
        [[ -e "$installed_marker" ]] || return 1
        ;;
      list)
        [[ -e "$installed_marker" ]] || return 1
        printf 'com.karmaa.termix\t2.6.0\n'
        ;;
      install)
        touch "$installed_marker"
        ;;
      *)
        return 2
        ;;
    esac
  }
  run_as_target_user() {
    "$@"
  }
  fetch_file() {
    printf '%s\n' "$1" >>"$command_record"
    if [[ "$1" == *"/releases?per_page="* ]]; then
      termix_releases_json beta,prerelease v2.7.0,state=starter v2.6.0 >"$2"
    else
      printf 'test Flatpak bundle\n' >"$2"
    fi
  }
  verify_github_asset_digest() {
    return 0
  }

  run install_termix

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Termix v2.7.0 has no Flatpak bundle yet; using v2.6.0"* ]]
  [[ "$output" == *"Termix Flatpak 2.6.0 installed for testuser"* ]]
  grep -Fq 'v2.6.0/termix_linux_flatpak.flatpak' "$command_record"
  ! grep -Fq 'v2.7.0/termix_linux_flatpak.flatpak' "$command_record"
  ! grep -Fq 'beta/termix_linux_flatpak.flatpak' "$command_record"
}

@test "Termix skips the SDK releases in its repository" {
  local command_record="$BATS_TEST_TMPDIR/termix-calver-record"
  local version_file="$BATS_TEST_TMPDIR/termix-calver-version"

  ARCH="amd64"
  TARGET_USER="testuser"
  printf '2.9.2\n' >"$version_file"

  flatpak() {
    case "$1" in
      info) ;;
      list) printf 'com.karmaa.termix\t%s\n' "$(<"$version_file")" ;;
      install) printf '26.10.0\n' >"$version_file" ;;
      *) return 2 ;;
    esac
  }
  run_as_target_user() {
    "$@"
  }
  fetch_file() {
    printf '%s\n' "$1" >>"$command_record"
    if [[ "$1" == *"/releases?per_page="* ]]; then
      termix_releases_json sdk-v1.0.5,no-bundle v26.10.0 >"$2"
    else
      printf 'test Flatpak bundle\n' >"$2"
    fi
  }
  verify_github_asset_digest() {
    return 0
  }

  run install_termix

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"updating Termix Flatpak from 2.9.2 to 26.10.0 for testuser"* ]]
  [[ "$output" != *"has no Flatpak bundle yet"* ]]
  grep -Fq 'v26.10.0/termix_linux_flatpak.flatpak' "$command_record"
}

@test "Termix fails clearly when no recent release has a Flatpak bundle" {
  local command_record="$BATS_TEST_TMPDIR/termix-nobundle-record"

  ARCH="amd64"
  TARGET_USER="testuser"

  flatpak() {
    return 1
  }
  run_as_target_user() {
    "$@"
  }
  fetch_file() {
    printf '%s\n' "$1" >>"$command_record"
    printf '[{"tag_name":"v2.7.0","draft":false,"prerelease":false,"assets":[]}]\n' >"$2"
  }

  run install_termix

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"no stable Termix release carrying termix_linux_flatpak.flatpak"* ]]
  # The message says how deep the search went, so the next failure of this
  # kind is diagnosable from the log alone.
  [[ "$output" == *"in the newest 1 releases"* ]]
  # A short page is the last one, so there is no reason to ask for another.
  [[ "$(grep -c 'releases?per_page=' "$command_record")" -eq 1 ]]
}

@test "Termix pages past a full page of SDK releases to reach the app bundle" {
  local command_record="$BATS_TEST_TMPDIR/termix-paging-record"
  local version_file="$BATS_TEST_TMPDIR/termix-paging-version"

  ARCH="amd64"
  TARGET_USER="testuser"
  printf '26.10.6\n' >"$version_file"

  flatpak() {
    case "$1" in
      info) ;;
      list) printf 'com.karmaa.termix\t%s\n' "$(<"$version_file")" ;;
      install) printf '26.11.1\n' >"$version_file" ;;
      *) return 2 ;;
    esac
  }
  run_as_target_user() {
    "$@"
  }
  # Termix publishes its plugin SDK into the same repository and far more
  # often than the app, so a whole page of releases can carry no app at all.
  # This is what broke the install in November 2026.
  fetch_file() {
    printf '%s\n' "$1" >>"$command_record"
    case "$1" in
      *"/releases?per_page="*"page=1")
        jq -n '[range(100) | {
          tag_name: "sdk-v2.\(.).0", draft: false, prerelease: false, assets: []
        }]' >"$2"
        ;;
      *"/releases?per_page="*"page=2")
        termix_releases_json v26.11.1 >"$2"
        ;;
      *"/releases?per_page="*)
        printf '[]\n' >"$2"
        ;;
      *)
        printf 'test Flatpak bundle\n' >"$2"
        ;;
    esac
  }
  verify_github_asset_digest() {
    return 0
  }

  run install_termix

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"updating Termix Flatpak from 26.10.6 to 26.11.1 for testuser"* ]]
  grep -Fq 'page=2' "$command_record"
  grep -Fq 'v26.11.1/termix_linux_flatpak.flatpak' "$command_record"
  # The SDK releases must not be mistaken for a newer app release.
  [[ "$output" != *"has no Flatpak bundle yet"* ]]
}

@test "Termix reads the newest installed branch, not the first one listed" {
  local command_record="$BATS_TEST_TMPDIR/termix-branches-record"

  ARCH="amd64"
  TARGET_USER="testuser"

  # Upstream builds the bundle on a fixed branch and moved it from master to
  # stable, so an upgraded machine has both installed and flatpak lists the
  # stale one first. `flatpak info <app-id>` also stops working at that point:
  # it exits non-zero with "Multiple branches available".
  flatpak() {
    printf '%s\n' "$*" >>"$command_record"
    case "$1" in
      info) return 1 ;;
      list)
        printf 'com.karmaa.termix\t26.11.0\n'
        printf 'com.karmaa.termix\t26.11.1\n'
        ;;
      *) return 2 ;;
    esac
  }
  run_as_target_user() {
    "$@"
  }
  fetch_file() {
    if [[ "$1" == *"/releases?per_page="* ]]; then
      termix_releases_json v26.11.1 >"$2"
      return
    fi
    printf 'unexpected Termix bundle download\n' >&2
    return 99
  }

  run install_termix

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Termix Flatpak 26.11.1 already matches latest release 26.11.1, skipping"* ]]
  # Reading 26.11.0 from the first row would re-download the bundle on every run.
  [[ "$output" != *"unexpected Termix bundle download"* ]]
}

@test "Termix verifies an install that lands beside an older branch" {
  local command_record="$BATS_TEST_TMPDIR/termix-newbranch-record"
  local installed_marker="$BATS_TEST_TMPDIR/termix-newbranch-installed"

  ARCH="amd64"
  TARGET_USER="testuser"

  # The install adds the stable branch next to the existing master one rather
  # than replacing it, and the stale row is listed first. Verifying against
  # that row failed a good install on a real desktop.
  flatpak() {
    printf '%s\n' "$*" >>"$command_record"
    case "$1" in
      info) return 1 ;;
      list)
        printf 'com.karmaa.termix\t26.11.0\n'
        if [[ -e "$installed_marker" ]]; then
          printf 'com.karmaa.termix\t26.11.1\n'
        fi
        ;;
      install) touch "$installed_marker" ;;
      *) return 2 ;;
    esac
  }
  run_as_target_user() {
    "$@"
  }
  fetch_file() {
    if [[ "$1" == *"/releases?per_page="* ]]; then
      termix_releases_json v26.11.1 >"$2"
      return
    fi
    printf 'test Flatpak bundle\n' >"$2"
  }
  verify_github_asset_digest() {
    return 0
  }

  run install_termix

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"updating Termix Flatpak from 26.11.0 to 26.11.1 for testuser"* ]]
  [[ "$output" == *"Termix Flatpak updated to 26.11.1 for testuser"* ]]
  [[ "$output" != *"installation could not be verified"* ]]
}

@test "Termix removes a superseded branch without deleting shared app data" {
  local command_record="$BATS_TEST_TMPDIR/termix-cleanup-record"
  local rows="$BATS_TEST_TMPDIR/termix-cleanup-rows"

  ARCH="amd64"
  TARGET_USER="testuser"
  # One row per installed branch: version, then branch.
  printf '26.11.0\tmaster\n' >"$rows"

  flatpak() {
    printf '%s\n' "$*" >>"$command_record"
    case "$1" in
      info) return 1 ;;
      list)
        awk -F '\t' '{ printf "com.karmaa.termix\t%s\t%s\n", $1, $2 }' "$rows"
        ;;
      install)
        # The bundle's branch is stable now, so this lands beside master.
        printf '26.11.1\tstable\n' >>"$rows"
        ;;
      uninstall)
        local ref branch
        ref="${*##* }"
        branch="${ref##*//}"
        awk -F '\t' -v b="$branch" '$2 != b' "$rows" >"$rows.tmp"
        mv "$rows.tmp" "$rows"
        ;;
      *) return 2 ;;
    esac
  }
  run_as_target_user() {
    "$@"
  }
  fetch_file() {
    if [[ "$1" == *"/releases?per_page="* ]]; then
      termix_releases_json v26.11.1 >"$2"
      return
    fi
    printf 'test Flatpak bundle\n' >"$2"
  }
  verify_github_asset_digest() {
    return 0
  }

  run install_termix

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"removing superseded Termix Flatpak 26.11.0 (master branch)"* ]]
  grep -Fq 'uninstall --user --noninteractive -y com.karmaa.termix//master' "$command_record"
  # ~/.var/app/<app-id> has no branch component, so the branches share one data
  # directory: deleting it would take the surviving install's config with it.
  ! grep -Fq -- '--delete-data' "$command_record"
  # The verified branch must survive.
  ! grep -Fq 'com.karmaa.termix//stable' "$command_record"
  [[ "$(cat "$rows")" == "26.11.1	stable" ]]
}

@test "Termix leaves a single installed branch alone" {
  local command_record="$BATS_TEST_TMPDIR/termix-single-record"

  ARCH="amd64"
  TARGET_USER="testuser"

  flatpak() {
    printf '%s\n' "$*" >>"$command_record"
    case "$1" in
      info) return 1 ;;
      list) printf 'com.karmaa.termix\t26.11.1\tstable\n' ;;
      *) return 2 ;;
    esac
  }
  run_as_target_user() {
    "$@"
  }
  fetch_file() {
    if [[ "$1" == *"/releases?per_page="* ]]; then
      termix_releases_json v26.11.1 >"$2"
      return
    fi
    printf 'unexpected Termix bundle download\n' >&2
    return 99
  }

  run install_termix

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"already matches latest release 26.11.1, skipping"* ]]
  ! grep -Fq 'uninstall' "$command_record"
  [[ "$output" != *"removing superseded"* ]]
}

@test "current Typora Themeable release repairs directory ownership before skipping download" {
  TARGET_USER="$(id -un)"
  TARGET_GROUP="$(id -gn)"
  TARGET_HOME="$BATS_TEST_TMPDIR/home"
  mkdir -p "$TARGET_HOME/.config/Typora/themes"
  chmod 0700 "$TARGET_HOME/.config/Typora" "$TARGET_HOME/.config/Typora/themes"
  printf 'v1.2.3\n' >"$TARGET_HOME/.config/Typora/themes/.packertron-themeable-version"
  printf 'theme\n' >"$TARGET_HOME/.config/Typora/themes/themeable.css"

  fetch_file() {
    if [[ "$1" == *"/releases/latest" ]]; then
      printf '{"tag_name":"v1.2.3","assets":[]}\n' >"$2"
      return
    fi
    printf 'unexpected theme archive download\n' >&2
    return 99
  }

  run install_typora_themeable

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Typora Themeable v1.2.3 already installed, skipping"* ]]
  [[ "$output" != *"unexpected theme archive download"* ]]
  [[ "$(stat -c '%U:%G:%a' "$TARGET_HOME/.config/Typora")" == "$TARGET_USER:$TARGET_GROUP:755" ]]
  [[ "$(stat -c '%U:%G:%a' "$TARGET_HOME/.config/Typora/themes")" == "$TARGET_USER:$TARGET_GROUP:755" ]]
}

@test "Yubico Authenticator installs and updates one fixed system directory" {
  local archive_root="yubico-authenticator-7.4.1-linux"
  local desktop_file
  local fixture_directory="$BATS_TEST_TMPDIR/yubico-fixture"

  ARCH="amd64"
  TARGET_USER="$(id -un)"
  TARGET_GROUP="$(id -gn)"
  TARGET_HOME="$BATS_TEST_TMPDIR/home"
  YUBICO_AUTHENTICATOR_INSTALL_DIR="$BATS_TEST_TMPDIR/opt/yubico-authenticator"
  YUBICO_TEST_ARCHIVE_ROOT="$archive_root"
  desktop_file="$TARGET_HOME/.local/share/applications/com.yubico.yubioath.desktop"

  mkdir -p \
    "$TARGET_HOME/.local" \
    "$fixture_directory/$archive_root/data/flutter_assets" \
    "$fixture_directory/$archive_root/linux_support"
  chmod 0700 "$TARGET_HOME/.local"
  printf '#!/usr/bin/env bash\nexit 0\n' >"$fixture_directory/$archive_root/authenticator"
  chmod 0755 "$fixture_directory/$archive_root/authenticator"
  printf '{"version":"7.4.1"}\n' \
    >"$fixture_directory/$archive_root/data/flutter_assets/version.json"
  printf 'test icon\n' \
    >"$fixture_directory/$archive_root/linux_support/com.yubico.yubioath.png"
  cat >"$fixture_directory/$archive_root/desktop_integration.sh" <<'FAKE_INSTALLER'
#!/usr/bin/env bash
set -euo pipefail
[[ "$1" == "--install" ]]
integration_directory="$(cd -- "$(dirname -- "$0")" && pwd)"
cat >"$HOME/.local/share/applications/com.yubico.yubioath.desktop" <<EOF
[Desktop Entry]
Name=Yubico Authenticator
Exec="${integration_directory}/authenticator"
EOF
FAKE_INSTALLER

  fetch_file() {
    [[ "$1" == "$YUBICO_AUTHENTICATOR_URL" ]]
    tar -czf "$2" -C "$fixture_directory" "$YUBICO_TEST_ARCHIVE_ROOT"
  }
  # Stands in for the redirect probe so the test stays offline; mirrors the
  # version the fixture archive currently carries.
  yubico_authenticator_published_version() {
    [[ "$YUBICO_TEST_ARCHIVE_ROOT" =~ ^yubico-authenticator-([0-9]+(\.[0-9]+)+)-linux$ ]]
    printf '%s\n' "${BASH_REMATCH[1]}"
  }
  run_as_target_user() {
    [[ "$(stat -c '%a' "$YUBICO_AUTHENTICATOR_INSTALL_DIR")" == "755" ]] || return 99
    [[ "$(stat -c '%a' "$YUBICO_AUTHENTICATOR_INSTALL_DIR/desktop_integration.sh")" == "755" ]] || return 99
    HOME="$TARGET_HOME" "$@"
  }

  run install_yubico_authenticator

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Yubico Authenticator 7.4.1 installed for ${TARGET_USER}"* ]]
  [[ -x "$YUBICO_AUTHENTICATOR_INSTALL_DIR/authenticator" ]]
  [[ "$(stat -c '%a' "$YUBICO_AUTHENTICATOR_INSTALL_DIR")" == "755" ]]
  [[ "$(stat -c '%a' "$YUBICO_AUTHENTICATOR_INSTALL_DIR/desktop_integration.sh")" == "755" ]]
  grep -Fqx \
    "Exec=\"${YUBICO_AUTHENTICATOR_INSTALL_DIR}/authenticator\"" \
    "$desktop_file"
  [[ "$(<"$YUBICO_AUTHENTICATOR_INSTALL_DIR/.packertron-version")" == "7.4.1" ]]
  [[ ! -e "$TARGET_HOME/.local/opt" ]]
  [[ "$(stat -c '%a' "$TARGET_HOME/.local")" == "700" ]]

  run install_yubico_authenticator

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Yubico Authenticator 7.4.1 already installed for ${TARGET_USER}, skipping"* ]]
  [[ "$(stat -c '%a' "$TARGET_HOME/.local")" == "700" ]]

  YUBICO_TEST_ARCHIVE_ROOT="yubico-authenticator-7.4.2-linux"
  cp -a \
    "$fixture_directory/$archive_root" \
    "$fixture_directory/$YUBICO_TEST_ARCHIVE_ROOT"
  printf '{"version":"7.4.2"}\n' \
    >"$fixture_directory/$YUBICO_TEST_ARCHIVE_ROOT/data/flutter_assets/version.json"

  run install_yubico_authenticator

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Yubico Authenticator 7.4.2 installed for ${TARGET_USER}"* ]]
  [[ "$(<"$YUBICO_AUTHENTICATOR_INSTALL_DIR/.packertron-version")" == "7.4.2" ]]
  grep -Fqx \
    "Exec=\"${YUBICO_AUTHENTICATOR_INSTALL_DIR}/authenticator\"" \
    "$desktop_file"
  [[ ! -e "$YUBICO_AUTHENTICATOR_INSTALL_DIR/7.4.1" ]]
  [[ ! -e "$YUBICO_AUTHENTICATOR_INSTALL_DIR/7.4.2" ]]
}

@test "current Yubico Authenticator is detected from the redirect without downloading the archive" {
  ARCH="amd64"
  TARGET_USER="$(id -un)"
  TARGET_HOME="$BATS_TEST_TMPDIR/home"
  YUBICO_AUTHENTICATOR_INSTALL_DIR="$BATS_TEST_TMPDIR/opt/yubico-authenticator"
  install -d -m 0755 "$YUBICO_AUTHENTICATOR_INSTALL_DIR"
  install -m 0755 /dev/null "$YUBICO_AUTHENTICATOR_INSTALL_DIR/authenticator"
  printf '7.4.1\n' >"$YUBICO_AUTHENTICATOR_INSTALL_DIR/.packertron-version"
  install -d -m 0755 "$TARGET_HOME/.local/share/applications"
  printf 'Exec="%s/authenticator"\n' "$YUBICO_AUTHENTICATOR_INSTALL_DIR" \
    >"$TARGET_HOME/.local/share/applications/com.yubico.yubioath.desktop"

  yubico_authenticator_published_version() {
    printf '7.4.1\n'
  }
  fetch_file() {
    printf 'unexpected Yubico Authenticator download\n' >&2
    return 99
  }

  run install_yubico_authenticator

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"Yubico Authenticator 7.4.1 already installed for ${TARGET_USER}, skipping"* ]]
  [[ "$output" != *"unexpected Yubico Authenticator download"* ]]
}

@test "an unreadable Yubico redirect falls back to the archive check" {
  ARCH="amd64"
  TARGET_USER="$(id -un)"
  TARGET_HOME="$BATS_TEST_TMPDIR/home"
  YUBICO_AUTHENTICATOR_INSTALL_DIR="$BATS_TEST_TMPDIR/opt/yubico-authenticator"
  install -d -m 0755 "$YUBICO_AUTHENTICATOR_INSTALL_DIR"
  printf '7.4.1\n' >"$YUBICO_AUTHENTICATOR_INSTALL_DIR/.packertron-version"

  yubico_authenticator_published_version() {
    return 1
  }
  fetch_file() {
    printf 'fell back to the download\n' >&2
    return 1
  }

  run install_yubico_authenticator

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"fell back to the download"* ]]
}

@test "failed repository download preserves existing files" {
  local key_file="$SYSTEM_KEYRING_DIR/sublimehq-pub.asc"
  local source_file="$APT_SOURCES_DIR/sublime-text.sources"

  printf 'existing key\n' >"$key_file"
  printf 'existing source\n' >"$source_file"
  fetch_file() {
    return 1
  }

  run apply_repository_setup ensure_sublime_text_repository

  [[ "$status" -ne 0 ]]
  [[ "$(<"$key_file")" == "existing key" ]]
  [[ "$(<"$source_file")" == "existing source" ]]
}

@test "invalid OpenPGP repository key is rejected" {
  local invalid_key="$BATS_TEST_TMPDIR/invalid-key"
  printf 'not an OpenPGP key\n' >"$invalid_key"

  run openpgp_keyring_matches "$invalid_key" "test repository" "$(printf 'A%.0s' {1..40})"

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"invalid test repository signing key"* ]]
}

@test "OpenPGP keyring check rejects any key outside the expected set" {
  local gnupg_home="$BATS_TEST_TMPDIR/gnupg"
  local keyring="$BATS_TEST_TMPDIR/keyring.gpg"
  local first second
  local -a fingerprints

  install -d -m 0700 "$gnupg_home"
  for name in first second; do
    gpg --batch --homedir "$gnupg_home" --passphrase '' \
      --quick-gen-key "${name} <${name}@example.invalid>" ed25519 sign never 2>/dev/null
  done
  gpg --batch --homedir "$gnupg_home" --export >"$keyring"
  gpgconf --homedir "$gnupg_home" --kill all 2>/dev/null || true
  mapfile -t fingerprints < <(
    gpg --batch --show-keys --with-colons "$keyring" |
      awk -F: '$1 == "pub" { primary = 1; next } $1 == "fpr" && primary { print $10; primary = 0 }'
  )
  first="${fingerprints[0]}"
  second="${fingerprints[1]}"

  run openpgp_keyring_matches "$keyring" "test repository" "$first" "${second,,}"
  [[ "$status" -eq 0 ]]

  run openpgp_keyring_matches "$keyring" "test repository" "$first"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"unexpected test repository signing-key fingerprint: ${second}"* ]]

  printf 'not an OpenPGP key\n' >"$keyring"
  run openpgp_keyring_matches "$keyring" "test repository" "$first" "$second"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"invalid test repository signing key"* ]]
}

@test "unchanged repository files do not request an APT refresh" {
  fetch_file() {
    printf 'Sublime test key\n' >"$2"
  }
  validate_openpgp_keys() {
    return 0
  }

  apply_repository_setup ensure_sublime_text_repository
  [[ "$APT_SOURCES_CHANGED" == true ]]

  APT_SOURCES_CHANGED=false
  apply_repository_setup ensure_sublime_text_repository

  [[ "$APT_SOURCES_CHANGED" == false ]]
  grep -Fqx 'URIs: https://download.sublimetext.com/' "$APT_SOURCES_DIR/sublime-text.sources"
}

@test "Tailscale repository is repeatable and uses the Ubuntu codename" {
  CODENAME="resolute"

  fetch_file() {
    printf 'Tailscale test key\n' >"$2"
  }
  validate_openpgp_keys() {
    return 0
  }

  apply_repository_setup ensure_tailscale_repository
  [[ "$APT_SOURCES_CHANGED" == true ]]

  APT_SOURCES_CHANGED=false
  apply_repository_setup ensure_tailscale_repository

  [[ "$APT_SOURCES_CHANGED" == false ]]
  grep -Fqx \
    "deb [signed-by=${SYSTEM_KEYRING_DIR}/tailscale-archive-keyring.gpg] https://pkgs.tailscale.com/stable/ubuntu resolute main" \
    "$APT_SOURCES_DIR/tailscale.list"
}

@test "Syncthing repository is repeatable and uses the stable-v2 channel" {
  local validation_record="$BATS_TEST_TMPDIR/syncthing-validation"

  fetch_file() {
    [[ "$1" == "https://syncthing.net/release-key.gpg" ]]
    printf 'Syncthing test key\n' >"$2"
  }
  validate_openpgp_keys() {
    printf '%s|%s\n' "$2" "$3" >"$validation_record"
  }

  apply_repository_setup ensure_syncthing_repository
  [[ "$APT_SOURCES_CHANGED" == true ]]

  APT_SOURCES_CHANGED=false
  apply_repository_setup ensure_syncthing_repository

  [[ "$APT_SOURCES_CHANGED" == false ]]
  [[ "$(<"$validation_record")" == 'syncthing|Syncthing' ]]
  [[ "${OPENPGP_FINGERPRINTS[syncthing]}" == "FBA2E162F2F44657B38F0309E5665F9BD5970C47" ]]
  grep -Fqx \
    "deb [signed-by=${SYSTEM_KEYRING_DIR}/syncthing-archive-keyring.gpg] https://apt.syncthing.net/ syncthing stable-v2" \
    "$APT_SOURCES_DIR/syncthing.list"
}

@test "Helm repository is repeatable and validates the official signing key" {
  local validation_record="$BATS_TEST_TMPDIR/helm-validation"

  fetch_file() {
    [[ "$1" == "https://packages.buildkite.com/helm-linux/helm-debian/gpgkey" ]]
    printf 'Helm test key\n' >"$2"
  }
  dearmor_openpgp_key() {
    cp "$1" "$2"
  }
  validate_openpgp_keys() {
    printf '%s|%s\n' "$2" "$3" >"$validation_record"
  }

  apply_repository_setup ensure_helm_repository
  [[ "$APT_SOURCES_CHANGED" == true ]]

  APT_SOURCES_CHANGED=false
  apply_repository_setup ensure_helm_repository

  [[ "$APT_SOURCES_CHANGED" == false ]]
  [[ "$(<"$validation_record")" == 'helm|Helm' ]]
  [[ "${OPENPGP_FINGERPRINTS[helm]}" == "DDF78C3E6EBB2D2CC223C95C62BA89D07698DBC6" ]]
  grep -Fqx "deb [arch=amd64 signed-by=${SYSTEM_KEYRING_DIR}/helm.gpg] https://packages.buildkite.com/helm-linux/helm-debian/any/ any main" "$APT_SOURCES_DIR/helm-stable-debian.list"
}

@test "GitHub CLI repository is repeatable and accepts only GitHub's published keys" {
  local validation_record="$BATS_TEST_TMPDIR/github-cli-validation"
  ARCH="amd64"

  fetch_file() {
    [[ "$1" == "https://cli.github.com/packages/githubcli-archive-keyring.gpg" ]]
    printf 'GitHub CLI test key\n' >"$2"
  }
  validate_openpgp_keys() {
    printf '%s|%s\n' "$2" "$3" >"$validation_record"
  }

  apply_repository_setup ensure_github_cli_repository
  [[ "$APT_SOURCES_CHANGED" == true ]]

  APT_SOURCES_CHANGED=false
  apply_repository_setup ensure_github_cli_repository

  [[ "$APT_SOURCES_CHANGED" == false ]]
  [[ "$(<"$validation_record")" == 'github-cli|GitHub CLI' ]]
  # Two fingerprints on one line is a rotation overlap, and both are accepted.
  [[ "${OPENPGP_FINGERPRINTS[github-cli]}" == "2C6106201985B60E6C7AC87323F3D4EA75716059 7F38BBB59D064DBCB3D84D725612B36462313325" ]]
  grep -Fqx \
    "deb [arch=amd64 signed-by=${SYSTEM_KEYRING_DIR}/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" \
    "$APT_SOURCES_DIR/github-cli.list"
}

@test "GitHub CLI repository replaces a hand-made entry for the same repository" {
  ARCH="amd64"
  printf 'deb [arch=amd64 signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main\n' \
    >"$APT_SOURCES_DIR/github-cli.list"

  fetch_file() {
    printf 'GitHub CLI test key\n' >"$2"
  }
  validate_openpgp_keys() {
    return 0
  }

  apply_repository_setup ensure_github_cli_repository

  [[ "$APT_SOURCES_CHANGED" == true ]]
  [[ "$(grep -c 'cli.github.com' "$APT_SOURCES_DIR/github-cli.list")" -eq 1 ]]
  grep -Fq "signed-by=${SYSTEM_KEYRING_DIR}/githubcli-archive-keyring.gpg" "$APT_SOURCES_DIR/github-cli.list"
}

@test "GitHub CLI repository is skipped on a non-amd64 architecture" {
  ARCH="arm64"

  fetch_file() {
    printf 'downloaded\n' >&2
    return 1
  }

  run apply_repository_setup ensure_github_cli_repository

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"GitHub CLI repository is not configured for arm64; skipping"* ]]
  [[ "$output" != *"downloaded"* ]]
  [[ ! -e "$APT_SOURCES_DIR/github-cli.list" ]]
}

@test "HashiCorp repository is repeatable and accepts only HashiCorp's published key" {
  local validation_record="$BATS_TEST_TMPDIR/hashicorp-validation"
  ARCH="amd64"
  CODENAME="noble"

  fetch_file() {
    case "$1" in
      https://apt.releases.hashicorp.com/gpg) printf 'HashiCorp test key\n' >"$2" ;;
      https://apt.releases.hashicorp.com/dists/noble/Release) printf 'Suite: noble\n' >"$2" ;;
      *) return 1 ;;
    esac
  }
  dearmor_openpgp_key() {
    cp "$1" "$2"
  }
  validate_openpgp_keys() {
    printf '%s|%s\n' "$2" "$3" >"$validation_record"
  }

  apply_repository_setup ensure_hashicorp_repository
  [[ "$APT_SOURCES_CHANGED" == true ]]

  APT_SOURCES_CHANGED=false
  apply_repository_setup ensure_hashicorp_repository

  [[ "$APT_SOURCES_CHANGED" == false ]]
  [[ "$(<"$validation_record")" == 'hashicorp|HashiCorp' ]]
  [[ "${OPENPGP_FINGERPRINTS[hashicorp]}" == "D55C0D1AC78A8D8126CB631CFC9CA96ACA026560" ]]
  grep -Fqx \
    "deb [arch=amd64 signed-by=${SYSTEM_KEYRING_DIR}/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com noble main" \
    "$APT_SOURCES_DIR/hashicorp.list"
}

@test "HashiCorp repository falls back to noble before its suite for a new release exists" {
  ARCH="amd64"
  CODENAME="futurename"
  printf 'deb [arch=amd64 signed-by=/etc/apt/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com futurename main\n' \
    >"$APT_SOURCES_DIR/hashicorp.list"

  fetch_file() {
    [[ "$1" == https://apt.releases.hashicorp.com/gpg ]] || return 1
    printf 'HashiCorp test key\n' >"$2"
  }
  dearmor_openpgp_key() {
    cp "$1" "$2"
  }
  validate_openpgp_keys() {
    return 0
  }

  run apply_repository_setup ensure_hashicorp_repository

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"HashiCorp repository has no futurename suite yet; using noble"* ]]
  [[ "$(grep -c 'apt.releases.hashicorp.com' "$APT_SOURCES_DIR/hashicorp.list")" -eq 1 ]]
  grep -Fq "signed-by=${SYSTEM_KEYRING_DIR}/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com noble main" \
    "$APT_SOURCES_DIR/hashicorp.list"
}

@test "OpenTofu repository is repeatable and pins both of its keys" {
  local validation_record="$BATS_TEST_TMPDIR/opentofu-validation"
  ARCH="amd64"

  fetch_file() {
    case "$1" in
      https://get.opentofu.org/opentofu.gpg) printf 'OpenTofu package key\n' >"$2" ;;
      https://packages.opentofu.org/opentofu/tofu/gpgkey) printf 'OpenTofu repository key\n' >"$2" ;;
      *) return 1 ;;
    esac
  }
  dearmor_openpgp_key() {
    cp "$1" "$2"
  }
  validate_openpgp_keys() {
    printf '%s|%s\n' "$2" "$3" >>"$validation_record"
  }

  apply_repository_setup ensure_opentofu_repository
  [[ "$APT_SOURCES_CHANGED" == true ]]

  APT_SOURCES_CHANGED=false
  rm -f "$validation_record"
  apply_repository_setup ensure_opentofu_repository

  [[ "$APT_SOURCES_CHANGED" == false ]]
  grep -Fqx 'opentofu-archive|OpenTofu package' "$validation_record"
  [[ "${OPENPGP_FINGERPRINTS[opentofu-archive]}" == "E3E6E43D84CB852EADB0051D0C0AF313E5FD9F80" ]]
  grep -Fqx 'opentofu-repository|OpenTofu repository' "$validation_record"
  [[ "${OPENPGP_FINGERPRINTS[opentofu-repository]}" == "F4AF70F66EAC4337EEECC97407D3DFCD4C61499F" ]]
  grep -Fqx \
    "deb [arch=amd64 signed-by=${SYSTEM_KEYRING_DIR}/opentofu.gpg,${SYSTEM_KEYRING_DIR}/opentofu-repo.gpg] https://packages.opentofu.org/opentofu/tofu/any/ any main" \
    "$APT_SOURCES_DIR/opentofu.list"
}

@test "HashiCorp and OpenTofu repositories are skipped on a non-amd64 architecture" {
  ARCH="arm64"

  fetch_file() {
    printf 'downloaded\n' >&2
    return 1
  }

  run apply_repository_setup ensure_hashicorp_repository
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"HashiCorp repository is not configured for arm64; skipping"* ]]
  run apply_repository_setup ensure_opentofu_repository
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"OpenTofu repository is not configured for arm64; skipping"* ]]
  [[ ! -e "$APT_SOURCES_DIR/hashicorp.list" && ! -e "$APT_SOURCES_DIR/opentofu.list" ]]
}

@test "PowerShell installs the stable amd64 release package, not the LTS one" {
  local record="$BATS_TEST_TMPDIR/powershell-record"
  ARCH="amd64"

  install_latest_github_debian_package() {
    printf '%s|' "$@" >"$record"
  }

  install_powershell

  [[ "$(<"$record")" == 'PowerShell/PowerShell|powershell_{version}-1.deb_amd64.deb|powershell|PowerShell|' ]]
}

@test "PSScriptAnalyzer is installed once for the target user" {
  local installed_marker="$BATS_TEST_TMPDIR/psscriptanalyzer-installed"
  local command_record="$BATS_TEST_TMPDIR/pwsh-record"
  TARGET_USER="testuser"

  pwsh() {
    printf '%s\n' "$*" >>"$command_record"
    case "$*" in
      *Install-PSResource*) touch "$installed_marker" ;;
      *Get-Module*) [[ -e "$installed_marker" ]] ;;
      *) return 2 ;;
    esac
  }
  run_as_target_user() {
    "$@"
  }

  run install_psscriptanalyzer_for_user
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"PSScriptAnalyzer installed for testuser"* ]]
  grep -Fq 'Install-PSResource -Name PSScriptAnalyzer -Repository PSGallery -Scope CurrentUser' "$command_record"

  run install_psscriptanalyzer_for_user
  [[ "$status" -eq 0 ]]
  [[ "$output" == *"PSScriptAnalyzer already installed for testuser, skipping"* ]]
  [[ "$(grep -c 'Install-PSResource' "$command_record")" -eq 1 ]]
}

@test "Typora repository removes its obsolete key and is repeatable" {
  printf 'obsolete key\n' >"$APT_TRUSTED_KEY_DIR/typora.asc"

  fetch_file() {
    printf 'Typora test key\n' >"$2"
  }
  validate_openpgp_keys() {
    return 0
  }

  apply_repository_setup ensure_typora_repository
  [[ "$APT_SOURCES_CHANGED" == true ]]
  [[ ! -e "$APT_TRUSTED_KEY_DIR/typora.asc" ]]

  APT_SOURCES_CHANGED=false
  apply_repository_setup ensure_typora_repository

  [[ "$APT_SOURCES_CHANGED" == false ]]
  grep -Fqx \
    "deb [signed-by=${SYSTEM_KEYRING_DIR}/typora.gpg] https://downloads.typora.io/linux ./" \
    "$APT_SOURCES_DIR/typora.list"
}

@test "MKVToolNix repository is repeatable and uses the supported Ubuntu codename" {
  local validation_record="$BATS_TEST_TMPDIR/mkvtoolnix-validation"
  CODENAME="resolute"

  fetch_file() {
    [[ "$1" == "https://mkvtoolnix.download/gpg-pub-moritzbunkus.gpg" ]]
    printf 'MKVToolNix test key\n' >"$2"
  }
  validate_openpgp_keys() {
    printf '%s|%s\n' "$2" "$3" >"$validation_record"
  }

  apply_repository_setup ensure_mkvtoolnix_repository
  [[ "$APT_SOURCES_CHANGED" == true ]]

  APT_SOURCES_CHANGED=false
  apply_repository_setup ensure_mkvtoolnix_repository

  [[ "$APT_SOURCES_CHANGED" == false ]]
  [[ "$(<"$validation_record")" == 'mkvtoolnix|MKVToolNix' ]]
  [[ "${OPENPGP_FINGERPRINTS[mkvtoolnix]}" == "D9199745B0545F2E8197062B0F92290A445B9007" ]]
  grep -Fqx \
    "deb [arch=amd64 signed-by=${SYSTEM_KEYRING_DIR}/gpg-pub-moritzbunkus.gpg] https://mkvtoolnix.download/ubuntu/ resolute main" \
    "$APT_SOURCES_DIR/mkvtoolnix.download.list"
  grep -Fqx \
    "deb-src [arch=amd64 signed-by=${SYSTEM_KEYRING_DIR}/gpg-pub-moritzbunkus.gpg] https://mkvtoolnix.download/ubuntu/ resolute main" \
    "$APT_SOURCES_DIR/mkvtoolnix.download.list"
}

@test "AZLux repository uses HTTPS and validates its published fingerprint" {
  local validation_record="$BATS_TEST_TMPDIR/azlux-validation"

  fetch_file() {
    printf 'AZLux test key\n' >"$2"
  }
  dearmor_openpgp_key() {
    cp "$1" "$2"
  }
  validate_openpgp_keys() {
    printf '%s|%s\n' "$2" "$3" >"$validation_record"
  }

  apply_repository_setup ensure_docker_ctop_repository

  [[ "$APT_SOURCES_CHANGED" == true ]]
  grep -Fqx 'URIs: https://packages.azlux.fr/debian/' "$APT_SOURCES_DIR/azlux.sources"
  [[ "$(<"$validation_record")" == 'azlux|AZLux' ]]
  [[ "${OPENPGP_FINGERPRINTS[azlux]}" == "98B824A5FA7D3A10FDB225B7CA548A0A0312D8E6" ]]
}

@test "Claude Desktop repository uses the official fingerprint and amd64 architecture" {
  local validation_record="$BATS_TEST_TMPDIR/claude-validation"

  fetch_file() {
    printf 'Claude Desktop test key\n' >"$2"
  }
  validate_openpgp_keys() {
    printf '%s|%s\n' "$2" "$3" >"$validation_record"
  }

  apply_repository_setup ensure_claude_desktop_repository

  [[ "$APT_SOURCES_CHANGED" == true ]]
  grep -Fqx \
    "deb [arch=amd64 signed-by=${SYSTEM_KEYRING_DIR}/claude-desktop-archive-keyring.asc] https://downloads.claude.ai/claude-desktop/apt/stable stable main" \
    "$APT_SOURCES_DIR/claude-desktop.list"
  [[ "$(<"$validation_record")" == 'claude-desktop|Claude Desktop' ]]
  [[ "${OPENPGP_FINGERPRINTS[claude-desktop]}" == "31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE" ]]
}

@test "Desktop repositories are repeatable and reference their scoped keys" {
  local setup_function
  local -a setup_functions=(
    ensure_brave_browser_repository
    ensure_claude_desktop_repository
    ensure_dbeaver_repository
    ensure_mkvtoolnix_repository
    ensure_mullvad_repository
    ensure_typora_repository
  )
  UBUNTU_VARIANT="desktop"
  CODENAME="noble"

  fetch_file() {
    if [[ "$1" == *"brave-browser.sources" ]]; then
      printf 'Types: deb\nURIs: https://brave-browser-apt-release.s3.brave.com\nSigned-By: %s/brave-browser-archive-keyring.gpg\n' \
        "$SYSTEM_KEYRING_DIR" >"$2"
    else
      printf 'test signing key\n' >"$2"
    fi
  }
  dearmor_openpgp_key() {
    cp "$1" "$2"
  }
  validate_openpgp_keys() {
    return 0
  }
  dpkg() {
    [[ "$1" == "--print-architecture" ]] || return 2
    printf 'amd64\n'
  }

  for setup_function in "${setup_functions[@]}"; do
    APT_SOURCES_CHANGED=false
    apply_repository_setup "$setup_function"
    [[ "$APT_SOURCES_CHANGED" == true ]]

    APT_SOURCES_CHANGED=false
    apply_repository_setup "$setup_function"
    [[ "$APT_SOURCES_CHANGED" == false ]]
  done

  grep -Fq "$SYSTEM_KEYRING_DIR/brave-browser-archive-keyring.gpg" \
    "$APT_SOURCES_DIR/brave-browser-release.sources"
  grep -Fq "$SYSTEM_KEYRING_DIR/claude-desktop-archive-keyring.asc" \
    "$APT_SOURCES_DIR/claude-desktop.list"
  grep -Fq "$SYSTEM_KEYRING_DIR/dbeaver.gpg.key" "$APT_SOURCES_DIR/dbeaver.list"
  grep -Fq "$SYSTEM_KEYRING_DIR/gpg-pub-moritzbunkus.gpg" \
    "$APT_SOURCES_DIR/mkvtoolnix.download.list"
  grep -Fq "$SYSTEM_KEYRING_DIR/mullvad-keyring.asc" "$APT_SOURCES_DIR/mullvad.list"
  grep -Fq "$SYSTEM_KEYRING_DIR/typora.gpg" "$APT_SOURCES_DIR/typora.list"
}

@test "cleanup keeps the current APT package lists" {
  run grep -Fq 'rm -rf /var/lib/apt/lists/' "$CUSTOMIZE_SCRIPT"

  [[ "$status" -ne 0 ]]
}

@test "post-install instructions include the Cockpit URL" {
  UBUNTU_VARIANT="desktop"
  USER_NAME="testuser"
  user_home() {
    printf '/home/testuser\n'
  }

  run show_manual_setup_hints

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"11. WireGuard connection"* ]]
  [[ "$output" == *"sudo nmcli connection import type wireguard file /etc/wireguard/wg0.conf"* ]]
  [[ "$output" == *"12. Cockpit web console"* ]]
  [[ "$output" == *"https://localhost:9443/"* ]]
  [[ "$output" == *"13. Clone Git repositories over SSH"* ]]
  [[ "$output" == *"14. Virtualization"* ]]
  [[ "$output" == *"virsh --connect qemu:///system list --all"* ]]
  [[ "$output" == *"15. Kubernetes command-line tools"* ]]
  [[ "$output" == *"16. Syncthing"* ]]
  [[ "$output" == *"http://127.0.0.1:8384/"* ]]
  [[ "$output" == *"systemctl --user status syncthing.service"* ]]
  [[ "$output" == *"17. Claude Code"* ]]
  [[ "$output" == *"claude /config"* ]]
  [[ "$output" == *"18. iximiuz Labs control (labctl)"* ]]
  [[ "$output" == *"labctl --version"* ]]
  [[ "$output" == *"labctl auth login"* ]]
  [[ "$output" == *"https://github.com/iximiuz/labctl"* ]]
}

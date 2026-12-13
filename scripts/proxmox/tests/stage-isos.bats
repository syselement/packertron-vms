#!/usr/bin/env bats

# Covers scripts/proxmox/stage-isos.sh end to end, against fixture templates.
# curl and ssh are stubs on PATH: curl serves files from FIXTURES by URL
# basename, and ssh runs the remote command here, so nothing leaves the
# machine and the --node path is exercised with its real quoting.

setup() {
    SCRIPT="$BATS_TEST_DIRNAME/../stage-isos.sh"
    FIXTURES="$BATS_TEST_TMPDIR/fixtures"
    STUBS="$BATS_TEST_TMPDIR/stubs"
    export PACKERTRON_TEMPLATES_DIR="$BATS_TEST_TMPDIR/templates"
    export PACKERTRON_ISO_DIR="$BATS_TEST_TMPDIR/iso dir"
    export CURL_LOG="$BATS_TEST_TMPDIR/curl.log"
    export SSH_LOG="$BATS_TEST_TMPDIR/ssh.log"
    export FIXTURES
    mkdir -p "$FIXTURES" "$STUBS" "$PACKERTRON_TEMPLATES_DIR"

    cat >"$STUBS/curl" <<'STUB'
#!/usr/bin/env bash
output=""
url=""
while (($# > 0)); do
    case "$1" in
        --output) output="$2"; shift 2 ;;
        -*) shift ;;
        *) url="$1"; shift ;;
    esac
done
printf '%s\n' "$url" >>"$CURL_LOG"
source_file="$FIXTURES/${url##*/}"
[[ -f "$source_file" ]] || exit 22
if [[ -n "$output" ]]; then cp "$source_file" "$output"; else cat "$source_file"; fi
STUB
    cat >"$STUBS/ssh" <<'STUB'
#!/usr/bin/env bash
[[ "$1" == "--" ]] && shift
printf '%s\n' "$1" >>"$SSH_LOG"
shift
exec bash -c "$*"
STUB
    chmod +x "$STUBS/curl" "$STUBS/ssh"
    export PATH="$STUBS:$PATH"

    printf 'linux installer\n' >"$FIXTURES/linux.iso"
    printf 'windows installer\n' >"$FIXTURES/windows.iso"
    printf 'virtio drivers\n' >"$FIXTURES/virtio.iso"
    LINUX_SHA="$(sha256sum "$FIXTURES/linux.iso" | cut -d ' ' -f 1)"
    WINDOWS_SHA="$(sha256sum "$FIXTURES/windows.iso" | cut -d ' ' -f 1)"
    VIRTIO_SHA="$(sha256sum "$FIXTURES/virtio.iso" | cut -d ' ' -f 1)"
    printf '%s *other.iso\n%s *linux.iso\n' "$WINDOWS_SHA" "$LINUX_SHA" >"$FIXTURES/SHA256SUMS"

    write_template linux \
        'local:iso/linux.iso' 'https://example.invalid/linux/linux.iso' \
        'file:https://example.invalid/linux/SHA256SUMS'
    write_template windows \
        'local:iso/windows.iso' 'https://example.invalid/windows.iso' "sha256:${WINDOWS_SHA}" \
        '' 'https://example.invalid/virtio.iso' "sha256:${VIRTIO_SHA}"
}

# write_template <name> <iso_file> <iso> <checksum> [<virtio_iso_file> <virtio_iso> <virtio_checksum>]
write_template() {
    local dir="$PACKERTRON_TEMPLATES_DIR/$1"

    mkdir -p "$dir"
    {
        printf 'variable "iso_file" {\n  type    = string\n  default = "%s"\n}\n\n' "$2"
        printf 'variable "iso" {\n  type        = string\n  description = "x"\n  default     = "%s"\n}\n\n' "$3"
        printf 'variable "checksum" {\n  type    = string\n  default = "%s"\n}\n' "$4"
        if (($# > 4)); then
            printf 'variable "virtio_iso_file" {\n  default = "%s"\n}\n' "$5"
            printf 'variable "virtio_iso" {\n  default = "%s"\n}\n' "$6"
            printf 'variable "virtio_checksum" {\n  default = "%s"\n}\n' "$7"
        fi
    } >"$dir/$1.pkr.hcl"
}

@test "a missing ISO is downloaded and checked against its SHA256SUMS line" {
    run "$SCRIPT" linux

    [[ "$status" -eq 0 ]]
    [[ "$output" == *"staged  local:iso/linux.iso (checksum matches)"* ]]
    [[ "$(<"$PACKERTRON_ISO_DIR/linux.iso")" == "linux installer" ]]
    [[ ! -e "$PACKERTRON_ISO_DIR/linux.iso.partial" ]]
}

@test "a literal sha256 checksum is used as written, and an empty virtio_iso_file is skipped" {
    run "$SCRIPT" windows

    [[ "$status" -eq 0 ]]
    [[ "$(<"$PACKERTRON_ISO_DIR/windows.iso")" == "windows installer" ]]
    [[ ! -e "$PACKERTRON_ISO_DIR/virtio.iso" ]]
    ! grep -q 'virtio.iso' "$CURL_LOG"
}

@test "a staged virtio ISO is handled like the installer" {
    write_template windows \
        'local:iso/windows.iso' 'https://example.invalid/windows.iso' "sha256:${WINDOWS_SHA}" \
        'local:iso/virtio.iso' 'https://example.invalid/virtio.iso' "sha256:${VIRTIO_SHA}"

    run "$SCRIPT" windows

    [[ "$status" -eq 0 ]]
    [[ "$(<"$PACKERTRON_ISO_DIR/virtio.iso")" == "virtio drivers" ]]
}

@test "an ISO already staged and matching is not downloaded again" {
    mkdir -p "$PACKERTRON_ISO_DIR"
    cp "$FIXTURES/windows.iso" "$PACKERTRON_ISO_DIR/windows.iso"

    run "$SCRIPT" windows

    [[ "$status" -eq 0 ]]
    [[ "$output" == *"already staged, checksum matches"* ]]
    ! grep -q 'windows.iso' "$CURL_LOG" 2>/dev/null
}

@test "an ISO already staged with the wrong checksum is reported and left alone" {
    mkdir -p "$PACKERTRON_ISO_DIR"
    printf 'something else\n' >"$PACKERTRON_ISO_DIR/windows.iso"

    run "$SCRIPT" windows

    [[ "$status" -ne 0 ]]
    [[ "$output" == *"is on the node but its sha256 is"* ]]
    [[ "$(<"$PACKERTRON_ISO_DIR/windows.iso")" == "something else" ]]
}

@test "a download that fails its checksum leaves nothing behind" {
    printf 'tampered installer\n' >"$FIXTURES/windows.iso"

    run "$SCRIPT" windows

    [[ "$status" -ne 0 ]]
    [[ "$output" == *"nothing staged"* ]]
    [[ ! -e "$PACKERTRON_ISO_DIR/windows.iso" ]]
    [[ ! -e "$PACKERTRON_ISO_DIR/windows.iso.partial" ]]
}

@test "a SHA256SUMS that does not list the ISO stops before any download" {
    printf '%s *other.iso\n' "$WINDOWS_SHA" >"$FIXTURES/SHA256SUMS"

    run "$SCRIPT" linux

    [[ "$status" -ne 0 ]]
    [[ "$output" == *"lists no linux.iso"* ]]
    ! grep -q 'linux.iso' "$CURL_LOG"
}

@test "one failing template does not stop the others" {
    mkdir -p "$PACKERTRON_ISO_DIR"
    printf 'something else\n' >"$PACKERTRON_ISO_DIR/windows.iso"

    run "$SCRIPT"

    [[ "$status" -ne 0 ]]
    [[ "$output" == *"1 template(s) not staged"* ]]
    [[ -f "$PACKERTRON_ISO_DIR/linux.iso" ]]
}

@test "a dry run downloads nothing" {
    run "$SCRIPT" --dry-run

    [[ "$status" -eq 0 ]]
    [[ "$output" == *"would stage local:iso/linux.iso"* ]]
    [[ "$output" == *"would stage local:iso/windows.iso"* ]]
    [[ ! -e "$PACKERTRON_ISO_DIR" ]]
    ! grep -q '\.iso$' "$CURL_LOG"
}

@test "a dry run reaches the node and reports what is already staged there" {
    # It used to answer from here and never open the connection, so every
    # node name produced the same "would stage" list, reachable or not.
    mkdir -p "$PACKERTRON_ISO_DIR"
    cp "$FIXTURES/windows.iso" "$PACKERTRON_ISO_DIR/windows.iso"

    run "$SCRIPT" --node root@pve02 --dry-run windows

    [[ "$status" -eq 0 ]]
    [[ "$(<"$SSH_LOG")" == "root@pve02" ]]
    [[ "$output" == *"already staged, checksum matches"* ]]
    [[ "$output" != *"would stage"* ]]
    ! grep -q 'windows.iso' "$CURL_LOG" 2>/dev/null
}

@test "a dry run against a node that does not answer fails" {
    cat >"$STUBS/ssh" <<'STUB'
#!/usr/bin/env bash
printf 'ssh: Could not resolve hostname nosuchnode\n' >&2
exit 255
STUB
    chmod +x "$STUBS/ssh"

    run "$SCRIPT" --node root@nosuchnode --dry-run windows

    [[ "$status" -ne 0 ]]
    [[ "$output" == *"1 template(s) not staged"* ]]
}

@test "an unknown template is an error" {
    run "$SCRIPT" nonexistent

    [[ "$status" -ne 0 ]]
    [[ "$output" == *"no template named nonexistent"* ]]
}

@test "--node runs the staging on the node, quoting a path with spaces" {
    run "$SCRIPT" --node root@pve02 linux

    [[ "$status" -eq 0 ]]
    [[ "$(<"$SSH_LOG")" == "root@pve02" ]]
    [[ "$(<"$PACKERTRON_ISO_DIR/linux.iso")" == "linux installer" ]]
}

# --- pruning ---------------------------------------------------------------
#
# The fixture templates in setup() pin unversioned names, which yield no
# family glob at all. These pin two releases of one product instead, so the
# keep list is what has to tell a superseded ISO from a sibling that is still
# pinned.

prune_fixture() {
    export PACKERTRON_PVE_CONFIG_DIR="$BATS_TEST_TMPDIR/pve"
    rm -rf "$PACKERTRON_TEMPLATES_DIR"
    mkdir -p "$PACKERTRON_TEMPLATES_DIR" "$PACKERTRON_ISO_DIR" "$PACKERTRON_PVE_CONFIG_DIR"

    local name
    for name in distro-9.2-amd64.iso distro-10.1-amd64.iso; do
        cp "$FIXTURES/linux.iso" "$PACKERTRON_ISO_DIR/$name"
    done
    write_template distro-a 'local:iso/distro-9.2-amd64.iso' \
        'https://example.invalid/distro-9.2-amd64.iso' "sha256:${LINUX_SHA}"
    write_template distro-b 'local:iso/distro-10.1-amd64.iso' \
        'https://example.invalid/distro-10.1-amd64.iso' "sha256:${LINUX_SHA}"
}

@test "prune removes a superseded ISO of a product a template pins" {
    prune_fixture
    printf 'old\n' >"$PACKERTRON_ISO_DIR/distro-9.1-amd64.iso"

    run "$SCRIPT" --node root@pve02 --prune

    [[ "$status" -eq 0 ]]
    [[ "$output" == *"removed distro-9.1-amd64.iso"* ]]
    [[ ! -e "$PACKERTRON_ISO_DIR/distro-9.1-amd64.iso" ]]
}

@test "prune keeps every release the templates still pin" {
    prune_fixture

    run "$SCRIPT" --node root@pve02 --prune

    [[ "$status" -eq 0 ]]
    [[ "$output" == *"nothing superseded to remove"* ]]
    [[ -e "$PACKERTRON_ISO_DIR/distro-9.2-amd64.iso" ]]
    [[ -e "$PACKERTRON_ISO_DIR/distro-10.1-amd64.iso" ]]
}

@test "prune leaves an ISO no template's family glob matches" {
    prune_fixture
    printf 'mine\n' >"$PACKERTRON_ISO_DIR/rescuezilla-2.6.2-64bit.resolute.iso"
    printf 'packer\n' >"$PACKERTRON_ISO_DIR/packer1678412588.iso"

    run "$SCRIPT" --node root@pve02 --prune

    [[ "$status" -eq 0 ]]
    [[ "$(<"$PACKERTRON_ISO_DIR/rescuezilla-2.6.2-64bit.resolute.iso")" == "mine" ]]
    [[ "$(<"$PACKERTRON_ISO_DIR/packer1678412588.iso")" == "packer" ]]
}

@test "prune leaves a superseded ISO a guest still has attached" {
    prune_fixture
    printf 'old\n' >"$PACKERTRON_ISO_DIR/distro-9.1-amd64.iso"
    printf 'ide2: local:iso/distro-9.1-amd64.iso,media=cdrom\n' \
        >"$PACKERTRON_PVE_CONFIG_DIR/101.conf"

    run "$SCRIPT" --node root@pve02 --prune

    [[ "$status" -eq 0 ]]
    [[ "$output" == *"a guest still has it attached"* ]]
    [[ -e "$PACKERTRON_ISO_DIR/distro-9.1-amd64.iso" ]]
}

@test "a dry-run prune deletes nothing" {
    prune_fixture
    printf 'old\n' >"$PACKERTRON_ISO_DIR/distro-9.1-amd64.iso"

    run "$SCRIPT" --node root@pve02 --prune --dry-run

    [[ "$status" -eq 0 ]]
    [[ "$output" == *"would remove distro-9.1-amd64.iso"* ]]
    [[ -e "$PACKERTRON_ISO_DIR/distro-9.1-amd64.iso" ]]
}

@test "nothing is removed without --prune" {
    prune_fixture
    printf 'old\n' >"$PACKERTRON_ISO_DIR/distro-9.1-amd64.iso"

    run "$SCRIPT" --node root@pve02

    [[ "$status" -eq 0 ]]
    [[ "$output" != *"remove"* ]]
    [[ -e "$PACKERTRON_ISO_DIR/distro-9.1-amd64.iso" ]]
}

@test "a template that failed to stage stops the prune" {
    # A template that did not parse leaves its ISO out of the keep list, and
    # the prune would then delete a file that is still pinned.
    prune_fixture
    printf 'tampered\n' >"$PACKERTRON_ISO_DIR/distro-9.2-amd64.iso"
    printf 'old\n' >"$PACKERTRON_ISO_DIR/distro-9.1-amd64.iso"

    run "$SCRIPT" --node root@pve02 --prune

    [[ "$status" -ne 0 ]]
    [[ "$output" != *"remove"* ]]
    [[ -e "$PACKERTRON_ISO_DIR/distro-9.1-amd64.iso" ]]
}

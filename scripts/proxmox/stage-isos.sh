#!/usr/bin/env bash
#
# Stage the installer ISOs the Proxmox templates expect on the node, and check
# each against the checksum its template pins. Packer itself never checks a
# staged ISO, so this is where that check happens.
#
# Reads every template's own iso_file, iso and checksum defaults (and the
# virtio_ ones), so there is no second list to keep in step. A file already on
# the node is verified and left alone; a missing one is downloaded on the node,
# verified, and only then moved into place.
#
# Docs:
#   pvesm      https://pve.proxmox.com/pve-docs/pvesm.1.html
#   README.md  ../../templates/proxmox/README.md, staging and the build
#
# Run:
#   scripts/proxmox/stage-isos.sh --node root@pve02                # every template
#   scripts/proxmox/stage-isos.sh --node root@pve02 win-11 kali    # some of them
#   scripts/proxmox/stage-isos.sh --node root@pve02 --dry-run      # what it would do, asking the node
#   scripts/proxmox/stage-isos.sh --node root@pve02 --prune --dry-run  # and what it would delete
#   scripts/proxmox/stage-isos.sh --node root@pve02 --prune        # delete superseded ISOs too
#   scripts/proxmox/stage-isos.sh                                  # on the node itself
#
# --prune deletes. It removes only an ISO of a product a template pins, only
# when no template pins that name any more, and never one a guest still has
# attached. Pair it with --dry-run first.

set -Eeuo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATES_DIR="${PACKERTRON_TEMPLATES_DIR:-$SCRIPT_DIR/../../templates/proxmox}"

NODE=""
DRY_RUN=false
PRUNE=false
# Tests only: stage into this directory instead of asking pvesm for the path.
ISO_DIR="${PACKERTRON_ISO_DIR:-}"
# Where a prune looks for guests that still have an ISO attached.
PVE_CONFIG_DIR="${PACKERTRON_PVE_CONFIG_DIR:-/etc/pve}"

log() { printf '[stage] %s\n' "$*"; }
error() { printf '[stage] error: %s\n' "$*" >&2; }
die() {
    error "$*"
    exit 1
}

usage() {
    printf 'usage: %s [--node <user@host>] [--dry-run] [--prune] [template ...]\n' "${BASH_SOURCE[0]##*/}" >&2
    printf 'templates: %s\n' "$(template_names | tr '\n' ' ')" >&2
    exit 2
}

template_names() {
    local path
    for path in "$TEMPLATES_DIR"/*/*.pkr.hcl; do
        [[ -e "$path" ]] || continue
        basename -- "$(dirname -- "$path")"
    done | sort -u
}

# The single-line string default of one variable block. Every template
# declares its ISO variables that way; anything else is not staged.
hcl_default() {
    local file="$1" variable="$2"

    awk -v name="$variable" '
        $0 ~ "^variable \"" name "\" \\{" { inside = 1; next }
        inside && /^}/ { exit }
        inside && /^[[:space:]]*default[[:space:]]*=/ {
            if (match($0, /"[^"]*"/)) { print substr($0, RSTART + 1, RLENGTH - 2) }
            exit
        }
    ' "$file"
}

# Prints the sha256 a checksum setting promises for the file at url:
# "sha256:<hex>" as written, "file:<SHA256SUMS URL>" by the line naming it.
expected_sha256() {
    local checksum="$1" url="$2" name sums hash

    case "$checksum" in
        sha256:*)
            hash="${checksum#sha256:}"
            ;;
        file:*)
            name="${url##*/}"
            sums="$(curl --fail --silent --show-error --location "${checksum#file:}")" ||
                die "cannot fetch ${checksum#file:}"
            hash="$(awk -v name="$name" '{ file = $2; sub(/^\*/, "", file) } file == name { print $1; exit }' <<<"$sums")"
            [[ -n "$hash" ]] || die "${checksum#file:} lists no ${name}"
            ;;
        *)
            die "unsupported checksum ${checksum}; expected sha256:<hex> or file:<url>"
            ;;
    esac

    [[ "${hash,,}" =~ ^[0-9a-f]{64}$ ]] || die "not a sha256: ${hash}"
    printf '%s\n' "${hash,,}"
}

# Runs where the ISO lives - on the node over SSH, or here - so it carries no
# dependency beyond curl, sha256sum and, on a node, pvesm. Exit 3 means a file
# is already there and fails its check; it is never overwritten.
stage_one() {
    local volid="$1" url="$2" expected="$3" iso_dir="${4:-}" dry_run="${5:-false}" path actual

    if [[ -n "$iso_dir" ]]; then
        path="${iso_dir}/${volid##*/}"
    else
        path="$(pvesm path "$volid")" || {
            printf '[stage] error: pvesm cannot resolve %s\n' "$volid" >&2
            return 1
        }
    fi

    if [[ -e "$path" ]]; then
        actual="$(sha256sum "$path" | cut -d ' ' -f 1)"
        if [[ "$actual" == "$expected" ]]; then
            printf '[stage] ok      %s (already staged, checksum matches)\n' "$volid"
            return 0
        fi
        printf '[stage] error: %s is on the node but its sha256 is %s, not %s; move it away and rerun\n' \
            "$path" "$actual" "$expected" >&2
        return 3
    fi

    if [[ "$dry_run" == true ]]; then
        printf '[stage] would stage %s from %s (sha256 %s)\n' "$volid" "$url" "$expected"
        return 0
    fi

    printf '[stage] fetch   %s\n' "$url"
    install -d -m 0755 "$(dirname -- "$path")"
    # Downloaded under a temporary name, so an interrupted run never leaves a
    # file Packer would take for a finished ISO.
    if ! curl --fail --location --progress-bar --retry 3 --output "${path}.partial" "$url"; then
        rm -f -- "${path}.partial"
        printf '[stage] error: download failed: %s\n' "$url" >&2
        return 1
    fi

    actual="$(sha256sum "${path}.partial" | cut -d ' ' -f 1)"
    if [[ "$actual" != "$expected" ]]; then
        rm -f -- "${path}.partial"
        printf '[stage] error: %s downloaded with sha256 %s, not %s; nothing staged\n' \
            "$url" "$actual" "$expected" >&2
        return 1
    fi

    mv -f -- "${path}.partial" "$path"
    printf '[stage] staged  %s (checksum matches)\n' "$volid"
}

# Remove an ISO of a product some template pins that no template pins any
# more: the kali 2026.2 left behind once 2026.3 became the pin.
#
# Three things keep a wanted file: only a name matching a pinned ISO's family
# glob is a candidate at all, so an unrelated ISO on the storage is never
# considered; every name any template pins is kept, which is what lets the
# two Ubuntu releases and the two Windows editions survive each other's
# globs; and an ISO a guest still has attached is left alone, because
# removing it would point that CD drive at nothing.
prune_isos() {
    local iso_dir="$1" sample_volid="$2" config_dir="$3" dry_run="$4" glob_count="$5"
    shift 5
    local -a globs=("${@:1:glob_count}")
    local -a keep=("${@:$((glob_count + 1))}")
    local path name glob wanted matched considered=0

    if [[ -z "$iso_dir" ]]; then
        path="$(pvesm path "$sample_volid")" || {
            printf '[stage] error: pvesm cannot resolve %s\n' "$sample_volid" >&2
            return 1
        }
        iso_dir="$(dirname -- "$path")"
    fi
    [[ -d "$iso_dir" ]] || return 0

    for path in "$iso_dir"/*.iso; do
        [[ -f "$path" ]] || continue
        name="${path##*/}"

        matched=false
        for glob in "${globs[@]}"; do
            # shellcheck disable=SC2053 # the glob on the right is the point
            if [[ "$name" == $glob ]]; then
                matched=true
                break
            fi
        done
        [[ "$matched" == true ]] || continue

        for wanted in "${keep[@]}"; do
            [[ "$name" != "$wanted" ]] || continue 2
        done

        if [[ -d "$config_dir" ]] && grep -rsF -- "/${name}" "$config_dir" >/dev/null; then
            printf '[stage] keep    %s (a guest still has it attached)\n' "$name"
            continue
        fi

        considered=$((considered + 1))
        if [[ "$dry_run" == true ]]; then
            printf '[stage] would remove %s (no template pins it)\n' "$name"
            continue
        fi
        rm -f -- "$path" || {
            printf '[stage] error: cannot remove %s\n' "$path" >&2
            return 1
        }
        printf '[stage] removed %s (no template pins it)\n' "$name"
    done

    ((considered > 0)) || printf '[stage] nothing superseded to remove\n'
}

# Ships the function to where the ISOs live, so the node needs no copy of
# this repo.
run_remote_or_local() {
    local function_name="$1"
    shift

    if [[ -n "$NODE" ]]; then
        # shellcheck disable=SC2029 # the arguments are meant to expand here
        {
            declare -f "$function_name"
            printf '%s "$@"\n' "$function_name"
        } |
            ssh -- "$NODE" bash -s -- "$(printf '%q ' "$@")"
    else
        "$function_name" "$@"
    fi
}

run_stage_one() { run_remote_or_local stage_one "$@"; }

# Called from an || list, where set -e does not apply, so every step checks
# its own status: an unchecked failure here would download an ISO against an
# empty checksum.
stage_template() {
    local template="$1" file prefix volid url checksum expected

    file="$(find "$TEMPLATES_DIR/$template" -maxdepth 1 -name '*.pkr.hcl' -print -quit 2>/dev/null)"
    [[ -n "$file" ]] || {
        error "no template named ${template} under ${TEMPLATES_DIR}"
        return 1
    }

    for prefix in "" virtio_; do
        volid="$(hcl_default "$file" "${prefix}iso_file")" || return 1
        # Empty means the template downloads that ISO itself.
        [[ -n "$volid" ]] || continue
        [[ "$volid" =~ ^[A-Za-z0-9._-]+:iso/[^/]+\.iso$ ]] || {
            error "${template}: ${prefix}iso_file is not storage:iso/<name>.iso: ${volid}"
            return 1
        }

        url="$(hcl_default "$file" "${prefix}iso")" || return 1
        checksum="$(hcl_default "$file" "${prefix}checksum")" || return 1
        [[ "$url" == https://* ]] || {
            error "${template}: ${prefix}iso is not an https URL: ${url}"
            return 1
        }
        [[ -n "$checksum" ]] || {
            error "${template}: no ${prefix}checksum default"
            return 1
        }

        expected="$(expected_sha256 "$checksum" "$url")" || return 1

        # A dry run goes to the node too, rather than reporting from here what
        # it cannot know: whether the ISO is already staged, whether its
        # checksum still matches, and whether the node answers at all. It
        # stops short of the download.
        run_stage_one "$volid" "$url" "$expected" "$ISO_DIR" "$DRY_RUN" || return 1
    done
}

# The product a pinned ISO belongs to, written as a glob with the last run of
# dotted digits wildcarded. Taking the last run rather than the first keeps
# the glob narrow, which is what makes it safe on these names:
#
#   kali-linux-2026.3-installer-amd64.iso
#     -> kali-linux-*-installer-amd64.iso          the 2026.2 before it
#   ubuntu-24.04.5-live-server-amd64.iso
#     -> ubuntu-24.*-live-server-amd64.iso         24.04.4, but never 26.04
#   19045.2006.220908-0225.22h2_..._en-us.iso
#     -> 19045.2006.220908-*h2_..._en-us.iso       itself and nothing else
#
# So a Windows ISO is effectively never pruned, and an Ubuntu one only
# within its own major release. A name with no dotted run at all yields
# nothing, and none of that product is ever considered.
iso_family_glob() {
    local name="$1"

    [[ "$name" =~ ^(.*[^0-9])([0-9]+(\.[0-9]+)+)(.*)$ ]] || return 1
    printf '%s*%s\n' "${BASH_REMATCH[1]}" "${BASH_REMATCH[4]}"
}

# Every iso_file every template pins, selected or not. The keep list has to
# be the whole set: two releases of one product share a family glob, and only
# this tells them apart from a version nothing pins any more.
required_iso_volids() {
    local template file prefix volid

    while IFS= read -r template; do
        file="$(find "$TEMPLATES_DIR/$template" -maxdepth 1 -name '*.pkr.hcl' -print -quit 2>/dev/null)"
        [[ -n "$file" ]] || continue
        for prefix in "" virtio_; do
            volid="$(hcl_default "$file" "${prefix}iso_file")" || continue
            [[ -n "$volid" ]] || continue
            printf '%s\n' "$volid"
        done
    done < <(template_names) | sort -u
}

prune_superseded_isos() {
    local volid name glob sample=""
    local -a globs=() keep=()

    while IFS= read -r volid; do
        [[ -n "$volid" ]] || continue
        [[ -n "$sample" ]] || sample="$volid"
        name="${volid##*/}"
        keep+=("$name")
        if glob="$(iso_family_glob "$name")"; then
            globs+=("$glob")
        else
            log "no version in ${name}; none of its product is pruned"
        fi
    done < <(required_iso_volids)

    # Pruning against an empty or partial keep list would remove ISOs the
    # templates do pin, so a parse that found nothing stops the run.
    ((${#keep[@]} > 0)) || die "no pinned ISO names found; refusing to prune"
    ((${#globs[@]} > 0)) || {
        log "no prunable product families"
        return 0
    }

    log "== prune"
    run_remote_or_local prune_isos \
        "$ISO_DIR" "$sample" "$PVE_CONFIG_DIR" "$DRY_RUN" "${#globs[@]}" \
        "${globs[@]}" "${keep[@]}"
}

main() {
    local -a templates=()
    local template failures=0

    while (($# > 0)); do
        case "$1" in
            --node)
                [[ -n "${2:-}" ]] || usage
                NODE="$2"
                shift 2
                ;;
            --dry-run)
                DRY_RUN=true
                shift
                ;;
            --prune)
                PRUNE=true
                shift
                ;;
            -h | --help) usage ;;
            -*) usage ;;
            *)
                templates+=("${1#proxmox/}")
                shift
                ;;
        esac
    done

    command -v curl >/dev/null 2>&1 || die "curl is required"
    ((${#templates[@]} > 0)) || mapfile -t templates < <(template_names)
    ((${#templates[@]} > 0)) || die "no templates found under ${TEMPLATES_DIR}"

    for template in "${templates[@]}"; do
        log "== ${template}"
        stage_template "$template" || failures=$((failures + 1))
    done

    ((failures == 0)) || die "${failures} template(s) not staged"

    # Only after a clean staging run: a template that failed to parse would
    # leave its ISO out of the keep list, and the prune would remove it.
    [[ "$PRUNE" == false ]] || prune_superseded_isos || die "prune failed"

    log "done"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    main "$@"
fi

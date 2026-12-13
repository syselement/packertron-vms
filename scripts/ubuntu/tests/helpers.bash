#!/usr/bin/env bash
#
# Setup shared by the Bats suites under scripts/ubuntu/tests/.
#
# Docs:
#   bats       https://bats-core.readthedocs.io/en/stable/writing-tests.html
#   README.md  ../README.md, the validation section
#
# Run: sourced by a suite as "load helpers"; not executed.

# The identity 03-customize-system.sh customizes an account under, pointed at
# a throwaway home. The real uid and group are used because the ownership
# checks the script makes have to be satisfiable without root.
#
# Call this from the test body rather than setup(): it must run after the
# suite has sourced the script, so the passthrough below wins over the real
# function.
use_target_user() {
    # Read by the script under test, not here.
    # shellcheck disable=SC2034
    TARGET_USER="$(id -un)"
    TARGET_HOME="${1:-$BATS_TEST_TMPDIR/home}"
    # shellcheck disable=SC2034
    TARGET_UID="$(id -u)"
    # shellcheck disable=SC2034
    TARGET_GROUP="$(id -gn)"
    mkdir -p "$TARGET_HOME"

    # Run the command here instead of under another account. A test that
    # needs to record or reject the call redefines this afterwards; defining
    # it by default keeps a test that never stubs it from reaching the real
    # sudo.
    # shellcheck disable=SC2329 # the tests call it, and the script under test
    run_as_target_user() { "$@"; }
}

# One page of the GitHub releases listing, as install_termix reads it.
#
# Each argument is one release, newest first. A bare "<tag>" carries the
# uploaded Linux Flatpak bundle; these may follow it, comma separated:
#
#   prerelease     mark the release a prerelease
#   no-bundle      carry no asset at all, as the SDK releases do
#   state=<s>      the asset's upload state, when it is not "uploaded"
#   digest=<hex>   add the asset's sha256 digest
termix_releases_json() {
    local bundle="termix_linux_flatpak.flatpak"
    local base="https://github.com/Termix-SSH/Termix/releases/download"
    local digest field prerelease separator="" spec state tag has_bundle
    local -a fields

    printf '[\n'
    for spec in "$@"; do
        IFS=',' read -r -a fields <<<"$spec"
        tag="${fields[0]}"
        state="uploaded"
        digest=""
        prerelease="false"
        has_bundle=true

        for field in "${fields[@]:1}"; do
            case "$field" in
                prerelease) prerelease="true" ;;
                no-bundle) has_bundle=false ;;
                state=*) state="${field#state=}" ;;
                digest=*) digest="${field#digest=}" ;;
                *)
                    printf 'unknown release field: %s\n' "$field" >&2
                    return 2
                    ;;
            esac
        done

        printf '%s  {\n' "$separator"
        printf '    "tag_name": "%s",\n    "draft": false,\n' "$tag"
        printf '    "prerelease": %s,\n' "$prerelease"
        if [[ "$has_bundle" == true ]]; then
            printf '    "assets": [\n      {\n'
            printf '        "name": "%s",\n        "state": "%s",\n' "$bundle" "$state"
            printf '        "browser_download_url": "%s/%s/%s"' "$base" "$tag" "$bundle"
            [[ -z "$digest" ]] || printf ',\n        "digest": "sha256:%s"' "$digest"
            printf '\n      }\n    ]\n'
        else
            printf '    "assets": []\n'
        fi
        printf '  }'
        separator=$',\n'
    done
    printf '\n]\n'
}

# One page of the GitHub releases listing, as install_obsidian reads it.
#
# Each argument is one release, newest first. A bare "<tag>" carries the amd64
# Debian package under the name upstream uses today; these may follow it,
# comma separated:
#
#   draft        mark the release a draft
#   prerelease   mark the release a prerelease
#   apk          carry only an Android .apk, as the mobile-only releases do
#   legacy       name the package obsidian-<version>-amd64.deb, the form
#                upstream used until 1.6.x
obsidian_releases_json() {
    local base="https://github.com/obsidianmd/obsidian-releases/releases/download"
    local draft field name prerelease separator="" spec tag version
    local -a fields

    printf '[\n'
    for spec in "$@"; do
        IFS=',' read -r -a fields <<<"$spec"
        tag="${fields[0]}"
        version="${tag#v}"
        draft="false"
        prerelease="false"
        name="obsidian_${version}_amd64.deb"

        for field in "${fields[@]:1}"; do
            case "$field" in
                draft) draft="true" ;;
                prerelease) prerelease="true" ;;
                apk) name="Obsidian-${version}.apk" ;;
                legacy) name="obsidian-${version}-amd64.deb" ;;
                *)
                    printf 'unknown release field: %s\n' "$field" >&2
                    return 2
                    ;;
            esac
        done

        printf '%s  {\n' "$separator"
        printf '    "tag_name": "%s",\n' "$tag"
        printf '    "draft": %s,\n    "prerelease": %s,\n' "$draft" "$prerelease"
        printf '    "assets": [\n      {\n'
        printf '        "name": "%s",\n' "$name"
        printf '        "browser_download_url": "%s/%s/%s",\n' "$base" "$tag" "$name"
        printf '        "digest": "sha256:test"\n'
        printf '      }\n    ]\n'
        printf '  }'
        separator=$',\n'
    done
    printf '\n]\n'
}

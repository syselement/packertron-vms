#!/usr/bin/env bash

# The OpenPGP signing keys this project trusts, and the check every
# repository key passes before it is installed. Shared by
# 02-provision-system.sh and 03-customize-system.sh so one trust decision
# covers both; 02 sources it directly and never needs 03. Depends on a die()
# helper from the sourcing script.
#
# Docs:
#   Debian wiki  https://wiki.debian.org/DebianRepository/UseThirdParty
#   README.md    ../README.md, how to update a fingerprint a vendor rotated
#
# Run: sourced, not executed.

# Every primary key in a keyring must match one of the fingerprints recorded
# here for its vendor. A vendor absent from this table is a hard failure, so a
# repository cannot be added without a trust decision being written down - the
# previous helper took the fingerprint as an optional argument, and every
# caller that omitted it silently accepted any key that happened to parse.
#
# Several fingerprints on one line are all accepted. That is what a vendor
# shipping more than one key needs - Sublime Text and Brave each ship three -
# and it is what makes a rotation a no-downtime change: add the new
# fingerprint beside the old one, then drop the old one once the vendor has
# stopped signing with it.
#
# Most of these vendors publish no fingerprint anywhere, so these were read
# from the keys they serve rather than from an upstream reference. That is
# weaker than a published fingerprint: it detects a key that changes, not a
# key that was already wrong. scripts/check-pins.sh compares the table with
# the keys the vendors serve every Monday, because a rotation nobody
# announces arrives with no other warning.
declare -grA OPENPGP_FINGERPRINTS=(
    ["azlux"]="98B824A5FA7D3A10FDB225B7CA548A0A0312D8E6"
    ["brave"]="DBF1A116C220B8C7164F98230686B78420038257 47D32A74E9A9E013A4B4926C68D513D36A73CD96 B2A3DCA350E67256740DF904DE4EC67BE4B0DCA0"
    ["claude-desktop"]="31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE"
    ["dbeaver"]="BDFB19F681514B43875D16FA132C13A8A330F403"
    ["docker"]="9DC858229FC7DD38854AE2D88D81803C0EBFCD88"
    ["github-cli"]="2C6106201985B60E6C7AC87323F3D4EA75716059 7F38BBB59D064DBCB3D84D725612B36462313325"
    ["hashicorp"]="D55C0D1AC78A8D8126CB631CFC9CA96ACA026560"
    ["helm"]="DDF78C3E6EBB2D2CC223C95C62BA89D07698DBC6"
    # Microsoft publishes these as two files rather than one keyring. BE1229CF
    # signs the repositories that already existed, including the VS Code one
    # 02 configures, and carries SHA1 signatures; F748182B replaced it for
    # newly-created repositories in spring 2025, so a release that refuses
    # SHA1 can still be supported. Both are current and documented upstream,
    # so both are accepted and whichever key the fetched file carries passes.
    ["microsoft"]="BC528686B50D79E339D3721CEB3E94ADBE1229CF AA86F75E427A19DD33346403EE4D7792F748182B"
    ["mkvtoolnix"]="D9199745B0545F2E8197062B0F92290A445B9007"
    ["mullvad"]="A1198702FC3E0A09A9AE5B75D5A1D4F266DE8DDF"
    ["opentofu-archive"]="E3E6E43D84CB852EADB0051D0C0AF313E5FD9F80"
    ["opentofu-repository"]="F4AF70F66EAC4337EEECC97407D3DFCD4C61499F"
    ["sublimetext"]="1EDDE2CDFC025D17F6DA9EC0ADAE6AD28A8F901A 1B64279675A4299DCFC70858CA464A9A222D23D0 EBC733B78AAB352DC773BF857FE2FA12CF6E38F2"
    ["syncthing"]="FBA2E162F2F44657B38F0309E5665F9BD5970C47"
    ["tailscale"]="2596A99EAAB33821893C0A79458CA832957F5868"
    ["typora"]="4AC441BE68B4ADAB7439FBF9BA300B7755AFCFAE"
)

# Where each key above is served, for scripts/check-pins.sh to re-read it. The
# provisioning scripts keep their own literal URL, because the request they
# make carries headers and retries this table cannot express; a Bats test
# asserts each URL here still appears in the script that fetches it, so the
# two cannot drift apart unnoticed.
#
# Tailscale serves one key per codename at the same path. They have been the
# same key, so @CODENAME@ is filled with any supported series to check it.
#
# shellcheck disable=SC2034 # read by scripts/check-pins.sh and openpgp.bats
declare -grA OPENPGP_KEY_URLS=(
    ["azlux"]="https://azlux.fr/repo.gpg"
    ["brave"]="https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg"
    ["claude-desktop"]="https://downloads.claude.ai/claude-desktop/key.asc"
    ["dbeaver"]="https://dbeaver.io/debs/dbeaver.gpg.key"
    ["docker"]="https://download.docker.com/linux/ubuntu/gpg"
    ["github-cli"]="https://cli.github.com/packages/githubcli-archive-keyring.gpg"
    ["hashicorp"]="https://apt.releases.hashicorp.com/gpg"
    ["helm"]="https://packages.buildkite.com/helm-linux/helm-debian/gpgkey"
    ["microsoft"]="https://packages.microsoft.com/keys/microsoft.asc"
    ["mkvtoolnix"]="https://mkvtoolnix.download/gpg-pub-moritzbunkus.gpg"
    ["mullvad"]="https://repository.mullvad.net/deb/mullvad-keyring.asc"
    ["opentofu-archive"]="https://get.opentofu.org/opentofu.gpg"
    ["opentofu-repository"]="https://packages.opentofu.org/opentofu/tofu/gpgkey"
    ["sublimetext"]="https://download.sublimetext.com/sublimehq-pub.gpg"
    ["syncthing"]="https://syncthing.net/release-key.gpg"
    ["tailscale"]="https://pkgs.tailscale.com/stable/ubuntu/@CODENAME@.noarmor.gpg"
    ["typora"]="https://downloads.typora.io/typora.gpg"
)

# Print every primary key fingerprint in a keyring, uppercased. A subkey has
# its own fpr line, so only the one directly after each pub line is taken.
openpgp_keyring_fingerprints() {
    local key_file="$1"

    gpg --batch --show-keys --with-colons "$key_file" 2>/dev/null |
        awk -F: '
            $1 == "pub" { primary = 1; next }
            $1 == "fpr" && primary { print toupper($10); primary = 0 }
        '
}

# Refuse a keyring unless every primary key in it is one of the fingerprints
# given. Checking all of them rather than the first is the point: a vendor
# keyring carries several keys across a rotation, and a key appended after the
# first would otherwise be able to sign the repository.
#
# Separate from the table lookup below so the comparison can be tested against
# keys generated on the spot, without the table needing to be writable.
openpgp_keyring_matches() {
    local key_file="$1"
    local description="$2"
    shift 2
    local expected fingerprint
    local -a fingerprints=()

    mapfile -t fingerprints < <(openpgp_keyring_fingerprints "$key_file")
    ((${#fingerprints[@]} > 0)) || die "invalid ${description} signing key"

    for fingerprint in "${fingerprints[@]}"; do
        for expected in "$@"; do
            [[ "$fingerprint" == "${expected^^}" ]] && continue 2
        done
        die "unexpected ${description} signing-key fingerprint: ${fingerprint}"
    done
}

# The check every repository key goes through: look the vendor up in the table
# and refuse outright when it is not there, so a repository added without a
# recorded trust decision fails instead of accepting whatever it is served.
validate_openpgp_keys() {
    local key_file="$1"
    local vendor="$2"
    local description="$3"
    local -a expected_fingerprints=()

    read -r -a expected_fingerprints <<<"${OPENPGP_FINGERPRINTS[$vendor]:-}"
    ((${#expected_fingerprints[@]} > 0)) ||
        die "no signing key pinned for ${vendor}; add one to lib/openpgp.sh"

    openpgp_keyring_matches "$key_file" "$description" "${expected_fingerprints[@]}"
}

dearmor_openpgp_key() {
    local source_file="$1"
    local destination_file="$2"
    local description="$3"

    gpg \
        --batch \
        --yes \
        --dearmor \
        --output "$destination_file" \
        "$source_file" || die "failed processing ${description} signing key"
}

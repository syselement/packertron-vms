#!/usr/bin/env bats

setup() {
  UBUNTU_DIR="$BATS_TEST_DIRNAME/.."
  LIBRARY="$UBUNTU_DIR/lib/openpgp.sh"

  die() {
    printf 'ERROR: %s\n' "$*" >&2
    exit 1
  }

  # shellcheck source=../lib/openpgp.sh
  source "$LIBRARY"
}

# Every vendor slug passed to validate_openpgp_keys anywhere, with backslash
# continuations joined first so a call split across lines is still seen.
validated_vendors() {
  sed -e ':a' -e '/\\$/{N;s/\\\n/ /;ba' -e '}' \
    "$UBUNTU_DIR/02-provision-system.sh" \
    "$UBUNTU_DIR/lib/custom-tools.sh" |
    grep -oE 'validate_openpgp_keys[[:space:]]+"[^"]*"[[:space:]]+[A-Za-z0-9_-]+' |
    awk '{ print $NF }' |
    sort -u
}

@test "every vendor a provisioning script validates is pinned in the table" {
  local vendor
  local -a missing=()

  while IFS= read -r vendor; do
    [[ -n "${OPENPGP_FINGERPRINTS[$vendor]:-}" ]] || missing+=("$vendor")
  done < <(validated_vendors)

  printf 'unpinned vendor: %s\n' "${missing[@]:-}"
  ((${#missing[@]} == 0))
}

@test "every pinned vendor is actually used, so the table carries no dead entries" {
  local vendor used
  local -a unused=()

  used="$(validated_vendors)"
  for vendor in "${!OPENPGP_FINGERPRINTS[@]}"; do
    grep -Fqx -- "$vendor" <<<"$used" || unused+=("$vendor")
  done

  printf 'unused pin: %s\n' "${unused[@]:-}"
  ((${#unused[@]} == 0))
}

@test "a vendor missing from the table is refused rather than trusted" {
  # The whole point of the table: the previous helper took the fingerprint as
  # an optional argument, so a repository added without one was trusted on
  # whatever key it was served. An unknown vendor now fails instead.
  local key="$BATS_TEST_TMPDIR/some.key"
  printf 'not an OpenPGP key\n' >"$key"

  run validate_openpgp_keys "$key" "vendor-nobody-pinned" "Nobody"

  [[ "$status" -ne 0 ]]
  [[ "$output" == *"no signing key pinned for vendor-nobody-pinned"* ]]
}

@test "every pinned fingerprint is 40 uppercase hex characters" {
  local vendor fingerprint
  local -a wrong=()

  for vendor in "${!OPENPGP_FINGERPRINTS[@]}"; do
    # shellcheck disable=SC2086 # one fingerprint per word is the point
    for fingerprint in ${OPENPGP_FINGERPRINTS[$vendor]}; do
      [[ "$fingerprint" =~ ^[0-9A-F]{40}$ ]] || wrong+=("${vendor}:${fingerprint}")
    done
  done

  printf 'malformed fingerprint: %s\n' "${wrong[@]:-}"
  ((${#wrong[@]} == 0))
}

@test "every pinned vendor records where its key is served" {
  local vendor
  local -a missing=()

  for vendor in "${!OPENPGP_FINGERPRINTS[@]}"; do
    [[ -n "${OPENPGP_KEY_URLS[$vendor]:-}" ]] || missing+=("$vendor")
  done

  printf 'no URL recorded: %s\n' "${missing[@]:-}"
  ((${#missing[@]} == 0))
}

@test "each recorded key URL still appears in the script that fetches it" {
  # The provisioning scripts keep their own literal URL, so this is what stops
  # the table and the fetch drifting apart: a vendor that moved its key would
  # otherwise leave check-pins.sh comparing a URL nothing uses.
  local vendor url prefix
  local -a stale=()

  for vendor in "${!OPENPGP_KEY_URLS[@]}"; do
    url="${OPENPGP_KEY_URLS[$vendor]}"
    # Only the part before the codename placeholder is a literal anywhere.
    prefix="${url%%@CODENAME@*}"
    prefix="${prefix%/}"
    grep -rqF -- "$prefix" \
      "$UBUNTU_DIR/02-provision-system.sh" \
      "$UBUNTU_DIR/lib/custom-tools.sh" ||
      stale+=("${vendor}: ${prefix}")
  done

  printf 'URL not found in any script: %s\n' "${stale[@]:-}"
  ((${#stale[@]} == 0))
}

@test "02 brings its own key trust and never reaches into 03" {
  # Some servers are provisioned only as far as 02, so 02 must not depend on
  # 03-customize-system.sh or lib/custom-tools.sh for anything.
  # A mention in a comment is fine; a source line is not.
  run grep -cE '^[[:space:]]*(\.|source)[[:space:]].*(custom-tools|03-customize-system)' \
    "$UBUNTU_DIR/02-provision-system.sh"
  [[ "$output" == "0" ]]

  # Sourcing 02 alone has to define the validator and the table, and must not
  # drag in a function that only 03 provides.
  run bash -c '
    set -Eeuo pipefail
    source "$1" >/dev/null 2>&1
    declare -F validate_openpgp_keys >/dev/null || { echo "validator missing"; exit 1; }
    [[ -n "${OPENPGP_FINGERPRINTS[docker]:-}" ]] || { echo "table missing"; exit 1; }
    ! declare -F ensure_sublime_text_repository >/dev/null || { echo "03 leaked in"; exit 1; }
    echo standalone
  ' _ "$UBUNTU_DIR/02-provision-system.sh"

  [[ "$status" -eq 0 ]]
  [[ "$output" == *"standalone"* ]]
}

@test "Microsoft pins both the pre-2025 key and the SHA1-free replacement" {
  # BE1229CF signs the repositories that already existed, including the VS
  # Code one 02 configures; F748182B replaced it for new repositories in
  # spring 2025. Both are current and documented at packages.microsoft.com.
  [[ "${OPENPGP_FINGERPRINTS[microsoft]}" == *"BC528686B50D79E339D3721CEB3E94ADBE1229CF"* ]]
  [[ "${OPENPGP_FINGERPRINTS[microsoft]}" == *"AA86F75E427A19DD33346403EE4D7792F748182B"* ]]
}

# The weekly drift check lives in scripts/check-pins.sh, which has no suite of
# its own: check-templates.sh discovers suites as scripts/*/tests. It is
# covered here because it reads this table and has to agree with the validator
# about what counts as trusted.
@test "a pinned key that is not currently served is not reported as drift" {
  # This is the bug the Microsoft pin exposed: comparing the pinned set with
  # the served set reported "behind" whenever more was pinned than served,
  # which is every rotation overlap, so the weekly issue would never clear.
  source "$BATS_TEST_DIRNAME/../../check-pins.sh"

  # Only the old key served, both pinned: a normal overlap, so nothing to do.
  run unpinned_served_keys microsoft "BC528686B50D79E339D3721CEB3E94ADBE1229CF"
  [[ "$output" == "" ]]

  # Only the new key served: equally fine.
  run unpinned_served_keys microsoft "AA86F75E427A19DD33346403EE4D7792F748182B"
  [[ "$output" == "" ]]

  # Both at once, as microsoft-rolling.asc may eventually carry them.
  run unpinned_served_keys microsoft \
    "BC528686B50D79E339D3721CEB3E94ADBE1229CF" \
    "AA86F75E427A19DD33346403EE4D7792F748182B"
  [[ "$output" == "" ]]
}

@test "a served key nothing pins is reported, whatever its case" {
  source "$BATS_TEST_DIRNAME/../../check-pins.sh"

  # msopentech is a real Microsoft key, but not one this project trusts.
  run unpinned_served_keys microsoft "52E16F86FEE04B979B07E28DB02C46DF417A0893"
  [[ "$output" == "52E16F86" ]]

  # gpg is asked for uppercase, but a lowercase fingerprint must not read as
  # an unknown key just because of its case.
  run unpinned_served_keys microsoft "bc528686b50d79e339d3721ceb3e94adbe1229cf"
  [[ "$output" == "" ]]

  # One known and one unknown: only the unknown one is reported.
  run unpinned_served_keys microsoft \
    "BC528686B50D79E339D3721CEB3E94ADBE1229CF" \
    "52E16F86FEE04B979B07E28DB02C46DF417A0893"
  [[ "$output" == "52E16F86" ]]
}

@test "a rotation overlap accepts both the old and the new key" {
  local gnupg_home="$BATS_TEST_TMPDIR/gnupg"
  local keyring="$BATS_TEST_TMPDIR/one.gpg"
  local name
  local -a fingerprints=()

  install -d -m 0700 "$gnupg_home"
  for name in old new; do
    gpg --batch --homedir "$gnupg_home" --passphrase '' \
      --quick-gen-key "${name} <${name}@example.invalid>" ed25519 sign never 2>/dev/null
  done
  gpg --batch --homedir "$gnupg_home" --export >"$keyring"
  gpgconf --homedir "$gnupg_home" --kill all 2>/dev/null || true
  mapfile -t fingerprints < <(openpgp_keyring_fingerprints "$keyring")

  # Both keys listed: the state during a rotation, and it must pass.
  run openpgp_keyring_matches "$keyring" "test" "${fingerprints[0]}" "${fingerprints[1]}"
  [[ "$status" -eq 0 ]]

  # Only the old one listed: the state before the new key is recorded, and it
  # must fail rather than accept the key nobody pinned.
  run openpgp_keyring_matches "$keyring" "test" "${fingerprints[0]}"
  [[ "$status" -ne 0 ]]
  [[ "$output" == *"unexpected test signing-key fingerprint: ${fingerprints[1]}"* ]]
}

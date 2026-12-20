#!/bin/sh
# Installs jig, Plenum's CLI, from this repository's releases.
#
#   curl -fsSL https://github.com/plenum-dev/cli/raw/main/install.sh | sh
#   curl -fsSL https://github.com/plenum-dev/cli/raw/main/install.sh | VERSION=v1 sh
#
# For this machine (macOS or Linux, arm64 or x86_64), into $BIN (default
# ~/.local/bin). The archive is checked against the release's SHA256SUMS and,
# where gh (logged in) or cosign is here, against its signed build
# provenance: built by this repository's release workflow, from a v* tag.
set -eu
REPO=plenum-dev/cli
BIN=${BIN:-$HOME/.local/bin}
VERSION=${VERSION:-latest}

os=$(uname -s | tr 'A-Z' 'a-z')
arch=$(uname -m)
case $os in darwin | linux) ;; *) echo "jig: no build for $os" >&2; exit 1 ;; esac
case $arch in x86_64 | amd64) arch=amd64 ;; aarch64 | arm64) arch=arm64 ;; *) echo "jig: no build for $arch" >&2; exit 1 ;; esac
case $VERSION in
latest) base=https://github.com/$REPO/releases/latest/download ;;
*) base=https://github.com/$REPO/releases/download/$VERSION ;;
esac
a=jig-$os-$arch.tar.gz

sha() { if command -v sha256sum >/dev/null 2>&1; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d' ' -f1; }
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
curl -fsSL -o "$tmp/$a" "$base/$a"
curl -fsSL -o "$tmp/SHA256SUMS" "$base/SHA256SUMS"
want=$(awk -v n="$a" '$2 == n {print $1}' "$tmp/SHA256SUMS")
got=$(sha "$tmp/$a")
[ -n "$want" ] && [ "$got" = "$want" ] || { echo "jig: $a does not match SHA256SUMS: not installed" >&2; exit 1; }

# The signed provenance (Sigstore, from GitHub's build attestation).
id='^https://github\.com/plenum-dev/cli/\.github/workflows/release\.yml@refs/tags/v'
if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
    gh attestation verify "$tmp/$a" -R "$REPO" --signer-workflow plenum-dev/cli/.github/workflows/release.yml >/dev/null ||
        { echo "jig: $a: signature does not verify: not installed" >&2; exit 1; }
    signed="signature verified (gh)"
elif command -v cosign >/dev/null 2>&1; then
    curl -fsSL -o "$tmp/attestation.sigstore.json" "$base/attestation.sigstore.json"
    cosign verify-blob-attestation --bundle "$tmp/attestation.sigstore.json" --new-bundle-format \
        --certificate-oidc-issuer https://token.actions.githubusercontent.com --certificate-identity-regexp "$id" \
        --type https://slsa.dev/provenance/v1 "$tmp/$a" >/dev/null 2>&1 ||
        { echo "jig: $a: signature does not verify: not installed" >&2; exit 1; }
    signed="signature verified (cosign)"
else
    signed="checksum checked; signature not checked here (needs gh logged in, or cosign): gh attestation verify $a -R $REPO"
fi

tar -xzf "$tmp/$a" -C "$tmp" jig
mkdir -p "$BIN"
# Beside it, then a rename: a running jig is never written over.
cp "$tmp/jig" "$BIN/.jig.new" && chmod 0755 "$BIN/.jig.new" && mv -f "$BIN/.jig.new" "$BIN/jig"
echo "$("$BIN/jig" --version) installed in $BIN; $signed"
case ":$PATH:" in *":$BIN:"*) ;; *) echo "note: add $BIN to PATH" >&2 ;; esac

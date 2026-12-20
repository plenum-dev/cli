# Plenum CLI

`jig` looks up Plenum's signed analysis of a package, tool or MCP server before you install it.

## Install

```
curl -fsSL https://github.com/plenum-dev/cli/raw/main/install.sh | sh
```

- macOS and Linux, Apple silicon / arm64 and Intel / x86_64; into `~/.local/bin` (`BIN=` to change).
- A given release: `curl -fsSL https://github.com/plenum-dev/cli/raw/main/install.sh | VERSION=v1 sh`.
- Run it again to update.

## Verify

Every archive is signed by this repository's release workflow (a GitHub build attestation, Sigstore):

```
gh attestation verify jig-darwin-arm64.tar.gz -R plenum-dev/cli
```

The installer checks the checksum always, and the signature when `gh` (logged in) or `cosign` is on the machine.

## Use

```
jig redis              # the verdict for the best match on this platform
jig stats              # what has been analysed
jig --version
```

jig asks the Plenum report API (`PLENUM_HUB`) and checks every report's signature itself.

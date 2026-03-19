# Workstation Setup

Bootstrap script for personal workstation provisioning. Fetches SSH keys from 1Password, clones a private configuration repo, and runs provisioning.

## Prerequisites

- macOS
- [1Password CLI](https://developer.1password.com/docs/cli) (`op`) installed and signed in

## Usage

```bash
curl -fsSL https://raw.githubusercontent.com/ximera239/setup/main/bootstrap.sh | sh
```

Re-run the same command to pull updates — the script is idempotent.

## What it does

1. Reads SSH key from 1Password (vault: `Provisioning`)
2. Configures `~/.ssh/config` with a `Host personal-github` entry
3. Clones (or updates) the private configuration repo to `~/.devkit/private-setup/`
4. Hands off to `provision.sh` in the private repo

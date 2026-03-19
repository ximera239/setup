#!/usr/bin/env bash
set -euo pipefail

# --- Config ---
VAULT="Provisioning"
ITEM="provisioning-ximera239-github"
KEY_PATH="$HOME/.ssh/personal-github"
SSH_HOST="personal-github"
PRIVATE_REPO="ximera239/private-setup"
DEVKIT_DIR="$HOME/.devkit"
REPO_DIR="$DEVKIT_DIR/private-setup"

# --- Helpers ---
info() { printf '==> %s\n' "$*"; }
fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

# --- 1. Prerequisites ---
command -v op  >/dev/null || fail "1Password CLI (op) not found. Install: https://developer.1password.com/docs/cli"
command -v git >/dev/null || fail "git not found"
op item get "$ITEM" --vault "$VAULT" --fields label=key_type > /dev/null 2>&1 \
  || fail "Cannot access 1Password. Ensure op is signed in and vault '$VAULT' contains '$ITEM'."

# --- 2. Fetch SSH key from 1Password ---
info "Fetching SSH key from 1Password..."
mkdir -p "$HOME/.ssh"
op read "op://$VAULT/$ITEM/private_key" > "$KEY_PATH"
op read "op://$VAULT/$ITEM/public_key"  > "${KEY_PATH}.pub"
chmod 600 "$KEY_PATH"
chmod 644 "${KEY_PATH}.pub"

# --- 3. Configure SSH host (idempotent via markers) ---
info "Configuring SSH host '$SSH_HOST'..."
MARKER_BEGIN="# --- BEGIN devkit-managed: $SSH_HOST ---"
MARKER_END="# --- END devkit-managed: $SSH_HOST ---"
SSH_BLOCK="$MARKER_BEGIN
Host $SSH_HOST
  HostName github.com
  User git
  IdentityFile $KEY_PATH
  IdentitiesOnly yes
$MARKER_END"

SSH_CONFIG="$HOME/.ssh/config"
touch "$SSH_CONFIG"
chmod 600 "$SSH_CONFIG"

if grep -qF "$MARKER_BEGIN" "$SSH_CONFIG"; then
  # Remove existing block (between markers, inclusive) and re-add
  tmp=$(mktemp)
  begin_line=$(grep -nF "$MARKER_BEGIN" "$SSH_CONFIG" | head -1 | cut -d: -f1)
  end_line=$(grep -nF "$MARKER_END" "$SSH_CONFIG" | head -1 | cut -d: -f1)
  sed "${begin_line},${end_line}d" "$SSH_CONFIG" > "$tmp"
  mv "$tmp" "$SSH_CONFIG"
  chmod 600 "$SSH_CONFIG"
fi
# Append block (works for both fresh add and update)
printf '\n%s\n' "$SSH_BLOCK" >> "$SSH_CONFIG"
info "SSH host '$SSH_HOST' configured."

# --- 4. Clone or update private-setup ---
mkdir -p "$DEVKIT_DIR"
if [ -d "$REPO_DIR/.git" ]; then
  info "Updating private-setup..."
  git -C "$REPO_DIR" pull --ff-only
else
  info "Cloning private-setup..."
  git clone "git@${SSH_HOST}:${PRIVATE_REPO}.git" "$REPO_DIR"
fi

# --- 5. Hand off ---
if [ -x "$REPO_DIR/provision.sh" ]; then
  info "Running provisioning..."
  exec "$REPO_DIR/provision.sh"
else
  info "No provision.sh found or not executable. Clone complete."
fi

#!/usr/bin/env bash
# Creates the key that signs the updates of the Windows app and the AppImage
# (ADR-0090). Run by the owner, once (make update-keygen):
#
#   update-keygen.sh <key file>
#
# - writes the private key to <key file>, readable by the owner only;
# - creates the GitHub environment `update-signing`, which only tags `v*` may
#   use, and stores the key there as the secret UPDATE_SIGNING_KEY;
# - adds the public key to app/lib/update/update_keys.dart, to be committed.
#
# Never shows the private key. When a step fails, the new key is deleted, as
# nothing uses it yet. Needs openssl and a logged-in gh.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
key="${1:?usage: update-keygen.sh <key file>}"
keys="${UPDATE_KEYS_FILE:-$ROOT/app/lib/update/update_keys.dart}"
environment=update-signing

if [ -e "$key" ]; then
  echo "error: $key already exists; to change the key, see docs/development/releases.md" >&2
  exit 1
fi
for tool in openssl gh; do
  command -v "$tool" >/dev/null || { echo "error: $tool not found" >&2; exit 1; }
done
gh auth status >/dev/null
repo="$(gh repo view --json nameWithOwner --jq .nameWithOwner)"

umask 077
mkdir -p "$(dirname "$key")"
trap 'rm -f "$key"; echo "error: no key was set up" >&2' ERR
openssl genpkey -algorithm ed25519 -out "$key"
public="$(openssl pkey -in "$key" -pubout -outform DER | tail -c 32 | base64 -w 0)"

echo '{"deployment_branch_policy":{"protected_branches":false,"custom_branch_policies":true}}' |
  gh api --method PUT "repos/$repo/environments/$environment" --input - >/dev/null
policies="repos/$repo/environments/$environment/deployment-branch-policies"
allowed="$(gh api "$policies" --jq '.branch_policies[] | .type + " " + .name')"
if [ -z "$allowed" ]; then
  gh api --method POST "$policies" -f 'name=v*' -f type=tag >/dev/null
elif [ "$allowed" != 'tag v*' ]; then
  echo "error: the environment $environment allows more than the tags v*: $allowed" >&2
  false
fi
gh secret set UPDATE_SIGNING_KEY --env "$environment" <"$key"

if grep -q '^const updateKeys = <String>\[\];$' "$keys"; then
  sed -i "s|^const updateKeys = <String>\[\];\$|const updateKeys = <String>['$public'];|" "$keys"
else
  # A second key while the key is being changed; dart format wraps the list.
  sed -i "/^const updateKeys/,/;/ s|,\{0,1\}\]\{0,1\};\$|, '$public'];|" "$keys"
fi
grep -qF "'$public'" "$keys"
trap - ERR

echo
echo "Private key: $key"
echo "Public key:  $public (added to ${keys#"$ROOT/"}: commit it)"
echo "The secret UPDATE_SIGNING_KEY of the environment $environment is set."
echo
echo "Back up the private key now, e.g. in a password manager. Without it, installed"
echo "Windows and AppImage apps cannot update themselves any more."

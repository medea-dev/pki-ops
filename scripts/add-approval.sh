#!/usr/bin/env bash
# Add an approval to a CloudHSM token file on the session host.
# Usage: add-approval.sh <token file> <username> <admin|crypto-user> '<approval>'
#        add-approval.sh --registration <token file> '<approval>'
set -euo pipefail

usage() {
  sed -n '3,4p' "$0" | sed 's/^# //' >&2
  exit 1
}

tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT

if [ "${1:-}" = --registration ]; then
  [ $# -eq 3 ] || usage
  file=$2
  jq --arg sig "$3" '.tokens[0].signed = $sig' "$file" > "$tmp"
else
  [ $# -eq 4 ] || usage
  file=$1
  case "$3" in admin|crypto-user) ;; *) usage ;; esac
  jq --arg user "$2" --arg role "$3" --arg sig "$4" \
    '.signatures += [{"username": $user, "role": $role, "signature": $sig}]' "$file" > "$tmp"
fi
cat "$tmp" > "$file"
echo "Added the approval to $file."

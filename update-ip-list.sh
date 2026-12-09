#!/usr/bin/env bash
# Appends entries to ip-list.txt in the pan-edl-iplist GitHub repo via the
# Contents API (fetches the existing list, adds the new lines, pushes the result).
#
# Examples:
#   export GITHUB_TOKEN="github_pat_xxxx"
#   ./update-ip-list.sh -f new-ip-list.txt
#   ./update-ip-list.sh -l "198.51.100.10" -l "203.0.113.0/24"
set -euo pipefail

OWNER="iwdemo2019-ui"
REPO="pan-edl-iplist"
FILE="ip-list.txt"
TOKEN="${GITHUB_TOKEN:-}"
LOCAL_FILE=""
LINES=()

usage() {
  cat <<EOF
Usage:
  $0 -f <local-file>
  $0 -l "<ip-or-cidr>" [-l "<ip-or-cidr>" ...]

Options:
  -o OWNER   GitHub owner (default: $OWNER)
  -r REPO    GitHub repo (default: $REPO)
  -p PATH    File path in repo (default: $FILE)
  -t TOKEN   GitHub token (default: \$GITHUB_TOKEN env var)
  -f FILE    Local file with lines to append
  -l LINE    Add one line to append (repeatable)
EOF
  exit 1
}

while getopts "o:r:p:t:f:l:h" opt; do
  case $opt in
    o) OWNER="$OPTARG" ;;
    r) REPO="$OPTARG" ;;
    p) FILE="$OPTARG" ;;
    t) TOKEN="$OPTARG" ;;
    f) LOCAL_FILE="$OPTARG" ;;
    l) LINES+=("$OPTARG") ;;
    h|*) usage ;;
  esac
done

if [ -z "$TOKEN" ]; then
  echo "No GitHub token provided. Set GITHUB_TOKEN or pass -t." >&2
  exit 1
fi

if [ -n "$LOCAL_FILE" ]; then
  NEW_CONTENT=$(cat "$LOCAL_FILE")
elif [ "${#LINES[@]}" -gt 0 ]; then
  NEW_CONTENT=$(printf '%s\n' "${LINES[@]}")
else
  echo "Provide -f <local-file> or one or more -l <line>." >&2
  exit 1
fi

CURRENT=$(curl -s -H "Authorization: Bearer $TOKEN" \
  -H "Accept: application/vnd.github+json" \
  "https://api.github.com/repos/$OWNER/$REPO/contents/$FILE")

SHA=$(echo "$CURRENT" | jq -r .sha)
EXISTING_CONTENT=$(echo "$CURRENT" | jq -r .content | tr -d '\n' | base64 -d)

if [ -n "$EXISTING_CONTENT" ]; then
  FULL_CONTENT=$(printf '%s\n%s\n' "$EXISTING_CONTENT" "$NEW_CONTENT")
else
  FULL_CONTENT=$(printf '%s\n' "$NEW_CONTENT")
fi

CONTENT_B64=$(printf '%s' "$FULL_CONTENT" | base64 -w0)

RESULT=$(curl -s -X PUT \
  -H "Authorization: Bearer $TOKEN" \
  -H "Accept: application/vnd.github+json" \
  "https://api.github.com/repos/$OWNER/$REPO/contents/$FILE" \
  -d "{\"message\":\"Append to IP list\",\"content\":\"$CONTENT_B64\",\"sha\":\"$SHA\"}")

echo "$RESULT" | jq -r '.commit.sha // .message'

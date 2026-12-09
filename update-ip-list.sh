#!/usr/bin/env bash
# Updates ip-list.txt in the pan-edl-iplist GitHub repo via the Contents API.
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
  -f FILE    Local file to read new content from
  -l LINE    Add one line of content (repeatable)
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
  CONTENT=$(cat "$LOCAL_FILE")
elif [ "${#LINES[@]}" -gt 0 ]; then
  CONTENT=$(printf '%s\n' "${LINES[@]}")
else
  echo "Provide -f <local-file> or one or more -l <line>." >&2
  exit 1
fi

SHA=$(curl -s -H "Authorization: Bearer $TOKEN" \
  "https://api.github.com/repos/$OWNER/$REPO/contents/$FILE" | jq -r .sha)

CONTENT_B64=$(printf '%s\n' "$CONTENT" | base64 -w0)

RESULT=$(curl -s -X PUT \
  -H "Authorization: Bearer $TOKEN" \
  -H "Accept: application/vnd.github+json" \
  "https://api.github.com/repos/$OWNER/$REPO/contents/$FILE" \
  -d "{\"message\":\"Update IP list\",\"content\":\"$CONTENT_B64\",\"sha\":\"$SHA\"}")

echo "$RESULT" | jq -r '.commit.sha // .message'

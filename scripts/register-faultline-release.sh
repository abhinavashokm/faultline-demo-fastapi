#!/usr/bin/env bash
set +x
set -euo pipefail

if [[ $# -ne 1 || -z $1 ]]; then
    printf 'Usage: %s <release-version>\n' "${0##*/}" >&2
    exit 1
fi

for tool in git curl python3 dirname; do
    if ! command -v "$tool" >/dev/null; then
        printf 'Required tool missing: %s\n' "$tool" >&2
        exit 1
    fi
done

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
commit_sha=$(git -C "$repo_dir" rev-parse --verify HEAD)
payload=$(python3 -c 'import json, sys; print(json.dumps({"version": sys.argv[1], "commit_sha": sys.argv[2]}))' "$1" "$commit_sha")

if [[ -z ${FAULTLINE_RELEASE_TOKEN:-} && -t 0 ]]; then
    printf 'Faultline release key: ' >&2
    IFS= read -rs FAULTLINE_RELEASE_TOKEN || FAULTLINE_RELEASE_TOKEN=
    printf '\n' >&2
fi
if [[ -z ${FAULTLINE_RELEASE_TOKEN:-} ]]; then
    printf 'A Faultline release key is required. Set FAULTLINE_RELEASE_TOKEN or run from an interactive terminal.\n' >&2
    exit 1
fi
if [[ $FAULTLINE_RELEASE_TOKEN == *$'\r'* || $FAULTLINE_RELEASE_TOKEN == *$'\n'* ]]; then
    printf 'FAULTLINE_RELEASE_TOKEN must be a single line.\n' >&2
    exit 1
fi

base_url=${FAULTLINE_BASE_URL:-http://localhost:8010}
release_url="${base_url%/}/api/v1/projects/be9c6151-f413-4c79-8745-0697879672ef/releases"

if ! response=$(curl --disable --silent --show-error --proto '=http,https' \
    --request POST --header 'Content-Type: application/json' --header @- \
    --data-binary "$payload" --write-out $'\n%{http_code}' -- "$release_url" \
    <<< "Authorization: Bearer $FAULTLINE_RELEASE_TOKEN"); then
    printf 'Could not complete the request to the Faultline Control Plane.\n' >&2
    exit 1
fi

status=${response##*$'\n'}
body=${response%$'\n'*}
printf 'HTTP %s\n%s\n' "$status" "$body"
case "$status" in
    200|201) exit 0 ;;
    *) exit 1 ;;
esac

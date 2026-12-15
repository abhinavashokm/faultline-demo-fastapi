#!/usr/bin/env bash
set +x
set -euo pipefail

if [[ $# -gt 1 ]]; then
    printf 'Usage: %s [release-version]\n' "${0##*/}" >&2
    exit 1
fi

for tool in git curl python3 dirname; do
    if ! command -v "$tool" >/dev/null; then
        printf 'Required tool missing: %s\n' "$tool" >&2
        exit 1
    fi
done

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

read_dotenv() {
    [[ -f $repo_dir/.env ]] || return 0
    python3 - "$repo_dir/.env" "$1" <<'PY'
import re
import sys

key = re.escape(sys.argv[2])
setting = re.compile(rf"\s*(?:export\s+)?{key}\s*=\s*(.*?)\s*")
value = ""
with open(sys.argv[1], encoding="utf-8-sig") as dotenv:
    for line in dotenv:
        match = setting.fullmatch(line)
        if match:
            raw = match[1]
            if raw[:1] in ("'", '"'):
                quoted, closing_quote, _ = raw[1:].partition(raw[0])
                value = quoted if closing_quote else ""
            else:
                value = re.split(r"\s+#", raw, maxsplit=1)[0]
print(value)
PY
}

version=${1:-${FAULTLINE_RELEASE_VERSION:-}}
if [[ -z $version ]]; then
    version=$(read_dotenv FAULTLINE_RELEASE_VERSION)
fi
if [[ -z $version ]]; then
    printf 'Pass a release version or set FAULTLINE_RELEASE_VERSION in the environment or the demo repo’s .env.\n' >&2
    exit 1
fi

commit_sha=$(git -C "$repo_dir" rev-parse --verify HEAD)
payload=$(python3 -c 'import json, sys; print(json.dumps({"version": sys.argv[1], "commit_sha": sys.argv[2]}))' "$version" "$commit_sha")

if [[ -z ${FAULTLINE_RELEASE_TOKEN:-} ]]; then
    FAULTLINE_RELEASE_TOKEN=$(read_dotenv FAULTLINE_RELEASE_TOKEN)
fi

if [[ -z ${FAULTLINE_RELEASE_TOKEN:-} && -t 0 ]]; then
    printf 'Faultline release key: ' >&2
    IFS= read -rs FAULTLINE_RELEASE_TOKEN || FAULTLINE_RELEASE_TOKEN=
    printf '\n' >&2
fi
if [[ -z ${FAULTLINE_RELEASE_TOKEN:-} ]]; then
    printf 'Set FAULTLINE_RELEASE_TOKEN in the environment or the demo repo’s .env, or run from an interactive terminal.\n' >&2
    exit 1
fi
if [[ $FAULTLINE_RELEASE_TOKEN == *$'\r'* || $FAULTLINE_RELEASE_TOKEN == *$'\n'* ]]; then
    printf 'FAULTLINE_RELEASE_TOKEN must be a single line.\n' >&2
    exit 1
fi

base_url=${FAULTLINE_BASE_URL:-http://localhost:8010}
release_url="${base_url%/}/api/v1/projects/0781147e-e47f-4fc8-928b-968e0edc9fae/releases"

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

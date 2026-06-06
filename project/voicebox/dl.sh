#!/usr/bin/env bash
# Generic resume-until-complete downloader for the Fortinet-inspected network.
# Usage: dl.sh <url> <out>
# Survives mid-transfer drops by resuming with curl -C - over HTTP/1.1.
set -u
url="$1"; out="$2"
mkdir -p "$(dirname "$out")"

get_len() {
  curl -sIL --http1.1 --connect-timeout 30 "$1" 2>/dev/null \
    | tr -d '\r' | awk 'tolower($1)=="content-length:"{v=$2} END{print v+0}'
}

expected="$(get_len "$url")"
echo "=== $out  expected=${expected} bytes ==="
attempt=0
while :; do
  attempt=$((attempt+1))
  have=0; [ -f "$out" ] && have=$(stat -c %s "$out" 2>/dev/null || echo 0)
  if [ "${expected:-0}" -gt 0 ] && [ "$have" -ge "$expected" ]; then
    echo "COMPLETE $out ($have/$expected)"; break
  fi
  echo "attempt $attempt: have $have / ${expected:-?} -> resuming"
  curl -L -C - --http1.1 --connect-timeout 30 --max-time 2400 \
       --retry 5 --retry-delay 3 --retry-all-errors -o "$out" "$url"
  echo "curl rc=$?"
  if [ "${expected:-0}" -le 0 ]; then
    # no content-length (some CDNs on HEAD): trust a full file after a clean pass
    [ -s "$out" ] && { echo "DONE(no-len) $out size=$(stat -c %s "$out")"; break; }
  fi
  [ "$attempt" -ge 200 ] && { echo "GIVE UP $out"; exit 2; }
  sleep 2
done

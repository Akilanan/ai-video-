#!/usr/bin/env bash
# Resume-until-complete download of the torch cu121 trio.
# Survives mid-transfer drops from SSL-inspecting firewalls by resuming with curl -C -.
set -u
cd "$(dirname "$0")"
mkdir -p wheels
BASE="https://download.pytorch.org/whl/cu121"
FILES=(
  "torch-2.1.2%2Bcu121-cp310-cp310-win_amd64.whl"
  "torchvision-0.16.2%2Bcu121-cp310-cp310-win_amd64.whl"
  "torchaudio-2.1.2%2Bcu121-cp310-cp310-win_amd64.whl"
)

get_len() {
  curl -sI -L --connect-timeout 30 "$1" 2>/dev/null \
    | tr -d '\r' | awk 'tolower($1)=="content-length:"{v=$2} END{print v+0}'
}

for f in "${FILES[@]}"; do
  url="$BASE/$f"
  # local filename: undo %2B -> +
  out="wheels/$(printf '%s' "$f" | sed 's/%2B/+/g')"
  expected="$(get_len "$url")"
  echo "=== $out  expected=$expected bytes ==="
  if [ "${expected:-0}" -le 0 ]; then echo "WARN: could not read content-length, will rely on curl completion"; fi
  attempt=0
  while :; do
    attempt=$((attempt+1))
    have=0; [ -f "$out" ] && have=$(stat -c %s "$out" 2>/dev/null || echo 0)
    if [ "${expected:-0}" -gt 0 ] && [ "$have" -ge "$expected" ]; then
      echo "COMPLETE $out ($have/$expected)"; break
    fi
    echo "attempt $attempt: have $have / ${expected:-?}  -> resuming"
    curl -L -C - --http1.1 --connect-timeout 30 --max-time 2400 \
         --retry 5 --retry-delay 3 --retry-all-errors \
         -o "$out" "$url"
    rc=$?
    echo "curl rc=$rc"
    # if no content-length known, trust a clean curl exit
    if [ "${expected:-0}" -le 0 ] && [ "$rc" -eq 0 ]; then echo "COMPLETE(no-len) $out"; break; fi
    if [ "$attempt" -ge 300 ]; then echo "GIVE UP on $out after $attempt attempts"; exit 2; fi
    sleep 2
  done
done
echo "ALL_WHEELS_DONE"
ls -la wheels

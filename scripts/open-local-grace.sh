#!/usr/bin/env bash
set -euo pipefail

k=(kubectl --context "${GRACE_PROFILE:?Run the Minikube setup in section 7.1 first}" -n grace)
port=8090
while (: >"/dev/tcp/127.0.0.1/$port") 2>/dev/null; do
  port=$((port + 1))
done
url="http://127.0.0.1:$port"
"${k[@]}" set env deployment/app "APP_ORIGINS=$url,http://localhost:$port"
"${k[@]}" rollout status deployment/app --timeout=5m

log=$(mktemp)
"${k[@]}" port-forward --address=127.0.0.1 svc/app "$port:80" >"$log" 2>&1 &
forward=$!
cleanup() {
  kill "$forward" 2>/dev/null || true
  rm -f "$log"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

for ((i=0; i<30; i++)); do
  if ! kill -0 "$forward" 2>/dev/null; then cat "$log" >&2; exit 1; fi
  if grep -Fq "Forwarding from 127.0.0.1:$port " "$log" &&
     curl --noproxy '*' -fsS --max-time 2 "$url/health/ready" >/dev/null 2>&1; then
    printf 'Grace: %s\nSign up: learner@example.test (code 123456)\nPress Ctrl+C to stop forwarding.\n' "$url"
    if [[ $(uname -s) == Darwin ]]; then
      open "$url" || true
    elif [[ -n ${DISPLAY:-}${WAYLAND_DISPLAY:-} ]] && command -v xdg-open >/dev/null; then
      xdg-open "$url" >/dev/null 2>&1 &
    fi
    wait "$forward"
    exit
  fi
  sleep 1
done
cat "$log" >&2
echo "Grace did not become ready at $url." >&2
exit 1

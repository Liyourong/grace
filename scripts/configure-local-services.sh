#!/usr/bin/env bash
# Enable real verification email and AI in the local Minikube profile.
set +x
set -euo pipefail
if (( $# > 1 )); then
  echo "Usage: bash scripts/configure-local-services.sh [credentials-file | --deploy-function]" >&2
  exit 2
fi
k=(kubectl --context "${GRACE_PROFILE:?Use the Minikube terminal from section 7.1}" -n grace)
"${k[@]}" get deployment/app >/dev/null

if [[ ${1:-} == --deploy-function ]]; then
  command -v doctl >/dev/null || { echo "Install doctl and connect your Functions namespace first." >&2; exit 1; }
  read -r -p "Verified SendGrid sender email: " sender
  read -rs -p "SendGrid API key (Mail Send): " mail_key; echo
  [[ -n $sender && -n $mail_key ]] || { echo "The sender and Mail Send key are required." >&2; exit 1; }
  read -rs -p "OpenAI API key for your Function: " openai_key; echo
  [[ -n $openai_key ]] || { echo "The Function needs an OpenAI API key." >&2; exit 1; }
  token=$(openssl rand -hex 32)
  umask 077
  function_env=$(mktemp)
  trap 'rm -f "$function_env"' EXIT
  printf '%s\n' "OPENAI_API_KEY=$openai_key" "GRACE_EXPLAIN_TOKEN=$token" >"$function_env"
  doctl serverless deploy functions --env "$function_env"
  rm -f "$function_env"
  unset openai_key
  url=$(doctl serverless functions get grace/explain-answer --url)
else
  file=${1:-"$HOME/Downloads/grace-services.txt"}
  [[ -f "$file" && -r "$file" ]] || { echo "Cannot read the team's credentials file: $file" >&2; exit 1; }
  sender='' mail_key='' url='' token=''
  while IFS= read -r line || [[ -n $line ]]; do
    line=${line%$'\r'}
    case "$line" in
      ''|'#'*) continue ;;
      SENDGRID_FROM_EMAIL=*) sender=${line#*=} ;;
      SENDGRID_API_KEY=*) mail_key=${line#*=} ;;
      GRACE_EXPLAIN_URL=*) url=${line#*=} ;;
      GRACE_EXPLAIN_TOKEN=*) token=${line#*=} ;;
      *) echo "Unexpected entry in the credentials file. Use the four settings in section 7.4." >&2; exit 1 ;;
    esac
  done < "$file"
  [[ -n $sender && -n $mail_key && -n $url && -n $token ]] || { echo "The credentials file needs all four settings in section 7.4." >&2; exit 1; }
fi
[[ $url == https://?* && $url != *[[:space:]]* ]] || { echo "Expected an HTTPS Function URL." >&2; exit 1; }

printf '%s\n' "SENDGRID_FROM_EMAIL=$sender" "SENDGRID_API_KEY=$mail_key" \
  "GRACE_EXPLAIN_URL=$url" "GRACE_EXPLAIN_TOKEN=$token" |
  "${k[@]}" create secret generic grace-local-services --from-env-file=/dev/stdin --dry-run=client -o yaml |
  "${k[@]}" apply --server-side --field-manager=grace-local-setup -f -
"${k[@]}" apply -k k8s/minikube
"${k[@]}" rollout restart deployment/app
"${k[@]}" rollout status deployment/app --timeout=5m

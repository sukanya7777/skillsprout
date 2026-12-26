#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${AWS_PROFILE:?Select a named AWS profile}"
: "${EXPECTED_ACCOUNT:?Specify the intended AWS account ID}"
[[ "$AWS_PROFILE" != default ]] || exit 1
export AWS_REGION="${AWS_REGION:-ap-south-1}"
export AWS_DEFAULT_REGION="$AWS_REGION"
export AWS_PAGER=""
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN
[[ "$(aws sts get-caller-identity --query Account --output text)" == "$EXPECTED_ACCOUNT" ]] || { echo "Account mismatch"; exit 1; }
if [[ ${1:-} == --set-key ]]; then
  read -rs -p "Indus API key (hidden): " key
  echo
  [[ -n "$key" ]] || exit 1
  printf '%s' "$key" | aws ssm put-parameter --name /skillsprout/sarvam --type SecureString --value file:///dev/stdin --overwrite >/dev/null
  unset key
fi
[[ "$(aws ssm get-parameter --name /skillsprout/sarvam --query Parameter.Type --output text)" == SecureString ]] || exit 1
temp=$(mktemp)
trap 'rm -f "$temp"' EXIT
node infra/template.mjs > "$temp"
aws cloudformation deploy --template-file "$temp" --stack-name skillsprout-beta --capabilities CAPABILITY_IAM --no-fail-on-empty-changeset
url=$(aws cloudformation describe-stacks --stack-name skillsprout-beta --query 'Stacks[0].Outputs[0].OutputValue' --output text)
echo "${url%/}"

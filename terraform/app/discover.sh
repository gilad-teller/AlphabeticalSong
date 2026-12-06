#!/usr/bin/env bash
set -euo pipefail

REGION="${AWS_REGION:-il-central-1}"
API_ID="yo8y1bmyu1"
API_ROOT_ID="t34h70qcs5"
BUCKET="alphabeticalsong.tellerapps.net"
LAMBDA="GetRandomAlphabeticalSong"
HOSTED_ZONE_ID="ZTTCUX2FBL3LG"
OUT="${1:-discovery}"
DETAIL="$OUT/detail"
mkdir -p "$DETAIL"

aws sts get-caller-identity > "$OUT/caller-identity.json"
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
LAMBDA_ROLE_ARN="$(aws lambda get-function-configuration --function-name "$LAMBDA" --region "$REGION" --query Role --output text)"
LAMBDA_ROLE="${LAMBDA_ROLE_ARN##*/}"
LAMBDA_POLICY_ARN="$(aws iam list-attached-role-policies --role-name "$LAMBDA_ROLE" --query 'AttachedPolicies[0].PolicyArn' --output text)"
LAMBDA_POLICY_VERSION="$(aws iam get-policy --policy-arn "$LAMBDA_POLICY_ARN" --query 'Policy.DefaultVersionId' --output text)"
aws s3api list-buckets > "$OUT/s3-buckets.json"
aws lambda list-functions --region "$REGION" > "$OUT/lambda-functions.json"
aws iam list-roles > "$OUT/iam-roles.json"
aws route53 list-hosted-zones > "$OUT/route53-zones.json"
aws cloudfront list-distributions > "$OUT/cloudfront-distributions.json"
aws apigateway get-rest-api --rest-api-id "$API_ID" --region "$REGION" > "$OUT/api.json"
aws apigateway get-resources --rest-api-id "$API_ID" --region "$REGION" > "$OUT/api-resources.json"
aws apigateway get-stages --rest-api-id "$API_ID" --region "$REGION" > "$OUT/api-stages.json"
aws apigateway get-deployments --rest-api-id "$API_ID" --region "$REGION" > "$OUT/api-deployments.json"
aws apigateway get-authorizers --rest-api-id "$API_ID" --region "$REGION" > "$OUT/api-authorizers.json"
aws apigateway get-gateway-responses --rest-api-id "$API_ID" --region "$REGION" > "$DETAIL/api-gateway-responses.json"
aws apigateway get-export --rest-api-id "$API_ID" --stage-name prod --export-type swagger --parameters extensions=integrations --region "$REGION" "$DETAIL/api-swagger.json" > /dev/null
aws apigateway get-method --rest-api-id "$API_ID" --resource-id "$API_ROOT_ID" --http-method GET --region "$REGION" > "$DETAIL/api-get-method.json"
aws apigateway get-integration --rest-api-id "$API_ID" --resource-id "$API_ROOT_ID" --http-method GET --region "$REGION" > "$DETAIL/api-get-integration.json"
aws apigateway get-method --rest-api-id "$API_ID" --resource-id "$API_ROOT_ID" --http-method OPTIONS --region "$REGION" > "$DETAIL/api-options-method.json"
aws apigateway get-integration --rest-api-id "$API_ID" --resource-id "$API_ROOT_ID" --http-method OPTIONS --region "$REGION" > "$DETAIL/api-options-integration.json"

# Scope detailed inspection to resources identified by the site and API.
aws s3api get-bucket-location --bucket "$BUCKET" > "$DETAIL/bucket-location.json"
aws s3api get-bucket-website --bucket "$BUCKET" > "$DETAIL/bucket-website.json"
aws s3api get-bucket-policy --bucket "$BUCKET" > "$DETAIL/bucket-policy.json"
aws s3api get-public-access-block --bucket "$BUCKET" > "$DETAIL/bucket-public-access-block.json"
aws s3api get-bucket-encryption --bucket "$BUCKET" > "$DETAIL/bucket-encryption.json"
aws s3api get-bucket-ownership-controls --bucket "$BUCKET" > "$DETAIL/bucket-ownership.json"
aws route53 list-resource-record-sets --hosted-zone-id "$HOSTED_ZONE_ID" --query "ResourceRecordSets[?contains(Name, 'alphabeticalsong')]" > "$DETAIL/route53-records.json"

# Exclude Lambda environment variables and presigned layer download URLs.
aws lambda get-function-configuration --function-name "$LAMBDA" --region "$REGION" \
  --query '{FunctionName:FunctionName,FunctionArn:FunctionArn,Runtime:Runtime,Role:Role,Handler:Handler,CodeSha256:CodeSha256,CodeSize:CodeSize,Timeout:Timeout,MemorySize:MemorySize,PackageType:PackageType,TracingConfig:TracingConfig,Layers:Layers,Architectures:Architectures,EphemeralStorage:EphemeralStorage,LoggingConfig:LoggingConfig}' \
  > "$DETAIL/lambda-config.json"
aws lambda get-policy --function-name "$LAMBDA" --region "$REGION" > "$DETAIL/lambda-policy.json"
aws lambda list-tags --resource "arn:aws:lambda:${REGION}:${ACCOUNT_ID}:function:${LAMBDA}" --region "$REGION" > "$DETAIL/lambda-tags.json"
aws lambda get-layer-version-by-arn --arn "arn:aws:lambda:${REGION}:${ACCOUNT_ID}:layer:AlphabeticalSongDependencies:1" --region "$REGION" \
  --query '{LayerArn:LayerArn,LayerVersionArn:LayerVersionArn,Version:Version,Description:Description,CreatedDate:CreatedDate,CompatibleRuntimes:CompatibleRuntimes,CompatibleArchitectures:CompatibleArchitectures,CodeSha256:Content.CodeSha256,CodeSize:Content.CodeSize}' \
  > "$DETAIL/lambda-layer.json"
aws iam get-role --role-name "$LAMBDA_ROLE" > "$DETAIL/iam-role.json"
aws iam list-attached-role-policies --role-name "$LAMBDA_ROLE" > "$DETAIL/iam-attached-policies.json"
aws iam list-role-policies --role-name "$LAMBDA_ROLE" > "$DETAIL/iam-inline-policy-names.json"
aws iam get-policy --policy-arn "$LAMBDA_POLICY_ARN" > "$DETAIL/iam-execution-policy.json"
aws iam get-policy-version --policy-arn "$LAMBDA_POLICY_ARN" --version-id "$LAMBDA_POLICY_VERSION" > "$DETAIL/iam-execution-policy-version.json"
aws logs describe-log-groups --log-group-name-prefix "/aws/lambda/${LAMBDA}" --region "$REGION" > "$DETAIL/log-groups.json"
aws logs describe-log-groups --log-group-name-prefix "/aws/lambda/${LAMBDA}" --region "$REGION" \
  --query 'logGroups[0].retentionInDays' --output json > "$DETAIL/log-retention.json"
aws acm list-certificates --region "$REGION" > "$DETAIL/acm-region.json"
aws acm list-certificates --region us-east-1 > "$DETAIL/acm-us-east-1.json"
aws apigateway get-domain-names --region "$REGION" > "$DETAIL/api-domains.json"

echo "Read-only discovery saved under $OUT. Review ownership and import IDs before adoption."

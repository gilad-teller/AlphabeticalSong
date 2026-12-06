# AlphabeticalSong AWS resources

This Terraform configuration adopts the existing site at
`alphabeticalsong.tellerapps.net` and its API (`yo8y1bmyu1`, `il-central-1`).
It does not manage the shared `tellerapps.net` hosted zone or unrelated AWS
projects.

## Scope

- S3 website bucket, website and ownership configuration, public access block,
  index-object read policy, and server-side encryption.
- The site’s Route 53 A alias record. The shared hosted zone is a data source.
- API Gateway REST API, GET and OPTIONS methods, their responses and
  integrations, custom CORS gateway responses, the active `prod` deployment,
  and stage.
- `GetRandomAlphabeticalSong` Lambda, its app-specific layer version, execution
  role and logging policy attachment, the API invoke permission,
  and CloudWatch log group.

The API deployment hashes its methods, integrations, method and integration
responses, and gateway responses. Changes to these settings replace the
deployment and update the `prod` stage to serve the new snapshot.

The API’s active DNS target is the regional S3 website endpoint. The discovered
CloudFront distribution belongs to `oref.tellerapps.net`; the wildcard ACM
certificate is shared and is not used by this HTTP S3 website. Neither is
managed here. Older, inactive API deployment snapshots are also left outside
state; the live `prod` stage points to deployment `9na3l7`.

## State and normal use

The current WSL account used for discovery was AWS account `568443139198`.
Authenticate with AWS SSO and then run:

```sh
cd terraform/app
terraform init
terraform plan
```

`terraform.tfstate` is a local ignored file and was populated by importing the
existing resources. Keep it backed up and private. Do not run `terraform apply`
unless you have reviewed a fresh plan and intend to change AWS. The approved
role, logging policy, API permission, and S3 policy updates have been applied.

The Lambda and layer package ZIPs are ignored by Git and are not needed for a
no-change plan or routine apply. Their configured paths are needed if Terraform
is deliberately used to create or update the function or layer. Lifecycle
settings currently ignore package changes for the adopted function and layer.
Restore or rebuild the packages before managing a future code deployment, and
review the resulting plan first.

## Adoption details

The local state contains 47 imported resources. Importing does not change AWS.
The shared hosted zone and app-specific Lambda layer were verified against the
live DNS and Lambda configuration before import.

Provider `hashicorp/aws` 5.100.0 does not expose the API Gateway REST API TLS
security policy or S3's newer `BlockedEncryptionTypes` field in its schema.
Those live settings are therefore read-only from this provider version; all
provider-supported settings are represented, and the final full plan must be
clean before any future apply.

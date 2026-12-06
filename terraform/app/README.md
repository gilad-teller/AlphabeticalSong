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
  role and logging policy attachment, both existing API invoke permissions,
  and CloudWatch log group.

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
unless you have reviewed a fresh plan and intend to change AWS. No apply was
used during adoption.

The local `lambda-package.zip` and `layer-package.zip` files are the exact live
Lambda deployment package and layer package; their SHA-256 hashes matched AWS.
They are ignored by Git because they are build artifacts, but the AWS provider
requires local package paths to exist when planning these imported resources.
Keep them beside the local state or retrieve/rebuild them when recreating a
checkout. Lifecycle settings ignore package metadata changes for the adopted
function and immutable layer version. To manage a future code deployment,
deliberately update this lifecycle policy and review the resulting plan first.

## Adoption details

The local state contains 47 imported resources. Importing does not change AWS.
The shared hosted zone and app-specific Lambda layer were verified against the
live DNS and Lambda configuration before import.

Provider `hashicorp/aws` 5.100.0 does not expose the API Gateway REST API TLS
security policy or S3's newer `BlockedEncryptionTypes` field in its schema.
Those live settings are therefore read-only from this provider version; all
provider-supported settings are represented, and the final full plan must be
clean before any future apply.

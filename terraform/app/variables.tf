variable "aws_region" {
  description = "AWS region containing the AlphabeticalSong API and Lambda."
  type        = string
  default     = "il-central-1"
}

# These defaults are the resources confirmed by read-only discovery. Override
# them only when deliberately adopting this app in another AWS environment.
variable "website_bucket_name" {
  description = "Existing S3 bucket hosting alphabeticalsong.tellerapps.net."
  type        = string
  default     = "alphabeticalsong.tellerapps.net"
}

variable "lambda_function_name" {
  description = "Existing Lambda function invoked by the API."
  type        = string
  default     = "GetRandomAlphabeticalSong"
}

# Root Terragrunt config for live environments
# Edit the S3 bucket, region and DynamoDB table names before use.

remote_state {
  backend = "s3"
  config = {
    bucket         = "your-terraform-state-bucket"    # REPLACE
    key            = "${path_relative_to_include()}/terraform.tfstate"
    region         = "us-east-1"                     # change if needed
    encrypt        = true
    dynamodb_table = "your-terraform-lock-table"      # REPLACE
  }
}

# Optional: common locals you can reference from child terragrunt.hcl
locals {
  aws_region = "us-east-1"
}

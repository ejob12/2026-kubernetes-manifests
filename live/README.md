# Terragrunt live configuration for deploying the autoscaling module to multiple environments

This directory contains Terragrunt configurations that reference the Terraform module located at
`01-eks-cluster/autoscaling` so you can deploy the same infra to dev/prod (or other) environments with different inputs and remote state.

Before using:
- Create an S3 bucket for remote state and a DynamoDB table for locking, then set their names in live/terragrunt.hcl.
- Install Terragrunt (https://terragrunt.gruntwork.io/).

Common commands
- To plan/apply a single environment:
  cd live/dev/01-eks-cluster/autoscaling
  terragrunt init
  terragrunt plan
  terragrunt apply

- To apply all environments under live (be careful):
  cd live
  terragrunt run-all apply

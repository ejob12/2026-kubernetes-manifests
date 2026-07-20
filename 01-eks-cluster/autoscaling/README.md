# Autoscaling for EKS node-group (SNS + CloudWatch + Lambda)

This Terraform module creates an SNS topic, CloudWatch alarms (CPU and Memory), a composite alarm, and a Lambda function subscribed to the SNS topic that scales an Auto Scaling Group (self-managed node group) or an EKS managed node group.

Place this directory under `01-eks-cluster/autoscaling` in the repository. The module expects you to provide the AutoScalingGroup name (ASG) for the node group; if you have a managed EKS nodegroup, provide the EKS cluster and nodegroup names as well.

Requirements
- Terraform 1.3+
- AWS provider credentials configured
- Ensure memory metrics are published (e.g. CloudWatch Agent or Container Insights) under the namespace you configure (default: CWAgent)

Usage
1. Edit `terraform.tfvars` or pass variables on the CLI (at minimum set `asg_name`).
2. terraform init
3. terraform apply

Notes
- This configuration creates an IAM role for the Lambda function with permissions to scale an ASG and call EKS UpdateNodegroupConfig. Review and tighten the policy for your organization.
- The Lambda function zips the contents of the `lambda/` directory using Terraform's archive provider.

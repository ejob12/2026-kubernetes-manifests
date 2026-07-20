variable "aws_region" {
  description = "AWS region to deploy resources into"
  type        = string
  default     = "us-east-1"
}

variable "cluster_name" {
  description = "EKS cluster name (for managed nodegroup support)"
  type        = string
  default     = "eks-cluster"
}

variable "node_group_name" {
  description = "EKS managed nodegroup name (optional). If empty, Lambda will use ASG_NAME to scale a self-managed nodegroup."
  type        = string
  default     = ""
}

variable "asg_name" {
  description = "Auto Scaling Group name backing the node group"
  type        = string
}

variable "memory_metric_namespace" {
  description = "Namespace where memory metric is published (e.g. CWAgent)"
  type        = string
  default     = "CWAgent"
}

variable "memory_metric_name" {
  description = "Memory metric name (percent used), as published by the agent"
  type        = string
  default     = "mem_used_percent"
}

variable "cpu_threshold" {
  description = "CPU percentage threshold to trigger scaling"
  type        = number
  default     = 70
}

variable "memory_threshold" {
  description = "Memory percentage threshold to trigger scaling"
  type        = number
  default     = 80
}

variable "period" {
  description = "CloudWatch metric period in seconds"
  type        = number
  default     = 300
}

variable "evaluation_periods" {
  description = "Number of evaluation periods for alarms"
  type        = number
  default     = 2
}

variable "scale_increment" {
  description = "How many nodes (or desired capacity units) to add when scaling"
  type        = number
  default     = 1
}

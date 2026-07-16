variable "aws_region" {
  description = "AWS region where the ECR repository will be created"
  type        = string
  default     = "us-east-1"
}

variable "repository_name" {
  description = "Name of the ECR repository"
  type        = string
  default     = "banking-app"
}

variable "image_tag_mutability" {
  description = "Image tag mutability for the repository"
  type        = string
  default     = "MUTABLE"
}

variable "scan_on_push" {
  description = "Enable image scanning on push"
  type        = bool
  default     = true
}

variable "force_delete" {
  description = "Allow Terraform to delete the repository even if it contains images"
  type        = bool
  default     = false
}

variable "encryption_type" {
  description = "Encryption type for images stored in ECR"
  type        = string
  default     = "AES256"
}

variable "environment" {
  description = "Environment tag for the repository"
  type        = string
  default     = "dev"
}

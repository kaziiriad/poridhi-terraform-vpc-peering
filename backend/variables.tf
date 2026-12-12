variable "aws_region" {
  description = "AWS region for the Terraform state backend resources."
  type        = string
  default     = "ap-southeast-1"
}

variable "project" {
  description = "Project tag value applied to all resources."
  type        = string
  default     = "vpc-peering-challenge"
}

variable "env" {
  description = "Environment tag value applied to all resources."
  type        = string
  default     = "dev"
}

variable "bucket_prefix" {
  description = "Prefix for the globally unique S3 bucket storing Terraform state."
  type        = string
  default     = "poridhi-tfstate-vpc-peering"
}

variable "dynamodb_table_name" {
  description = "Name of the DynamoDB table used for Terraform state locking."
  type        = string
  default     = "poridhi-tflock-vpc-peering"
}

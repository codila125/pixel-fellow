variable "project_name" {
  description = "Project slug used for resource naming."
  type        = string
  default     = "pixel-fellow"
}

variable "environment" {
  description = "Environment label for resource naming."
  type        = string
  default     = "dev"
}

variable "aws_region" {
  description = "AWS region for all resources."
  type        = string
  default     = "us-east-1"
}

variable "lambda_runtime" {
  description = "Lambda runtime."
  type        = string
  default     = "python3.12"
}

variable "lambda_architecture" {
  description = "Lambda architecture used for packaging and deployment."
  type        = string
  default     = "x86_64"
}

variable "lambda_memory_mb" {
  description = "Lambda memory size in MB."
  type        = number
  default     = 1024
}

variable "lambda_timeout_seconds" {
  description = "Lambda timeout in seconds."
  type        = number
  default     = 60
}

variable "log_retention_days" {
  description = "CloudWatch log retention for the processor Lambda."
  type        = number
  default     = 14
}

variable "processed_prefix" {
  description = "Prefix under the processed bucket where generated assets are stored."
  type        = string
  default     = "processed/"
}

variable "source_bucket_force_destroy" {
  description = "Whether to allow Terraform to destroy the source bucket even when non-empty."
  type        = bool
  default     = false
}

variable "processed_bucket_force_destroy" {
  description = "Whether to allow Terraform to destroy the processed bucket even when non-empty."
  type        = bool
  default     = false
}


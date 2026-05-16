data "aws_caller_identity" "current" {}

locals {
  name_prefix           = "${var.project_name}-${var.environment}"
  source_bucket_name    = "${local.name_prefix}-${data.aws_caller_identity.current.account_id}-${var.aws_region}-source"
  processed_bucket_name = "${local.name_prefix}-${data.aws_caller_identity.current.account_id}-${var.aws_region}-processed"
  lambda_function_name  = "${local.name_prefix}-pixelate-image"
  lambda_log_group_name = "/aws/lambda/${local.lambda_function_name}"
}

data "archive_file" "pixelate_lambda_zip" {
  type        = "zip"
  source_dir  = "${path.module}/../../.build/pixelate-image"
  output_path = "${path.module}/../../.pixelate-image.zip"
}

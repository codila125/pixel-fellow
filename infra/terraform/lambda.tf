resource "aws_cloudwatch_log_group" "pixelate_image" {
  name              = local.lambda_log_group_name
  retention_in_days = var.log_retention_days
}

resource "aws_lambda_function" "pixelate_image" {
  function_name = local.lambda_function_name
  role          = aws_iam_role.pixelate_image.arn
  handler       = "app.lambda_handler"
  runtime       = var.lambda_runtime
  timeout       = var.lambda_timeout_seconds
  memory_size   = var.lambda_memory_mb
  architectures = [var.lambda_architecture]

  filename         = data.archive_file.pixelate_lambda_zip.output_path
  source_code_hash = data.archive_file.pixelate_lambda_zip.output_base64sha256

  environment {
    variables = {
      PROCESSED_BUCKET_NAME = aws_s3_bucket.processed.bucket
      PROCESSED_PREFIX      = var.processed_prefix
    }
  }

  depends_on = [
    aws_iam_role_policy.pixelate_image,
    aws_cloudwatch_log_group.pixelate_image,
  ]
}

resource "aws_lambda_permission" "allow_source_bucket" {
  statement_id  = "AllowSourceBucketInvoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.pixelate_image.function_name
  principal     = "s3.amazonaws.com"
  source_arn    = aws_s3_bucket.source.arn
}


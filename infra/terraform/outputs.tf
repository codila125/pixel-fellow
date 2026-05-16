output "source_bucket_name" {
  description = "Source bucket that receives uploaded images."
  value       = aws_s3_bucket.source.bucket
}

output "processed_bucket_name" {
  description = "Processed bucket that stores generated pixelated images."
  value       = aws_s3_bucket.processed.bucket
}

output "lambda_function_name" {
  description = "Lambda function that performs pixelation."
  value       = aws_lambda_function.pixelate_image.function_name
}

output "processed_prefix" {
  description = "Prefix used for generated output objects."
  value       = var.processed_prefix
}


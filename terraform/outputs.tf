output "raw_bucket_name" {
  value = aws_s3_bucket.raw_images.bucket
}

output "processed_bucket_name" {
  value = aws_s3_bucket.processed_images.bucket
}

output "queue_url" {
  value = aws_sqs_queue.image_processing_queue.id
}

output "dynamodb_table_name" {
  value = aws_dynamodb_table.image_metadata.name
}

output "lambda_function_name" {
  value = aws_lambda_function.process_image.function_name
}

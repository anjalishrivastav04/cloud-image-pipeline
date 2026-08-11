# Zips up the Lambda source code so Terraform can upload it
data "archive_file" "lambda_zip" {
  type        = "zip"
  source_dir  = "${path.module}/../lambda/process_image"
  output_path = "${path.module}/../lambda/process_image.zip"
}

resource "aws_lambda_function" "process_image" {
  function_name    = "process-image"
  filename         = data.archive_file.lambda_zip.output_path
  source_code_hash = data.archive_file.lambda_zip.output_base64sha256
  handler          = "handler.lambda_handler"
  runtime          = "python3.12"
  role             = aws_iam_role.lambda_exec_role.arn
  timeout          = 30
  memory_size      = 256

  environment {
    variables = {
      PROCESSED_BUCKET = aws_s3_bucket.processed_images.bucket
      METADATA_TABLE    = aws_dynamodb_table.image_metadata.name
    }
  }
}

# Grants S3 permission to invoke this specific Lambda -- without this,
# the S3 event notification in s3.tf would silently fail.
resource "aws_lambda_permission" "allow_s3_invoke" {
  statement_id  = "AllowS3Invoke"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.process_image.function_name
  principal     = "s3.amazonaws.com"
  source_arn    = aws_s3_bucket.raw_images.arn
}

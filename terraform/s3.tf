# Bucket where users upload raw images
resource "aws_s3_bucket" "raw_images" {
  bucket = "raw-images-bucket"
}

# Bucket where the Lambda writes processed (resized/watermarked) images
resource "aws_s3_bucket" "processed_images" {
  bucket = "processed-images-bucket"
}

# This is the event-driven trigger: whenever a new object is created in
# raw_images, S3 automatically invokes our Lambda function. No polling,
# no manual trigger -- this is the "event-driven architecture" piece.
resource "aws_s3_bucket_notification" "raw_upload_trigger" {
  bucket = aws_s3_bucket.raw_images.id

  lambda_function {
    lambda_function_arn = aws_lambda_function.process_image.arn
    events              = ["s3:ObjectCreated:*"]
  }

  depends_on = [aws_lambda_permission.allow_s3_invoke]
}

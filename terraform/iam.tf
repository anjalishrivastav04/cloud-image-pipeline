# The role Lambda "assumes" when it runs. This trust policy says
# "only the Lambda service is allowed to use this role".
resource "aws_iam_role" "lambda_exec_role" {
  name = "image-processor-lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "lambda.amazonaws.com"
      }
    }]
  })
}

# Least-privilege policy: this Lambda can ONLY do exactly what it needs --
# read from raw bucket, write to processed bucket, write to DynamoDB,
# consume from SQS, and write its own logs. Nothing more.
# This is the concept interviewers specifically probe for: "why not just
# give it AdministratorAccess?" -- because a compromised function should
# only be able to do the minimum damage possible.
resource "aws_iam_role_policy" "lambda_permissions" {
  name = "image-processor-permissions"
  role = aws_iam_role.lambda_exec_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject"]
        Resource = "${aws_s3_bucket.raw_images.arn}/*"
      },
      {
        Effect   = "Allow"
        Action   = ["s3:PutObject"]
        Resource = "${aws_s3_bucket.processed_images.arn}/*"
      },
      {
        Effect   = "Allow"
        Action   = ["dynamodb:PutItem", "dynamodb:UpdateItem"]
        Resource = aws_dynamodb_table.image_metadata.arn
      },
      {
        Effect   = "Allow"
        Action   = ["sqs:SendMessage", "sqs:ReceiveMessage", "sqs:DeleteMessage"]
        Resource = aws_sqs_queue.image_processing_queue.arn
      },
      {
        Effect   = "Allow"
        Action   = ["logs:CreateLogGroup", "logs:CreateLogStream", "logs:PutLogEvents"]
        Resource = "arn:aws:logs:*:*:*"
      }
    ]
  })
}

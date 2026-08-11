# Dead-letter queue: if processing fails 3 times, the message lands here
# instead of being silently lost. This is a real production pattern --
# it's what lets you say "I implemented retry handling with DLQs" in interviews.
resource "aws_sqs_queue" "image_processing_dlq" {
  name = "image-processing-dlq"
}

resource "aws_sqs_queue" "image_processing_queue" {
  name                       = "image-processing-queue"
  visibility_timeout_seconds = 60

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.image_processing_dlq.arn
    maxReceiveCount     = 3
  })
}

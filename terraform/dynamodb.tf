# Stores one record per uploaded image: id, status (pending/processing/done/failed),
# original filename, size, and timestamps. Demonstrates NoSQL data modeling --
# a single-table design keyed by image_id, which is the standard DynamoDB pattern.
resource "aws_dynamodb_table" "image_metadata" {
  name         = "image-metadata"
  billing_mode = "PAY_PER_REQUEST"   # on-demand pricing, no capacity planning needed
  hash_key     = "image_id"

  attribute {
    name = "image_id"
    type = "S"
  }
}

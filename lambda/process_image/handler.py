"""
Triggered automatically by S3 whenever a new image is uploaded to the
raw-images bucket. It:
  1. Downloads the raw image
  2. Creates a resized/thumbnail version
  3. Uploads the processed image to the processed-images bucket
  4. Writes a status record to DynamoDB

This is the core "event-driven processing" piece of the pipeline --
no server sits waiting for uploads; AWS invokes this function on demand.
"""
import os
import io
import uuid
import boto3
from datetime import datetime, timezone
from urllib.parse import unquote_plus
from PIL import Image

# When running in LocalStack, AWS_ENDPOINT_URL is set so boto3 talks to
# localhost:4566 instead of real AWS. In real AWS this env var won't
# exist, and boto3 will just use the real endpoints automatically.
endpoint_url = os.environ.get("AWS_ENDPOINT_URL")

s3 = boto3.client("s3", endpoint_url=endpoint_url)
dynamodb = boto3.resource("dynamodb", endpoint_url=endpoint_url)

PROCESSED_BUCKET = os.environ["PROCESSED_BUCKET"]
METADATA_TABLE = os.environ["METADATA_TABLE"]

THUMBNAIL_SIZE = (400, 400)


def lambda_handler(event, context):
    table = dynamodb.Table(METADATA_TABLE)

    for record in event["Records"]:
        source_bucket = record["s3"]["bucket"]["name"]
        source_key = unquote_plus(record["s3"]["object"]["key"])
        image_id = str(uuid.uuid4())

        # Write a "processing" record immediately -- useful for tracking
        # in-flight work and debugging stuck jobs, a real production pattern.
        table.put_item(Item={
            "image_id": image_id,
            "original_key": source_key,
            "status": "processing",
            "created_at": datetime.now(timezone.utc).isoformat(),
        })

        try:
            obj = s3.get_object(Bucket=source_bucket, Key=source_key)
            image_bytes = obj["Body"].read()

            image = Image.open(io.BytesIO(image_bytes))
            image.thumbnail(THUMBNAIL_SIZE)

            buffer = io.BytesIO()
            image_format = image.format or "JPEG"
            image.save(buffer, format=image_format)
            buffer.seek(0)

            processed_key = f"processed/{source_key}"
            s3.put_object(
                Bucket=PROCESSED_BUCKET,
                Key=processed_key,
                Body=buffer,
                ContentType=f"image/{image_format.lower()}",
            )

            table.update_item(
                Key={"image_id": image_id},
                UpdateExpression="SET #s = :status, processed_key = :pk, completed_at = :ca",
                ExpressionAttributeNames={"#s": "status"},
                ExpressionAttributeValues={
                    ":status": "done",
                    ":pk": processed_key,
                    ":ca": datetime.now(timezone.utc).isoformat(),
                },
            )

        except Exception as e:
            # On failure, mark it clearly instead of failing silently.
            # If this exception propagates, Lambda will retry, and after
            # the configured max retries the message goes to the DLQ (see sqs.tf).
            table.update_item(
                Key={"image_id": image_id},
                UpdateExpression="SET #s = :status, error_message = :err",
                ExpressionAttributeNames={"#s": "status"},
                ExpressionAttributeValues={
                    ":status": "failed",
                    ":err": str(e),
                },
            )
            raise

    return {"statusCode": 200, "body": "Processing complete"}

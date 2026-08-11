# Cloud-Native Event-Driven Image Processing Pipeline

A serverless, event-driven image processing pipeline built with AWS services
(S3, Lambda, SQS, DynamoDB, IAM), Terraform, and GitHub Actions CI/CD.
Runs locally against **LocalStack**, so it costs nothing and needs no AWS
account or card.

## Architecture

```
Upload image --> S3 (raw-images-bucket)
                    |
                    | S3 event notification (event-driven trigger)
                    v
                Lambda (process_image)
                    |
        +-----------+-----------+
        v                       v
   S3 (processed-images)   DynamoDB (image-metadata)
        |
   (failures after 3 retries go to SQS Dead-Letter Queue)
```

## Concepts covered
- Event-driven / serverless architecture (S3 -> Lambda trigger)
- Object storage (S3, two buckets, separation of raw vs processed)
- NoSQL data modeling (DynamoDB, single-table design)
- Async decoupling + retry handling (SQS + Dead-Letter Queue)
- Least-privilege IAM (scoped policy, not AdministratorAccess)
- Infrastructure as Code (Terraform, modular .tf files)
- CI/CD (GitHub Actions: init, validate, fmt, plan)
- Observability basics (CloudWatch Logs via Lambda)

## Prerequisites (install these first)
1. **Docker Desktop** -- https://www.docker.com/products/docker-desktop
2. **Terraform CLI** -- https://developer.hashicorp.com/terraform/install
3. **AWS CLI v2** -- https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html
   (needed only so you can run `aws --endpoint-url=http://localhost:4566 ...` commands to test)
4. **Python 3.12** (for editing/testing the Lambda locally, optional)

## Step 1: Start LocalStack
```bash
docker compose up -d
```
Check it's running:
```bash
curl http://localhost:4566/_localstack/health
```

## Step 2: Install the Terraform archive provider dependency
This project zips the Lambda code automatically via Terraform's `archive`
provider -- no manual zipping needed.

## Step 3: Deploy the infrastructure
```bash
cd terraform
terraform init
terraform plan
terraform apply
```
Type `yes` when prompted. Terraform will create the S3 buckets, Lambda
function, SQS queues, DynamoDB table, and IAM role -- all inside LocalStack.

## Step 4: Test the pipeline
Configure the AWS CLI to point at LocalStack for these test commands
(no real credentials needed, LocalStack accepts anything):
```bash
aws --endpoint-url=http://localhost:4566 s3 cp ./some-test-image.jpg s3://raw-images-bucket/
```

Check that the Lambda ran and processed it:
```bash
aws --endpoint-url=http://localhost:4566 s3 ls s3://processed-images-bucket/processed/
aws --endpoint-url=http://localhost:4566 dynamodb scan --table-name image-metadata
```

You should see the processed thumbnail in the processed bucket, and a
DynamoDB record with `status: done`.

## Step 5: Check logs (observability)
```bash
aws --endpoint-url=http://localhost:4566 logs describe-log-groups
```

## Tearing down
```bash
cd terraform
terraform destroy
docker compose down
```

## For your resume / interview talking points
- "I designed and deployed an event-driven serverless pipeline where S3
  upload events automatically trigger Lambda processing, decoupled through
  SQS with dead-letter-queue retry handling."
- "I wrote least-privilege IAM policies scoping the Lambda's permissions to
  exactly the actions it needs, rather than using broad admin access."
- "The entire infrastructure is defined as code in Terraform, and validated
  through a GitHub Actions CI pipeline on every push."
- Be upfront if asked: this was developed and tested against LocalStack
  (industry-standard local AWS emulator used by real engineering teams for
  local development before cloud deployment) rather than a live AWS account.
  The same Terraform code deploys to real AWS by removing the LocalStack
  endpoint overrides in `provider.tf`.

## Phase 2 ideas (documented for later, not built yet)
- Add API Gateway in front of Lambda for a REST upload endpoint
- Add Kubernetes (EKS) running a containerized service alongside the
  serverless pieces, to demonstrate both paradigms
- Add RDS for relational data alongside DynamoDB (polyglot persistence)
- Add a real VPC with private subnets, NAT gateway, and an ALB
- Replace CloudWatch-only monitoring with Prometheus + Grafana

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    archive = {
      source  = "hashicorp/archive"
      version = "~> 2.4"
    }
  }
}
# This block is what makes Terraform talk to LocalStack instead of real AWS.
# Every "endpoints" entry redirects that service's API calls to localhost:4566.
provider "aws" {
  region                      = "us-east-1"
  access_key                  = "test"       # LocalStack doesn't check real credentials
  secret_key                  = "test"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
  s3_use_path_style           = true

  endpoints {
    s3       = "http://localhost:4566"
    lambda   = "http://localhost:4566"
    sqs      = "http://localhost:4566"
    dynamodb = "http://localhost:4566"
    iam      = "http://localhost:4566"
    logs     = "http://localhost:4566"
    apigateway = "http://localhost:4566"
    cloudwatch = "http://localhost:4566"
  }
}

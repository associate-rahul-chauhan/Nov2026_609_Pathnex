# One-time setup: creates the S3 bucket and DynamoDB table that the main project
# (../backend.tf) uses to store and lock its Terraform state.
# This folder keeps its own LOCAL state, because the backend does not exist yet.

terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region = "ap-southeast-2"
}

# Used to make the bucket name globally unique (S3 names are shared by all AWS accounts).
data "aws_caller_identity" "current" {}

locals {
  bucket_name = "graf-aws-tfstate-${data.aws_caller_identity.current.account_id}"
  table_name  = "terraform-locks"
}

# Bucket that stores terraform.tfstate.
resource "aws_s3_bucket" "tfstate" {
  bucket = local.bucket_name

  # Protects the state from being deleted by a careless "terraform destroy".
  lifecycle {
    prevent_destroy = true
  }
}

# Keeps old versions of the state file, so you can recover from a bad apply.
resource "aws_s3_bucket_versioning" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Encrypts the state file at rest.
resource "aws_s3_bucket_server_side_encryption_configuration" "tfstate" {
  bucket = aws_s3_bucket.tfstate.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

# Blocks any public access to the bucket (state can contain secrets).
resource "aws_s3_bucket_public_access_block" "tfstate" {
  bucket                  = aws_s3_bucket.tfstate.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Table used for state locking (Terraform 1.6 has no S3-only locking).
resource "aws_dynamodb_table" "tflock" {
  name         = local.table_name
  billing_mode = "PAY_PER_REQUEST"
  hash_key     = "LockID" # must be exactly "LockID", type string

  attribute {
    name = "LockID"
    type = "S"
  }
}

# Prints the exact backend block to paste into ../backend.tf.
output "backend_config" {
  value = <<-EOT
    terraform {
      backend "s3" {
        bucket         = "${aws_s3_bucket.tfstate.bucket}"
        key            = "graf-aws-lab/terraform.tfstate"
        region         = "ap-southeast-2"
        dynamodb_table = "${aws_dynamodb_table.tflock.name}"
        encrypt        = true
      }
    }
  EOT
}

# A "backend" tells Terraform WHERE to store its state file (terraform.tfstate).
# The state file records which real AWS resources Terraform created.
# Storing it remotely (S3) lets a team share it, keeps it safe, and allows locking.

# Top-level Terraform settings block (not a resource).
terraform {
  backend "s3" {
  
    bucket = "graf-aws-tfstate-893089246187"   # Name of the S3 bucket that holds the state file (bucket must already exist).
 
    key = "graf-aws-lab/terraform.tfstate"    # Path/file name of the state inside the bucket, e.g. "graf-aws-lab/terraform.tfstate".
   
    region =  "ap-southeast-2" # AWS region where the bucket lives, e.g. "ap-south-1".
  
    dynamodb_table = "terraform-locks"  # DynamoDB table used for state locking, so two people can't run apply at the same time.
    
    encrypt = true # Table needs a string partition key named "LockID".
    # Encrypt the state file at rest in S3 (state can contain secrets).
  }
}

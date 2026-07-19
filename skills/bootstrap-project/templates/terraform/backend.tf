# Remote state backend — required when infra changes are applied strictly via
# CI/CD, so state isn't left on any single machine. Fill in real values before
# running `terraform init`; never commit a real bucket/table name here without
# the human's confirmation.
#
# terraform {
#   backend "s3" {
#     bucket         = "{{STATE_BUCKET_NAME}}"
#     key            = "{{PROJECT_NAME}}/terraform.tfstate"
#     region         = "{{REGION}}"
#     dynamodb_table = "{{STATE_LOCK_TABLE}}"
#     encrypt        = true
#   }
# }

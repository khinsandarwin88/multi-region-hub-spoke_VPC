resource "aws_s3_bucket" "lab" {
  provider = aws.sin

  bucket_prefix = "hellocloud-ssm-lab-"
  force_destroy = true

  tags = {
    Name = "hellocloud-ssm-lab"
  }
}

resource "aws_s3_bucket_public_access_block" "lab" {
  provider = aws.sin
  bucket   = aws_s3_bucket.lab.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_object" "hellocloud" {
  provider = aws.sin

  bucket  = aws_s3_bucket.lab.id
  key     = "hellocloud.txt"
  content = "Hello Cloud! Private S3 access via Centralized Hub S3 Interface Endpoint works!\n"
}

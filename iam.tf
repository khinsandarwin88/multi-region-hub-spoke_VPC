resource "aws_iam_role" "ec2_ssm" {
  provider = aws.sin
  name     = "shared-ec2-ssm-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Action    = "sts:AssumeRole"
        Principal = { Service = "ec2.amazonaws.com" }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "ssm_core" {
  provider   = aws.sin
  role       = aws_iam_role.ec2_ssm.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy" "s3_lab_read" {
  provider = aws.sin
  name     = "s3-hellocloud-bucket-read"
  role     = aws_iam_role.ec2_ssm.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = ["s3:GetObject", "s3:ListBucket"]
        Resource = [
          aws_s3_bucket.lab.arn,
          "${aws_s3_bucket.lab.arn}/*"
        ]
      }
    ]
  })
}

resource "aws_iam_instance_profile" "ec2_ssm" {
  provider = aws.sin
  name     = "shared-ec2-ssm-profile"
  role     = aws_iam_role.ec2_ssm.name
}

resource "aws_ecr_repository" "mcp" {
  name = "sample-mcp-server"

  force_delete = true
}

data "aws_ecr_authorization_token" "token" {}

resource "null_resource" "image_push" {
  provisioner "local-exec" {
    command = <<-EOF
      docker build ../mcp-server -t ${aws_ecr_repository.mcp.repository_url}:latest; \
      docker login -u AWS -p ${data.aws_ecr_authorization_token.token.password} ${data.aws_ecr_authorization_token.token.proxy_endpoint}; \
      docker push ${aws_ecr_repository.mcp.repository_url}:latest
    EOF
  }
  depends_on = [aws_ecr_repository.mcp]
}

resource "aws_lambda_function" "mcp" {
  function_name = "sample-mcp-server"
  package_type  = "Image"
  image_uri     = "${aws_ecr_repository.mcp.repository_url}:latest"
  role          = aws_iam_role.mcp_lambda.arn

  publish = true

  memory_size = 128
  timeout     = 30

  depends_on = [null_resource.image_push]
}

resource "aws_iam_role" "mcp_lambda" {
  name               = "mcp-sample-lambda-role"
  assume_role_policy = data.aws_iam_policy_document.mcp_lambda_assume_role_policy.json
}

data "aws_iam_policy_document" "mcp_lambda_assume_role_policy" {
  statement {
    effect = "Allow"

    actions = [
      "sts:AssumeRole",
    ]

    principals {
      type = "Service"
      identifiers = [
        "lambda.amazonaws.com",
      ]
    }
  }
}

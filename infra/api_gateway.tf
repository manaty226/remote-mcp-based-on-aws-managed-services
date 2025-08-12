resource "aws_apigatewayv2_api" "this" {
  name          = "remote-mcp-front-gw"
  protocol_type = "HTTP"
}

resource "aws_apigatewayv2_integration" "this" {
  api_id           = aws_apigatewayv2_api.this.id
  integration_type = "HTTP_PROXY"

  integration_method = "ANY"
  integration_uri    = "https://${aws_api_gateway_rest_api.main.id}.execute-api.${var.region}.amazonaws.com/${var.stage}/{proxy}"

  request_parameters = {
    "overwrite:header.content-type" = "application/json"
  }
}

resource "aws_apigatewayv2_route" "this" {
  api_id    = aws_apigatewayv2_api.this.id
  route_key = "ANY /{proxy+}"

  target = "integrations/${aws_apigatewayv2_integration.this.id}"
}

resource "aws_apigatewayv2_stage" "this" {
  api_id      = aws_apigatewayv2_api.this.id
  name        = "$default"
  auto_deploy = true
}

resource "aws_api_gateway_rest_api" "main" {
  name        = "remote-mcp-backend"
  description = "API Gateway for the MCP based on AWS Managed Services"

  body = templatefile("${path.module}/openapi.yaml", {
    API_GW_FRONT_BASE_URL    = aws_apigatewayv2_api.this.api_endpoint
    COGNITO_ISSUER           = "https://${aws_cognito_user_pool.user_pool.endpoint}"
    COGNITO_HOST             = "https://${aws_cognito_user_pool.user_pool.domain}.auth.ap-northeast-1.amazoncognito.com"
    API_GATEWAY_COGNITO_ROLE = aws_iam_role.api_gateway_cognito_role.arn
    COGNITO_USER_POOL_ID     = aws_cognito_user_pool.user_pool.id
    COGNITO_USER_POOL_ARN    = aws_cognito_user_pool.user_pool.arn
    MCP_LAMBDA_URI           = aws_lambda_function.mcp.invoke_arn
  })

  endpoint_configuration {
    types = ["REGIONAL"]
  }

  depends_on = [aws_lambda_function.mcp]
}

resource "aws_api_gateway_deployment" "this" {
  rest_api_id = aws_api_gateway_rest_api.main.id
}

resource "aws_api_gateway_stage" "this" {
  deployment_id = aws_api_gateway_deployment.this.id
  rest_api_id   = aws_api_gateway_rest_api.main.id
  stage_name    = var.stage
}

resource "aws_iam_role" "api_gateway_cognito_role" {
  name               = "ApiGatewayCognitoRole"
  assume_role_policy = data.aws_iam_policy_document.api_gateway_cognito_assume_role_policy.json
}

data "aws_iam_policy_document" "api_gateway_cognito_assume_role_policy" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["apigateway.amazonaws.com"]
    }
  }
}

resource "aws_iam_role_policy_attachment" "api_gateway_cognito" {
  policy_arn = aws_iam_policy.api_gateway_cognito.arn
  role       = aws_iam_role.api_gateway_cognito_role.name
}

resource "aws_iam_policy" "api_gateway_cognito" {
  name        = "ApiGatewayCognitoPolicy"
  description = "Policy for API Gateway to access Cognito"
  policy      = data.aws_iam_policy_document.api_gateway_cognito_policy.json
}

data "aws_iam_policy_document" "api_gateway_cognito_policy" {
  statement {
    actions = [
      "cognito-idp:CreateUserPoolClient",
      "cognito-idp:DescribeUserPoolClient"
    ]
    resources = [
      aws_cognito_user_pool.user_pool.arn
    ]
  }
}

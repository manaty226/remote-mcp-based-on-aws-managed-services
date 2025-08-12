resource "aws_cognito_user_pool" "user_pool" {
  name = "remote_mcp_sample_user_pool"
}

# Self-hosted UI configuration
resource "aws_cognito_user_pool_domain" "main" {
  domain       = "remote-mcp-auth"
  user_pool_id = aws_cognito_user_pool.user_pool.id
}

resource "aws_cognito_user" "sample_mcp_user" {
  user_pool_id = aws_cognito_user_pool.user_pool.id
  username     = var.username
  password     = var.password
}

output "admin_console_signin_url" {
  value = "https://${data.aws_caller_identity.current.account_id}.signin.aws.amazon.com/console"
}

output "admin_initial_password" {
  value     = aws_iam_user_login_profile.admin.password
  sensitive = true
}

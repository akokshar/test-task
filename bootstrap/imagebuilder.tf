data "aws_iam_policy_document" "builder_assume_policy" {
  statement {
    effect = "Allow"

    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }

    actions = ["sts:AssumeRoleWithWebIdentity"]

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    # Only workflows from the service repository.
    condition {
      test     = "StringLike"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["${var.builder_github_oidc_sub_prefix}:*"]
    }
  }
}

resource "aws_iam_role" "builder" {
  name               = var.builder_role_name
  assume_role_policy = data.aws_iam_policy_document.builder_assume_policy.json
}

data "aws_iam_policy_document" "builder" {
  # `docker login` / `aws ecr get-login-password`; this action has no resource-level scoping.
  statement {
    sid       = "EcrLogin"
    effect    = "Allow"
    actions   = ["ecr:GetAuthorizationToken"]
    resources = ["*"]
  }

  statement {
    sid    = "EcrPushPull"
    effect = "Allow"
    actions = [
      # pull
      "ecr:BatchCheckLayerAvailability",
      "ecr:BatchGetImage",
      "ecr:GetDownloadUrlForLayer",
      "ecr:DescribeImages",
      "ecr:DescribeRepositories",
      # push
      "ecr:InitiateLayerUpload",
      "ecr:UploadLayerPart",
      "ecr:CompleteLayerUpload",
      "ecr:PutImage",
    ]
    # Any repository in this account, in any region.
    resources = [
      format("arn:aws:ecr:*:%s:repository/*", data.aws_caller_identity.current.account_id)
    ]
  }
}

resource "aws_iam_role_policy" "builder" {
  name   = "ecr-push-pull"
  role   = aws_iam_role.builder.name
  policy = data.aws_iam_policy_document.builder.json
}

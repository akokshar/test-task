resource "aws_iam_role" "this" {
  name                 = var.name
  description          = var.description
  assume_role_policy   = var.assume_role_policy

  tags = merge(var.tags, {
    Name = var.name
  })
}

module "policy" {
  count = var.policy == "" ? 0 : 1

  source = "../policy"

  name        = var.name
  description = var.description
  policy      = var.policy
}

resource "aws_iam_role_policy_attachment" "policy" {
  count = var.policy == "" ? 0 : 1

  role       = aws_iam_role.this.name
  policy_arn = module.policy[0].arn
}

resource "aws_iam_role_policy_attachment" "policy_arns" {
  for_each = toset(var.policy_arns)

  role       = aws_iam_role.this.name
  policy_arn = each.value
}

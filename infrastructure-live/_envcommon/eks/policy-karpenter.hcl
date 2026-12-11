locals {
  common_vars = read_terragrunt_config(find_in_parent_folders("common.hcl"))
  name_prefix = local.common_vars.locals.name_prefix

  region_vars = read_terragrunt_config(find_in_parent_folders("region.hcl"))
  aws_region = local.region_vars.locals.aws_region

  account_vars = read_terragrunt_config(find_in_parent_folders("account.hcl"))
  account_id   = local.account_vars.locals.account_id

  eks_vars     = read_terragrunt_config(find_in_parent_folders("eks.hcl"))
  cluster_name = format("%s-%s", local.name_prefix, local.eks_vars.locals.name)

  queue_name = "mock"

  # iam_role_name set in cluster.hcl
  node_role_name = format("%s-eks-system", local.eks_vars.locals.name)
}

inputs = {
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      # -------------------------------------------------------------------------
      # EC2 — scoped read access for images, snapshots, shared resources
      # -------------------------------------------------------------------------
      {
        Sid    = "AllowScopedEC2InstanceAccessActions"
        Effect = "Allow"
        Resource = [
          "arn:aws:ec2:${local.aws_region}::image/*",
          "arn:aws:ec2:${local.aws_region}::snapshot/*",
          "arn:aws:ec2:${local.aws_region}:*:security-group/*",
          "arn:aws:ec2:${local.aws_region}:*:subnet/*",
        ]
        Action = ["ec2:RunInstances", "ec2:CreateFleet"]
      },
      # Launch templates owned by this cluster
      {
        Sid      = "AllowScopedEC2LaunchTemplateAccessActions"
        Effect   = "Allow"
        Resource = "arn:aws:ec2:${local.aws_region}:${local.account_id}:launch-template/*"
        Action   = ["ec2:RunInstances", "ec2:CreateFleet"]
        Condition = {
          StringEquals = {
            "aws:ResourceTag/kubernetes.io/cluster/${local.cluster_name}" = "owned"
          }
          StringLike = {
            "aws:ResourceTag/karpenter.sh/nodepool" = "*"
          }
        }
      },
      # Create instances/templates tagged to this cluster
      {
        Sid    = "AllowScopedEC2InstanceActionsWithTags"
        Effect = "Allow"
        Resource = [
          "arn:aws:ec2:${local.aws_region}:${local.account_id}:fleet/*",
          "arn:aws:ec2:${local.aws_region}:${local.account_id}:instance/*",
          "arn:aws:ec2:${local.aws_region}:${local.account_id}:volume/*",
          "arn:aws:ec2:${local.aws_region}:${local.account_id}:network-interface/*",
          "arn:aws:ec2:${local.aws_region}:${local.account_id}:launch-template/*",
          "arn:aws:ec2:${local.aws_region}:${local.account_id}:spot-instances-request/*",
        ]
        Action = ["ec2:RunInstances", "ec2:CreateFleet", "ec2:CreateLaunchTemplate"]
        Condition = {
          StringEquals = {
            "aws:RequestTag/kubernetes.io/cluster/${local.cluster_name}" = "owned"
          }
          StringLike = {
            "aws:RequestTag/karpenter.sh/nodepool" = "*"
          }
        }
      },
      # Tag resources at creation time
      {
        Sid    = "AllowScopedResourceCreationTagging"
        Effect = "Allow"
        Resource = [
          "arn:aws:ec2:${local.aws_region}:${local.account_id}:fleet/*",
          "arn:aws:ec2:${local.aws_region}:${local.account_id}:instance/*",
          "arn:aws:ec2:${local.aws_region}:${local.account_id}:volume/*",
          "arn:aws:ec2:${local.aws_region}:${local.account_id}:network-interface/*",
          "arn:aws:ec2:${local.aws_region}:${local.account_id}:launch-template/*",
          "arn:aws:ec2:${local.aws_region}:${local.account_id}:spot-instances-request/*",
        ]
        Action = "ec2:CreateTags"
        Condition = {
          StringEquals = {
            "aws:RequestTag/kubernetes.io/cluster/${local.cluster_name}" = "owned"
            "ec2:CreateAction" = ["RunInstances", "CreateFleet", "CreateLaunchTemplate"]
          }
          StringLike = {
            "aws:RequestTag/karpenter.sh/nodepool" = "*"
          }
        }
      },
      # Tag running instances (nodeclaim + Name only)
      {
        Sid      = "AllowScopedResourceTagging"
        Effect   = "Allow"
        Resource = "arn:aws:ec2:${local.aws_region}:${local.account_id}:instance/*"
        Action   = "ec2:CreateTags"
        Condition = {
          StringEquals = {
            "aws:ResourceTag/kubernetes.io/cluster/${local.cluster_name}" = "owned"
          }
          StringLike = {
            "aws:ResourceTag/karpenter.sh/nodepool" = "*"
          }
          "ForAllValues:StringEquals" = {
            "aws:TagKeys" = ["karpenter.sh/nodeclaim", "Name"]
          }
        }
      },
      # Terminate / delete resources owned by this cluster
      {
        Sid    = "AllowScopedDeletion"
        Effect = "Allow"
        Resource = [
          "arn:aws:ec2:${local.aws_region}:${local.account_id}:instance/*",
          "arn:aws:ec2:${local.aws_region}:${local.account_id}:launch-template/*",
        ]
        Action = ["ec2:TerminateInstances", "ec2:DeleteLaunchTemplate"]
        Condition = {
          StringEquals = {
            "aws:ResourceTag/kubernetes.io/cluster/${local.cluster_name}" = "owned"
          }
          StringLike = {
            "aws:ResourceTag/karpenter.sh/nodepool" = "*"
          }
        }
      },
      # -------------------------------------------------------------------------
      # EC2 — regional describe (read-only, region-scoped)
      # -------------------------------------------------------------------------
      {
        Sid      = "AllowRegionalReadActions"
        Effect   = "Allow"
        Resource = "*"
        Action = [
          "ec2:DescribeAvailabilityZones",
          "ec2:DescribeImages",
          "ec2:DescribeInstances",
          "ec2:DescribeInstanceTypeOfferings",
          "ec2:DescribeInstanceTypes",
          "ec2:DescribeLaunchTemplates",
          "ec2:DescribeSecurityGroups",
          "ec2:DescribeSpotPriceHistory",
          "ec2:DescribeSubnets",
        ]
        Condition = {
          StringEquals = {
            "aws:RequestedRegion" = local.aws_region
          }
        }
      },
      # -------------------------------------------------------------------------
      # SSM — AMI parameter lookups
      # -------------------------------------------------------------------------
      {
        Sid      = "AllowSSMReadActions"
        Effect   = "Allow"
        Resource = "arn:aws:ssm:${local.aws_region}::parameter/aws/service/*"
        Action   = "ssm:GetParameter"
      },
      # -------------------------------------------------------------------------
      # Pricing — spot price lookups (global endpoint)
      # -------------------------------------------------------------------------
      {
        Sid      = "AllowPricingReadActions"
        Effect   = "Allow"
        Resource = "*"
        Action   = "pricing:GetProducts"
      },
      # -------------------------------------------------------------------------
      # SQS — interruption queue (spot/rebalance/AZ events)
      # -------------------------------------------------------------------------
      {
        Sid      = "AllowInterruptionQueueActions"
        Effect   = "Allow"
        Resource = "arn:aws:sqs:${local.aws_region}:${local.account_id}:${local.queue_name}"
        Action = [
          "sqs:DeleteMessage",
          "sqs:GetQueueAttributes",
          "sqs:GetQueueUrl",
          "sqs:ReceiveMessage",
        ]
      },
      # -------------------------------------------------------------------------
      # IAM — pass node role to EC2 instances
      # -------------------------------------------------------------------------
      {
        Sid      = "AllowPassingInstanceRole"
        Effect   = "Allow"
        Resource = "arn:aws:iam::${local.account_id}:role/${local.node_role_name}"
        Action   = "iam:PassRole"
        Condition = {
          StringEquals = {
            "iam:PassedToService" = "ec2.amazonaws.com"
          }
        }
      },
      # -------------------------------------------------------------------------
      # IAM — instance profile lifecycle (Karpenter manages profiles dynamically)
      # -------------------------------------------------------------------------
      {
        Sid      = "AllowScopedInstanceProfileCreationActions"
        Effect   = "Allow"
        Resource = "*"
        Action   = "iam:CreateInstanceProfile"
        Condition = {
          StringEquals = {
            "aws:RequestTag/kubernetes.io/cluster/${local.cluster_name}" = "owned"
          }
          StringLike = {
            "aws:RequestTag/karpenter.k8s.aws/ec2nodeclass" = "*"
          }
        }
      },
      {
        Sid      = "AllowScopedInstanceProfileTagActions"
        Effect   = "Allow"
        Resource = "*"
        Action   = "iam:TagInstanceProfile"
        Condition = {
          StringEquals = {
            "aws:ResourceTag/kubernetes.io/cluster/${local.cluster_name}" = "owned"
            "aws:RequestTag/kubernetes.io/cluster/${local.cluster_name}"  = "owned"
          }
          StringLike = {
            "aws:ResourceTag/karpenter.k8s.aws/ec2nodeclass" = "*"
            "aws:RequestTag/karpenter.k8s.aws/ec2nodeclass"  = "*"
          }
        }
      },
      {
        Sid    = "AllowScopedInstanceProfileActions"
        Effect = "Allow"
        Resource = "*"
        Action = [
          "iam:AddRoleToInstanceProfile",
          "iam:RemoveRoleFromInstanceProfile",
          "iam:DeleteInstanceProfile",
        ]
        Condition = {
          StringEquals = {
            "aws:ResourceTag/kubernetes.io/cluster/${local.cluster_name}" = "owned"
          }
          StringLike = {
            "aws:ResourceTag/karpenter.k8s.aws/ec2nodeclass" = "*"
          }
        }
      },
      {
        Sid      = "AllowInstanceProfileReadActions"
        Effect   = "Allow"
        Resource = "*"
        Action   = "iam:GetInstanceProfile"
      },
      # -------------------------------------------------------------------------
      # EKS — cluster endpoint discovery
      # -------------------------------------------------------------------------
      {
        Sid      = "AllowAPIServerEndpointDiscovery"
        Effect   = "Allow"
        Resource = "arn:aws:eks:${local.aws_region}:${local.account_id}:cluster/${local.cluster_name}"
        Action   = "eks:DescribeCluster"
      },
    ]
  })

}

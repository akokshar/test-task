terraform {
  source = "tfr:///terraform-aws-modules/eks/aws?version=21.30.2"
}

locals {
  common_vars = read_terragrunt_config(find_in_parent_folders("common.hcl"))
  name_prefix = local.common_vars.locals.name_prefix

  eks_vars = read_terragrunt_config(find_in_parent_folders("eks.hcl"))
  network  = local.eks_vars.locals.network
  name     = local.eks_vars.locals.name
}

dependency "vpc" {
  config_path = "${dirname(find_in_parent_folders("region.hcl"))}/network/${local.network}/vpc"

  mock_outputs = {
    vpc_id          = "vpc-00000000000000000"
    public_subnets  = ["subnet-11111111111111111", "subnet-22222222222222222"]
    private_subnets = ["subnet-33333333333333333", "subnet-44444444444444444"]
  }
}

inputs = {
  name = format("%s-%s", local.name_prefix, local.name)

  kubernetes_version = "1.37"

  enabled_log_types                      = null
  create_cloudwatch_log_group            = true
  cloudwatch_log_group_retention_in_days = 7

  endpoint_private_access = true
  endpoint_public_access  = true

  security_group_name             = format("%s-eks", local.name)
  security_group_additional_rules = {}

  iam_role_use_name_prefix            = false
  security_group_use_name_prefix      = false
  encryption_policy_use_name_prefix   = false
  node_security_group_use_name_prefix = false
  authentication_mode                 = "API"
  addons = {
    coredns    = {}
    kube-proxy = {
      before_compute = true
    }
    vpc-cni    = {
      before_compute = true
    }
    #eks-pod-identity-agent = {}
  }

  vpc_id     = dependency.vpc.outputs.vpc_id
  subnet_ids = dependency.vpc.outputs.private_subnets

  eks_managed_node_groups = {
    system = {
      name     = "system-al2023"
      ami_type = "AL2023_x86_64_STANDARD"
      # Account guardrail (DenyExpensiveEC2InstanceTypes) only allows t2/t3/t3a up to *.medium.
      instance_types = ["t3.medium"]

      iam_role_name = format("%s-eks-system", local.name)
      iam_role_additional_policies = {
        AmazonSSMManagedInstanceCore = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore",
      }

      min_size     = 2
      max_size     = 3
      desired_size = 2

      # enable_bootstrap_user_data = true
      # user_data_template_path = format("%s/bootstrap.sh", get_working_dir())

      labels = {
        node-pool = "system"
      }

      block_device_mappings = {
        xvda = {
          device_name = "/dev/xvda"
          ebs = {
            volume_size           = 20
            volume_type           = "gp3"
            encrypted             = true
            delete_on_termination = true
          }
        }
      }

      iam_role_use_name_prefix        = false
      launch_template_use_name_prefix = false
      use_name_prefix                 = false
    }
  }
  enable_cluster_creator_admin_permissions = true
}

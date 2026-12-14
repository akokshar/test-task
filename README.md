# test-task infrastructure

Infrastructure for the Incode DevOps take-home task: an EKS-based platform on AWS, provisioned with Terraform/Terragrunt and handed over to Argo CD for everything that runs inside the cluster.

- **This repo** provisions the AWS foundation (VPC, EKS, IAM, ECR, Aurora PostgreSQL, ACM certificate) and the cluster "platform" components that must exist before GitOps can work: External Secrets, Karpenter (and its NodePool), Argo CD, and Argo CD's bootstrap objects.
- **[`akokshar/test-task-gitops`](https://github.com/akokshar/test-task-gitops)** is the GitOps repo. Argo CD syncs `apps/` from it (which holds `apps/us-east-1/lab-test`) via the `bootstrap` Application.

## How to use

1. [doc/Bootstrap.md](doc/Bootstrap.md): one-time account setup (state bucket, Terraform role, admin user, GitHub OIDC, local AWS profiles).
2. [doc/Deploy.md](doc/Deploy.md): deploy, verify, and tear down the infrastructure.

## Architecture

```text
                         GitHub
   ┌──────────────────────────────────────────────────┐
   │ test-task (this repo)        test-task-gitops    │
   │  PR  → terragrunt plan        apps/…/lab-test    │
   │  merge → terragrunt apply           ▲            │
   │  manual → deploy.yml (all)          │            │
   └──────┬───────────────────────────────┼───────────┘
          │ OIDC → role/Terraform         │ ssh deploy key
          ▼                               │
 AWS account "hiringlab" (us-east-1)      │
 ┌────────────────────────────────────────┼─────────────────────┐
 │ S3: lab-hiringlab-us-east-1-terraform-state                  │
 │ ECR: test-task-service   ACM: *.hiringlab.test (self-signed) │
 │                                        │                     │
 │ VPC lab-test 172.20.0.0/16 (2 AZs)     │                     │
 │  ├─ public  /24 ×2  ── NAT gateway (single), IGW             │
 │  └─ private /20 ×2                     │                     │
 │      ├─ Aurora PostgreSQL lab-test-service (creds in SM)     │
 │      └─ EKS lab-test (API auth mode, IRSA)                   │
 │          ├─ managed node group "system" (t3.medium ×2–3)     │
 │          ├─ karpenter         ─ IRSA ─► EC2 (t3.medium)      │
 │          ├─ external-secrets  ─ IRSA ─► Secrets Manager      │
 │          └─ argocd ◄── repo secret (from Secrets Manager) ───┘
 │                ├─ ingress: ALB argocd.hiringlab.test:443     │
 │                └─ Application "bootstrap" → everything else  │
 └──────────────────────────────────────────────────────────────┘
```

### Repository layout

```text
bootstrap/                  one-off Terraform: Terraform role, admin user, GitHub OIDC provider
infrastructure-live/
  root.hcl                  remote state (S3), generated AWS provider + versions
  common.hcl                name_prefix ("lab")
  _envcommon/               shared unit config (vpc, eks cluster, postgres, helm chart, k8s manifests, IAM policies)
  _modules/                 local modules (iam role/policy, helm-chart, yaml-manifest, ssh-key-pair, rds, ecr, self-signed certificate, …)
  hiringlab/                AWS account: account.hcl
    us-east-1/              region.hcl
      network/test/vpc      VPC
      ecr                   ECR repositories (test-task-service)
      certificate/wildcard-hiringlab  self-signed *.hiringlab.test certificate imported into ACM
      secrets/gitops-ssh-key  SSH key pair stored in Secrets Manager
      database/test/        rds.hcl (uses network "test")
        test-service        Aurora PostgreSQL (Serverless v2); credentials in Secrets Manager
      eks/test/             eks.hcl (cluster name "test", uses network "test")
        cluster             EKS cluster + system node group
        sa-roles/<name>     IRSA roles (karpenter, external-secrets, aws-load-balancer, aws-ebs-csi);
                            trusted service accounts listed in service-accounts.hcl
        external-secrets    helm release
        karpenter           helm release
        karpenter-config    EC2NodeClass and NodePool "default"
        argocd              helm release (ALB ingress)
        argocd-gitops       SecretStore, ExternalSecret (repo credentials), bootstrap Application
.github/workflows/          infra-pr-check.yml (plan), infra-pr-merge.yml (apply), deploy.yml (manual full apply)
```

Names are derived from the directory tree: account → region → component → environment. For example, the cluster in `eks/test` is `lab-test`, and the IRSA role in `sa-roles/karpenter` is `lab-test_karpenter`. To add an environment, copy a directory and adjust its `eks.hcl`/`env.hcl`.

## CI/CD

All workflows authenticate to AWS through GitHub OIDC (no stored keys) and assume `role/Terraform`.

| Workflow | Trigger | What it does |
|---|---|---|
| `infra-pr-check.yml` | PR opened / updated, touching `infrastructure-live/**` | Requires the PR to be rebased on its base branch, computes the units changed between base and head (Terragrunt git filter), and runs `terragrunt plan` on only those units. Runs in the `infrastructure-plan` environment. |
| `infra-pr-merge.yml` | PR merged | Re-runs the check workflow to produce saved plans, then applies exactly those plans in the `infrastructure` environment. Applies are serialized via the `infra-deploy` concurrency group. |
| `deploy.yml` | Manual (`workflow_dispatch`), `main` only | Runs `terragrunt run --all apply` on every unit (full deploy / drift fix) in the `infrastructure` environment, in the same `infra-deploy` concurrency group. |

## Design decisions

- **Terraform for the foundation, Argo CD for workloads.** Terraform installs only what GitOps depends on (secrets access, node autoscaling, Argo CD itself). Everything else is reconciled from the GitOps repo, so app changes don't need Terraform runs.
- **No long-lived credentials.** CI uses GitHub OIDC; pods use IRSA; Argo CD's repo SSH key is generated by Terraform, stored in Secrets Manager, and synced into the cluster by External Secrets.
- **Immutable OIDC subject.** The GitHub repo uses immutable `sub` claims (`repo:owner@id/name@id`), so a renamed or re-created repository with the same name cannot assume the role.

## Known gaps

**Scope not yet covered by this repo**
- Cache, backups, centralized logging and Prometheus/Grafana are not provisioned here. They are meant to come from the GitOps repo; Karpenter's values already expect a `prometheus-stack` ServiceMonitor release.
- The AWS Load Balancer Controller (and EBS CSI driver) are delivered by the GitOps repo; this repo only creates their IRSA roles. Argo CD's ALB ingress works only once the controller is running.
- `hiringlab.test` is not a real DNS zone and its certificate is self-signed, so the Argo CD ingress needs a local hosts entry and a trusted/ignored certificate.

**Security**
- A single `Terraform` role with `AdministratorAccess` is used for both PR plans and merge applies. Ideally the PR plan would use a read-only role, and only `main` (or the `infrastructure` environment) could assume the apply role. The trust policy currently accepts any ref in the repo (`:*`).
- The `admin` IAM user has `AdministratorAccess` attached directly. MFA is not enforced in code.
- External Secrets' `SecretStore` has no `auth` block, so it uses the controller's role, which can read **all** secrets in the account/region. Per-namespace stores should use their own service-account roles and narrower policies.
- The Argo CD repository secret sets `insecure: "true"`.
- The EKS API endpoint is public (`endpoint_public_access = true`) with no CIDR restriction.

**Constraints imposed by the hiring-lab AWS organization**
- An SCP / guardrail (`DenyExpensiveEC2InstanceTypes`) only allows `t2`/`t3`/`t3a` instances up to `medium`. Node groups and Karpenter NodePools must stay within that.
- An SCP denies `pricing:GetProducts`. Karpenter runs with `isolatedVPC: true` and uses its built-in price list.

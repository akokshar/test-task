# Bootstrap

One-time setup of the AWS account before anything in `infrastructure-live/` can be deployed. It creates:

- the S3 bucket for Terraform state,
- the `Terraform` IAM role (`AdministratorAccess`), assumable by the admin user and by GitHub Actions in this repo,
- the `alexander` IAM user (console access, `AdministratorAccess`),
- the GitHub Actions OIDC identity provider,
- the image builder role (`builder_role_name`), which GitHub Actions in `akokshar/test-task-service` assume to push container images to ECR.

The bootstrap state itself is stored in the same bucket under `bootstrap/terraform.tfstate`.

## Requirements

- AWS CLI v2 with `aws login` support
- Terraform `>= 1.9.8` (AWS provider pinned to `6.75.0`)
- `gh` CLI, for looking up the GitHub OIDC subject

## 1. Sign in as the account root user

This is the only step that uses root. Add to `~/.aws/config`:

```ini
[profile incode]
region = us-east-1
login_session = arn:aws:iam::777394163166:root
```

```bash
aws login --profile incode
```

Terraform 1.9.8 can't read `aws login` credentials directly, so export them for the bootstrap shell:

```bash
eval "$(aws configure export-credentials --profile incode --format env)"
aws sts get-caller-identity          # → arn:aws:iam::777394163166:root
```

## 2. Create the state bucket

The bootstrap stores its own state in this bucket, so the bucket has to exist first:

```bash
BUCKET=lab-hiringlab-us-east-1-terraform-state
aws s3api create-bucket --bucket "$BUCKET" --region us-east-1
aws s3api put-bucket-versioning --bucket "$BUCKET" --versioning-configuration Status=Enabled
aws s3api put-public-access-block --bucket "$BUCKET" \
  --public-access-block-configuration BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
```

The name follows `<name_prefix>-<account_name>-<region>-terraform-state` from `infrastructure-live/root.hcl`.

## 3. Check the GitHub OIDC subject

The repo uses GitHub's immutable subject claims. The trust policy must match the prefix GitHub actually issues:

```bash
gh api repos/<owner>/<repo>/actions/oidc/customization/sub --jq .sub_claim_prefix
# → repo:akokshar@15922455/test-task@1491155316
```

If it differs from `github_oidc_sub_prefix` in `bootstrap/variables.tf` (for example, in a fork), override it with `-var github_oidc_sub_prefix=...`.

Do the same for the service repo, which the image builder role trusts:

```bash
gh api repos/akokshar/test-task-service/actions/oidc/customization/sub --jq .sub_claim_prefix
# → repo:akokshar@15922455/test-task-service@1492945111   (builder_github_oidc_sub_prefix)
```

## 4. Apply

```bash
cd bootstrap
terraform init
terraform apply
```

## 5. Set up the admin user

```bash
terraform output admin_console_signin_url
terraform output -raw admin_initial_password
```

Sign in as `alexander` with the one-time password and set a new password when prompted. Then, in IAM → Users → alexander → Security credentials, register an MFA device. From now on, stop using root.

## 6. Configure local AWS profiles

Append to `~/.aws/config`:

```ini
# Sign-in identity: `aws login --profile incode-admin`
[profile incode-admin]
region = us-east-1
login_session = arn:aws:iam::777394163166:user/alexander

# Terraform role, assumed by the AWS CLI
[profile incode-terraform]
region = us-east-1
source_profile = incode-admin
role_arn = arn:aws:iam::777394163166:role/Terraform

# Use this one for terraform/terragrunt. Terraform 1.9.8 can't use `aws login`
# credentials, so the AWS CLI assumes the role and hands the credentials over.
[profile incode-tf]
region = us-east-1
credential_process = aws configure export-credentials --profile incode-terraform --format process
```

Check:

```bash
aws login --profile incode-admin
export AWS_PROFILE=incode-tf
aws sts get-caller-identity          # → assumed-role/Terraform/...
```

Always run `aws login` with `--profile incode-admin`. Running it while `AWS_PROFILE=incode-tf` is set fails with "already configured with Credential Process credentials".

## 7. Configure GitHub

In the repository settings, create the two environments the workflows use and add protection rules (for example, required reviewers on `infrastructure`):

- `infrastructure-plan`: used by the PR plan job
- `infrastructure`: used by the merge/apply job

## 8. Wire the image builder role into the service repo

The role (`bootstrap/imagebuilder.tf`) can:

- log in to ECR (`ecr:GetAuthorizationToken`),
- push and pull images in **any** ECR repository of this account, in any region.

It can be assumed only through GitHub OIDC by workflows in `akokshar/test-task-service` (any branch, tag or PR).

Get the role ARN:

```bash
terraform -chdir=bootstrap output -raw builder_role_arn
```

Use it in the service repo's build workflow:

```yaml
permissions:
  id-token: write        # required for OIDC
  contents: read

steps:
  - uses: aws-actions/configure-aws-credentials@v6
    with:
      role-to-assume: <builder_role_arn>
      aws-region: us-east-1
  - id: ecr
    uses: aws-actions/amazon-ecr-login@v2
  - run: |
      docker build -t ${{ steps.ecr.outputs.registry }}/<repository>:${{ github.sha }} .
      docker push ${{ steps.ecr.outputs.registry }}/<repository>:${{ github.sha }}
```

The ECR repository must already exist, because the role has no `ecr:CreateRepository`. Repositories encrypted with a customer-managed KMS key also need `kms:Decrypt` and `kms:GenerateDataKey` added to the role.

## Trade-offs

For simplicity, one admin role does both plan and apply. A production setup would split it:

- a read-only role for PR plans,
- an apply role that only `main` / the `infrastructure` environment can assume (narrow the `sub` condition from `:*` to `:environment:infrastructure`).

The image builder role is broad as well:

- it can push to any ECR repository in the account, not only the service's own;
- any branch or PR in the service repo can assume it, so unreviewed code can push images. Narrowing `sub` to `:ref:refs/heads/main` (or a release environment) and the resource to the service's repository would fix both.

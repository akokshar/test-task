# Bootstrap

- Set AWS Profile in ~/.aws/config
```text
[profile incode]
region=us-east-1
mfs_serial=arn:aws:iam::777394163166:mfa/alexander
```
- Login
```
export AWS_PROFILE=incode
aws login
```

# Terraform/GitHub_actions permissions

For simplicity: 
 
Create only one role with admin access to do both plan and apply. Idealy, separate roles would be required to allow:
- PR workflow to only have read permissions
- Only workflows running on main branch be able to change infrastructure

Create Terraform role, `admin` user, add Github OIDC provider: 
```bash
aws s3api create-bucket \
  --bucket lab-hiringlab-us-east-1-terraform-state \
  --region us-east-1

cd ./bootstrap/
terraform apply
```

After terraform apply do:
```bash
terraform output admin_console_signin_url
terraform output -raw admin_initial_password
```
Sign in as alexander and:
- set a new password when asked

NOTE: Terraform 1.9.8 can't use credentials from aws login, so it fails when it tries to sign in as incode-admin before assuming the role.

Update `~/.aws/config` by appending:
```text
[profile incode-admin]
region=us-east-1
login_session = arn:aws:iam::777394163166:user/alexander

[profile incode-terraform]
region=us-east-1
source_profile = incode-admin
role_arn = arn:aws:iam::777394163166:role/Terraform

[profile incode-tf]
region = us-east-1
credential_process = aws configure export-credentials --profile incode-terraform --format process
```

# Check

```bash
aws login --profile incode-admin
export AWS_PROFILE=incode-tf
aws sts get-caller-identity
```

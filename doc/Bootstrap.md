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

# Terraform permissions

For simplicity: 
 
Create only one role with admin access to do both plan and apply. Idealy, separate roles would be required to allow:
- PR workflow to only have read permissions
- Only workflows running on main branch be able to change infrastructure
 
Allow `arn:aws:iam::777394163166:root` to assume Terraform role. Has to be restricted.

Create Terraform role: 
```bash
aws s3api create-bucket \
  --bucket lab-hiringlab-us-east-1-terraform-state \
  --region us-east-1

cd ./bootstrap/
terraform apply
```

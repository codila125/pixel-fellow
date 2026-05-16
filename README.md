# Pixel Fellow

Pixel Fellow is an automated, event-driven image processing pipeline on AWS.
When an image is uploaded to a source S3 bucket, S3 invokes a Lambda function that uses Pillow to generate five pixelated variants at 8x8, 16x16, 32x32, 48x48, and 64x64 grid resolutions. The processed outputs are written to a separate S3 bucket.

## Architecture

- Source S3 bucket stores original uploads.
- Lambda function is triggered by `s3:ObjectCreated:*` events.
- Pillow pixelates each uploaded image into five variants.
- Processed S3 bucket stores the generated outputs.
- Terraform (`infra/terraform/`) provisions the full serverless stack.

## Repository Structure

```text
pixel-fellow/
├── docs/TECHNICAL.md              # Technical architecture and runtime flow
├── infra/terraform/               # IaC for S3, IAM, Lambda, logs, notifications
├── lambda/pixelate-image/app.py   # Lambda runtime
├── lambda/pixelate-image/requirements.txt
├── scripts/build_lambda_package.sh
├── Makefile
└── pyproject.toml
```

## Prerequisites

1. Python 3.12+
2. [uv](https://docs.astral.sh/uv/)
3. Terraform 1.5+
4. AWS CLI v2
5. AWS account with rights to create S3, IAM, and Lambda resources

## Fresh Machine Setup

1. Configure AWS credentials:

```bash
aws configure
```

2. Verify identity:

```bash
aws sts get-caller-identity
```

3. Install local tooling:

```bash
make install
```

## Deploy Infrastructure

1. Initialize Terraform:

```bash
make infra-init
```

2. Copy and edit variables if needed:

```bash
cp infra/terraform/terraform.tfvars.example infra/terraform/terraform.tfvars
```

3. Plan the deployment.
This automatically builds a Lambda-compatible package with Pillow before Terraform runs:

```bash
make infra-plan
```

If you switch Terraform to `lambda_architecture = "arm64"`, run the package-aware targets with the same architecture:

```bash
make infra-plan LAMBDA_ARCH=arm64
make infra-apply LAMBDA_ARCH=arm64
```

4. Apply:

```bash
make infra-apply
```

5. Review outputs:

```bash
terraform -chdir=infra/terraform output
```

## Upload Flow

After deployment, upload an image to the source bucket:

```bash
aws s3 cp ./example.png s3://<source-bucket>/uploads/example.png
```

Lambda writes these variants into the processed bucket:

- `processed/uploads/example/8x8.png`
- `processed/uploads/example/16x16.png`
- `processed/uploads/example/32x32.png`
- `processed/uploads/example/48x48.png`
- `processed/uploads/example/64x64.png`

## Developer Commands

```bash
make install
make lint
make format
make package
make infra-init
make infra-plan
make infra-apply
make destroy
```

## Security Notes

- Both buckets are private with public access blocked.
- Server-side encryption is enabled with SSE-S3.
- IAM policy is scoped to the Lambda function's required source-read and processed-write access.
- No AWS credentials are stored in the repository.

# Pixel Fellow: Technical Overview

## Architecture
Pixel Fellow is implemented as a serverless image processing workflow on AWS:
- Amazon S3 source bucket for original image uploads
- AWS Lambda for image transformation and orchestration
- Pillow (PIL) for pixelation logic
- Amazon S3 processed bucket for generated image variants
- CloudWatch Logs for runtime observability
- Terraform for infrastructure provisioning

## Repository Structure
```text
pixel-fellow/
├── infra/terraform/               # S3, IAM, Lambda, logs, notifications
├── lambda/pixelate-image/app.py   # Event handler and image processing logic
├── lambda/pixelate-image/requirements.txt
├── scripts/build_lambda_package.sh
└── docs/TECHNICAL.md
```

## Runtime Flow
1. An image is uploaded into the source S3 bucket.
2. S3 emits an `ObjectCreated` event.
3. Lambda downloads the source object.
4. Pillow generates five pixelated variants using 8x8, 16x16, 32x32, 48x48, and 64x64 intermediary grids.
5. Lambda stores the processed outputs in the processed S3 bucket under a deterministic prefix.
6. CloudWatch captures logs for each invocation.

## Packaging Model
Pillow includes native binaries, so the project builds a Lambda-compatible deployment package before Terraform plans or applies changes.

The build script:
- copies the Lambda source into `.build/pixelate-image`
- installs Linux-compatible Pillow wheels into the package directory
- allows `x86_64` or `arm64` packaging via `LAMBDA_ARCH`

The build architecture must match Terraform's `lambda_architecture` variable.

## Key Design Choices
- Separate source and processed buckets avoid recursive reprocessing.
- The Lambda keeps original image dimensions and applies low-resolution pixel grids before upscaling with nearest-neighbor resampling.
- Output keys preserve the source path so processed variants are easy to trace back to the original object.
- Unsupported or invalid uploads are skipped with warning logs instead of causing endless retries.

## Local Engineering Workflow
```bash
uv sync --all-groups
uv run ruff format .
uv run ruff check .
make package
```

## Deploy
```bash
terraform -chdir=infra/terraform init
make infra-plan
make infra-apply
```

## Operations
- `terraform -chdir=infra/terraform output source_bucket_name` returns the source upload bucket
- `terraform -chdir=infra/terraform output processed_bucket_name` returns the processed output bucket
- `terraform -chdir=infra/terraform output lambda_function_name` returns the Lambda function name

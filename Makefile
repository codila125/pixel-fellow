LAMBDA_ARCH ?= x86_64

.PHONY: install lint format package infra-init infra-plan infra-apply destroy tf-init tf-plan tf-apply tf-destroy

install:
	uv sync --all-groups

lint:
	uv run ruff check .

format:
	uv run ruff format .

package:
	./scripts/build_lambda_package.sh $(LAMBDA_ARCH)

infra-init:
	terraform -chdir=infra/terraform init

infra-plan: package
	terraform -chdir=infra/terraform plan

infra-apply: package
	terraform -chdir=infra/terraform apply

destroy:
	terraform -chdir=infra/terraform destroy

# Backward-compatible aliases
tf-init: infra-init

tf-plan: infra-plan

tf-apply: infra-apply

tf-destroy: destroy


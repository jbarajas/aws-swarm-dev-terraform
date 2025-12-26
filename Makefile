# =============================================================================
# AWS Swarm Lab - Makefile
# =============================================================================
# Usage:
#   make init     - Initialize OpenTofu
#   make plan     - Preview changes
#   make apply    - Deploy infrastructure
#   make destroy  - Tear down everything
#   make output   - Show all outputs
#   make ssh-1    - SSH to node 1
#   make inventory - Show Ansible inventory (YAML)
# =============================================================================

.PHONY: init plan apply destroy output clean ssh-1 ssh-2 ssh-3 ssh-4 inventory help ip fmt validate

# Default target
help:
	@echo ""
	@echo "╔══════════════════════════════════════════════════════════════════════════════╗"
	@echo "║                        AWS SWARM LAB - MAKEFILE                              ║"
	@echo "╠══════════════════════════════════════════════════════════════════════════════╣"
	@echo "║  Setup Commands:                                                             ║"
	@echo "║    make init       - Initialize Terraform                           ║"
	@echo "║    make ip         - Get your public IP (for whitelist_ip variable)          ║"
	@echo "║    make fmt        - Format terraform files                                  ║"
	@echo "║    make validate   - Validate terraform configuration                        ║"
	@echo "║                                                                              ║"
	@echo "║  Deployment Commands:                                                        ║"
	@echo "║    make plan       - Preview infrastructure changes                          ║"
	@echo "║    make apply      - Deploy the infrastructure                               ║"
	@echo "║    make destroy    - Tear down all infrastructure                            ║"
	@echo "║                                                                              ║"
	@echo "║  Info Commands:                                                              ║"
	@echo "║    make output     - Show all outputs (summary, SSH commands, etc.)          ║"
	@echo "║    make summary    - Show deployment summary only                            ║"
	@echo "║    make inventory  - Show Ansible inventory (YAML, copy & paste)              ║"
	@echo "║                                                                              ║"
	@echo "║  SSH Commands:                                                               ║"
	@echo "║    make ssh-1      - SSH to node 1                                           ║"
	@echo "║    make ssh-2      - SSH to node 2                                           ║"
	@echo "║    make ssh-3      - SSH to node 3                                           ║"
	@echo "║    make ssh-4      - SSH to node 4                                           ║"
	@echo "║                                                                              ║"
	@echo "║  Cleanup Commands:                                                           ║"
	@echo "║    make clean      - Remove local state and generated files                  ║"
	@echo "╚══════════════════════════════════════════════════════════════════════════════╝"
	@echo ""

# =============================================================================
# Setup Commands
# =============================================================================

init:
	@echo "Initializing OpenTofu..."
	terraform init

ip:
	@echo "Your public IP address:"
	@curl -s https://checkip.amazonaws.com
	@echo "/32"
	@echo ""
	@echo "Add this to your terraform.tfvars as: whitelist_ip = \"$$(curl -s https://checkip.amazonaws.com)/32\""

fmt:
	terraform fmt

validate: init
	terraform validate

# =============================================================================
# Deployment Commands
# =============================================================================

plan: init
	@echo "Planning infrastructure..."
	terraform plan

apply: init
	@echo "Deploying infrastructure..."
	terraform apply -auto-approve
	@echo ""
	@echo "Deployment complete! Run 'make output' to see connection details."

destroy:
	@echo "WARNING: This will destroy ALL infrastructure!"
	@echo "Press Ctrl+C to cancel, or wait 5 seconds to continue..."
	@sleep 5
	terraform destroy -auto-approve
	@echo ""
	@echo "Infrastructure destroyed."

# =============================================================================
# Info Commands
# =============================================================================

output:
	@terraform output -raw summary 2>/dev/null || echo "No infrastructure deployed. Run 'make apply' first."
	@terraform output -raw ssh_commands 2>/dev/null || true

summary:
	@terraform output -raw summary 2>/dev/null || echo "No infrastructure deployed. Run 'make apply' first."

inventory:
	@terraform output -raw ansible_inventory 2>/dev/null || echo "No infrastructure deployed. Run 'make apply' first."

# =============================================================================
# SSH Commands
# =============================================================================

ssh-1:
	@KEY=$$(terraform output -raw private_key_path 2>/dev/null) && \
	IP=$$(terraform output -json node_ips 2>/dev/null | jq -r '.[0]') && \
	ssh -i "$$KEY" ubuntu@"$$IP"

ssh-2:
	@KEY=$$(terraform output -raw private_key_path 2>/dev/null) && \
	IP=$$(terraform output -json node_ips 2>/dev/null | jq -r '.[1]') && \
	ssh -i "$$KEY" ubuntu@"$$IP"

ssh-3:
	@KEY=$$(terraform output -raw private_key_path 2>/dev/null) && \
	IP=$$(terraform output -json node_ips 2>/dev/null | jq -r '.[2]') && \
	ssh -i "$$KEY" ubuntu@"$$IP"

ssh-4:
	@KEY=$$(terraform output -raw private_key_path 2>/dev/null) && \
	IP=$$(terraform output -json node_ips 2>/dev/null | jq -r '.[3]') && \
	ssh -i "$$KEY" ubuntu@"$$IP"

# =============================================================================
# Cleanup Commands
# =============================================================================

clean:
	@echo "Removing local state and generated files..."
	rm -rf .terraform .terraform.lock.hcl
	rm -f terraform.tfstate terraform.tfstate.backup
	rm -f *.pem
	@echo "Clean complete. Run 'make init' to reinitialize."


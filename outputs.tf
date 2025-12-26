# =============================================================================
# Summary Output
# =============================================================================

output "summary" {
  description = "Lab deployment summary"
  value       = <<-EOT

    ╔══════════════════════════════════════════════════════════════════════════════╗
    ║                           LAB DEPLOYMENT SUMMARY                             ║
    ╠══════════════════════════════════════════════════════════════════════════════╣
    ║  Project:       ${var.project_name}
    ║  Region:        ${var.aws_region}
    ║  Instance Type: ${var.instance_type}
    ║  Ubuntu:        24.04 LTS (AMI: ${data.aws_ami.ubuntu.id})
    ║  Instances:     ${var.instance_count}
    ║  SSH Key:       ${local_file.private_key.filename}
    ╠══════════════════════════════════════════════════════════════════════════════╣
    ║  VPC CIDR:      ${var.vpc_cidr}
    ║  Subnet CIDR:   ${var.subnet_cidr}
    ║  Whitelist IPs: ${join(", ", var.whitelist_ips)}
    ╚══════════════════════════════════════════════════════════════════════════════╝

    INSTANCES:
    ${join("\n    ", [for i, instance in aws_instance.node : "Node ${i + 1}: ${instance.public_ip} (${instance.private_ip}) - ${instance.id}"])}

  EOT
}

# =============================================================================
# SSH Commands
# =============================================================================

output "ssh_commands" {
  description = "SSH commands for each node"
  value       = <<-EOT

    SSH COMMANDS (copy & paste):
    ────────────────────────────────────────────────────────────────────────────────
    ${join("\n    ", [for i, instance in aws_instance.node : "ssh -i ${local_file.private_key.filename} ubuntu@${instance.public_ip}  # Node ${i + 1}"])}
    ────────────────────────────────────────────────────────────────────────────────

  EOT
}

# =============================================================================
# Individual Outputs for Makefile SSH targets
# =============================================================================

output "node_ips" {
  description = "Public IPs of all nodes"
  value       = aws_instance.node[*].public_ip
}

output "private_key_path" {
  description = "Path to the SSH private key"
  value       = local_file.private_key.filename
}

# =============================================================================
# Ansible Inventory (YAML format - copy & paste)
# =============================================================================

output "ansible_inventory" {
  description = "Ansible inventory in YAML format (copy & paste to your inventory file)"
  value       = <<-EOT

# =============================================================================
# ANSIBLE INVENTORY (YAML) - Copy everything below this line
# =============================================================================
all:
  hosts:
${join("\n", [for i, instance in aws_instance.node : "    node${i + 1}:\n      ansible_host: ${instance.public_ip}\n      ansible_user: ubuntu\n      ansible_python_interpreter: /usr/bin/python3\n      ansible_ssh_private_key_file: ${abspath(local_file.private_key.filename)}\n      ansible_ssh_common_args: '-o StrictHostKeyChecking=no'"])}

swarm:
  children:
    swarm_managers:
    swarm_workers:

swarm_managers:
  hosts:
    node1: {}

swarm_workers:
  hosts:
${join("\n", [for i in range(1, var.instance_count) : "    node${i + 1}: {}"])}

vpn_gateway:
  hosts:
    node2: {}
# =============================================================================
  EOT
}


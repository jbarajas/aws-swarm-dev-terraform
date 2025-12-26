# AWS Swarm Dev Lab

A Terraform project for deploying a disposable Docker Swarm lab environment on AWS. Spin up 4 Ubuntu 24.04 nodes, run your experiments, and tear it all down cleanly.

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        VPC (10.0.0.0/16)                        │
│  ┌───────────────────────────────────────────────────────────┐  │
│  │              Public Subnet (10.0.1.0/24)                  │  │
│  │                                                           │  │
│  │   ┌─────────┐  ┌─────────┐  ┌─────────┐  ┌─────────┐     │  │
│  │   │  node1  │  │  node2  │  │  node3  │  │  node4  │     │  │
│  │   │ (mgr)   │  │ (worker)│  │ (worker)│  │ (worker)│     │  │
│  │   │ t3a.sm  │  │ t3a.sm  │  │ t3a.sm  │  │ t3a.sm  │     │  │
│  │   └─────────┘  └─────────┘  └─────────┘  └─────────┘     │  │
│  │        │            │            │            │           │  │
│  │        └────────────┴────────────┴────────────┘           │  │
│  │                    Security Group                         │  │
│  │              (SSH from whitelisted IPs)                   │  │
│  └───────────────────────────────────────────────────────────┘  │
│                              │                                   │
│                    ┌─────────┴─────────┐                        │
│                    │  Internet Gateway  │                        │
│                    └─────────┬─────────┘                        │
└──────────────────────────────┼──────────────────────────────────┘
                               │
                          Your IP
                     (Whitelisted Access)
```

## Features

- **4 Ubuntu 24.04 LTS nodes** with 2GB RAM each (t3a.small)
- **20GB gp3 storage** per node (enough for Docker)
- **Isolated VPC** with public subnet
- **Security group** with IP whitelisting for SSH
- **Auto-generated SSH key** saved locally
- **Ansible inventory output** in YAML format (copy & paste ready)
- **Fully disposable** - complete cleanup with `make destroy`

## Prerequisites

- [Terraform](https://www.terraform.io/downloads.html) >= 1.6.0 (or [OpenTofu](https://opentofu.org/))
- [AWS CLI](https://aws.amazon.com/cli/) configured with credentials
- `jq` (for SSH helper commands)
- `curl` (for IP detection)

## Quick Start

### 1. Configure AWS Credentials

Create an IAM user with the required permissions (see [IAM Policy](#iam-policy) below) and configure a profile:

```bash
aws configure --profile terraform-dev-swarm
```

### 2. Set Up Variables

```bash
# Copy the example file
cp terraform.tfvars.example terraform.tfvars

# Get your public IP
curl -s https://checkip.amazonaws.com

# Edit terraform.tfvars with your values
```

### 3. Deploy

```bash
make init      # Initialize Terraform
make plan      # Preview changes
make apply     # Deploy infrastructure
```

### 4. Connect

```bash
make ssh-1     # SSH to node 1 (swarm manager)
make ssh-2     # SSH to node 2
make ssh-3     # SSH to node 3
make ssh-4     # SSH to node 4
```

### 5. Get Ansible Inventory

```bash
make inventory   # Outputs YAML inventory for copy/paste
```

### 6. Tear Down

```bash
make destroy   # Destroys ALL resources (5 second warning)
```

## Configuration

Edit `terraform.tfvars` to customize your deployment:

| Variable | Description | Default |
|----------|-------------|---------|
| `aws_profile` | AWS CLI profile name | `null` (uses default) |
| `whitelist_ips` | List of IPs allowed SSH access (CIDR format) | **Required** |
| `project_name` | Prefix for all resource names | `swarm-lab` |
| `aws_region` | AWS region to deploy in | `us-west-2` |
| `instance_count` | Number of Ubuntu nodes | `4` |
| `instance_type` | EC2 instance type | `t3a.small` |
| `root_volume_size` | Root volume size in GB | `20` |
| `vpc_cidr` | VPC CIDR block | `10.0.0.0/16` |
| `subnet_cidr` | Subnet CIDR block | `10.0.1.0/24` |

### Example terraform.tfvars

```hcl
aws_profile    = "terraform-dev-swarm"
whitelist_ips  = ["203.0.113.50/32", "198.51.100.25/32"]
project_name   = "dev-swarm-node"
aws_region     = "us-west-2"
instance_count = 4
instance_type  = "t3a.small"
root_volume_size = 20
```

## Makefile Commands

| Command | Description |
|---------|-------------|
| `make help` | Show all available commands |
| `make init` | Initialize Terraform |
| `make plan` | Preview infrastructure changes |
| `make apply` | Deploy the infrastructure |
| `make destroy` | Tear down all infrastructure |
| `make output` | Show deployment summary and SSH commands |
| `make summary` | Show deployment summary only |
| `make inventory` | Show Ansible inventory (YAML format) |
| `make ssh-1` | SSH to node 1 |
| `make ssh-2` | SSH to node 2 |
| `make ssh-3` | SSH to node 3 |
| `make ssh-4` | SSH to node 4 |
| `make ip` | Show your current public IP |
| `make fmt` | Format Terraform files |
| `make validate` | Validate Terraform configuration |
| `make clean` | Remove local state and generated files |

## Outputs

After deployment, these outputs are available:

| Output | Description |
|--------|-------------|
| `summary` | Deployment summary with all details |
| `ssh_commands` | Ready-to-use SSH commands for each node |
| `ansible_inventory` | YAML-formatted Ansible inventory |
| `node_ips` | List of public IPs for all nodes |
| `private_key_path` | Path to the SSH private key file |

### Ansible Inventory Format

The `make inventory` command outputs a YAML inventory like this:

```yaml
all:
  hosts:
    node1:
      ansible_host: 52.10.20.30
      ansible_user: ubuntu
      ansible_python_interpreter: /usr/bin/python3
      ansible_ssh_private_key_file: /path/to/key.pem
      ansible_ssh_common_args: '-o StrictHostKeyChecking=no'
    node2:
      ...

swarm:
  children:
    swarm_managers:
    swarm_workers:

swarm_managers:
  hosts:
    node1: {}

swarm_workers:
  hosts:
    node2: {}
    node3: {}
    node4: {}

vpn_gateway:
  hosts:
    node2: {}
```

## IAM Policy

Create an IAM policy named `TerraformLabInfrastructure` with these permissions:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "EC2InstanceManagement",
      "Effect": "Allow",
      "Action": [
        "ec2:RunInstances",
        "ec2:TerminateInstances",
        "ec2:StartInstances",
        "ec2:StopInstances",
        "ec2:RebootInstances",
        "ec2:ModifyInstanceAttribute",
        "ec2:Describe*"
      ],
      "Resource": "*"
    },
    {
      "Sid": "EC2KeyPairManagement",
      "Effect": "Allow",
      "Action": [
        "ec2:CreateKeyPair",
        "ec2:DeleteKeyPair",
        "ec2:DescribeKeyPairs",
        "ec2:ImportKeyPair"
      ],
      "Resource": "*"
    },
    {
      "Sid": "VPCManagement",
      "Effect": "Allow",
      "Action": [
        "ec2:CreateVpc",
        "ec2:DeleteVpc",
        "ec2:ModifyVpcAttribute",
        "ec2:DescribeVpcs",
        "ec2:DescribeVpcAttribute"
      ],
      "Resource": "*"
    },
    {
      "Sid": "SubnetManagement",
      "Effect": "Allow",
      "Action": [
        "ec2:CreateSubnet",
        "ec2:DeleteSubnet",
        "ec2:ModifySubnetAttribute",
        "ec2:DescribeSubnets"
      ],
      "Resource": "*"
    },
    {
      "Sid": "InternetGatewayManagement",
      "Effect": "Allow",
      "Action": [
        "ec2:CreateInternetGateway",
        "ec2:DeleteInternetGateway",
        "ec2:AttachInternetGateway",
        "ec2:DetachInternetGateway",
        "ec2:DescribeInternetGateways"
      ],
      "Resource": "*"
    },
    {
      "Sid": "RouteTableManagement",
      "Effect": "Allow",
      "Action": [
        "ec2:CreateRouteTable",
        "ec2:DeleteRouteTable",
        "ec2:CreateRoute",
        "ec2:DeleteRoute",
        "ec2:ReplaceRoute",
        "ec2:AssociateRouteTable",
        "ec2:DisassociateRouteTable",
        "ec2:DescribeRouteTables"
      ],
      "Resource": "*"
    },
    {
      "Sid": "SecurityGroupManagement",
      "Effect": "Allow",
      "Action": [
        "ec2:CreateSecurityGroup",
        "ec2:DeleteSecurityGroup",
        "ec2:AuthorizeSecurityGroupIngress",
        "ec2:AuthorizeSecurityGroupEgress",
        "ec2:RevokeSecurityGroupIngress",
        "ec2:RevokeSecurityGroupEgress",
        "ec2:DescribeSecurityGroups",
        "ec2:DescribeSecurityGroupRules"
      ],
      "Resource": "*"
    },
    {
      "Sid": "NetworkInterfaceManagement",
      "Effect": "Allow",
      "Action": [
        "ec2:CreateNetworkInterface",
        "ec2:DeleteNetworkInterface",
        "ec2:DescribeNetworkInterfaces",
        "ec2:ModifyNetworkInterfaceAttribute"
      ],
      "Resource": "*"
    },
    {
      "Sid": "EBSVolumeManagement",
      "Effect": "Allow",
      "Action": [
        "ec2:CreateVolume",
        "ec2:DeleteVolume",
        "ec2:AttachVolume",
        "ec2:DetachVolume",
        "ec2:DescribeVolumes",
        "ec2:ModifyVolume"
      ],
      "Resource": "*"
    },
    {
      "Sid": "TagManagement",
      "Effect": "Allow",
      "Action": [
        "ec2:CreateTags",
        "ec2:DeleteTags",
        "ec2:DescribeTags"
      ],
      "Resource": "*"
    },
    {
      "Sid": "AccountAttributes",
      "Effect": "Allow",
      "Action": [
        "ec2:DescribeAccountAttributes"
      ],
      "Resource": "*"
    }
  ]
}
```

## File Structure

```
.
├── README.md                  # This file
├── Makefile                   # Convenience commands
├── versions.tf                # Provider requirements
├── variables.tf               # Input variable definitions
├── main.tf                    # VPC, subnet, security group, etc.
├── instances.tf               # EC2 instances and SSH key
├── outputs.tf                 # Output definitions
├── terraform.tfvars.example   # Example configuration
├── terraform.tfvars           # Your configuration (git-ignored)
├── .gitignore                 # Git ignore rules
└── *.pem                      # SSH private key (git-ignored)
```

## Security Notes

- **SSH Key**: Auto-generated and saved locally as `<project_name>-key.pem`
- **State File**: Contains sensitive data - keep secure or use remote backend
- **IP Whitelist**: Only whitelisted IPs can SSH to nodes
- **Inter-node**: All nodes can communicate freely within the VPC

## Cost Estimate

Running 4x t3a.small instances in us-west-2:
- ~$0.02/hour per instance
- ~$0.08/hour total (~$60/month if running 24/7)

**Tip**: Use `make destroy` when not using the lab to save costs!

## Troubleshooting

### Permission Errors
If you see `UnauthorizedOperation` errors, your IAM policy is missing permissions. Check the [IAM Policy](#iam-policy) section and ensure all actions are included.

### SSH Connection Refused
- Verify your IP is in `whitelist_ips` (use `make ip` to check)
- Wait 1-2 minutes after deployment for instances to fully boot
- Check security group rules in AWS Console

### Terraform State Issues
```bash
make clean      # Remove local state
make init       # Reinitialize
```

## License

MIT


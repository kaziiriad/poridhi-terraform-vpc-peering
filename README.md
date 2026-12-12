# Terraform Remote State, State Locking & VPC Peering

Region: `ap-southeast-1` (Singapore)

## Project Structure

```text
.
├── backend/              # Part 1: Local-state bootstrap for S3 remote state + DynamoDB lock table
├── modules/
│   └── vpc/              # Part 3: Reusable VPC module (VPC, public subnet, IGW, route table)
├── main/                 # Parts 2–5: Remote backend, VPC-A & VPC-B, VPC peering, SGs, AL2023 EC2s
└── evidence/             # Parts 6–7: Saved CLI verification outputs for all submission checklist items
```

## Quick Start

1. **Bootstrap remote state backend (`backend/`):**
   ```bash
   cd backend
   terraform init
   terraform apply
   ```
2. **Create a local SSH key pair (gitignored) and `main/terraform.tfvars`:**
   ```bash
   mkdir -p keys
   ssh-keygen -t ed25519 -f keys/vpc-peering-key -N ""
   cp main/terraform.tfvars.example main/terraform.tfvars
   # Set my_ip to your current public IPv4 address (curl -4 ifconfig.me)
   ```
3. **Initialize and apply the main stack (`main/`):**
   ```bash
   cd main
   terraform init
   terraform validate
   terraform apply
   ```

## Evidence Index (`evidence/`)

| Checklist Item | Evidence File |
| :--- | :--- |
| S3 state object with versioning, encryption (`AES256`), and public access block | `evidence/s3-state-and-versioning.txt` |
| `aws dynamodb describe-table` showing `LockID` (`S`) & `PAY_PER_REQUEST` | `evidence/dynamodb-describe-table.json` |
| Concurrent `terraform plan` failing with `Error acquiring the state lock` | `evidence/state-lock-error.txt` |
| `aws dynamodb scan` showing the active lock item and `ID` | `evidence/dynamodb-lock-scan.json` |
| Stuck lock simulation and `terraform force-unlock <LOCK_ID>` recovery | `evidence/force-unlock.txt` |
| `aws ec2 describe-vpc-peering-connections` showing `active` status | `evidence/vpc-peering-connection.json` |
| Route tables for both VPC-A and VPC-B (IGW + peering routes) | `evidence/route-tables.json` |
| `aws ec2 describe-instances` showing free-tier `t3.micro` instances & tags | `evidence/ec2-instances.json` |
| Two-way private IP ping (`EC2-A -> EC2-B` and `EC2-B -> EC2-A`, 0% loss) | `evidence/ping-two-way.txt` |
| Route removal ping failure (100% loss) and recovery after restore (0% loss) | `evidence/ping-route-removal-test.txt` |

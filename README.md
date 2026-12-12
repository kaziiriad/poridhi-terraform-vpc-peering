# Terraform Remote State, State Locking & AWS VPC Peering

Production-style Infrastructure as Code (IaC) solution for provisioning a shared **Terraform remote state backend (S3 + DynamoDB)** and using it to deploy **two isolated AWS VPCs connected via VPC Peering** in `ap-southeast-1` (Singapore), verified end-to-end with state-locking tests, `force-unlock` recovery, two-way private-IP ICMP tests, and route-removal proof.

---

## Architecture

```mermaid
flowchart LR
  subgraph Bootstrap["Part 1: backend/ (Local State)"]
    S3["S3 State Bucket<br/>Versioning + AES256<br/>Public Access Blocked"]
    DDB["DynamoDB Lock Table<br/>LockID (S) · PAY_PER_REQUEST"]
  end

  subgraph Main["Parts 2–5: main/ (Remote S3 Backend)"]
    subgraph VPCA["VPC-A · 10.0.0.0/16"]
      SUBA["Public Subnet<br/>10.0.1.0/24"]
      EC2A["EC2-A (AL2023 · t3.micro)<br/>SG-A: SSH my_ip/32 · ICMP 10.1.0.0/16"]
      IGWA["Internet Gateway A"]
      SUBA --- EC2A
      SUBA --- IGWA
    end

    subgraph VPCB["VPC-B · 10.1.0.0/16"]
      SUBB["Public Subnet<br/>10.1.1.0/24"]
      EC2B["EC2-B (AL2023 · t3.micro)<br/>SG-B: SSH my_ip/32 · ICMP 10.0.0.0/16"]
      IGWB["Internet Gateway B"]
      SUBB --- EC2B
      SUBB --- IGWB
    end

    PCX(("VPC Peering<br/>auto_accept = true<br/>status: active"))
    VPCA <-->|"Bidirectional Routes"| PCX <-->|"Bidirectional Routes"| VPCB
  end

  Main -. "State & Locking" .-> S3
  Main -. "LockID" .-> DDB
```

---

## Key Design Decisions

- **Separated Bootstrap (`backend/`) vs. Workload (`main/`)**: Solves the chicken-and-egg problem by bootstrapping the versioned, encrypted, private S3 bucket and DynamoDB lock table with local state once, then storing `main/` state remotely at `iac/vpc-peering/terraform.tfstate`.
- **Reusable VPC Module (`modules/vpc/`)**: Called twice (`vpc_a`, `vpc_b`) to guarantee consistent VPC, subnet, IGW, and route table configuration with non-overlapping CIDRs.
- **Standalone `aws_route` Resources**: Both the default `0.0.0.0/0` IGW route (inside `modules/vpc`) and cross-VPC peering routes (in `main/peering.tf`) use standalone `aws_route` resources—preventing Terraform inline-vs-standalone route table conflicts.
- **Zero Hardcoded AMIs, CIDRs, or Credentials**:
  - Dynamically resolves the latest Amazon Linux 2023 x86_64 AMI via SSM Parameter Store (`/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64`).
  - Parameterizes region, all CIDRs, instance type, and SSH source IP (`var.my_ip`).
  - Uses AWS SDK/CLI credential chain (`AWS_PROFILE`) instead of hardcoded keys or profile names in `.tf` files.
- **Built-In Guardrails**:
  - `var.instance_type` includes a `validation` block allowing only verified free-tier-eligible x86_64 instance types (`t3.micro` default, 8 GiB `gp3` root volume).
  - `var.my_ip` includes a `validation` block rejecting invalid formats and `0.0.0.0`.
  - Provider-level `default_tags` ensures every AWS resource is tagged with `Project`, `Env`, and `ManagedBy = "terraform"`.

---

## Network & Resource Summary

| Component | VPC-A | VPC-B |
| :--- | :--- | :--- |
| **VPC CIDR** | `10.0.0.0/16` | `10.1.0.0/16` |
| **Public Subnet** | `10.0.1.0/24` | `10.1.1.0/24` |
| **Internet Access** | Dedicated IGW + `0.0.0.0/0` route | Dedicated IGW + `0.0.0.0/0` route |
| **Peering Route** | `10.1.0.0/16` → VPC Peering Connection | `10.0.0.0/16` → VPC Peering Connection |
| **Security Group** | `SG-A`: TCP 22 from `${var.my_ip}/32`, ICMP from `10.1.0.0/16` | `SG-B`: TCP 22 from `${var.my_ip}/32`, ICMP from `10.0.0.0/16` |
| **EC2 Instance** | `EC2-A` — AL2023 (`t3.micro`, 8 GiB `gp3`) | `EC2-B` — AL2023 (`t3.micro`, 8 GiB `gp3`) |

---

## Repository Structure

```text
.
├── .gitignore                        # Excludes *.tfstate, .terraform/, *.tfvars, SSH keys
├── README.md
├── backend/                          # Part 1: Local-state S3 + DynamoDB bootstrap
│   ├── main.tf
│   ├── outputs.tf
│   ├── providers.tf
│   ├── variables.tf
│   └── versions.tf
├── modules/
│   └── vpc/                          # Part 3: Reusable VPC module
│       ├── main.tf
│       ├── outputs.tf
│       └── variables.tf
├── main/                             # Parts 2–5: Remote backend, VPCs, peering, SGs, EC2s
│   ├── backend.tf
│   ├── compute.tf
│   ├── main.tf
│   ├── outputs.tf
│   ├── peering.tf
│   ├── providers.tf
│   ├── terraform.tfvars.example
│   ├── variables.tf
│   └── versions.tf
└── evidence/                         # Parts 6–7: CLI verification outputs
    ├── dynamodb-describe-table.json
    ├── dynamodb-lock-scan.json
    ├── ec2-instances.json
    ├── force-unlock.txt
    ├── ping-route-removal-test.txt
    ├── ping-two-way.txt
    ├── route-tables.json
    ├── s3-state-and-versioning.txt
    ├── state-lock-error.txt
    └── vpc-peering-connection.json
```

---

## Quick Start

### Prerequisites
- Terraform `>= 1.5.0`
- AWS CLI configured with permissions in `ap-southeast-1`

### 1. Bootstrap the Remote Backend (`backend/`)
```bash
cd backend
terraform init
terraform validate
terraform apply
```
Note the output `s3_bucket_name` and `dynamodb_table_name`, and ensure they match `main/backend.tf` (or pass them via `-backend-config`).

### 2. Generate a Local SSH Key Pair & Configure Variables
```bash
mkdir -p keys
ssh-keygen -t ed25519 -f keys/vpc-peering-key -N ""
chmod 600 keys/vpc-peering-key

cp main/terraform.tfvars.example main/terraform.tfvars
# Set my_ip to your current public IPv4 address: curl -4 -s https://ifconfig.me
```

### 3. Deploy the Main Stack (`main/`)
```bash
cd main
terraform init
terraform fmt -check -recursive ..
terraform validate
terraform apply
```

### 4. Verify State Locking & Connectivity
- **State locking**: Start `terraform apply` (with a pending change) in Terminal 1 and hold at the prompt; run `terraform plan` in Terminal 2 to observe `Error acquiring the state lock`, and inspect the active lock row with `aws dynamodb scan --table-name <table_name> --region ap-southeast-1`.
- **Two-way private ping**: SSH into `EC2-A` and `EC2-B` using `keys/vpc-peering-key` and `ping -c 4 <peer_private_ip>` from both sides (`0% packet loss`).
- **Peering route proof**: Toggle `-var="enable_peering_route_a_to_b=false"` to confirm `100% packet loss`, then restore `true` to confirm recovery.

### 5. Safe Teardown Order
Always destroy `main/` **before** `backend/` so Terraform can access remote state cleanly:
```bash
terraform -chdir=main destroy
# Empty all S3 object versions in the state bucket, then:
terraform -chdir=backend destroy
```

---

## Verification Evidence (`evidence/`)

| Requirement | Verified Result | Evidence File |
| :--- | :--- | :--- |
| S3 remote state object & bucket hardening | 7 state object versions at `iac/vpc-peering/terraform.tfstate`, versioning `Enabled`, `AES256`, all 4 public access blocks `true` | [s3-state-and-versioning.txt](evidence/s3-state-and-versioning.txt) |
| DynamoDB lock table schema | Hash key `LockID` (`S`), `PAY_PER_REQUEST` | [dynamodb-describe-table.json](evidence/dynamodb-describe-table.json) |
| Concurrent state lock rejection | `Error: Error acquiring the state lock` (`ConditionalCheckFailedException`) | [state-lock-error.txt](evidence/state-lock-error.txt) |
| Active lock item in DynamoDB | Lock row with UUID `12d0132c-57da-b311-1eb9-b76a07a4a311` | [dynamodb-lock-scan.json](evidence/dynamodb-lock-scan.json) |
| Stuck lock recovery | Stale lock `9aebc764-8d8f-ce8f-f3c6-dfb6388c5dda` cleared via `terraform force-unlock` | [force-unlock.txt](evidence/force-unlock.txt) |
| Active VPC peering connection | `pcx-002c79dab4228ad94` status `active` | [vpc-peering-connection.json](evidence/vpc-peering-connection.json) |
| Bidirectional VPC route tables | Local, IGW (`0.0.0.0/0`), and peering routes in both VPCs | [route-tables.json](evidence/route-tables.json) |
| EC2 instance types & tags | Both `EC2-A` and `EC2-B` running `t3.micro` with `Project`, `Env`, `ManagedBy=terraform` | [ec2-instances.json](evidence/ec2-instances.json) |
| Two-way private-IP ping | `EC2-A → EC2-B` and `EC2-B → EC2-A` both `4/4 received, 0% packet loss` | [ping-two-way.txt](evidence/ping-two-way.txt) |
| Route-removal failure & recovery | `100% packet loss` after removing VPC-A peering route; `0% packet loss` after restoring | [ping-route-removal-test.txt](evidence/ping-route-removal-test.txt) |

---

## Compliance Checklist

- [x] `backend/` and `main/` Terraform stacks with reusable `modules/vpc`
- [x] No `*.tfstate`, `.terraform/`, `*.tfvars`, or SSH key files committed
- [x] No hardcoded AWS credentials or AMI IDs in `.tf` files
- [x] SSH restricted to `${var.my_ip}/32` (never `0.0.0.0/0`)
- [x] Free-tier `var.instance_type` enforced with a `validation` block
- [x] Passed `terraform fmt -check -recursive` and `terraform validate`

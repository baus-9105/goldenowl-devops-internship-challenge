# Golden Owl DevOps Internship Challenge

End-to-end containerized deployment of a Node.js Express application on AWS using **Docker**, **GitHub Actions (CI/CD with OIDC)**, and **Terraform (IaC)** with Multi-AZ High Availability, Auto Scaling, vulnerability scanning, and automatic rollback.

---

## Live Deployment

- **Deployment URL:** `http://app-lb-1047278145.ap-southeast-2.elb.amazonaws.com/`
- **Expected Response (`HTTP 200`):**
  ```json
  {
    "message": "Welcome warriors to Golden Owl!"
  }
  ```

---

## Visual Flow Diagram

> Manually created architecture and CI/CD workflow diagram:

![CI/CD Workflow and AWS Architecture Diagram](docs/architecture-diagram.png)

<!-- TODO: Save your hand-drawn diagram (Draw.io / Excalidraw / Eraser) to docs/architecture-diagram.png or update the path above -->

---

## Repository Structure

```text
.
├── .github/
│   └── workflows/
│       ├── ci.yml                  # CI: lint, format, unit tests, Docker build, Trivy scan
│       └── cd.yml                  # CD: OIDC auth, ECR push, LT version, ASG refresh + auto-rollback
├── docs/                           # Manually created architecture & CI/CD diagram
├── src/                            # Node.js Express application
│   ├── Dockerfile                  # Multi-stage, distroless, non-root Dockerfile
│   ├── .dockerignore
│   ├── index.js
│   ├── routes/
│   ├── server/
│   └── tests/
└── terraform/                      # AWS Infrastructure as Code (Terraform >= 1.15)
    ├── main.tf                     # Root module wiring (network, alb, compute)
    ├── providers.tf
    ├── variables.tf
    ├── outputs.tf
    ├── terraform.tfvars.example
    ├── ecr.tf                      # ECR repository, scan-on-push, lifecycle policy
    ├── iam_ec2.tf                  # EC2 IAM role (ECR ReadOnly + SSM Session Manager)
    ├── iam_github_oidc.tf          # GitHub Actions OIDC provider & least-privilege CD role
    └── modules/
        ├── network/                # VPC, Multi-AZ public/private subnets, IGW, NAT GWs, SGs
        ├── alb/                    # Application Load Balancer, Target Group, Listener
        └── compute/                # Launch Template, ASG, CPU Target Tracking Policy
```

---

## Docker Image Optimization

The application image is built from [`src/Dockerfile`](src/Dockerfile) with strict size and security optimizations:

- **Multi-stage build:** Installs production dependencies in `node:22-bookworm-slim` and copies only `node_modules` and application code into the final runtime stage.
- **Distroless non-root runtime:** Uses `gcr.io/distroless/nodejs22-debian13:nonroot` (no shell, no package manager, minimal CVE surface, runs as `nonroot` user).
- **Supply-chain pinning:** Base images are pinned by immutable `@sha256` digests.
- **Production-only dependencies:** Moved dev-only packages (`nodemon`, `eslint-plugin-jest`) to `devDependencies` in [`src/package.json`](src/package.json) and installed runtime dependencies with `npm ci --omit=dev && npm cache clean --force`.
- **Lean build context:** [`src/.dockerignore`](src/.dockerignore) excludes `node_modules/`, `tests/`, linting/formatting configs, `.env*`, `.git`, and `Dockerfile`.

### Image Size Comparison

| Build Approach | Base Image | Final Image Size |
|---|---|---|
| Standard single-stage (reference) | `node:22` | ~1.1 GB |
| **Optimized multi-stage (this repo)** | **`gcr.io/distroless/nodejs22-debian13:nonroot`** | **55.6 MB** compressed content size (217 MB local disk usage) |

---

## Cloud Architecture & Infrastructure as Code (Terraform)

All AWS resources are provisioned via modular Terraform in [`terraform/`](terraform/):

| Layer | Module / File | Key Implementation Details |
|---|---|---|
| **Networking** | [`terraform/modules/network`](terraform/modules/network/main.tf) | VPC (`10.0.0.0/16`), 2 Public Subnets & 2 Private Subnets across 2 AZs, Internet Gateway, **per-AZ NAT Gateways** for HA outbound access. Strict Security Group chaining (`alb-sg` allows HTTP `:80` from `0.0.0.0/0`; `app-sg` allows `:80` **only from `alb-sg`**, no SSH port `22`). |
| **Load Balancing** | [`terraform/modules/alb`](terraform/modules/alb/main.tf) | Internet-facing Application Load Balancer in Public Subnets forwarding traffic to Target Group with HTTP `/` health checks (`200`, interval `30s`). |
| **Compute & Auto Scaling** | [`terraform/modules/compute`](terraform/modules/compute/main.tf) | Launch Template using latest Amazon Linux 2023 AMI (`t3.micro`, **IMDSv2 enforced**). Auto Scaling Group (`min=2`, `max=4`, `desired=2`) deployed strictly in **Private Subnets** with ELB health checks, **`TargetTrackingScaling` policy** (`ASGAverageCPUUtilization = 60%`), and Rolling Instance Refresh with `auto_rollback = true`. |
| **Container Registry** | [`terraform/ecr.tf`](terraform/ecr.tf) | Amazon ECR repository (`goldenowl-app`) with `scan_on_push = true`, AES-256 encryption, and a Lifecycle Policy keeping only the **5 most recent images**. |
| **IAM & Security** | [`terraform/iam_ec2.tf`](terraform/iam_ec2.tf), [`terraform/iam_github_oidc.tf`](terraform/iam_github_oidc.tf) | **No SSH keys & no static AWS access keys.** EC2 instances use an IAM Instance Profile with `AmazonEC2ContainerRegistryReadOnly` and `AmazonSSMManagedInstanceCore` (debug via SSM Session Manager). GitHub Actions authenticates via **OIDC** (`sts:AssumeRoleWithWebIdentity`) restricted to the repository's `production` environment, with least-privilege permissions (`iam:PassRole` scoped strictly to the EC2 role and `ec2.amazonaws.com`). |

### State Drift Protection (`lifecycle`)
- `aws_launch_template.app` uses `ignore_changes = [default_version, user_data]` so subsequent `terraform apply` runs do not revert application versions deployed by CD.
- `aws_autoscaling_group.app` uses `create_before_destroy = true` and `ignore_changes = [desired_capacity, launch_template[0].version]` so Terraform respects active Auto Scaling counts and CD-managed template versions.

---

## CI/CD Pipelines (GitHub Actions)

### Continuous Integration — [`.github/workflows/ci.yml`](.github/workflows/ci.yml)
- **Trigger:** Automatically runs on `push` to `feature/**` branches.
- **Concurrency:** Cancels outdated in-progress runs on the same branch (`cancel-in-progress: true`).
- **Jobs:**
  1. `quality-and-test`: Node.js 22 with npm caching → `npm ci` → Prettier formatting check (`npm run format:check`) → ESLint (`npm run lint:check`) → Jest + Supertest unit tests (`npm test`).
  2. `docker-build-and-scan` (depends on `quality-and-test`): Builds the production Docker image and scans it with **Trivy** (`CRITICAL,HIGH`, `ignore-unfixed: true`).

### Continuous Deployment — [`.github/workflows/cd.yml`](.github/workflows/cd.yml)
- **Trigger:** Runs on `push` to `master` (and manually via `workflow_dispatch` with an optional `skip_refresh` flag).
- **Concurrency:** Serializes deployments (`cancel-in-progress: false`) to prevent overlapping rollouts.
- **Deployment Flow:**
  1. Validates required GitHub Environment variables (`LAUNCH_TEMPLATE_ID`, `ASG_NAME`).
  2. Authenticates to AWS via **GitHub OIDC** inside the `production` environment (no long-lived secrets).
  3. Builds and pushes the Docker image to Amazon ECR using Buildx + GitHub Actions cache, tagging with both immutable `<git-sha>` and `latest`.
  4. Creates a new EC2 Launch Template version sourced from `$Default` (always branching from the last known-good version) with updated `user_data` to pull and run the new container.
  5. Starts an **ASG Rolling Instance Refresh** (`MinHealthyPercentage: 50`, `InstanceWarmup: 90`) using `--desired-configuration` pointing to the explicit version number with **`AutoRollback: true`**.
  6. Polls refresh status:
     - On `Successful`: promotes the new version to Launch Template `$Default`.
     - On health-check failure: waits for AWS Auto Scaling to complete `RollbackInProgress` → `RollbackSuccessful`, prints `StatusReason`, and fails the workflow while production remains healthy on the previous version.
  7. Runs an HTTP `200` smoke test against the ALB endpoint and publishes a deployment summary to `$GITHUB_STEP_SUMMARY`.

---

## Bonus Features Implemented

- [x] **Infrastructure defined with Terraform** (modular VPC, ALB, ASG, ECR, IAM, OIDC)
- [x] **Image vulnerability scanning in CI** (Trivy scan in `ci.yml` + ECR `scan_on_push`)
- [x] **Automatic rollback on failed deployment** (AWS EC2 Auto Scaling Instance Refresh `AutoRollback` with explicit version tracking)
- [ ] **HTTPS on the Load Balancer** *(not enabled since no custom domain is attached; ACM does not issue public certificates for default `*.elb.amazonaws.com` DNS names. The ALB module is structured to easily add an ACM certificate + `:443` HTTPS listener with `:80` → `:443` redirect when a domain is provided.)*

---

## Running & Deploying

### 1. Run Locally
```bash
cd src
npm ci
npm run format:check
npm run lint:check
npm test
npm start
```
Verify locally:
```bash
curl http://localhost:3000/
# {"message":"Welcome warriors to Golden Owl!"}
```

### 2. Provision Infrastructure with Terraform
```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your AWS region, AZs, and github_repo ("owner/repo")

terraform init
terraform plan
terraform apply
```

### 3. Configure GitHub Actions Environment (`production`)
Create a GitHub Environment named **`production`** (recommended: restrict deployment branches to `master`) and populate values from `terraform output`:

| Type | Name | Source (`terraform output`) |
|---|---|---|
| **Secret** | `AWS_CD_ROLE_ARN` | `github_cd_role_arn` |
| **Variable** | `LAUNCH_TEMPLATE_ID` | `launch_template_id` |
| **Variable** | `ASG_NAME` | `asg_name` |
| **Variable** | `ALB_DNS_NAME` | `alb_dns_name` |

> Make sure `env.AWS_REGION` in [`.github/workflows/cd.yml`](.github/workflows/cd.yml) matches `region` in your `terraform.tfvars`.

### 4. Tear Down Infrastructure
```bash
cd terraform
terraform destroy
```
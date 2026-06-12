# RDICIDR Terraform Infrastructure

Multi-environment infrastructure-as-code using Terraform modules for deploying the RDICIDR application to AWS ECS on Fargate with Application Load Balancer (ALB).

## Directory Structure

```
terraform/
├── modules/
│   └── ecs-app/                    # Reusable ECS application module
│       ├── main.tf                 # Core infrastructure resources
│       ├── variables.tf            # Module input variables
│       └── outputs.tf              # Module output values
├── environments/
│   ├── devel/                      # Development environment
│   │   ├── main.tf                 # Devel environment configuration
│   │   ├── variables.tf            # Devel defaults (1 task, 7-day logs)
│   │   ├── outputs.tf              # Devel outputs
│   │   └── terraform.tfvars        # Devel variable overrides
│   ├── stage/                      # Staging environment
│   │   ├── main.tf                 # Stage environment configuration
│   │   ├── variables.tf            # Stage defaults (2 tasks, 14-day logs)
│   │   ├── outputs.tf              # Stage outputs
│   │   └── terraform.tfvars        # Stage variable overrides
│   └── prod/                       # Production environment
│       ├── main.tf                 # Prod environment configuration
│       ├── variables.tf            # Prod defaults (3 tasks, 30-day logs)
│       ├── outputs.tf              # Prod outputs
│       └── terraform.tfvars        # Prod variable overrides
├── backend.tf                      # Remote backend (DEPRECATED - see below)
├── variables.tf                    # Old root variables (DEPRECATED)
├── outputs.tf                      # Old root outputs (DEPRECATED)
└── terraform.tfvars.example        # Example (DEPRECATED)
```

**Note**: The old root-level Terraform files (`backend.tf`, `main.tf`, `variables.tf`, `outputs.tf`) are now superseded by the modular structure. You can safely ignore them or delete them.

## Architecture

Each environment deploys:
- **AWS ECR**: Private Docker image registry
- **AWS ECS Cluster**: Container orchestration on Fargate
- **Application Load Balancer**: Public-facing HTTP load balancer
- **Security Groups**: Separate ALB and ECS service security groups with restricted ingress
- **IAM Roles**: ECS task execution role with ECR and CloudWatch permissions
- **CloudWatch Logs**: Environment-specific log groups with configurable retention

## Quick Start

### Prerequisites

1. **AWS Account** with S3 and DynamoDB access:
   ```bash
   # Create S3 bucket for state
   aws s3api create-bucket --bucket rdicidr-terraform-state --region us-east-1

   # Enable versioning
   aws s3api put-bucket-versioning \
     --bucket rdicidr-terraform-state \
     --versioning-configuration Status=Enabled

   # Create DynamoDB table for state locking
   aws dynamodb create-table \
     --table-name terraform-locks \
     --attribute-definitions AttributeName=LockID,AttributeType=S \
     --key-schema AttributeName=LockID,KeyType=HASH \
     --provisioned-throughput ReadCapacityUnits=5,WriteCapacityUnits=5 \
     --region us-east-1
   ```

2. **AWS Credentials** configured:
   ```bash
   aws configure
   # or set environment variables:
   export AWS_ACCESS_KEY_ID=your_key
   export AWS_SECRET_ACCESS_KEY=your_secret
   ```

3. **Terraform** installed (>= 1.0)

4. **Docker** installed for building images

### Deploy to Devel Environment

```bash
cd terraform/environments/devel

# Initialize
terraform init

# Review changes
terraform plan

# Deploy
terraform apply

# Get outputs
terraform output
```

### Deploy to Stage Environment

```bash
cd terraform/environments/stage

# Initialize
terraform init

# Review changes
terraform plan

# Deploy
terraform apply

# Get outputs
terraform output
```

```bash
cd terraform/environments/prod

# Initialize
terraform init

# Review changes
terraform plan

# Deploy
terraform apply

# Get outputs
terraform output
```

## Branching & Deployment Strategy

### Git Workflow

1. **Feature Development**
   - Create `feature/*` branches from `devel`
   - Push code and create Pull Request to `devel`
   - CI pipeline runs on PR
   - If CI succeeds → Auto-deploys to **devel** environment

2. **Staging Release**
   - Create Pull Request from `devel` → `stage`
   - CI pipeline runs on PR
   - If CI succeeds → Auto-deploys to **stage** environment
   - Manual testing/QA in stage environment

3. **Production Release**
   - Create Pull Request from `stage` → `main`
   - CI pipeline runs on PR
   - If CI succeeds → Auto-deploys to **prod** environment
   - Production is now live

### Environment Mapping

| Branch | Environment | Auto-Deploy | Resources |
|--------|-------------|-------------|-----------|
| `feature/*` | devel | ✅ On PR to devel | 1 task, 256 CPU, 512 MB |
| `devel` | devel | ✅ On push | 1 task, 256 CPU, 512 MB |
| `stage` | stage | ✅ On PR to stage | 2 tasks, 512 CPU, 1 GB |
| `main` | prod | ✅ On PR to main | 3 tasks, 512 CPU, 1 GB |

### GitHub Actions Automation

- **CI Pipeline** (`.github/workflows/ci.yaml`): Runs tests/lint/build on all branches and PRs
- **Deploy Pipeline** (`.github/workflows/deploy.yaml`): Triggers on CI success via `workflow_run`

## Environment Differences

### Development (devel)

| Setting | Value |
|---------|-------|
| Branch | devel, feature/* |
| Tasks | 1 |
| CPU | 256 |
| Memory | 512 MB |
| Log Retention | 7 days |
| Use Case | Active development, testing features |

### Staging (stage)

| Setting | Value |
|---------|-------|
| Branch | stage |
| Tasks | 2 |
| CPU | 512 |
| Memory | 1 GB |
| Log Retention | 14 days |
| Use Case | Pre-production testing, QA validation |

### Production (prod)

| Setting | Value |
|---------|-------|
| Branch | main |
| Tasks | 3 |
| CPU | 512 |
| Memory | 1 GB |
| Log Retention | 30 days |
| Use Case | Production, high availability |

### Customization

Edit `terraform/environments/{env}/variables.tf` to change defaults, then override via `terraform.tfvars`:

```hcl
# terraform/environments/devel/terraform.tfvars
desired_count     = 2
task_cpu          = "512"
task_memory       = "1024"
log_retention_days = 14
```

## Container Image Management

### Using Auto-Created ECR Repository

By default, Terraform creates an ECR repository named `{app_name}-{environment}`:

```bash
# Get ECR repository URL
ECR_URL=$(cd terraform/environments/dev && terraform output -raw ecr_repository_url)

# Build Docker image
docker build -t rdicidr:latest ..

# Tag image for ECR
docker tag rdicidr:latest $ECR_URL:latest

# Login to ECR
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin $ECR_URL

# Push image
docker push $ECR_URL:latest
```

### Using Custom ECR Repository

Override `container_image` variable:

```hcl
# terraform/environments/devel/terraform.tfvars
container_image = "123456789012.dkr.ecr.us-east-1.amazonaws.com/custom-repo:v1.0.0"
```

## Deployment Steps

### 1. Deploy Infrastructure

```bash
cd terraform/environments/devel
terraform init
terraform apply
```

### 2. Get Outputs

```bash
terraform output alb_dns_name
terraform output ecr_repository_url
```

### 3. Build and Push Container Image

```bash
docker build -t rdicidr:latest ..
docker tag rdicidr:latest $(terraform output -raw ecr_repository_url):latest
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin $(terraform output -raw ecr_repository_url)
docker push $(terraform output -raw ecr_repository_url):latest
```

### 4. Verify Deployment

```bash
# Wait 1-2 minutes for tasks to become healthy
curl http://$(terraform output -raw alb_dns_name)

# Check logs
aws logs tail /ecs/rdicidr-devel --follow
```

## Monitoring

### View ECS Service Status

```bash
aws ecs describe-services \
  --cluster rdicidr-devel-cluster \
  --services rdicidr-devel-service \
  --region us-east-1
```

### Check ALB Target Health

```bash
aws elbv2 describe-target-health \
  --target-group-arn $(cd terraform/environments/dev && terraform output -raw target_group_arn) \
  --region us-east-1
```

### View CloudWatch Logs

```bash
aws logs tail /ecs/rdicidr-dev --follow
```

## Health Checks

The application exposes a health check endpoint at `/health`:
- **Path**: `/health`
- **Expected Response**: HTTP 200 with "ok" body
- **Check Interval**: Every 30 seconds
- **Healthy Threshold**: 3 consecutive successes
- **Unhealthy Threshold**: 3 consecutive failures

This is implemented in `nginx.conf` and validated by the ALB.

## State Management

### Remote Backend

Both dev and prod use the same S3 backend with different keys:
- **Dev State**: `s3://rdicidr-terraform-state/dev/terraform.tfstate`
- **Prod State**: `s3://rdicidr-terraform-state/prod/terraform.tfstate`

State is encrypted and locked via DynamoDB to prevent concurrent modifications.

### Local State (Not Recommended for Production)

If you haven't set up the remote backend, Terraform uses local state in `terraform.tfstate`. This is fine for development but **not recommended for production**.

## Cleanup

### Destroy Devel Environment

```bash
cd terraform/environments/devel
terraform destroy
```

### Destroy Stage Environment

```bash
cd terraform/environments/stage
terraform destroy
```

### Destroy Prod Environment

```bash
cd terraform/environments/prod
terraform destroy
```

**⚠️ Warning**: Destroying infrastructure will delete all resources including the ALB, ECS service, and ECR repository (if empty).

## Troubleshooting

### Tasks Not Becoming Healthy

```bash
# Check CloudWatch logs
aws logs tail /ecs/rdicidr-devel --follow

# Verify health endpoint
curl http://$ALB_DNS/health

# Check ECS task status
aws ecs describe-tasks \
  --cluster rdicidr-devel-cluster \
  --tasks <task-arn> \
  --region us-east-1
```

### State Lock Issues

If Terraform is stuck waiting for a lock:

```bash
# View locks in DynamoDB
aws dynamodb scan --table-name terraform-locks

# Force unlock (use with caution)
terraform force-unlock <lock-id>
```

### ALB Not Responding

1. Verify security groups allow traffic from ALB to ECS:
   ```bash
   aws ec2 describe-security-groups --group-ids sg-xxx
   ```

2. Check ALB is in the public subnets:
   ```bash
   aws elbv2 describe-load-balancers
   ```

3. Verify tasks are running:
   ```bash
   aws ecs describe-services --cluster rdicidr-devel-cluster --services rdicidr-devel-service
   ```

## Module Inputs

### Required Variables

None - all variables have defaults.

### Optional Variables

| Variable | Type | Default | Description |
|----------|------|---------|-------------|
| `container_image` | string | "" | Custom ECR image URI (empty = auto-create) |
| `container_port` | number | 80 | Container port |
| `container_environment` | list(map(string)) | [] | Environment variables for task |
| `health_check_path` | string | "/health" | Health check endpoint |
| `desired_count` | number | env-specific | Number of tasks |
| `task_cpu` | string | env-specific | ECS task CPU (256, 512, 1024, 2048, 4096) |
| `task_memory` | string | env-specific | ECS task memory (512, 1024, 2048, ...) |
| `log_retention_days` | number | env-specific | CloudWatch log retention |

## Module Outputs

| Output | Description |
|--------|-------------|
| `alb_dns_name` | DNS name of the load balancer |
| `cluster_name` | ECS cluster name |
| `service_name` | ECS service name |
| `ecr_repository_url` | ECR repository URL for pushing images |
| `log_group_name` | CloudWatch log group name |
| `application_url` | Full application URL (http://alb-dns) |

## Resources Created

Each environment creates:
- 1× AWS ECR repository
- 1× AWS ECS cluster
- 1× AWS ECS task definition
- 1× AWS ECS service (with ALB integration)
- 2× AWS security groups (ALB + ECS)
- 1× AWS Application Load Balancer
- 1× AWS ALB target group
- 1× AWS ALB listener
- 1× IAM role (ECS task execution)
- 1× IAM role policy
- 1× CloudWatch log group

## Best Practices

1. **Always review plans before applying**: `terraform plan -out=tfplan`
2. **Use workspace for additional environments**: `terraform workspace new staging`
3. **Tag all resources** for cost tracking and management
4. **Enable state encryption** and versioning in S3
5. **Use DynamoDB locking** to prevent concurrent modifications
6. **Test in dev first** before promoting to prod
7. **Keep sensitive data** (passwords, keys) in AWS Secrets Manager, not in Terraform
8. **Use terraform.tfvars.example** as template for local overrides

## Additional Resources

- [AWS ECS Documentation](https://docs.aws.amazon.com/ecs/)
- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [Terraform Modules](https://www.terraform.io/language/modules)
- [Application Load Balancer](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/)

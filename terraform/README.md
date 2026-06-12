# Terraform Infrastructure Deployment

This directory contains Terraform configuration to deploy the RDICIDR application to AWS ECS on Fargate with an Application Load Balancer (ALB).

## Architecture

- **Compute**: AWS ECS on Fargate with 2+ tasks
- **Container Registry**: AWS ECR (automatically created by Terraform)
- **Load Balancing**: Application Load Balancer (ALB) for public accessibility
- **Networking**: Default VPC with automatic subnet selection
- **Logging**: CloudWatch Logs with 30-day retention
- **State Management**: S3 remote backend with DynamoDB state locking

## Prerequisites

### Local Setup
1. Install Terraform (>= 1.0)
2. Configure AWS credentials:
   ```bash
   aws configure
   # or set environment variables:
   export AWS_ACCESS_KEY_ID=your_key
   export AWS_SECRET_ACCESS_KEY=your_secret
   ```

### AWS Account Setup
1. Create S3 bucket for Terraform state:
   ```bash
   aws s3api create-bucket \
     --bucket rdicidr-terraform-state \
     --region us-east-1
   
   # Enable versioning
   aws s3api put-bucket-versioning \
     --bucket rdicidr-terraform-state \
     --versioning-configuration Status=Enabled
   ```

2. Create DynamoDB table for state locking:
   ```bash
   aws dynamodb create-table \
     --table-name terraform-locks \
     --attribute-definitions AttributeName=LockID,AttributeType=S \
     --key-schema AttributeName=LockID,KeyType=HASH \
     --provisioned-throughput ReadCapacityUnits=5,WriteCapacityUnits=5 \
     --region us-east-1
   ```

3. Build and push Docker image to ECR (created automatically by Terraform):
   ```bash
   # After terraform apply, get ECR repo URL from outputs
   ECR_URL=$(terraform output -raw ecr_repository_url)
   
   docker build -t rdicidr:latest ..
   docker tag rdicidr:latest $ECR_URL:latest
   
   # Login to ECR
   aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin $ECR_URL
   
   # Push image
   docker push $ECR_URL:latest
   ```

## Files

- **backend.tf**: Remote state configuration (S3 + DynamoDB)
- **main.tf**: Core infrastructure (ECS, ALB, IAM, Security Groups)
- **variables.tf**: Input variables with descriptions
- **outputs.tf**: Output values (ALB DNS name, cluster name)
- **terraform.tfvars.example**: Example configuration (copy to terraform.tfvars)

## Deployment

### 1. Create Configuration
```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars (leave container_image empty to use auto-created ECR)
```

### 2. Initialize
```bash
terraform init
```

### 3. Plan & Apply
```bash
terraform plan -out=tfplan
terraform apply tfplan
```

### 4. Get ECR Repository URL
```bash
terraform output ecr_repository_url
# Output example: 123456789012.dkr.ecr.us-east-1.amazonaws.com/rdicidr
```

### 5. Build and Push Docker Image
```bash
# Build image
docker build -t rdicidr:latest ..

# Get ECR repo URL
ECR_URL=$(terraform output -raw ecr_repository_url)

# Tag image
docker tag rdicidr:latest $ECR_URL:latest

# Login to ECR
aws ecr get-login-password --region us-east-1 | \
  docker login --username AWS --password-stdin $ECR_URL

# Push image
docker push $ECR_URL:latest
```

### 6. Verify Deployment
```bash
# Get ALB DNS name
terraform output alb_dns_name

# Wait 1-2 minutes for tasks to become healthy, then test
curl http://$(terraform output -raw alb_dns_name)
```

## Continuous Deployment

GitHub Actions automatically deploys infrastructure changes:

1. **Trigger**: Push to `main` branch or changes to `terraform/` directory
2. **Plan**: Terraform plan is generated and commented on PRs
3. **Apply**: Automatic apply on successful plan (main branch only)
4. **Output**: ALB DNS name published to workflow summary

### GitHub Secrets Required
- `AWS_ACCESS_KEY_ID`: AWS access key
- `AWS_SECRET_ACCESS_KEY`: AWS secret key
- `CONTAINER_IMAGE`: ECR image URI (e.g., 123456789012.dkr.ecr.us-east-1.amazonaws.com/rdicidr:latest)

## Monitoring

### Check Health Status
```bash
# Get ECS service status
aws ecs describe-services \
  --cluster rdicidr-cluster \
  --services rdicidr-service \
  --region us-east-1

# Check ALB target health
aws elbv2 describe-target-health \
  --target-group-arn arn:aws:elasticloadbalancing:us-east-1:123456789012:targetgroup/rdicidr-tg/abc123 \
  --region us-east-1

# View CloudWatch logs
aws logs tail /ecs/rdicidr --follow --region us-east-1
```

### Health Check
The application exposes a health check endpoint at `/health` which:
- Returns `200 OK` with body "ok"
- Is checked every 30 seconds
- Requires 3 consecutive healthy responses before marking task as healthy

## Cleanup

To destroy all infrastructure:
```bash
terraform destroy
```

## Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `aws_region` | AWS region | us-east-1 |
| `app_name` | Application name (used in resource names) | rdicidr |
| `container_image` | Custom ECR image URI (leave empty for auto-created repo) | "" (auto-created) |
| `container_port` | Port the app listens on | 80 |
| `health_check_path` | Health check endpoint | /health |
| `desired_count` | Number of ECS tasks | 2 |

## Troubleshooting

### Tasks not becoming healthy
1. Check CloudWatch logs: `aws logs tail /ecs/rdicidr --follow`
2. Verify health endpoint responds: `curl http://alb-dns/health`
3. Check ECS task security group allows ALB traffic
4. Verify container_image is correct and accessible

### Terraform state conflicts
- Remote state is locked during operations
- DynamoDB locks prevent concurrent applies
- If lock is stuck, check AWS DynamoDB console

### ALB not responding
- Verify security groups allow traffic
- Check ECS service has running tasks
- Wait 2-3 minutes for ALB to route traffic

## Additional Resources

- [Terraform AWS Provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
- [AWS ECS](https://docs.aws.amazon.com/ecs/)
- [Application Load Balancer](https://docs.aws.amazon.com/elasticloadbalancing/latest/application/)

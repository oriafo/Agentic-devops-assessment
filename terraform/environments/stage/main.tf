terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  backend "s3" {
    bucket         = "rdicidr-terraform-state-ade"
    key            = "stage/terraform.tfstate"
    region         = "us-east-1"
    use_lockfile   = true
    encrypt        = true
  }
}

provider "aws" {
  region = var.aws_region
}

module "ecs_app" {
  source = "../../modules/ecs-app"

  aws_region            = var.aws_region
  app_name              = var.app_name
  environment           = "stage"
  container_image       = var.container_image
  container_port        = var.container_port
  container_environment = var.container_environment
  health_check_path     = var.health_check_path
  desired_count         = var.desired_count
  task_cpu              = var.task_cpu
  task_memory           = var.task_memory
  log_retention_days    = var.log_retention_days
}

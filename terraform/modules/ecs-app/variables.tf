variable "aws_region" {
  type        = string
  description = "AWS region for deployment"
}

variable "app_name" {
  type        = string
  description = "Application name"
}

variable "environment" {
  type        = string
  description = "Deployment environment (devel, stage, prod)"
}

variable "container_image" {
  type        = string
  description = "ECR image URI (optional - will use auto-created ECR repo if empty)"
  default     = ""
}

variable "container_port" {
  type        = number
  description = "Port the container listens on"
  default     = 80
}

variable "container_environment" {
  type        = list(map(string))
  description = "Environment variables for ECS task"
  default     = []
}

variable "health_check_path" {
  type        = string
  description = "Health check endpoint path"
  default     = "/"
}

variable "desired_count" {
  type        = number
  description = "Number of ECS tasks to run"
  default     = 2
}

variable "task_cpu" {
  type        = string
  description = "ECS task CPU (256, 512, 1024, 2048, 4096)"
  default     = "256"
}

variable "task_memory" {
  type        = string
  description = "ECS task memory in MB (512, 1024, 2048, 3072, 4096, 5120, 6144, 7168, 8192)"
  default     = "512"
}

variable "log_retention_days" {
  type        = number
  description = "CloudWatch log retention in days"
  default     = 30
}

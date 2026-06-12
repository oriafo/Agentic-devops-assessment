variable "aws_region" {
  type        = string
  description = "AWS region for deployment"
  default     = "us-east-1"
}

variable "app_name" {
  type        = string
  description = "Application name"
  default     = "rdicidr"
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
  default     = "/health"
}

variable "desired_count" {
  type        = number
  description = "Number of ECS tasks to run"
  default     = 2
}

variable "task_cpu" {
  type        = string
  description = "ECS task CPU (256, 512, 1024, 2048, 4096)"
  default     = "512"
}

variable "task_memory" {
  type        = string
  description = "ECS task memory in MB"
  default     = "1024"
}

variable "log_retention_days" {
  type        = number
  description = "CloudWatch log retention in days"
  default     = 14
}

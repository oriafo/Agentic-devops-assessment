output "alb_dns_name" {
  value       = module.ecs_app.alb_dns_name
  description = "DNS name of the load balancer"
}

output "cluster_name" {
  value       = module.ecs_app.cluster_name
  description = "ECS cluster name"
}

output "service_name" {
  value       = module.ecs_app.service_name
  description = "ECS service name"
}

output "ecr_repository_url" {
  value       = module.ecs_app.ecr_repository_url
  description = "ECR repository URL for pushing Docker images"
}

output "log_group_name" {
  value       = module.ecs_app.log_group_name
  description = "CloudWatch log group name"
}

output "application_url" {
  value       = "http://${module.ecs_app.alb_dns_name}"
  description = "Application URL"
}

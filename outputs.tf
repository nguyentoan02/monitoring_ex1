output "sns_topic_arn" {
  description = "ARN of the SNS topic used for CPU alerts."
  value       = aws_sns_topic.cpu_alert.arn
}

output "email_subscription_endpoint" {
  description = "Email endpoint subscribed to the SNS topic."
  value       = aws_sns_topic_subscription.email.endpoint
}

output "alarm_name" {
  description = "Name of the CloudWatch alarm."
  value       = aws_cloudwatch_metric_alarm.cpu_high.alarm_name
}

output "monitor_instance_id" {
  description = "EC2 instance ID attached to the alarm."
  value       = local.monitor_instance_id
}

output "test_instance_public_ip" {
  description = "Public IP of the optional test instance."
  value       = var.create_test_instance ? aws_instance.test[0].public_ip : null
}

output "lab_vpc_id" {
  description = "Dedicated VPC ID for the lab."
  value       = var.create_test_instance && var.create_lab_network ? aws_vpc.lab[0].id : null
}

output "lab_subnet_id" {
  description = "Dedicated public subnet ID for the lab."
  value       = var.create_test_instance && var.create_lab_network ? aws_subnet.lab_public[0].id : null
}

output "lab_security_group_id" {
  description = "Dedicated security group ID for the lab instance."
  value       = var.create_test_instance && var.create_lab_network ? aws_security_group.lab_instance[0].id : null
}

output "ssm_instance_profile_name" {
  description = "IAM instance profile attached to the test instance for SSM access."
  value       = var.create_test_instance ? aws_iam_instance_profile.ec2_ssm[0].name : null
}

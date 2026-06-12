variable "aws_region" {
  description = "AWS region for all resources."
  type        = string
  default     = "ap-southeast-1"
}

variable "alert_email" {
  description = "Email address that will receive SNS alerts."
  type        = string
  default     = "nvtvlog234@gmail.com"
}

variable "topic_name" {
  description = "SNS topic name for CPU alerts."
  type        = string
  default     = "cpu-alert-topic"
}

variable "alarm_name" {
  description = "CloudWatch alarm name."
  type        = string
  default     = "ec2-cpu-high-alarm"
}

variable "instance_id" {
  description = "Existing EC2 instance ID to monitor. Leave null if creating a test instance."
  type        = string
  default     = null
}

variable "create_test_instance" {
  description = "Create a test EC2 instance if no existing instance is available."
  type        = bool
  default     = false
}

variable "subnet_id" {
  description = "Existing subnet ID for the optional test EC2 instance when not creating lab networking."
  type        = string
  default     = null
}

variable "security_group_ids" {
  description = "Existing security groups for the optional test EC2 instance when not creating lab networking."
  type        = list(string)
  default     = []
}

variable "create_lab_network" {
  description = "Create a dedicated VPC, subnet, route table, internet gateway, and security group for the lab."
  type        = bool
  default     = true
}

variable "vpc_cidr" {
  description = "CIDR block for the dedicated lab VPC."
  type        = string
  default     = "10.50.0.0/16"
}

variable "public_subnet_cidr" {
  description = "CIDR block for the dedicated public subnet."
  type        = string
  default     = "10.50.1.0/24"
}

variable "availability_zone" {
  description = "Availability zone for the dedicated public subnet."
  type        = string
  default     = "ap-southeast-1a"
}

variable "instance_type" {
  description = "Instance type for the optional test EC2 instance."
  type        = string
  default     = "t3.micro"
}

variable "cpu_threshold" {
  description = "CPU threshold percentage that triggers the alarm."
  type        = number
  default     = 80
}

variable "period_seconds" {
  description = "CloudWatch alarm period in seconds."
  type        = number
  default     = 300
}

variable "evaluation_periods" {
  description = "Number of evaluation periods for the alarm."
  type        = number
  default     = 1
}

variable "datapoints_to_alarm" {
  description = "Datapoints required to trigger the alarm."
  type        = number
  default     = 1
}

variable "alarm_description" {
  description = "Description for the CloudWatch alarm."
  type        = string
  default     = "Send email when EC2 CPU is above 80 percent for one 5-minute datapoint."
}

variable "enable_ok_notification" {
  description = "Send an SNS notification when the alarm returns to OK."
  type        = bool
  default     = true
}

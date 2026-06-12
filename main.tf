provider "aws" {
  region = var.aws_region
}

resource "terraform_data" "inputs" {
  input = {
    create_test_instance = var.create_test_instance
    create_lab_network   = var.create_lab_network
    instance_id          = var.instance_id
    subnet_id            = var.subnet_id
  }

  lifecycle {
    precondition {
      condition     = var.create_test_instance || var.instance_id != null
      error_message = "Set instance_id for an existing EC2 instance, or enable create_test_instance."
    }

    precondition {
      condition = !var.create_test_instance || var.create_lab_network || (
        var.subnet_id != null && length(var.security_group_ids) > 0
      )
      error_message = "When create_test_instance is true and create_lab_network is false, you must provide subnet_id and at least one security_group_id."
    }
  }
}

data "aws_ami" "amazon_linux_2023" {
  count       = var.create_test_instance ? 1 : 0
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }
}

resource "aws_vpc" "lab" {
  count                = var.create_test_instance && var.create_lab_network ? 1 : 0
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "cpu-alarm-lab-vpc"
  }
}

resource "aws_internet_gateway" "lab" {
  count  = var.create_test_instance && var.create_lab_network ? 1 : 0
  vpc_id = aws_vpc.lab[0].id

  tags = {
    Name = "cpu-alarm-lab-igw"
  }
}

resource "aws_subnet" "lab_public" {
  count                   = var.create_test_instance && var.create_lab_network ? 1 : 0
  vpc_id                  = aws_vpc.lab[0].id
  cidr_block              = var.public_subnet_cidr
  availability_zone       = var.availability_zone
  map_public_ip_on_launch = true

  tags = {
    Name = "cpu-alarm-lab-public-subnet"
  }
}

resource "aws_route_table" "lab_public" {
  count  = var.create_test_instance && var.create_lab_network ? 1 : 0
  vpc_id = aws_vpc.lab[0].id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.lab[0].id
  }

  tags = {
    Name = "cpu-alarm-lab-public-rt"
  }
}

resource "aws_route_table_association" "lab_public" {
  count          = var.create_test_instance && var.create_lab_network ? 1 : 0
  subnet_id      = aws_subnet.lab_public[0].id
  route_table_id = aws_route_table.lab_public[0].id
}

resource "aws_security_group" "lab_instance" {
  count       = var.create_test_instance && var.create_lab_network ? 1 : 0
  name        = "cpu-alarm-lab-sg"
  description = "Security group for CPU alarm lab instance"
  vpc_id      = aws_vpc.lab[0].id

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "cpu-alarm-lab-sg"
  }
}

data "aws_iam_policy" "ssm_managed_instance_core" {
  count = var.create_test_instance ? 1 : 0
  arn   = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role" "ec2_ssm" {
  count = var.create_test_instance ? 1 : 0
  name  = "cpu-alarm-lab-ec2-ssm-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Name = "cpu-alarm-lab-ec2-ssm-role"
  }
}

resource "aws_iam_role_policy_attachment" "ec2_ssm_core" {
  count      = var.create_test_instance ? 1 : 0
  role       = aws_iam_role.ec2_ssm[0].name
  policy_arn = data.aws_iam_policy.ssm_managed_instance_core[0].arn
}

resource "aws_iam_instance_profile" "ec2_ssm" {
  count = var.create_test_instance ? 1 : 0
  name  = "cpu-alarm-lab-ec2-ssm-profile"
  role  = aws_iam_role.ec2_ssm[0].name
}

locals {
  test_subnet_id          = var.create_test_instance ? (var.create_lab_network ? aws_subnet.lab_public[0].id : var.subnet_id) : null
  test_security_group_ids = var.create_test_instance ? (var.create_lab_network ? [aws_security_group.lab_instance[0].id] : var.security_group_ids) : []
  monitor_instance_id     = var.create_test_instance ? aws_instance.test[0].id : var.instance_id
}

resource "aws_sns_topic" "cpu_alert" {
  depends_on = [terraform_data.inputs]
  name       = var.topic_name
}

resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.cpu_alert.arn
  protocol  = "email"
  endpoint  = var.alert_email
}

resource "aws_instance" "test" {
  count                       = var.create_test_instance ? 1 : 0
  ami                         = data.aws_ami.amazon_linux_2023[0].id
  instance_type               = var.instance_type
  subnet_id                   = local.test_subnet_id
  vpc_security_group_ids      = local.test_security_group_ids
  iam_instance_profile        = aws_iam_instance_profile.ec2_ssm[0].name
  associate_public_ip_address = true

  tags = {
    Name = "cpu-alarm-test-instance"
  }
}

resource "aws_cloudwatch_metric_alarm" "cpu_high" {
  alarm_name          = var.alarm_name
  alarm_description   = var.alarm_description
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = var.evaluation_periods
  datapoints_to_alarm = var.datapoints_to_alarm
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = var.period_seconds
  statistic           = "Average"
  threshold           = var.cpu_threshold
  treat_missing_data  = "missing"

  dimensions = {
    InstanceId = local.monitor_instance_id
  }

  alarm_actions = [aws_sns_topic.cpu_alert.arn]
  ok_actions    = var.enable_ok_notification ? [aws_sns_topic.cpu_alert.arn] : []
}

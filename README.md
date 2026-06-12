# CPU Alarm -> Email Alert via SNS

This Terraform project automates an AWS lab that:

- Creates an SNS topic and email subscription
- Creates a CloudWatch alarm for `AWS/EC2 -> CPUUtilization`
- Sends an email when EC2 CPU usage is above `80%` for `1` datapoint over a `5-minute` period
- Optionally creates a test EC2 instance and dedicated lab networking

Alert flow:

`EC2 CPUUtilization -> CloudWatch Alarm -> SNS Topic -> Email`

## Lab Objective

Based on the lab slide, the required alarm configuration is:

- CPU threshold: `> 80%`
- Period: `300s` (`5 minutes`)
- Evaluation periods: `1`
- Datapoints to alarm: `1`
- Notification channel: `SNS email subscription`

Note: in this lab, the phrase "for 5 consecutive minutes" is implemented as `1 datapoint` with a `5-minute` period, not `5 datapoints x 1 minute`.

## Resources Created

Always created:

- `aws_sns_topic`
- `aws_sns_topic_subscription`
- `aws_cloudwatch_metric_alarm`

Optional when `create_test_instance = true`:

- `aws_instance`
- `aws_iam_role`
- `aws_iam_instance_profile`

Optional when `create_lab_network = true`:

- `aws_vpc`
- `aws_subnet`
- `aws_internet_gateway`
- `aws_route_table`
- `aws_route_table_association`
- `aws_security_group`

## Project Structure

```text
.
|-- main.tf
|-- variables.tf
|-- outputs.tf
|-- versions.tf
|-- terraform.tfvars.example
|-- images/
|   |-- monitor1.png
|   |-- monitor2.png
|   |-- monitor3.png
|   |-- monitor4.png
|   |-- monitor5.png
|   |-- monitor6.png
|   `-- monitor7.png
|-- problem1.png
`-- docs/
    `-- review.md
```

## Prerequisites

- Terraform `>= 1.5.0`
- Valid AWS credentials
- Target region: `ap-southeast-1`
- Access to the email inbox used for SNS confirmation

## Usage

### Option 1: Monitor an existing EC2 instance

1. Create `terraform.tfvars` from the example file:

```powershell
Copy-Item terraform.tfvars.example terraform.tfvars
```

2. Update `terraform.tfvars`:

```hcl
aws_region           = "ap-southeast-1"
instance_id          = "i-xxxxxxxxxxxxxxxxx"
create_test_instance = false
```

3. Run:

```powershell
terraform init
terraform plan
terraform apply
```

### Option 2: Let Terraform create a test EC2 instance

1. Create `terraform.tfvars`:

```powershell
Copy-Item terraform.tfvars.example terraform.tfvars
```

2. Update `terraform.tfvars`:

```hcl
aws_region           = "ap-southeast-1"
instance_id          = null
create_test_instance = true
create_lab_network   = true
```

3. Run:

```powershell
terraform init
terraform plan
terraform apply
```

## Important Variables

- `alert_email`: email address that receives SNS notifications
- `instance_id`: EC2 instance to attach the alarm to when using an existing instance
- `create_test_instance`: enables creation of a test EC2 instance
- `create_lab_network`: creates a dedicated VPC, subnet, and security group for the lab
- `cpu_threshold`: CPU threshold that triggers the alarm
- `enable_ok_notification`: also sends an email when the alarm returns to `OK`

See `terraform.tfvars.example` for the full sample configuration.

## After Apply

1. Open the AWS Notifications email
2. Click `Confirm subscription`
3. Check the outputs:

```powershell
terraform output
```

Expected outputs include:

- SNS topic ARN
- alarm name
- monitored instance ID
- public IP of the test instance, if created

## How To Test The Alarm

If you created the test instance, it already has an IAM role for SSM. You can connect using Session Manager:

```powershell
aws ssm start-session --target <instance-id> --region ap-southeast-1
```

Generate CPU load:

```bash
sudo dnf install -y stress-ng
stress-ng --cpu 2 --timeout 600s
```

Then:

- Wait for CloudWatch to collect the 5-minute datapoint
- Verify that the alarm changes to `ALARM`
- Verify that the SNS email is delivered

## Screenshots

### 1. Original Lab Slide

![Problem statement](problem1.png)

### 2. Monitored EC2 Instance

This screenshot shows the running instance `cpu-alarm-test-instance` in `ap-southeast-1` with instance ID `i-0b231c84c6b8ef936`.

![EC2 instance](images/monitor7.png)

### 3. SNS Topic And Confirmed Email Subscription

This confirms that the topic `cpu-alert-topic` was created and the email subscription is in `Confirmed` status.

![SNS topic and confirmed subscription](images/monitor5.png)

### 4. CloudWatch Alarm After Testing

This screenshot shows the `ec2-cpu-high-alarm` alarm and the CPU spike that crossed the 80% threshold.

![CloudWatch alarm overview](images/monitor6.png)

### 5. Email Notification When The Alarm Enters ALARM

This email confirms that SNS delivered the alert after the CPU threshold was exceeded.

![Alarm email - overview](images/monitor1.png)

The email details show:

- alarm name: `ec2-cpu-high-alarm`
- metric: `AWS/EC2 -> CPUUtilization`
- period: `300 seconds`
- threshold: `80.0`
- action: SNS topic `cpu-alert-topic`

![Alarm email - details](images/monitor2.png)

### 6. Email Notification When The Alarm Returns To OK

Because `enable_ok_notification = true`, the project also sends a recovery email after CPU usage drops below the threshold.

![OK email - overview](images/monitor3.png)

![OK email - details](images/monitor4.png)

## Cleanup

```powershell
terraform destroy
```

## Notes

- The project uses `ap-southeast-1` as the default region
- Do not commit real `terraform.tfvars`, state files, or secrets to Git
- Creating a test EC2 instance may incur AWS charges

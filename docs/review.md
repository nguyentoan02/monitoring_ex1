# Review kế hoạch thực hiện bài lab `CPU Alarm -> Email Alert via SNS`

## 0. Thông tin đã chốt để chuẩn bị làm

- Email nhận cảnh báo: `nvtvlog234@gmail.com`
- Region triển khai: `ap-southeast-1` (Singapore)
- AWS account hiện dùng: `670060057454`
- IAM user hiện dùng: `arn:aws:iam::670060057454:user/monitoring`

Lưu ý:

- Bạn ghi `ap-southest-1`, nhưng mã region đúng của Singapore là `ap-southeast-1`.
- Nếu dùng sai mã region, cả `aws cli`, `terraform`, `sns`, `cloudwatch` và `ec2 lookup` đều sẽ lỗi hoặc trỏ sai nơi triển khai.

## 1. Đọc kỹ yêu cầu từ đề bài

Từ ảnh đề bài, yêu cầu cần hoàn thành là:

- Kịch bản: gửi email cảnh báo khi `EC2 CPU > 80%` trong `5 phút liên tiếp`.
- Bước 1: tạo `SNS Topic` dạng `Standard` và thêm `Email Subscription`.
- Bước 2: tạo `CloudWatch Alarm` cho metric `EC2 -> Per-Instance -> CPUUtilization`.
- Bước 3: cấu hình điều kiện alarm:
  - `Greater than 80%`
  - `Period: 5 minutes`
  - `Evaluation: 1 out of 1 datapoints`
- Bước 4: gắn action gửi thông báo sang `SNS Topic`.
- Có thể cấu hình thêm thông báo khi `OK` để biết alarm đã recovery.

## 2. Hiểu đúng ý nghĩa kỹ thuật của đề

Đề bài không yêu cầu dựng cả hệ thống monitoring phức tạp. Mục tiêu là chứng minh được luồng cảnh báo cơ bản trên AWS hoạt động như sau:

`EC2 CPUUtilization` -> `CloudWatch Alarm` -> `SNS Topic` -> `Email`

Điểm cần chú ý:

- Vì metric là `Per-Instance`, bắt buộc phải chọn hoặc truyền đúng `EC2 instance id`.
- Với cấu hình trong ảnh:
  - `Period = 5 minutes`
  - `Evaluation periods = 1`
  - `Datapoints to alarm = 1`
  
  Điều này có nghĩa thực tế là chỉ cần `1 datapoint` của khung `5 phút` lớn hơn `80%` thì alarm sẽ chuyển sang `ALARM`.
- Câu mô tả "for 5 consecutive minutes" trong bài lab được hiện thực bằng `1 datapoint` có độ dài `5 phút`, không phải `5 datapoints x 1 phút`.

## 3. Điều kiện tiên quyết tôi sẽ kiểm tra trước khi làm

Trên máy của bạn đã có `aws` và `terraform`, và AWS identity hiện tại là:

- Account: `670060057454`
- ARN: `arn:aws:iam::670060057454:user/monitoring`
- Region mục tiêu đã chốt: `ap-southeast-1`

Trước khi triển khai, tôi sẽ kiểm tra các điểm sau:

1. AWS CLI và Terraform provider phải trỏ về đúng `ap-southeast-1`, vì SNS, CloudWatch và EC2 phải cùng region.
2. User `monitoring` có đủ quyền cho:
   - `sns:CreateTopic`
   - `sns:Subscribe`
   - `sns:ListSubscriptionsByTopic`
   - `cloudwatch:PutMetricAlarm`
   - `cloudwatch:DescribeAlarms`
   - `cloudwatch:DeleteAlarms`
   - `ec2:DescribeInstances`
3. Đã có sẵn EC2 instance để gắn alarm hay chưa.
4. Email `nvtvlog234@gmail.com` có thể nhận mail và bạn có thể bấm `Confirm subscription`.

## 4. Kế hoạch tôi sẽ làm để hoàn thành bài

### Giai đoạn A - Thu thập thông tin đầu vào

Tôi sẽ xác định:

- Region mục tiêu: `ap-southeast-1`.
- `instance_id` của EC2 cần theo dõi.
- Email nhận cảnh báo: `nvtvlog234@gmail.com`.
- Cách bạn muốn làm:
  - chỉ thao tác thủ công qua AWS CLI/Console để xong lab nhanh
  - hoặc viết Terraform để tái sử dụng, quản lý hạ tầng rõ ràng hơn

Điểm còn thiếu duy nhất để làm thật:

- `instance_id` của EC2 sẽ được gắn alarm.

Không có `instance_id` thì chưa thể tạo CloudWatch alarm đúng theo yêu cầu của đề, vì metric phải gắn với đúng dimension `InstanceId`.

### Giai đoạn B - Tạo SNS Topic và Email Subscription

Tôi sẽ tạo:

- 1 SNS topic, ví dụ: `cpu-alert-topic`
- 1 email subscription trỏ tới `nvtvlog234@gmail.com`

Việc cần xác nhận:

- Mở email và bấm link `Confirm subscription`

Nếu chưa confirm, CloudWatch vẫn có thể publish vào SNS topic nhưng email sẽ không được gửi tới người nhận.

### Giai đoạn C - Tạo CloudWatch Alarm cho EC2 CPU

Tôi sẽ tạo 1 alarm với cấu hình bám đúng đề:

- Region: `ap-southeast-1`
- Namespace: `AWS/EC2`
- Metric: `CPUUtilization`
- Dimension: `InstanceId=<instance_id>`
- Statistic: `Average`
- Period: `300` giây
- Evaluation periods: `1`
- Datapoints to alarm: `1`
- Threshold: `GreaterThanThreshold`
- Threshold value: `80`
- Alarm action: ARN của SNS topic vừa tạo

Tuỳ nhu cầu, tôi có thể thêm:

- `ok_actions` để gửi email khi CPU quay về bình thường
- `insufficient_data_actions` nếu muốn theo dõi luôn trạng thái thiếu dữ liệu

### Giai đoạn D - Kiểm thử để chứng minh bài lab hoạt động

Sau khi tạo xong, tôi sẽ kiểm tra theo thứ tự:

1. SNS subscription đã ở trạng thái `Confirmed`.
2. Alarm đã tạo đúng dimension của instance.
3. Alarm ban đầu ở trạng thái `OK` hoặc `INSUFFICIENT_DATA`.
4. Tạo tải CPU trên EC2 để đẩy metric vượt ngưỡng 80%.
5. Chờ CloudWatch đánh giá theo chu kỳ 5 phút.
6. Xác nhận alarm sang trạng thái `ALARM`.
7. Xác nhận email gửi tới `nvtvlog234@gmail.com`.

## 5. Cách tôi sẽ triển khai thực tế

Tôi đề xuất làm theo 2 lớp:

### Phương án 1 - Hoàn thành lab nhanh nhất

Thực hiện bằng AWS CLI hoặc Console:

- Nhanh
- Dễ bám đúng slide
- Phù hợp khi mục tiêu là demo hoặc nộp bài lab

### Phương án 2 - Làm bài lab nhưng có hạ tầng as-code

Viết Terraform cho các tài nguyên:

- `aws_sns_topic`
- `aws_sns_topic_subscription`
- `aws_cloudwatch_metric_alarm`

Ưu điểm:

- Có thể tái tạo môi trường
- Dễ review
- Dễ cleanup sau lab
- Phù hợp nếu bạn muốn giữ repo này làm mẫu triển khai monitoring cơ bản

Với ngữ cảnh hiện tại đã có Terraform, tôi sẽ ưu tiên:

1. Viết Terraform để tạo SNS + CloudWatch Alarm
2. Dùng AWS CLI chỉ để lấy thông tin động nếu cần, ví dụ `instance_id`
3. Dùng Console hoặc email inbox để confirm subscription

## 6. File/deliverables tôi dự kiến tạo nếu bắt đầu triển khai

Nếu chuyển từ bước review sang bước làm thật, tôi sẽ tạo tối thiểu:

- `main.tf`: định nghĩa provider, SNS topic, subscription, CloudWatch alarm
- `variables.tf`: khai báo `aws_region`, `instance_id`, `alert_email`, `topic_name`
- `terraform.tfvars` hoặc file mẫu `.example`
- `README.md`: cách apply và test

Nếu bạn chỉ muốn hoàn thành nhanh trong lab mà không cần IaC, tôi sẽ không cần các file trên và chỉ chạy lệnh AWS CLI tương ứng.

## 7. Rà soát lại: còn thiếu gì trước khi bắt đầu

Sau khi cập nhật theo thông tin bạn vừa chốt, hiện còn các điểm sau cần xác nhận hoặc chuẩn bị:

1. Cần biết chính xác `EC2 instance id` sẽ bị monitor.
2. Cần xác nhận instance đó thực sự nằm trong region `ap-southeast-1`.
3. Cần đảm bảo security/policy của account cho phép tạo `SNS`, `CloudWatch Alarm` và đọc thông tin `EC2`.
4. Cần chuẩn bị cách tạo CPU load trên instance để test alarm.
5. Cần chủ động kiểm tra hộp thư `nvtvlog234@gmail.com` để bấm xác nhận SNS subscription.

Kết luận của phần review lại:

- Kế hoạch hiện tại đã đủ để bắt đầu làm.
- Thiếu duy nhất thông tin kỹ thuật bắt buộc là `instance_id`.
- Nếu chưa có EC2 trong `ap-southeast-1`, thì phải tạo EC2 trước; nếu đã có rồi, chỉ cần cung cấp `instance_id` là có thể triển khai tiếp.

## 8. Rủi ro hoặc điểm dễ làm sai

Các lỗi thường gặp với đúng bài này:

1. Tạo SNS topic ở khác region với EC2/CloudWatch alarm.
2. Chưa confirm email subscription nên tưởng alarm không hoạt động.
3. Chọn sai `InstanceId`, dẫn đến alarm không phản ánh đúng máy cần theo dõi.
4. Hiểu nhầm "5 consecutive minutes" thành cấu hình `5 evaluation periods` thay vì `1 period = 300s` như slide đang chỉ ra.
5. EC2 không tạo đủ tải CPU nên không vượt ngưỡng 80%, dẫn đến không test được email.

## 9. Kế hoạch thực hiện đề xuất

Nếu tôi là người trực tiếp làm bài này, tôi sẽ đi theo thứ tự:

1. Xác nhận region, quyền AWS và EC2 instance mục tiêu.
2. Lấy email nhận cảnh báo.
3. Tạo SNS topic + email subscription.
4. Xác nhận subscription qua email.
5. Tạo CloudWatch alarm đúng thông số trong slide.
6. Gắn alarm action tới SNS topic.
7. Tạo CPU load trên EC2 để test.
8. Kiểm tra trạng thái alarm và email nhận được.
9. Nếu cần bàn giao gọn và có thể tái sử dụng, chuyển toàn bộ phần tạo tài nguyên sang Terraform.

## 10. Kết luận

Với đề bài hiện tại, mục tiêu không phải là thiết kế hệ thống lớn mà là hoàn thành một luồng cảnh báo đơn giản nhưng đúng cấu hình theo slide. Cách làm hợp lý nhất là:

- dùng chính AWS account hiện có của bạn
- triển khai tại `ap-southeast-1` (Singapore)
- chọn 1 EC2 instance cụ thể trong đúng region này
- tạo SNS topic và email subscription
- tạo CloudWatch alarm theo ngưỡng `CPU > 80%`, `period 5 phút`, `1/1 datapoint`
- test bằng cách đẩy CPU lên cao và xác nhận email được gửi

Nếu bạn muốn, ở bước tiếp theo tôi có thể triển khai luôn toàn bộ phần này bằng Terraform trong repo hiện tại.

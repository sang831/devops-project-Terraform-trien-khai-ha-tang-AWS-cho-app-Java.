# Ứng dụng đăng nhập Java triển khai trên AWS

Dự án gồm ứng dụng web đăng nhập/đăng ký viết bằng Java và Spring Boot, cùng hạ tầng AWS được quản lý bằng Terraform. Ứng dụng dùng MySQL để lưu người dùng; Docker Compose hỗ trợ chạy ứng dụng và cơ sở dữ liệu trên máy cá nhân.

## Tính năng

- Đăng ký tài khoản, đăng nhập, đăng xuất và trang dành cho người dùng đã đăng nhập.
- Spring Security bảo vệ các trang cần xác thực; mật khẩu được mã hóa bằng BCrypt.
- Flyway quản lý migration cơ sở dữ liệu.
- Spring Boot Actuator cung cấp endpoint kiểm tra sức khỏe tại `/actuator/health`.
- Docker Compose chạy ứng dụng cùng MySQL.
- Terraform tạo VPC, subnet công khai/riêng, NAT Gateway, Security Group, Application Load Balancer, Auto Scaling Group, EC2, ECR, RDS MySQL và CloudWatch alarms.

## Cấu trúc thư mục

```text
.
├── app/                 # Ứng dụng Spring Boot, Dockerfile và Docker Compose
│   ├── src/
│   ├── pom.xml
│   └── docker-compose.yml
└── terraform/           # Terraform root module và các module AWS
    ├── main.tf
    ├── variables.tf
    ├── outputs.tf
    └── module/
```

## Yêu cầu

Để chạy ứng dụng cục bộ:

- Docker Desktop có hỗ trợ Docker Compose.
- Hoặc Java 21 trở lên và Maven nếu muốn chạy/test ứng dụng trực tiếp.

Để triển khai lên AWS:

- Terraform 1.5 trở lên.
- AWS CLI đã cài đặt và cấu hình thông tin xác thực cho tài khoản có quyền tạo các tài nguyên được mô tả.
- Docker để đóng gói và đẩy image lên ECR.

## Chạy cục bộ bằng Docker Compose

Các lệnh dưới đây dùng PowerShell và chạy từ thư mục gốc repository:

```powershell
Copy-Item app\.env.example app\.env
```

Mở `app\.env`, thay các mật khẩu mẫu bằng giá trị mạnh, sau đó chạy:

```powershell
docker compose --env-file app\.env -f app\docker-compose.yml up --build -d
```

Truy cập ứng dụng tại [http://localhost:4040](http://localhost:4040). Endpoint kiểm tra sức khỏe là [http://localhost:4040/actuator/health](http://localhost:4040/actuator/health).

Xem log:

```powershell
docker compose --env-file app\.env -f app\docker-compose.yml logs -f app
```

Dừng các container:

```powershell
docker compose --env-file app\.env -f app\docker-compose.yml down
```

Để xóa cả dữ liệu MySQL cục bộ, chạy `docker compose --env-file app\.env -f app\docker-compose.yml down -v`; thao tác này sẽ xóa volume cơ sở dữ liệu.

### Chạy test bằng Maven

Từ thư mục `app`:

```powershell
mvn test
```

## Triển khai lên AWS bằng Terraform

Terraform mặc định tạo môi trường `dev` tại `us-east-1`. Hạ tầng có thể phát sinh chi phí, đặc biệt là NAT Gateway, ALB, EC2 và RDS. Hãy kiểm tra vùng AWS, quota và chi phí trước khi triển khai.

### 1. Cấu hình biến Terraform

```powershell
Copy-Item terraform\terraform.tfvars.example terraform\terraform.tfvars
```

Chỉnh `terraform\terraform.tfvars` theo môi trường của bạn, đặc biệt là `aws_region`, các Availability Zone và `db_password`. Đảm bảo số lượng CIDR subnet khớp với số Availability Zone. Không commit file `terraform.tfvars` hoặc mật khẩu thật vào Git.

### 2. Tạo hạ tầng và ECR trước

Để tránh EC2 khởi động trước khi image tồn tại trong ECR, đặt tạm các biến sau trong `terraform.tfvars`:

```hcl
asg_min_size         = 0
asg_max_size         = 2
asg_desired_capacity = 0
```

Sau đó khởi tạo và áp dụng Terraform:

```powershell
Set-Location terraform
terraform init
terraform validate
terraform plan
terraform apply
```

Xác nhận kế hoạch trước khi áp dụng. Ghi lại các output cần dùng:

```powershell
terraform output ecr_repository_url
terraform output alb_dns_name
```

### 3. Build và đẩy image lên ECR

Mở một PowerShell mới tại thư mục gốc repository. Thay `<region>` bằng vùng AWS đã cấu hình và `<ecr-repository-url>` bằng giá trị `ecr_repository_url` ở bước trước:

```powershell
$Region = "<region>"
$Repository = "<ecr-repository-url>"
$Registry = $Repository.Split("/")[0]

aws ecr get-login-password --region $Region |
  docker login --username AWS --password-stdin $Registry

docker build -t java-login-app:v1 .\app
docker tag java-login-app:v1 "$Repository`:v1"
docker push "$Repository`:v1"
```

Image tag phải trùng với biến `image_tag` trong `terraform.tfvars` (mặc định là `v1`).

### 4. Khởi chạy ứng dụng

Đặt lại quy mô Auto Scaling Group trong `terraform.tfvars`, ví dụ:

```hcl
asg_min_size         = 1
asg_max_size         = 2
asg_desired_capacity = 1
```

Áp dụng thay đổi:

```powershell
Set-Location terraform
terraform plan
terraform apply
```

Khi các target đã khỏe mạnh, truy cập địa chỉ `alb_dns_name` từ output:

```powershell
terraform output -raw alb_dns_name
```

ALB hiện được cấu hình HTTP trên cổng 80. Muốn sử dụng HTTPS, cần bổ sung cấu hình chứng chỉ và listener HTTPS phù hợp trước khi bật cookie `Secure`.

### Cập nhật phiên bản ứng dụng

Build và push image với tag mới vào ECR, sau đó cập nhật `image_tag` trong `terraform.tfvars` và chạy `terraform plan` rồi `terraform apply`. Kiểm tra trạng thái target group và ứng dụng sau khi cập nhật.

### Hủy tài nguyên AWS

Trong thư mục `terraform`, chạy:

```powershell
terraform destroy
```

Xem kỹ kế hoạch trước khi xác nhận. Cấu hình RDS hiện bỏ qua final snapshot và tắt deletion protection; `destroy` có thể xóa cơ sở dữ liệu và dữ liệu không thể khôi phục.

## Bảo mật và vận hành

- Không đưa mật khẩu, thông tin xác thực AWS, file `.env`, `terraform.tfvars` hoặc Terraform state lên Git.
- Biến Terraform `sensitive` chỉ che giá trị khỏi một số đầu ra; mật khẩu vẫn có thể được lưu trong Terraform state. Hạn chế quyền truy cập state và cân nhắc backend từ xa có mã hóa, kiểm soát truy cập và khóa state.
- Môi trường AWS lấy mật khẩu RDS từ AWS Systems Manager Parameter Store dưới dạng `SecureString`; EC2 sử dụng Instance Profile để đọc tham số.
- Cấu hình mặc định tạo một NAT Gateway để tiết kiệm chi phí cho môi trường dev/lab, nhưng đây không phải thiết kế NAT có tính sẵn sàng cao đa AZ.
- ALB mở cổng HTTP/HTTPS, nhưng listener Terraform hiện chỉ cấu hình HTTP cổng 80. Không gửi thông tin nhạy cảm qua HTTP; hãy cấu hình TLS trước khi dùng thực tế.
- RDS không public, bật mã hóa storage và giữ backup 7 ngày theo cấu hình hiện tại.

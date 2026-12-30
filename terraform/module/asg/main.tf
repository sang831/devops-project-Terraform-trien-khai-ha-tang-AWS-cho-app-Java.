data "aws_ssm_parameter" "al2023" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

data "aws_caller_identity" "current" {}

resource "aws_iam_role" "ec2" {
  name = "${var.environment}-app-ec2-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = "sts:AssumeRole"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name        = "${var.environment}-app-ec2-role"
    Environment = var.environment
  }
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy_attachment" "ecr_read" {
  role       = aws_iam_role.ec2.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

resource "aws_iam_role_policy" "ssm_db_password" {
  name = "${var.environment}-read-db-password"
  role = aws_iam_role.ec2.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["ssm:GetParameter"]
        Resource = "arn:aws:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter${var.db_password_ssm_param_name}"
      }
    ]
  })
}

resource "aws_iam_instance_profile" "ec2" {
  name = "${var.environment}-app-instance-profile"
  role = aws_iam_role.ec2.name
}

resource "aws_launch_template" "main" {
  name_prefix            = "${var.environment}-launch-template-"
  image_id               = data.aws_ssm_parameter.al2023.value
  instance_type          = var.instance_type
  vpc_security_group_ids = [var.app_security_group_id]

  iam_instance_profile {
    name = aws_iam_instance_profile.ec2.name
  }

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  user_data = base64encode(<<-EOF
    #!/bin/bash
    set -euo pipefail

    dnf update -y
    dnf install -y docker awscli
    systemctl enable docker
    systemctl start docker

    DB_PASSWORD=$(aws ssm get-parameter \
      --region "${var.aws_region}" \
      --name "${var.db_password_ssm_param_name}" \
      --with-decryption \
      --query "Parameter.Value" \
      --output text)

    REGISTRY="$(echo "${var.ecr_repository_url}" | cut -d'/' -f1)"
    aws ecr get-login-password --region "${var.aws_region}" | docker login --username AWS --password-stdin "$REGISTRY"

    docker pull "${var.ecr_repository_url}:${var.image_tag}"
    docker rm -f java-login-app || true
    docker run -d \
      --name java-login-app \
      --restart unless-stopped \
      -p ${var.app_port}:${var.app_port} \
      -e SPRING_PROFILES_ACTIVE=prod \
      -e SERVER_PORT=${var.app_port} \
      -e DB_URL="jdbc:mysql://${var.rds_endpoint}/${var.db_name}?useSSL=true&serverTimezone=UTC" \
      -e DB_USERNAME="${var.db_username}" \
      -e DB_PASSWORD="$DB_PASSWORD" \
      "${var.ecr_repository_url}:${var.image_tag}"

    unset DB_PASSWORD
  EOF
  )

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name        = "${var.environment}-web-instance"
      Environment = var.environment
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_autoscaling_group" "main" {
  name                      = "${var.environment}-asg"
  min_size                  = var.min_size
  max_size                  = var.max_size
  desired_capacity          = var.desired_capacity
  vpc_zone_identifier       = var.private_subnet_ids
  target_group_arns         = [var.target_group_arn]
  health_check_type         = "ELB"
  health_check_grace_period = 300

  launch_template {
    id      = aws_launch_template.main.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value               = "${var.environment}-web-instance"
    propagate_at_launch = true
  }

  tag {
    key                 = "Environment"
    value               = var.environment
    propagate_at_launch = true
  }
}

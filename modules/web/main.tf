# A single Ubuntu web server running Apache, with a fixed private IP and an
# elastic IP. Shell access is through SSM Session Manager.

data "aws_subnet" "this" {
  id = var.subnet_id
}

locals {
  # Host .50 of the subnet, so the address is predictable.
  server_ip = cidrhost(data.aws_subnet.this.cidr_block, 50)
}

# HTTP in from anywhere, everything out.
resource "aws_security_group" "web" {
  name        = "allow_web_traffic"
  description = "Allow Web inbound traffic"
  vpc_id      = var.vpc_id

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Outbound for package installs and SSM"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.name}-web"
  }
}


# A network interface with a fixed private IP in the subnet.
resource "aws_network_interface" "web" {
  subnet_id       = var.subnet_id
  private_ips     = [local.server_ip]
  security_groups = [aws_security_group.web.id]
}

# A static public IP on that interface.
resource "aws_eip" "web" {
  domain                    = "vpc"
  network_interface         = aws_network_interface.web.id
  associate_with_private_ip = local.server_ip
}

# Latest Ubuntu 24.04 from Canonical, whatever the region.
data "aws_ami" "ubuntu" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }
}

resource "aws_instance" "web" {
  ami                  = data.aws_ami.ubuntu.id
  instance_type        = var.instance_type
  iam_instance_profile = aws_iam_instance_profile.web.name

  # IMDSv2 only: metadata requests need a session token, which blocks the
  # classic SSRF trick of reading instance credentials through the web app.
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 8
    encrypted   = true
  }

  network_interface {
    device_index         = 0
    network_interface_id = aws_network_interface.web.id
  }

  user_data = templatefile("${path.module}/user_data.sh.tftpl", { name = var.name })

  tags = {
    Name = "${var.name}-server"
  }
}

# Shell access goes through AWS Systems Manager Session Manager instead of
# SSH: no port 22 open to the internet and no key pair to lose. Connect with
#   aws ssm start-session --target <server_id>
resource "aws_iam_role" "web" {
  name = "${var.name}-web"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ssm" {
  role       = aws_iam_role.web.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_instance_profile" "web" {
  name = "${var.name}-web"
  role = aws_iam_role.web.name
}

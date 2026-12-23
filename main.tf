data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  # First AZ of whatever region is configured, instead of a hard-coded
  # us-east-1a that breaks as soon as the region changes.
  az = data.aws_availability_zones.available.names[0]

  # The server's fixed private IP: host .50 of the first subnet.
  server_ip = cidrhost(var.subnet_prefix[0].cidr_block, 50)
}

# 1. Create vpc

resource "aws_vpc" "main" {
  cidr_block = var.vpc_cidr
  tags = {
    Name = var.name
  }
}

# 2. Create Internet Gateway

resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id

}
# 3. Create Custom Route Table

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.main.id
  }

  route {
    ipv6_cidr_block = "::/0"
    gateway_id      = aws_internet_gateway.main.id
  }

  tags = {
    Name = "${var.name}-public"
  }
}

# 4. Create a Subnet

resource "aws_subnet" "public" {
  vpc_id            = aws_vpc.main.id
  cidr_block        = var.subnet_prefix[0].cidr_block
  availability_zone = local.az

  tags = {
    Name = var.subnet_prefix[0].name
  }
}

# 5. Associate subnet with Route Table
resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}
# 6. Create Security Group to allow web traffic
resource "aws_security_group" "web" {
  name        = "allow_web_traffic"
  description = "Allow Web inbound traffic"
  vpc_id      = aws_vpc.main.id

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

# 7. Create a network interface with an ip in the subnet that was created in step 4

resource "aws_network_interface" "web" {
  subnet_id       = aws_subnet.public.id
  private_ips     = [local.server_ip]
  security_groups = [aws_security_group.web.id]

}
# 8. Assign an elastic IP to the network interface created in step 7

resource "aws_eip" "web" {
  domain                    = "vpc"
  network_interface         = aws_network_interface.web.id
  associate_with_private_ip = local.server_ip
  depends_on                = [aws_internet_gateway.main]
}

# 9. Create Ubuntu server and install/enable apache2

# The old hard-coded AMI was a 2020 Ubuntu 18.04 image that only existed in
# us-east-1. Look up the latest Ubuntu 24.04 from Canonical instead.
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
  availability_zone    = local.az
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

  user_data = <<-EOF
                #!/bin/bash
                sudo apt update -y
                sudo apt install apache2 -y
                sudo systemctl start apache2
                sudo bash -c 'echo your very first web server > /var/www/html/index.html'
                EOF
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

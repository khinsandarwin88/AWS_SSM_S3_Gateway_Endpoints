data "aws_ami" "fe_private_instance1_ami" {
  # most_recent = true
  owners = ["self"] # Owned by sandar

  filter {
    name   = "image-id" # name / image-id
    values = ["ami-07cd8c7778a281072"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}


#############################################################
# Frontend Private Instance 01
#############################################################

resource "aws_instance" "frontend_private_instance01" {
  ami                    = data.aws_ami.fe_private_instance1_ami.id
  instance_type          = var.fe_instance_type
  subnet_id              = aws_subnet.frontend_private_subnet01.id
  iam_instance_profile   = aws_iam_instance_profile.session_manager_profile.name
  vpc_security_group_ids = [aws_security_group.session_manager_sg.id]

  # User data script to install SSM Agent
  user_data_base64 = base64encode(<<-EOF
#!/bin/bash

# Log everything with timestamps
exec > /var/log/user-data.log 2>&1

echo "$(date): Starting SSM Agent installation ..."

# Test network connectivity first, this should not work.
echo "$(date): Testing network connectivity..."
ping -c 3 8.8.8.8 || echo "No internet connectivity"

# Skip apt-get update since we don't have internet access for package repos
# Most base Ubuntu AMIs already have wget installed

# Download SSM Agent from S3 via Gateway Endpoint
cd /tmp

echo "$(date): Downloading SSM Agent from S3..."
if wget -v https://s3.eu-west-1.amazonaws.com/amazon-ssm-eu-west-1/latest/debian_amd64/amazon-ssm-agent.deb; then
  echo "$(date): Downloaded SSM Agent successfully"

  # Install the SSM Agent package
  echo "$(date): Installing SSM Agent..."
  dpkg -i amazon-ssm-agent.deb

  # Start and enable services
  echo "$(date): Starting SSM Agent ..."
  systemctl enable amazon-ssm-agent
  systemctl start amazon-ssm-agent

  echo "$(date): SSM Agent configured successfully"

  # Check service status
  systemctl status amazon-ssm-agent

else
  echo "$(date): Failed to download SSM Agent from S3"
  exit 1
fi

echo "$(date): User data script completed"
EOF
  )

  tags = {
    Name        = "${var.frontend_prefix}-private-instance01"
    environment = "${var.frontend_environment}"
  }
}

#############################################################
# Frontend Private Instance 02
#############################################################

data "aws_ami" "fe_private_instance2_ami" {
  most_recent = true
  owners      = ["099720109477"] # Canonical

  filter {
    name   = "name" # name / image-id
    values = ["ubuntu/images/hvm-ssd-gp3/ubuntu-noble-24.04-amd64-server-*"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}

resource "aws_instance" "frontend_private_instance02" {
  ami                    = data.aws_ami.fe_private_instance2_ami.id
  instance_type          = var.fe_instance_type
  subnet_id              = aws_subnet.frontend_private_subnet02.id
  iam_instance_profile   = aws_iam_instance_profile.session_manager_profile.name
  vpc_security_group_ids = [aws_security_group.session_manager_sg.id]

  tags = {
    Name        = "${var.frontend_prefix}-private-instance02"
    environment = "${var.frontend_environment}"
  }
}

#############################################################
# Frontend Private Instance 03
#############################################################
data "aws_ami" "fe_private_instance3_ami" {

  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-2.0*-x86_64-gp2"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "state"
    values = ["available"]
  }
}


resource "aws_instance" "frontend_private_instance03" {
  ami                  = data.aws_ami.fe_private_instance3_ami.id
  instance_type        = var.fe_instance_type
  subnet_id            = aws_subnet.frontend_private_subnet03.id
  iam_instance_profile = aws_iam_instance_profile.session_manager_profile.name
  vpc_security_group_ids = [aws_security_group.session_manager_sg.id]

  tags = {
    Name        = "${var.frontend_prefix}-private-instance03"
    environment = "${var.frontend_environment}"
  }
}

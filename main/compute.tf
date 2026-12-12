data "aws_ssm_parameter" "al2023_ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

resource "aws_key_pair" "ssh" {
  key_name   = "${var.project}-${var.env}-key"
  public_key = file(var.ssh_public_key_path)

  tags = {
    Name = "${var.project}-${var.env}-key"
  }
}

resource "aws_security_group" "sg_a" {
  name        = "SG-A"
  description = "Allow SSH from my_ip and ICMP from VPC-B"
  vpc_id      = module.vpc_a.vpc_id

  ingress {
    description = "SSH from my_ip"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["${var.my_ip}/32"]
  }

  ingress {
    description = "ICMP from VPC-B"
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = [var.vpc_b_cidr]
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "SG-A"
  }
}

resource "aws_security_group" "sg_b" {
  name        = "SG-B"
  description = "Allow SSH from my_ip and ICMP from VPC-A"
  vpc_id      = module.vpc_b.vpc_id

  ingress {
    description = "SSH from my_ip"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["${var.my_ip}/32"]
  }

  ingress {
    description = "ICMP from VPC-A"
    from_port   = -1
    to_port     = -1
    protocol    = "icmp"
    cidr_blocks = [var.vpc_a_cidr]
  }

  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "SG-B"
  }
}

resource "aws_instance" "ec2_a" {
  ami                         = data.aws_ssm_parameter.al2023_ami.value
  instance_type               = var.instance_type
  subnet_id                   = module.vpc_a.subnet_id
  vpc_security_group_ids      = [aws_security_group.sg_a.id]
  key_name                    = aws_key_pair.ssh.key_name
  associate_public_ip_address = true

  tags = {
    Name = "EC2-A"
  }
}

resource "aws_instance" "ec2_b" {
  ami                         = data.aws_ssm_parameter.al2023_ami.value
  instance_type               = var.instance_type
  subnet_id                   = module.vpc_b.subnet_id
  vpc_security_group_ids      = [aws_security_group.sg_b.id]
  key_name                    = aws_key_pair.ssh.key_name
  associate_public_ip_address = true

  tags = {
    Name = "EC2-B"
  }
}

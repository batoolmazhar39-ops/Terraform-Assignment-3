
data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

data "aws_ami" "ami" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }
}
resource "random_id" "bucket_suffix" {
  byte_length = 4
}

resource "aws_security_group" "ec2_sg" {
  name        = "terraform-ec2-sg"
  description = "Security group for EC2"
  vpc_id      = data.aws_vpc.default.id

  tags = {
    Name = "Terraform-EC2-SG"
  }
}

resource "aws_security_group" "rds_sg" {
  name        = "terraform-rds-sg"
  description = "Allow MySQL from EC2"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.ec2_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "Terraform-RDS-SG"
  }
}

resource "aws_instance" "web_server" {
  ami                    = data.aws_ami.ami.id
  instance_type          = var.instance_type
  subnet_id              = data.aws_subnets.default.ids[0]
  vpc_security_group_ids = [aws_security_group.ec2_sg.id]

  tags = {
    Name = "Terraform-EC2"
  }
}

resource "aws_db_subnet_group" "mysql_subnet" {
  name       = "terraform-mysql-subnet"
  subnet_ids = data.aws_subnets.default.ids

  tags = {
    Name = "Terraform-MySQL-Subnet"
  }
}

resource "aws_db_instance" "mysql_db" {
  identifier             = "terraform-mysql-db"
  allocated_storage      = 20
  storage_type           = "gp3"
  engine                 = "mysql"
  instance_class         = "db.t3.micro"
  db_name                = "studentdb"
  username               = var.db_username
  password               = var.db_password
  parameter_group_name   = "default.mysql8.0"
  db_subnet_group_name   = aws_db_subnet_group.mysql_subnet.name
  vpc_security_group_ids = [aws_security_group.rds_sg.id]
  publicly_accessible    = false
  skip_final_snapshot    = true
}

resource "aws_s3_bucket" "assignment_bucket" {
  bucket = "terraform-assignment-${random_id.bucket_suffix.hex}"

  tags = {
    Name = "Terraform-Assignment-Bucket"
  }
}

resource "aws_s3_bucket_public_access_block" "bucket_access" {
  bucket = aws_s3_bucket.assignment_bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

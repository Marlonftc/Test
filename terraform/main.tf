

####################################
# Availability Zones
####################################
data "aws_availability_zones" "available" {
  state = "available"
}

####################################
# VPC
####################################
resource "aws_vpc" "taskmaster_vpc" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "taskmaster-vpc"
  }
}

####################################
# Internet Gateway
####################################
resource "aws_internet_gateway" "taskmaster_igw" {
  vpc_id = aws_vpc.taskmaster_vpc.id

  tags = {
    Name = "taskmaster-igw"
  }
}

####################################
# Public Subnets
####################################
resource "aws_subnet" "public_subnets" {
  count                   = length(var.public_subnet_cidrs)
  vpc_id                  = aws_vpc.taskmaster_vpc.id
  cidr_block              = var.public_subnet_cidrs[count.index]
  map_public_ip_on_launch = true
  availability_zone       = data.aws_availability_zones.available.names[count.index]

  tags = {
    Name = "taskmaster-public-subnet-${count.index + 1}"
  }
}

####################################
# Route Table (Public)
####################################
resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.taskmaster_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.taskmaster_igw.id
  }

  tags = {
    Name = "taskmaster-public-rt"
  }
}

####################################
# Route Table Associations
####################################
resource "aws_route_table_association" "public_rt_assoc" {
  count          = length(aws_subnet.public_subnets)
  subnet_id      = aws_subnet.public_subnets[count.index].id
  route_table_id = aws_route_table.public_rt.id
}

####################################
# Security Group - ALB
####################################
resource "aws_security_group" "alb_sg" {
  name        = "taskmaster-alb-sg"
  description = "Allow HTTP traffic from internet"
  vpc_id      = aws_vpc.taskmaster_vpc.id

  ingress {
    description = "HTTP from Internet"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "taskmaster-alb-sg"
  }
}

####################################
# Security Group - App EC2
####################################
resource "aws_security_group" "app_sg" {
  name        = "taskmaster-app-sg"
  description = "Allow traffic from ALB to application"
  vpc_id      = aws_vpc.taskmaster_vpc.id

  ingress {
    description     = "HTTP from ALB"
    from_port       = 3000
    to_port         = 3000
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_sg.id]
  }

  ingress {
    description = "SSH access (temporary)"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "taskmaster-app-sg"
  }
}

####################################
# Security Group - DB EC2
####################################
resource "aws_security_group" "db_sg" {
  name        = "taskmaster-db-sg"
  description = "Allow MongoDB access from app EC2 only"
  vpc_id      = aws_vpc.taskmaster_vpc.id

  ingress {
    description     = "MongoDB from App EC2"
    from_port       = 27017
    to_port         = 27017
    protocol        = "tcp"
    security_groups = [aws_security_group.app_sg.id]
  }

  ingress {
    description = "SSH access (temporary)"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "taskmaster-db-sg"
  }
}

####################################
# Target Group
####################################
resource "aws_lb_target_group" "app_tg" {
  name     = "taskmaster-app-tg"
  port     = 3000
  protocol = "HTTP"
  vpc_id   = aws_vpc.taskmaster_vpc.id

  health_check {
    path                = "/health"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 2
    matcher             = "200"
  }

  tags = {
    Name = "taskmaster-app-tg"
  }
}

####################################
# Application Load Balancer
####################################
resource "aws_lb" "app_alb" {
  name               = "taskmaster-alb"
  load_balancer_type = "application"
  internal           = false
  security_groups    = [aws_security_group.alb_sg.id]
  subnets            = aws_subnet.public_subnets[*].id

  tags = {
    Name = "taskmaster-alb"
  }
}

####################################
# ALB Listener
####################################
resource "aws_lb_listener" "http_listener" {
  load_balancer_arn = aws_lb.app_alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app_tg.arn
  }
}

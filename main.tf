data "aws_availability_zones" "available" {
  state = "available"
}

locals {
  azs = slice(data.aws_availability_zones.available.names, 0, var.az_count)
}

# Security groups
resource "aws_security_group" "alb_sg" {
  name        = "alb-sg"
  description = "Allow HTTP from the internet"
  vpc_id      = module.vpc.vpc_id

  ingress {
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

  tags = { Name = "alb-sg" }
}

resource "aws_security_group" "ec2_sg" {
  name        = "ec2-sg"
  description = "Allow HTTP from ALB"
  vpc_id      = module.vpc.vpc_id

  ingress {
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = { Name = "ec2-sg" }
}

# VPC module: creates VPC, public and private subnets, route tables, IGW
module "vpc" {
  source = "./modules/vpc"

  vpc_cidr = var.vpc_cidr
  azs      = local.azs
}

# NAT module: one NAT gateway per AZ (HA)
module "nat" {
  source = "./modules/nat"

  vpc_id                  = module.vpc.vpc_id
  public_subnet_ids       = module.vpc.public_subnet_ids
  private_route_table_map = module.vpc.private_route_table_map # map az -> route_table_id
  azs                     = local.azs
}

# Compute module: EC2 instances in each private subnet
module "compute" {
  source = "./modules/compute"

  instance_ami     = var.instance_ami
  instance_type    = var.instance_type
  root_volume_size = var.root_volume_size
  key_name         = var.key_name
  create_key_pair  = var.create_key_pair

  private_subnet_ids = module.vpc.private_subnet_ids
  vpc_id             = module.vpc.vpc_id
  ec2_sg_id          = aws_security_group.ec2_sg.id
}

# ALB module: internet-facing ALB in public subnets
module "alb" {
  source = "./modules/alb"

  vpc_id              = module.vpc.vpc_id
  public_subnet_ids   = module.vpc.public_subnet_ids
  target_instance_ids = module.compute.instance_ids
  alb_sg_id           = aws_security_group.alb_sg.id
}

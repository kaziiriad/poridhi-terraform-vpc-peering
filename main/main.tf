data "aws_availability_zones" "available" {
  state = "available"
}

module "vpc_a" {
  source = "../modules/vpc"

  name              = "vpc-a"
  vpc_cidr          = var.vpc_a_cidr
  subnet_cidr       = var.vpc_a_subnet_cidr
  availability_zone = data.aws_availability_zones.available.names[0]
}

module "vpc_b" {
  source = "../modules/vpc"

  name              = "vpc-b"
  vpc_cidr          = var.vpc_b_cidr
  subnet_cidr       = var.vpc_b_subnet_cidr
  availability_zone = data.aws_availability_zones.available.names[0]
}

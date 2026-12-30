terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 5.0" }
  }
  backend "s3" {}
}
provider "aws" { region = var.region }
module "network" {
  source = "../../modules/network"
  name = var.name
  vpc_cidr = var.vpc_cidr
  availability_zones = var.availability_zones
}
module "ecs" {
  source = "../../modules/ecs"
  name = var.name
  vpc_id = module.network.vpc_id
  public_subnets = module.network.public_subnets
  private_subnets = module.network.private_subnets
  cpu = var.cpu
  memory = var.memory
  desired_count = var.desired_count
  region = var.region
}
module "rds" {
  source = "../../modules/rds"
  name = var.name
  vpc_id = module.network.vpc_id
  subnets = module.network.private_subnets
  ecs_security_group_id = module.ecs.security_group_id
  instance_class = var.instance_class
  backup_retention = var.backup_retention
  deletion_protection = var.deletion_protection
  multi_az = var.multi_az
}
output "alb_dns" { value = module.ecs.alb_dns }
output "rds_address" { value = module.rds.endpoint }

variable "name" { type = string }
variable "region" { type = string }
variable "vpc_cidr" { type = string }
variable "availability_zones" { type = list(string) }
variable "cpu" { type = number }
variable "memory" { type = number }
variable "desired_count" { type = number }
variable "instance_class" { type = string }
variable "backup_retention" { type = number }
variable "deletion_protection" { type = bool }
variable "multi_az" { type = bool }

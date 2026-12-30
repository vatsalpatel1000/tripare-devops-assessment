variable "name" { type = string }
variable "vpc_id" { type = string }
variable "subnets" { type = list(string) }
variable "ecs_security_group_id" { type = string }
variable "instance_class" { type = string }
variable "backup_retention" { type = number }
variable "deletion_protection" { type = bool }
variable "multi_az" { type = bool }
resource "aws_security_group" "rds" {
  name_prefix = "${var.name}-rds-"
  vpc_id = var.vpc_id
  ingress {
    from_port = 5432
    to_port = 5432
    protocol = "tcp"
    security_groups = [var.ecs_security_group_id]
  }
}
resource "aws_db_subnet_group" "main" {
  name = var.name
  subnet_ids = var.subnets
}
resource "aws_db_instance" "main" {
  identifier = var.name
  engine = "postgres"
  instance_class = var.instance_class
  allocated_storage = 20
  storage_encrypted = true
  db_name = "bookings"
  username = "appadmin"
  manage_master_user_password = true
  db_subnet_group_name = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.rds.id]
  publicly_accessible = false
  backup_retention_period = var.backup_retention
  deletion_protection = var.deletion_protection
  multi_az = var.multi_az
  skip_final_snapshot = false
  final_snapshot_identifier = "${var.name}-final-snapshot"
}
output "endpoint" { value = aws_db_instance.main.address }

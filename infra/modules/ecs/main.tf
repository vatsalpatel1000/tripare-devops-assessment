variable "name" { type = string }
variable "vpc_id" { type = string }
variable "public_subnets" { type = list(string) }
variable "private_subnets" { type = list(string) }
variable "cpu" { type = number }
variable "memory" { type = number }
variable "desired_count" { type = number }
variable "region" { type = string }
resource "aws_security_group" "alb" {
  name_prefix = "${var.name}-alb-"
  vpc_id = var.vpc_id
  ingress {
    from_port = 80
    to_port = 80
    protocol = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
resource "aws_security_group" "ecs" {
  name_prefix = "${var.name}-ecs-"
  vpc_id = var.vpc_id
  ingress {
    from_port = 80
    to_port = 80
    protocol = "tcp"
    security_groups = [aws_security_group.alb.id]
  }
  egress {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
resource "aws_lb" "main" {
  name = "${var.name}-alb"
  load_balancer_type = "application"
  subnets = var.public_subnets
  security_groups = [aws_security_group.alb.id]
}
resource "aws_lb_target_group" "main" {
  name = "${var.name}-tg"
  port = 80
  protocol = "HTTP"
  target_type = "ip"
  vpc_id = var.vpc_id
  health_check { path = "/" }
}
resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.main.arn
  port = 80
  protocol = "HTTP"
  default_action {
    type = "forward"
    target_group_arn = aws_lb_target_group.main.arn
  }
}
resource "aws_ecs_cluster" "main" { name = var.name }
resource "aws_cloudwatch_log_group" "main" {
  name = "/ecs/${var.name}"
  retention_in_days = 14
}
resource "aws_iam_role" "execution" {
  name_prefix = "${var.name}-exec-"
  assume_role_policy = jsonencode({Version="2012-10-17", Statement=[{Effect="Allow",Principal={Service="ecs-tasks.amazonaws.com"},Action="sts:AssumeRole"}]})
}
resource "aws_iam_role_policy_attachment" "execution" {
  role = aws_iam_role.execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}
resource "aws_ecs_task_definition" "main" {
  family = var.name
  network_mode = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu = var.cpu
  memory = var.memory
  execution_role_arn = aws_iam_role.execution.arn
  container_definitions = jsonencode([{name="web",image="nginx:1.27-alpine",essential=true,portMappings=[{containerPort=80,protocol="tcp"}],logConfiguration={logDriver="awslogs",options={"awslogs-group"=aws_cloudwatch_log_group.main.name,"awslogs-region"=var.region,"awslogs-stream-prefix"="ecs"}}}])
}
resource "aws_ecs_service" "main" {
  name = var.name
  cluster = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.main.arn
  desired_count = var.desired_count
  launch_type = "FARGATE"
  network_configuration {
    subnets = var.private_subnets
    security_groups = [aws_security_group.ecs.id]
    assign_public_ip = false
  }
  load_balancer {
    target_group_arn = aws_lb_target_group.main.arn
    container_name = "web"
    container_port = 80
  }
  depends_on = [aws_lb_listener.http]
}
output "security_group_id" { value = aws_security_group.ecs.id }
output "alb_dns" { value = aws_lb.main.dns_name }

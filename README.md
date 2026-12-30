# DevOps assessment: Terraform and database reliability

## Design

Internet → public ALB → private ECS Fargate tasks → private PostgreSQL RDS. Two public and two private subnets span two availability zones. RDS ingress allows TCP 5432 from the ECS security group only. NAT allows private tasks to fetch images and send logs. The Nginx container is a placeholder and does not connect to RDS. HTTP is used for the demonstration: configure an ACM certificate, HTTPS listener and HTTP redirect for production. A single NAT is a cost/availability tradeoff; use one per AZ for production. RDS-managed credentials go to Secrets Manager; grant an application task role access when replacing Nginx. Provisioning this design costs money.

`dev` uses a smaller Fargate task and database, one day of backups and no deletion protection. `prod` uses two tasks, a larger Multi-AZ database, 14 days of backups and deletion protection. RDS is encrypted, private, and requires a final snapshot on deletion. A fixed final snapshot name can conflict on repeated deployments: choose a unique name before production teardown.

## Terraform

Requires Terraform >= 1.5, AWS credentials with appropriate permissions and an AWS account. A real plan needs AWS API access even with `-refresh=false`. Backend buckets must already exist; create a `backend.hcl` in each environment and provide separate state buckets/keys with versioning, encryption and locking suitable for your Terraform version. Do not commit credentials. For review without a configured backend:

```sh
terraform fmt -recursive infra
cd infra/envs/dev
terraform init -backend=false
terraform validate
terraform plan -refresh=false -out=dev.tfplan
terraform show dev.tfplan
cd ../prod
terraform init -backend=false
terraform validate
terraform plan -refresh=false -out=prod.tfplan
```

For a real remote state use `terraform init -backend-config=backend.hcl`. Do not apply infrastructure for this assessment. Plan review requires valid credentials, region and provider installation. Lock provider dependencies with `terraform init` and commit the generated lock file in a production repository.

## Local database

Requires Docker and Docker Compose v2. Local password is intentionally for this isolated demo only. Port 5432 is bound to localhost. The initialization scripts run only on first startup of a fresh volume.

```sh
docker compose up -d --wait
docker compose exec db psql -U app -d bookings -c 'SELECT count(*) FROM hotel_bookings; SELECT count(*) FROM booking_events;'
./scripts/backup.sh
./scripts/restore.sh
```

The restore script creates a new, uniquely named database and prints row counts. Compare its counts with the source counts above (seed creates 1,000 bookings and 200 events). Pass an explicit dump path as `./scripts/restore.sh backups/<file>.dump`; by default the latest timestamped dump is used. Dumps can contain sensitive data and are ignored by Git. Restore failure exits nonzero; the partially restored database remains available for diagnosis. Compose teardown with `docker compose down` retains the volume; `docker compose down -v` deletes local data.

The query and plan can be checked with:

```sh
docker compose exec db psql -U app -d bookings -c "EXPLAIN (ANALYZE, BUFFERS) SELECT org_id,status,COUNT(*),SUM(amount) FROM hotel_bookings WHERE city='delhi' AND created_at >= now() - interval '30 days' GROUP BY org_id,status;"
```

The B-tree index on `(city, created_at)` supports equality on city followed by a time range; `INCLUDE (org_id, status, amount)` can permit index-only scans when visibility permits. PostgreSQL may choose a sequential scan for a small table; assess performance on representative data with EXPLAIN rather than forcing an index. Events have a separate booking ID index for joins.

## Verification status

GitHub Actions run 3 passed Terraform fmt/init/validate for dev and prod, and passed PostgreSQL seed checks and backup/restore. Both scripts have executable permissions in Git. Terraform plan has not been run because AWS credentials and access are unavailable. No AWS resources were deployed.


## Illustrative infrastructure review (not Terraform plan output)

This is a design summary only, not output from `terraform plan`, and it does not verify the actual resource changes or satisfy a plan review. No AWS calls were made.

- Network: VPC, public and private subnets, routing and NAT.
- Application: public load balancer, security groups, ECS cluster, Fargate task definition and service.
- Database: private PostgreSQL RDS with access restricted to the ECS security group.
- Environments: dev uses smaller sizing and shorter backup retention; prod uses larger sizing, Multi-AZ, longer retention and deletion protection.

Review the actual plan with valid AWS access before deploying; resource counts and computed values are intentionally omitted.

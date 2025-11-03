resource "aws_redshift_subnet_group" "redshift_subnet_group" {
  name       = "subnet-group-${var.resource_postfix}"
  subnet_ids = [var.subnet_id]
  tags       = { Name = "redshift-subnet-group" }
}

resource "aws_redshift_cluster" "covid19_cluster" {
  cluster_identifier        = var.redshift_cluster_id
  database_name             = "covid19"
  master_username           = "admin"
  master_password           = "YourStrongPassword123"
  node_type                 = "ra3.xlplus"
  cluster_type              = "single-node"
  publicly_accessible       = true
  skip_final_snapshot       = true
  iam_roles                 = [var.redshift_role_arn]
  vpc_security_group_ids    = [var.security_group_id]
  cluster_subnet_group_name = aws_redshift_subnet_group.redshift_subnet_group.name
}

resource "aws_secretsmanager_secret" "redshift_db_secret" {
  name = var.redshift_secret_name
}

resource "aws_secretsmanager_secret_version" "redshift_db_secret_version" {
  secret_id     = aws_secretsmanager_secret.redshift_db_secret.id
  secret_string = jsonencode({
    username = aws_redshift_cluster.covid19_cluster.master_username,
    password = aws_redshift_cluster.covid19_cluster.master_password
  })
}

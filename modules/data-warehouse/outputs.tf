output "redshift_cluster_endpoint" {
  description = "Redshift cluster endpoint"
  value       = aws_redshift_cluster.covid19_cluster.endpoint
}

output "redshift_cluster_id" {
  description = "Redshift cluster identifier"
  value       = aws_redshift_cluster.covid19_cluster.cluster_identifier
}

output "redshift_database_name" {
  description = "Redshift database name"
  value       = aws_redshift_cluster.covid19_cluster.database_name
}

output "redshift_secret_arn" {
  description = "ARN of the Redshift secret"
  value       = aws_secretsmanager_secret.redshift_db_secret.arn
}

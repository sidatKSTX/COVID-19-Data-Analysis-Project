# IAM Role for Redshift to Access S3
resource "aws_iam_role" "redshift_s3_role" {
  name = local.redshift_role_name

  assume_role_policy = <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "Service": "redshift.amazonaws.com"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
EOF
}

# IAM Policy for S3 Access
resource "aws_iam_policy" "redshift_s3_policy" {
  name        = "${local.resource_prefix}-redshift-policy"
  description = "Allows Redshift to query S3 data"

  policy = <<EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": [
        "glue:*"
      ],
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "s3:*"
      ],
      "Resource": "*"
    }
  ]
}
EOF
}

# Attach IAM Policy to Role
resource "aws_iam_role_policy_attachment" "redshift_s3_attach" {
  role       = aws_iam_role.redshift_s3_role.name
  policy_arn = aws_iam_policy.redshift_s3_policy.arn
}

# Create VPC
resource "aws_vpc" "redshift_vpc" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true
  tags                 = { Name = "redshift-vpc" }
}

# Create Internet Gateway
resource "aws_internet_gateway" "redshift_igw" {
  vpc_id = aws_vpc.redshift_vpc.id
  tags   = { Name = "redshift-igw" }
}

# Create Public Subnet
resource "aws_subnet" "public_subnet" {
  vpc_id            = aws_vpc.redshift_vpc.id
  cidr_block        = "10.0.0.0/24" # Changed from 10.0.1.0/24 to 10.0.0.0/24 for public
  availability_zone = "us-west-2a"
  # Assign public IP addresses to instances launched in this subnet.
  # While Redshift itself gets a public IP when publicly_accessible=true,
  # this makes the subnet generally public.
  map_public_ip_on_launch = true
  tags                    = { Name = "redshift-public-subnet" }
}

# Create Public Route Table
resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.redshift_vpc.id
  tags   = { Name = "public-route-table" }
}

# Add route to Internet Gateway in Public Route Table
resource "aws_route" "public_internet_route" {
  route_table_id         = aws_route_table.public_rt.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.redshift_igw.id
}

# Associate Public Route Table with Public Subnet
resource "aws_route_table_association" "public_assoc" {
  subnet_id      = aws_subnet.public_subnet.id
  route_table_id = aws_route_table.public_rt.id
}

# Create Redshift Subnet Group
# This needs to include the subnet where Redshift will reside.
# For public access, the cluster needs to be in a subnet that has a route to the IGW.
resource "aws_redshift_subnet_group" "redshift_subnet_group" {
  name       = "${local.resource_prefix}-subnet-group"
  subnet_ids = [aws_subnet.public_subnet.id] # Changed to use the public subnet
  tags       = { Name = "redshift-subnet-group" }
}

# Redshift Security Group (Allows Public Access)
resource "aws_security_group" "redshift_sg" {
  vpc_id = aws_vpc.redshift_vpc.id
  name   = "${local.resource_prefix}-sg" # Renamed for clarity

  ingress {
    from_port   = 5439
    to_port     = 5439
    protocol    = "tcp"
    # DANGER: This allows access from ANY IP address on the internet.
    # For production, replace "0.0.0.0/0" with your specific static public IP address,
    # or the IP addresses of your authorized users/applications.
    cidr_blocks = ["0.0.0.0/0"]
    description = "Allow Redshift access from anywhere (DANGER!)"
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"] # Allow all outbound traffic
  }

  tags = { Name = "redshift-public-sg" }
}

# Redshift Cluster (Publicly Accessible)
resource "aws_redshift_cluster" "covid19_cluster" {
  cluster_identifier        = local.redshift_cluster_id
  database_name             = "covid19"
  master_username           = "admin"
  master_password           = "YourStrongPassword123" # <<< CHANGE THIS TO A STRONG, UNIQUE PASSWORD
  node_type                 = "ra3.xlplus"
  cluster_type              = "single-node"
  publicly_accessible       = true # Correctly set to true for public access
  skip_final_snapshot       = true
  iam_roles                 = [aws_iam_role.redshift_s3_role.arn]
  vpc_security_group_ids    = [aws_security_group.redshift_sg.id]
  cluster_subnet_group_name = aws_redshift_subnet_group.redshift_subnet_group.name
}

# Secrets Manager secret for Redshift Data API authentication
resource "aws_secretsmanager_secret" "redshift_db_secret" {
  name = local.redshift_secret_name
}

resource "aws_secretsmanager_secret_version" "redshift_db_secret_version" {
  secret_id     = aws_secretsmanager_secret.redshift_db_secret.id
  secret_string = jsonencode({
    username = aws_redshift_cluster.covid19_cluster.master_username,
    password = aws_redshift_cluster.covid19_cluster.master_password
  })
}
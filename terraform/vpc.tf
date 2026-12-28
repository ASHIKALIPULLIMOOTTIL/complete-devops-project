# ---------------------------------------------------------------
# Networking: 1 VPC, 2 PUBLIC subnets in 2 AZs (EKS requires 2 AZs).
#
# COST CHOICE: no private subnets, so no NAT Gateway (~$33/month).
# Nodes get public IPs; the node security group (created by EKS)
# still blocks unsolicited inbound traffic from the internet.
# In a real company you'd use private subnets + NAT.
# ---------------------------------------------------------------

data "aws_availability_zones" "available" {
  state = "available"
}

resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true # required by EKS nodes

  tags = { Name = "${var.cluster_name}-vpc" }
}

# Internet Gateway: gives the public subnets a route to the internet (free).
resource "aws_internet_gateway" "main" {
  vpc_id = aws_vpc.main.id
  tags   = { Name = "${var.cluster_name}-igw" }
}

resource "aws_subnet" "public" {
  count = 2

  vpc_id                  = aws_vpc.main.id
  cidr_block              = cidrsubnet(var.vpc_cidr, 8, count.index) # 10.0.0.0/24, 10.0.1.0/24
  availability_zone       = data.aws_availability_zones.available.names[count.index]
  map_public_ip_on_launch = true # nodes need public IPs to pull images (no NAT)

  tags = {
    Name = "${var.cluster_name}-public-${count.index + 1}"
    # Tells Kubernetes it may place internet-facing load balancers here.
    "kubernetes.io/role/elb"                    = "1"
    "kubernetes.io/cluster/${var.cluster_name}" = "shared"
  }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id

  route {
    cidr_block = "0.0.0.0/0"                  # all non-VPC traffic ...
    gateway_id = aws_internet_gateway.main.id # ... goes to the internet
  }

  tags = { Name = "${var.cluster_name}-public-rt" }
}

resource "aws_route_table_association" "public" {
  count          = 2
  subnet_id      = aws_subnet.public[count.index].id
  route_table_id = aws_route_table.public.id
}

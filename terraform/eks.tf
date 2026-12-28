# ---------------------------------------------------------------
# EKS control plane ($0.10/hour; the one cost we can't avoid)
# ---------------------------------------------------------------
resource "aws_eks_cluster" "main" {
  name     = var.cluster_name
  version  = var.kubernetes_version
  role_arn = aws_iam_role.cluster.arn

  vpc_config {
    subnet_ids              = aws_subnet.public[*].id
    endpoint_public_access  = true # so kubectl on your laptop can connect
    endpoint_private_access = true # nodes talk to the API inside the VPC
  }

  access_config {
    authentication_mode = "API"
    # Whoever runs `terraform apply` becomes cluster admin.
    bootstrap_cluster_creator_admin_permissions = true
  }

  # COST GUARD: never slide into paid extended support ($0.60/hr);
  # AWS auto-upgrades the version instead.
  upgrade_policy {
    support_type = "STANDARD"
  }

  # Control-plane logging is off on purpose (CloudWatch costs money).

  depends_on = [aws_iam_role_policy_attachment.cluster_policy]
}

# ---------------------------------------------------------------
# Managed node group: EC2 worker nodes that run your Pods.
# COST CHOICE: SPOT instances (~70-80% cheaper than on-demand).
# AWS can reclaim a Spot node with 2 minutes' notice; EKS then
# drains it and starts a replacement. Fine for learning.
# ---------------------------------------------------------------
resource "aws_eks_node_group" "spot" {
  cluster_name    = aws_eks_cluster.main.name
  node_group_name = "spot-nodes"
  node_role_arn   = aws_iam_role.node.arn
  subnet_ids      = aws_subnet.public[*].id

  capacity_type  = "SPOT"
  instance_types = var.node_instance_types
  ami_type       = "AL2023_x86_64_STANDARD" # Amazon Linux 2023
  disk_size      = 20                       # GiB per node (the minimum sensible size)

  scaling_config {
    desired_size = var.node_count
    min_size     = 1
    max_size     = var.node_count
  }

  update_config {
    max_unavailable = 1 # node upgrades replace one node at a time
  }

  depends_on = [aws_iam_role_policy_attachment.node]
}

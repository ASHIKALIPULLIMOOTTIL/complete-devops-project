variable "region" {
  description = "AWS region"
  type        = string
  default     = "ap-south-1" # Mumbai
}

variable "cluster_name" {
  description = "EKS cluster name"
  type        = string
  default     = "devops-eks"
}

variable "kubernetes_version" {
  description = "EKS version. Must be in STANDARD support: extended support costs 6x more."
  type        = string
  default     = "1.37"
}

variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}

variable "node_instance_types" {
  description = "Several similar types so Spot capacity is easier to get"
  type        = list(string)
  default     = ["t3a.medium", "t3.medium", "t2.medium"] # 2 vCPU, 4 GiB
}

variable "node_count" {
  description = "Number of worker nodes"
  type        = number
  default     = 2
}

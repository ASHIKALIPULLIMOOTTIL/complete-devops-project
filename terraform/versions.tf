terraform {
  required_version = ">= 1.6"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # State is kept locally in terraform.tfstate (free, simple).
  # Do NOT delete that file until you have run `terraform destroy`,
  # or Terraform will forget what it created.
}

provider "aws" {
  region = var.region

  # Every resource gets these tags, so you can find (and verify the
  # deletion of) everything this project created in the AWS console.
  default_tags {
    tags = {
      Project   = "complete-devops-project"
      ManagedBy = "terraform"
    }
  }
}

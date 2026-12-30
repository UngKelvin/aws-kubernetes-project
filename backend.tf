terraform {
  backend "s3" {
    bucket       = "aws-k3s-tfstate-205280146034-use1"
    key          = "aws-kubernetes-project/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}

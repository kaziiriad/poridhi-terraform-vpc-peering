terraform {
  backend "s3" {
    bucket         = "poridhi-tfstate-vpc-peering-23528baa"
    key            = "iac/vpc-peering/terraform.tfstate"
    region         = "ap-southeast-1"
    dynamodb_table = "poridhi-tflock-vpc-peering"
    encrypt        = true
  }
}

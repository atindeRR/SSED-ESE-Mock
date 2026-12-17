Manual Terminal Screenshots Needed for Lab 3 (Terraform):
1. terraform -chdir=./terraform apply & terraform output & terraform state list & terraform plan -detailed-exitcode (showing exit code 0)
2. terraform -chdir=./terraform destroy & cat ./terraform/destroy.log & ./verify.sh -c verify.env --suite lab3 -v

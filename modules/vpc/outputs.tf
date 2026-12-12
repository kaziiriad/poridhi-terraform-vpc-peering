output "vpc_id" {
  description = "ID of the created VPC."
  value       = aws_vpc.this.id
}

output "vpc_cidr" {
  description = "CIDR block of the created VPC."
  value       = aws_vpc.this.cidr_block
}

output "subnet_id" {
  description = "ID of the created public subnet."
  value       = aws_subnet.public.id
}

output "route_table_id" {
  description = "ID of the public route table."
  value       = aws_route_table.public.id
}

output "igw_id" {
  description = "ID of the internet gateway."
  value       = aws_internet_gateway.this.id
}

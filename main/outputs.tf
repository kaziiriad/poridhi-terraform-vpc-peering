output "vpc_a_id" {
  description = "ID of VPC-A."
  value       = module.vpc_a.vpc_id
}

output "vpc_b_id" {
  description = "ID of VPC-B."
  value       = module.vpc_b.vpc_id
}

output "vpc_a_route_table_id" {
  description = "Route table ID of VPC-A."
  value       = module.vpc_a.route_table_id
}

output "vpc_b_route_table_id" {
  description = "Route table ID of VPC-B."
  value       = module.vpc_b.route_table_id
}

output "vpc_peering_connection_id" {
  description = "ID of the VPC peering connection between VPC-A and VPC-B."
  value       = aws_vpc_peering_connection.a_to_b.id
}

output "vpc_peering_status" {
  description = "Status of the VPC peering connection."
  value       = aws_vpc_peering_connection.a_to_b.accept_status
}

output "ec2_a_public_ip" {
  description = "Public IP address of EC2-A."
  value       = aws_instance.ec2_a.public_ip
}

output "ec2_a_private_ip" {
  description = "Private IP address of EC2-A."
  value       = aws_instance.ec2_a.private_ip
}

output "ec2_b_public_ip" {
  description = "Public IP address of EC2-B."
  value       = aws_instance.ec2_b.public_ip
}

output "ec2_b_private_ip" {
  description = "Private IP address of EC2-B."
  value       = aws_instance.ec2_b.private_ip
}

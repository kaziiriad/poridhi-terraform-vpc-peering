resource "aws_vpc_peering_connection" "a_to_b" {
  vpc_id      = module.vpc_a.vpc_id
  peer_vpc_id = module.vpc_b.vpc_id
  auto_accept = true

  tags = {
    Name = "vpc-a-to-vpc-b-peering"
  }
}

resource "aws_route" "vpc_a_to_vpc_b" {
  count = var.enable_peering_route_a_to_b ? 1 : 0

  route_table_id            = module.vpc_a.route_table_id
  destination_cidr_block    = var.vpc_b_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.a_to_b.id
}

resource "aws_route" "vpc_b_to_vpc_a" {
  route_table_id            = module.vpc_b.route_table_id
  destination_cidr_block    = var.vpc_a_cidr
  vpc_peering_connection_id = aws_vpc_peering_connection.a_to_b.id
}

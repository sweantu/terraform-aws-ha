variable "vpc_id" { type = string }
variable "public_subnet_ids" { type = list(string) }      # in same order as azs in root
variable "private_route_table_map" { type = map(string) } # az -> route_table_id
variable "azs" { type = list(string) }

# create one EIP per AZ and one NAT gateway
resource "aws_eip" "nat_eip" {
  for_each = { for idx, az in var.azs : az => az }
  domain   = "vpc"
  tags     = { Name = "nat-eip-${each.key}" }
}

resource "aws_nat_gateway" "nat" {
  for_each = { for idx, az in var.azs : az => az }

  allocation_id = aws_eip.nat_eip[each.key].id
  subnet_id     = element(var.public_subnet_ids, index(var.azs, each.key)) # pick public subnet in same index
  tags          = { Name = "nat-${each.key}" }

  depends_on = []
}

# create route in each AZ's private route table pointing to the NAT in same AZ
resource "aws_route" "private_to_nat" {
  for_each = { for az in var.azs : az => az }

  route_table_id         = lookup(var.private_route_table_map, each.key)
  destination_cidr_block = "0.0.0.0/0"
  nat_gateway_id         = aws_nat_gateway.nat[each.key].id
}

output "nat_gateway_ids" {
  value = [for ng in aws_nat_gateway.nat : ng.id]
}

output "nat_eip_ids" {
  value = [for e in aws_eip.nat_eip : e.id]
}

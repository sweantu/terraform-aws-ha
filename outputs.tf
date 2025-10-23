output "vpc_id" { value = module.vpc.vpc_id }
output "public_subnets" { value = module.vpc.public_subnet_ids }
output "private_subnets" { value = module.vpc.private_subnet_ids }
output "nat_gateway_ids" { value = module.nat.nat_gateway_ids }
output "alb_dns_name" { value = module.alb.alb_dns_name }
output "instance_ids" { value = module.compute.instance_ids }

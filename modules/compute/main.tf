variable "instance_ami" { type = string }
variable "instance_type" { type = string }
variable "root_volume_size" { type = number }
variable "private_subnet_ids" { type = list(string) }
variable "vpc_id" { type = string }
variable "create_key_pair" { type = bool }
variable "key_name" { type = string }
variable "ec2_sg_id" { type = string } # ALB SG id for security group ingress reference (optional)


# optional key pair resource is left to user; assume provided key exists if create_key_pair true
# Launch one instance in each private subnet
resource "aws_instance" "app" {
  for_each = { for idx, id in var.private_subnet_ids : idx => id }

  ami                    = var.instance_ami
  instance_type          = var.instance_type
  subnet_id              = each.value
  vpc_security_group_ids = [var.ec2_sg_id]

  root_block_device {
    volume_size = var.root_volume_size
    volume_type = "gp2"
  }

  key_name = var.create_key_pair ? var.key_name : null

  user_data = <<-EOF
              #!/bin/bash
              apt-get update -y
              apt-get install -y apache2
              echo "Hello from private subnet ${each.value}" > /var/www/html/index.html
              systemctl enable apache2
              systemctl start apache2
              EOF

  tags = {
    Name = "app-${each.key}"
  }
}

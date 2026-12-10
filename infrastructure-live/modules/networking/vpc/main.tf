data "aws_availability_zones" "this" {}

resource "aws_vpc" "this" {
  cidr_block = var.cidr_block
  tags = var.tags
}

resource "aws_subnet" "private_subnets" {
  for_each = var.private_subnets

  vpc_id            = aws_vpc.this.id
  cidr_block        = each.value.cidr
  availability_zone = data.aws_availability_zones.this.names[each.value.az]

  tags = merge(var.tags, {
    Name = each.key
  })
}

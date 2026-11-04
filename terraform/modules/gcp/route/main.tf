resource "google_compute_route" "route_all_to_gateway_from_public" {
  name             = "route-vpn"
  network          = var.network_id
  dest_range       = "0.0.0.0/0"
  next_hop_gateway = "default-internet-gateway"
  tags = ["public"]
}

resource "google_compute_route" "route_all_to_bastion_from_private" {
  name             = "route-vpn"
  network          = var.network_id
  dest_range       = "0.0.0.0/0"
  next_hop_instance = var.bastion_id
  tags = ["private"]
}
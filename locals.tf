locals {
  # True when more than one region is requested → hub-to-hub peering is created
  is_multi_region = length(var.regions) > 1

  # Keyed by short_name for easy for_each usage
  regions_map = { for r in var.regions : r.short_name => r }

  # Full-mesh peering pairs (A→B and B→A) – only populated in multi-region mode
  vnet_peering_pairs = local.is_multi_region ? {
    for pair in flatten([
      for src_key in keys(local.regions_map) : [
        for dst_key in keys(local.regions_map) : {
          key     = "${src_key}-to-${dst_key}"
          src_key = src_key
          dst_key = dst_key
        }
        if src_key != dst_key
      ]
    ]) : pair.key => pair
  } : {}

  # True when at least one gateway type is requested
  deploy_gateway_subnet = var.deploy_vpn_gateway || var.deploy_er_gateway
}

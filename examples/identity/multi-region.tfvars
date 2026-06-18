# ============================================================
# Identity Spoke Overlay — Multi-Region (East US + West US 2)
#
# Use alongside examples\multi-region.tfvars:
#   terraform apply \
#     -var-file="examples/multi-region.tfvars" \
#     -var-file="examples/identity/multi-region.tfvars"
#
# identity_subscription_id overrides the value in multi-region.tfvars.
# Set it to the dedicated identity subscription ID.
# ============================================================

identity_subscription_id = "00000000-0000-0000-0000-000000000001" # <-- replace with identity subscription ID

# Keys must match short_name values in the regions list
identity_vnets = {
  eus = {
    address_space    = ["10.10.0.0/16"]
    dc_subnet_prefix = "10.10.0.0/24"
  }
  wus2 = {
    address_space    = ["10.11.0.0/16"]
    dc_subnet_prefix = "10.11.0.0/24"
  }
}

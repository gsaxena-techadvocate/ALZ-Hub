# ============================================================
# Identity Spoke Overlay — Single-Region (Australia East)
#
# Use alongside examples\single-region.tfvars:
#   terraform apply \
#     -var-file="examples/single-region.tfvars" \
#     -var-file="examples/identity/single-region.tfvars"
#
# identity_subscription_id overrides the value in single-region.tfvars.
# Set it to the dedicated identity subscription ID.
# ============================================================

identity_subscription_id = "aa99492d-2efe-4d6e-995c-ec734bd0cbb3" # <-- replace with identity subscription ID

# Key must match short_name in the regions list ("aus" for Australia East)
identity_vnets = {
  aus = {
    address_space    = ["10.10.0.0/16"]
    dc_subnet_prefix = "10.10.0.0/24"
  }
}

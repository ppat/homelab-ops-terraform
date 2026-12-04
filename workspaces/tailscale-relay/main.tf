locals {
  name      = "tailscale-peer-relay"
  relay_tag = "tag:cloudlab-peer-relay"

  cloud_init_template = "${path.module}/cloud-init.yaml.tftpl"

  # Non-secret values rendered into the cloud-init template.
  cloud_init_inputs = {
    hostname   = local.name
    relay_port = var.relay_port
    relay_tag  = local.relay_tag
  }
}

# The VM is disposable. All of its configuration lives in cloud-init, and cloud-init runs once, so
# any configuration change is applied by replacing the VM. This resource records a hash of the
# template and its non-secret inputs. When the hash changes, the key below is replaced, which
# changes the server's user_data, which replaces the server. `terraform plan` shows all three.
# A rebuild with no edit is: terraform apply -replace=terraform_data.cloud_init
#
# A replaced VM gets a new public IP, and the old node stays offline in the tailnet until it is
# deleted by hand in the Tailscale admin console. Peers learn the new relay endpoint from the
# control plane, so they need no change.
resource "terraform_data" "cloud_init" {
  input = sha256(join("", [
    file(local.cloud_init_template),
    jsonencode(local.cloud_init_inputs),
  ]))
}

# Single-use key consumed on first boot. recreate_if_invalid = "never" keeps a used or expired key
# from triggering a replacement on its own. Only the cloud-init hash does.
resource "tailscale_tailnet_key" "relay" {
  reusable            = false
  ephemeral           = false
  preauthorized       = true
  expiry              = 86400
  tags                = [local.relay_tag]
  description         = "hetzner peer relay"
  recreate_if_invalid = "never"

  lifecycle {
    replace_triggered_by = [terraform_data.cloud_init]
  }
}

resource "hcloud_firewall" "relay" {
  name = local.name

  rule {
    description = "tailscale peer relay"
    direction   = "in"
    protocol    = "udp"
    port        = tostring(var.relay_port)
    source_ips  = ["0.0.0.0/0", "::/0"]
  }

  rule {
    description = "icmp for path diagnostics"
    direction   = "in"
    protocol    = "icmp"
    source_ips  = ["0.0.0.0/0", "::/0"]
  }
}

# No ssh_keys and no SSH firewall rule. Admin access is Tailscale SSH. Break-glass is the Hetzner
# web console after resetting the root password from the Hetzner console.
resource "hcloud_server" "relay" {
  name         = local.name
  server_type  = var.server_type
  image        = "ubuntu-24.04"
  location     = var.location
  firewall_ids = [hcloud_firewall.relay.id]

  public_net {
    ipv4_enabled = true
    ipv6_enabled = true
  }

  # user_data forces replacement when it changes. It embeds the key, so a new key replaces the server.
  user_data = templatefile(local.cloud_init_template, merge(local.cloud_init_inputs, {
    auth_key = tailscale_tailnet_key.relay.key
  }))

  labels = {
    role = "tailscale-peer-relay"
  }
}

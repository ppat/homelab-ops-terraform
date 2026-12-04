# tailscale-relay

A Hetzner Cloud VM (Ubuntu 24.04) that runs `tailscaled` as a Tailscale peer relay and nothing else. It is not a
subnet router, exit node or app connector. Peers that cannot connect directly (CI runners, the homelab Connector,
travelling laptops and phones) can relay through it instead of DERP. If the relay is down, peers fall back to DERP.

Terraform creates the VM, a Hetzner firewall that admits only the relay UDP port (40000) and ICMP, and a single-use
Tailscale auth key that the VM consumes on first boot. All configuration lives in `cloud-init.yaml.tftpl`.

## Access

```bash
tailscale ssh root@tailscale-peer-relay
```

There is no public SSH. If the node is not reachable over the tailnet, use the Hetzner web console. Reset the root
password from the Hetzner console first.

## Diagnostics

On the VM:

```bash
tailscale status
tailscale debug prefs | grep -i relay     # RelayServerPort should be 40000
journalctl -u tailscaled
less /var/log/cloud-init-output.log       # first boot, if the node never joined the tailnet
```

Hetzner console, server Graphs, Traffic shows outbound bytes. Near zero while peers report `peer-relay` paths
means traffic is not crossing the relay.

## Changing or rebuilding the VM

The VM is disposable. Cloud-init runs once, so every change is applied by replacing the VM. Edit
`cloud-init.yaml.tftpl` or the non-secret inputs in `main.tf`, then `terraform plan` shows the auth key and the server
being replaced together. To rebuild without an edit:

```bash
terraform apply -replace=terraform_data.cloud_init
```

A replaced VM gets a new public IP. The previous node stays offline in the Tailscale admin console until it is
deleted by hand.

## Tailscale policy

The policy file is edited in the admin console, not by Terraform. The workspace depends on these entries.

In `tagOwners`:

```json
"tag:cloudlab-peer-relay": []
```

In `grants`, the relay capability:

```json
{
  "src": [
    "tag:mobile-devices",
    "tag:github-action-ci-runner",
    "tag:homelab-subnet-router",
    "tag:homelab-exit-node"
  ],
  "dst": ["tag:cloudlab-peer-relay"],
  "app": { "tailscale.com/cap/relay": [] }
}
```

In `grants`, network access for SSH:

```json
{
  "src": ["tag:mobile-devices"],
  "dst": ["tag:cloudlab-peer-relay"],
  "ip": ["tcp:22"]
}
```

In `ssh`:

```json
{
  "action": "accept",
  "src": ["tag:mobile-devices"],
  "dst": ["tag:cloudlab-peer-relay"],
  "users": ["root"]
}
```

## Credentials

Provider credentials come from the environment: `HCLOUD_TOKEN`, `TAILSCALE_OAUTH_CLIENT_ID` and
`TAILSCALE_OAUTH_CLIENT_SECRET`. The OAuth client needs the `auth_keys` write scope and the tag
`tag:cloudlab-peer-relay`.

variable "location" {
  description = "Hetzner Cloud location. Fall back to nbg1 or fsn1 if hel1 refuses server creation."
  type        = string
  default     = "hel1"
}

variable "server_type" {
  description = "Hetzner Cloud server type. CX and CAX types have been unorderable since mid-2026, so this uses CPX."
  type        = string
  default     = "cpx02"
}

variable "relay_port" {
  description = "UDP port tailscaled listens on for peer relay traffic. Opened in the Hetzner firewall."
  type        = number
  default     = 40000
}

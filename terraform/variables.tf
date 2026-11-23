variable "account_id" {
  description = "Cloudflare account ID that owns the tunnel and the Access application."
  type        = string
}

variable "zone_id" {
  description = "Cloudflare zone ID in which the public hostname is created."
  type        = string
}

variable "hostname" {
  description = "Fully qualified public hostname for the T3 Code server, for example t3.example.com. It must belong to the zone given by zone_id."
  type        = string

  validation {
    condition     = can(regex("^([a-z0-9]([a-z0-9-]{0,61}[a-z0-9])?\\.)+[a-z]{2,63}$", var.hostname))
    error_message = "hostname must be a lowercase DNS name such as t3.example.com, without a scheme, port, or path."
  }
}

variable "name" {
  description = "Name used for the tunnel, the Access application, and the Access policy."
  type        = string
  default     = "t3code"
}

variable "allowed_emails" {
  description = "Email addresses that Cloudflare Access admits."
  type        = list(string)
  default     = []
}

variable "allowed_email_domains" {
  description = "Email domains that Cloudflare Access admits, for example example.com."
  type        = list(string)
  default     = []
}

variable "allowed_access_group_ids" {
  description = "IDs of existing Cloudflare Access groups whose members are admitted."
  type        = list(string)
  default     = []
}

variable "allowed_idp_ids" {
  description = "Identity provider IDs offered on the Access login page. An empty list offers every IdP configured in the account."
  type        = list(string)
  default     = []
}

variable "session_duration" {
  description = "How long an Access session lasts before the user must sign in again."
  type        = string
  default     = "24h"
}

variable "create_service_token" {
  description = "Create an Access service token for non-interactive clients, such as health checks. The token can reach the server only with T3 Code's own pairing credentials."
  type        = bool
  default     = false
}

variable "service_token_duration" {
  description = "Lifetime of the service token when create_service_token is true."
  type        = string
  default     = "8760h"
}

variable "expose_tunnel_token" {
  description = "Read the tunnel token into state and the tunnel_token output. Set false to keep it out of state and fetch it with `cloudflared tunnel token <tunnel_id>`."
  type        = bool
  default     = true
}

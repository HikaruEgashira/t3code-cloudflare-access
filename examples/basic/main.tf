terraform {
  required_version = ">= 1.6"
}

# Reads CLOUDFLARE_API_TOKEN. Required permissions: Account > Cloudflare Tunnel: Edit,
# Account > Access: Apps and Policies: Edit, Account > Access: Service Tokens: Edit
# (only with create_service_token), Zone > DNS: Edit.
provider "cloudflare" {}

variable "account_id" {
  type = string
}

variable "zone_id" {
  type = string
}

variable "hostname" {
  type = string
}

variable "allowed_emails" {
  type = list(string)
}

module "t3code" {
  source = "github.com/HikaruEgashira/t3code-cloudflare-access//terraform?ref=v0.1.11"

  account_id     = var.account_id
  zone_id        = var.zone_id
  hostname       = var.hostname
  allowed_emails = var.allowed_emails
}

output "url" {
  value = module.t3code.url
}

output "hostname" {
  value = module.t3code.hostname
}

output "tunnel_token" {
  value     = module.t3code.tunnel_token
  sensitive = true
}

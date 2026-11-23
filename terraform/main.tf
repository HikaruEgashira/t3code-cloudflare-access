locals {
  include_rules = concat(
    [for email in var.allowed_emails : { email = { email = email } }],
    [for domain in var.allowed_email_domains : { email_domain = { domain = domain } }],
    [for id in var.allowed_access_group_ids : { group = { id = id } }],
  )
}

check "access_policy_admits_someone" {
  assert {
    condition     = length(local.include_rules) > 0
    error_message = "Set at least one of allowed_emails, allowed_email_domains, or allowed_access_group_ids; otherwise nobody can sign in."
  }
}

# config_src = "local" keeps routing on the host: `t3` starts cloudflared with
# `--url http://127.0.0.1:<port>`, so the tunnel can reach only the T3 Code server.
resource "cloudflare_zero_trust_tunnel_cloudflared" "this" {
  account_id = var.account_id
  name       = var.name
  config_src = "local"
}

# Omitted with expose_tunnel_token = false, so the token never enters state;
# fetch it out of band with `cloudflared tunnel token <tunnel_id>`.
data "cloudflare_zero_trust_tunnel_cloudflared_token" "this" {
  count      = var.expose_tunnel_token ? 1 : 0
  account_id = var.account_id
  tunnel_id  = cloudflare_zero_trust_tunnel_cloudflared.this.id
}

resource "cloudflare_dns_record" "this" {
  zone_id = var.zone_id
  name    = var.hostname
  type    = "CNAME"
  content = "${cloudflare_zero_trust_tunnel_cloudflared.this.id}.cfargotunnel.com"
  proxied = true
  ttl     = 1
  comment = "T3 Code via Cloudflare Tunnel (${var.name})"
}

resource "cloudflare_zero_trust_access_policy" "allow" {
  account_id       = var.account_id
  name             = "${var.name} users"
  decision         = "allow"
  include          = local.include_rules
  session_duration = var.session_duration
}

resource "cloudflare_zero_trust_access_service_token" "this" {
  count      = var.create_service_token ? 1 : 0
  account_id = var.account_id
  name       = "${var.name} service"
  duration   = var.service_token_duration
}

resource "cloudflare_zero_trust_access_policy" "service" {
  count      = var.create_service_token ? 1 : 0
  account_id = var.account_id
  name       = "${var.name} service token"
  decision   = "non_identity"
  include = [{
    service_token = { token_id = cloudflare_zero_trust_access_service_token.this[0].id }
  }]
}

resource "cloudflare_zero_trust_access_application" "this" {
  account_id                 = var.account_id
  name                       = var.name
  type                       = "self_hosted"
  domain                     = var.hostname
  session_duration           = var.session_duration
  allowed_idps               = length(var.allowed_idp_ids) > 0 ? var.allowed_idp_ids : null
  auto_redirect_to_identity  = length(var.allowed_idp_ids) == 1
  app_launcher_visible       = true
  http_only_cookie_attribute = true
  same_site_cookie_attribute = "lax"
  enable_binding_cookie      = false

  destinations = [{
    type = "public"
    uri  = var.hostname
  }]

  policies = concat(
    [{ id = cloudflare_zero_trust_access_policy.allow.id, precedence = 1 }],
    [for policy in cloudflare_zero_trust_access_policy.service : { id = policy.id, precedence = 2 }],
  )
}

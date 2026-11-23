output "url" {
  description = "Public URL of the T3 Code server."
  value       = "https://${var.hostname}"
}

output "hostname" {
  description = "Public hostname; pass it to `t3 connect access enable --hostname`."
  value       = var.hostname
}

output "tunnel_id" {
  description = "ID of the Cloudflare Tunnel."
  value       = cloudflare_zero_trust_tunnel_cloudflared.this.id
}

output "tunnel_token" {
  description = "Connector token; pass it to `t3 connect access enable --token-file`. Null when expose_tunnel_token is false. Treat it as a secret."
  value       = try(data.cloudflare_zero_trust_tunnel_cloudflared_token.this[0].token, null)
  sensitive   = true
}

output "access_application_id" {
  description = "ID of the Cloudflare Access application."
  value       = cloudflare_zero_trust_access_application.this.id
}

output "access_application_aud" {
  description = "Audience tag of the Access application, for verifying Cf-Access-Jwt-Assertion."
  value       = cloudflare_zero_trust_access_application.this.aud
}

output "service_token_client_id" {
  description = "CF-Access-Client-Id for the service token, or null."
  value       = try(cloudflare_zero_trust_access_service_token.this[0].client_id, null)
}

output "service_token_client_secret" {
  description = "CF-Access-Client-Secret for the service token, or null."
  value       = try(cloudflare_zero_trust_access_service_token.this[0].client_secret, null)
  sensitive   = true
}

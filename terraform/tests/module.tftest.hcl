mock_provider "cloudflare" {
  mock_data "cloudflare_zero_trust_tunnel_cloudflared_token" {
    defaults = {
      token = "eyJhIjoiYWNjdCIsInQiOiJ0dW5uZWwiLCJzIjoic2VjcmV0In0="
    }
  }
}

variables {
  account_id     = "0123456789abcdef0123456789abcdef"
  zone_id        = "fedcba9876543210fedcba9876543210"
  hostname       = "t3.example.com"
  allowed_emails = ["dev@example.com"]
}

run "tunnel_is_locally_configured_and_dns_points_to_it" {
  command = apply

  assert {
    condition     = cloudflare_zero_trust_tunnel_cloudflared.this.config_src == "local"
    error_message = "The tunnel must use local config so t3 pins the origin to its loopback listener."
  }

  assert {
    condition     = cloudflare_dns_record.this.content == "${cloudflare_zero_trust_tunnel_cloudflared.this.id}.cfargotunnel.com"
    error_message = "The DNS record must target the tunnel."
  }

  assert {
    condition     = cloudflare_dns_record.this.proxied
    error_message = "The DNS record must be proxied so Access applies."
  }

  assert {
    condition     = output.url == "https://t3.example.com"
    error_message = "Unexpected url output."
  }
}

run "access_policy_includes_every_principal_kind" {
  command = plan

  variables {
    allowed_email_domains    = ["example.org"]
    allowed_access_group_ids = ["group-1"]
  }

  assert {
    condition     = length(cloudflare_zero_trust_access_policy.allow.include) == 3
    error_message = "Each email, domain, and group must become an include rule."
  }

  assert {
    condition     = cloudflare_zero_trust_access_policy.allow.decision == "allow"
    error_message = "The user policy must allow."
  }

  assert {
    condition     = length(cloudflare_zero_trust_access_service_token.this) == 0
    error_message = "No service token unless requested."
  }
}

run "service_token_is_opt_in" {
  command = plan

  variables {
    create_service_token = true
  }

  assert {
    condition     = length(cloudflare_zero_trust_access_policy.service) == 1 && cloudflare_zero_trust_access_policy.service[0].decision == "non_identity"
    error_message = "A requested service token gets a non_identity policy."
  }
}

run "rejects_policy_that_admits_nobody" {
  command = plan

  variables {
    allowed_emails = []
  }

  expect_failures = [check.access_policy_admits_someone]
}

run "rejects_url_as_hostname" {
  command = plan

  variables {
    hostname = "https://t3.example.com"
  }

  expect_failures = [var.hostname]
}

run "token_can_stay_out_of_state" {
  command = plan

  variables {
    expose_tunnel_token = false
  }

  assert {
    condition     = length(data.cloudflare_zero_trust_tunnel_cloudflared_token.this) == 0 && output.tunnel_token == null
    error_message = "With expose_tunnel_token = false, no token may be read."
  }
}

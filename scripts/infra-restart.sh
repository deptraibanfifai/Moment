#!/usr/bin/env bash
source "$(dirname -- "${BASH_SOURCE[0]}")/infra-common.sh"
infra_init
infra_check_secrets
infra_ports
infra_compose restart "${SERVICES[@]}"
infra_compose start --wait --wait-timeout 180
infra_ownership
infra_check_secrets record
infra_urls

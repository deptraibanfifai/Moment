#!/usr/bin/env bash
source "$(dirname -- "${BASH_SOURCE[0]}")/infra-common.sh"
infra_init
infra_compose stop "${SERVICES[@]}"

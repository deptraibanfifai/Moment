#!/usr/bin/env bash
source "$(dirname -- "${BASH_SOURCE[0]}")/infra-common.sh"
infra_init
infra_compose ps --all
ids="$(infra_compose ps --quiet --status running)"
if [[ -n "$ids" ]]; then
  mapfile -t running <<< "$ids"
  docker stats --no-stream --format 'table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}' "${running[@]}"
fi
infra_urls

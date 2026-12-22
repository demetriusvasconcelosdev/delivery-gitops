#!/usr/bin/env bash
set -euo pipefail

for env in dev prod vault-local; do
  echo "Ambiente $env"
  helm lint chart -f "env/$env.yaml" --strict
  output=$(helm template "delivery-$env" chart -f "env/$env.yaml")
  kubeconform -strict -kubernetes-version 1.32.0 -summary <<< "$output"
  if [[ "$env" = prod ]]; then
    grep -q '^kind: HorizontalPodAutoscaler$' <<< "$output"
    grep -q '^  minReplicas: 3$' <<< "$output"
    grep -q '^  maxReplicas: 9$' <<< "$output"
    if grep -q '^  replicas:' <<< "$output"; then
      echo 'A réplica de produção deve ser controlada pelo HPA'
      exit 1
    fi
  else
    grep -q '^  replicas: 2$' <<< "$output"
    if grep -q '^kind: HorizontalPodAutoscaler$' <<< "$output"; then
      echo 'O ambiente local deve ter capacidade fixa'
      exit 1
    fi
  fi
done

invalid_settings=(image=nginx:latest image=nginx replicas=2 scaling.max=2 environment=qa port=70000 user=0 scaling.cpu=101 probe=health replicas=3.5)
for invalid in "${invalid_settings[@]}"; do
  if helm template blocked chart -f env/prod.yaml --set "$invalid" >/dev/null 2>&1; then
    echo "Configuração inválida aceita $invalid"
    exit 1
  fi
  echo "Bloqueado $invalid"
done

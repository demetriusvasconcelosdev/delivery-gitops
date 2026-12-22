#!/usr/bin/env bash
set -euo pipefail
for env in dev prod vault-local; do
  helm lint chart -f env/$env.yaml --strict
  helm template "delivery-$env" chart -f env/$env.yaml | kubeconform -strict -kubernetes-version 1.32.0 -summary
done
for invalid in image=nginx:latest image=nginx replicas=2 scaling.max=1 environment=qa; do
  if helm template blocked chart -f env/prod.yaml --set "$invalid" >/dev/null 2>&1; then
    echo "Configuração inválida aceita $invalid"
    exit 1
  fi
done
echo 'Cinco configurações inválidas bloqueadas'

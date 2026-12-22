{{- define "delivery.validate" -}}
{{- if not (has .Values.environment (list "dev" "prod")) }}{{ fail "Ambiente desconhecido" }}{{ end }}
{{- if or (lt (int .Values.replicas) 2) (and (eq .Values.environment "prod") (lt (int .Values.replicas) 3)) }}{{ fail "Réplicas abaixo do piso do ambiente" }}{{ end }}
{{- if and .Values.scaling.enabled (lt (int .Values.scaling.max) (int .Values.replicas)) }}{{ fail "Máximo inferior ao mínimo" }}{{ end }}
{{- if not (regexMatch "^.+(:[a-zA-Z0-9._-]+|@sha256:[a-f0-9]{64})$" .Values.image) }}{{ fail "Imagem sem versão" }}{{ end }}
{{- if hasSuffix ":latest" .Values.image }}{{ fail "Use uma versão fixa" }}{{ end }}
{{- end -}}

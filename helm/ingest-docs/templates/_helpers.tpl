{{- define "ingest-docs.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "ingest-docs.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{- define "ingest-docs.selectorLabels" -}}
app.kubernetes.io/name: {{ include "ingest-docs.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{- define "ingest-docs.labels" -}}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" }}
{{ include "ingest-docs.selectorLabels" . }}
app.kubernetes.io/version: {{ include "ingest-docs.imageTag" . | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "ingest-docs.imageTag" -}}
{{- .Values.image.tag | default .Chart.AppVersion }}
{{- end }}

{{- define "ingest-docs.tlsSecretName" -}}
{{- .Values.ingress.tlsSecretName | default (printf "%s-tls" (.Values.host | replace "." "-")) }}
{{- end }}

{{- define "ingest-docs.basePath" -}}
{{- $bp := .Values.basePath | default "" | trimSuffix "/" }}
{{- if and $bp (not (hasPrefix "/" $bp)) }}
{{- fail "basePath must start with \"/\" (e.g. /docs)" }}
{{- end }}
{{- $bp }}
{{- end }}

{{- define "ingest-docs.probePath" -}}
{{- printf "%s%s" (include "ingest-docs.basePath" .) .Values.startPage }}
{{- end }}

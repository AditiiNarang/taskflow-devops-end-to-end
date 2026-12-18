{{- define "ssed-makeup.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "ssed-makeup.fullname" -}}
{{- printf "%s-%s" .Release.Name (include "ssed-makeup.name" .) | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "ssed-makeup.labels" -}}
app.kubernetes.io/name: {{ include "ssed-makeup.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Values.image.tag | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{- define "ssed-makeup.selectorLabels" -}}
app.kubernetes.io/name: {{ include "ssed-makeup.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

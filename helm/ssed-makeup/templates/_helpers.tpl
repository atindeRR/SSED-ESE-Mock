{{- define "ssed-makeup.fullname" -}}
{{- printf "%s-frontend" .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "ssed-makeup.labels" -}}
app.kubernetes.io/name: ssed-makeup
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Values.image.tag | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{- define "ssed-makeup.selectorLabels" -}}
app.kubernetes.io/name: ssed-makeup
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

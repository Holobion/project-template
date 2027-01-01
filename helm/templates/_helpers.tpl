{{- define "app.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "app.fullname" -}}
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

{{- define "app.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "app.labels" -}}
helm.sh/chart: {{ include "app.chart" . }}
{{ include "app.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{- define "app.selectorLabels" -}}
app.kubernetes.io/name: {{ include "app.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{- /* Database variables: taken from the PostgreSQL sub-chart when it is enabled, from externalDatabase when it is set, empty otherwise. */ -}}
{{- define "app.databaseEnv" -}}
{{- if .Values.postgresql.enabled }}
{{- $postgresql := .Subcharts.postgresql }}
- name: POSTGRES_HOST
  value: {{ include "postgresql.v1.primary.fullname" $postgresql | quote }}
- name: POSTGRES_PORT
  value: {{ include "postgresql.v1.service.port" $postgresql | quote }}
- name: POSTGRES_USER
  value: {{ include "postgresql.v1.username" $postgresql | quote }}
- name: POSTGRES_DB
  value: {{ include "postgresql.v1.database" $postgresql | quote }}
- name: POSTGRES_PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ include "postgresql.v1.secretName" $postgresql }}
      key: {{ include "postgresql.v1.userPasswordKey" $postgresql }}
{{- else if or .Values.externalDatabase.host .Values.externalDatabase.existingSecret }}
{{- with .Values.externalDatabase }}
- name: POSTGRES_HOST
  value: {{ required "externalDatabase.host is required to use an external PostgreSQL server" .host | quote }}
- name: POSTGRES_PORT
  value: {{ .port | quote }}
- name: POSTGRES_USER
  value: {{ .user | quote }}
- name: POSTGRES_DB
  value: {{ .database | quote }}
- name: POSTGRES_PASSWORD
  valueFrom:
    secretKeyRef:
      name: {{ required "externalDatabase.existingSecret is required to use an external PostgreSQL server" .existingSecret }}
      key: {{ .existingSecretPasswordKey }}
{{- end }}
{{- end }}
{{- end }}

{{- define "app.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "app.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

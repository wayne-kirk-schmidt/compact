{{- define "chassis.workloads.v1" -}}
{{- if .Values.enabled }}
{{- if not .Values.demo }}{{ fail "Business engines are not implemented. Set demo=true only for the explicitly synthetic demonstration." }}{{ end }}
{{- $hasSite := false }}
{{- range .Values.workloads }}{{ if eq .site $.Values.site }}{{ $hasSite = true }}{{ end }}{{ end }}
{{- if not $hasSite }}{{ fail "No workloads registered at selected site" }}{{ end }}
{{- $root := . }}
{{- $seen := dict }}
{{- range .Values.workloads }}
{{- if hasKey $seen .name }}{{ fail "Duplicate workload name" }}{{ end }}
{{- $_ := set $seen .name true }}
{{- if gt (int .scaling.min) (int .scaling.max) }}{{ fail "scaling.min exceeds max" }}{{ end }}
{{- if and (eq .kind "DaemonSet") .scaling.enabled }}{{ fail "DaemonSet cannot use HPA" }}{{ end }}
{{- if and .scaling.enabled (or (lt (int .replicas) (int .scaling.min)) (gt (int .replicas) (int .scaling.max))) }}{{ fail "replicas outside scaling range" }}{{ end }}
{{- $floor := int .replicas }}
{{- if .scaling.enabled }}{{ $floor = int .scaling.min }}{{ end }}
{{- if and (eq .kind "Deployment") (ge (int .resiliency.minAvailable) $floor) }}{{ fail "minAvailable must leave room for voluntary eviction" }}{{ end }}
{{- if eq .site $root.Values.site }}
{{- $name := printf "%s-%s" $root.Release.Name .name | trunc 63 | trimSuffix "-" }}
---
apiVersion: apps/v1
kind: {{ .kind }}
metadata:
  name: {{ $name }}
  namespace: {{ $root.Release.Namespace }}
spec:
{{- if eq .kind "Deployment" }}
{{- if not .scaling.enabled }}
  replicas: {{ .replicas }}
{{- end }}
  strategy:
    type: RollingUpdate
    rollingUpdate: {maxUnavailable: 0, maxSurge: 1}
{{- end }}
  selector:
    matchLabels: {app.kubernetes.io/instance: {{ $root.Release.Name | quote }}, chassis.io/workload: {{ .name | quote }}}
  template:
    metadata:
      labels: {app.kubernetes.io/instance: {{ $root.Release.Name | quote }}, chassis.io/workload: {{ .name | quote }}}
    spec:
      automountServiceAccountToken: false
      terminationGracePeriodSeconds: {{ .resiliency.terminationSeconds }}
      securityContext: {runAsNonRoot: true, runAsUser: 10001, runAsGroup: 10001, seccompProfile: {type: RuntimeDefault}}
      nodeSelector:
        kubernetes.io/os: linux
{{ toYaml .placement.nodeSelector | indent 8 }}
      affinity:
        nodeAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            nodeSelectorTerms:
              - matchExpressions:
                  - key: kubernetes.io/arch
                    operator: In
                    values:
{{ toYaml .requirements.architectures | indent 22 }}
{{- with .placement.tolerations }}
      tolerations:
{{ toYaml . | indent 8 }}
{{- end }}
{{- if and .resiliency.spread (eq .kind "Deployment") }}
      topologySpreadConstraints:
        - maxSkew: 1
          topologyKey: kubernetes.io/hostname
          whenUnsatisfiable: DoNotSchedule
          labelSelector:
            matchLabels: {app.kubernetes.io/instance: {{ $root.Release.Name | quote }}, chassis.io/workload: {{ .name | quote }}}
{{- end }}
      containers:
        - name: {{ .name }}
          image: {{ .image | quote }}
          imagePullPolicy: IfNotPresent
          env:
            - {name: CHASSIS_MODULE, value: {{ $root.Chart.Name | quote }}}
            - {name: CHASSIS_ROLE, value: {{ .name | quote }}}
          ports: [{name: http, containerPort: 8080}]
          securityContext: {allowPrivilegeEscalation: false, readOnlyRootFilesystem: true, capabilities: {drop: [ALL]}}
          resources:
{{ toYaml .resources | indent 12 }}
          startupProbe: {httpGet: {path: /healthz, port: http}, periodSeconds: 5, failureThreshold: 12}
          readinessProbe: {httpGet: {path: /readyz, port: http}, periodSeconds: 5}
          livenessProbe: {httpGet: {path: /healthz, port: http}, periodSeconds: 15}
---
apiVersion: v1
kind: Service
metadata:
  name: {{ $name }}
  namespace: {{ $root.Release.Namespace }}
spec:
  type: ClusterIP
  selector: {app.kubernetes.io/instance: {{ $root.Release.Name | quote }}, chassis.io/workload: {{ .name | quote }}}
  ports: [{name: http, port: 8080, targetPort: http}]
{{- if and (eq .kind "Deployment") (gt (int .resiliency.minAvailable) 0) }}
---
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata: {name: {{ $name }}, namespace: {{ $root.Release.Namespace }}}
spec:
  minAvailable: {{ .resiliency.minAvailable }}
  selector:
    matchLabels: {app.kubernetes.io/instance: {{ $root.Release.Name | quote }}, chassis.io/workload: {{ .name | quote }}}
{{- end }}
{{- if .scaling.enabled }}
---
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata: {name: {{ $name }}, namespace: {{ $root.Release.Namespace }}}
spec:
  scaleTargetRef: {apiVersion: apps/v1, kind: Deployment, name: {{ $name }}}
  minReplicas: {{ .scaling.min }}
  maxReplicas: {{ .scaling.max }}
  metrics:
    - type: Resource
      resource: {name: cpu, target: {type: Utilization, averageUtilization: {{ .scaling.cpuPercent }}}}
{{- end }}
{{- end }}
{{- end }}
{{- end }}

{{- end -}}

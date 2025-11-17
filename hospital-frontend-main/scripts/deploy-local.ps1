<#
.SYNOPSIS
  Build the Docker image, load it into a local cluster (kind/minikube) if required,
  install/upgrade the Helm chart, and optionally port-forward the service.

.DESCRIPTION
  This script automates the local deploy flow described in the repo README.
  It does not push images to remote registries. It supports three cluster modes:
    - kind (loads image into kind cluster)
    - minikube (builds inside minikube's Docker daemon)
    - docker (Docker Desktop Kubernetes or other local cluster using the same daemon)

.PARAMETER Cluster
  Cluster type: kind|minikube|docker (default: kind)

.PARAMETER ReleaseName
  Helm release name (default: hospital-frontend)

.PARAMETER ImageName
  Local image repository/name (default: hospital-frontend)

.PARAMETER ImageTag
  Image tag to use (default: local)

.PARAMETER ChartPath
  Path to the Helm chart (default: ./helm/frontend)

.PARAMETER LocalPort
  Local port to forward to the service (default: 8080)

.PARAMETER ServicePort
  Service port inside cluster (default: 80)

.PARAMETER Namespace
  Kubernetes namespace to install into (default: default)

.PARAMETER NoPortForward
  If specified, skip the interactive port-forward step.

Examples:
  .\deploy-local.ps1 -Cluster kind
  .\deploy-local.ps1 -Cluster minikube -ImageTag dev123
#>

param(
  [ValidateSet('kind','minikube','docker')]
  [string]$Cluster = 'kind',
  [string]$ReleaseName = 'hospital-frontend',
  [string]$ImageName = 'hospital-frontend',
  [string]$ImageTag = 'local',
  [string]$ChartPath = './helm/frontend',
  [int]$LocalPort = 8080,
  [int]$ServicePort = 80,
  [string]$Namespace = 'default',
  [switch]$NoPortForward
)

function Exec-Check($cmd, $args) {
  $proc = Start-Process -FilePath $cmd -ArgumentList $args -NoNewWindow -Wait -PassThru -WindowStyle Hidden -ErrorAction SilentlyContinue
  return $proc.ExitCode
}

Write-Host "Deploy script starting: Cluster=$Cluster, Release=$ReleaseName, Image=$ImageName:$ImageTag" -ForegroundColor Cyan

# 1) Build image (for minikube we rebuild after switching daemon)
if ($Cluster -eq 'minikube') {
  Write-Host "Configuring Docker CLI to use minikube's Docker daemon..." -ForegroundColor Yellow
  & minikube -p minikube docker-env --shell powershell | Invoke-Expression
  Write-Host "Building image inside minikube's Docker daemon..." -ForegroundColor Yellow
  docker build -t "$ImageName:$ImageTag" .
}
else {
  Write-Host "Building local Docker image..." -ForegroundColor Yellow
  docker build -t "$ImageName:$ImageTag" .
}

if ($LASTEXITCODE -ne 0) { Write-Error "Docker build failed. Aborting."; exit 1 }

# 2) If kind, load image into kind
if ($Cluster -eq 'kind') {
  Write-Host "Loading image into kind cluster..." -ForegroundColor Yellow
  $kindRes = Exec-Check 'kind' @('load','docker-image',"$ImageName:$ImageTag",'--name','kind')
  if ($kindRes -ne 0) { Write-Warning "kind load may have failed or kind not installed. Ensure kind is available and a cluster named 'kind' exists." }
}

# 3) Helm install/upgrade
Write-Host "Installing Helm chart ($ChartPath) as release '$ReleaseName'..." -ForegroundColor Cyan
helm upgrade --install $ReleaseName $ChartPath --namespace $Namespace --create-namespace `
  --set image.repository=$ImageName --set image.tag=$ImageTag --set image.pullPolicy=IfNotPresent

if ($LASTEXITCODE -ne 0) { Write-Error "helm upgrade/install failed. Aborting."; exit 1 }

# Derive resource names (chart fullname template uses: <release>-hospital-frontend)
$chartName = 'hospital-frontend'
$deploymentName = "$ReleaseName-$chartName"
$serviceName = "$ReleaseName-$chartName"

Write-Host "Waiting for deployment rollout: $deploymentName" -ForegroundColor Cyan
kubectl rollout status deployment/$deploymentName -n $Namespace --timeout=120s

if ($LASTEXITCODE -ne 0) {
  Write-Warning "Deployment did not roll out successfully. Inspect pods with 'kubectl get pods -n $Namespace' and 'kubectl describe pod <pod> -n $Namespace'."
} else {
  Write-Host "Deployment rolled out successfully." -ForegroundColor Green
}

Write-Host "Services:" -ForegroundColor Cyan
kubectl get svc -n $Namespace | Select-String $serviceName -Quiet; if ($?) { kubectl get svc $serviceName -n $Namespace } else { kubectl get svc -n $Namespace }

if ($NoPortForward) {
  Write-Host "No port-forward requested. You can view logs with: kubectl logs -l app.kubernetes.io/instance=$ReleaseName -n $Namespace" -ForegroundColor Yellow
  exit 0
}

Write-Host "Starting port-forward: localhost:$LocalPort -> svc/$serviceName:$ServicePort (press Ctrl+C to stop)" -ForegroundColor Cyan
kubectl port-forward svc/$serviceName $LocalPort`:$ServicePort -n $Namespace

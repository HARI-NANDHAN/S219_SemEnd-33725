# hospital-frontend Helm chart

This chart deploys the hospital frontend application (a Vite/React-based static/frontend app). It assumes you build a container image that serves the site (for example, using nginx) and push it to an image registry.

Quick start

1. Build and push image (example):

   # Build
   docker build -t <registry>/hospital-frontend:1.0.0 .
   # Push
   docker push <registry>/hospital-frontend:1.0.0

2. Install chart (set image repository and tag):

   helm install hospital-frontend ./helm/frontend --set image.repository=<registry>/hospital-frontend --set image.tag=1.0.0

3. If you use an ingress, set the host in `values.yaml` or via `--set`:

   helm upgrade --install hospital-frontend ./helm/frontend --set ingress.hosts[0].host=frontend.example.com

Notes
- The chart exposes the container port specified by `values.service.port` (default 80).
- Customize `resources`, `nodeSelector`, `tolerations`, and `affinity` in `values.yaml` to match your cluster policies.

CI / Automatic Docker push

This repository contains a GitHub Actions workflow that builds and pushes a Docker image on pushes to `main`.

Required repository secrets (set in GitHub > Settings > Secrets & variables > Actions):
- `REGISTRY_HOST` - the registry host (e.g. `ghcr.io` or `docker.io`)
- `REGISTRY_USERNAME` - username for the registry (for GHCR you can use the GitHub Actor or a PAT)
- `REGISTRY_PASSWORD` - password or token
- `IMAGE_NAME` - repository path and image name (e.g. `yourorg/hospital-frontend`)

The workflow builds the production `dist` output using the project `npm run build` script and pushes two tags: `latest` and the Git commit SHA.

Local build & push example (PowerShell):

```powershell
docker build -t <registry>/<your-repo>/hospital-frontend:1.0.0 .
docker push <registry>/<your-repo>/hospital-frontend:1.0.0
```

After pushing an image, install the chart and point `image.repository` to the pushed image (use `--set image.repository=<registry>/<your-repo>/hospital-frontend --set image.tag=1.0.0` or `--set image.tag=latest`).

Deploying locally (no registry push)
-----------------------------------

If you don't want to push images to a remote registry, there are two easy ways to see the chart output locally:

1) Quick demo using the official `nginx` image (fast verification)

    This uses the public nginx image so you can verify the chart and service/ingress behavior without building your app image.

    ```powershell
    # Install chart using nginx image (replaces image.repository and tag)
    helm upgrade --install hospital-frontend ./helm/frontend \
       --set image.repository=nginx --set image.tag=stable-alpine --set image.pullPolicy=IfNotPresent
    ```

    Then either port-forward the service or (if you enabled ingress and have an ingress controller) visit the host you configured.

    ```powershell
    # Port-forward to view in browser
    kubectl port-forward svc/hospital-frontend-<release-name> 80:80
    # open http://localhost
    ```

2) Deploy your locally-built image to a local cluster (kind or minikube) without pushing to a remote registry

    - Build the image locally (from repository root):

       ```powershell
       docker build -t hospital-frontend:local .
       ```

    - If you use kind, load the image into the kind cluster so nodes can use it:

       ```powershell
       # assuming 'kind' is installed and a cluster exists
       kind load docker-image hospital-frontend:local --name kind
       helm upgrade --install hospital-frontend ./helm/frontend --set image.repository=hospital-frontend --set image.tag=local --set image.pullPolicy=IfNotPresent
       ```

    - If you use minikube:

       ```powershell
       # Build image using the minikube Docker daemon
       & minikube -p minikube docker-env --shell powershell | Invoke-Expression
       docker build -t hospital-frontend:local .
       # Install the chart
       helm upgrade --install hospital-frontend ./helm/frontend --set image.repository=hospital-frontend --set image.tag=local --set image.pullPolicy=IfNotPresent
       ```

    After installing, use `kubectl get pods,svc,ingress` to see resources and `kubectl port-forward` (or ingress) to open the app in a browser.

Tips
- The chart defaults `ingress.enabled` to `false` in `values.yaml` for easier local installs; enable it only when you have an ingress controller and DNS configured.
- If you used `kind load docker-image` or minikube's Docker daemon, the cluster will use the local image and you don't need to push to a remote registry.

Automation script
-----------------

There is a convenience PowerShell script to perform the local flow automatically:

   scripts/deploy-local.ps1

It builds the Docker image locally, loads it into a `kind` cluster or builds inside `minikube` when requested, installs/upgrades the Helm chart, waits for rollout, and port-forwards to your machine.

Example (PowerShell):

```powershell
# Quick kind flow (default)
.\scripts\deploy-local.ps1 -Cluster kind

# Use minikube (builds inside minikube's daemon)
.\scripts\deploy-local.ps1 -Cluster minikube

# Skip automatic port-forward if you want to manage that yourself
.\scripts\deploy-local.ps1 -Cluster kind -NoPortForward
```

The script has parameters you can inspect with `Get-Help .\scripts\deploy-local.ps1 -Full`.



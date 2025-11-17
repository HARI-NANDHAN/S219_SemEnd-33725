# ecommerce Helm chart

This chart deploys a simple multi-component ecommerce stack: frontend and backend services.

Defaults
- Frontend image: `elan77docker/s219_ecomfrontend1:v1`
- Backend image: `elan77docker/s219_ecombackend1:v1`
- Frontend NodePort: 30083
- Backend NodePort: 30082

Quick install (after pushing images to a registry):

```powershell
helm upgrade --install ecommerce-chart-deploy ./helm/ecommerce `
  --set frontend.image.repository=elan77docker/s219_ecomfrontend1 --set frontend.image.tag=v1 `
  --set backend.image.repository=elan77docker/s219_ecombackend1 --set backend.image.tag=v1
```

Port-forward example:

```powershell
# frontend
kubectl port-forward svc/ecommerce-frontend 8080:80
# backend
kubectl port-forward svc/ecommerce-backend 8081:8080
```

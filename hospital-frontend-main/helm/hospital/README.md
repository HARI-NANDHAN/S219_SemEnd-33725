# hospital Helm chart

This chart deploys a multi-component hospital management stack: frontend and backend services.

Defaults
- Frontend image: `harinandhan/s219_semendfrontend:v1`
- Backend image: `harinandhan/s219_semendbackend:v1`
- Frontend NodePort: 30083
- Backend NodePort: 30082

Quick install (after pushing images to Docker Hub):

```powershell
helm upgrade --install hospital-chart-deploy ./helm/hospital `
  --set frontend.image.repository=harinandhan/s219_semendfrontend --set frontend.image.tag=v1 `
  --set backend.image.repository=harinandhan/s219_semendbackend --set backend.image.tag=v1
```

Or use the defaults in `values.yaml` (already set to your repos):

```powershell
helm upgrade --install hospital-chart-deploy ./helm/hospital
```

Port-forward example:

```powershell
# frontend
kubectl port-forward svc/hospital-chart-deploy-hospital-frontend 8080:80
# backend
kubectl port-forward svc/hospital-chart-deploy-hospital-backend 8081:8080
```

Access the services:
- Frontend: http://localhost:30083 (NodePort default)
- Backend: http://localhost:30082 (NodePort default)

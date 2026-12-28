# Complete DevOps Project

A Python Flask app taken through the full DevOps lifecycle: GitHub → Docker → GitHub Actions → Kubernetes → Terraform/AWS EKS → ArgoCD.

## Endpoints

| Path       | Returns                                   |
|------------|-------------------------------------------|
| `/`        | Message, app version and pod hostname     |
| `/health`  | `{"status": "healthy"}`, used for probes  |
| `/version` | Current app version (from `APP_VERSION`)  |

## Run locally

```bash
python3 -m venv venv
source venv/bin/activate
pip install -r requirements-dev.txt
python app.py          # http://localhost:5000
python -m pytest -v    # run tests
```

## Project phases

- [x] Phase 1: Application and GitHub
- [ ] Phase 2: Docker and Docker Hub
- [ ] Phase 3: GitHub Actions (CI)
- [ ] Phase 4: Kubernetes
- [ ] Phase 5: Terraform and AWS infrastructure
- [ ] Phase 6: Deploy on AWS EKS
- [ ] Phase 7: ArgoCD and GitOps (CD)
- [ ] Phase 8: Final integration

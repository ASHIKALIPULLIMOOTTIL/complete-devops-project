# Complete DevOps Project

A Python Flask app deployed to AWS EKS with a fully automated CI/CD pipeline:
**GitHub Actions** builds and ships every commit, **ArgoCD** deploys it with GitOps,
and **Terraform** creates all of the AWS infrastructure.

A `git push` to `main` goes live on EKS in about 5 minutes, with no manual steps.

## Architecture

```
 Developer
    │ git push
    ▼
 GitHub repo ──────────────► GitHub Actions (CI)
    ▲                          1. run pytest
    │                          2. build Docker image, tag = commit ID
    │                          3. push image to Docker Hub
    └──── 4. commit new tag to k8s/deployment.yaml
    │
    │ ArgoCD watches k8s/ (polls every ~3 min)
    ▼
 AWS EKS cluster (created by Terraform)
    ArgoCD ─► Deployment (3 Pods) ─► Service type LoadBalancer ─► AWS ELB ─► Internet
```

## Tech stack

| Area | Tool |
|---|---|
| Application | Python 3.12, Flask, gunicorn |
| Tests | pytest |
| Container | Docker, Docker Hub |
| CI | GitHub Actions |
| Orchestration | Kubernetes (minikube locally, AWS EKS 1.37) |
| Infrastructure as code | Terraform (AWS provider 6.x) |
| CD / GitOps | ArgoCD |

## Repository layout

```
app.py                      Flask app: /, /health, /version
tests/test_app.py           pytest tests
Dockerfile                  Image: python:3.12-slim + gunicorn, runs as UID 1000
.github/workflows/ci.yml    CI/CD: test → build → push → update manifest
k8s/deployment.yaml         3 replicas, readiness probe on /health
k8s/service.yaml            LoadBalancer, port 80 → 5000
argocd/application.yaml     ArgoCD Application: syncs k8s/ from main, auto-sync + self-heal
terraform/                  VPC, subnets, IAM roles, EKS cluster, Spot node group
```

## App endpoints

| Path | Response |
|---|---|
| `/` | Message, version and the hostname of the Pod that answered |
| `/health` | `{"status": "healthy"}`, used by the Kubernetes readiness probe |
| `/version` | The commit ID the running image was built from |

## Run locally

```bash
python3 -m venv venv && source venv/bin/activate
pip install -r requirements-dev.txt
pytest -v
python app.py                                   # http://localhost:5000

docker build -t devops-app .
docker run -p 8080:5000 devops-app              # http://localhost:8080
```

## CI/CD pipeline

[.github/workflows/ci.yml](.github/workflows/ci.yml)

- **On a pull request:** run the tests.
- **On a push to `main`:**
  1. run the tests
  2. build the image, tagged with the short commit ID (for example `ashikali123/complete-devops-project:92ee876`) and `latest`
  3. push the image to Docker Hub
  4. write the new tag into `k8s/deployment.yaml` and commit it as `github-actions[bot]`

ArgoCD sees step 4's commit and runs a rolling update. Commits that change only
`k8s/`, `argocd/`, `terraform/` or `*.md` files skip CI. ArgoCD applies those directly.

**Required GitHub Secrets:** `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN`.
Under Settings → Actions → General → Workflow permissions, choose **Read and write**.

## Deploy from scratch

Prerequisites: AWS CLI configured with an IAM user (not root), Terraform, kubectl.

```bash
# 1. Infrastructure (~15 min)
cd terraform
terraform init
terraform apply
aws eks update-kubeconfig --region ap-south-1 --name devops-eks
kubectl get nodes

# 2. ArgoCD
kubectl create namespace argocd
kubectl apply -n argocd --server-side -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# 3. Hand the app over to ArgoCD
kubectl apply -f argocd/application.yaml

# 4. Get the public URL
kubectl get svc devops-app
```

**ArgoCD UI:**

```bash
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d
kubectl -n argocd port-forward svc/argocd-server 8443:443   # https://localhost:8443, user admin
```

## Day-to-day operations (GitOps)

Every change goes through Git. Changes made with `kubectl` are reverted by ArgoCD (`selfHeal: true`).

| Task | How |
|---|---|
| Deploy new code | Edit the code, then `git push`. CI and ArgoCD do the rest. |
| Scale | Change `replicas` in `k8s/deployment.yaml`, then push |
| Roll back | `git revert <bad-commit>`, then push. The pipeline deploys the previous code. |
| Recover | Delete anything in the app; ArgoCD recreates it from Git |

## Cost-saving choices

Running cost was about **$0.16/hour** (about $3.80/day). The infrastructure was destroyed when it wasn't in use.

| Choice | Saving |
|---|---|
| Public subnets, no NAT Gateway | About $33/month |
| Spot nodes (t3a.medium, about $0.01/hr) | About 75% compared with on-demand |
| EKS 1.37 with `upgrade_policy = STANDARD` | Avoids extended support ($0.60/hr instead of $0.10/hr) |
| ArgoCD UI through port-forward, not its own load balancer | About $20/month |
| No control-plane logs and no KMS key | CloudWatch and KMS charges |

For production you would put the nodes in private subnets behind a NAT gateway,
run a mix of on-demand and Spot nodes, store Terraform state in S3, and enable logging.

## Problems hit and how they were fixed

| Problem | Cause | Fix |
|---|---|---|
| Pods stuck in `CreateContainerConfigError` | `runAsNonRoot` can't verify a user given by name (`USER appuser`) | Use a numeric user in the Dockerfile: `USER 1000` |
| 1 in 213 requests failed during a rolling update | Pods stopped before the Service stopped routing traffic to them | A `preStop: sleep 5` hook (later removed to keep the manifests simple) |
| `terraform apply` hung on the node group although AWS showed it `ACTIVE` | The provider's wait never finished | Interrupted Terraform with Ctrl-C, ran `terraform untaint`, and checked that `terraform plan` showed no changes |
| A code change didn't reach the cluster | ArgoCD deploys only what the YAML says, and the image tag in it hadn't changed | CI now commits the new tag to `k8s/deployment.yaml` |
| The Kubernetes 1.34 version on offer was already in paid extended support | EKS charges 6× for extended support | Used 1.37 and set `support_type = STANDARD` |

## Tear down

The order matters. The load balancer is created by Kubernetes, not Terraform, so delete it first.

```bash
kubectl -n argocd delete application devops-app
kubectl delete -f k8s/                 # deletes the AWS load balancer
kubectl delete namespace argocd
cd terraform && terraform destroy      # ~10 min
```

Then check that nothing is left:

```bash
aws resourcegroupstaggingapi get-resources --region ap-south-1 \
  --tag-filters Key=Project,Values=complete-devops-project
```

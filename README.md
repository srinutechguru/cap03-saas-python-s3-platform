What This Project Is & Real-Time Use Cases
What it does: Exposes a cloud-native FastAPI + Boto3 document storage microservice that runs identically against LocalStack (:4566) in local development and private Amazon S3 in production on EKS using IAM Roles for Service Accounts (IRSA)—completely eliminating static AWS access keys.

Real-Time Use Cases:

Multi-tenant SaaS file upload and document management APIs.

Course PDF, slide deck, and video asset storage (such as srinutechguru.com).

Invoice/receipt archival with temporary pre-signed download URLs.

Automated cloud backup and S3 lifecycle microservices.


Local (feature branch -> main) ──▶ GitHub (srinutechguru/cap03-saas-python-s3-platform)
                                            │
                                            ▼ (Webhook / Poll)
                              Jenkins Controller (:8080)
  ┌─────────────────────────────────────────┼─────────────────────────────────────────┐
  │ 1. Checkout & Python Syntax/Unit Tests  │ 2. SonarQube SAST (:9000) + Quality Gate│
  │ 3. Package & Upload to Nexus (:8081)    │ 4. Multi-Stage Docker Build + Trivy     │
  │ 5. Push to Docker Hub (srinutechguru/*) │ 6. Kustomize (dev→qa→perf→uat→pre-prod→ │
  │                                         │    prod) + ArgoCD ApplicationSet        │
  └─────────────────────────────────────────┴─────────────────────────────────────────┘
                                            │
        ┌───────────────────────────────────┴───────────────────────────────────┐
        ▼                                                                       ▼
Method 1: Local Mac mini (OrbStack + KinD CKA)            Method 2: AWS Cloud (Terraform IaC)
  ├── Terraform (kubernetes provider: 6 namespaces)         ├── Terraform (S3 Bucket + IAM IRSA Role)
  ├── FastAPI + Boto3 Pod (:8000)                           ├── ServiceAccount bound via OIDC/IRSA
  └── LocalStack S3 Emulation (:4566)                       └── Real Amazon S3 (Private, Public Blocked)


Complete Folder Structure:

cap03-saas-python-s3-platform/
├── terraform/
│   ├── method1-local-kind/
│   │   ├── versions.tf
│   │   ├── main.tf
│   │   └── outputs.tf
│   └── method2-aws-eks/
│       ├── versions.tf
│       ├── variables.tf
│       ├── s3-irsa.tf
│       └── outputs.tf
├── app/
│   ├── main.py
│   ├── requirements.txt
│   └── Dockerfile
├── k8s/
│   ├── base/
│   │   ├── kustomization.yaml
│   │   ├── serviceaccount.yaml
│   │   └── app.yaml
│   └── overlays/
│       ├── dev/kustomization.yaml
│       ├── qa/kustomization.yaml
│       ├── perf/
│       │   ├── kustomization.yaml
│       │   └── hpa.yaml
│       ├── uat/kustomization.yaml
│       ├── pre-prod/
│       │   ├── kustomization.yaml
│       │   └── pdb.yaml
│       └── prod/
│           ├── kustomization.yaml
│           ├── hpa.yaml
│           ├── pdb.yaml
│           └── ingress-alb.yaml
├── argocd/
│   └── applicationset.yaml
├── scripts/
│   ├── build-and-load.sh
│   ├── promote.sh
│   ├── validate.sh
│   └── autofix.sh
├── docs/
│   ├── local_instructions_execution_validation.txt
│   ├── aws_terraform_execution_validation.txt
│   ├── jenkins_instructions_execution_validation.txt
│   └── jenkins.gitops_instructions_execution_validation.txt
├── sonar-project.properties
├── docker-compose.yml
├── .env.example
├── .gitignore
├── .gitignore.example
├── Jenkinsfile
├── Jenkinsfile.gitops
└── README.md


# cap03-saas-python-s3-platform

Production-grade **SaaS Document & S3 Storage Platform** built with **Python 3.12 FastAPI**, **Boto3**, **LocalStack** (**Method 1: Local KinD `cka`**), and **private Amazon S3 + IAM IRSA** (**Method 2: AWS EKS via Terraform**), with **Kustomize 6-environment overlays (`dev` → `prod`)**, **ArgoCD `ApplicationSet`**, and **Jenkins dual CI/CD pipelines**.

## Quick Start (Method 1: LocalStack via Docker Compose)
```bash
cp .env.example .env
chmod +x scripts/*.sh
./scripts/autofix.sh
./scripts/validate.sh
docker compose up -d --build
curl -sf http://localhost:8000/health

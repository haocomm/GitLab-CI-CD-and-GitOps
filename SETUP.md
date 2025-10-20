# GitLab CI/CD and GitOps Setup Guide

This guide provides step-by-step instructions for setting up the complete GitLab CI/CD pipeline with GitOps using ArgoCD for Kubernetes deployments.

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Architecture Overview](#architecture-overview)
3. [Setup Instructions](#setup-instructions)
4. [Configuration](#configuration)
5. [Deployment Workflow](#deployment-workflow)
6. [Monitoring and Troubleshooting](#monitoring-and-troubleshooting)
7. [Security Considerations](#security-considerations)

## Prerequisites

### Required Tools
- **GitLab Account** with Container Registry enabled
- **Kubernetes Cluster** (v1.20+)
- **kubectl** configured for cluster access
- **GitLab CI/CD Runner** with Docker support
- **Optional**: ArgoCD CLI for local management

### GitLab Variables Required
Create the following CI/CD variables in your GitLab project:

#### Registry and Authentication
```bash
# GitLab Container Registry (auto-configured)
CI_REGISTRY_IMAGE=$CI_REGISTRY/$CI_PROJECT_PATH

# GitOps Repository Access
GITLAB_TOKEN=your-gitlab-personal-access-token
GITOPS_REPO_URL=https://gitlab-ci-token:${GITLAB_TOKEN}@gitlab.com/your-org/gitops-repo.git
GITOPS_PROJECT_ID=your-gitops-repo-project-id
```

#### Security Tool Integration
```bash
# DefectDojo Integration
DEFECTDOJO_URL=https://defectdojo.your-domain.com
DEFECTDOJO_API_KEY=your-defectdojo-api-key
DEFECTDOJO_PRODUCT_ID=1

# Dependency-Track Integration
DEPENDENCY_TRACK_URL=https://dtrack.your-domain.com
DEPENDENCY_TRACK_API_KEY=your-dtrack-api-key
DTRACK_PROJECT_ID=your-project-uuid
```

#### Optional Configuration
```bash
# Custom Registry (if not using GitLab Registry)
CUSTOM_REGISTRY_URL=registry.your-domain.com
CUSTOM_REGISTRY_USERNAME=your-username
CUSTOM_REGISTRY_PASSWORD=your-password
```

## Architecture Overview

```
┌─────────────────┐    ┌──────────────────┐    ┌─────────────────┐
│   GitLab Repo   │    │   GitLab CI/CD   │    │  Container Reg  │
│                 │───▶│                  │───▶│                 │
│  Node.js App    │    │   Pipeline       │    │   Docker Images │
└─────────────────┘    └──────────────────┘    └─────────────────┘
                                 │
                                 ▼
┌─────────────────┐    ┌──────────────────┐    ┌─────────────────┐
│  GitOps Repo    │    │     ArgoCD       │    │  Kubernetes     │
│                 │◀───│                  │───▶│                 │
│ K8s Manifests   │    │  Git Sync Engine │    │  Deployed Apps  │
└─────────────────┘    └──────────────────┘    └─────────────────┘
```

### Key Components

1. **Application Repository**: Contains Node.js application and CI/CD pipeline
2. **GitOps Repository**: Contains Kubernetes manifests for all environments
3. **GitLab CI/CD**: Builds, tests, and updates GitOps repository
4. **ArgoCD**: Synchronizes Git state with Kubernetes cluster
5. **Security Tools**: DefectDojo and Dependency-Track integration

## Setup Instructions

### Step 1: Create GitOps Repository

1. Create a new GitLab repository named `gitops-repo`
2. Clone the GitOps repository:
   ```bash
   git clone https://gitlab.com/your-org/gitops-repo.git
   cd gitops-repo
   ```

3. Copy the GitOps templates:
   ```bash
   # From your application repository
   cp -r gitops-templates/* .
   git add .
   git commit -m "feat: Add initial GitOps manifests"
   git push origin main
   ```

### Step 2: Configure GitLab Container Registry

1. Enable Container Registry in GitLab project settings
2. Create registry access token if needed
3. Test registry access:
   ```bash
   docker login registry.gitlab.com
   docker pull registry.gitlab.com/your-user/your-project
   ```

### Step 3: Set Up GitLab CI/CD

1. **Create `.gitlab-ci.yml`** (already included in project)
2. **Configure GitLab Runner** with Docker privileges:
   ```yaml
   runners:
     tags:
       - docker
     docker:
       privileged: true
   ```

3. **Test CI/CD Pipeline**:
   ```bash
   git checkout -b feature/test-pipeline
   git add .
   git commit -m "feat: Test CI/CD pipeline"
   git push origin feature/test-pipeline
   ```

### Step 4: Install ArgoCD

#### Option A: Using Installation Script
```bash
# Clone the GitOps repository
git clone https://gitlab.com/your-org/gitops-repo.git
cd gitops-repo

# Install ArgoCD
./scripts/install-argocd.sh

# Get initial password
kubectl -n argocd get secret argocd-secret -o jsonpath="{.data.admin.password}" | base64 -d
```

#### Option B: Manual Installation
```bash
# Create namespace
kubectl create namespace argocd

# Install ArgoCD
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/v2.8.4/manifests/install.yaml

# Wait for ArgoCD to be ready
kubectl wait --for=condition=available --timeout=300s deployment/argocd-server -n argocd
```

### Step 5: Configure ArgoCD Applications

1. **Apply ArgoCD Applications**:
   ```bash
   kubectl apply -f argocd/applications/ -n argocd
   ```

2. **Configure GitLab Repository Access**:
   ```bash
   # Add GitLab credentials to ArgoCD
   kubectl create secret generic gitlab-credentials \
     --from-literal=username=your-gitlab-username \
     --from-literal=password=your-gitlab-token \
     -n argocd
   ```

3. **Verify Applications**:
   ```bash
   # Access ArgoCD UI
   kubectl port-forward svc/argocd-server -n argocd 8080:443

   # Login with username: admin, password from Step 4
   open http://localhost:8080
   ```

## Configuration

### Environment-Specific Settings

#### Development Environment
```yaml
# environments/dev/deployment.yaml
replicas: 1
resources:
  requests:
    memory: "64Mi"
    cpu: "50m"
  limits:
    memory: "256Mi"
    cpu: "200m"
env:
  - name: NODE_ENV
    value: "development"
  - name: DEBUG_MODE
    value: "true"
```

#### Production Environment
```yaml
# environments/prod/deployment.yaml
replicas: 3
resources:
  requests:
    memory: "256Mi"
    cpu: "200m"
  limits:
    memory: "1Gi"
    cpu: "1000m"
env:
  - name: NODE_ENV
    value: "production"
  - name: DEBUG_MODE
    value: "false"
```

### GitOps Workflow Configuration

#### Automated Sync Settings
```yaml
# argocd/applications/app-dev.yaml
syncPolicy:
  automated:
    prune: true
    selfHeal: true
  syncOptions:
  - CreateNamespace=true
```

#### Manual Production Deployments
```yaml
# argocd/applications/app-prod.yaml
syncPolicy:
  automated:
    prune: false
    selfHeal: false
```

## Deployment Workflow

### Development Deployment (Automatic)

1. **Code Changes**: Push to `develop` branch
2. **CI/CD Pipeline**:
   - Run tests and security scans
   - Build Docker image
   - Update GitOps repository
3. **ArgoCD Sync**: Automatically deploy to development environment

```bash
git checkout develop
git add .
git commit -m "feat: Add new feature"
git push origin develop
```

### Staging Deployment (Semi-Automatic)

1. **Merge to Main**: Create and merge MR from `develop` to `main`
2. **Pipeline Execution**: Updates staging manifests
3. **ArgoCD Sync**: Automatic deployment to staging

```bash
git checkout main
git merge develop
git push origin main
```

### Production Deployment (Manual)

1. **Promotion Request**: Production MR created automatically
2. **Manual Review**: Review changes and approve
3. **Manual ArgoCD Sync**: Trigger production deployment in ArgoCD UI

```bash
# In ArgoCD UI
# 1. Select gitlab-cicd-gitops-app-prod
# 2. Click "Sync" button
# 3. Review changes and confirm
```

## Monitoring and Troubleshooting

### Checking Application Status

```bash
# Check ArgoCD applications
argocd app list
argocd app get gitlab-cicd-gitops-app-dev

# Check Kubernetes resources
kubectl get pods -n dev
kubectl get services -n dev
kubectl logs -n dev deployment/gitlab-cicd-gitops-app
```

### Common Issues

#### Image Pull Errors
```bash
# Check image registry credentials
kubectl get secrets -n dev
kubectl describe secret gitlab-registry-secret -n dev

# Test image pull
kubectl run test-pod --image=registry.gitlab.com/your-project:tag -n dev
```

#### Sync Failures
```bash
# Check ArgoCD logs
kubectl logs -n argocd deployment/argocd-application-controller

# Force sync application
argocd app sync gitlab-cicd-gitops-app-dev --force
```

#### Health Check Failures
```bash
# Check application health
kubectl get pods -n dev -w
kubectl describe pod <pod-name> -n dev

# Access application locally
kubectl port-forward svc/gitlab-cicd-gitops-app -n dev 3000:80
curl http://localhost:3000/health
```

### Debug Commands

```bash
# GitOps repository status
git status
git log --oneline -10

# ArgoCD detailed status
argocd app history gitlab-cicd-gitops-app-dev
argocd app diff gitlab-cicd-gitops-app-dev

# Rollback to previous version
argocd app rollback gitlab-cicd-gitops-app-dev <revision>
```

## Security Considerations

### Container Security
- **Non-root user execution**: Containers run as non-root user (UID 1001)
- **Read-only filesystem**: Application filesystem is read-only
- **Minimal base images**: Use Alpine Linux for minimal attack surface
- **Security scanning**: Automated vulnerability scanning with Trivy

### Kubernetes Security
- **Network policies**: Environment isolation
- **RBAC**: Least privilege access
- **Secrets management**: Secure credential storage
- **Pod security policies**: Security context constraints

### GitOps Security
- **Repository permissions**: Controlled access to GitOps repository
- **Code signing**: Verified commits (optional)
- **Audit trail**: Complete deployment history in Git
- **Approval workflows**: Manual production deployment approval

## Performance Optimization

### Resource Management
- **Resource limits**: Set appropriate CPU/memory limits
- **Horizontal Pod Autoscaling**: Scale based on demand
- **Node affinity**: Schedule pods on appropriate nodes

### CI/CD Optimization
- **Pipeline caching**: Cache dependencies between runs
- **Parallel execution**: Run tests and scans in parallel
- **Artifact management**: Efficient artifact storage

### Monitoring
- **Prometheus metrics**: Application and infrastructure metrics
- **Log aggregation**: Centralized logging
- **Alerting**: Proactive issue detection

## Support and Maintenance

### Regular Maintenance Tasks
1. **Update base images**: Regular security updates
2. **Review pipeline performance**: Optimize build times
3. **Audit permissions**: Review access controls
4. **Backup configuration**: GitOps repository backup

### Getting Help
- **ArgoCD Documentation**: https://argo-cd.readthedocs.io/
- **GitLab CI/CD Documentation**: https://docs.gitlab.com/ee/ci/
- **Kubernetes Documentation**: https://kubernetes.io/docs/

### Emergency Procedures
1. **Rollback deployments**: Use ArgoCD rollback or Git revert
2. **Scale applications**: Manual scaling for performance issues
3. **Disable sync**: Prevent unwanted changes during emergencies

This setup provides enterprise-grade CI/CD with comprehensive security, monitoring, and GitOps best practices.
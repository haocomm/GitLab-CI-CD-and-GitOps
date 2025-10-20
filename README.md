# GitLab CI/CD and GitOps Demonstration

A comprehensive demonstration of enterprise-grade CI/CD pipeline using GitLab CI/CD with GitOps principles and ArgoCD for Kubernetes deployments.

## 🏗️ Architecture Overview

This project showcases a complete DevOps workflow including:

- **Node.js Application** with comprehensive testing
- **Multi-stage Docker builds** with security best practices
- **GitLab CI/CD Pipeline** with security scanning
- **GitOps workflow** using ArgoCD
- **Multi-environment deployment** (dev/staging/prod)
- **Security tool integration** (DefectDojo, Dependency-Track)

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

## 🚀 Features

### CI/CD Pipeline Features
- **Automated Testing**: pytest with coverage reporting
- **Code Quality**: ESLint, code formatting validation
- **Security Scanning**:
  - SAST with GitLab analyzers
  - Secrets detection with Gitleaks
  - Container vulnerability scanning with Trivy
  - Dependency scanning
- **Container Registry**: GitLab Container Registry integration
- **Multi-environment Support**: Development, Staging, Production

### GitOps Features
- **Declarative Configuration**: Kubernetes manifests in Git
- **Automated Synchronization**: ArgoCD sync engine
- **Environment Promotion**: Progressive deployment through environments
- **Rollback Capability**: Easy rollback to previous versions
- **Audit Trail**: Complete deployment history in Git

### Security Features
- **Container Security**: Non-root execution, read-only filesystem
- **Kubernetes Security**: RBAC, network policies, security contexts
- **Supply Chain Security**: SBOM generation and vulnerability tracking
- **Secret Management**: Secure credential handling

## 📁 Project Structure

```
.
├── src/                          # Node.js application source code
│   └── app.js                   # Main application file
├── tests/                        # Test suites
│   ├── conftest.py              # Pytest configuration
│   ├── test_application.py      # Integration tests
│   └── test_dependencies.py     # Dependency security tests
├── manifests/                    # Kubernetes manifest templates
│   └── templates/               # Template manifests
├── gitops-templates/             # GitOps repository structure
│   ├── environments/            # Environment-specific manifests
│   ├── argocd/                  # ArgoCD configurations
│   ├── scripts/                 # Automation scripts
│   └── README.md                # GitOps documentation
├── .gitlab-ci.yml               # GitLab CI/CD pipeline
├── Dockerfile                   # Multi-stage Docker build
├── package.json                 # Node.js dependencies
├── requirements.txt             # Python test dependencies
├── pytest.ini                  # Pytest configuration
├── SETUP.md                     # Detailed setup guide
└── README.md                    # This file
```

## 🛠️ Quick Start

### Prerequisites

- **GitLab Account** with Container Registry enabled
- **Kubernetes Cluster** (v1.20+)
- **kubectl** configured for cluster access
- **GitLab CI/CD Runner** with Docker support

### 1. Clone and Setup Application Repository

```bash
git clone https://gitlab.com/your-org/gitlab-cicd-gitops-app.git
cd gitlab-cicd-gitops-app

# Install dependencies
npm install
pip install -r requirements.txt
```

### 2. Create GitOps Repository

```bash
# Create new GitLab repository: gitops-repo
git clone https://gitlab.com/your-org/gitops-repo.git
cd gitops-repo

# Copy GitOps templates from application repo
cp -r ../gitlab-cicd-gitops-app/gitops-templates/* .
git add .
git commit -m "feat: Add initial GitOps manifests"
git push origin main
```

### 3. Configure GitLab CI/CD Variables

Set these variables in your GitLab project:

```bash
# GitOps Integration
GITLAB_TOKEN=your-gitlab-personal-access-token
GITOPS_REPO_URL=https://gitlab-ci-token:${GITLAB_TOKEN}@gitlab.com/your-org/gitops-repo.git
GITOPS_PROJECT_ID=your-gitops-repo-project-id

# Security Tools (Optional)
DEFECTDOJO_URL=https://defectdojo.your-domain.com
DEFECTDOJO_API_KEY=your-defectdojo-api-key
DEPENDENCY_TRACK_URL=https://dtrack.your-domain.com
DEPENDENCY_TRACK_API_KEY=your-dtrack-api-key
```

### 4. Install ArgoCD

```bash
# Install ArgoCD using the provided script
cd gitops-repo
./scripts/install-argocd.sh

# Get initial password
kubectl -n argocd get secret argocd-secret -o jsonpath="{.data.admin.password}" | base64 -d
```

### 5. Access ArgoCD

```bash
# Port-forward to access ArgoCD UI
kubectl port-forward svc/argocd-server -n argocd 8080:443

# Open in browser
open http://localhost:8080
# Login with username: admin, password from previous step
```

## 🔄 Deployment Workflow

### Development Deployment (Automatic)
```bash
# Push to develop branch
git checkout develop
git add .
git commit -m "feat: Add new feature"
git push origin develop

# Pipeline automatically:
# 1. Runs tests and security scans
# 2. Builds and pushes Docker image
# 3. Updates GitOps repository
# 4. ArgoCD deploys to development environment
```

### Production Deployment (Manual)
```bash
# Merge to main branch
git checkout main
git merge develop
git push origin main

# Pipeline creates MR in GitOps repository
# After merge, manually trigger production deployment in ArgoCD UI
```

## 🧪 Testing

### Run Tests Locally

```bash
# Run all tests
pytest tests/ --cov=src --cov-report=html

# Run specific test categories
pytest tests/test_application.py -m unit
pytest tests/test_application.py -m integration
pytest tests/test_dependencies.py -m security

# Run Node.js tests
npm test
```

### Run Security Scans

```bash
# Container security scan
docker run --rm -v $(pwd):/app aquasec/trivy:latest image your-image:tag

# Secrets scan
gitleaks detect --source . --verbose

# Dependency audit
npm audit --audit-level high
```

## 📊 Monitoring

### Application Monitoring

```bash
# Check application status
kubectl get pods -n dev
kubectl logs -n dev deployment/gitlab-cicd-gitops-app

# Access application
kubectl port-forward svc/gitlab-cicd-gitops-app -n dev 3000:80
curl http://localhost:3000/health
```

### ArgoCD Monitoring

```bash
# Check ArgoCD applications
argocd app list
argocd app get gitlab-cicd-gitops-app-dev

# Check sync status
argocd app sync gitlab-cicd-gitops-app-dev
```

## 🔧 Configuration

### Environment Variables

| Variable | Description | Default |
|----------|-------------|---------|
| `NODE_ENV` | Application environment | `development` |
| `PORT` | Application port | `3000` |
| `DEBUG_MODE` | Enable debug mode | `false` |
| `LOG_LEVEL` | Logging level | `info` |
| `APP_VERSION` | Application version | `1.0.0` |

### ArgoCD Configuration

- **Development**: Auto-sync enabled
- **Staging**: Auto-sync enabled
- **Production**: Manual sync required

### Resource Limits

| Environment | CPU | Memory | Replicas |
|-------------|-----|--------|----------|
| Development | 200m | 256Mi | 1 |
| Staging | 500m | 512Mi | 2 |
| Production | 1000m | 1Gi | 3 |

## 🛡️ Security

### Container Security
- **Non-root user**: Runs as UID 1001
- **Read-only filesystem**: Application files are read-only
- **Minimal base image**: Uses Alpine Linux
- **Security scanning**: Automated vulnerability scanning

### Kubernetes Security
- **RBAC**: Role-based access control
- **Network policies**: Environment isolation
- **Security contexts**: Pod and container security settings
- **Secrets management**: Secure credential storage

### Supply Chain Security
- **SBOM generation**: Software Bill of Materials
- **Dependency tracking**: Component vulnerability monitoring
- **Image signing**: Signed container images (optional)

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Create a Pull Request

### Development Workflow

```bash
# Create feature branch
git checkout -b feature/new-feature

# Make changes and test
npm test
pytest tests/

# Commit changes
git add .
git commit -m "feat: Add new feature"

# Push and create MR
git push origin feature/new-feature
```

## 📚 Documentation

- **[Setup Guide](SETUP.md)**: Detailed setup and configuration instructions
- **[GitOps Documentation](gitops-templates/README.md)**: GitOps repository documentation
- **[Pipeline Reference](.gitlab-ci.yml)**: Complete CI/CD pipeline configuration

## 🆘 Troubleshooting

### Common Issues

**Pipeline Failures**
- Check GitLab CI/CD variables configuration
- Verify runner permissions and Docker access
- Review pipeline logs for specific errors

**Deployment Failures**
- Check ArgoCD application status
- Verify image registry access
- Review Kubernetes resource limits

**Image Pull Errors**
- Verify registry credentials
- Check image existence in registry
- Review image pull secret configuration

### Support Commands

```bash
# Debug ArgoCD
kubectl logs -n argocd deployment/argocd-application-controller
kubectl logs -n argocd deployment/argocd-server

# Debug Application
kubectl get events -n dev --sort-by='.lastTimestamp'
kubectl describe pod <pod-name> -n dev

# GitOps Debug
git log --oneline -10
git diff main..HEAD
```

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## 🙏 Acknowledgments

- **GitLab** for providing excellent CI/CD platform
- **Argo Project** for the amazing GitOps tooling
- **CNCF** for supporting cloud-native technologies

---

**Built with ❤️ for the DevOps community**
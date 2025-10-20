# GitOps Repository

This repository contains Kubernetes manifests and configurations for the GitLab CI/CD and GitOps demonstration application.

## Repository Structure

```
gitops-repo/
├── environments/
│   ├── dev/           # Development environment manifests
│   ├── staging/       # Staging environment manifests
│   └── prod/          # Production environment manifests
├── argocd/
│   └── applications/  # ArgoCD application definitions
├── scripts/
│   └── update-image-tags.sh  # Automation scripts
└── README.md
```

## Environments

### Development Environment
- **Namespace**: `dev`
- **Replicas**: 1
- **Auto-sync**: Enabled
- **Debug Mode**: Enabled
- **Log Level**: Debug

### Staging Environment
- **Namespace**: `staging`
- **Replicas**: 2
- **Auto-sync**: Enabled
- **Debug Mode**: Disabled
- **Log Level**: Info

### Production Environment
- **Namespace**: `prod`
- **Replicas**: 3
- **Auto-sync**: Disabled (manual sync)
- **Debug Mode**: Disabled
- **Log Level**: Warning

## ArgoCD Applications

The repository defines three ArgoCD applications:

1. **gitlab-cicd-gitops-app-dev**: Manages development environment
2. **gitlab-cicd-gitops-app-staging**: Manages staging environment
3. **gitlab-cicd-gitops-app-prod**: Manages production environment

## Deployment Workflow

### Development Deployment (Automatic)
1. Code merged to `develop` branch
2. GitLab CI/CD pipeline builds and tests application
3. Image tag updated in `environments/dev/`
4. ArgoCD automatically syncs changes to dev namespace

### Staging Deployment (Automatic)
1. Code merged to `main` branch
2. GitLab CI/CD pipeline updates staging manifests
3. Merge Request created for GitOps repository
4. After merge, ArgoCD syncs to staging namespace

### Production Deployment (Manual)
1. Changes approved and merged to main
2. Production manifests updated
3. Manual sync required in ArgoCD UI
4. Production deployment with zero-downtime

## Configuration

### Image Updates
Image tags are automatically updated by the GitLab CI/CD pipeline using the `update-image-tags.sh` script.

### Environment Variables
Each environment has specific configurations:
- Development: Debug enabled, higher resource limits
- Staging: Production-like configuration with monitoring
- Production: Optimized for performance and security

### Health Checks
All deployments include comprehensive health checks:
- **Liveness Probe**: Application health monitoring
- **Readiness Probe**: Traffic routing readiness
- **Startup Probe**: Application startup verification

## Security

### Container Security
- Non-root user execution
- Read-only filesystem
- Minimal container images
- Security context constraints

### Network Security
- Network policies for environment isolation
- TLS encryption for external traffic
- Rate limiting and CORS protection

## Monitoring

### Metrics
- Prometheus metrics endpoint: `/metrics`
- Application performance monitoring
- Resource usage tracking

### Logging
- Structured JSON logging
- Environment-specific log levels
- Centralized log aggregation

## Rollback Procedures

### Automatic Rollback
ArgoCD provides automatic rollback on deployment failures:
- Health check failures trigger automatic rollback
- Previous stable version is redeployed
- Rollback events are logged and monitored

### Manual Rollback
1. Identify the previous stable commit
2. Update image tag to previous version
3. Commit and push changes
4. ArgoCD syncs rollback to target environment

## Contributing

### Changes to Manifests
1. Create feature branch from `main`
2. Update relevant environment manifests
3. Test changes in development environment
4. Create Merge Request for review
5. Merge after approval

### Adding New Environments
1. Create new environment directory under `environments/`
2. Copy and modify existing manifests
3. Create corresponding ArgoCD application
4. Update deployment scripts

## Troubleshooting

### Common Issues

**Sync Failures**
- Check image registry permissions
- Verify namespace exists
- Review ArgoCD application logs

**Health Check Failures**
- Verify application is running
- Check health endpoint configuration
- Review resource allocation

**Image Pull Errors**
- Confirm image exists in registry
- Check image pull secrets
- Verify registry credentials

### Debug Commands

```bash
# Check ArgoCD application status
argocd app get gitlab-cicd-gitops-app-dev

# View sync history
argocd app history gitlab-cicd-gitops-app-dev

# Manually sync application
argocd app sync gitlab-cicd-gitops-app-dev

# Check application logs
kubectl logs -n dev deployment/gitlab-cicd-gitops-app
```

## Support

For questions or issues:
- Review ArgoCD documentation
- Check GitLab CI/CD pipeline logs
- Consult Kubernetes events
- Contact DevOps team
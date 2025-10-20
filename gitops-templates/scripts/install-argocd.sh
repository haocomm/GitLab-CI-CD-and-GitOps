#!/bin/bash
# ArgoCD Installation Script
# This script installs and configures ArgoCD in a Kubernetes cluster

set -euo pipefail

# Configuration
ARGOCD_NAMESPACE="argocd"
ARGOCD_VERSION="v2.8.4"
ARGOCD_HELM_CHART_VERSION="5.51.6"
INSTALL_METHOD="manifests"  # Options: manifests, helm, kustomize
DRY_RUN="${DRY_RUN:-false}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."

    # Check kubectl
    if ! command -v kubectl >/dev/null 2>&1; then
        log_error "kubectl is not installed"
        exit 1
    fi

    # Check cluster connectivity
    if ! kubectl cluster-info >/dev/null 2>&1; then
        log_error "Cannot connect to Kubernetes cluster"
        exit 1
    fi

    # Check permissions
    if ! kubectl auth can-i create namespaces >/dev/null 2>&1; then
        log_error "Insufficient permissions to create namespaces"
        exit 1
    fi

    log_success "Prerequisites check passed"
}

# Function to install ArgoCD using manifests
install_argocd_manifests() {
    log_info "Installing ArgoCD using manifests..."

    if [[ "$DRY_RUN" == "true" ]]; then
        log_warning "DRY RUN: Would apply ArgoCD manifests"
        return 0
    fi

    # Create namespace
    kubectl create namespace $ARGOCD_NAMESPACE --dry-run=client -o yaml | kubectl apply -f -

    # Apply ArgoCD installation manifests
    if [[ -f "argocd/install.yaml" ]]; then
        kubectl apply -f argocd/install.yaml -n $ARGOCD_NAMESPACE
        log_success "ArgoCD manifests applied successfully"
    else
        log_warning "Local install.yaml not found, using official manifests"
        kubectl apply -n $ARGOCD_NAMESPACE -f https://raw.githubusercontent.com/argoproj/argo-cd/$ARGOCD_VERSION/manifests/install.yaml
        log_success "ArgoCD official manifests applied successfully"
    fi
}

# Function to install ArgoCD using Helm
install_argocd_helm() {
    log_info "Installing ArgoCD using Helm..."

    if ! command -v helm >/dev/null 2>&1; then
        log_error "Helm is not installed"
        exit 1
    fi

    if [[ "$DRY_RUN" == "true" ]]; then
        log_warning "DRY RUN: Would install ArgoCD using Helm"
        return 0
    fi

    # Add ArgoCD Helm repository
    helm repo add argo https://argoproj.github.io/argo-helm
    helm repo update

    # Install ArgoCD
    helm upgrade --install argocd argo/argo-cd \
        --namespace $ARGOCD_NAMESPACE \
        --create-namespace \
        --version $ARGOCD_HELM_CHART_VERSION \
        --set server.service.type=LoadBalancer \
        --set server.insecure=true \
        --set configs.cmp.create=true \
        --set controller.replicas=1 \
        --set server.replicas=1 \
        --set repoServer.replicas=1

    log_success "ArgoCD installed using Helm successfully"
}

# Function to install ArgoCD CLI
install_argocd_cli() {
    log_info "Installing ArgoCD CLI..."

    if command -v argocd >/dev/null 2>&1; then
        log_warning "ArgoCD CLI already installed"
        return 0
    fi

    # Install ArgoCD CLI based on OS
    case "$(uname -s)" in
        Linux*)
            if [[ "$(uname -m)" == "x86_64" ]]; then
                curl -sSL -o argocd-linux-amd64 https://github.com/argoproj/argo-cd/releases/download/$ARGOCD_VERSION/argocd-linux-amd64
                sudo install -m 555 argocd-linux-amd64 /usr/local/bin/argocd
                rm argocd-linux-amd64
            else
                log_error "Unsupported architecture: $(uname -m)"
                exit 1
            fi
            ;;
        Darwin*)
            if [[ "$(uname -m)" == "arm64" ]]; then
                curl -sSL -o argocd-darwin-arm64 https://github.com/argoproj/argo-cd/releases/download/$ARGOCD_VERSION/argocd-darwin-arm64
                sudo install -m 555 argocd-darwin-arm64 /usr/local/bin/argocd
                rm argocd-darwin-arm64
            else
                curl -sSL -o argocd-darwin-amd64 https://github.com/argoproj/argo-cd/releases/download/$ARGOCD_VERSION/argocd-darwin-amd64
                sudo install -m 555 argocd-darwin-amd64 /usr/local/bin/argocd
                rm argocd-darwin-amd64
            fi
            ;;
        *)
            log_error "Unsupported OS: $(uname -s)"
            exit 1
            ;;
    esac

    log_success "ArgoCD CLI installed successfully"
}

# Function to wait for ArgoCD to be ready
wait_for_argocd() {
    log_info "Waiting for ArgoCD to be ready..."

    if [[ "$DRY_RUN" == "true" ]]; then
        log_warning "DRY RUN: Would wait for ArgoCD to be ready"
        return 0
    fi

    # Wait for pods to be ready
    kubectl wait --for=condition=available --timeout=300s deployment/argocd-server -n $ARGOCD_NAMESPACE
    kubectl wait --for=condition=available --timeout=300s deployment/argocd-repo-server -n $ARGOCD_NAMESPACE
    kubectl wait --for=condition=available --timeout=300s deployment/argocd-application-controller -n $ARGOCD_NAMESPACE

    log_success "ArgoCD is ready"
}

# Function to get ArgoCD initial password
get_argocd_password() {
    log_info "Getting ArgoCD initial password..."

    if [[ "$DRY_RUN" == "true" ]]; then
        log_warning "DRY RUN: Would retrieve ArgoCD password"
        return 0
    fi

    # Get initial password
    INITIAL_PASSWORD=$(kubectl -n $ARGOCD_NAMESPACE get secret argocd-secret -o jsonpath="{.data.admin.password}" | base64 -d)

    echo "ArgoCD Initial Password: $INITIAL_PASSWORD"
    echo "Username: admin"
    echo "URL: $(get_argocd_url)"
}

# Function to get ArgoCD URL
get_argocd_url() {
    # Try to get LoadBalancer IP
    if command -v kubectl >/dev/null 2>&1; then
        LB_IP=$(kubectl -n $ARGOCD_NAMESPACE get service argocd-server -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || echo "")
        LB_HOSTNAME=$(kubectl -n $ARGOCD_NAMESPACE get service argocd-server -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || echo "")

        if [[ -n "$LB_IP" ]]; then
            echo "http://$LB_IP"
        elif [[ -n "$LB_HOSTNAME" ]]; then
            echo "http://$LB_HOSTNAME"
        else
            # Use port forwarding
            echo "Use: kubectl port-forward svc/argocd-server -n $ARGOCD_NAMESPACE 8080:443"
        fi
    else
        echo "kubectl not available"
    fi
}

# Function to configure ArgoCD
configure_argocd() {
    log_info "Configuring ArgoCD..."

    if [[ "$DRY_RUN" == "true" ]]; then
        log_warning "DRY RUN: Would configure ArgoCD"
        return 0
    fi

    # Apply ArgoCD applications
    if [[ -d "argocd/applications" ]]; then
        kubectl apply -f argocd/applications/ -n $ARGOCD_NAMESPACE
        log_success "ArgoCD applications applied successfully"
    fi

    # Set up additional configurations
    kubectl patch configmap argocd-cm -n $ARGOCD_NAMESPACE --type merge -p '{"data":{"timeout.reconciliation":"30s"}}'
    kubectl patch configmap argocd-cm -n $ARGOCD_NAMESPACE --type merge -p '{"data":{"statusbadge.enabled":"true"}}'

    log_success "ArgoCD configuration completed"
}

# Function to verify installation
verify_installation() {
    log_info "Verifying ArgoCD installation..."

    # Check pods
    kubectl get pods -n $ARGOCD_NAMESPACE

    # Check services
    kubectl get services -n $ARGOCD_NAMESPACE

    # Check applications
    if command -v argocd >/dev/null 2>&1; then
        argocd app list
    fi

    log_success "ArgoCD installation verified"
}

# Function to uninstall ArgoCD
uninstall_argocd() {
    log_warning "Uninstalling ArgoCD..."

    if [[ "$DRY_RUN" == "true" ]]; then
        log_warning "DRY RUN: Would uninstall ArgoCD"
        return 0
    fi

    # Delete applications first
    kubectl delete applications -n $ARGOCD_NAMESPACE --all --ignore-not-found

    # Delete ArgoCD installation
    kubectl delete -n $ARGOCD_NAMESPACE -f https://raw.githubusercontent.com/argoproj/argo-cd/$ARGOCD_VERSION/manifests/install.yaml --ignore-not-found

    # Delete namespace
    kubectl delete namespace $ARGOCD_NAMESPACE --ignore-not-found

    log_success "ArgoCD uninstalled successfully"
}

# Main execution function
main() {
    log_info "Starting ArgoCD installation process"
    log_info "Namespace: $ARGOCD_NAMESPACE"
    log_info "Version: $ARGOCD_VERSION"
    log_info "Method: $INSTALL_METHOD"

    # Check prerequisites
    check_prerequisites

    # Install ArgoCD based on method
    case "$INSTALL_METHOD" in
        manifests)
            install_argocd_manifests
            ;;
        helm)
            install_argocd_helm
            ;;
        *)
            log_error "Unsupported installation method: $INSTALL_METHOD"
            exit 1
            ;;
    esac

    # Install ArgoCD CLI
    install_argocd_cli

    # Wait for ArgoCD to be ready
    wait_for_argocd

    # Configure ArgoCD
    configure_argocd

    # Get initial password
    get_argocd_password

    # Verify installation
    verify_installation

    log_success "ArgoCD installation completed successfully"
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --namespace)
            ARGOCD_NAMESPACE="$2"
            shift 2
            ;;
        --version)
            ARGOCD_VERSION="$2"
            shift 2
            ;;
        --method)
            INSTALL_METHOD="$2"
            shift 2
            ;;
        --dry-run)
            DRY_RUN="true"
            shift
            ;;
        --uninstall)
            uninstall_argocd
            exit 0
            ;;
        --help)
            echo "Usage: $0 [options]"
            echo "Options:"
            echo "  --namespace <name>   Kubernetes namespace (default: argocd)"
            echo "  --version <version>  ArgoCD version (default: v2.8.4)"
            echo "  --method <method>    Installation method: manifests, helm (default: manifests)"
            echo "  --dry-run           Show what would be done without making changes"
            echo "  --uninstall         Uninstall ArgoCD"
            echo "  --help              Show this help message"
            exit 0
            ;;
        *)
            log_error "Unknown option: $1"
            exit 1
            ;;
    esac
done

# Run main function
main
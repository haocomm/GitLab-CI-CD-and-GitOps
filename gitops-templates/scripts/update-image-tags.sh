#!/bin/bash
# GitOps Image Tag Update Script
# This script updates image tags in Kubernetes manifests across environments

set -euo pipefail

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_NAME="${APP_NAME:-gitlab-cicd-gitops-app}"
IMAGE_TAG="${IMAGE_TAG:-$(git rev-parse --short HEAD)}"
IMAGE_REGISTRY="${IMAGE_REGISTRY:-registry.gitlab.com/gitlab-cicd-gitops-app}"
BRANCH_NAME="${BRANCH_NAME:-$(git rev-parse --abbrev-ref HEAD)}"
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

# Function to update image tag in a file
update_image_tag() {
    local file="$1"
    local env="$2"
    local image_tag="$3"

    log_info "Updating image tag in $file to $image_tag"

    if [[ "$DRY_RUN" == "true" ]]; then
        log_warning "DRY RUN: Would update $file"
        return 0
    fi

    # Update image tag in deployment.yaml files
    if [[ "$file" == *"deployment.yaml"* ]]; then
        sed -i.bak "s|image: ${IMAGE_REGISTRY}/${APP_NAME}:.*|image: ${IMAGE_REGISTRY}/${APP_NAME}:${image_tag}|g" "$file"
        sed -i.bak "s|version: .*|version: \"${image_tag}\"|g" "$file"
        sed -i.bak "s|appVersion: .*|appVersion: \"${image_tag}\"|g" "$file"

        # Update environment variables
        sed -i.bak "s|APP_VERSION: .*|APP_VERSION: \"${image_tag}\"|g" "$file"
        sed -i.bak "s|CI_COMMIT_SHA: .*|CI_COMMIT_SHA: \"${image_tag}\"|g" "$file"

        rm -f "${file}.bak"
        log_success "Updated $file with image tag $image_tag"
    fi
}

# Function to update environment-specific configurations
update_env_config() {
    local env="$1"
    local deployment_file="environments/${env}/deployment.yaml"
    local config_file="environments/${env}/configmap.yaml"

    if [[ ! -f "$deployment_file" ]]; then
        log_error "Deployment file not found: $deployment_file"
        return 1
    fi

    # Update image tag
    update_image_tag "$deployment_file" "$env" "$IMAGE_TAG"

    # Update environment-specific configurations
    if [[ "$env" == "dev" ]]; then
        if [[ -f "$config_file" ]]; then
            sed -i.bak 's|"debug": false|"debug": true|g' "$config_file"
            sed -i.bak 's|"level": "info"|"level": "debug"|g' "$config_file"
            sed -i.bak 's|"max": [0-9]*|"max": 1000|g' "$config_file"
            rm -f "${config_file}.bak"
            log_success "Updated dev environment configuration"
        fi
    elif [[ "$env" == "prod" ]]; then
        if [[ -f "$config_file" ]]; then
            sed -i.bak 's|"debug": true|"debug": false|g' "$config_file"
            sed -i.bak 's|"level": "info"|"level": "warn"|g' "$config_file"
            sed -i.bak 's|"max": [0-9]*|"max": 100|g' "$config_file"
            rm -f "${config_file}.bak"
            log_success "Updated production environment configuration"
        fi
    fi
}

# Function to validate changes
validate_changes() {
    log_info "Validating changes..."

    # Check for valid YAML syntax
    for file in environments/*/deployment.yaml; do
        if [[ -f "$file" ]]; then
            if command -v yq >/dev/null 2>&1; then
                yq eval '.' "$file" > /dev/null
                log_success "Valid YAML syntax in $file"
            else
                log_warning "yq not found, skipping YAML validation"
            fi
        fi
    done
}

# Function to commit and push changes
commit_changes() {
    if [[ "$DRY_RUN" == "true" ]]; then
        log_warning "DRY RUN: Would commit and push changes"
        return 0
    fi

    log_info "Committing and pushing changes..."

    # Configure git
    git config user.name "GitLab CI"
    git config user.email "ci@gitlab.com"

    # Add changes
    git add environments/

    # Check if there are changes to commit
    if git diff --cached --quiet; then
        log_warning "No changes to commit"
        return 0
    fi

    # Commit changes
    git commit -m "ci: Update ${APP_NAME} image tag to ${IMAGE_TAG}

- What: Updated image tag for ${APP_NAME}
- Why: New deployment from commit ${IMAGE_TAG}
- Impact: Environment configurations updated

Branch: ${BRANCH_NAME}
Pipeline: ${CI_PIPELINE_URL:-local}"

    # Push changes
    git push origin "HEAD:${BRANCH_NAME}"

    log_success "Changes committed and pushed successfully"
}

# Main execution function
main() {
    log_info "Starting GitOps image tag update process"
    log_info "App: ${APP_NAME}"
    log_info "Image Tag: ${IMAGE_TAG}"
    log_info "Branch: ${BRANCH_NAME}"
    log_info "Registry: ${IMAGE_REGISTRY}"

    # Determine which environments to update based on branch
    case "$BRANCH_NAME" in
        "develop")
            log_info "Updating development environment"
            update_env_config "dev"
            ;;
        "main")
            log_info "Updating staging and production environments"
            update_env_config "staging"
            update_env_config "prod"
            ;;
        "feature/"*)
            log_warning "Feature branch detected, only updating dev environment"
            update_env_config "dev"
            ;;
        *)
            log_error "Unsupported branch: $BRANCH_NAME"
            exit 1
            ;;
    esac

    # Validate changes
    validate_changes

    # Commit and push changes
    commit_changes

    log_success "GitOps image tag update completed successfully"
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --app-name)
            APP_NAME="$2"
            shift 2
            ;;
        --image-tag)
            IMAGE_TAG="$2"
            shift 2
            ;;
        --branch)
            BRANCH_NAME="$2"
            shift 2
            ;;
        --dry-run)
            DRY_RUN="true"
            shift
            ;;
        --help)
            echo "Usage: $0 [options]"
            echo "Options:"
            echo "  --app-name <name>    Application name (default: gitlab-cicd-gitops-app)"
            echo "  --image-tag <tag>    Image tag to deploy (default: git commit SHA)"
            echo "  --branch <branch>    Git branch name (default: current branch)"
            echo "  --dry-run            Show what would be done without making changes"
            echo "  --help               Show this help message"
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
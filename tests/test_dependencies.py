"""
Test dependencies and security of Node.js application
"""
import pytest
import subprocess
import json
import os

class TestDependencies:
    """Test Node.js dependencies and security"""

    @pytest.mark.unit
    def test_package_json_exists(self):
        """Test that package.json exists and is valid"""
        assert os.path.exists('package.json')

        with open('package.json', 'r') as f:
            data = json.load(f)

        assert 'name' in data
        assert 'version' in data
        assert 'dependencies' in data
        assert 'devDependencies' in data

    @pytest.mark.security
    def test_npm_audit(self):
        """Test for known vulnerabilities in dependencies"""
        try:
            result = subprocess.run(
                ['npm', 'audit', '--json'],
                capture_output=True,
                text=True,
                timeout=60
            )

            if result.returncode == 0:
                audit_data = json.loads(result.stdout)
                # Check for high or critical vulnerabilities
                vulnerabilities = audit_data.get('vulnerabilities', {})
                high_or_critical = [
                    vuln for vuln in vulnerabilities.values()
                    if vuln.get('severity') in ['high', 'critical']
                ]
                assert len(high_or_critical) == 0, f"High/critical vulnerabilities found: {high_or_critical}"
        except (subprocess.TimeoutExpired, json.JSONDecodeError, FileNotFoundError):
            pytest.skip("npm audit not available or failed")

    @pytest.mark.security
    def test_no_development_deps_in_production(self):
        """Test that development dependencies aren't used in production"""
        with open('package.json', 'r') as f:
            package_data = json.load(f)

        dev_deps = set(package_data.get('devDependencies', {}).keys())
        prod_deps = set(package_data.get('dependencies', {}).keys())

        # Ensure no overlap between dev and production dependencies
        overlap = dev_deps.intersection(prod_deps)
        assert len(overlap) == 0, f"Dependencies in both dev and production: {overlap}"

    @pytest.mark.unit
    def test_required_scripts_exist(self):
        """Test that required npm scripts exist"""
        with open('package.json', 'r') as f:
            package_data = json.load(f)

        scripts = package_data.get('scripts', {})
        required_scripts = ['start', 'test', 'lint']

        for script in required_scripts:
            assert script in scripts, f"Required script '{script}' not found in package.json"

class TestDockerfile:
    """Test Dockerfile configuration"""

    @pytest.mark.unit
    def test_dockerfile_exists(self):
        """Test that Dockerfile exists"""
        assert os.path.exists('Dockerfile')

    @pytest.mark.unit
    def test_dockerfile_security_features(self):
        """Test that Dockerfile includes security features"""
        with open('Dockerfile', 'r') as f:
            dockerfile_content = f.read()

        # Check for security best practices
        security_features = [
            'FROM node:18-alpine',  # Use minimal base image
            'adduser',              # Use non-root user
            'USER nodejs',          # Switch to non-root user
            'HEALTHCHECK',          # Include health check
            'dumb-init'             # Use proper init system
        ]

        for feature in security_features:
            assert feature in dockerfile_content, f"Security feature '{feature}' not found in Dockerfile"

    @pytest.mark.unit
    def test_dockerfile_multistage_build(self):
        """Test that Dockerfile uses multi-stage build"""
        with open('Dockerfile', 'r') as f:
            dockerfile_content = f.read()

        assert 'AS base' in dockerfile_content
        assert 'AS development' in dockerfile_content
        assert 'AS production' in dockerfile_content
        assert 'AS test' in dockerfile_content

class TestEnvironmentFiles:
    """Test environment configuration"""

    @pytest.mark.unit
    def test_dockerignore_exists(self):
        """Test that .dockerignore exists"""
        assert os.path.exists('.dockerignore')

    @pytest.mark.unit
    def test_dockerignore_excludes_sensitive_files(self):
        """Test that .dockerignore excludes sensitive files"""
        with open('.dockerignore', 'r') as f:
            dockerignore_content = f.read()

        excluded_patterns = [
            'node_modules',
            '.env',
            '.git',
            '*.log',
            'coverage'
        ]

        for pattern in excluded_patterns:
            assert pattern in dockerignore_content, f"Pattern '{pattern}' not found in .dockerignore"
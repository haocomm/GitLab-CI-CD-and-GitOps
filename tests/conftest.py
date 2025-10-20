"""
Pytest configuration and fixtures
"""
import os
import sys
import pytest
import requests
from dotenv import load_dotenv

# Load environment variables
load_dotenv()

# Add src directory to Python path for testing
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', 'src'))

@pytest.fixture(scope="session")
def app_url():
    """Base URL for the application under test"""
    return os.getenv('APP_URL', 'http://localhost:3000')

@pytest.fixture(scope="session")
def api_base_url(app_url):
    """Base URL for API endpoints"""
    return f"{app_url}/api"

@pytest.fixture
def test_data():
    """Sample test data for API testing"""
    return {
        "user": {
            "name": "Test User",
            "email": "test@example.com",
            "role": "developer"
        },
        "application": {
            "name": "Test Application",
            "version": "1.0.0",
            "environment": "test"
        },
        "metrics": {
            "cpu": 50.5,
            "memory": 75.2,
            "disk": 33.8
        }
    }

@pytest.fixture(scope="session", autouse=True)
def check_app_health(app_url):
    """Check if the application is running before tests"""
    try:
        response = requests.get(f"{app_url}/health", timeout=5)
        if response.status_code != 200:
            pytest.skip(f"Application not healthy: {response.status_code}")
    except requests.exceptions.RequestException:
        pytest.skip("Application not running - cannot connect")

@pytest.fixture
def app_headers():
    """Default headers for API requests"""
    return {
        'Content-Type': 'application/json',
        'User-Agent': 'pytest-gitlab-cicd-test/1.0.0'
    }
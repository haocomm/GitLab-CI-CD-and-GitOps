"""
Integration tests for the Node.js application
"""
import pytest
import requests
import json
from datetime import datetime

class TestApplicationHealth:
    """Test application health and basic functionality"""

    @pytest.mark.unit
    def test_root_endpoint(self, app_url):
        """Test the root endpoint returns proper response"""
        response = requests.get(app_url)
        assert response.status_code == 200

        data = response.json()
        assert 'message' in data
        assert 'version' in data
        assert 'environment' in data
        assert 'timestamp' in data
        assert 'GitLab CI/CD and GitOps Application' in data['message']

    @pytest.mark.unit
    def test_health_endpoint(self, app_url):
        """Test the health check endpoint"""
        response = requests.get(f"{app_url}/health")
        assert response.status_code == 200

        data = response.json()
        assert 'status' in data
        assert data['status'] == 'ok'

    @pytest.mark.integration
    def test_info_endpoint(self, app_url, api_base_url):
        """Test the application info endpoint"""
        response = requests.get(f"{api_base_url}/info")
        assert response.status_code == 200

        data = response.json()
        assert 'application' in data
        assert 'deployment' in data
        assert 'system' in data

        # Check application info
        app_info = data['application']
        assert 'name' in app_info
        assert 'version' in app_info
        assert 'environment' in app_info

        # Check system info
        sys_info = data['system']
        assert 'nodeVersion' in sys_info
        assert 'platform' in sys_info
        assert 'uptime' in sys_info

    @pytest.mark.integration
    def test_data_endpoint_valid_data(self, app_url, api_base_url, test_data, app_headers):
        """Test data endpoint with valid data"""
        payload = test_data['user']

        response = requests.post(
            f"{api_base_url}/data",
            json=payload,
            headers=app_headers
        )
        assert response.status_code == 200

        data = response.json()
        assert data['success'] is True
        assert data['received'] == payload
        assert data['processed'] is True
        assert 'timestamp' in data

    @pytest.mark.integration
    def test_data_endpoint_empty_data(self, app_url, api_base_url, app_headers):
        """Test data endpoint with empty data"""
        response = requests.post(
            f"{api_base_url}/data",
            json={},
            headers=app_headers
        )
        assert response.status_code == 400

        data = response.json()
        assert 'error' in data
        assert 'No data provided' in data['error']

    @pytest.mark.integration
    def test_data_endpoint_no_data(self, app_url, api_base_url, app_headers):
        """Test data endpoint with no data"""
        response = requests.post(
            f"{api_base_url}/data",
            headers=app_headers
        )
        assert response.status_code == 400

    @pytest.mark.unit
    def test_nonexistent_endpoint(self, app_url):
        """Test handling of nonexistent endpoints"""
        response = requests.get(f"{app_url}/nonexistent")
        assert response.status_code == 404

        data = response.json()
        assert 'error' in data
        assert 'Not Found' in data['error']

class TestApplicationSecurity:
    """Test application security features"""

    @pytest.mark.security
    def test_security_headers(self, app_url):
        """Test that security headers are present"""
        response = requests.get(app_url)
        assert response.status_code == 200

        # Check for security headers
        headers = response.headers
        assert 'x-content-type-options' in headers
        assert 'x-frame-options' in headers
        assert 'x-xss-protection' in headers

    @pytest.mark.security
    def test_rate_limiting(self, app_url):
        """Test rate limiting functionality"""
        # Make multiple rapid requests
        responses = []
        for _ in range(10):
            try:
                response = requests.get(app_url)
                responses.append(response.status_code)
            except requests.exceptions.RequestException:
                pass

        # Should not be rate limited for small number of requests
        assert all(status == 200 for status in responses)

class TestApplicationPerformance:
    """Test application performance"""

    @pytest.mark.performance
    def test_response_time(self, app_url):
        """Test that response times are reasonable"""
        import time

        start_time = time.time()
        response = requests.get(app_url)
        end_time = time.time()

        assert response.status_code == 200
        response_time = end_time - start_time
        assert response_time < 2.0  # Should respond within 2 seconds

    @pytest.mark.performance
    def test_concurrent_requests(self, app_url):
        """Test application handles concurrent requests"""
        import threading
        import queue

        results = queue.Queue()

        def make_request():
            try:
                response = requests.get(app_url, timeout=5)
                results.put(response.status_code)
            except Exception as e:
                results.put(e)

        # Create 5 concurrent requests
        threads = []
        for _ in range(5):
            thread = threading.Thread(target=make_request)
            threads.append(thread)
            thread.start()

        # Wait for all threads to complete
        for thread in threads:
            thread.join()

        # Check results
        success_count = 0
        while not results.empty():
            result = results.get()
            if isinstance(result, int) and result == 200:
                success_count += 1

        # At least 4 out of 5 requests should succeed
        assert success_count >= 4
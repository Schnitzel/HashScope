# Testing Guide

This document describes the testing strategy, how to run tests, and how to write new tests for HashScope.

## Table of Contents

- [Overview](#overview)
- [Test Structure](#test-structure)
- [Running Tests](#running-tests)
- [Writing Tests](#writing-tests)
- [CI/CD Integration](#cicd-integration)
- [Coverage](#coverage)
- [Best Practices](#best-practices)

## Overview

HashScope uses a comprehensive testing strategy with multiple layers:

1. **Unit Tests**: Test individual functions and classes in isolation
2. **Integration Tests**: Test component interactions and Docker builds
3. **Code Quality**: Linting, type checking, and security scanning
4. **Coverage**: Track test coverage and identify untested code

All tests run automatically in GitHub Actions on every push and pull request.

## Test Structure

```
HashScope/
├── backend/
│   └── tests/
│       ├── test_stratum_parser.py      # Stratum protocol parsing
│       ├── test_capture_storage.py     # Message capture and storage
│       ├── test_session_broadcast.py   # Session management
│       ├── test_nostr_schemas.py       # Nostr event models
│       └── test_nostr_constants.py     # Nostr configuration
├── agents/
│   └── tests/
│       └── __init__.py                 # Agent tests (to be added)
└── frontend/
    └── src/
        └── (ESLint checks TypeScript code)
```

## Running Tests

### Backend Tests

```bash
# Run all backend tests
cd backend
pip install -r requirements.txt
pytest

# Run with verbose output
pytest -v

# Run specific test file
pytest tests/test_stratum_parser.py

# Run specific test function
pytest tests/test_stratum_parser.py::test_parse_valid_message

# Run with coverage
pytest --cov=hashscope --cov-report=html --cov-report=term

# Run only fast tests (skip slow/integration)
pytest -m "not slow"
```

### Agent Tests

```bash
# Run all agent tests
cd agents
pip install -r requirements.txt
pip install pytest pytest-asyncio
pytest

# With coverage
pytest --cov=hashscope_agent --cov-report=html --cov-report=term
```

### Frontend Tests

```bash
# Lint TypeScript/React code
cd frontend
npm ci
npm run lint

# Fix auto-fixable issues
npm run lint -- --fix

# Type check
npm run build  # TypeScript compilation happens during build
```

### Docker Tests

```bash
# Build all images
docker compose build

# Build specific service
docker compose build backend

# Run backend tests in Docker
docker compose run --rm backend pytest -v

# Integration test: start all services
docker compose up -d
curl http://localhost:8000/api/sessions
curl http://localhost:3000
docker compose down -v
```

## Writing Tests

### Backend Unit Tests

Backend tests use `pytest` with `pytest-asyncio` for async support.

**Example: Testing a parser function**

```python
# tests/test_stratum_parser.py
import pytest
from hashscope.stratum.parser import parse_stratum_message

def test_parse_valid_subscribe():
    """Test parsing a valid mining.subscribe message."""
    raw = b'{"id": 1, "method": "mining.subscribe", "params": []}\n'
    result = parse_stratum_message(raw)

    assert result.success is True
    assert result.decoded["method"] == "mining.subscribe"
    assert result.decoded["id"] == 1
    assert result.error is None

def test_parse_invalid_json():
    """Test parsing invalid JSON returns error."""
    raw = b'{"invalid json\n'
    result = parse_stratum_message(raw)

    assert result.success is False
    assert result.error is not None
    assert "JSON" in result.error
```

**Example: Testing async code**

```python
# tests/test_proxy_session.py
import pytest
from hashscope.proxy.session import ProxySession

@pytest.mark.asyncio
async def test_session_relay():
    """Test that session relays messages correctly."""
    session = ProxySession(session_id="test-1")

    # Mock setup
    message = b'{"id": 1, "method": "mining.subscribe"}\n'

    # Test relay
    await session.handle_miner_message(message)

    assert session.message_count == 1
```

### Agent Tests

Agent tests follow the same pattern as backend tests.

**Example: Testing agent statistics**

```python
# agents/tests/test_stats.py
import pytest
from hashscope_agent.stats import AgentStats

def test_stats_initialization():
    """Test that stats initialize to zero."""
    stats = AgentStats()

    assert stats.shares_received == 0
    assert stats.submits_attempted == 0
    assert stats.submits_accepted == 0
    assert stats.submits_rejected == 0

def test_stats_increment():
    """Test incrementing statistics."""
    stats = AgentStats()

    stats.record_share_received()
    stats.record_submit_attempted()
    stats.record_submit_accepted()

    assert stats.shares_received == 1
    assert stats.submits_attempted == 1
    assert stats.submits_accepted == 1
```

### Test Markers

Use pytest markers to categorize tests:

```python
@pytest.mark.unit
def test_simple_function():
    """Fast unit test."""
    pass

@pytest.mark.integration
def test_component_interaction():
    """Integration test."""
    pass

@pytest.mark.slow
def test_long_running():
    """Slow test that takes >1 second."""
    pass
```

Run specific categories:

```bash
pytest -m unit          # Only unit tests
pytest -m integration   # Only integration tests
pytest -m "not slow"    # Skip slow tests
```

### Fixtures

Use pytest fixtures for common setup:

```python
# tests/conftest.py
import pytest
from hashscope.capture.storage import MessageStorage

@pytest.fixture
def storage():
    """Provide a clean MessageStorage instance."""
    return MessageStorage(max_messages=1000)

@pytest.fixture
def sample_message():
    """Provide a sample Stratum message."""
    return {
        "id": 1,
        "method": "mining.subscribe",
        "params": []
    }

# Use in tests
def test_storage_add(storage, sample_message):
    storage.add_message(sample_message)
    assert len(storage.messages) == 1
```

## CI/CD Integration

All tests run automatically in GitHub Actions. See [.github/workflows/README.md](.github/workflows/README.md) for details.

### Workflows

1. **CI** (`ci.yml`): Runs on every push/PR
   - Backend pytest
   - Agent pytest
   - Frontend lint
   - Frontend build
   - Docker builds

2. **Python Quality** (`python-quality.yml`): Code quality checks
   - Ruff linting
   - mypy type checking

3. **Integration** (`integration.yml`): Docker Compose tests
   - Full stack startup
   - Health checks
   - Service communication

4. **Security** (`security.yml`): Security scanning
   - pip-audit (Python dependencies)
   - npm audit (Node dependencies)
   - CodeQL analysis
   - Dependency review

5. **Coverage** (`coverage.yml`): Test coverage reporting
   - Backend coverage
   - Agent coverage
   - Codecov upload
   - HTML reports

### Required Checks

These checks must pass before merging:

- ✅ Backend Tests
- ✅ Frontend Lint
- ✅ Frontend Build
- ✅ Docker Builds
- ✅ Docker Compose Integration

### Advisory Checks

These checks report issues but don't block merging:

- ℹ️ Python Quality (Ruff, mypy)
- ℹ️ Security Scanning
- ℹ️ Test Coverage

## Coverage

### Viewing Coverage Reports

**Locally:**

```bash
# Generate HTML report
cd backend
pytest --cov=hashscope --cov-report=html

# Open in browser
open htmlcov/index.html
```

**In CI:**

- Coverage reports are uploaded to Codecov (if token configured)
- HTML reports are archived as GitHub Actions artifacts (30 days)
- Coverage summary appears in PR comments

### Coverage Goals

Current coverage targets:

- **Backend**: Aim for >80% coverage
- **Agents**: Aim for >70% coverage (as tests are added)

Focus coverage on:

- ✅ Core parsing logic (Stratum, Nostr)
- ✅ Message capture and storage
- ✅ Session management
- ✅ Event schemas and validation
- ⚠️ Network I/O (mock external connections)
- ⚠️ UI code (frontend testing is future work)

## Best Practices

### General

1. **Test behavior, not implementation**: Test what the code does, not how it does it
2. **One assertion per test**: Keep tests focused (exceptions for related assertions)
3. **Descriptive names**: Test names should describe what they test
4. **Arrange-Act-Assert**: Structure tests clearly
5. **Fast tests**: Keep unit tests under 100ms when possible

### Async Tests

```python
# ✅ Good: Use pytest-asyncio
@pytest.mark.asyncio
async def test_async_function():
    result = await some_async_function()
    assert result is not None

# ❌ Bad: Don't use asyncio.run() in tests
def test_async_function():
    result = asyncio.run(some_async_function())  # Don't do this
```

### Mocking External Services

```python
# ✅ Good: Mock external dependencies
@pytest.fixture
def mock_pool_connection(monkeypatch):
    async def mock_connect(*args, **kwargs):
        return MockConnection()
    monkeypatch.setattr("hashscope_agent.pool_client.connect", mock_connect)

# ❌ Bad: Don't make real network calls in tests
def test_pool_connection():
    conn = connect_to_pool("real-pool.com", 3333)  # Don't do this
```

### Test Data

```python
# ✅ Good: Use realistic but minimal test data
SAMPLE_SUBSCRIBE = b'{"id": 1, "method": "mining.subscribe", "params": []}\n'

# ❌ Bad: Don't use production data or huge fixtures
REAL_PRODUCTION_DATA = ...  # Don't do this
```

### Error Cases

```python
# ✅ Good: Test both success and failure cases
def test_parse_valid_json():
    result = parse(b'{"valid": "json"}\n')
    assert result.success

def test_parse_invalid_json():
    result = parse(b'{invalid}\n')
    assert not result.success
    assert result.error is not None

# ✅ Good: Test edge cases
def test_parse_empty_message():
    result = parse(b'')
    assert not result.success

def test_parse_huge_message():
    huge = b'{"data": "' + b'x' * 1_000_000 + b'"}\n'
    result = parse(huge)
    # Should handle gracefully
```

## Troubleshooting

### Tests pass locally but fail in CI

**Common causes:**

- Environment differences (Python version, dependencies)
- Timing issues (increase timeouts for async tests)
- Missing environment variables
- Docker networking (use service names, not localhost)

**Solutions:**

```bash
# Match CI Python version
pyenv install 3.11
pyenv local 3.11

# Clear cache
pytest --cache-clear

# Run in Docker (matches CI environment)
docker compose run --rm backend pytest -v
```

### Import errors in tests

```bash
# Ensure package is installed in development mode
cd backend
pip install -e .

# Or add parent directory to PYTHONPATH
export PYTHONPATH="${PYTHONPATH}:$(pwd)"
```

### Async test warnings

```python
# Add to pytest.ini or pyproject.toml
[tool.pytest.ini_options]
asyncio_mode = "auto"
```

### Coverage not detecting files

```python
# Add to pyproject.toml
[tool.coverage.run]
source = ["hashscope"]  # Ensure this matches your package name
```

## Adding New Tests

When adding new features:

1. **Write tests first** (TDD approach) or alongside code
2. **Test edge cases**: Empty input, invalid input, boundary conditions
3. **Test error handling**: What happens when things go wrong?
4. **Update CI**: Tests run automatically, no changes needed
5. **Check coverage**: Ensure new code is tested

Example workflow:

```bash
# 1. Write test
vim backend/tests/test_new_feature.py

# 2. Run test (should fail)
pytest tests/test_new_feature.py

# 3. Implement feature
vim backend/hashscope/new_feature.py

# 4. Run test (should pass)
pytest tests/test_new_feature.py

# 5. Check coverage
pytest --cov=hashscope --cov-report=term-missing

# 6. Commit and push (CI runs automatically)
git add .
git commit -m "Add new feature with tests"
git push
```

## Resources

- [pytest documentation](https://docs.pytest.org/)
- [pytest-asyncio](https://pytest-asyncio.readthedocs.io/)
- [GitHub Actions documentation](https://docs.github.com/en/actions)
- [Codecov documentation](https://docs.codecov.com/)

## Questions?

For testing questions or issues:

1. Check this guide
2. Review existing tests for examples
3. Check CI logs for error details
4. Open an issue with test output

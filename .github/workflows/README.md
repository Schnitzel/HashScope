# GitHub Actions CI/CD Workflows

This directory contains all GitHub Actions workflows for automated testing, quality checks, security scanning, and deployment.

## Workflows Overview

### 1. CI (`ci.yml`)

**Triggers:** Push to main, Pull Requests, Manual dispatch

Main continuous integration workflow that runs on every code change:

- **Backend Tests**: Runs pytest on backend code with all unit tests
- **Agent Tests**: Runs pytest on agent code (continues even if no tests exist yet)
- **Frontend Lint**: Runs ESLint to check TypeScript/React code quality
- **Frontend Build**: Verifies frontend builds successfully with TypeScript compilation
- **Docker Builds**: Builds all three Docker images (backend, frontend, agents) to verify Dockerfiles are valid
- **All Checks Passed**: Final job that ensures all previous jobs succeeded

**Status:** Required for merge

### 2. Python Code Quality (`python-quality.yml`)

**Triggers:** Push/PR affecting Python files, Manual dispatch

Runs code quality tools on Python codebase:

- **Ruff Lint**: Fast Python linter for both backend and agents
- **Type Checking**: Runs mypy for static type analysis on backend and agents

**Status:** Advisory (continue-on-error enabled, reports issues but doesn't block)

### 3. Integration Tests (`integration.yml`)

**Triggers:** Push to main, Pull Requests, Manual dispatch

Tests the full Docker Compose stack:

- **Docker Compose Test**:
  - Builds all images
  - Starts backend and verifies API health endpoint responds
  - Starts frontend and verifies it serves content
  - Tests each service independently

- **Full Stack Smoke Test**:
  - Starts all services together
  - Verifies containers stay running
  - Captures logs for debugging

**Status:** Required for merge

### 4. Security Scanning (`security.yml`)

**Triggers:** Push to main, Pull Requests, Weekly schedule (Mondays 9:00 UTC), Manual dispatch

Comprehensive security scanning:

- **Python Security**: Runs `pip-audit` on backend and agents dependencies
- **NPM Security**: Runs `npm audit` on frontend dependencies
- **Dependency Review**: Reviews dependency changes in PRs (PR only)
- **CodeQL Analysis**: GitHub's semantic code analysis for Python and JavaScript

**Status:** Advisory (reports issues but doesn't block, except dependency-review on PRs)

### 5. Test Coverage (`coverage.yml`)

**Triggers:** Push to main, Pull Requests, Manual dispatch

Measures and reports test coverage:

- **Backend Coverage**: Runs pytest with coverage for backend code
- **Agents Coverage**: Runs pytest with coverage for agent code
- **Codecov Upload**: Uploads coverage reports to Codecov (requires `CODECOV_TOKEN` secret)
- **Coverage Reports**: Generates HTML reports and adds summary to PR comments
- **Artifacts**: Archives HTML coverage reports for 30 days

**Status:** Advisory (informational only)

### 6. Documentation (`docs.yml`)

**Triggers:** Push to main affecting docs, Manual dispatch

Builds and deploys MkDocs documentation to GitHub Pages:

- Builds MkDocs site with strict mode (fails on warnings)
- Deploys to GitHub Pages

**Status:** Required for docs changes

## Workflow Dependencies

```
Pull Request Flow:
├── ci.yml (REQUIRED)
│   ├── Backend Tests
│   ├── Agent Tests
│   ├── Frontend Lint
│   ├── Frontend Build
│   └── Docker Builds
├── integration.yml (REQUIRED)
│   ├── Docker Compose Test
│   └── Full Stack Smoke Test
├── python-quality.yml (ADVISORY)
│   ├── Ruff Lint
│   └── Type Checking
├── security.yml (ADVISORY + dependency-review REQUIRED)
│   ├── Python Security
│   ├── NPM Security
│   ├── Dependency Review
│   └── CodeQL Analysis
└── coverage.yml (ADVISORY)
    ├── Backend Coverage
    └── Agents Coverage
```

## Required Secrets

To enable all features, configure these secrets in your repository:

### Optional Secrets

- `CODECOV_TOKEN`: Token for uploading coverage reports to Codecov
  - Get from: <https://codecov.io/>
  - Used by: `coverage.yml`
  - Impact if missing: Coverage reports won't be uploaded to Codecov, but local artifacts still work

## Branch Protection Rules

Recommended branch protection settings for `main`:

```yaml
Required status checks:
  - Backend Tests
  - Agent Tests
  - Frontend Lint
  - Frontend Build
  - Docker Build Tests
  - Docker Compose Integration
  - Full Stack Smoke Test
  - Dependency Review (for PRs)

Require branches to be up to date: true
Require pull request reviews: 1
Dismiss stale reviews: true
```

## Running Workflows Locally

### Backend Tests

```bash
cd backend
pip install -r requirements.txt
pytest -v
```

### Frontend Lint & Build

```bash
cd frontend
npm ci
npm run lint
npm run build
```

### Docker Builds

```bash
docker compose build backend
docker compose build frontend
docker compose build agents
```

### Integration Tests

```bash
# Create test .env file
cp env.example .env
# Edit .env with test values

# Build and start
docker compose build
docker compose up -d

# Check health
curl http://localhost:8000/api/sessions
curl http://localhost:3000

# Cleanup
docker compose down -v
```

### Python Quality Checks

```bash
pip install ruff mypy

# Lint
ruff check backend/
ruff check agents/

# Type check
cd backend && mypy hashscope/
cd agents && mypy hashscope_agent/
```

### Security Scans

```bash
pip install pip-audit
pip-audit -r backend/requirements.txt
pip-audit -r agents/requirements.txt

cd frontend
npm audit
```

## Caching Strategy

All workflows use GitHub Actions caching to speed up builds:

- **Python**: Caches pip packages based on `requirements.txt` hash
- **Node.js**: Caches npm packages based on `package-lock.json` hash
- **Docker**: Uses GitHub Actions cache for Docker layer caching

## Troubleshooting

### Workflow fails with "No space left on device"

Docker builds can consume significant disk space. The workflows include cleanup steps, but if issues persist:

```yaml
- name: Free disk space
  run: |
    docker system prune -af
    df -h
```

### Tests pass locally but fail in CI

Common causes:

- Missing environment variables (check workflow env setup)
- Different Python/Node versions (check setup-python/setup-node versions)
- Timing issues in integration tests (increase wait times)
- Docker networking differences (use service names, not localhost)

### CodeQL analysis fails

CodeQL requires successful build. If autobuild fails:

1. Check that dependencies install correctly
2. Verify build commands work locally
3. May need custom build steps for complex projects

### Coverage upload fails

If Codecov upload fails:

- Verify `CODECOV_TOKEN` secret is set
- Check Codecov service status
- Workflow continues even if upload fails (artifacts still available)

## Adding New Workflows

When adding new workflows:

1. **Name clearly**: Use descriptive names that indicate purpose
2. **Set triggers appropriately**:
   - Use `paths` filter to run only when relevant files change
   - Add `workflow_dispatch` for manual testing
3. **Use caching**: Add setup-python/setup-node caching
4. **Handle failures gracefully**: Use `continue-on-error` for advisory checks
5. **Add to README**: Document the new workflow here
6. **Update branch protection**: Add required checks if needed

## Performance Optimization

Current optimizations:

- Parallel job execution (all jobs run simultaneously when possible)
- Dependency caching (pip, npm, Docker layers)
- Path filters (workflows only run when relevant files change)
- Matrix builds (Docker builds run in parallel for all services)

## Monitoring

Check workflow status:

- **Actions tab**: <https://github.com/256foundation/HashScope/actions>
- **Status badges**: Shown in main README.md
- **PR checks**: Automatically reported on pull requests

## Support

For issues with workflows:

1. Check workflow logs in Actions tab
2. Review this documentation
3. Test locally using commands above
4. Open issue with workflow run URL

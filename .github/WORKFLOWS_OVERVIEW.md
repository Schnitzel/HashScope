# GitHub Actions Workflows Overview

Visual guide to all CI/CD workflows in HashScope.

## Workflow Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                     GitHub Actions CI/CD                         │
└─────────────────────────────────────────────────────────────────┘
                                 │
                ┌────────────────┼────────────────┐
                │                │                │
         ┌──────▼──────┐  ┌─────▼─────┐  ┌──────▼──────┐
         │   REQUIRED  │  │ ADVISORY  │  │ SCHEDULED   │
         │   CHECKS    │  │  CHECKS   │  │   CHECKS    │
         └──────┬──────┘  └─────┬─────┘  └──────┬──────┘
                │                │                │
    ┌───────────┼───────────┐    │                │
    │           │           │    │                │
┌───▼───┐  ┌───▼───┐  ┌────▼────▼────┐      ┌───▼────┐
│  CI   │  │ INTEG │  │   QUALITY    │      │SECURITY│
│       │  │       │  │              │      │(Weekly)│
└───┬───┘  └───┬───┘  └──────┬───────┘      └────────┘
    │          │             │
    │          │             │
    ▼          ▼             ▼
┌───────────────────────────────┐
│    All Checks Must Pass       │
│    Before Merge to Main       │
└───────────────────────────────┘
```

## Workflow Execution Flow

### On Push / Pull Request

```
Event: Push or PR
       │
       ├─► CI Workflow (REQUIRED)
       │   ├─► Backend Tests (pytest)
       │   ├─► Agent Tests (pytest)
       │   ├─► Frontend Lint (ESLint)
       │   ├─► Frontend Build (TypeScript + Vite)
       │   ├─► Docker Builds (backend, frontend, agents)
       │   └─► All Checks Passed Gate ✓
       │
       ├─► Integration Tests (REQUIRED)
       │   ├─► Docker Compose Build
       │   ├─► Backend Health Check
       │   ├─► Frontend Serving Check
       │   └─► Full Stack Smoke Test ✓
       │
       ├─► Python Quality (ADVISORY)
       │   ├─► Ruff Lint (backend + agents)
       │   └─► mypy Type Check (backend + agents)
       │
       ├─► Security Scanning (ADVISORY)
       │   ├─► pip-audit (Python deps)
       │   ├─► npm audit (Node deps)
       │   ├─► CodeQL Analysis
       │   └─► Dependency Review (PR only)
       │
       ├─► Test Coverage (ADVISORY)
       │   ├─► Backend Coverage Report
       │   ├─► Agent Coverage Report
       │   ├─► Codecov Upload
       │   └─► Artifact Archive (30 days)
       │
       ├─► Pre-commit (ADVISORY)
       │   └─► Run all pre-commit hooks
       │
       └─► Documentation (if docs changed)
           ├─► Build MkDocs site
           └─► Deploy to GitHub Pages ✓
```

## Workflow Details Matrix

| Workflow | Duration | Frequency | Blocks Merge | Caching | Artifacts |
|----------|----------|-----------|--------------|---------|-----------|
| **CI** | 3-5 min | Every push/PR | ✅ Yes | pip, npm | None |
| **Integration** | 4-6 min | Every push/PR | ✅ Yes | Docker layers | Logs |
| **Python Quality** | 1-2 min | Python changes | ❌ No | pip | None |
| **Security** | 5-10 min | Push/PR/Weekly | ⚠️ Partial | pip, npm | SARIF |
| **Coverage** | 2-3 min | Every push/PR | ❌ No | pip | HTML reports |
| **Docs** | 1-2 min | Docs changes | ✅ For docs | pip | Site |
| **Pre-commit** | 1-2 min | Every push/PR | ❌ No | pre-commit | None |

## Status Badge Reference

Add these to your README or docs:

```markdown
[![CI](https://github.com/256foundation/HashScope/actions/workflows/ci.yml/badge.svg)](https://github.com/256foundation/HashScope/actions/workflows/ci.yml)
[![Integration](https://github.com/256foundation/HashScope/actions/workflows/integration.yml/badge.svg)](https://github.com/256foundation/HashScope/actions/workflows/integration.yml)
[![Python Quality](https://github.com/256foundation/HashScope/actions/workflows/python-quality.yml/badge.svg)](https://github.com/256foundation/HashScope/actions/workflows/python-quality.yml)
[![Security](https://github.com/256foundation/HashScope/actions/workflows/security.yml/badge.svg)](https://github.com/256foundation/HashScope/actions/workflows/security.yml)
[![Coverage](https://github.com/256foundation/HashScope/actions/workflows/coverage.yml/badge.svg)](https://github.com/256foundation/HashScope/actions/workflows/coverage.yml)
[![Docs](https://github.com/256foundation/HashScope/actions/workflows/docs.yml/badge.svg)](https://github.com/256foundation/HashScope/actions/workflows/docs.yml)
```

## Workflow Dependencies

```
Pull Request Flow:
│
├─ CI (REQUIRED) ────────────────┐
│  ├─ Backend Tests              │
│  ├─ Agent Tests                │
│  ├─ Frontend Lint              │
│  ├─ Frontend Build             │
│  └─ Docker Builds              │
│                                 │
├─ Integration (REQUIRED) ───────┤
│  ├─ Docker Compose Test        │
│  └─ Full Stack Test            │
│                                 ├─► Merge Allowed
├─ Python Quality (ADVISORY) ────┤
│  ├─ Ruff                        │
│  └─ mypy                        │
│                                 │
├─ Security (ADVISORY) ──────────┤
│  ├─ Dependency Review (REQ)    │
│  └─ Other scans (advisory)     │
│                                 │
└─ Coverage (ADVISORY) ──────────┘
   └─ Reports only
```

## Test Coverage by Component

```
┌─────────────────────────────────────────────────────────┐
│                    HashScope Testing                     │
├─────────────────────────────────────────────────────────┤
│                                                          │
│  Backend (backend/hashscope/)                           │
│  ├─ Unit Tests          ✅ 5 test files                 │
│  ├─ Integration Tests   ⏳ Future                       │
│  ├─ Type Checking       ✅ mypy                         │
│  ├─ Linting            ✅ ruff                          │
│  └─ Coverage Target     🎯 >80%                         │
│                                                          │
│  Agents (agents/hashscope_agent/)                       │
│  ├─ Unit Tests          ⏳ In progress                  │
│  ├─ Integration Tests   ⏳ Future                       │
│  ├─ Type Checking       ✅ mypy                         │
│  ├─ Linting            ✅ ruff                          │
│  └─ Coverage Target     🎯 >70%                         │
│                                                          │
│  Frontend (frontend/)                                    │
│  ├─ Linting            ✅ ESLint                        │
│  ├─ Type Checking       ✅ TypeScript                   │
│  ├─ Build Test         ✅ Vite                          │
│  ├─ Unit Tests          ⏳ Future (Vitest)              │
│  └─ E2E Tests          ⏳ Future (Playwright)           │
│                                                          │
│  Docker                                                  │
│  ├─ Image Builds        ✅ All services                 │
│  ├─ Compose Test        ✅ Full stack                   │
│  ├─ Health Checks       ✅ Backend + Frontend           │
│  └─ Multi-stage         ✅ Optimized                    │
│                                                          │
└─────────────────────────────────────────────────────────┘
```

## Security Scanning Coverage

```
┌──────────────────────────────────────────────────────┐
│              Security Scanning Layers                 │
├──────────────────────────────────────────────────────┤
│                                                       │
│  Dependency Scanning                                  │
│  ├─ Python (pip-audit)     ✅ backend + agents       │
│  ├─ Node (npm audit)       ✅ frontend               │
│  └─ Frequency              Weekly + every PR         │
│                                                       │
│  Code Analysis                                        │
│  ├─ CodeQL (Python)        ✅ Semantic analysis      │
│  ├─ CodeQL (JavaScript)    ✅ Semantic analysis      │
│  ├─ Bandit (Python)        ✅ Security patterns      │
│  └─ detect-secrets         ✅ Secret detection       │
│                                                       │
│  Dependency Review                                    │
│  ├─ PR Changes             ✅ Automated review       │
│  ├─ Severity Threshold     ⚠️  Moderate             │
│  └─ Blocks Merge           ✅ Yes                    │
│                                                       │
└──────────────────────────────────────────────────────┘
```

## Local Development Workflow

```
Developer Workflow:
│
├─ 1. Clone & Setup
│     $ git clone <repo>
│     $ make install-dev
│
├─ 2. Make Changes
│     $ vim backend/hashscope/...
│
├─ 3. Run Tests Locally
│     $ make test
│     $ make lint
│     $ make typecheck
│
├─ 4. Pre-commit Checks
│     $ make pre-commit
│
├─ 5. Commit & Push
│     $ git commit -m "..."
│     $ git push
│
└─ 6. CI Runs Automatically
      ├─ All workflows execute
      ├─ Status visible in PR
      └─ Merge when green ✅
```

## Troubleshooting Decision Tree

```
Test Failure?
│
├─ Runs locally? ──No──► Check dependencies
│                        Check Python/Node version
│                        Check environment variables
│
└─ Runs locally? ──Yes─► Check CI logs
                         Compare environments
                         Check timing/race conditions
                         Check Docker networking

Lint Failure?
│
├─ Run locally: make lint
├─ Auto-fix: make lint-python-fix
└─ Review rules in pyproject.toml

Type Check Failure?
│
├─ Run locally: make typecheck
├─ Add type hints
└─ Update mypy config if needed

Docker Build Failure?
│
├─ Build locally: docker compose build <service>
├─ Check Dockerfile syntax
├─ Verify dependencies install
└─ Check build context

Integration Test Failure?
│
├─ Start locally: docker compose up -d
├─ Check health: make health
├─ View logs: docker compose logs
└─ Check service communication
```

## Performance Optimization

```
Caching Strategy:
│
├─ Python Dependencies
│   └─ Cache key: requirements.txt hash
│       └─ Saves: 30-60 seconds per run
│
├─ Node Dependencies
│   └─ Cache key: package-lock.json hash
│       └─ Saves: 60-90 seconds per run
│
├─ Docker Layers
│   └─ Cache: GitHub Actions cache
│       └─ Saves: 2-5 minutes per build
│
└─ Pre-commit Environments
    └─ Cache key: .pre-commit-config.yaml hash
        └─ Saves: 20-40 seconds per run

Total Time Savings: ~5-10 minutes per workflow run
```

## Monitoring & Alerts

```
What to Monitor:
│
├─ Workflow Success Rate
│   ├─ Target: >95% success on main
│   └─ Alert: <90% success rate
│
├─ Workflow Duration
│   ├─ Target: <10 minutes total
│   └─ Alert: >15 minutes consistently
│
├─ Security Findings
│   ├─ Review: Weekly
│   └─ Alert: Critical vulnerabilities
│
├─ Test Coverage
│   ├─ Target: >80% backend, >70% agents
│   └─ Alert: Significant decrease
│
└─ Failed Runs
    ├─ Review: Daily
    └─ Alert: Multiple consecutive failures
```

## Quick Reference Commands

```bash
# View all workflows
make help

# Run full CI locally
make ci

# Run quick checks
make ci-quick

# Individual checks
make test           # All tests
make lint           # All linters
make typecheck      # Type checking
make security       # Security scans
make coverage       # Coverage reports

# Docker operations
make build          # Build all images
make up             # Start services
make down           # Stop services
make logs           # View logs
make health         # Check health

# Cleanup
make clean          # Clean build artifacts
make clean-docker   # Clean Docker resources

# Development
make dev-backend    # Run backend dev server
make dev-frontend   # Run frontend dev server
make dev-agent      # Run single agent

# Documentation
make docs           # Build docs
make docs-serve     # Serve docs locally
```

## Support

For CI/CD issues:

1. Check workflow logs in [Actions tab](https://github.com/256foundation/HashScope/actions)
2. Review this documentation
3. Run tests locally with Make commands
4. Check specific workflow README
5. Open issue with workflow run URL

---

**Last Updated:** January 2026
**Maintained By:** HashScope Team
**Status:** ✅ Production Ready

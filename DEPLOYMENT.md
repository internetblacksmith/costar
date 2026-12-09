# Production Deployment Guide

This comprehensive guide covers deploying CoStar to production with Redis caching, error tracking, and security hardening.

## 🚀 How CoStar Is Deployed

CoStar runs as a Docker container on a VPS and is deployed with [Kamal](https://kamal-deploy.org). The configuration lives in `config/deploy.yml`.

| Piece           | Where it comes from                                                 |
|-----------------|---------------------------------------------------------------------|
| Container image | Built from the `Dockerfile` and pushed to GitHub Container Registry |
| Web process     | `bundle exec puma -C config/puma.rb`, listening on port 4567        |
| Redis           | Kamal accessory (`redis:7.4-alpine`) on the same private network    |
| HTTPS           | Traefik on the server, with Let's Encrypt certificates              |
| Secrets         | Doppler (`prd` config), passed to Kamal at deploy time              |

### Prerequisites

1. **Server access**: SSH access as the deploy user, with Docker installed and the Traefik proxy running
2. **Doppler**: the CLI, with access to the project's `prd` config
3. **Registry**: a GitHub token that can push to GitHub Container Registry
4. **TMDB API key**: from [themoviedb.org](https://www.themoviedb.org/settings/api)
5. **Sentry DSN** (optional): from [sentry.io](https://sentry.io)

The full list of secrets and where each one is configured is in [DEPLOYMENT_SECRETS.md](DEPLOYMENT_SECRETS.md).

## 📋 Deployment Steps

### 1. Deploy

Deployments are run by hand from a development machine. There is no automatic deployment: merging to `main` does not change production.

```bash
make setup-deploy   # once: check the tools Kamal and Doppler need
make deploy         # test, build, push and deploy the current commit
make deploy FORCE=1 # redeploy the commit that is already live
```

`make deploy`:

1. Skips everything when the commit that is live already matches the local one
2. Generates `.kamal/secrets`, which tells Kamal to read the secrets from Doppler
3. Runs the tests, the linter and the security scan
4. Checks the registry token, then runs `kamal deploy`

Kamal deploys committed code only. The version check needs `curl` and `jq`; without `jq` the live version cannot be read and the deployment always runs.

**From the infrastructure repository.** The server is managed from a separate, private infrastructure repository that includes this app as a submodule. Its smart-deploy script compares each app's `/health/simple` version with the submodule's commit and runs this repository's `make deploy` for the apps that are behind, then records the release in Sentry and PostHog. That is the usual way to deploy; running `make deploy` here directly does the same deployment without the release notifications.

The `version` field of `/health/simple` (the deployed commit, from `KAMAL_VERSION`) is what both checks rely on, so it must keep returning the full commit SHA.

### 2. Why deployment is manual

The secrets live in Doppler. Deploying from GitHub Actions would need them copied or synced into GitHub, which the project does not do, so the deployment runs where Doppler access already exists.

### 3. Operating the deployment

```bash
make deploy-status    # containers and versions
make deploy-logs      # stream production logs
make deploy-restart   # restart the app containers
make deploy-rollback  # go back to the previous version
make deploy-shell     # open a shell in the running container
make deploy-env       # show the names of the container's environment variables
```

### 4. First deployment to a new server

```bash
make deploy-setup     # kamal setup: installs what Kamal needs and boots the app and Redis
```

### 5. Verify

- Application: `https://costar.internetblacksmith.dev`
- Liveness: `https://costar.internetblacksmith.dev/health/simple` (also reports the deployed version)
- Dependencies: `https://costar.internetblacksmith.dev/health/complete`

### Environment variables

Set in `config/deploy.yml` (`env.clear` and `env.secret`):

```bash
RACK_ENV=production
TMDB_API_KEY=...          # secret
REDIS_URL=...             # secret; points at the Redis accessory
SESSION_SECRET=...        # secret; at least 64 characters
SENTRY_DSN=...            # secret
SENTRY_ENVIRONMENT=...    # secret
POSTHOG_API_KEY=...       # secret
```

## 🔧 Production Configuration

### Redis Configuration

**Automatic Setup:**
- Redis service provisioned automatically
- Connection string injected as `REDIS_URL`
- Connection pooling configured (15 connections)
- Automatic failover to memory cache if Redis unavailable

**Redis Features Enabled:**
- Rate limiting persistence
- API response caching
- Session storage (if implemented)
- Performance metrics storage

### Security Configuration

**Automatic Security Features:**
- HTTPS enforcement with Rack::SSL
- Rate limiting with Rack::Attack
- Security headers (CSP, HSTS, X-Frame-Options)
- Input validation and sanitization
- CORS protection with origin allowlisting

**Security Settings:**
```ruby
# Automatically enabled in production
use Rack::SSL                    # HTTPS enforcement
use Rack::Attack                 # Rate limiting
use Rack::Protection              # Security headers
```

### Monitoring & Error Tracking

**Sentry Integration:**
1. **Create Sentry Project**:
   - Visit [sentry.io](https://sentry.io)
   - Create new Ruby/Sinatra project
   - Copy DSN from project settings

2. **Configure Environment**:
   ```bash
   SENTRY_DSN=https://your-sentry-dsn@sentry.io/project-id
   ```

3. **Features Enabled**:
   - Real-time error tracking
   - Performance monitoring
   - Release tracking
   - User context capture

**Health Check Monitoring:**
- `/health/simple` - Basic uptime check (for load balancers)
- `/health/complete` - Comprehensive dependency validation
- Automatic Redis connectivity verification
- TMDB API health validation

## 📊 Performance Optimization

### Caching Strategy

**Redis Caching (Production):**
- Actor search results: 30 minutes TTL
- Movie data: 60 minutes TTL
- Profile data: 24 hours TTL
- Connection pooling: 15 connections
- Automatic TTL cleanup service (CacheCleaner)
- Automatic reconnection with circuit breaker

**Performance Metrics:**
- 80% reduction in TMDB API calls
- Sub-second response times
- Connection pool efficiency monitoring
- Cache hit rate tracking

### Rate Limiting

**Endpoint-Specific Limits:**
- Search endpoints: 60 requests/minute
- Comparison endpoints: 30 requests/minute
- General API: 120 requests/minute
- Health checks: Unlimited (whitelisted)

**Redis-Backed Persistence:**
- Rate limit data survives server restarts
- Distributed rate limiting across instances
- Custom rate limit responses with retry headers

## 🛡️ Security Hardening

### Transport Security
- **HTTPS Enforcement**: Traefik terminates TLS with Let's Encrypt certificates and redirects HTTP to HTTPS
- **HSTS Headers**: Preload-enabled for security
- **Secure Cookies**: Production-hardened configuration

### Application Security
- **Input Validation**: All user inputs sanitized
- **SQL Injection Protection**: Parameterized queries only
- **XSS Prevention**: Content Security Policy headers
- **CSRF Protection**: Rack::Protection middleware

### Infrastructure Security
- **Redis Security**: Password-protected with SSL
- **Environment Variables**: Encrypted at rest
- **Network Security**: Private service communication
- **Access Control**: Role-based access to services

## 🔄 CI/CD Pipeline

### GitHub Actions Integration

| Workflow     | File                                 | Runs on                  |
|--------------|--------------------------------------|--------------------------|
| CI           | `.github/workflows/ci.yml`           | Pushes and pull requests |
| Dependencies | `.github/workflows/dependencies.yml` | Weekly, or manually      |
| Release      | `.github/workflows/release.yml`      | Version tags             |

GitHub Actions tests the code; it does not deploy it.

**Release Pipeline:**
1. **Pull request** → CI runs the tests, linter and security scans
2. **Merge to main** → CI runs again on `main`
3. **Deploy** → `make deploy` from a development machine

### Deployment Verification

**Post-Deployment Checks:**
```bash
# Health check verification
curl https://costar.internetblacksmith.dev/health/complete

# Expected response
{
  "status": "healthy",
  "checks": {
    "app": {"status": "healthy"},
    "cache": {"status": "healthy"},
    "tmdb_api": {"status": "healthy"}
  }
}
```

## 🔍 Monitoring & Observability

### Application Monitoring

**Structured Logging:**
- JSON-formatted logs for machine parsing
- Request/response logging with performance metrics
- Error context and stack traces
- Security event logging (rate limiting, blocked requests)

**Performance Metrics:**
- Response time tracking
- Cache hit/miss ratios
- Circuit breaker status
- Rate limiting effectiveness

### Error Tracking

**Sentry Integration Features:**
- Real-time error notifications
- Performance transaction monitoring
- Release and deployment tracking
- User session replay (if enabled)
- Custom dashboards and alerting

### Infrastructure Monitoring

**On the server:**
- `make deploy-status` shows the running containers and their versions
- `make deploy-logs` streams the application logs
- Traefik applies a per-client rate limit in front of the app (see the labels in `config/deploy.yml`)

## 🐛 Troubleshooting

### Common Deployment Issues

**1. Environment Variable Issues**
```bash
# Check logs for missing variables
make deploy-logs

# Common error: Missing TMDB_API_KEY
ERROR: Missing required environment variable: TMDB_API_KEY
# Solution: set TMDB_API_KEY in the Doppler prd config, then redeploy
```

**2. Redis Connection Issues**
```bash
# Check Redis service status
# Verify REDIS_URL is properly set
# Check Redis service logs for connection errors
```

**3. Rate Limiting Too Aggressive**
```bash
# Check Rack::Attack logs
# Adjust rate limits in config/rack_attack.rb if needed
# Whitelist development IPs for testing
```

**4. Performance Issues**
```bash
# Check cache hit rates in logs
# Verify Redis connectivity
# Monitor response times in Sentry
```

### Debug Commands

**Local Debugging:**
```bash
# Test Redis connection
bundle exec ruby -e "require './app'; puts Cache.get('test') || 'Redis working'"

# Check environment configuration
bundle exec ruby -e "require './lib/config/configuration'; Configuration.validate_required_env_vars"

# Run security scan
bundle exec brakeman --no-pager

# Test health endpoints locally
curl http://localhost:4567/health/complete
```

## 📈 Scaling Considerations

The app runs as a single container with one Puma process (see `config/puma.rb`) next to one Redis instance.

- **More capacity on the same server**: raise the Puma thread or worker counts
- **More servers**: add hosts under `servers.web.hosts` in `config/deploy.yml`. Every instance must reach the same Redis, because the cache lives there
- **Redis memory**: cached TMDB responses expire on their own (see the TTLs in `CacheManager`)

## 🔄 Maintenance

### Regular Maintenance Tasks

**Weekly:**
- Review error rates in Sentry
- Check performance metrics
- Monitor cache hit rates
- Review security logs

**Monthly:**
- Update dependencies: `bundle update`
- Security audit: `bundle exec bundle-audit`
- Performance optimization review
- Backup configuration verification

**Quarterly:**
- Security penetration testing
- Performance benchmarking
- Infrastructure cost optimization
- Documentation updates

### Backup Strategy

**Configuration Backup:**
- Environment variables exported
- Redis configuration documented
- Application configuration versioned
- Deployment scripts maintained

**Data Backup:**
- Cache data is ephemeral (regenerated from API)
- Application state is stateless
- Configuration stored in version control
- No persistent data requiring backup

---

**Deployment Support**: For deployment issues, check the troubleshooting section or create a GitHub issue.

**Last Updated**: 2025-07-13  
**Production Ready**: ✅ Complete
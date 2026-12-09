# CoStar Deployment Secrets

## Overview

CoStar is deployed by hand from a development machine with Kamal (`make deploy`). Every secret lives in Doppler and is read at deploy time by Kamal's Doppler adapter. Nothing is stored in GitHub, and no secret value is written to disk on the development machine. On the server, Kamal keeps the container's environment in a file that only the deploy user can read; each deployment rewrites it.

## Doppler

Project: `costar`, config: `prd`

| Name                      | Required | Purpose                                                                             |
|---------------------------|----------|-------------------------------------------------------------------------------------|
| `KAMAL_REGISTRY_PASSWORD` | Yes      | GitHub token with `read:packages` and `write:packages`, for the container registry  |
| `TMDB_API_KEY`            | Yes      | The Movie Database API key                                                          |
| `REDIS_URL`               | Yes      | Connection URL of the Redis accessory                                               |
| `SESSION_SECRET`          | Yes      | Session encryption key, at least 64 characters                                      |
| `SENTRY_DSN`              | No       | Sentry error tracking                                                               |
| `SENTRY_ENVIRONMENT`      | No       | Environment name reported to Sentry (for example `production`)                      |
| `POSTHOG_API_KEY`         | No       | PostHog analytics                                                                   |

Kamal fetches all seven names on every deployment, so each one must exist in the config. "Required" marks the ones the app cannot run without.

## How the secrets reach the server

1. `make deploy` runs `make kamal-secrets-setup` before deploying, which writes `.kamal/secrets`. The file holds commands, not values: it tells Kamal to fetch the names above from Doppler.
2. `kamal deploy` evaluates that file, logs in to the registry with `KAMAL_REGISTRY_PASSWORD`, and passes the names listed under `env.secret` in `config/deploy.yml` to the container.
3. The deploy script removes `.kamal/secrets` when it finishes.

`.kamal/secrets` is ignored by git. `.kamal/secrets.example` shows its shape.

## Other access you need

- **Doppler**: `doppler login`, with access to the `costar` project
- **SSH**: access to the server as the deploy user, using the host alias and port in `config/deploy.yml`
- **Docker**: running locally, to build the image

## Verifying

```bash
# Every name Kamal will ask for is present
doppler secrets --project costar --config prd --only-names

# The registry token works
doppler secrets get KAMAL_REGISTRY_PASSWORD --project costar --config prd --plain \
  | docker login ghcr.io -u <registry-username> --password-stdin

# The server is reachable
bundle exec kamal server exec "whoami"
```

## Troubleshooting

### Registry login is denied

The token in `KAMAL_REGISTRY_PASSWORD` is missing a scope or has expired. Create a new one with `read:packages` and `write:packages` and update it in Doppler. If the token is valid but Kamal's own login still fails, see [docs/notes/DEPLOYMENT_LOCAL_NOTES.md](docs/notes/DEPLOYMENT_LOCAL_NOTES.md).

### The app starts but a setting is missing

A name must be in two places: in the Doppler `prd` config, and under `env.secret` in `config/deploy.yml` (and in the list `make kamal-secrets-setup` fetches). `make deploy-env` lists the names the container received (never the values).

## Rotating a secret

Update the value in Doppler, then run `make deploy FORCE=1`. `FORCE=1` is needed because `make deploy` otherwise skips a commit that is already live. The deployment replaces the copy on the server.

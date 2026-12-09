# Local Deployment Notes

Deployments are run by hand from a development machine (`make deploy`). This note covers one known problem with that.

## Known issue: registry login through Kamal is denied

`make deploy` can fail at Kamal's `docker login` step with:

```
Error response from daemon: Get "https://ghcr.io/v2/": denied: denied
```

even though the token is valid and `docker login --password-stdin` succeeds. Kamal passes the password with `docker login -p`, which some Docker daemon configurations reject.

## Workaround

This workaround has not been verified against the current Kamal version. Kamal runs its own registry login during `kamal build push`, so if that login is the step that fails, the commands below fail at the same point; in that case deploy from a machine where Kamal's login succeeds.

Log in yourself first, then run Kamal directly:

```bash
doppler secrets get KAMAL_REGISTRY_PASSWORD --project costar --config prd --plain \
  | docker login ghcr.io -u <registry-username> --password-stdin

make kamal-secrets-setup
bundle exec kamal build push
bundle exec kamal deploy
```

## Token check in the deploy script

Before deploying, `scripts/deploy.sh` checks that the registry token exists in Doppler and can log in to the registry. If that check fails, it prints how to create and store a new token.

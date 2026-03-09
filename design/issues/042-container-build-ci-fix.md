# Design Issue #042: Container Build CI — Docker-in-Docker Fix

**SPDX-License-Identifier**: GPL-3.0-only
**Status**: Resolved
**Priority**: High (release blocker)
**Version**: Pre-v1.0.0 (must be resolved before community release)
**Related**: #041 (Installation & Packaging), #037 (Generated CI Pipelines)

## Problem Statement

The `build:container` CI job has been failing on **every main branch pipeline**
since at least pipeline #5419. The job uses Docker-in-Docker (DinD) to build
the container image from the project's Dockerfile, but the Docker daemon is
unreachable inside the CI runner:

```
$ docker build -t $CI_REGISTRY_IMAGE:$CI_COMMIT_SHORT_SHA .
ERROR: Cannot connect to the Docker daemon at tcp://docker:2375. Is the docker daemon running?
```

This also means the `release:container` job (which publishes tagged images to
the GitLab Container Registry) will fail identically. No container image has
ever been published for this project.

### Impact

- **Every main pipeline reports "failed"**, even when all code-related jobs
  pass. This erodes confidence in the CI status badge.
- **No container image is available** for users who want to deploy via Docker
  or Podman (documented in `docs/install-docker.md`).
- **Release pipeline will fail** when we tag v1.0.0 — the `release:container`
  job uses the same DinD pattern.

### Failure History

| Pipeline | Branch | `build:container` | All Other Jobs |
|----------|--------|--------------------|----------------|
| #5518 | main | **failed** | 16/16 success |
| #5487 | main | **failed** | — |
| #5480 | main | **failed** | — |
| #5439 | main | **failed** | — |
| #5419 | main | **failed** | — |

## Root Cause Analysis

The CI job in `.gitlab-ci-files/build/container.yml` declares:

```yaml
build:container:
  stage: build
  image: docker:24
  services:
    - docker:24-dind
  extends:
    - .resource_limits_large
  variables:
    DOCKER_BUILDKIT: 1
  script:
    - docker build -t $CI_REGISTRY_IMAGE:$CI_COMMIT_SHORT_SHA .
```

The runner tagged `docker` does not support Docker-in-Docker service containers.
Possible causes (to investigate in order of likelihood):

1. **Runner executor type**: The runner (`gitlab-ci-runner-03`) may use the
   `docker` executor without privileged mode. DinD requires `privileged: true`
   in the runner's `config.toml`.
2. **Missing `DOCKER_HOST` variable**: The job does not explicitly set
   `DOCKER_HOST=tcp://docker:2375`. While this is usually automatic when a
   `docker:dind` service is declared, some runner configurations require it.
3. **TLS mismatch**: The global `.default_resources` template sets
   `DOCKER_TLS_CERTDIR: ""` (disable TLS), but `build:container` extends
   `.resource_limits_large` which does **not** inherit `.default_resources`.
   If the DinD service starts with TLS enabled (port 2376) while the client
   connects to port 2375 (no TLS), the connection will be refused.
4. **Network isolation**: `FF_NETWORK_PER_BUILD: "true"` is set in
   `.default_resources` but again not inherited by `build:container`. This
   feature flag ensures the DinD service and the job share a network.

## Proposed Fix

### Option A: Fix DinD Configuration (Preferred)

Add the required variables and ensure the runner supports privileged mode:

```yaml
build:container:
  stage: build
  image: docker:24
  services:
    - docker:24-dind
  extends:
    - .resource_limits_large
  variables:
    DOCKER_BUILDKIT: 1
    DOCKER_HOST: tcp://docker:2375
    DOCKER_TLS_CERTDIR: ""
    DOCKER_DRIVER: overlay2
  script:
    - docker build -t $CI_REGISTRY_IMAGE:$CI_COMMIT_SHORT_SHA .
    - docker tag $CI_REGISTRY_IMAGE:$CI_COMMIT_SHORT_SHA $CI_REGISTRY_IMAGE:latest
    - |
      echo "Built container image:"
      docker images | grep $CI_REGISTRY_IMAGE
  rules:
    - if: $CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH
    - if: $CI_COMMIT_TAG
```

**Runner requirement**: The runner must be configured with `privileged = true`
in its `config.toml` (`[[runners.docker]]` section). Verify with:

```bash
sudo grep -A5 '\[runners.docker\]' /etc/gitlab-runner/config.toml
```

If `privileged` is `false` or missing, update it:

```toml
[runners.docker]
  privileged = true
```

And restart the runner: `sudo systemctl restart gitlab-runner`.

### Option B: Use Kaniko (No Privileged Mode Required)

If enabling privileged mode is not acceptable, switch to Kaniko for
rootless container builds:

```yaml
build:container:
  stage: build
  image:
    name: gcr.io/kaniko-project/executor:v1.23.2-debug
    entrypoint: [""]
  extends:
    - .resource_limits_large
  script:
    - /kaniko/executor
      --context $CI_PROJECT_DIR
      --dockerfile $CI_PROJECT_DIR/Dockerfile
      --destination $CI_REGISTRY_IMAGE:$CI_COMMIT_SHORT_SHA
      --no-push
  rules:
    - if: $CI_COMMIT_BRANCH == $CI_DEFAULT_BRANCH
    - if: $CI_COMMIT_TAG
```

**Trade-off**: Kaniko does not support all Dockerfile features (e.g., heredoc
COPY used in our Dockerfile line 71). The Dockerfile may need adjustment.

### Option C: Allow Failure Until Fixed

As a temporary measure, mark the job as `allow_failure: true` so the pipeline
reports success when all other jobs pass:

```yaml
build:container:
  allow_failure: true
  # ... rest unchanged
```

This unblocks development but does **not** fix the underlying issue. The
container build must work before release.

## Same Fix Needed for `release:container`

The release job at `.gitlab-ci-files/release/container.yml` uses the identical
DinD pattern and will fail for the same reasons. Apply the same fix to both
jobs simultaneously.

## Verification Checklist

- [ ] Runner `gitlab-ci-runner-03` supports privileged mode (or Kaniko selected)
- [ ] `build:container` job passes on a main branch pipeline
- [ ] `release:container` job passes on a test tag
- [ ] Container image is accessible from the GitLab Container Registry
- [ ] `docker pull` + `docker run` works with the published image
- [ ] `docs/install-docker.md` references the correct registry URL

## Action Items

1. **Investigate runner configuration** — check `config.toml` on
   `gitlab-ci-runner-03` for `privileged` setting
2. **Choose fix option** (A, B, or C-then-A)
3. **Apply fix** to both `build/container.yml` and `release/container.yml`
4. **Test** by pushing to main and verifying the pipeline
5. **Publish** first container image to the GitLab Container Registry

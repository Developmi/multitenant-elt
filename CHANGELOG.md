# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Changed

- **Deployment pins**: The production compose file, the nightly unit and the deployment docs now point to the signed `v2.2.3` image (signature and SBOM attestation verified).

## [2.2.3] - 2026-12-22

### Fixed

- **Documentation accuracy**: Removed the ClickHouse destination from the advertised stack (it is roadmap-only) and stopped presenting Pydantic as a project contract; it is only a transitive dependency of dbt Core. Client contracts are validated in plain Python (`client_config.py`).
- **Systemd unit**: The nightly service pinned the stale `v2.1.0` image; it now matches `deploy/compose.prod.yaml`.
- **Tests**: The TikTok wizard tests no longer read locally stored credentials, so they cannot block on a real OAuth callback server.

### Added

- **Failure notification**: `multitenant-elt-failure.service` is triggered through `OnFailure=` and logs a `crit` journal entry that points to the pipeline-failure runbook.

### Security

- **orjson CVEs (`CVE-2026-120506`, `CVE-2026-111182`)**: orjson is a transitive dependency of dlt with no fixed release (3.13.0 is affected). The image now sets `DLT_USE_JSON=simplejson`, so dlt never imports orjson at runtime; both findings are accepted until 2027-01-19 and the behavior is pinned by tests.
- **glibc `CVE-2026-146838`**: accepted until 2027-01-19; it only triggers with the CP1255 charset (`yi_US` locale), which the base image does not ship.
- **Accepted upstream findings until 2027-01-19**: 32 CVEs in the `postgres:16-alpine` (`gosu` built with Go 1.24.6, `busybox`) and Metabase (`busybox`) compose images, with no patched upstream rebuild yet. Each exception records why the vulnerable code is unreachable, including `CVE-2025-68121` (no `crypto/tls` usage in `gosu`).

- **Debian exceptions extended to 2027-01-19**: 11 unfixed Debian 13.8 findings in `python:3.12-slim` remain without a patched package; the two OpenSSL entries (`CVE-2026-107494`, `CVE-2026-124709`) no longer match the image and were removed.

### Changed

- **Dependencies**: `dbt-postgres` and `requests` are now exact pins, matching the locked versions.
- **Deployment pins**: The production compose file and the nightly unit now use the signed `v2.2.2` image (signature verified against the build workflow identity); `postgres:16-alpine` and Metabase (`v0.65.10`) moved to newer digests that remove the fixable Alpine findings.

## [2.2.2] - 2026-12-20

### Security

- **Base Image Digest Bump (`Dockerfile`)**: Updated `python:3.12-slim` to `sha256:d348349087e79cfc52b4a3eda389c62ff9cee8f71f01cafb9e0f4e3e7eb70c14` (resolving Debian 13.8 `CVE-2026-124851`, `CVE-2026-136270`, and `CVE-2026-150246`) and removed the temporary `apt-get install libzstd1` workaround.
- **H12 Accepted-Risk Exceptions (`.trivyignore.yaml`)**: Added scoped `amd64` + `arm64` entries for 4 unfixed upstream Debian 13.8 CVEs (`dpkg` `CVE-2026-91094` and `libsqlite3-0` `CVE-2026-119586`, `CVE-2026-154739`, `CVE-2026-154740`) expiring `2027-01-19`.

### Changed

- **Production Deploy Pin & Documentation**: Updated `deploy/compose.prod.yaml` to verified `v2.2.1` digest, reconciled `SECURITY.md` with current CVEs and the 17 active H12 entries, replaced removed `make quality` references with `make check` / `make release-ready`, documented standalone vs repo-checkout `.env` resolution in `deploy/README.md`, and aligned `.gitignore` by allowing public certificates (`*.crt`).

## [2.2.1] - 2026-12-02

### Security

- **Consumer Image Verification (`deploy/run.sh`)**: Added fail-closed `cosign verify` pre-flight (certificate identity regexp on `.github/workflows/build.yml` and OIDC issuer `https://token.actions.githubusercontent.com`) before running the production container.
- **Container Digest Updates**: Bumped `services/metabase/compose.yaml` to `metabase/metabase:v0.65.8@sha256:6ae46d8f7719fd38098cdd79183ded16efe364a74b877dbccad4557396cb32a4` (eliminating 8 CRITICAL CVEs) and pinned `postgres:16-alpine` by `@sha256:` digest in `tests/docker/wipe-sim/compose.yaml`.

### Changed

- **Documentation & Release Alignment**: Updated `Dockerfile`, `README.md`, `deploy/README.md`, and `docs/production-deployment.md` to reference `.github/workflows/build.yml` and `v2.2.1`.

## [2.2.0] - 2026-11-29

### Added

- **Standalone Hardened Deployment Bundle (`deploy/`)**: Added `deploy/compose.prod.yaml`, `deploy/init.sql`, `deploy/run.sh`, and `deploy/systemd/multitenant-elt.{service,timer}` for ephemeral bare-metal and VPS execution without cloning the repository.
- **Deterministic Make Toolchain**: Aligned `Makefile`, `tools/versions.mk`, and `tools/install.sh` with pinned, SHA-256 verified binaries (`trivy`, `cosign`, `syft`, `rekor-cli`, `vexctl`, `jq`, `yq`, `shellcheck`, `actionlint`, `zizmor`, `hadolint`, `uv`) and added `lint-shell`, `check-dockerignore`, `check-exceptions`, `scan-fs`, `scan-config`, `scan-base`, `scan-image`, and `tools-outdated`.

### Security

- **Supply Chain & Dependency Remediation**: Upgraded `opentelemetry-api` (`1.45.2`) and `setuptools` (`84.2.1`) in `uv.lock` (`uv audit` clean with 0 CVEs), patched `libzstd1` (`CVE-2026-124851`) on `python:3.12-slim` (Debian 13.8), and added H12-compliant `.trivyignore.yaml` for 13 unfixed upstream Debian 13.8 OS CVEs (`amd64` + `arm64`).
- **CI/CD Pipeline Hardening**: Refactored workflows to `lint.yml`, `test.yml`, and `build.yml` on `ubuntu-24.04` with 40-char SHA-pinned actions, push-only SARIF uploads, digest-only GHCR publishing before `scan-image`, CycloneDX SBOM attestation, and post-push `cosign verify` / `cosign verify-attestation`.
- **Container & Compose Hardening**: Enforced single-root `.env` resolution, `read_only: true` with `tmpfs` (`noexec,nosuid,nodev`), `@sha256:` digest pins, and OCI `licenses`/`version`/`authors` labels.

### Changed

- **Documentation & Hygiene**: Reconciled `README.md` dynamic `shields.io` badges, verified test (`548 passed, 1 skipped`) and dbt model (`28` staging / `36` total) counts, single-root `.env` setup instructions, and `.gitignore` exclusions.

## [2.1.0] - 2026-11-24

### Added

- **TikTok Organic OAuth v2 Renewal Wizard**: Interactive CLI command (`multitenant-elt auth tiktok` and `make auth-tiktok`) supporting TikTok Organic API v2 with RFC 7636 PKCE (`code_challenge` / `code_verifier`), RFC 8252 loopback redirect server, CSRF `state` verification, and `--no-browser` headless support for remote SSH terminals.
- **Centralized Secrets Store (`src/agency_analytics/secrets_store.py`)**: Unified secret updater enforcing POSIX `0600` file permissions (`enforce_file_permissions`), atomic file replacement, and NIST SP 800-63B / CWE-532 secret masking across stdout and logs.
- **TikTok Refresh Token Rotation (RTR)**: Immediate disk persistence of rotated refresh tokens in `src/connectors/run_tiktok_organic.py` with `0600` permissions, complying with TikTok's mandatory RTR policy (effective Dec 1, 2026).
- **Headless Test Suite Hardening**: Added global autouse fixture `prevent_webbrowser_open` in `tests/conftest.py` ensuring automated test runs in CI/CD and developer environments never open GUI browser windows.
- **Test Suite Coverage Expansion**: Elevated total automated test suite to **548 tests (547 passed, 1 skipped)** with **96% global code coverage** across all modules and 100% coverage on `tiktok_auth.py`.

### Security

- **OAuth Wizard Hardening**: Migrated Meta (`meta_auth.py`) and Google (`google_auth.py`) wizards to `secrets_store.py`, ensuring all updated `.env` files are restricted to POSIX `0600` (`-rw-------`).
- **CSRF State Validation**: Added cryptographic `state` parameter verification to Google and TikTok loopback redirect handlers, preventing authorization code injection attacks.

## [2.0.0] - 2026-11-05

### Breaking Changes

- **Native Python Pipeline Orchestrator**: Migrated end-to-end pipeline orchestration from a 356-line bash script to a native Python engine (`multitenant-elt pipeline` / `src/agency_analytics/pipeline_runner.py`). `scripts/pipeline.sh` has been converted into a slim 30-line host wrapper. Eliminates 40+ container spawns per client, bash YAML parsing, and SQL string interpolation in favor of safe parameterized database records (`%s`), native PyYAML loading, and dynamic plan execution.
- **Sunset Google Ads Developer Token**: Completely removed all references to `developer_token` / `GOOGLE_ADS_DEVELOPER_TOKEN` across code, schemas, and documentation following Google Ads API developer token deprecation. Authorization is now bound directly to Google Cloud projects and OAuth 2.0 consent.
- **Diagnostic Tool Relocation**: Relocated the 713-line standalone CLI probe from `src/agency_analytics/ig_probe.py` to `tools/diagnostics/ig_probe.py` to decouple developer diagnostics from core pipeline runtime imports. A 19-line backward compatibility module is retained at `src/agency_analytics/ig_probe.py`.

### Added

- **Centralized Resilient HTTP Client (`src/agency_analytics/http_client.py`)**: Unified Meta Graph API client with exponential backoff on HTTP 429 and Meta rate limit error codes (4, 17, 80000, 80004, 613), with fast-fail on token expiration (code 190).
- **Unified Google OAuth Renewal Wizard**: Added `multitenant-elt auth google` CLI command and `make auth-google` target to obtain and store permanent OAuth refresh tokens for all Google integrations (Google Ads, GA4, GTM, and YouTube). Supports both global agency credentials (via MCC / manager permissions) and client-isolated credentials (`_CLIENT` suffix).
- **Automated Token Management**: Added `GoogleTokenManager` with automatic caching, proactive refresh before expiry, and automatic token invalidation and refresh on HTTP 401 Unauthorized responses across Google Ads, GTM, and YouTube connectors. Includes `.credentials` property returning official `google.oauth2.credentials.Credentials`.
- **Pipeline Test Suite Expansion**: Expanded automated unit and integration tests to 504 passing tests (505 total, 1 skipped) with global test coverage reaching 94% (all modules $\ge 85\%$).

### Changed

- **Hierarchical Credential Resolution**: Google connectors now look up client-specific OAuth refresh keys first (`GOOGLE_OAUTH_*_{CLIENT}`), then fall back to global agency keys (`GOOGLE_OAUTH_*`), and finally legacy connector-specific variables for backwards compatibility.
- **Dynamic Connector Execution**: Replaced hardcoded bash execution blocks with dynamic connector discovery driven by `pipeline_plan.py`.

## [1.3.0] - 2026-11-04

### Added

- **Meta Graph API Token Renewal Wizard**: Interactive CLI command (`multitenant-elt auth meta` and `make auth-meta`) to inspect short-lived user tokens, exchange them for 60-day long-lived user tokens, discover managed Facebook Pages and linked Instagram Business Accounts, and obtain never-expiring Page Access Tokens.
- **Client Configuration Ingestion**: Optional automated `.env` update utility storing generated tokens for specific clients (`META_ACCESS_TOKEN_{CLIENT}`, `FACEBOOK_ACCESS_TOKEN_{CLIENT}`, `INSTAGRAM_ACCESS_TOKEN_{CLIENT}`).
- **Deterministic Pre-flight Gate**: Added `release-ready` target in `Makefile` combining all code linters (`lint-all`), full unit test suite (`test`), and filesystem vulnerability scan (`test-security`).

### Security

- **Supply Chain Remediation**: Upgraded `certifi` (`2026.10.23`), `gitpython` (`3.2.1`), and `msgpack` (`1.2.4`) in `uv.lock`, mitigating 1 CRITICAL (GHSA-6q48-6c7w-9gw2) and 6 HIGH CVEs (CVE-2026-114145, CVE-2026-114613).
- **Container Base Hardening**: Bumped `python:3.12-slim` base image digest to `b18b261e1b49...` resolving Debian 13.7 CVE-2026-109518 (`apt`/`libapt-pkg7.0`).
- **Environment Topology Hardening**: Pruned redundant `.env.example` files across subdirectories (`services/db/`, `services/metabase/`, `services/pipeline/`), strictly enforcing the root `.env.example` as the canonical configuration Single Source of Truth.

### Fixed

- **CI Enforcement**: Removed path filter on `docker-build-scan-sign.yml` to guarantee the required status check runs on every pull request.
- **Facebook Feed Extraction**: Reduced page post batch fetch limit from 50 to 25 items in `src/connectors/run_facebook.py` to prevent Meta Graph API query complexity 500 errors.

## [1.2.0] - 2026-10-17

### Added

- **Production Autonomy & CLI**: Added `multitenant-elt` binary script entrypoint, standalone in-container entrypoint (`scripts/docker-entrypoint.sh`), and dedicated operational orchestrator (`scripts/prod.sh`) without `make` dependency.
- **Cryptographic Developer Tooling**: Implemented `tools/install.sh` and `tools/versions.mk` for SHA256-verified offline binaries (`actionlint`, `hadolint`, `trivy`), with `make tools`, `make doctor`, and local vulnerability gate `make test-security`.
- **Quality & Security Gates**: Added `yamllint` and `zizmor` to `dependency-groups.dev` and unified `make quality` (`lint-all` + `test`).
- **SRE & Production Documentation**: Authored operational runbooks (`pipeline-failure.md`, `container-unhealthy.md`), `DEVELOPMENT.md`, and `docs/production-deployment.md`.
- **Configuration SSOT**: Centralized environment plane in root `.env` with relative pathing across Compose services and eliminated fragmented `.env` sprawl.

### Security

- Dependency upgrades: Updated `urllib3` to `2.8.0` in `uv.lock` resolving CVE-2026-97687 and CVE-2026-97689.
- Replaced non-pinned `pip install` in `run_ga4.py` with `uv add`.
- Hardened `.gitignore` to prevent credential leakage (`.env.*`, `.env.backup*`, `tools/bin/`).

## [1.1.2] - 2026-09-22

### Fixed

- CI: Disable SBOM release asset upload and harden rollback version deletion syntax in `docker-build-scan-sign.yml`.
- Pinned and verified CodeQL upload-sarif action comment references.

## [1.1.1] - 2026-09-19

### Security

- Docker: Pinned `python:3.12-slim` base digest in `Dockerfile` to eliminate upstream Debian CVEs.

## [1.1.0] - 2026-09-07

### Added

- Organic daily marts for Instagram and TikTok profiles, including history tables for insights and follower counts.
- History table archiver for raw-tenant schemas with nullable column hints.
- Pipeline script support for organic marts and dynamic dbt execution planning.

## [1.0.0] - 2026-07-22

### Added

- **10 data connectors** for digital marketing platforms:
  - Ads: Meta Ads, TikTok Ads, Google Ads
  - Organic/Social: Facebook Pages, Instagram Business, TikTok Organic, YouTube Data, Pinterest
  - Analytics: GA4, GTM
- **dbt transformation layer**: 24 staging models, 1 intermediate (`int_unified_spend`), 2 marts (`campaign_performance`, `ad_spend_summary`)
- **Multi-tenant architecture** with per-client schemas and YAML-based client configuration
- **PostgreSQL 16** as the data warehouse
- **Metabase** dashboards with read-only access
- **Pipeline orchestration** via `pipeline.sh` with health checks, Telegram alerts, and per-client loops
- **CLI** (`python main.py`) with `pipeline`, `dlt`, and `dbt` commands
- **92 tests** across all connectors (mock-based, no live API calls)
- **Quality gate**: ruff linting, mypy type checking, pytest
- **Docker Compose** setup for all services (database, pipeline, Metabase)
- **Multi-tenant dbt macros**: `generate_schema_name` and `get_client_sources`
- **`.env.example`** with all required environment variables documented

### Fixed

- All connector tokens read from YAML `token_env` (no hardcoded env vars)
- Google Ads: split `developer_token` (shared) from `access_token` (per-client)
- Volume mount paths corrected for Docker Compose
- dbt `profiles.yml` created for pipeline
- Client YAML files include all 10 connectors (organic ones default to `enabled: false`)
- ISO 8601 duration parsing for YouTube
- GA4 OAuth tokens refreshed per-resource
- Exponential backoff for rate limits across all connectors

### Security

- Postgres bound to `127.0.0.1` only
- Metabase uses read-only database user
- Docker network isolation between services
- `.gitignore` blocks `.env`, `pgdata/`, and all credential-bearing files

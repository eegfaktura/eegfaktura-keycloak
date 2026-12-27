# Changelog

All notable changes to **eegfaktura-keycloak (Keycloak image for eegfaktura)** are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/), and
versioning follows the deployment release tags. Detailed diffs stay in the `git log`;
this changelog highlights the changes relevant for overview and operations.

Changes that are merged but not released yet are in `changelog.d/` (one file per pull request, see its
README); the release moves them here.

## [Unreleased]

## [1.0.5] – 2026-12-27

### Added
- **Revoking a consent is recorded** (konzepte#43, E16): the realm now stores the event `REVOKE_GRANT` (detail
  `revoked_client`) when a person removes an application's access in the account console. Together with the
  `LOGIN` event (detail `consent=consent_granted`) and the admin event for a revocation by an admin, Keycloak now
  records both granting and revoking the consent for a registered provider, which documents the community's
  instruction to VFEEG. Kept 90 days like all events. The running instances get the event type by kcadm (see the PR).

### Changed
- **CI: the security scan restores the sbt cache** (shared `security-scan.yml`, synced from eegfaktura-testbench). Its
  "Build dependencies" job started sbt without a cache and fetched sbt and the build's plugins from Maven Central on every
  run (HTTP 429 in eda-xp on 2026-12-06); it now restores the repository's sbt cache, read only. The m2 cache key also
  follows `project/build.properties` and `project/*.scala` (W-261028-mm7). Without `build.sbt` nothing changes.
- **CI: the security scan also runs for a commit that changes only the CHANGELOG** (shared `security-scan.yml`).
  Such a commit skipped the whole scan, the secret scan included, and the next push's range starts after it; release
  commits still build no image (`rolling-release.yml`). The scan results kept for the CI report now carry the line numbers
  of misconfigurations (W-261207-mm2) and no scan metadata; the secrets summary names the range step's outcome.
- Dependabot (Docker base images): no more major updates (legacy system, replaced by v3 in the medium term; majors
  only for security reasons, decision 23.10.2026), patch and minor updates come in one weekly grouped PR, new versions
  only after a 7-day cooldown. Security updates for the language ecosystems are unaffected.
- **Realm config: the api client `at.ourproject.vfeeg.api` gets the group mapper** (`Group Mappers`,
  `oidc-group-membership-mapper`, claim `access_groups`, full path, ID/access/userinfo/introspection token).
  Production already has it (set by hand on 2026-10-27); this aligns realm-as-code, so dev and fresh installs
  keep their API users. Needed by eegfaktura-energystore#101 (`/query` for `/EEG_ADMIN` and `/EEG_OWNER` only).
- **CI: no image build for a commit that only changes `CHANGELOG.md`** (platform#239): pushes and pull requests whose
  only change is the CHANGELOG, such as the release PR, skip the image build and the checks (PR checks, security
  scan, Snyk Code; the weekly schedules still run). Tag pushes still build. A release promotes
  the image of the last commit before the release PR; it has the same content.
- **CHANGELOG entries as one file per pull request in `changelog.d/`** (decided 2026-12-14): pull requests no longer
  conflict at `[Unreleased]`; the release folds the files into this CHANGELOG (format in `changelog.d/README.md`). CI
  skips commits that change only `CHANGELOG.md` and `changelog.d/` (release pull requests), as before for
  `CHANGELOG.md` alone.
- **SCIM API switched off** (`KC_FEATURES_DISABLED=scim-api`, build option in both image stages): Keycloak 26.8 enables
  it by default; eegfaktura does not use it. Checked locally: `SCIM_API` listed as disabled, the SCIM endpoint answers
  404, login unchanged.

### Fixed
- **Login theme: error pages without a client context answered 500** (261005-ca6): `template.ftl` read
  `client.description` without guarding `client`; e.g. the reset-credentials page opened without a login session
  now shows the error page instead of a server error.
- **CI also pushes the image with the tag `sha-<short commit>`** (platform#206), like the other components. The preview and
  feature-environment deployments pin exactly this tag; it did not exist, so they could not pull the image.

### Security
- **CI: the release workflow pins its actions by commit SHA** (eegfaktura-dev tracking W-261028-mm6). `rolling-release.yml`
  builds and pushes the shipped image, but used floating tags (`@v4`, `@v3`, …); a moved tag ran in the job that holds
  the push credentials. Now every action is pinned to a commit, the same SHAs `pr-checks.yml` and `security-scan.yml` already
  use where the action is the same, otherwise the commit the floating tag pointed to on 2026-10-28.
- **Keycloak base image `quay.io/keycloak/keycloak:26.7.5` → `26.8.4-0`** (release and image 2026-12-21, fixed build tag: `26.8.4`
  itself moves with each rebuild): security fixes
  of 26.8.0–26.8.4 that the 26.7 line does not get (security relevant — the open item is tracked privately). Checked
  locally as an upgrade of a 26.7.5 database: migration runs, `admin-cli` gets the new `kc-admin-api` scope (Admin
  API audience check since 26.8.2), the service account of `admin-cli` still reaches the Admin API (admin-backend),
  login page and consent dialog render in the `eegfaktura-ui` theme, the consent is stored and logged, and
  keycloak-config-cli 6.4.0-26.0.5 applies the realm again. Realm file unchanged.

## [1.0.4] – 2026-10-28

### Security
- Keycloak base image `quay.io/keycloak/keycloak:26.7.4` → `26.7.5` (release and image 2026-09-30): Keycloak
  security fixes of 26.7.5 and the libraries bcprov 1.86, netty-handler 4.1.138, freemarker 2.3.35 and
  jackson 2.21.7. Image scan (Trivy 0.75.0): 5 CRITICAL / 22 HIGH → 1 CRITICAL / 10 HIGH (the rest is in the
  UBI base and in guava/mssql-jdbc). Realm file and theme unchanged; breaking changes of 26.7.5 (client policy
  source groups by full path, disabled clients not in `aud`) do not touch `realm/EEGFaktura.yaml`.

## [1.0.3] – 2026-10-21

### Added
- CI: `pr-checks.yml` on every pull request: the realm files parse (unit); the image builds,
  starts against PostgreSQL and keycloak-config-cli applies the realm (full).
- CI: `security-scan.yml` on every pull request, on pushes to the default branch and weekly:
  leaked secrets in the new commits (Gitleaks, Trivy), vulnerable dependencies (Trivy,
  OSV-Scanner) and misconfigurations (Trivy). For now the dependency and misconfiguration
  findings are only reported (`SCAN_FAIL_ON: none`) and do not block; leaked secrets fail.
- CI: every run keeps its scan and test results as artifacts for 30 days (`scan-*`,
  `test-results-<job>`, `known-errors-<job>`) for a CI report collector; the secret scan keeps
  outcomes and counts only.
- CI builds `env/**` branches and deploys the resulting image into the matching feature
  environment (ADR-0008): a push to `env/<name>` pins this service in namespace `env-<name>`
  to that branch's `sha-…` image. Previously only the default branch, tags and `preview/**`
  produced an image at all. The environment itself is still provisioned manually.

### Changed
- Realm config (`realm/EEGFaktura.yaml`): user profile with `unmanagedAttributePolicy: ADMIN_EDIT`
  (only admins see and set `tenant`; without it a new realm drops `tenant` even when an admin sets
  it), brute-force protection (temporary lockout after 10 failures, up to 15 min) and events
  (login/logout, password, profile and credential changes, lockouts; admin events without
  content; 90 days each). Applies to Keycloaks set up from this config. The running instances were
  not set up from it: the same settings were set there via kcadm
  on 2026-10-17.

### Fixed
- Realm config could not be applied: config-cli substitutes `$(env:…)` in comments too and
  aborted on the placeholder in the header comment. `apply-job.yaml` referenced a config-cli image
  tag that does not exist (`6.4.0-26.0.4` → `6.4.0-26.0.5`).
- `apply-job.yaml` now also sets `IMPORT_MANAGED_COMPONENT=no-delete`, so an apply never deletes
  undeclared components such as key providers.
- Image: removed the hostname/proxy v1 variables (`KC_HOSTNAME_PATH=/auth`, `KC_HOSTNAME_STRICT_HTTPS`,
  `KC_HOSTNAME_STRICT_BACKCHANNEL`, `KC_PROXY=edge`, `PROXY_ADDRESS_FORWARDING`). Keycloak 26 ignores
  them and only logged the "Hostname v1 options … still in use" warning: no `/auth` path, no
  forwarded headers trusted. No behaviour change (Keycloak 26 already ignored them); prod, pilot, dev and `compose.production.yaml` set
  `KC_PROXY_HEADERS` themselves. CI (`pr-checks.yml`) no longer clears them, so it tests the image
  default.
- Image labels: they sat in the builder stage and never reached the image; now in the final stage,
  with `base.name` on the actual base (26.7.4) and `image.source` on this repository instead of
  eegfaktura-web. The fixed `version` labels ("0.1.0") are gone; the release workflow sets
  `org.opencontainers.image.version`. `FROM … AS` in upper case (BuildKit `FromAsCasing`).
- Image: `USER 1000` set explicitly in the final stage (Trivy DS-0002). The base image already ran
  as uid 1000, so the runtime user is unchanged.

## [1.0.2] – 2026-09-07

### Security
- **Keycloak 26.4.7 → 26.7.3**, schließt **CVE-2026-18963** / GHSA-4gv3-mc9p-5wqc
  (CVSS 9.1): ein unauthentifizierter Angreifer konnte den Passwort-Reset für einen
  beliebigen Benutzer erzwingen, ohne den E-Mail-Bestätigungslink zu benötigen, und direkt
  neue Credentials setzen — vollständige Kontoübernahme, auch von EEG_ADMIN-Konten.
  Unser Keycloak ist öffentlich erreichbar, der Befund war damit real und nicht theoretisch.

  **Warum drei Minor-Versionen:** Das Advisory nennt 26.4.15 als Fix — diese Version gibt es
  nur im Red-Hat-Build. Upstream (`quay.io/keycloak/keycloak`) endet die 26.4-Linie bei
  genau unserer 26.4.7 und die 26.6-Linie bei 26.6.4, während das Advisory dort 26.6.6
  verlangt. **26.7.2 ist die niedrigste upstream verfügbare gefixte Version**, 26.7.3 die
  aktuelle.

  **Zwischenlösung, die vorausging:** `resetPasswordAllowed=false` im Prod-Realm
  (02.09.2026), extern verifiziert über `GET /login-actions/reset-credentials` →
  HTTP 400 „Reset Credential not allowed". Nach dem Upgrade sollte die Funktion wieder
  eingeschaltet werden — sie ist nur als Notnagel aus.

### Added
- **Realm-Config-as-Code (ADR-0009):** deklarative Realm-Definition `realm/EEGFaktura.yaml`
  (keycloak-config-cli) als versionierte Quelle der Wahrheit + Referenz-Apply-Job
  `realm/apply-job.yaml` + `realm/README.md`. Ersetzt (als operative Quelle) den
  Compose-`realm-export.json`-Import und den imperativen `bootstrap-realm.sh`; KC startet leer,
  config-cli legt den Realm create+update an, `managed: no-delete`, Env-Hosts via `$(env:VAR)`.
  **Erst-Cut** — vor Merge/Nutzung gegen einen echten Apply verifizieren (`verify-realm.sh` 6/6).
  Bewusst offen: `admin-cli`-Built-in, Client-Secrets, Test-User in-Config-vs-Seed (siehe README).

### Changed
- CI: Preview-Deployments (ADR-0007) — Push auf `preview/**` baut+deployt on-demand in die Dev-Zone (sha-pinned, kein `:latest`), Auto-Reset bei Branch-Delete.

## [1.0.1] – 2026-06-29

### Fixed
- Restore the custom `eegfaktura-ui` login theme that was baked into the previous prod image but missing from the source-built image, so the login screen shows the eegfaktura branding again instead of the default Keycloak theme. The realm already references `loginTheme=eegfaktura-ui`.

## [1.0.0] – 2026-06-28

Part of the unified source-build cutover of the eegfaktura suite.

### Changed
- Docker: split ENTRYPOINT/CMD, pinned Keycloak `26.4.7`. (#2)
- CI: dispatch-deploy bridge for platform auto-rollout; push to the registry's
  development tier (ADR-0005). (#3, #4)

## Earlier releases

Shipped as image tags `v0.2.0` and `v0.3.0` before the 1.0.0 cutover.

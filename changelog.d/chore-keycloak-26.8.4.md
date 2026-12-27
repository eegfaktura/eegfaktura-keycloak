### Security
- **Keycloak base image `quay.io/keycloak/keycloak:26.7.5` → `26.8.4-0`** (release and image 2026-12-21, fixed build tag: `26.8.4`
  itself moves with each rebuild): security fixes
  of 26.8.0–26.8.4 that the 26.7 line does not get (security relevant — the open item is tracked privately). Checked
  locally as an upgrade of a 26.7.5 database: migration runs, `admin-cli` gets the new `kc-admin-api` scope (Admin
  API audience check since 26.8.2), the service account of `admin-cli` still reaches the Admin API (admin-backend),
  login page and consent dialog render in the `eegfaktura-ui` theme, the consent is stored and logged, and
  keycloak-config-cli 6.4.0-26.0.5 applies the realm again. Realm file unchanged.

### Fixed
- **Login theme: error pages without a client context answered 500** (261005-ca6): `template.ftl` read
  `client.description` without guarding `client`; e.g. the reset-credentials page opened without a login session
  now shows the error page instead of a server error.

### Changed
- **SCIM API switched off** (`KC_FEATURES_DISABLED=scim-api`, build option in both image stages): Keycloak 26.8 enables
  it by default; eegfaktura does not use it. Checked locally: `SCIM_API` listed as disabled, the SCIM endpoint answers
  404, login unchanged.

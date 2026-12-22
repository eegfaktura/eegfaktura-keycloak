### Added
- **Revoking a consent is recorded** (konzepte#43, E16): the realm now stores the event `REVOKE_GRANT` (detail
  `revoked_client`) when a person removes an application's access in the account console. Together with the
  `LOGIN` event (detail `consent=consent_granted`) and the admin event for a revocation by an admin, Keycloak now
  records both granting and revoking the consent for a registered provider, which documents the community's
  instruction to VFEEG. Kept 90 days like all events. The running instances get the event type by kcadm (see the PR).

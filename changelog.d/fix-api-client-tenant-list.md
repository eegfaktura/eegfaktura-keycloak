### Fixed
- **Realm config: Basic logins through the api client `at.ourproject.vfeeg.api` were refused by the backend**: its
  `tenantIds` mapper sent the communities as text, the backend reads a list (`/master/masterdata`,
  `/master/updatepartfact` answered 403 to every EEG admin). The claim is now JSON-typed: the list admin-backend stores
  arrives as the flat list `["RC1","RC2"]`. The mapper stays single-valued; multivalued would nest the list.
  Merging changes no running instance; before changing one, follow `realm/README.md` (*`tenant` am API-Client*).

# Realm-Config-as-Code (`EEGFaktura`)

Deklarative, versionierte Quelle der Wahrheit für den `EEGFaktura`-Keycloak-Realm,
angewandt via [keycloak-config-cli](https://github.com/adorsys/keycloak-config-cli).
Entscheidung: **ADR-0009** (platform-Repo). Treiber: **ADR-0008** (Keycloak-pro-Env).

> Stand 2026-10-17: Apply gegen einen leeren Keycloak 26.7.4 lokal geprüft (config-cli
> 6.4.0-26.0.5): Realm, Clients, User Profile, Bruteforce und Events werden angelegt, ein zweiter
> Apply ändert nichts. **Offen:** `scripts/verify-realm.sh` (platform-Repo) 6/6 und der Diff gegen
> den Dev-Realm — erst danach gegen einen bestehenden Realm anwenden.

## User Profile, Bruteforce, Events
- **User Profile:** `tenant` ist nicht deklariert; `unmanagedAttributePolicy: ADMIN_EDIT` → nur
  Admins (admin-backend über die Admin-API) sehen und setzen es. Ohne die Einstellung verwirft ein
  neuer Realm `tenant` auch beim Setzen durch den Admin. config-cli übernimmt das User Profile nur
  als Komponente `declarative-user-profile` (ein Top-Level-Key `userProfile` wird ignoriert).
- **Bruteforce:** temporäre Sperre nach 10 Fehlversuchen, wachsend bis 15 min, keine Dauersperre.
- **Bruteforce, Trade-off:** wer einen Benutzernamen kennt, kann das Konto mit Fehlversuchen
  vorübergehend sperren; zwei Fehlversuche innerhalb 1 s sperren für 60 s (Keycloak-Default).
- **Events:** nur Anmeldung/Abmeldung, Passwort-, Profil- und Credential-Änderungen, Sperren und
  der Entzug einer Zustimmung in der Kontoverwaltung (`REVOKE_GRANT`, Detail `revoked_client`)
  (`enabledEventTypes`); Admin-Ereignisse ohne Inhalt. Eine Zustimmung im Login-Dialog steht im
  `LOGIN`-Ereignis (Detail `consent=consent_granted`), ein Entzug durch einen Admin im Admin-Ereignis
  (`users/<id>/consents/<client>`). Je 90 Tage (`eventsExpiration`,
  `attributes.adminEventsExpiration`). Events enthalten Benutzer-ID und IP-Adresse.
- **User-Profile-Kopie:** jeder Apply überschreibt das Profil des Realms (Default von KC 26.7.4 +
  Policy); im UI ergänzte Attribute gehen verloren.
- **Laufende Instanzen** (Prod inkl. Pilot, dev, env-billing) wurden bisher nicht mit dieser Datei
  aufgesetzt. Dort sind User Profile, Bruteforce und Events seit 2026-10-17 per kcadm gesetzt
  (gleiche Werte).

## `tenant` am API-Client
Der Mapper `tenantIds` von `at.ourproject.vfeeg.api` ist single-valued und JSON-typisiert. Er gibt den ersten Wert des
Attributs `tenant` als JSON aus; geprüft mit Keycloak 26.8.4 und config-cli 6.4.0-26.0.5:

| Attribut `tenant` | Claim | |
|---|---|---|
| ein Wert `["RC1","RC2"]` (so schreibt es admin-backend) | `["RC1","RC2"]` | richtig |
| je EEG ein Wert `"RC1"`, `"RC2"` | `"RC1"` (Text, nur der erste) | backend weist ab |
| `RC1` ohne Anführungszeichen (im UI eingetragen) | kein Wert | alle weisen ab |

**Vor dem Umstellen einer laufenden Instanz:**
1. Den Mapper der Instanz ansehen; steht er schon auf JSON, ist nichts zu tun.
2. Die Attribute der Konten prüfen, die den API-Client verwenden. Andere Formen als die erste zuerst umschreiben, sonst
   verliert ein Konto den Zugang, das bisher mit `RC1` als Text bei energystore durchkam.
3. Nur den Typ des Claims von String auf JSON ändern, dann mit einem echten API-Konto backend `/master/masterdata` und
   energystore `/query/rawdata` aufrufen. Zurück: den Typ wieder auf String stellen.

Speichert admin-backend künftig je EEG einen Wert, muss dieser Mapper gleichzeitig auf multivalued umgestellt werden.

## Was es ersetzt
| Bisher (drei driftende Artefakte) | Neu |
|---|---|
| Compose-`realm-export.json` (`--import-realm`, nur import-if-absent) | `realm/EEGFaktura.yaml` (create **+** update) |
| imperativer `bootstrap-realm.sh` (kcadm) | dieselbe YAML, deklarativ |
| `keycloak-realm-spec.md` (Prosa) | bleibt Referenz; die YAML **ist** die Quelle |

## Dateien
- `EEGFaktura.yaml` — die Realm-Definition (Realm-Settings, Clients app/api/admin, tenant-/
  Group-/Audience-Mapper, Gruppen `EEG_ADMIN/OWNER/USER`, Realm-Roles). String-Felder mit
  externer Identität sind als `$(env:VAR)` templatisiert.
- `apply-job.yaml` — Referenz-Kubernetes-Job (config-cli) + Beispiel-Hosts-ConfigMap.

## Anwenden (Dev)
```sh
# 1) Realm-YAML als ConfigMap
kubectl -n eegfaktura create configmap eegfaktura-realm-config \
  --from-file=EEGFaktura.yaml=realm/EEGFaktura.yaml \
  --dry-run=client -o yaml | kubectl apply -f -
# 2) Hosts-ConfigMap (pro Env die Env-Hosts) — Beispiel steckt in apply-job.yaml
# 3) Job
kubectl -n eegfaktura apply -f realm/apply-job.yaml
kubectl -n eegfaktura logs -f job/eegfaktura-realm-config-apply
```

## Env-Substitution (`$(env:VAR)`)
| Variable | Zweck | Dev-Base |
|---|---|---|
| `AUTH_URL` | `realm.attributes.frontendUrl` (Issuer-Match!) | `https://auth.eegfaktura-dev.duckdns.org` |
| `CUSTOMER_HOST` | app-Client redirect/webOrigin | `eegfaktura-dev.duckdns.org` |
| `ADMIN_HOST` | admin-Client redirect/webOrigin | `admin.eegfaktura-dev.duckdns.org` |

Pro `env/<name>` (ADR-0008): flache Wildcard-Hosts `<name>-…​.eegfaktura-dev.duckdns.org`.
**Nur String-Felder** werden substituiert; zonen-variante Booleans/Ints (`verifyEmail`,
`accessTokenLifespan`) stehen auf Dev-Werten und werden für Pilot/Prod per Overlay überschrieben.

## Sicherheits-/Design-Leitplanken
- **`managed: no-delete`** (im Job, inkl. `IMPORT_MANAGED_COMPONENT`) → config-cli löscht **keine**
  nicht-deklarierten Objekte (z. B. Key-Provider).
- **Signing-Keys sind NICHT im Scope** — bleiben pro KC-Instanz (First-Boot). Consumer-
  Verdrahtung (dynamische JWKS bzw. filestore-Pubkey-Extraktion) ist ein separater Schritt.
- **`aud=string "account"`** muss erhalten bleiben: app-Client **ohne** Audience-Mapper,
  `roles`-Scope **mit** audience-resolve, Customer-User **ohne** Client-Roles auf api/admin.
- **config-cli-Image an die KC-Major pinnen** (KC 26 → passende Line; kein `:latest`).

## Bewusst offen (vor Prod/Vollständigkeit klären)
- **`admin-cli`** (KC-Built-in): Spec will confidential + serviceAccounts + Secret; `bootstrap-realm.sh`
  fasst es **nicht** an → gegen Live-Realm verifizieren, dann mit `$(env:ADMIN_CLI_SECRET)` ergänzen.
- **api-Client-Secret**: Dev generiert KC; Pilot/Prod `$(env:API_CLIENT_SECRET)` aus Secret-Store.
- **Test-User** (`faktura_admin`, `te100200_admin`) + `tenant`-Attribut: aktuell Seed
  (`bootstrap-poc-data.sh`). Offene Frage (ADR-0009/Konzept §11.5): in-Config vs Seed. config-cli
  **kann** User-Attribute setzen (löst das kcadm-KC25+-Attribut-Problem) — Entscheidung offen.
- **Client-Scopes**: bewusst nicht deklariert → KC-Defaults bleiben (`no-delete`); der kritische
  `roles`-Scope-audience-resolve ist Default.

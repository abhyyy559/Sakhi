# Cloud setup — a runbook for a mode that does not exist yet

**Status:** Sakhi has **no cloud mode, no server, no account system, and no remote
database** today. This document is a runbook for a **future, optional** cloud mode. It is
not a description of shipped behavior.

> **Do not describe Sakhi as having cloud sync, accounts, E2EE backup, or a backend until
> the code exists, is tested, and this document is updated to say “shipped.”**

> **Never paste secrets into chat, issues, pull requests, screenshots, or logs.** That
> includes keystores, keystore passwords, OAuth client secrets, service-role keys, database
> URLs with passwords, FCM server keys, and recovery keys. If a secret is exposed, rotate
> it. An agent only needs to know that a secret exists and where it is stored — not its
> value.

> **Launch distribution is a direct, signed arm64 APK.** **Play Console is explicitly NOT
> used for launch.** Do not create a Play Console listing, do not enroll in Play App
> Signing, and do not use Play Console to obtain a SHA-1 for this launch. If the project
> later chooses Play, that is a separate decision with review, a data-safety form, and
> signing changes.

---

## 1. Non-negotiable invariants

Any future cloud mode must preserve these, or it is a different product:

1. **Local mode stays complete and default.** No account, no network, no server. The app
   opens, logs, predicts, reminds, and exports without connectivity.
2. **Cloud is opt-in per install.** No silent upload, no “sync by default,” no background
   network before consent.
3. **Client-side E2EE.** The server stores ciphertext and minimal metadata. It never
   receives plaintext cycle logs, symptoms, notes, or keys.
4. **Keys are client-held.** The server cannot derive or unwrap the data key. A
   server-held recovery key breaks E2EE; say so if that tradeoff is chosen.
5. **No server-side reading.** If the server cannot read the data, it cannot run
   server-side AI, search, moderation, or “readable community” features on it.
6. **Export and delete always work.** The user can export a local encrypted archive and
   delete remote ciphertext without support.
7. **No analytics or ad SDKs.** Server-side operational metrics are allowed; health
   payload logging is not.
8. **No medical claims.** Cloud does not make predictions diagnoses or guarantees.
9. **No new permissions without review.** A cloud mode must not quietly add contacts,
   location, storage, or background access.
10. **Honest copy.** If the server stores ciphertext, do not say “no data stored.” Say “no
    plaintext health data; the server stores encrypted blobs and minimal metadata.”

---

## 2. Recommended minimal stack

This is a **starting point**, not a mandate. The smallest honest cloud mode is
**passphrase-based E2EE backup** with **no account** — it avoids OAuth, email, account
recovery, and identity metadata. Google Sign-In is optional and should be added only if
multi-device enrollment or support genuinely needs it.

| Layer | Recommendation | Why | Alternatives |
|---|---|---|---|
| Client | Existing Flutter app; local DB remains source of truth; sync behind a feature flag | Local mode must not depend on cloud | — |
| Auth | **No account** (passphrase-derived key) as the default; Google Sign-In only if needed | Fewer identity data, fewer recovery paths, fewer OAuth reviews | Email magic link; Apple Sign-In on iOS |
| Backend | **Supabase** (Postgres + Auth + Storage) in **`ap-south-1` (Mumbai)** for India | Managed Postgres, RLS, storage, backups; one vendor | Self-hosted Postgres + minimal API; Neon/RDS + S3 |
| Database | Postgres with **row-level security**; ciphertext columns only | RLS limits blast radius; no plaintext health columns | Managed Postgres with app-level authz |
| Blob storage | Supabase Storage or S3-compatible bucket; lifecycle rules | Encrypted blobs, not files with health names | — |
| E2EE | AES-256-GCM or XChaCha20-Poly1305; Argon2id KDF; vetted library | Standard AEAD; no hand-rolled crypto | libsodium via a maintained binding |
| Transport | TLS 1.2+ (prefer 1.3); HSTS; no plaintext fallback | Network attacker protection | Certificate pinning (optional, operationally costly) |
| Website | Cloudflare Pages / Netlify / GitHub Pages; static; no analytics | Privacy policy + download + docs | Any static host |
| Email | Resend / Postmark / SES; transactional only | Account security, not marketing | — |
| Push | **None** for local notifications; FCM only if cloud push is added | Current app has no FCM | — |
| Secrets | GitHub Actions secrets + Supabase vault / Google Secret Manager | Never in the repo or app | — |
| Monitoring | Provider logs/metrics; request IDs; **no request bodies** | Operate without health data | — |
| CI | Existing GitHub Actions; add signed builds and secret scanning | Reproducible builds | — |

**Region note:** if the product serves India, choose an India region and disclose it. If
it serves the EU, choose an EU region and complete a GDPR transfer/DPIA review. Do not
silently replicate health ciphertext across regions.

---

## 3. Task table: what an agent can do vs what a human must do

“Agent” means an AI coding agent with repo access. “Human” means the account owner,
maintainer, lawyer, or security professional. An agent can write code, config, docs, and
tests; it cannot create accounts, accept terms, pay, verify identity, or sign legal
documents.

| Task | Can an agent do it? | What the human must do | Why |
|---|---|---|---|
| **Decide cloud scope and threat model** | **Partial** — draft options, data-flow diagrams, abuse cases, and a DPIA outline | Approve the scope, the fields, the retention period, and the tradeoffs | Product, legal, and ethical decision; not a coding task |
| **Create Google Cloud organization/project** | **No** — can write Terraform/CLI, but cannot create the account | Create the org/project, accept Google terms, set up identity/2FA, grant least-privilege roles | Account ownership and legal acceptance |
| **Billing and budget alerts** | **No** | Add a payment method, set budget alerts, approve spend, handle tax | Money and financial liability |
| **OAuth consent screen** | **Partial** — draft app name, support email, authorized domains, scope list, privacy-policy URL | Configure the consent screen, verify the domain, submit for verification if required, respond to Google | Google requires the account owner; verification is identity/brand review |
| **Google Sign-In Android client ID + SHA-1/SHA-256** | **Partial** — document exact steps and extract fingerprints only if given a keystore path **locally** | Generate/keep the release keystore, run `keytool`, add **debug and release** SHA-1/SHA-256, create the Android OAuth client ID | Signing identity and secret custody; never paste the keystore |
| **Web/iOS OAuth client IDs** | **Partial** — draft config and code | Create client IDs, set authorized redirect URIs, configure bundle ID | Account-specific identifiers |
| **Play Console** | **No** — and **do not use it for launch** | Nothing for launch. If Play is chosen later, create the listing, complete data safety, enroll in Play App Signing, add Play's SHA-1 | Launch is a direct APK; Play adds review/signing/policy overhead |
| **Domain and DNS** | **Partial** — draft records (A/AAAA/CNAME/TXT), document propagation checks | Buy the domain, change nameservers, add records at the registrar, verify ownership | Registrar account and domain control |
| **TLS** | **Partial** — configure managed TLS, HSTS, redirects | Approve the host; no manual certificate handling if managed | Managed certificates are safer than manual renewal |
| **Database provisioning (Supabase/Postgres)** | **Partial** — write schema/RLS migrations and connection code | Create the project, choose region, set the DB password, enable backups/PITR, restrict network access | Account, billing, and credential custody |
| **Schema and RLS** | **Yes** — write migrations, policies, tests | Review the policies; confirm no plaintext health columns; approve | Agent can implement, human owns the risk |
| **Secrets management** | **Partial** — add `.env.example` placeholders, CI secret names, secret-scanning config | Create the actual secrets in GitHub/Supabase/Google; rotate; restrict access | Never put secret values in the repo or chat |
| **E2EE key design** | **Yes** — design protocol, key hierarchy, code, tests | Approve the recovery tradeoff and the user-facing copy; commission an audit | Security-critical; human accountability |
| **Sync API** | **Yes** — implement endpoints, validation, rate limits, tests | Approve the data model and retention; review logs for health data | Agent can code; human owns operations |
| **Export/delete workflows** | **Yes** — implement archive format, delete jobs, tests | Verify deletion actually removes ciphertext and backups expire; approve copy | Legal/user-rights accountability |
| **Backup/restore** | **Partial** — write runbooks and restore scripts | Enable provider backups, test a restore, store the recovery kit offline | Operational accountability |
| **FCM** | **Partial** — client/server code, payload rules | Create the Firebase project, upload config, protect the server key, approve push copy | Account and key custody; current app does not need FCM |
| **Transactional email** | **Partial** — templates, code | Create the provider account, verify the domain (SPF/DKIM/DMARC), approve copy | Deliverability and domain control |
| **Website/app hosting** | **Partial** — build config, static site, deploy workflow | Connect the repo/domain, approve the host, review the privacy page | Account and public content |
| **Legal/privacy review** | **Partial** — draft policy, terms, DPIA, subprocessor list | Engage counsel, review, sign off, publish | Legal responsibility; not legal advice |
| **Security audit** | **Partial** — threat model, test plan, remediation | Hire the auditor, authorize scope, receive the report | Independent assurance |
| **Penetration test** | **Partial** — scope, staging setup, fixes | Hire the firm, authorize testing, provide test accounts, approve retest | Legal authorization and independent evidence |
| **Incident response** | **Partial** — runbook, contact tree, severity levels | Approve the plan, name an on-call owner, test it, make notifications | Accountability and regulatory communication |
| **Monitoring/alerting** | **Partial** — dashboards/alerts with redaction | Approve on-call and retention; confirm no health payloads in logs | Operations |
| **Cost approval** | **No** | Approve the budget and vendor quotes | Spend |

---

## 4. Step-by-step order

Do these in order. Skipping ahead creates rework and, worse, a privacy claim you cannot
support.

### Phase 0 — Decide before building

- Write the one-paragraph product promise for cloud mode. Example: “Optional encrypted
  backup. No account required. The server cannot read your logs.”
- List exactly which fields sync. Prefer the minimum: cycles, daily logs, symptoms,
  settings needed to restore. Do **not** sync partner private keys by default.
- Decide retention: how long after deletion do ciphertext and backups persist?
- Decide recovery: passphrase only, or a printed recovery kit. **No server escrow** if
  you want E2EE.
- Write the abuse cases: stolen device, lost passphrase, malicious server operator,
  compelled disclosure, leaked service key, replayed blob, deleted-then-restored data.
- **Gate:** a human signs off on the promise and the tradeoffs. No code until then.

### Phase 1 — Domain, website, and public copy

- Buy the domain (human). Use a registrar with 2FA and registrar lock.
- Add DNS records (human at registrar; agent drafts them):
  - `A`/`AAAA` or `CNAME` for the site.
  - `TXT` for domain verification.
  - `CAA` if using a specific CA.
  - Email records only if email is used (SPF, DKIM, DMARC).
- Publish a static site with: what the cloud mode does, what it does not do, the privacy
  policy, the security contact, and a download link.
- **No analytics script.** No Google Fonts call if it leaks IP; self-host fonts or use
  system fonts.
- **Gate:** the public copy matches the actual data flow. If it says “E2EE,” the design
  must already support it.

### Phase 2 — Accounts, organization, billing

- Create the Google Cloud organization/project and the Supabase organization (human).
- Enable 2FA on every account; use a shared password manager, not chat.
- Add the minimum roles: owner/billing/admin/developer/read-only. Do not share the owner
  account.
- Set budget alerts and a hard spend cap where the vendor supports it.
- **Gate:** billing owner and security owner are named. No production resources on a
  personal account with no recovery plan.

### Phase 3 — Database and RLS

- Provision Postgres in the chosen region (human).
- Enable encryption at rest (provider default) and point-in-time recovery if available.
- Restrict network access: no public DB endpoint if the API can use a private connection.
- Agent writes migrations:
  - `users` (opaque UUID, auth provider id if any, created_at, deleted_at).
  - `devices` (device id, public key, wrapped DEK, created_at, revoked_at).
  - `records` (`user_id`, `record_type`, `record_id`, `version`, `nonce`, `ciphertext`,
    `created_at`, `updated_at`, `deleted_at`). **No plaintext health columns.**
  - `audit` (event type, actor, timestamp, request id; no payload).
- Enable RLS on every table. Policies: a user can select/insert/update only rows with
  their `user_id`; service role is server-only.
- Add tests that a second user cannot read the first user's rows.
- **Gate:** RLS tests pass; a manual query with the anon key returns zero rows.

### Phase 4 — Auth (optional) and OAuth

Skip this phase entirely if you choose passphrase-only E2EE backup. If you need accounts:

- Configure the OAuth consent screen (human): app name, support email, authorized
  domains, privacy-policy URL, scopes.
- Create an **Android OAuth client ID** (human):
  - Package name: `com.sakhi.app.sakhi`.
  - Add the **debug** and **release** SHA-1 fingerprints.
  - Add SHA-256 too; some Google flows and future tooling use it.
- Create a **web client ID** if the server verifies ID tokens. The web client secret stays
  server-side; the Android app is a public client and must not contain a secret.
- If iOS is added later: create an iOS client ID with bundle ID
  `com.sakhi.app.sakhi` and the App Store team ID.
- **Play Console is not used.** Do not enroll in Play App Signing for this launch. If Play
  is used later, add Play's app-signing SHA-1 at that time.
- **Gate:** a real device can sign in with a debug build and a release build; a wrong
  SHA-1 fails with a clear error; no client secret is in the app.

#### Getting SHA-1/SHA-256 without Play Console

Run locally; do not paste the keystore or passwords into chat.

```bash
# Release keystore (path and alias are examples; use your own)
keytool -list -v -keystore sakhi-release.jks -alias sakhi

# Debug keystore (default on most machines)
keytool -list -v -keystore ~/.android/debug.keystore \
  -alias androiddebugkey -storepass android -keypass android
```

On Windows, the debug keystore is usually
`%USERPROFILE%\.android\debug.keystore`. Copy the **SHA1** and **SHA-256** lines into the
Android OAuth client in Google Cloud Console. The client ID is public; the keystore is
not.

### Phase 5 — E2EE key design

This is the part that decides whether the privacy claim is true. See §5 for the detailed
design. **Gate:** an independent reviewer signs off before any real user data is uploaded.

### Phase 6 — Sync API

- Implement `push`, `pull`, `delete`, and `status` behind the `SyncGateway` interface.
- Authenticate every request; derive `user_id` from the session, never from the request
  body.
- Enforce per-user rate limits and payload size limits.
- Reject plaintext-looking fields; the API accepts only opaque ciphertext + metadata.
- Use idempotency keys for retries; version every record; tombstones for deletes.
- Do not log request bodies, query strings with tokens, or ciphertext.
- **Gate:** a second user cannot read or overwrite another user's records; replaying a
  request is idempotent; oversized payloads are rejected.

### Phase 7 — Export, delete, and restore

- Implement a local encrypted export (see §6). Test it on a clean install.
- Implement remote delete: mark tombstone, delete ciphertext, delete wrapped device keys,
  schedule backup expiry, confirm to the user.
- Implement account deletion if accounts exist: delete auth identity, ciphertext,
  metadata, and sessions; document the backup expiry window.
- **Gate:** delete removes the user's ciphertext from the primary store; a restore from
  backup cannot resurrect it after the documented window; the user gets a clear
  confirmation.

### Phase 8 — Security review and penetration test

- Write the threat model and scope (see §8).
- Hire an independent firm (human). Use a staging environment with synthetic data.
- Fix findings; retest. Do not claim “audited” until the report is received and the
  critical/high findings are closed or explicitly accepted.
- **Gate:** no open critical/high finding without a written risk acceptance.

### Phase 9 — Legal and privacy review

- Draft the privacy policy, terms, DPIA, subprocessor list, and retention schedule.
- Counsel reviews (human). Publish only after sign-off.
- **Gate:** the published policy matches the actual data flow, including metadata and
  backups.

### Phase 10 — Beta rollout

- Put cloud mode behind a feature flag; default off.
- Invite a small beta group; collect feedback without analytics SDKs (email/form).
- Monitor errors, latency, and deletion/restore success — not health payloads.
- **Gate:** local mode still works with the cloud flag off and with the network disabled.

---

## 5. E2EE key design (client-held keys; server never sees plaintext)

This is a design sketch, not a claim that it is implemented. Use a vetted crypto library;
do not hand-roll primitives.

### 5.1 Key hierarchy

```
User passphrase (never sent)
        │
        ▼
Argon2id (salt, memory, iterations, parallelism)
        │
        ▼
KEK (key-encryption key, 256-bit)
        │
        ▼
Wrapped DEK (data-encryption key, random 256-bit)
        │
        ▼
Record encryption: AES-256-GCM or XChaCha20-Poly1305
```

- **DEK:** random 256-bit per user, generated on the device. It encrypts records.
- **KEK:** derived from the user's passphrase with Argon2id and a random salt. It wraps
  the DEK. The passphrase and KEK never leave the device.
- **Wrapped DEK:** stored on the server so a new device can fetch it — but the server
  cannot unwrap it without the KEK.
- **Recovery kit:** optional random 256-bit key, shown once and stored offline. It also
  wraps the DEK. If both the passphrase and the recovery kit are lost, the data is
  unrecoverable. **No server escrow.**

**Starting Argon2id parameters:** 64 MiB memory, 3 iterations, 1 lane. Benchmark on a
low-end Android phone; increase memory before increasing iterations if startup is slow.
Store the parameters with the wrapped key so future devices can derive the same KEK.

### 5.2 Record encryption

- Encrypt each record (or a small batch) with the DEK.
- Use a fresh random nonce per message: 12 bytes for AES-GCM, 24 bytes for XChaCha20.
- Bind context with AAD: `user_id | record_type | record_id | version`.
- Store `nonce`, `ciphertext`, `mac` (if not included), `version`, and timestamps.
- Never reuse a nonce with the same key. If a nonce is reused, rotate the DEK.
- Use a versioned envelope so the format can evolve without ambiguity.

### 5.3 Multi-device

- Each device generates an X25519 key pair. The private key stays in secure storage.
- The DEK is wrapped for each device’s public key (or derived from the passphrase on
  each device). The server stores the wrapped DEK per device.
- Enrolling a new device requires either the passphrase/recovery kit or approval from an
  existing device. Do not let a new device silently enroll with only an account login.
- Revoking a device deletes its wrapped DEK and its session. It cannot erase data the
  device already decrypted.
- Rotate the DEK after a device is lost if the threat model warrants it; re-encrypt and
  delete old ciphertext.

### 5.4 What the server sees (be honest)

Even with E2EE, the server sees:

- an opaque user ID and device IDs;
- record types, record IDs, versions, and timestamps;
- ciphertext sizes (which can leak activity patterns);
- IP addresses and request times in transit logs (unless minimized);
- billing/account metadata if accounts exist.

Do **not** say “the server stores nothing.” Say “the server stores encrypted blobs and
minimal metadata; it cannot read your health logs.”

### 5.5 What breaks E2EE

- A server-held recovery key or “admin decrypt” path.
- Server-side search, moderation, AI, or analytics on plaintext.
- Logging request bodies or decrypted payloads.
- Putting the DEK or KEK in an analytics event, crash report, or support bundle.
- Reusing a nonce or a key across users.
- A “password reset” that lets the server re-wrap the DEK without the old key.

---

## 6. Backup, restore, and disaster recovery

### 6.1 Local encrypted export

- Format: magic header (`SAKHI1`), format version, KDF name/params, salt, nonce,
  ciphertext, MAC.
- Encrypt with a key derived from a user passphrase (Argon2id) or a generated recovery key.
- Include cycles, daily logs, symptoms, and settings needed to restore.
- **Exclude** partner private keys by default; re-pairing is safer than exporting keys.
- Test: clean install + import; wrong passphrase; truncated file; version mismatch.

### 6.2 Server backups

- Enable provider point-in-time recovery if available; otherwise daily snapshots.
- Encrypt backups at rest; restrict access to a break-glass role.
- Set a retention window (for example 7–30 days) and document it.
- Test a restore quarterly into a staging project.
- **Crypto-shredding:** deleting the wrapped DEK makes ciphertext unreadable, but backups
  may still contain the wrapped DEK until they expire. Document that window.

### 6.3 Targets (examples, not promises)

- **RPO:** 24 hours for beta; 1 hour if the provider supports PITR.
- **RTO:** 4 hours for beta; 1 hour for a paid tier.
- Write them down, measure them, and do not advertise them until tested.

---

## 7. Secrets, FCM, email, and hosting

### 7.1 Secrets

- `.env` is gitignored; `.env.example` contains placeholders only.
- Use GitHub Actions secrets for CI; Supabase vault/Google Secret Manager for runtime.
- Separate dev/staging/prod secrets. Do not reuse the production service-role key in
  staging.
- Service-role keys are server-side only. Never ship them in the Flutter app; assume any
  key in a mobile binary is extractable.
- Enable secret scanning and push protection. If a secret is committed, rotate it first,
  then clean history.
- **Never ask a human to paste a secret into chat.** Ask for the secret's name and where
  it is stored.

### 7.2 FCM (only if cloud push is added)

- The current app uses **local notifications only**; it does not need FCM.
- If added: create a Firebase project, register the Android app with package
  `com.sakhi.app.sakhi` and the release SHA-1/SHA-256, download `google-services.json`
  (configuration, not a secret), and keep the server key/service account server-side.
- Push payloads must not contain cycle details. Use generic copy (“a reminder is
  waiting”) and let the app fetch/decrypt locally.
- Register/rotate/delete FCM tokens on logout/device revoke. A token is metadata.
- Document the Google dependency and the privacy impact.

### 7.3 Transactional email

- Use only for account security or deletion confirmations, not marketing.
- Configure SPF, DKIM, and DMARC; verify the domain.
- Do not put cycle data in email subject lines or bodies.
- Provide a privacy contact and a deletion path.

### 7.4 Website and app hosting

- Static site on Cloudflare Pages/Netlify/GitHub Pages; no analytics script.
- API on Supabase Edge Functions or a minimal service with rate limits and a WAF.
- TLS managed by the host; HSTS; redirect HTTP to HTTPS.
- Publish the privacy policy, security contact, and a clear “cloud is optional” page.
- If the site offers an APK download, publish a SHA-256 checksum and signing certificate
  fingerprint so users can verify the build.

---

## 8. Legal, privacy, audit, pen test, and incident response

### 8.1 Legal/privacy review

This is **not legal advice**. Get counsel for the jurisdictions you serve.

- **India — DPDP Act 2023:** consent, purpose limitation, data minimization, retention,
  breach notification, and children's data (under-18 processing has special rules). Health
  data is sensitive; do not assume a generic privacy policy is enough.
- **EU — GDPR:** health data is a special category (Art. 9); explicit consent, DPIA,
  records of processing, DPO/representative if applicable, and transfer safeguards.
- **Privacy policy must state:** what is collected (ciphertext, metadata), why, legal
  basis, retention, subprocessors, transfers, user rights, security, children, contact,
  and changes.
- **Terms must state:** not medical advice, eligibility, acceptable use, account
  termination (if accounts), liability limits, governing law.
- **DPAs:** sign data-processing agreements with Supabase, the host, email, and any
  subprocessor.
- **Data residency:** choose a region and disclose it. Do not replicate health ciphertext
  across regions without a transfer review.

### 8.2 Security audit and penetration test

Scope at minimum:

- authentication and session handling;
- authorization and RLS (horizontal/vertical privilege escalation);
- E2EE implementation, nonce handling, key wrapping, recovery;
- export/import and deletion;
- rate limiting, payload limits, replay/idempotency;
- injection, SSRF, deserialization, file upload;
- mobile storage, logs, backups, and crash reports;
- dependency and supply-chain risk.

Rules of engagement: staging only, synthetic data, written authorization, test accounts,
a named contact, and a retest after fixes. Do not claim “pen-tested” until the report and
retest exist.

### 8.3 Incident response

- Severity levels: data exposure, key compromise, auth bypass, availability, billing.
- On-call owner and backup; contact tree; status page.
- Containment: revoke keys, disable the affected endpoint, rotate secrets, invalidate
  sessions.
- **Key compromise is different from ciphertext exposure.** If a DEK is exposed, rotate
  it and re-encrypt; if only ciphertext is exposed, the E2EE claim may still hold.
- Notifications: follow counsel and applicable law. GDPR has a 72-hour regulator
  notification window; DPDP has its own process. Do not guess — verify.
- Postmortem: timeline, impact, root cause, fixes, and user-facing copy. No health data in
  the report.

---

## 9. Cost estimates (estimates only — get quotes)

These are **planning estimates in USD**, not quotes. Region, traffic, retention, and vendor
change the numbers.

| Item | One-time | Monthly | Notes |
|---|---:|---:|---|
| Domain | $10–20 / year | — | Registrar + privacy WHOIS |
| Supabase | — | $0–25 | Free tier for prototype; Pro for backups/limits |
| Managed Postgres (alternative) | — | $15–60 | Small instance + storage + backups |
| Object storage | — | $1–10 | Ciphertext blobs; lifecycle rules |
| Website hosting | — | $0–20 | Static host; free tiers common |
| Transactional email | — | $0–20 | Low volume; domain verification |
| FCM | — | $0 | Only if cloud push is added |
| TLS | — | $0 | Managed certificates |
| Security audit | $2,000–10,000 | — | Scope-dependent |
| Penetration test | $3,000–15,000 | — | Independent firm; retest may cost extra |
| Legal/privacy review | $500–5,000 | — | Jurisdiction-dependent; not legal advice |
| **Pre-launch total** | **~$5,000–30,000** | — | Dominated by audit/pen test/legal |
| **Ongoing at beta scale** | — | **~$0–100** | Before support/on-call staff |

Add staff time, on-call, insurance, and any compliance certification separately. Do not
put these estimates in marketing copy.

---

## 10. Blocked without credentials vs scaffoldable

### An agent can scaffold

- Architecture and data-flow diagrams for the cloud seam.
- Postgres schema, RLS policies, and migration tests (as code).
- `SyncGateway` interface, local no-op implementation, and client tests.
- E2EE protocol design, envelope format, test vectors, and negative tests.
- Export/import format and restore tests.
- CI templates, `.env.example` placeholders, secret-scanning config.
- Threat model, DPIA outline, privacy-policy draft, incident-response runbook.
- DNS record plan, OAuth scope list, SHA-1/SHA-256 instructions.
- Cost model and vendor comparison.

### Blocked until a human acts

- Creating Google Cloud/Supabase/registrar/email/Firebase accounts.
- Accepting terms, billing, tax, and budget approval.
- OAuth consent-screen configuration and verification.
- Generating and safeguarding the release keystore; adding SHA-1/SHA-256.
- Buying the domain and changing DNS.
- Provisioning the database and setting its password.
- Creating secrets in CI/vaults and rotating them.
- Hiring and authorizing the audit/pen test.
- Legal review and sign-off.
- Store signing/listing if that ever happens.

**If you are an agent reading this:** stop at a blocked step and ask the human to perform
it. Do not invent credentials, fake a verification, or paste a secret into the repo to
“make it work.”

---

## 11. Launch checklist

- [ ] Cloud mode is behind a feature flag, default **off**.
- [ ] Local mode works with the network disabled and no account.
- [ ] E2EE design reviewed; server has no plaintext health columns.
- [ ] RLS tests pass; a second user cannot read another user's rows.
- [ ] Export/import tested on a clean install; wrong passphrase and truncated file fail
      safely.
- [ ] Remote delete removes ciphertext; backup expiry documented.
- [ ] Secrets are in CI/vaults, not the repo; secret scanning is on.
- [ ] OAuth (if used) works on debug and release builds; no client secret in the app.
- [ ] Play Console is **not** used for this launch.
- [ ] TLS/HSTS configured; no analytics script on the website.
- [ ] Privacy policy, terms, DPIA, and subprocessor list reviewed by counsel.
- [ ] Pen test completed; critical/high findings closed or accepted in writing.
- [ ] Incident-response runbook and on-call owner exist.
- [ ] Cost alerts and a spend cap are set.
- [ ] `ARCHITECTURE.md`, `PRIVACY_ARCHITECTURE.md`, `CLAIM_AUDIT.md`, and `ROADMAP.md`
      updated to say “shipped” only if it is true.

---

## 12. What not to do

- **Do not** put a service-role key, OAuth client secret, database password, keystore, or
  recovery key in the Flutter app, the repo, chat, or a screenshot.
- **Do not** use Play Console for launch or for the SHA-1.
- **Do not** claim “zero data retention,” “no data stored,” or “the server can’t see
  anything” if the server stores ciphertext and metadata.
- **Do not** add server-side AI, search, or moderation to an E2EE store and call it
  private.
- **Do not** make cloud the default, require an account for local use, or upload before
  explicit consent.
- **Do not** log request bodies, decrypted payloads, or health data.
- **Do not** hand-roll crypto or reuse nonces.
- **Do not** advertise “audited” or “pen-tested” before the report and retest exist.
- **Do not** use a personal account with no recovery plan for production infrastructure.

---

*This runbook is for a future optional cloud mode. Sakhi today has no server, no account,
and no cloud sync. Not medical advice. Not a store release. Get legal and security review
before handling real health data on a server.*

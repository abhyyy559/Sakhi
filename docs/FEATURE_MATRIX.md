# Feature matrix — Sakhi vs Clue, Flo, and Euki/other

**Competitor snapshot from 30 November 2026.** Sakhi source reviewed on 13 December 2026. **Status of Sakhi:** public beta, Android-first, not a
store release.

The [release checklist](RELEASE_CHECKLIST.md) identifies which checks passed on the reviewed source. The downloadable APK predates those changes. Competitor cells
come only from the permitted research files:

- `research/competitors/00-overview.md`
- `research/competitors/clue-REA.md` and `docs/REA_CLUE_FINDINGS.md`
- `research/competitors/flo-REA.md` and `docs/REA_FLO_FINDINGS.md`

Those sources mix **public policy/listing claims**, **static artifact evidence**, and
**inference**. They do **not** include runtime network capture, and a declared permission
is not proof of runtime use. Prices, features, and policies change; re-verify before
using any comparison in marketing.

> **Do not say Sakhi is “like Clue/Flo” or has “Clue/Flo-level AI.”** Clue and Flo are
> account + cloud products with subscription-gated advanced features. Sakhi's local-only
> model is a different architecture, not a feature-parity story.

---

## How to read this

**Sakhi status**

| Status | Meaning |
|---|---|
| **Shipped** | Present in the beta code and reachable in the app. |
| **Partial** | Some of the capability exists, but a key part is missing or unverified on real devices. |
| **Planned** | On the roadmap with no committed date. |
| **Not planned** | Deliberately excluded from the local-first product. It may be reconsidered only as a separate cloud product with its own privacy tradeoffs. |

**Competitor cells**

| Cell | Meaning |
|---|---|
| **Yes** | The permitted source states or shows the capability. |
| **Partial** | The source shows a limited/conditional version. |
| **No** | The source establishes the opposite (for example, “proprietary, not open source”). |
| **Not verified** | The permitted sources do not establish it. This does **not** mean “no.” |

---

## Top 10 table-stakes features

These are the capabilities a mainstream cycle tracker is generally expected to have.
They are not all equally important to Sakhi's strategy; the point is to show the gaps
plainly.

| Feature | Sakhi status | Clue | Flo | Euki / other |
|---|---|---|---|---|
| 1. Period start/end logging and history | **Shipped** — cycles table, log screen, calendar, history card | **Yes** — core tracking; public listing/policy | **Yes** — core tracking; public listing/policy | **Not verified** in detail; Euki is local-only and no-account |
| 2. Cycle-length and period-length stats | **Shipped** — average, range, variation, regularity label | **Yes** — public listing | **Yes** — public listing | **Not verified** |
| 3. Next-period prediction | **Shipped** — estimate from logged dates; accuracy not guaranteed | **Yes** — advanced predictions up to 12 months (public listing) | **Yes** — “AI-powered predictions” (public listing) | **Not verified** |
| 4. Fertile window / ovulation estimate | **Shipped** — estimate only; **not** fertility or contraception | **Yes** — PMS/fertile features (public listing) | **Yes** — public listing | **Not verified** |
| 5. Calendar view | **Shipped** — phase-aware month view | **Yes** — public listing | **Yes** — public listing | **Not verified** |
| 6. Symptom / mood / energy / sleep logging | **Shipped** — 12 built-in symptoms and custom tags with severity 1–4; mood/energy 1–5; sleep hours; notes | **Yes** — 200+ symptom vocabulary, unlimited custom tags (public listing) | **Yes** — 70–80+ symptoms (public listing) | **Not verified** |
| 7. Local reminders | **Shipped** — period, fertile window, log nudges, partner expiry; discreet by default; inexact scheduling | **Partial / not verified** — FCM push is present in the artifact; the reminder UX is not verified here | **Partial / not verified** — FCM and exact-alarm permissions are present; the reminder UX is not verified here | **Not verified** |
| 8. Insights / patterns | **Shipped** — Cycle Echo, gated flags, stats and a ranked insight feed with evidence | **Yes** — science-based predictions/insights; “Chat With Your Data” is a limited Plus beta (US/English; sourcing inconsistent) | **Yes** — daily insight stories, symptom patterns, cycle trends; 24/7 Health Assistant is Premium and informational | **Not verified** |
| 9. Cloud backup / cross-device sync | **Planned** — only as an optional E2EE mode; **not built**; local mode must remain complete | **Yes** — account + cloud (AWS Ireland/Germany per policy) | **Yes** — account + cloud; Anonymous Mode is unlinked but still server-side | **No / not verified** — Euki is described as local-only; backup/export not verified |
| 10. Pregnancy / TTC / perimenopause modes | **Partial** — a pregnancy switch pauses forecasts. Full life-stage tracking remains planned | **Yes** — Period, Conceive, Pregnancy, Perimenopause modes (public listing) | **Yes** — pregnancy, TTC, perimenopause (public listing) | **Not verified** |

Sakhi supports local backup and custom symptoms. The beta lacks automatic cloud
sync and full life-stage modes. Its built-in symptom list is narrower than
the lists reported by Clue and Flo.

---

## Advanced and adjacent features

| Feature | Sakhi status | Clue | Flo | Euki / other |
|---|---|---|---|---|
| Custom symptom tags | **Shipped** — custom symptom labels saved locally | **Yes** — unlimited custom tags (public listing) | **Not verified** — broad symptom list, custom tags not established | **Not verified** |
| Doctor-visit PDF | **Shipped** — on-device, user-initiated share; not a medical record | **Yes** — doctor PDF (public listing) | **Yes** — personalized doctor's report (Premium per public listing) | **Not verified** |
| Partner sharing | **Shipped** — LAN only, five derived fields, X25519 + HKDF + AES-256-GCM, expiry/revoke | **Yes** — Clue Connect (public listing) | **Yes** — Flo for Partners (public listing) | **Not verified** |
| Wearables | **Partial** — Health Connect read-only, four types, Android only; no direct Oura/WHOOP/Fitbit/Apple Watch integration | **Yes** — Oura/WHOOP/Fitbit/Withings/Apple Watch, Plus (public listing) | **Yes** — wearables and Wear OS (public listing) | **Not verified** |
| Health platform integration | **Partial** — Health Connect read-only: steps, sleep, hydration, exercise; no HealthKit on iOS | **Partial** — read-only Health Connect: sleep, resting HR, HRV, skin temperature, weight, background (REA artifact) | **Partial / broad** — broad Health Connect reads **and writes** (REA artifact) | **Not verified** |
| Community / social | **Not planned** — would require a server, identity, and moderation; incompatible with the current no-server model | **Not verified** | **Yes** — Secret Chats, moderated; free/Premium status inconsistent in listings | **Not verified** |
| AI assistant / LLM | **Not planned** — deterministic on-device rules only; no cloud AI | **Partial** — “Chat With Your Data,” limited Plus beta, US/English; AI sourcing inconsistent | **Yes** — AI-powered predictions and 24/7 Health Assistant (Premium; informational, not medical) | **Not verified** |
| Account | **Not planned for local mode** — optional cloud account only if a cloud mode is approved | **Yes** — account required (policy + REA tokens/email) | **Yes** — account required; Anonymous Mode is unlinked but server-side | **No** — Euki is described as no-account |
| Subscription | **None in beta** — no paid features | **Yes** — Clue Plus ~$9.99/mo or ~$39.99/yr (US; varies) | **Yes** — Flo Premium ~$39.99/yr or ~$11.49–$59.99/mo (varies) | **Not verified** — Euki is described as nonprofit |
| Ads / analytics / tracking SDKs | **None** — no ad, analytics, or crash SDKs; no ad ID; no billing | **No, not in the “no data” sense** — ad-ID, attribution, Firebase, billing, FCM present in the artifact; policy says no health ad sharing | **No, not in the “no data” sense** — ad-ID, attribution, Firebase, billing, FCM present; policy says no data sale | **Not verified** |
| Full data export / import | **Partial** — encrypted tracking archive with merge/replace restore. Device preferences, partner keys and Health Connect imports are excluded | **Not verified** — account deletion exists; export not established in the permitted sources | **Yes** — data export (public listing) | **Not verified** — optional scheduled deletion is noted; export not established |
| Localization | **Planned** — English UI today | **Not verified** | **Not verified** | **Not verified** |
| Accessibility | **Partial** — some Semantics and large-type handling; no formal audit | **Not verified** | **Not verified** | **Not verified** |
| iOS support | **Partial** — simulator build in CI; HealthKit not wired; no signed device build | **Yes** — iOS + Android | **Yes** — iOS + Android + Wear OS | **Not verified** |
| Open source | **Shipped** — MIT | **No** — proprietary | **No** — proprietary | **Yes** — Euki is described as open source |

---

## Business model and data posture

This table is not a feature count. It is the architectural difference that explains why
the feature comparison looks the way it does.

| Question | Sakhi | Clue | Flo | Euki / other |
|---|---|---|---|---|
| Account required? | **No** for local mode | **Yes** | **Yes** | **No** (Euki, per overview) |
| Health data on a server? | **No** — no Sakhi server | **Yes** — policy: AWS Ireland/Germany; account + cloud | **Yes** — policy: Flo servers; Anonymous Mode is unlinked but still server-side | **No / not verified** — Euki is described as local-only |
| Analytics / ad SDKs? | **None** | **Present** — Firebase analytics, ad-ID, attribution (REA) | **Present** — Firebase analytics, ad-ID, attribution (REA) | **Not verified** |
| Billing / subscription? | **None in beta** | **Yes** — Play Billing + `is_subscribed` (REA); Clue Plus | **Yes** — Play Billing (REA); Flo Premium | **Not verified** |
| Push / FCM? | **None** — local notifications only | **Yes** — FCM (REA) | **Yes** — FCM (REA) | **Not verified** |
| Health Connect write-back? | **No** — read-only | **No** — read-only types in the artifact | **Yes** — `WRITE_*` types in the artifact | **Not verified** |
| Data sale? | **No data to sell** — nothing reaches us | Policy says **no sale / no health ad sharing**; independent findings note non-optional processors | Policy says **no sale / no health ad sharing**; FTC history is not an admission | **Not verified** |
| Open source? | **Yes** — MIT | **No** | **No** | **Yes** — Euki |

**Important nuance:** “Clue/Flo are not no-data” is supported by their account + cloud
architecture and the artifact evidence. It does **not** mean their security is bad. Clue
and Flo have strong policies and certifications (Flo: ISO 27001/27701 per public
sources). Sakhi does not claim ISO or an audit. The difference is architectural: they
need server-side data for their cloud features; Sakhi's local mode does not.

---

## Honest gap list

### Gaps that block mainstream parity

1. **No automatic sync.** Recovery requires an exported archive and its passphrase.
2. **No full life-stage modes.** The pregnancy switch pauses predictions. Broader
   pregnancy, TTC and perimenopause support needs separate product and clinical review.
3. **Fewer built-in symptoms.** Users can add custom labels alongside the 12 defaults.
4. **Limited wearable support.** Health Connect imports four types on Android. There is
   no direct wearable integration or iOS HealthKit.
5. **Partial portability.** The tracking archive excludes device preferences, partner
   keys, imported records and the custom label list. It includes logged symptom keys.

### Gaps in the beta experience

6. **Real-device QA is incomplete.** Verify partner transfer, reminder delivery, upgrades
   and cold-start performance on real phones.
7. **No localization.** Hindi and other Indian languages are planned.
8. **No full accessibility audit.** Large type, TalkBack and reduced motion need device review.
9. **No store release.** The name, store metadata and signing process need approval.

### Deliberate exclusions (not gaps to “fix” by copying competitors)

- **No ads or ad SDKs.**
- **No analytics, telemetry, or crash reporting.**
- **No account requirement for local use.**
- **No cloud by default.**
- **No server-side AI or LLM.**
- **No readable community.** A moderated community needs a server, identity, and content
  review; that is incompatible with “no server, no data collection.”
- **No diagnosis, treatment, screening, risk score, or hormone measurement claims.**

These exclusions are the product. If a future cloud mode adds any of them, it must be a
separate, explicit product decision with its own privacy copy — not a quiet change to
the local app.

---

## What is genuinely different (without overclaiming)

These are verifiable in the code and docs, not a feature-parity claim:

- **No account, no cloud, no analytics, no ads, no tracking SDKs, no billing.** The
  Android `INTERNET` permission is only for the LAN partner socket.
- **Encrypted on-device database.** SQLite3MultipleCiphers in SQLCipher-v4-compatible
  mode; per-install 256-bit key in Keystore/Keychain; fail-closed on missing cipher;
  no OS cloud backup.
- **Optional partner sharing that is actually derived.** Five fields, not raw logs;
  X25519 + HKDF-SHA256 + AES-256-GCM; QR/manual bootstrap; 8-char verbal confirmation;
  expiry; local revoke; no server.
- **Explainable on-device insights.** Cycle Echo shows the exact logged days behind each
  observation; FIGO-style flags are gated at six complete cycles and skip adolescents;
  no probability, risk score, or diagnosis.
- **Read-only Health Connect.** Four types, no write-back; manual logs remain the source
  of truth.
- **MIT open source.** The privacy claims are inspectable, not just policy copy.
- **No subscription in the beta.** No feature is paywalled today.

Clue and Flo are excellent products with broader feature sets and cloud convenience.
Sakhi's differentiator is not “more features”; it is **a complete local core with a
verifiable no-server architecture**, plus an optional LAN share that sends a derived
summary rather than raw health data.

---

## Sources and confidence

| Claim area | Source | Confidence |
|---|---|---|
| Clue features, modes, symptoms, wearables, pricing, policy, account/cloud | `research/competitors/00-overview.md` §2 (public privacy policy, terms, support, listings, reviews) | Public-source summary; prices/features change |
| Clue artifact permissions, SDKs, protos | `research/competitors/clue-REA.md`, `docs/REA_CLUE_FINDINGS.md` (Clue `279.0`, SHA-256 `B038677D…F38FD3`) | Static artifact evidence; **no runtime capture**; declared ≠ runtime |
| Flo features, modes, symptoms, community, pricing, policy, Anonymous Mode | `research/competitors/00-overview.md` §2 (public privacy policy, FAQ, listings, FTC records, reviews) | Public-source summary; prices/features change |
| Flo artifact permissions, SDKs, Health Connect reads/writes | `research/competitors/flo-REA.md`, `docs/REA_FLO_FINDINGS.md` (Flo `10.10.0`, SHA-256 `0E3C1371…A7F18`) | Static artifact evidence; split base APK; **no runtime capture** |
| Euki no-account/local-only/open-source/optional deletion | `research/competitors/00-overview.md` §1, §2, §4 | Public-source summary; feature details not verified |
| Sakhi status | Actual source under `app/lib/`, `app/test/`, `app/pubspec.yaml`, `app/android/app/src/main/AndroidManifest.xml` | Verified in code; WIP files are labelled as WIP |

**What this matrix does not prove**

- It does not prove what Clue or Flo do at runtime. The REA passes were static, read-only,
  and version-specific.
- It does not prove that a declared permission or bundled SDK is actually used on every
  device.
- It does not establish Euki's full feature set, pricing, or platform support.
- It does not establish Clue/Flo export, app-lock, or reminder UX where the permitted
  sources are silent. Those cells say “not verified,” not “no.”
- It is not legal, medical, or competitive-copy approval. Re-verify before publishing any
  comparison.

---

*Not medical advice. Not a diagnostic tool. Public beta, not a store release. Competitor
details are public-source summaries, not reverse-engineered runtime behavior.*

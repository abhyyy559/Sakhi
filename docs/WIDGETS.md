# Widgets

Honest status. There are two senses of "widget" here; this doc separates them.

## Platform scope

Sakhi targets **Android and iOS only**. The Flutter `app/windows`, `app/linux`,
`app/macos` scaffolding exists in the repo but is **not a shipped target**; this
round does not build, test, or promise those platforms. (Removing the scaffolding
is a separate, explicitly-confirmed change.)

## 1. Home-screen widgets (Android App Widget / iOS WidgetKit)

**Not built yet. Not claimed.** A real home-screen widget needs native code +
the `home_widget` plugin + on-device testing that cannot be verified in CI or on
this Windows build host. We attempted `home_widget`, it requires Windows
**Developer Mode / symlinks**, and it was removed again to keep the APK
buildable. The roadmap lists home-screen widgets as a **Beta-1 target**, not a
shipped feature.

### Gap analysis

| Gap | Status | Notes |
|---|---|---|
| Widget data contract | **Done (pure Dart, tested)** | `app/lib/features/widgets/domain/widget_snapshot.dart` + `app/test/widget_snapshot_test.dart`. Discreet-by-default, no medical claims, pregnancy pauses predictions, honest staleness, no invented values. |
| `home_widget` plugin | **Not added** | Needs Developer Mode/symlink + device test. |
| Android `AppWidgetProvider` + layout + `widget_info.xml` + manifest | **Not added** | Native Android work; unverified. |
| iOS WidgetKit extension | **Not added** | Native iOS work; unverified. |
| Privacy | **Designed** | Discreet default; no health detail unless user opts in; **never** on lock screen unless user chooses. |
| Predictions on widget | **Not wired** | Would read the same on-device `cycle_math`; **no server**; pregnancy pauses. |
| Update cadence | **Not wired** | Refresh on app change + periodic; stale label. |

### Honest constraints

- A home-screen widget is **visible on a shared screen**; discreet mode exists.
- Widgets are **not medical**; no diagnosis; phase/day are estimates; hormones
  are never measured.
- No network in the widget; data comes from the encrypted on-device DB.
- **Not implemented/verified here.** Do not claim it ships.

## 2. In-app Flutter widgets (UI components)

The rebuilt UI is built from Flutter widgets. Specific component polish (e.g.
**bottom navigation**) is intentionally **left for your screen shares** — the
user said they will share screens and adjust UI; nothing here claims those
changes are done. Analyzer + tests must stay green after your edits.

## Suggested next step (needs you)

Confirm home-screen widgets (vs UI components); enable Windows Developer Mode;
provide/authorize a real Android test device; then wire `home_widget` + native
scaffolding behind the tested `WidgetSnapshot` contract.

# Contributing to Sakhi

Start with the [setup and review guide](docs/CONTRIBUTING.md). The [feature checks](docs/FEATURE_CHECKS.md) show which screens, tests and device checks belong together.

## Pick an area

| Change | Start here | Check before opening a PR |
| --- | --- | --- |
| Mobile experience | `app/lib/features/<feature>/presentation` | Test the corresponding flow, narrow screens, dark mode and reduced motion |
| Cycle estimates | `app/lib/features/cycle_tracking/domain` | Add a synthetic history to the domain tests, then check Home, Calendar, partner preview and reminders |
| Storage | `app/lib/core/database` | Test migration, backup, restore and deletion with synthetic records |
| Public website | `web/` and `tools/build-public.mjs` | Run `npm ci && npm test && npm run vercel-build` at the root, then serve `public/` |
| Guides | `docs/`, `research/` | Check generated links with `npm test` |

In `app/`, run `flutter pub get`, then `dart run build_runner build` after changes to providers or tables. Commit the regenerated Dart files with their sources. Run `flutter analyze` and `flutter test`. For intentional visual changes, inspect each diff before updating the screenshots with `flutter test --update-goldens test/screenshots_test.dart`.

Use fictional dates and names in examples, issue reports, screenshots and fixtures. Leave release signing and packaged downloads to maintainers.

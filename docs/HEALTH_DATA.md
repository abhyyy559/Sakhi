# Imported health data

Sakhi can read four types from Android Health Connect when the user opts in.
The app shows imported data separately from manual logs. It does not send
records to a Sakhi server, write them back, or use them to change predictions.

| Type | Unit | Display |
|---|---|---|
| Steps | Count | Total for the selected day |
| Sleep | Hours | Sessions ending that day |
| Hydration | Litres | Intake recorded in the source app |
| Exercise | Minutes | Sessions recorded for the day |

## What users can control

- Open Health Connect in Settings to review access and connect. Android
  may also request Activity Recognition for steps. Only authorized types
  are read. Missing data should stay absent.
- The Health Connect screen and the read-only Insights card label imported
  records. The app stores the imported cache in its encrypted database.
- Disconnecting clears that cache and stops future imports until the user
  reconnects. Android permissions can be managed separately in Health Connect.
  A disconnect leaves original records in the source app intact.
- The optional app lock protects the app as a whole. There is no separate PIN
  for individual imported records.

iOS HealthKit, direct wearable integrations and additional fields such as
heart rate or calories are outside this beta. The automated tests use a
stand-in for the OS. See [release checks](RELEASE_CHECKLIST.md) for the
remaining device tests.

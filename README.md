# RondiTrack Flutter

A Flutter mobile client for [RondiTrack](https://github.com/AndiswaMbonambi08/RondiTrack), a stokvel contribution and payout tracking project.

Built with **Dart, Flutter, Riverpod, GoRouter, Dio and Drift**, the application explores mobile authentication, group-level roles, local caching and contribution submission with persistent retry state.

**Status:** Development project with a mixture of API-backed features and fake repositories. It is not a production banking or payment application. Recording a contribution does not mean transferring money through a bank or payment gateway.

## What is in this repository?

- The Flutter application in `mobile/`.
- Android flavour configuration for dev, staging and prod.
- An iOS runner scaffold; Android is the release target defined by the reviewed workflows.
- API contract snapshots in `contract/`.
- Widget, unit, routing and architecture test files.
- CI, API-contract comparison and Android release workflows.

## Application areas

The source includes screens and supporting code for:

- Sign-in, registration and session restoration.
- Home summaries and stokvel details.
- Contribution cycles and contribution entry.
- Invite-code joining.
- An activity feed.
- Payout-order display using a fake repository.
- Profile, theme and locale-related functionality.

Feature presence in source is not a claim that every flow has passed an end-to-end test against the current API.

## API mode versus fake mode

`useFakes` is controlled by the compile-time `USE_API` value:

- `USE_API=true` selects API implementations where the feature provider supports them.
- If `USE_API` is absent or false, the switch selects fakes.

**Payouts are an exception:** `payoutRepository` currently returns `FakePayoutRepository` directly, even when API mode is enabled. Do not treat the payout screen as proof of complete backend integration.

The committed development configuration enables API mode. Some older sections of `mobile/README.md` describe earlier fake-only milestones; use the current provider implementations to establish which features are connected.

## Technology

| Area | Technology |
| --- | --- |
| Language | Dart, SDK constraint `>=3.13.5 <4.0.0` |
| UI | Flutter and Material |
| State and dependency management | Riverpod |
| Navigation | GoRouter |
| Networking | Dio |
| Local persistence | Drift / SQLite, shared_preferences |
| Refresh-token storage | flutter_secure_storage |
| Code generation | build_runner and associated generators |
| Localisation | Flutter localisation files for English and isiZulu |
| Tests | flutter_test, mocktail and supporting test tools |

Firebase, Sentry, notifications and image-related packages are declared dependencies. Their presence alone does not establish that their complete runtime integrations are initialised or working; verify the relevant feature before relying on it.

## Structure

```text
.github/workflows/       CI, contract comparison and release definitions
contract/                Committed API contract snapshots
mobile/
  android/               Android native project and flavours
  ios/                   iOS runner project
  config/                Compile-time environment configuration
  lib/
    app/                 App configuration, routing and shell
    core/                Networking, session, storage, money and shared UI
    features/            Feature-specific application/data/domain/UI code
    l10n/                Localisation resources
    observability/       Error-reporting and scrubbing-related code
  test/                  Tests and test support
  tool/                  Coverage, dependency and release utilities
```

## Run locally on Android

### Requirements

- A compatible Flutter SDK; the CI workflow currently pins Flutter `3.47.7`.
- Android SDK and an Android emulator or connected device.
- Git.
- The RondiTrack API and its database for API-backed flows.

Check your environment:

```bash
flutter doctor
```

### Install and generate code

```bash
git clone https://github.com/AndiswaMbonambi08/RondiTrack-Flutter.git
cd RondiTrack-Flutter/mobile
flutter pub get
dart run build_runner build
flutter gen-l10n
```

Generated files are referenced throughout the source. Generate them before analysis or running the app. Resolve any generation conflicts deliberately rather than removing files indiscriminately.

### Configure the backend address

Review `config/dev.json`. Its current values include:

```json
{
  "FLAVOR": "dev",
  "API_BASE_URL": "http://10.0.2.2:5051",
  "USE_API": "true",
  "REFRESH_COOKIE_NAME": "refresh_token"
}
```

For the Android emulator, `10.0.2.2` addresses the development host. Start the API on a reachable matching port, or adjust the configuration. If the API's Docker setup exposes port 8080, use that port rather than assuming 5051.

A physical device needs a reachable host address and appropriate network/firewall configuration. Check Android's development network-security configuration when using local HTTP.

```bash
flutter run --flavor dev --dart-define-from-file=config/dev.json
```

Configuration validation requires the native flavour and `FLAVOR` value to match, and requires non-empty `API_BASE_URL` and `REFRESH_COOKIE_NAME` values.

Use the sign-in form for credentials. Do not put real passwords, signing keys or backend secrets into committed configuration or Dart defines.

### Staging and production configuration

Staging and prod configuration files and Android flavours exist. Review their URLs before use: the committed prod URL `https://api.ronditrack.example` is a placeholder, not a live service address.

A flavour named `prod` does not establish production readiness. Signed builds and distribution also require the relevant private configuration and signing setup.

## Session handling

The source contains a session controller, networking/session interceptors and a refresh-token storage abstraction. The refresh-token store uses `flutter_secure_storage`; tests can use an in-memory implementation.

Validate login, refresh, sign-out, process restart and account switching against your current backend. The backend's refresh-cookie contract and token-rotation behaviour are dependencies of the mobile implementation.

## Contribution submission and retry state

`PaymentService` writes a pending contribution to the outbox before sending it. Subsequent attempts reuse the stored idempotency key, including attempts after restarting the app.

The implementation:

- Prevents concurrent sends of the same outbox entry within the service instance.
- Keeps some transient failures pending.
- Records a wait-until time after rate limiting.
- Removes successful or definitively refused entries.
- Expires entries after 48 hours.

This is persistent request/retry state, not a guarantee of automatic background synchronisation or successful money transfer. Its safety also depends on backend idempotency behaviour.

## Checks

Run from `mobile/`:

```bash
dart run build_runner build
dart format --output=none --set-exit-if-changed .
dart analyze --fatal-infos
flutter test
```

The reviewed CI workflow runs dependency installation, formatting checks, generation, analysis and Flutter tests. This documents the workflow configuration, not the result of its latest run.

The contract workflow compares `contract/openapi/v1.json` against `openapi/v1.json` in the API repository. That detects differences between committed snapshots; it does not query a running API or validate every handwritten DTO.

## Release workflow

The release workflow is triggered by `v*` tags and defines Android build/signing steps, a Sentry-symbol upload, Firebase staging distribution and artifact upload.

It requires repository secrets and variables for signing and distribution. Configure these outside source control. Review the workflow and `mobile/tool/release.ps1` before creating a release tag; the existence of this workflow does not mean an app has been published or successfully distributed.

## Known limitations and next steps

- Payouts remain fake-backed regardless of API mode.
- `mobile/README.md` contains duplicated milestone notes and outdated instructions, including earlier seed-password and fake-only guidance. It is useful historical context, not one consistent current setup guide.
- Handwritten API DTOs and contract snapshots need coordinated updates when the backend changes.
- Backend availability and address configuration are required for API-backed features.
- Staging/prod endpoints, signing and service configuration require environment-specific setup.
- iOS flavour configuration and runtime behaviour need separate validation; the reviewed release workflow targets Android.
- Committed generated build reports and backup files, such as the Gradle `.bak` file, deserve repository cleanup.
- Offline retry behaviour, session transitions and real API compatibility should be verified on a device before making end-to-end reliability claims.

## Project scope

RondiTrack Flutter demonstrates mobile client architecture around a real-world group savings workflow. The focus is on clear feature boundaries, explicit fake/API behaviour, testable state and documenting the remaining integration work.

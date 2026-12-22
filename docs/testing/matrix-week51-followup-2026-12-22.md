# N42Chat Matrix follow-up

Date: 2026-12-22

## Verified

- Production homeserver `m.si46.world` now runs Tuwunel `2.1.1` from the pinned image digest `sha256:9f6c4e472b63fb0be4c81ad346c32cd596adc9a4370e7b455a7d4c481d869c42`.
- The homeserver container is healthy with zero restarts after the cutover.
- The recovery archive was created before the cutover and its SHA-256 was verified as `1bc7509bc0fdaf647dc2ee82063ea2805fe92788c379a374bf2e66ff6cc7a61c`.
- Public federation version, password/token login discovery, Matrix client discovery and LiveKit discovery return successfully.
- The production WebRTC stack now runs LiveKit `v1.14.1`, coturn `4.19.2-r0`, and `lk-jwt-service` `v0.10.1`, all pinned by image digest. LiveKit and TURN remained healthy after recreation, and the public LiveKit route returned successfully.
- The focused client suite passed 14 tests covering media URL authentication, MatrixRTC token routing and locked/deactivated sync recovery.
- The full `tool/test_chat_recovery.sh` suite passed 754 tests after the toolchain upgrade.
- Media helpers keep access tokens out of URLs and only attach an `Authorization` header to the homeserver origin.

## Compatibility boundary

- The server still advertises Matrix protocol through `v1.19`. It does not advertise `v1.20`, so Delayed Events, Sticky Events or MatrixRTC 1.20 support must not be claimed as production capabilities.
- The plugin remains on Matrix Dart SDK `16.0.1` with Vodozemac `0.9.0`. The focused tests pass against the upgraded homeserver path, but this is not a full cross-device E2EE or physical-device acceptance.
- The Matrix push path still returns HTTP 500 for existing registered pushers. This warning predates the homeserver upgrade and remains an open service issue. It was not hidden by the upgrade.
- `lk-jwt-service` `v0.11.0` was not deployed because it removes standalone mode and requires an Application Service migration. The current deployment uses the compatible security release `v0.10.1` until that migration is tested separately.
- `facebook_auth_desktop` has no Windows implementation. The Flutter warning is retained because adding a Windows declaration without a native implementation would create a false capability.

## Next acceptance work

1. Fix and verify the push gateway with a real APNs and FCM delivery probe.
2. Run two-device encrypted messaging and key-backup recovery against Tuwunel 2.1.1.
3. Run media upload/download, MatrixRTC call setup and TURN relay probes.
4. Recheck the advertised protocol versions before any Matrix 1.20 client change.
5. Add a real Windows Facebook implementation only if Windows login is a product requirement.

# Android Release System for Future Apps

This directory is the reusable permanent-release standard for new Android apps in `Fireworkstars46/App-Builds`.

It does **not** weaken or replace `MASTER_RULES.md`. The master rules remain authoritative. This system exists to make the normal Android release process repeatable and much less manual after each app's one-time signing identity is established.

## Default for future new personal Android apps: shared permanent signer

Use the single environment `android-shared-permanent` for genuinely new personal Android apps only. Establish and recover its key once using the full master-rule backup gate. The shared public metadata lives in `shared-signing/signing/EXPECTED_SIGNER_SHA256.txt` and `shared-signing/signing/BACKUP_RECOVERY_STATUS.txt`. Both start pending; do not change to PASS until real durable backup recovery is verified. The environment must contain the four standard secrets listed below. Restrict deployment to trusted branches where supported; review source before signing. The same key across apps increases the impact of loss or compromise.

For each new shared-key app:
1. Choose a unique permanent package ID and retain its separate project identity.
2. Copy the project release templates; add `SIGNING_MODE="shared"` to the release config and pin the verified shared fingerprint in the project's `signing/EXPECTED_SIGNER_SHA256.txt`.
3. Use `templates/android-release-shared-caller.yml` and the shared environment. The project's recovery gate uses the central verified evidence; do not fabricate a separate per-project PASS.
4. The workflow requires the shared environment, matching fingerprints, verified central recovery and the actual APK signer. Existing apps keep their dedicated key and current workflow; do not migrate them to shared mode. If a separate signer is needed, use the dedicated procedure below.

The initial shared setup is still pending until the user completes durable backups, actual recovery verification and secret configuration. GitHub Secrets alone are not backups.

## Dedicated signing procedure (existing apps and exceptions)

For each app that requires its own dedicated signer, the one-time setup is:

1. Choose the permanent package ID before the first long-lived installable release.
2. Create one permanent release keystore for that app. Do not reuse a debug/CI key as the permanent identity.
3. Keep at least two durable recovery copies outside GitHub, ChatGPT attachments, `/mnt/data`, temporary CI artifacts, and other ephemeral storage.
4. Perform one real recovery test from a backup copy and record only the safe public SHA-256 certificate fingerprint.
5. Create a GitHub Environment for that app containing the standardized private signing secrets.
6. Copy the template release metadata into the app source tree.
7. Add a tiny caller workflow that points to the app source folder and its GitHub Environment.

After that, normal future Builds reuse the same package ID and signer. The shared workflow builds the APK, checks the package/version/signer, generates a checksum, and can create a permanent GitHub Release automatically.

## Standard GitHub Environment secrets

Dedicated apps use their own GitHub Environment (for example `android-example-app`); new shared-mode apps use `android-shared-permanent`. Both use these same secret names:

- `ANDROID_RELEASE_KEYSTORE_B64`
- `ANDROID_RELEASE_STORE_PASSWORD`
- `ANDROID_RELEASE_KEY_ALIAS`
- `ANDROID_RELEASE_KEY_PASSWORD`

The values are app-specific for dedicated environments and shared only within the dedicated shared-key environment.

The GitHub copy is for automated signing only. It does **not** replace the required durable recovery backups.

## Standard project files

Copy these template files into every new Android app source tree:

- `release/RELEASE_CONFIG.env`
- `release/RELEASE_NOTES.md`
- `signing/EXPECTED_SIGNER_SHA256.txt`
- `signing/BACKUP_RECOVERY_STATUS.txt`

The project build script must read these environment variables for its `release` signing config:

- `ANDROID_RELEASE_KEYSTORE`
- `ANDROID_RELEASE_STORE_PASSWORD`
- `ANDROID_RELEASE_KEY_ALIAS`
- `ANDROID_RELEASE_KEY_PASSWORD`

The release build must fail closed if those values are unavailable. Never generate a replacement key automatically.

## Shared workflow

The reusable workflow is:

`.github/workflows/android-release-reusable.yml`

It performs these release gates:

- validates the release contract and required metadata;
- refuses release while backup/recovery status is not `PASS`;
- validates signing mode, environment, and central recovery evidence when shared mode is selected;
- reconstructs the selected permanent signing keystore only in the temporary GitHub runner from an Environment secret;
- builds `assembleRelease`;
- verifies package ID;
- verifies `versionName`;
- verifies `versionCode`;
- verifies the APK signing certificate SHA-256 fingerprint;
- generates SHA-256 for the APK;
- uploads a short-lived verification artifact;
- optionally creates the permanent GitHub Release;
- refuses to overwrite an existing tag/release;
- removes the temporary runner keystore at the end.

## Build history

Every changed installable revision must use the next legitimate Build/versionCode. Never reuse a Build number for changed APK bytes. Existing historical release tags/assets must remain immutable.

## Permanent APK location

The intended permanent downloadable APK lives as a GitHub Release asset. Chat files and Actions artifacts are convenience/testing copies only.

## Important limitation

This system deliberately cannot make the first permanent signing identity fully hands-off. The private key must have durable user-controlled recovery backups and a real recovery test before the first permanent release. That one-time safety gate protects future in-place Android updates.

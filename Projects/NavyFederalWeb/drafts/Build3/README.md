# Navy Federal web access v1.0 Build 3 (unofficial)
Unsigned personal-use candidate for Sideloadly, not a native bank app or endorsed product.

Changes: direct automatic website presentation on cold launch, no launcher step; Safari-native toolbar collapsing enabled. The system-controlled browser address and security controls are not forcibly hidden. Done dismisses to a simple recovery page, with explicit reopen and external Safari fallback. Retains the same official-site URL, no credential handling or web scripting, existing app icon bytes, name, version and original bundle ID `com.fireworkstars46.bankwebaccess`, iOS 16 minimum.

Build uses exact Build 2 source archive and icon assets, checked against Build 2 SHA-256. No signing is performed in CI. The user's existing Sideloadly automatic bundle-ID strategy and Apple account/team are required for updates. The installed effective application identifier has not been independently verified; verify in-place update on device. The unsigned Sideloadly exception in MASTER_RULES.md applies. Never include passwords or private keys.

Physical iPhone launch, toolbar collapsing, website login/MFA and update installation require device testing. Until applicable checks and permanent archive verification are complete: NOT DONE.
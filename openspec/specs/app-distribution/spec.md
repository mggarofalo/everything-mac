# app-distribution Specification

## Purpose

Defines how EverythingMac is installed, updated and released: the package installer helper, Sparkle updates, the stamped version string, release and preview builds, and the local install script.

## Requirements

### Requirement: Installer helper
The signed installer package SHALL run a temporary helper with administrator rights that installs only to `/Applications/EverythingMac.app` on the startup disk. The helper SHALL refuse to run unless it runs as root with exactly one argument, the incoming app, and SHALL NOT install a lasting privileged helper. It SHALL NOT read or delete index or preference data.

#### Scenario: Wrong invocation
- **WHEN** the helper runs without root rights
- **THEN** it fails with `Install EverythingMac on the current startup disk in /Applications.`

### Requirement: Incoming app verification
The helper SHALL take the trusted team from its own signature, which SHALL be a 10-character team ID. It SHALL accept the incoming app only when its bundle identifier is `com.everythingmac.app` and its `CFBundleVersion` is a positive integer. The app and its 3 executables SHALL each pass strict validation against an Apple-anchored requirement for that team and the expected identifier.

#### Scenario: Expected identifiers
- **WHEN** the helper validates an incoming app
- **THEN** it checks `EverythingMacIndexingService` as `com.everythingmac.app`, `EverythingMacSearchService` as `EverythingMacSearchService` and `everythingmac` as `com.everythingmac.cli`

#### Scenario: Tampered app
- **WHEN** the package's app has a modified executable
- **THEN** installation fails with `The application package failed verification.` and the installed app is unchanged

### Requirement: No downgrades
The helper SHALL refuse an app whose `CFBundleVersion` is lower than the installed one, with `A newer version of EverythingMac is already installed.` An equal build number SHALL be allowed.

#### Scenario: Older package
- **WHEN** build 30 is installed over build 31
- **THEN** installation fails and build 31 stays

### Requirement: Atomic replacement with rollback
The helper SHALL copy the incoming app into a private `.EverythingMac-install.XXXXXX` directory in `/Applications` and validate the copy. It SHALL then stop the old processes, exchange the staged and installed bundles in one atomic rename, and validate the installed result. If that validation fails it SHALL swap the old app back. If the rollback fails it SHALL keep the backup and report its path.

#### Scenario: Validation fails after the swap
- **WHEN** the installed bundle fails validation
- **THEN** the previous app is restored at `/Applications/EverythingMac.app`

### Requirement: Stopping the old app
Before replacing the app, the helper SHALL find every non-root user running one of the bundle's executables, plus the console user. For each it SHALL boot out the current and retired launch agents and confirm they are gone. It SHALL then send SIGTERM to remaining processes whose executable path is in the installed bundle, wait up to 3 seconds, and send SIGKILL.

#### Scenario: Process will not stop
- **WHEN** a bundle process is still running 2 seconds after SIGKILL
- **THEN** installation fails with `EverythingMac could not be stopped. The existing app was not replaced.`

### Requirement: Relaunch after installing
After a successful or failed replacement, the helper SHALL reopen the app for each affected user.

#### Scenario: App running during an update
- **WHEN** the person installs an update while the app and services run
- **THEN** they are stopped, the app is replaced, and the app reopens

### Requirement: Update feed and verification
The app SHALL check for updates with Sparkle from `https://github.com/mggarofalo/everything-mac/releases/latest/download/appcast.xml`. It SHALL require a signed feed and verify each update against its embedded EdDSA public key before extracting it. It SHALL disable feed JavaScript and automatic installation. Installing an update SHALL use the same signed package and require administrator authorisation.

#### Scenario: Unsigned feed
- **WHEN** the downloaded appcast has no valid signature
- **THEN** no update is offered

### Requirement: Update checks are opt-in
Automatic update checks SHALL be off by default and SHALL be switchable in Settings > General > Updates. **Check for Updates…** SHALL appear in the app menu and in Settings, disabled while a check cannot start. The indexing and search services SHALL NOT check for updates.

#### Scenario: Default
- **WHEN** a new installation runs for a week
- **THEN** it has made no update request unless the person asked for one

### Requirement: Version display
Each app build SHALL stamp `EverythingMacBuildVersion` into its `Info.plist` as the semantic version followed by the first 8 characters of the source commit in parentheses. It SHALL add `-dirty` when the worktree had uncommitted changes, and use `revision unknown` when there is no Git history. The About panel and Settings > General > Updates (`Installed version`) SHALL show this string.

#### Scenario: Dirty build
- **WHEN** the app is built from a worktree with an uncommitted change
- **THEN** the version reads like `0.12.0 (b4b1d130-dirty)`

### Requirement: Release build prerequisites
`scripts/build-dmg.sh --release` SHALL require `SPARKLE_BIN_DIR` and a 10-character `DEVELOPER_TEAM_ID` before building. It SHALL select the one Developer ID Application identity for that team, or the one named by `DEVELOPER_ID`, and SHALL validate the `notarytool` profile named by `NOTARY_PROFILE`, default `everythingmac-notary`.

#### Scenario: Two identities
- **WHEN** Keychain holds two Developer ID Application identities for the team and `DEVELOPER_ID` is unset
- **THEN** the release build stops and lists both identities

### Requirement: Release artefacts
A release build SHALL produce a universal `arm64` and `x86_64` app and confirm its signing team. It SHALL produce a signed, notarised and stapled package that passes Gatekeeper, and a notarised and stapled DMG containing it that also passes. It SHALL write SHA-256 files for both and a signed `appcast.xml` under `dist/`. Any failed step SHALL stop the build.

#### Scenario: Notarisation rejected
- **WHEN** Apple rejects the package
- **THEN** the script stops and no DMG is produced

### Requirement: Preview builds
`scripts/build-dmg.sh --preview` SHALL sign with the local Developer ID identity, skip notarisation and timestamps, and add `-preview` to artefact names.

#### Scenario: Preview
- **WHEN** the person runs a preview build of 0.12.0
- **THEN** `dist/EverythingMac-0.12.0-preview.dmg` is produced without notarisation

### Requirement: Local install script
`scripts/build-dev.sh` SHALL build a signed Release app, verify its signatures in a staging directory in `/Applications`, move the old app aside and install the new one. It SHALL restore the old app if the move or the post-install verification fails. It SHALL then restart each registered agent whose registration points at the expected program, and only print a note for a stale registration.

#### Scenario: Verification fails
- **WHEN** the installed bundle fails signature verification
- **THEN** the script restores the previous app and exits with status 1

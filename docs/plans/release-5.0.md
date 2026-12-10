# Release plan: SoqlX Rebooted 5.0

Agreed 2026-12-10. Target: first public release in March 2027.
Tracked on GitHub as milestones and issues #3 to #20, #22 and #23:
https://github.com/True-and-Proper/SoqlX/milestones

## Rule: feature freeze

Only the work below ships before 5.0. The Apex/LogViewer restyle, the schema rebuild and the
single-window org switcher are cut unless already done. Everything else can ship in an update;
the choices below cannot.

## Choices that can't change after the first release

- Bundle ID `me.russellbrown.SoqlXRebooted` (domain russellbrown.me)
- Sparkle EdDSA key, backed up in at least two places. Losing it strands every install.
- Update feed `https://russellbrown.me/soqlx/appcast.xml`
- URL scheme `soqlxr://` (`soqlx://` collides with upstream SoqlX)
- Exported file types `me.russellbrown.soql`, `me.russellbrown.anon.apex`
- Apple Team ID
- Integer `CFBundleVersion` that only goes up
- Minimum macOS version

## Login: why there is no built-in key

Salesforce disabled creating new connected apps in Spring '26. External Client Apps only
authenticate in an org where they exist or arrive via a managed package, and orgs now block
uninstalled connected apps for most users. One built-in key that works in any org is no longer
available to a new app, and upstream's key (Simon Fell's connected app) must not ship. So:

1. Primary: sign in with an existing Salesforce CLI login (`sf org list` / `sf org display`).
2. Fallback: a consumer key per org, entered when adding the org.
3. A clear message when an org blocks the app, pointing to 1 and 2.
4. A packaged External Client App later, only if users ask for it.

## Milestones

### December 2026: green build and identity
- #3 Branch builds and tests pass in CI (draft PR #2); fix the 6 `QueryResultTableTest` failures
- #4 Apple Developer Program enrollment (Russell; on the critical path for February)
- #5 Stop checking upstream's update feed
- #6 Remove Simon's team ID, test bundle ID and xcuserdata
- #7 Stop claiming upstream's file types
- #8 Help, about, credits and readme point at this fork
- #9 Find about 10 beta testers (Russell)
- #22 Full OFL licence text for the bundled fonts

### January 2027: login and updates
- #10 Bundle ID and keychain label
- #11 Sign in with Salesforce CLI login
- #12 Consumer key per org
- #13 Clear error when an org blocks the app
- #14 `soqlxr://` scheme and remove Simon's key (must land together)
- #15 Generate and back up Sparkle keys (Russell)
- #16 Sparkle 2 with our own key and feed; integer build number
- #23 Fragaria submodule deployment target

### February 2027: release pipeline and beta
- #17 Tag-triggered workflow: build, Developer ID sign, notarize, staple, GitHub Release
- #18 Signed appcast published to russellbrown.me
- #19 Beta 1, then beta 2. Pass = beta 2 arrives through the in-app updater.

### March 2027: 5.0
- #20 Confirm the choices above, tag `v5.0`

Full inventory of upstream identity in the code: see the identity audit attached to the project
(summarised in issues #5 to #8, #10, #14, #16).

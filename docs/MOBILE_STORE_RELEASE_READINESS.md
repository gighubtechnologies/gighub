# Gighub mobile store release readiness

Status: release planning only. This document does not claim that Android or iOS builds are ready for store submission.

## Current repository audit (2026-12-12)

- The app is a React + Vite web application.
- `capacitor.config.ts` exists with app ID `ug.co.gighubtechnologies.gighub`, app name `Gighub`, and web output directory `dist`.
- The default `package.json` does not declare `@capacitor/core`, `@capacitor/cli`, `@capacitor/android`, or `@capacitor/ios`, and has no Capacitor platform scripts.
- No Android Gradle project or iOS Xcode project is present in the repository.
- `public/site.webmanifest` still contains the old display names `MyWebSite` and `MySite`. The current HTML references `/manifest.json`; this needs reconciliation with the actual public assets.
- The existing wallet deposit and withdrawal UI is fail-closed. The payment flow must not be represented as live or functional in store screenshots or review notes until the secure payment and escrow flow is completed.
- The Eversend webhook receiver is in a separate draft PR; it has not been deployed or tested against an Eversend-approved non-production environment.

## Work required before store submission

### 1. Capacitor/native projects
- Pin compatible Capacitor package versions and update the lockfile using the package manager.
- Add Android and iOS platforms and commit generated native projects.
- Configure Android application ID and iOS bundle identifier consistently.
- Configure app icons, launch/splash assets, status bar, safe areas, keyboard behavior, deep links, and app URL handling.
- Verify authentication redirects, file uploads, notifications (if used), camera/location permissions (only if required), and external links in native WebViews.
- Build Android App Bundle (AAB) and iOS archive on supported native build environments.

### 2. Product and policy readiness
- Publish a public privacy policy and support/contact page on the Gighub domain.
- Complete Google Play Data safety and Apple App Privacy disclosures based on actual SDK/network behavior.
- Prepare store title, descriptions, category, age rating, screenshots, feature graphic, app icon, and review instructions.
- Confirm account deletion and data export/deletion flows where required by store policy.
- Ensure user-generated content moderation, reporting/blocking, and support processes are available if users can post gigs, messages, reviews, or other content.
- Review marketplace/payment wording and consumer disclosures for the Uganda launch market.

### 3. Payments and escrow release gate
- Keep Eversend collection and payout operations disabled until the account's exact API product, webhook contract, approved test process, and Uganda payment rails are confirmed.
- Complete BlindPay's authoritative escrow/release contract and ledger before enabling deposits, escrow funding, or payouts.
- Verify webhook signatures, idempotency, transaction lookup/reconciliation, duplicate and replay handling, failure/reversal handling, and audit trails.
- Never mark a job funded or a provider paid based solely on a browser response or an unverified webhook.
- Do not run live-money tests without explicit approval and a provider-approved controlled test process.

### 4. Release verification
- Run lint, typecheck, unit/integration tests, production web build, Android debug/release builds, and iOS archive validation.
- Test on physical Android and iPhone devices, including login/logout, navigation, poor network, app resume, and payment-disabled states.
- Complete internal testing, store review, and staged rollout before public release.

## Safety and deployment status
- No production Supabase schema, data, or secrets were changed by this audit.
- No production Vercel deployment was made.
- No live Eversend collection, payout, or wallet transfer was initiated.
- No Apple or Google store submission was made.
- Native project generation and package installation are not yet complete.

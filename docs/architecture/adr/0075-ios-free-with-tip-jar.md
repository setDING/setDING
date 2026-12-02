# ADR-0075: setDING is free, with a voluntary tip jar in the app stores

- **Status:** Accepted
- **Date:** 2026-12-01

## Context

iOS reaches users through TestFlight (ADR-0073) and, later, the App Store. The
Apple Developer Program costs the owner 99 USD a year (about CHF 85); the owner
wants iOS to cover that fee. Every other channel is free: Android (Google Play,
ADR-0067, and the APK), Windows, Linux, macOS (GitHub Releases, ADR-0072), the
web client, and the code is MIT licensed.

Forces:

- setDING is a tool for a whole band. Members on different platforms use the
  same sets; a price that only some of them pay, and that falls on members who
  only play along, is a barrier exactly where the app spreads.
- The app is useless without an invitation to an organization on a server. A
  paid download that shows only a sign-in screen invites bad reviews and refunds.
- TestFlight is always free for testers, so a store price is easy to avoid and
  would make TestFlight a second, free distribution channel.
- Apple does not let individual developers link to outside donations from an
  iOS app (App Review guideline 3.1.1); money inside the app goes through
  in-app purchases.
- Selling anything on the App Store (a price or an in-app purchase) needs the
  Paid Apps Agreement (bank, tax forms) and makes the owner a **trader** under
  the EU Digital Services Act, whose contact details the EU stores show.

## Decision

- **The iOS app is free** in the App Store, like every other channel.
- A **voluntary tip jar**: three **consumable** in-app purchases (about CHF 3,
  6 and 12), the product IDs `app.setding.tip.small`, `app.setding.tip.medium`
  and `app.setding.tip.large`, the same in App Store Connect and the Play
  Console. A tip **unlocks nothing**; it is thanked and finished, and can be
  given again. Prices and their localised display come from the store, never
  from the app.
- The tip jar is offered in iOS installs from **Apple** (the App Store,
  TestFlight and App Review) and, since 2026-12-02, from **Google Play**
  (ADR-0067): not in debug builds from Xcode, not in the APK from Obtainium
  or GitHub, not on the desktop or the web. App Review runs the build against
  the sandbox like TestFlight and must find the purchases it reviews; in
  TestFlight a tip costs nothing.
- It is the section **"Support setDING"** in *Storage & info*, above *Help &
  info*: one sentence that the app is free and a tip unlocks nothing, and an
  entry that opens a dialog with the three tips and their prices.
- **Telling a store install apart** at start, through the channel
  `app.setding/install_source`: on Android the installer of the package
  (`com.android.vending`, ADR-0067); on iOS the App Store receipt of a
  release build (`receipt` in the App Store, `sandboxReceipt` in TestFlight,
  App Review and builds from Xcode). The receipt is read from its file name,
  without the network; `AppTransaction` may have to fetch it from Apple
  first.
- Implemented with the Flutter `in_app_purchase` plugin (StoreKit, Google Play
  Billing) behind the interface `TipStore`, with a fake for tests. The store
  is listened to from the start, so a purchase a previous run left open is
  finished too; every transaction is finished, none is restored.
- **Before the first App Store release** (#1394), not for TestFlight.
- The owner signs the Paid Apps Agreement, joins the App Store Small Business
  Program (15 % commission instead of 30 %) and declares trader status; for
  Google Play, a payments profile in the Play Console (15 % service fee on the
  first USD 1 million a year), and the developer's address is shown for apps
  with in-app purchases. Apple and Google collect and remit VAT in most
  countries; income tax on the proceeds is the owner's own matter.
- The website may point to other ways to support the project; the apps from
  the stores do not link to them (App Review guideline 3.1.1, Google Play's
  payments policy).

## Alternatives considered

| Option | Pros | Cons |
|---|---|---|
| **Free with a tip jar** (chosen) | No barrier for band members, consistent with every other channel, no refunds for an app that needs an invitation, allowed by App Review | Income uncertain; StoreKit code, six languages, screenshots, sandbox testing |
| Paid upfront (e.g. CHF 3) | No code in the app, predictable per download (about CHF 2.35 net, about 40 sales a year cover the fee) | Every band member pays first; buyers without an invitation get nothing; free on TestFlight and every other platform anyway; Family Sharing does not cover bands |
| Subscription | Recurring income | Apple expects ongoing added value; out of place for an open source app with no extra service |
| Free, donation link only on the website | No code, no agreement with Apple | Users of the iOS app never see it; a link in the app is not allowed |
| Free, fee paid by the owner | Nothing to do | Does not meet the owner's wish |

## Consequences

- iOS users get the same app as everyone else; tips are optional.
- The owner must keep the Paid Apps Agreement and its tax forms valid, and the
  EU stores show the owner's contact details (a business address or post box
  is possible).
- The app gets a platform-specific feature: the iOS build needs to know whether
  it runs from the App Store (not TestFlight, not a pre-release).
- New UI texts in all languages, a screenshot and a website section (ADR-0030);
  the privacy policy says that Apple processes the payment and setDING
  receives no payment data.
- If tips do not cover the fee, the decision can be revisited (for example a
  price for a later "pro" feature); that would be a new ADR.

## Decision log

- 2026-12-01: Proposed (#1394) after the owner's wish to cover the Apple
  Developer Program fee on iOS.
- 2026-12-01: Accepted by the owner.
- 2026-12-02: Google Play gets the tip jar too, on the owner's decision
  (#1394); it was out of scope before. Resolved open points: the product IDs
  and amounts, the place (its own section in *Storage & info*), and telling
  an App Store install from TestFlight (the name of the receipt).
- 2026-12-02: Shown in TestFlight too, on the owner's decision (#1394): App
  Review runs the build against the sandbox like TestFlight and would not
  find the tip jar, so hiding it in TestFlight would hide it from the
  review.

## Open points

- `appStoreReceiptURL` is deprecated since iOS 18 in favour of
  `AppTransaction`; it still works. Move to `AppTransaction.environment` once
  it can be read without waiting for the network at start.

# App Store listing

The App Store listing of `app.setding` (iOS, ADR-0073, ADR-0075) in the layout
of fastlane deliver, and the answers for App Store Connect's forms. The texts
are typed into App Store Connect by hand; **update this file and App Store
Connect together** when the app starts to collect other data, asks for a new
permission or adds purchases. Status of 2026-12-01 (version 0.25.0).

| File | Limit | Content |
|---|---|---|
| `<locale>/name.txt` | 30 | App name |
| `<locale>/subtitle.txt` | 30 | Subtitle (*App Information*) |
| `<locale>/promotional_text.txt` | 170 | Promotional text, changeable without a review |
| `<locale>/description.txt` | 4000 | Description: the Google Play text without what iOS lacks (MIDI, `website/src/content/docs/live/keyboard.mdx`) |
| `<locale>/keywords.txt` | 100 | Keywords, comma-separated without spaces; no words of the name or subtitle |
| `<locale>/support_url.txt`, `marketing_url.txt`, `privacy_url.txt` | | URLs |
| `<locale>/images/iphone/`, `ipad/`, `mac/` | | Screenshots (git-ignored, [rendered on demand](../README.md#screenshots)) |

`de-DE` is the primary language, `en-US` the second one. The texts must
describe only what the iOS app does (App Review guideline 2.3.1): when a
feature is missing on iOS, leave it out here, not in the Play text.

## App Information

| Field | Answer |
|---|---|
| Name | `setDING` |
| Primary language | German |
| Bundle ID | `app.setding` |
| Category | Music; secondary: Productivity |
| Content rights | No third-party content: the only song the app brings (*Late Train Home*, `app/lib/data/demo_song.dart`) is the project's own; songs of the bands are their content |
| License agreement | Apple's standard EULA (compatible with the MIT licence: it covers the store build, the code stays MIT) |
| Copyright | `2026 The setDING authors` (as in `LICENSE`) |

## Age rating

**4+**, no override, not *Made for Kids* (like Google Play, the app is not
designed for children under 13).

- In-app controls (parental controls, age assurance): **No**.
- Unrestricted web access: **No**; links open in the device's browser.
- User-generated content: **No**; songs and sets are only seen by invited
  members of the same organization, nothing is distributed broadly.
- Social media, messaging and chat, advertising: **No**; a mistake report is
  not a chat.
- Every content question (violence, sexuality, language, substances,
  gambling, contests, medical): **None**. Song lyrics come from the bands.

## Pricing and availability

Free (ADR-0075), without in-app purchases: the tip jar is deferred (#1394),
so the owner declares the status under the EU Digital Services Act as **not
a trader** and the App Store shows no name or address. Switch off *iPhone
and iPad Apps on Apple Silicon Macs*: the macOS app is distributed on its
own (ADR-0072).

## App Review Information

Sign-in required. The review account is the one of Google Play
([`console.md`](../play/console.md#app-access)) on `api.setding.app`; its
password is not in the repository. Notes:

> Sign in under Settings → Account & sync. The organization "Review" has a
> band with songs and a set; open the set and tap Play for the live mode.
> Songs and sets are only visible to invited members of the same
> organization; there is no public content. The camera is only used to scan
> the QR code of an invitation.

Contact: `info@setDING.app`.

## App Privacy

Derived from the Data safety answers of Google Play
([`console.md`](../play/console.md#data-safety)): without an account nothing
leaves the device.

- **Tracking:** No.
- **Data linked to the user**, purpose *App Functionality* only:
  - Contact info: name, email address;
  - Identifiers: user ID;
  - User content: other user content (songs, sets, annotations, mistake
    reports), photos or videos (the screenshot of a mistake report), and
    PDF attachments as other user content;
  - Usage data: product interaction (the play history of sets).
- **Not collected:** location, contacts, health, financial info, browsing and
  search history, diagnostics, device IDs, audio (no recording).

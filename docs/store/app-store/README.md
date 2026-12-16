# App Store listing

The App Store listing of `app.setding` (iOS, ADR-0073, ADR-0075) in the layout
of fastlane deliver, and the answers for App Store Connect's forms. The texts
are typed into App Store Connect by hand; **update this file and App Store
Connect together** when the app starts to collect other data, asks for a new
permission or adds purchases. Status of 2026-12-05 (version 0.25.0).

| File | Limit | Content |
|---|---|---|
| `<locale>/name.txt` | 30 | App name |
| `<locale>/subtitle.txt` | 30 | Subtitle (*App Information*) |
| `<locale>/promotional_text.txt` | 170 | Promotional text, changeable without a review |
| `<locale>/description.txt` | 4000 | Description: the Google Play text without what iOS lacks (MIDI, `website/src/content/docs/live/keyboard.mdx`), opened by the use without an account (see [App Review Information](#app-review-information)) |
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

The app works without an account (the local library, sets, live mode); an
account only adds sharing within a band. **The listing and the notes must say
so first**: an app that only invited people can use belongs, for App Review,
into another distribution channel (guideline 3.2, *Other Business Models*).
Subtitle, promotional text and the first section of the description therefore
name the use on your own, and the description says how a band gets an
organization (on request at `info@setDING.app`, or its own server).

- **Sign-in information:** tick *Sign-in required*, because only then App
  Store Connect takes a user name and a password; the notes say that the
  account is optional. The review account is an admin of the organization
  "Apple Review" on `api.setding.app`, whose band has a set with songs; its
  password is not in the repository. If a reviewer deletes it while testing
  the account deletion, create it again from a founder invitation
  (`make server-founder-invite`, as for Google Play:
  [`console.md`](../play/console.md#app-access)).
- **Attachment:** a screen recording on a physical device, which App Review
  asks for with a first submission (see below). It is not in the repository.
- **Contact:** `info@setDING.app`.

Notes (4000 characters at most):

```text
SCREEN RECORDING
See the attached video, recorded on an iPad with iPadOS 26.5. It starts with
launching the app and first shows the use without an account. Then I open a
band invitation, create a new account with it and join the band, which gives
access to the band's songs and sets. Accounts that join by invitation start
as members: they can view and play, but not edit songs or sets. The video
ends with deleting this account in the app.

1. PURPOSE AND AUDIENCE
setDING shows musicians the chords and lyrics of their songs on stage. It
replaces paper folders: songs are kept in the open ChordPro format, can be
transposed with one tap, are arranged into sets and played in a full-screen
live mode that works offline. The audience is any musician: on their own, or
as a member of a band, school, church or any other organization with multiple
bands.

2. SETUP AND ACCESS
No account is needed. After the introduction, the app opens the local library
with one sample song. Import or write songs, build a set under "Sets" and tap
"Live". Without an account, nothing leaves the device.

An account is optional and only adds sharing within a band. To review it,
sign in under Settings > Account & sync with the credentials provided. This
account is an admin of the organization "Apple Review", whose band has a set
with songs; open the set and tap Play for the live mode.

New accounts on our server are created in the app from an invitation by a
band's admin (link or QR code), as shown in the video. A band that wants its
own organization on our server asks us for one (info@setding.app) or runs the
open-source server itself. An account is deleted in the app under
Settings > Account & sync > Delete account.

3. EXTERNAL SERVICES
Only our own sync server (api.setding.app, open-source PocketBase, hosted at
Infomaniak in Switzerland). No third-party sign-in, no payment processor, no
analytics, no advertising, no AI services. Bands may also run the open-source
server themselves and enter its address in the app.

4. REGIONS
The app works the same in all regions. The interface is available in German,
English, French, Italian, Spanish and Portuguese.

5. CONTENT AND RIGHTS
The app ships with a single sample song written by the project itself. All
other songs are entered or imported by the users. Shared songs and sets are
visible only to invited members of the same organization; there is no public
content, no feed and no messaging. The admins of an organization can remove
songs and members. The camera is only used to scan the QR code of an
invitation. The microphone is only used by the tuner on the overview; the
sound is analysed on the device, never recorded or sent.

6. PURCHASES AND DISTRIBUTION
The app is free, with no in-app purchases and no paid content. It is open
source under the MIT licence. It is not limited to specific organizations:
anyone can download it and use it on their own device.
```

### Information request of the first submission

On 2026-12-04 App Review answered the first submission with *Guideline 2.1 –
Information Needed*, a request and not a finding against the app: a screen
recording on a physical device with the latest operating system, starting
with the launch of the app and showing registration, sign-in and account
deletion, and in the notes the purpose and audience, the access to the main
features, the external services, regional differences and the rights to the
content. The notes above answer these points in that order. Keep them
current: a new external service, a purchase or an open registration changes
the answers, and the recording is made again when the flow it shows changes.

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

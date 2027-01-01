/// The tables of the local database (ADR-0001), declared for drift; the
/// database itself and its migrations are in database.dart.
library;

import 'package:chordpro/chordpro.dart' show ChordView, Subdivision;
import 'package:drift/drift.dart';

import 'band_role.dart';
import 'database.dart' show localOwnerId;
import 'database_converters.dart';

/// An organization from the server (ADR-0017); owns the song library that
/// its bands share (schema 4).
@DataClassName('OrganizationEntry')
class Organizations extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  /// The organization is no longer available to this device.
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Membership of a user in an organization, cached from the server
/// (schema 4).
@TableIndex(name: 'org_memberships_user', columns: {#userId})
@DataClassName('OrgMembershipEntry')
class OrgMemberships extends Table {
  TextColumn get id => text()();
  TextColumn get organizationId => text().references(Organizations, #id)();
  TextColumn get userId => text()();
  TextColumn get userName => text().withDefault(const Constant(''))();
  TextColumn get userEmail => text().nullable()();

  /// First name, last name and nickname of the user (ADR-0062, schema 40);
  /// [userName] stays the single name of older servers.
  TextColumn get userFirstName => text().withDefault(const Constant(''))();
  TextColumn get userLastName => text().withDefault(const Constant(''))();
  TextColumn get userNickname => text().withDefault(const Constant(''))();

  /// Stored by name, so schema 11 kept the values of [BandRole] it had
  /// before (`admin`, `member`) and added `librarian` (ADR-0023).
  TextColumn get role => textEnum<OrgRole>()();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// A band from the server, or the local library ([localBandId]).
@DataClassName('BandEntry')
class Bands extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  /// Organization of the band; null for the local library (schema 4).
  TextColumn get organizationId =>
      text().nullable().references(Organizations, #id)();

  /// Server revision (ADR-0015); 0 for the local library (schema 4).
  IntColumn get revision => integer().withDefault(const Constant(0))();

  /// The band is no longer available to this device (schema 4).
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  /// Months after which a song counts as not played for a while
  /// (ADR-0046); 0 = the default (schema 25).
  IntColumn get staleAfterMonths => integer().withDefault(const Constant(0))();

  /// This device has the band only through the lineups of some of its sets
  /// (ADR-0061, schema 38), for the accounts in [SubstituteBands]: no
  /// account of the device sees it as a member or organization admin. Its
  /// sets and arrangements come from the lineup route and are replaced at
  /// every sync; it has no member list.
  BoolColumn get substitute => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

/// The bands an account sees only as a substitute (ADR-0061), per account
/// of the device (ADR-0078, schema 53): the bands of its last answer of the
/// lineup route. The sets it sees there are those whose lineup has it. An
/// empty [userId] is an entry from before schema 53 and counts for every
/// account, until a sync replaces it.
@DataClassName('SubstituteBand')
class SubstituteBands extends Table {
  TextColumn get userId => text()();
  TextColumn get bandId => text()();

  @override
  Set<Column> get primaryKey => {userId, bandId};
}

/// The sets of the other bands of the organization an account sees as a
/// band leader or set planner (ADR-0081, schema 55): what the route
/// returned at the last sync, as JSON ([OtherBandSets]), replaced as a
/// whole. Per account, since several people can use one device (ADR-0078).
@DataClassName('OtherBandSetsEntry')
class OtherBandSetsCache extends Table {
  TextColumn get userId => text()();
  TextColumn get data => text()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {userId};
}

/// Membership of a user in a band, cached from the server so that roles
/// and member names are available offline (schema 4).
@TableIndex(name: 'memberships_band', columns: {#bandId})
@TableIndex(name: 'memberships_user', columns: {#userId})
@DataClassName('MembershipEntry')
class Memberships extends Table {
  TextColumn get id => text()();
  TextColumn get bandId => text().references(Bands, #id)();
  TextColumn get userId => text()();

  /// Name of the user at the time of the last refresh.
  TextColumn get userName => text().withDefault(const Constant(''))();
  TextColumn get userEmail => text().nullable()();

  /// First name, last name and nickname of the user (ADR-0062, schema 40);
  /// [userName] stays the single name of older servers.
  TextColumn get userFirstName => text().withDefault(const Constant(''))();
  TextColumn get userLastName => text().withDefault(const Constant(''))();
  TextColumn get userNickname => text().withDefault(const Constant(''))();
  TextColumn get role => textEnum<BandRole>()();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

@TableIndex(name: 'songs_library', columns: {#libraryId, #deleted})
@DataClassName('SongEntry')
class Songs extends Table {
  TextColumn get id => text()();

  /// Song library the song belongs to: an organization ID (ADR-0017), or
  /// [localBandId] for the local library. Until schema 3: `band_id`.
  TextColumn get libraryId => text()();

  /// ChordPro text – the single source of truth (ADR-0003).
  TextColumn get chordproSource => text().withDefault(const Constant(''))();

  /// Redundant metadata for search and sorting.
  TextColumn get title => text()();
  TextColumn get artist => text().nullable()();

  /// `{subtitle}`, for the song list and the search (schema 70, #2202):
  /// derived on the device like [searchText].
  TextColumn get subtitle => text().nullable()();
  TextColumn get songKey => text().nullable()();
  IntColumn get tempo => integer().nullable()();

  /// Raw `{x_sequence}` value, for the song list (schema 13).
  TextColumn get sequence => text().nullable()();

  /// `{sorttitle}` / `{sortartist}` for sorting (schema 2).
  TextColumn get sortTitle => text().nullable()();
  TextColumn get sortArtist => text().nullable()();

  /// Lyrics and comments without chords, for the full-text search
  /// (search.drift, schema 10).
  TextColumn get searchText => text().nullable()();

  /// Number of places where the ChordPro source probably does not do what
  /// the author meant (`validateChordPro`, schema 14, #314): derived on
  /// the device like [searchText], for the warning icons in lists.
  IntColumn get chordproProblems => integer().withDefault(const Constant(0))();

  /// Number of places the editor offers to convert, e.g. CCLI directives
  /// or short-form section labels (`countChordProConversions`, schema 30,
  /// #798): derived on the device like [chordproProblems].
  IntColumn get chordproConversions =>
      integer().withDefault(const Constant(0))();

  /// `{tag}` values, each enclosed in newlines (`\nRock\nLive\n`) so a tag
  /// can be matched exactly with LIKE (schema 2).
  TextColumn get tags => text().nullable()();

  /// User who created the song and who changed it last, as the server
  /// reports them (ADR-0023, schema 11): band leaders may edit their own
  /// songs as long as nobody else has changed them. Null for the local
  /// library and for songs created before.
  TextColumn get createdBy => text().nullable()();
  TextColumn get updatedBy => text().nullable()();

  IntColumn get revision => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  /// When the record was deleted, for the trash (ADR-0043, schema 21).
  DateTimeColumn get deletedAt => dateTime().nullable()();

  /// The server purged the deleted record's content after 30 days
  /// (ADR-0043, schema 21): it is no longer in the trash.
  BoolColumn get purged => boolean().withDefault(const Constant(false))();

  /// Shared ID of all language versions of a work (ADR-0053, schema 31):
  /// translations and free adaptations of the song in the same library.
  /// Null if the song has no other versions.
  TextColumn get workId => text().nullable()();

  /// Language set by hand (ADR-0053, schema 31): a code of
  /// `songLanguages` (outbox.dart); null uses the language detected on the device.
  TextColumn get language => text().nullable()();

  /// Name of this version of the work in free text (ADR-0077, schema 49),
  /// e.g. "Acoustic"; at most [songVersionLabelMaxLength] characters on one
  /// line. Null if the version has no label.
  TextColumn get versionLabel => text().nullable()();

  /// Language detected from the lyrics (ADR-0053, schema 32, #805):
  /// derived on the device like [chordproProblems], never synced; null
  /// when it is unclear.
  TextColumn get detectedLanguage => text().nullable()();

  /// When the song was created, for *Newest songs* on the overview
  /// (ADR-0045, schema 33, #868): the server's `created` for synced songs,
  /// the time of creation on this device for the local library and for
  /// songs not pushed yet. Null until the sync has filled it.
  DateTimeColumn get createdAt => dateTime().nullable()();

  /// Review status (ADR-0060, schema 37): `to_review` while the song waits
  /// for a check, null when approved. Synced on its own, last writer wins
  /// (outbox collection `song_review`).
  TextColumn get reviewState => text().nullable()();

  /// Why the song waits for a check, e.g. "After import"; null when
  /// approved.
  TextColumn get reviewReason => text().nullable()();

  /// Who set the current review state and when, as the server reports
  /// them; the person on this device until pushed.
  TextColumn get reviewedBy => text().nullable()();
  DateTimeColumn get reviewedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Mistake reports of songs (ADR-0060, schema 37). Synced per
/// organization; the local library keeps them on the device. No foreign
/// key on the song: reports are removed with their song where songs are
/// removed for good.
@TableIndex(name: 'song_reports_song', columns: {#songId})
@DataClassName('SongReportRow')
class SongReports extends Table {
  /// UUID created on the device.
  TextColumn get id => text()();
  TextColumn get songId => text()();

  /// The song's library: an organization or [localBandId].
  TextColumn get libraryId => text()();

  /// Server user ID of the reporter, [localOwnerId] in the local library;
  /// null once the reporter deleted their account (ADR-0052).
  TextColumn get authorId => text().nullable()();

  /// `chords`, `lyrics`, `key`, `sequence`, `tempo`, `formatting`,
  /// `sheet_music` or `other` (`SongReportCategory`).
  TextColumn get category => text()();
  TextColumn get comment => text().withDefault(const Constant(''))();

  /// Where in the song, as JSON (`SongReportLocation`).
  TextColumn get location => text().nullable()();

  /// Screenshot file in the attachment storage, null if none or not
  /// downloaded yet.
  TextColumn get screenshotFile => text().nullable()();

  /// Name of the screenshot file on the server, null until uploaded or
  /// without a screenshot.
  TextColumn get remoteScreenshot => text().nullable()();

  /// `open`, `resolved` or `withdrawn` (`SongReportStatus`).
  TextColumn get status => text().withDefault(const Constant('open'))();
  TextColumn get resolution => text().nullable()();
  TextColumn get resolvedBy => text().nullable()();
  DateTimeColumn get resolvedAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  IntColumn get revision => integer().withDefault(const Constant(0))();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  /// Purged with its song (ADR-0043): no text, location or screenshot.
  BoolColumn get purged => boolean().withDefault(const Constant(false))();

  /// Why the server refused to take the new report (#1269, schema 44);
  /// null when it is on the server or not sent yet. Like a refused
  /// attachment upload (#1225), a refused report stays on this device only
  /// and is not sent again until the person sends it again.
  TextColumn get uploadRefused => textEnum<UploadRefusal>().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// People of an organization without a setDING account (ADR-0064,
/// schema 42), put in the lineup of sets next to its people. Synced per
/// organization; [email] is only sent to the people who may edit sets, so
/// for everybody else it is null.
@TableIndex(name: 'contacts_organization', columns: {#organizationId})
@DataClassName('ContactEntry')
class Contacts extends Table {
  /// UUID created on the device.
  TextColumn get id => text()();
  TextColumn get organizationId => text()();
  TextColumn get firstName => text()();
  TextColumn get lastName => text().withDefault(const Constant(''))();
  TextColumn get nickname => text().withDefault(const Constant(''))();
  TextColumn get email => text().nullable()();

  /// The account the contact became through its personal invitation; it is
  /// deleted then.
  TextColumn get linkedUserId => text().nullable()();

  /// Server user ID of who created it, as the server reports it.
  TextColumn get createdBy => text().nullable()();
  IntColumn get revision => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();

  /// Deleted by an organization admin: no longer offered, but sets that
  /// name it keep showing its name.
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@TableIndex(name: 'attachments_song', columns: {#songId})
@DataClassName('AttachmentEntry')
class Attachments extends Table {
  TextColumn get id => text()();
  TextColumn get songId => text().references(Songs, #id)();
  TextColumn get name => text()();

  /// File name inside the attachment directory.
  TextColumn get fileName => text()();

  /// Name of the file on the server, null until uploaded or for local-only
  /// attachments; a missing local file is downloaded with it (schema 6).
  TextColumn get remoteFile => text().nullable()();
  IntColumn get pages => integer().nullable()();
  IntColumn get sizeBytes => integer()();
  IntColumn get revision => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  /// When the record was deleted, for the trash (ADR-0043, schema 21).
  DateTimeColumn get deletedAt => dateTime().nullable()();

  /// The server purged the deleted record's content after 30 days
  /// (ADR-0043, schema 21): it is no longer in the trash.
  BoolColumn get purged => boolean().withDefault(const Constant(false))();

  /// Why the server refused to take the new file (#1225, schema 43); null
  /// when it is on the server or not sent yet. A refused attachment stays
  /// on this device only and is not sent again until the person retries.
  TextColumn get uploadRefused => textEnum<UploadRefusal>().nullable()();

  /// The person whose personal PDF this is (ADR-0083, schema 57): their
  /// server user ID; null for an attachment of the song, which the band
  /// sees. Only the owner sees a personal PDF, also on a device with
  /// several accounts (ADR-0078).
  TextColumn get ownerId => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Why the server refused an attachment upload (#1225) or a new mistake
/// report (#1269): the person may not add it (any more), the file (the
/// report's screenshot) is too large, another reason the server gave, or
/// the organization's storage is full (ADR-0070), or the person's storage
/// for personal PDFs is full (ADR-0083). Each one is a lasting answer,
/// unlike a network or server error. Stored by name, so new values go at
/// the end.
enum UploadRefusal {
  notAllowed,
  tooLarge,
  refused,
  storageFull,
  personalStorageFull,
}

@TableIndex(name: 'setlists_band', columns: {#bandId, #deleted})
@DataClassName('SetlistEntry')
class Setlists extends Table {
  TextColumn get id => text()();
  TextColumn get bandId => text().references(Bands, #id)();
  TextColumn get name => text()();
  DateTimeColumn get gigDate => dateTime().nullable()();
  TextColumn get venue => text().nullable()();

  /// The set this one was imported from, for re-importing a set archive
  /// (ADR-0043 §1b, schema 28): the original ID of the exported set (or its
  /// own origin). Null for sets made in the app.
  TextColumn get origin => text().nullable()();

  /// User who changed the set last, as the server reports it (ADR-0045,
  /// schema 22): for the recent changes of the overview. Null for the
  /// local band and for sets synced before.
  TextColumn get updatedBy => text().nullable()();
  IntColumn get revision => integer().withDefault(const Constant(0))();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  /// When the record was deleted, for the trash (ADR-0043, schema 21).
  DateTimeColumn get deletedAt => dateTime().nullable()();

  /// The server purged the deleted record's content after 30 days
  /// (ADR-0043, schema 21): it is no longer in the trash.
  BoolColumn get purged => boolean().withDefault(const Constant(false))();

  /// The people who play the set when [lineupCustom] is set (ADR-0061,
  /// schema 38): user IDs; otherwise the lineup is the whole band and this
  /// is empty.
  TextColumn get lineup =>
      text().map(const UserIdsConverter()).withDefault(const Constant('[]'))();

  /// The set has a lineup of its own instead of the whole band (ADR-0061,
  /// schema 38).
  BoolColumn get lineupCustom => boolean().withDefault(const Constant(false))();

  /// The people without an account in the lineup when [lineupCustom] is
  /// set (ADR-0064, schema 42): IDs of [Contacts].
  TextColumn get lineupContacts =>
      text().map(const UserIdsConverter()).withDefault(const Constant('[]'))();

  /// The further dates of the set after [gigDate], the first one (ADR-0088,
  /// #1840), sorted; empty for a set with one date or none.
  TextColumn get extraDates =>
      text().map(const GigDatesConverter()).withDefault(const Constant('[]'))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Type of a set item: a song or a marker (break, announcement, encore, …
/// with an icon and an optional text, ADR-0047). Schema 28 and older had
/// `pause` and `text` instead of `marker`.
enum SetItemType { song, marker }

/// How the verses of a song show their chords (a personal adjustment,
/// ADR-0006, with a default in the settings of the device, #1493): all of
/// them, in the first verse only (#518), or verses with the same chords
/// stacked line by line (#521).
enum VerseChords { all, first, stacked }

/// Free space for freehand notes between the header and the song body in
/// live mode (a personal adjustment, ADR-0006, with a personal default,
/// ADR-0082): none, or [lines] line heights at the fitted font size.
enum NoteSpace {
  none(0),
  small(2),
  large(4);

  const NoteSpace(this.lines);

  /// Height of the space in line heights of the song's lyrics.
  final int lines;
}

@TableIndex(name: 'set_items_set', columns: {#setId, #position})
@TableIndex(name: 'set_items_song', columns: {#songId})
@DataClassName('SetItemEntry')
class SetItems extends Table {
  TextColumn get id => text()();
  TextColumn get setId => text().references(Setlists, #id)();
  TextColumn get songId => text().nullable().references(Songs, #id)();

  /// The server's song ID of a song item whose song is not on this device
  /// (yet), shown as "song missing" ([songId] null; #1267): filled in as
  /// [songId] once the song arrives, and sent back when the set is pushed,
  /// so the server's item keeps naming its song.
  TextColumn get missingSongId => text().nullable()();
  IntColumn get position => integer()();

  /// Set-specific transposition in semitones (layer 2, ADR-0006).
  IntColumn get transpose => integer().withDefault(const Constant(0))();

  /// Set-specific song sequence (`{x_sequence}` syntax, layer 2,
  /// ADR-0006); null = as in the song.
  TextColumn get sequence => text().nullable()();

  /// Text of a marker; null or empty when it shows its icon's name.
  TextColumn get note => text().nullable()();
  TextColumn get type => textEnum<SetItemType>()();

  /// Key of a marker's icon in the catalogue (`MarkerIcons`, ADR-0047);
  /// null for songs.
  TextColumn get icon => text().nullable()();

  /// Longer notes of a marker, e.g. a text to read out (ADR-0087); null
  /// when it has none, and for songs.
  TextColumn get details => text().nullable()();

  /// How the song was played, frozen once the gig date is reached
  /// (ADR-0046); null before, and for sets of older clients.
  TextColumn get played =>
      text().nullable().map(const PlayedValuesConverter())();

  /// Fields of the server's item JSON this version does not know, as a JSON
  /// object, so that saving the set keeps them for newer clients (ADR-0046).
  TextColumn get extra => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Personal adjustments per person and song (layer 3, ADR-0006, ADR-0020).
@DataClassName('SongOverlay')
class PersonalOverlays extends Table {
  /// Server user ID, or [localOwnerId] (schema 8).
  TextColumn get ownerId => text().withDefault(const Constant(localOwnerId))();
  TextColumn get songId => text().references(Songs, #id)();
  IntColumn get transpose => integer().withDefault(const Constant(0))();

  /// Legacy capo (schema 1, 0 = none); replaced by [capoFret].
  IntColumn get capo => integer().withDefault(const Constant(0))();

  /// Personal capo; null = as written in the song (`{capo}`), 0 = no capo
  /// (schema 2).
  IntColumn get capoFret => integer().nullable()();
  RealColumn get fontScale => real().withDefault(const Constant(1.0))();
  TextColumn get notes => text().nullable()();

  /// Per-song chord view (names, Nashville numbers or Roman numerals,
  /// ADR-0055, schema 34; a Nashville flag before); null = use the device
  /// setting.
  TextColumn get chordView => textEnum<ChordView>().nullable()();

  /// What live mode shows: null = ChordPro, otherwise an attachment ID.
  TextColumn get liveView => text().nullable()();

  /// Freehand annotations of this song hidden (ADR-0032, schema 16).
  BoolColumn get hideAnnotations =>
      boolean().withDefault(const Constant(false))();

  /// How verses show their chords: all, in the first verse only (#518) or
  /// stacked line by line (#521) (schema 18; a boolean in schema 17); null =
  /// use the device setting (#1493, schema 47; never null before).
  TextColumn get verseChords => textEnum<VerseChords>().nullable()();

  /// Choruses whose words change stacked line by line like verses (#953,
  /// schema 36); null = use the device setting (#1493, schema 47; never
  /// null before).
  BoolColumn get stackedChoruses => boolean().nullable()();

  /// Chord diagrams of this song shown or hidden (#1501, schema 48); null =
  /// as the device setting and the song's `{diagrams}` say.
  BoolColumn get diagrams => boolean().nullable()();

  /// Whether live mode cuts off the white margin of this song's PDFs
  /// (#1578, schema 51); null = yes, the default.
  BoolColumn get cropPdf => boolean().nullable()();

  /// Keyboard program sent in live mode (ADR-0039, schema 19); null =
  /// none, the keyboard keeps its program.
  TextColumn get midi => text().nullable().map(const MidiProgramConverter())();

  /// Keyboard programs per device profile (ADR-0042, schema 20). Null =
  /// never written: [midi] (v0.16.0) counts for the device's profile; once
  /// written, even empty, [midi] is ignored.
  TextColumn get midiPrograms =>
      text().nullable().map(const MidiProgramsConverter())();

  /// Grouping of an odd meter for the click and the beat display (#698,
  /// schema 27): `3+2+2`, or the numerator alone for no groups; null = as
  /// in the song (`{x_time_grouping}`).
  TextColumn get clickGrouping => text().nullable()();

  /// Subdivisions of the click for this song (#698, schema 27); null = the
  /// personal setting.
  TextColumn get clickSubdivision => textEnum<Subdivision>().nullable()();

  /// Accent on the 1 of the click for this song (#1666, schema 54); null =
  /// the personal setting.
  BoolColumn get clickAccent => boolean().nullable()();

  /// Space for notes below the sequence in live mode (ADR-0082, #1714,
  /// schema 56); null = the personal setting.
  TextColumn get noteSpace => textEnum<NoteSpace>().nullable()();

  /// Notes on the parts of the song in the song map (ADR-0091, schema 69);
  /// null = none.
  TextColumn get partNotes =>
      text().nullable().map(const PartNotesConverter())();

  /// Server revision; 0 = not on the server (schema 9, ADR-0020).
  IntColumn get revision => integer().withDefault(const Constant(0))();

  /// The fields as this device last got them from the server or sent them
  /// (JSON, schema 67): what differs from them changed here, and only that
  /// is sent (#2028). Null = not known. Written by the sync only.
  TextColumn get syncedData => text().nullable()();

  @override
  Set<Column> get primaryKey => {ownerId, songId};
}

/// A band's arrangement of a song (ADR-0025, schema 12): the band's key as
/// a transposition relative to the song, its sequence and tempo; between
/// the song and the set item. The primary key (band first) also serves the
/// lookups per band.
@DataClassName('BandArrangement')
class BandArrangements extends Table {
  TextColumn get bandId => text()();
  TextColumn get songId => text().references(Songs, #id)();

  /// Semitones relative to the song's key.
  IntColumn get transpose => integer().withDefault(const Constant(0))();

  /// Song sequence (`{x_sequence}` syntax); null = as in the song.
  TextColumn get sequence => text().nullable()();

  /// Tempo in BPM; null = as in the song (`{tempo}`).
  IntColumn get tempo => integer().nullable()();

  /// User who changed the arrangement last, as the server reports it
  /// (ADR-0045, schema 22). Null for the local band and for arrangements
  /// synced before.
  TextColumn get updatedBy => text().nullable()();

  /// Server revision; 0 = not on the server.
  IntColumn get revision => integer().withDefault(const Constant(0))();

  /// Removed ("as in the song"); kept until the removal reached the server.
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {bandId, songId};
}

/// Personal settings of one person (layer 4a, ADR-0027, schema 15): the
/// settings that follow a person to all their devices, as a JSON object
/// keyed by setting name. Device settings stay in `SharedPreferences`.
@DataClassName('UserSettingsRow')
class UserSettings extends Table {
  /// Server user ID, or [localOwnerId] while signed out.
  TextColumn get ownerId => text()();

  /// The settings as a JSON object; keys this app version does not know
  /// (from a newer version on another device) are kept.
  TextColumn get data => text().withDefault(const Constant('{}'))();

  /// JSON list of the keys changed here and not yet on the server.
  TextColumn get dirtyKeys => text().withDefault(const Constant('[]'))();

  /// Server revision; 0 = not on the server, -1 = load again from the
  /// server (`PersonalSettings.reload`, #1803).
  IntColumn get revision => integer().withDefault(const Constant(0))();

  /// Copied from the signed-out settings at the first sign-in on this
  /// device: replaced by the person's settings from the server, or
  /// uploaded if the server has none yet (ADR-0027).
  BoolColumn get adopting => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {ownerId};
}

/// Personal freehand annotations (ADR-0032, schema 16): one row per stroke
/// or stamp. The strokes of an owner for a song and target are one record
/// on the server, merged per stroke ID.
@TableIndex(name: 'annotations_owner_song', columns: {#ownerId, #songId})
@DataClassName('AnnotationRow')
class Annotations extends Table {
  /// UUID of the stroke.
  TextColumn get id => text()();

  /// Server user ID, or [localOwnerId] (as for personal overlays).
  TextColumn get ownerId => text()();
  TextColumn get songId => text().references(Songs, #id)();

  /// What is annotated: empty for the ChordPro text, otherwise the ID of a
  /// PDF attachment.
  TextColumn get target => text().withDefault(const Constant(''))();

  /// The stroke as JSON (`AnnotationStroke.toJson`); null for an erased
  /// stroke whose erase is not on the server yet (tombstone).
  TextColumn get stroke => text().nullable()();

  /// Last change in milliseconds since the epoch; also the drawing order.
  IntColumn get updatedAt => integer()();

  /// Grows with every local change not yet pushed; 0 = as on the server.
  IntColumn get pending => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Local changes waiting to be pushed to the server (ADR-0004, schema 5).
/// One row per record and account; [version] grows with every change, so a
/// change made while a push is running is not lost.
@DataClassName('OutboxEntry')
class SyncOutbox extends Table {
  /// Server collection: `songs`, `setlists` or `attachments`.
  TextColumn get collection => text()();
  TextColumn get recordId => text()();
  IntColumn get version => integer().withDefault(const Constant(1))();

  /// The account that made the change (ADR-0078, schema 52): only that
  /// account pushes it. Empty for a change made while nobody was signed in
  /// and for entries of older schemas, which the next account that syncs
  /// pushes.
  TextColumn get userId => text().withDefault(const Constant(''))();

  /// Every pending change of the record was made by the app itself, not by
  /// a person: the plays frozen on the gig day (ADR-0046, schema 66). Such
  /// a change gives way to a newer version of the server (#2029).
  BoolColumn get automatic => boolean().withDefault(const Constant(false))();

  /// What was last sent of the record, as a fingerprint (schema 66): when
  /// the answer got lost, the pull tells the own change from one of
  /// another device (#2029). Sets only.
  TextColumn get sent => text().nullable()();

  /// How often in a row the server failed on this record, and the last
  /// error (the name of a `BackendErrorKind`; schema 68, #2060).
  IntColumn get failures => integer().withDefault(const Constant(0))();
  TextColumn get lastError => text().nullable()();

  /// The person discarded the change (#2060): the next sync undoes it
  /// instead of sending it. A new change of the record takes it back.
  BoolColumn get discard => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {collection, recordId, userId};
}

/// Highest server revision pulled per scope (organization or band) and
/// collection (delta sync, schema 5).
@DataClassName('SyncCursor')
class SyncCursors extends Table {
  TextColumn get scope => text()();
  TextColumn get collection => text()();
  IntColumn get revision => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {scope, collection};
}

/// How often a band of an organization played a song of its library, as the
/// server summed it up at the last sync (ADR-0046, schema 26). Never the
/// sets themselves; replaced per organization with every sync.
@DataClassName('OrgPlay')
class OrgPlays extends Table {
  TextColumn get organizationId => text()();
  TextColumn get songId => text()();
  TextColumn get bandId => text()();
  TextColumn get bandName => text()();

  /// Past sets of the band with the song.
  IntColumn get playCount => integer()();
  DateTimeColumn get lastPlayed => dateTime()();

  /// The key of the most recent play with frozen values, if any.
  TextColumn get playedKey => text().nullable()();

  /// The gig dates of the plays, one per set (schema 61, #1802); null when
  /// the last sync was with a server that does not send them.
  TextColumn get playDates => text().map(const DatesConverter()).nullable()();

  @override
  Set<Column> get primaryKey => {songId, bandId};
}

/// A song changed on the server and on this device (ADR-0004): the server
/// version waits here until the user decides (schema 5).
@DataClassName('SongConflict')
class SongConflicts extends Table {
  TextColumn get songId => text()();
  TextColumn get title => text()();
  TextColumn get chordproSource => text()();
  IntColumn get revision => integer()();

  /// The song was deleted on the server.
  BoolColumn get deleted => boolean().withDefault(const Constant(false))();
  DateTimeColumn get detectedAt => dateTime()();

  /// Who changed the song on the server last, as the server reports it
  /// (schema 65, #1895); null for a conflict found before and where unknown.
  TextColumn get updatedBy => text().nullable()();

  @override
  Set<Column> get primaryKey => {songId};
}

/// ChordPro text a person has not saved yet (ADR-0003, schema 64), so it
/// survives the end of the app. Device-only, never synced; removed when the
/// text is saved or discarded.
@DataClassName('SongDraft')
class SongDrafts extends Table {
  /// The person, or [localOwnerId] without an account.
  TextColumn get ownerId => text()();

  /// The song, or `new:<library>` for a song that does not exist yet.
  TextColumn get draftKey => text()();
  TextColumn get source => text()();

  /// The saved text the draft started from, to tell that the song changed
  /// in the meantime.
  TextColumn get baseSource => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {ownerId, draftKey};
}

/// What an entry of the [ChangeLog] is about (ADR-0045).
enum ChangeKind {
  /// A song new in the library.
  songAdded,

  /// A song's ChordPro text, or one of its PDF attachments.
  songChanged,

  /// Songs added to or removed from a set, or a changed song sequence of
  /// a set item or of the band's arrangement of a song in the set.
  setChanged,

  /// A set new in the band (#674); stored by name, so added last.
  setAdded,
}

/// Changes by other people that the sync applied on this device, for the
/// recent changes of the overview (ADR-0045, schema 24). Device-only,
/// never synced; entries older than 30 days are removed.
@TableIndex(name: 'change_log_scope', columns: {#scopeId, #at})
@DataClassName('ChangeLogRow')
class ChangeLog extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// When the sync applied the change on this device (compared with the
  /// overview's "last shown", also a time on this device).
  DateTimeColumn get at => dateTime()();
  TextColumn get kind => textEnum<ChangeKind>()();

  /// The organization of a song, the band of a set.
  TextColumn get scopeId => text()();

  /// The song or set.
  TextColumn get recordId => text()();

  /// Title of the song or name of the set at the time of the change.
  TextColumn get title => text()();

  /// Who made the change (`created_by` of a new song, otherwise
  /// `updated_by`).
  TextColumn get userId => text().nullable()();

  /// What changed, as the JSON of `ChangeDetails`.
  TextColumn get details => text().withDefault(const Constant('{}'))();
}

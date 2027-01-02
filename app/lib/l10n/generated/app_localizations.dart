import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';
import 'app_localizations_it.dart';
import 'app_localizations_pt.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('it'),
    Locale('pt'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In de, this message translates to:
  /// **'setDING'**
  String get appTitle;

  /// No description provided for @navSets.
  ///
  /// In de, this message translates to:
  /// **'Sets'**
  String get navSets;

  /// No description provided for @navSongs.
  ///
  /// In de, this message translates to:
  /// **'Songs'**
  String get navSongs;

  /// No description provided for @navSettings.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen'**
  String get navSettings;

  /// No description provided for @settingsSearch.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen suchen'**
  String get settingsSearch;

  /// No description provided for @settingsSearchEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Einstellung gefunden'**
  String get settingsSearchEmpty;

  /// No description provided for @cancel.
  ///
  /// In de, this message translates to:
  /// **'Abbrechen'**
  String get cancel;

  /// No description provided for @save.
  ///
  /// In de, this message translates to:
  /// **'Speichern'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In de, this message translates to:
  /// **'Löschen'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In de, this message translates to:
  /// **'Bearbeiten'**
  String get edit;

  /// No description provided for @add.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get add;

  /// No description provided for @ok.
  ///
  /// In de, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @close.
  ///
  /// In de, this message translates to:
  /// **'Schliessen'**
  String get close;

  /// No description provided for @rename.
  ///
  /// In de, this message translates to:
  /// **'Umbenennen'**
  String get rename;

  /// No description provided for @discard.
  ///
  /// In de, this message translates to:
  /// **'Verwerfen'**
  String get discard;

  /// No description provided for @untitled.
  ///
  /// In de, this message translates to:
  /// **'Ohne Titel'**
  String get untitled;

  /// No description provided for @errorGeneric.
  ///
  /// In de, this message translates to:
  /// **'Etwas ist schiefgelaufen: {error}'**
  String errorGeneric(String error);

  /// No description provided for @songsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Songs. Erstelle einen neuen Song oder importiere ChordPro-Dateien.'**
  String get songsEmpty;

  /// No description provided for @searchSongs.
  ///
  /// In de, this message translates to:
  /// **'Songs suchen'**
  String get searchSongs;

  /// No description provided for @searchClear.
  ///
  /// In de, this message translates to:
  /// **'Suche leeren'**
  String get searchClear;

  /// Hint of the song search field while it searches only the titles and subtitles (#1930, #2202).
  ///
  /// In de, this message translates to:
  /// **'Songtitel suchen'**
  String get searchSongTitles;

  /// Tooltip of the toggle that limits the song search to the titles and subtitles (#1930, #2202).
  ///
  /// In de, this message translates to:
  /// **'Nur in Titeln suchen'**
  String get searchTitlesOnly;

  /// Screen reader label of an entry of the index bar beside the song list (#1901).
  ///
  /// In de, this message translates to:
  /// **'Zu {section} springen'**
  String songIndexJump(String section);

  /// No description provided for @newSong.
  ///
  /// In de, this message translates to:
  /// **'Neuer Song'**
  String get newSong;

  /// No description provided for @newPdfSong.
  ///
  /// In de, this message translates to:
  /// **'Neuer PDF-Song'**
  String get newPdfSong;

  /// No description provided for @importFiles.
  ///
  /// In de, this message translates to:
  /// **'Dateien importieren'**
  String get importFiles;

  /// No description provided for @importTitle.
  ///
  /// In de, this message translates to:
  /// **'ChordPro-Dateien importieren'**
  String get importTitle;

  /// No description provided for @importDescription.
  ///
  /// In de, this message translates to:
  /// **'Unterstützt werden .cho, .chordpro, .chopro, .crd, .pro, .txt, ZIP-Archive mit solchen Dateien und setDING-Sicherungen.'**
  String get importDescription;

  /// No description provided for @importGermanNotation.
  ///
  /// In de, this message translates to:
  /// **'Dateien verwenden deutsche Notation (H/B)'**
  String get importGermanNotation;

  /// No description provided for @importGermanNotationHint.
  ///
  /// In de, this message translates to:
  /// **'Akkorde werden beim Import in internationale Notation umgewandelt.'**
  String get importGermanNotationHint;

  /// Checkbox in the import dialog: open a single imported song right after the import (#1027).
  ///
  /// In de, this message translates to:
  /// **'Nach dem Import öffnen'**
  String get importOpenAfter;

  /// No description provided for @importOpenAfterHint.
  ///
  /// In de, this message translates to:
  /// **'Wird genau ein Song importiert, öffnet er sich gleich.'**
  String get importOpenAfterHint;

  /// No description provided for @chooseFiles.
  ///
  /// In de, this message translates to:
  /// **'Dateien auswählen'**
  String get chooseFiles;

  /// No description provided for @importResult.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Songs importiert} =1{1 Song importiert} other{{count} Songs importiert}}'**
  String importResult(int count);

  /// No description provided for @importSkipped.
  ///
  /// In de, this message translates to:
  /// **'Übersprungen: {files}'**
  String importSkipped(String files);

  /// No description provided for @deleteSongTitle.
  ///
  /// In de, this message translates to:
  /// **'Song löschen?'**
  String get deleteSongTitle;

  /// No description provided for @deleteSongMessage.
  ///
  /// In de, this message translates to:
  /// **'«{title}» wird gelöscht und aus allen Sets entfernt.'**
  String deleteSongMessage(String title);

  /// No description provided for @attachmentsTooltip.
  ///
  /// In de, this message translates to:
  /// **'Hat Anhänge (PDFs, Bilder)'**
  String get attachmentsTooltip;

  /// No description provided for @keyOriginal.
  ///
  /// In de, this message translates to:
  /// **'Original'**
  String get keyOriginal;

  /// No description provided for @keyOfBand.
  ///
  /// In de, this message translates to:
  /// **'Band'**
  String get keyOfBand;

  /// No description provided for @keyOfSet.
  ///
  /// In de, this message translates to:
  /// **'Set'**
  String get keyOfSet;

  /// No description provided for @capo.
  ///
  /// In de, this message translates to:
  /// **'Kapo'**
  String get capo;

  /// No description provided for @capoValue.
  ///
  /// In de, this message translates to:
  /// **'Kapo {fret}'**
  String capoValue(int fret);

  /// No description provided for @capoLabel.
  ///
  /// In de, this message translates to:
  /// **'Kapo: {fret}'**
  String capoLabel(int fret);

  /// No description provided for @capoLabelWithKey.
  ///
  /// In de, this message translates to:
  /// **'Kapo: {fret} ({key})'**
  String capoLabelWithKey(int fret, String key);

  /// No description provided for @capoAsInSongLabel.
  ///
  /// In de, this message translates to:
  /// **'{capo}, wie im Song'**
  String capoAsInSongLabel(String capo);

  /// No description provided for @noCapo.
  ///
  /// In de, this message translates to:
  /// **'Ohne Kapo'**
  String get noCapo;

  /// No description provided for @capoAsInSong.
  ///
  /// In de, this message translates to:
  /// **'Kapo {fret} (wie im Song)'**
  String capoAsInSong(int fret);

  /// No description provided for @allTags.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get allTags;

  /// No description provided for @tagsFilter.
  ///
  /// In de, this message translates to:
  /// **'Tags'**
  String get tagsFilter;

  /// No description provided for @filterByTags.
  ///
  /// In de, this message translates to:
  /// **'Nach Tags filtern'**
  String get filterByTags;

  /// No description provided for @addTag.
  ///
  /// In de, this message translates to:
  /// **'Tag hinzufügen'**
  String get addTag;

  /// No description provided for @songTags.
  ///
  /// In de, this message translates to:
  /// **'Tags'**
  String get songTags;

  /// No description provided for @showSongsWithTag.
  ///
  /// In de, this message translates to:
  /// **'Songs mit dem Tag «{tag}» anzeigen'**
  String showSongsWithTag(String tag);

  /// No description provided for @tagsNone.
  ///
  /// In de, this message translates to:
  /// **'Ohne Tags'**
  String get tagsNone;

  /// No description provided for @tagsMatchAll.
  ///
  /// In de, this message translates to:
  /// **'Nur Songs mit allen gewählten Tags'**
  String get tagsMatchAll;

  /// No description provided for @importTagsHint.
  ///
  /// In de, this message translates to:
  /// **'Jeder importierte Song bekommt diese Tags, z. B. «Weihnachten 2026».'**
  String get importTagsHint;

  /// No description provided for @tagSelected.
  ///
  /// In de, this message translates to:
  /// **'Tags der Auswahl'**
  String get tagSelected;

  /// No description provided for @tagSelectedAdd.
  ///
  /// In de, this message translates to:
  /// **'Hinzufügen'**
  String get tagSelectedAdd;

  /// No description provided for @tagSelectedRemove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get tagSelectedRemove;

  /// No description provided for @tagSelectedRemoveHint.
  ///
  /// In de, this message translates to:
  /// **'Tippe die Tags an, die aus den ausgewählten Songs entfernt werden.'**
  String get tagSelectedRemoveHint;

  /// No description provided for @tagsNotEditable.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song darfst du nicht bearbeiten} other{{count} Songs darfst du nicht bearbeiten}}'**
  String tagsNotEditable(int count);

  /// No description provided for @manageTags.
  ///
  /// In de, this message translates to:
  /// **'Tags verwalten …'**
  String get manageTags;

  /// No description provided for @manageTagsTitle.
  ///
  /// In de, this message translates to:
  /// **'Tags verwalten'**
  String get manageTagsTitle;

  /// No description provided for @renameTag.
  ///
  /// In de, this message translates to:
  /// **'Tag umbenennen'**
  String get renameTag;

  /// No description provided for @removeTag.
  ///
  /// In de, this message translates to:
  /// **'Tag entfernen'**
  String get removeTag;

  /// No description provided for @renameTagTitle.
  ///
  /// In de, this message translates to:
  /// **'Tag umbenennen?'**
  String get renameTagTitle;

  /// No description provided for @renameTagMessage.
  ///
  /// In de, this message translates to:
  /// **'«{from}» wird in {count, plural, =1{1 Song} other{{count} Songs}} zu «{to}».'**
  String renameTagMessage(String from, String to, int count);

  /// No description provided for @mergeTagsTitle.
  ///
  /// In de, this message translates to:
  /// **'Tags zusammenführen?'**
  String get mergeTagsTitle;

  /// No description provided for @mergeTagsMessage.
  ///
  /// In de, this message translates to:
  /// **'«{to}» gibt es schon. «{from}» wird in {count, plural, =1{1 Song} other{{count} Songs}} durch «{to}» ersetzt.'**
  String mergeTagsMessage(String from, String to, int count);

  /// No description provided for @mergeTags.
  ///
  /// In de, this message translates to:
  /// **'Zusammenführen'**
  String get mergeTags;

  /// No description provided for @removeTagTitle.
  ///
  /// In de, this message translates to:
  /// **'Tag entfernen?'**
  String get removeTagTitle;

  /// No description provided for @removeTagMessage.
  ///
  /// In de, this message translates to:
  /// **'«{tag}» wird aus {count, plural, =1{1 Song} other{{count} Songs}} entfernt. Die Songs bleiben erhalten.'**
  String removeTagMessage(String tag, int count);

  /// No description provided for @tagsChanged.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Kein Song geändert} =1{1 Song geändert} other{{count} Songs geändert}}'**
  String tagsChanged(int count);

  /// No description provided for @tagsSkipped.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song mit offenem Konflikt übersprungen} other{{count} Songs mit offenem Konflikt übersprungen}}'**
  String tagsSkipped(int count);

  /// No description provided for @tagSpellingHint.
  ///
  /// In de, this message translates to:
  /// **'Die Bibliothek schreibt diese Tags anders: {tags}'**
  String tagSpellingHint(String tags);

  /// No description provided for @tagSpellingAdopt.
  ///
  /// In de, this message translates to:
  /// **'Übernehmen'**
  String get tagSpellingAdopt;

  /// Tag filter chip with several selected tags: the first one and how many more.
  ///
  /// In de, this message translates to:
  /// **'{tag} +{count}'**
  String tagsFilterMore(String tag, int count);

  /// No description provided for @notes.
  ///
  /// In de, this message translates to:
  /// **'Meine Notizen'**
  String get notes;

  /// No description provided for @notesHint.
  ///
  /// In de, this message translates to:
  /// **'Nur du siehst diese Notiz.'**
  String get notesHint;

  /// No description provided for @editSource.
  ///
  /// In de, this message translates to:
  /// **'ChordPro bearbeiten'**
  String get editSource;

  /// No description provided for @attachments.
  ///
  /// In de, this message translates to:
  /// **'Anhänge'**
  String get attachments;

  /// No description provided for @addAttachment.
  ///
  /// In de, this message translates to:
  /// **'Datei anhängen'**
  String get addAttachment;

  /// No description provided for @noAttachments.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Anhänge.'**
  String get noAttachments;

  /// A picked file is over the maximum size (ADR-0070); limit is e.g. "5 MB".
  ///
  /// In de, this message translates to:
  /// **'Die Datei ist grösser als {limit} und kann nicht angehängt werden.'**
  String attachmentTooLarge(String limit);

  /// No description provided for @songLinks.
  ///
  /// In de, this message translates to:
  /// **'Quellen'**
  String get songLinks;

  /// No description provided for @noSongLinks.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Quellen. Füge Aufnahmen auf YouTube, Spotify usw. hinzu.'**
  String get noSongLinks;

  /// No description provided for @addSongLink.
  ///
  /// In de, this message translates to:
  /// **'Link hinzufügen'**
  String get addSongLink;

  /// No description provided for @editSongLink.
  ///
  /// In de, this message translates to:
  /// **'Link bearbeiten'**
  String get editSongLink;

  /// No description provided for @deleteSongLink.
  ///
  /// In de, this message translates to:
  /// **'Quelle entfernen'**
  String get deleteSongLink;

  /// No description provided for @deleteSongLinkMessage.
  ///
  /// In de, this message translates to:
  /// **'Diese Quelle aus dem Song entfernen?'**
  String get deleteSongLinkMessage;

  /// No description provided for @songLinkUrl.
  ///
  /// In de, this message translates to:
  /// **'Link (URL)'**
  String get songLinkUrl;

  /// No description provided for @songLinkLabel.
  ///
  /// In de, this message translates to:
  /// **'Beschriftung (optional)'**
  String get songLinkLabel;

  /// No description provided for @songLinkLabelHint.
  ///
  /// In de, this message translates to:
  /// **'Live 2009'**
  String get songLinkLabelHint;

  /// No description provided for @songLinkInvalid.
  ///
  /// In de, this message translates to:
  /// **'Gib einen Weblink ein, der mit https:// beginnt (ohne |).'**
  String get songLinkInvalid;

  /// No description provided for @songLinkFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Link konnte nicht geöffnet werden.'**
  String get songLinkFailed;

  /// No description provided for @songSelectNumber.
  ///
  /// In de, this message translates to:
  /// **'CCLI-Nummer {number}'**
  String songSelectNumber(String number);

  /// No description provided for @attachmentName.
  ///
  /// In de, this message translates to:
  /// **'Name des Anhangs'**
  String get attachmentName;

  /// No description provided for @pagesCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Seite} other{{count} Seiten}}'**
  String pagesCount(int count);

  /// No description provided for @liveView.
  ///
  /// In de, this message translates to:
  /// **'Im Live-Modus anzeigen'**
  String get liveView;

  /// No description provided for @liveViewChordPro.
  ///
  /// In de, this message translates to:
  /// **'ChordPro-Text'**
  String get liveViewChordPro;

  /// No description provided for @pdfCropMargin.
  ///
  /// In de, this message translates to:
  /// **'Weissen Rand der PDFs abschneiden'**
  String get pdfCropMargin;

  /// No description provided for @pdfCropMarginHint.
  ///
  /// In de, this message translates to:
  /// **'Im Live-Modus füllt der Inhalt der Seiten den Bildschirm'**
  String get pdfCropMarginHint;

  /// No description provided for @exportSong.
  ///
  /// In de, this message translates to:
  /// **'Exportieren'**
  String get exportSong;

  /// No description provided for @exported.
  ///
  /// In de, this message translates to:
  /// **'Exportiert'**
  String get exported;

  /// No description provided for @fileSaved.
  ///
  /// In de, this message translates to:
  /// **'Gespeichert'**
  String get fileSaved;

  /// No description provided for @exportedOpen.
  ///
  /// In de, this message translates to:
  /// **'Öffnen'**
  String get exportedOpen;

  /// No description provided for @openFileFailed.
  ///
  /// In de, this message translates to:
  /// **'Keine App konnte die Datei öffnen.'**
  String get openFileFailed;

  /// No description provided for @playLive.
  ///
  /// In de, this message translates to:
  /// **'Live spielen'**
  String get playLive;

  /// No description provided for @live.
  ///
  /// In de, this message translates to:
  /// **'Live'**
  String get live;

  /// No description provided for @chordView.
  ///
  /// In de, this message translates to:
  /// **'Akkord-Ansicht'**
  String get chordView;

  /// No description provided for @useDeviceSetting.
  ///
  /// In de, this message translates to:
  /// **'Wie in den Einstellungen'**
  String get useDeviceSetting;

  /// No description provided for @on.
  ///
  /// In de, this message translates to:
  /// **'Ein'**
  String get on;

  /// No description provided for @off.
  ///
  /// In de, this message translates to:
  /// **'Aus'**
  String get off;

  /// No description provided for @fontLarger.
  ///
  /// In de, this message translates to:
  /// **'Schrift grösser'**
  String get fontLarger;

  /// No description provided for @fontSmaller.
  ///
  /// In de, this message translates to:
  /// **'Schrift kleiner'**
  String get fontSmaller;

  /// No description provided for @fitToPage.
  ///
  /// In de, this message translates to:
  /// **'An Seite anpassen'**
  String get fitToPage;

  /// No description provided for @resetAdjustments.
  ///
  /// In de, this message translates to:
  /// **'Persönliche Anpassungen zurücksetzen'**
  String get resetAdjustments;

  /// No description provided for @personalAdjustments.
  ///
  /// In de, this message translates to:
  /// **'Persönliche Anpassungen'**
  String get personalAdjustments;

  /// No description provided for @scopePersonal.
  ///
  /// In de, this message translates to:
  /// **'Nur für dich – für alle anderen bleibt der Song unverändert.'**
  String get scopePersonal;

  /// No description provided for @scopeSet.
  ///
  /// In de, this message translates to:
  /// **'Für dieses Set – gilt für die ganze Band.'**
  String get scopeSet;

  /// No description provided for @scopeBand.
  ///
  /// In de, this message translates to:
  /// **'Für die ganze Band – gilt in allen ihren Sets.'**
  String get scopeBand;

  /// No description provided for @scopeSong.
  ///
  /// In de, this message translates to:
  /// **'Für den Song – ändert ihn für alle in der Organisation.'**
  String get scopeSong;

  /// No description provided for @keyPickerPersonal.
  ///
  /// In de, this message translates to:
  /// **'Meine Tonart – nur für mich'**
  String get keyPickerPersonal;

  /// No description provided for @keyPickerSet.
  ///
  /// In de, this message translates to:
  /// **'Tonart in diesem Set – für die ganze Band'**
  String get keyPickerSet;

  /// No description provided for @keyPickerBand.
  ///
  /// In de, this message translates to:
  /// **'Tonart der Band – für alle ihre Sets'**
  String get keyPickerBand;

  /// No description provided for @keyPickerPreview.
  ///
  /// In de, this message translates to:
  /// **'Tonart der Vorschau – nur zum Anschauen, der Song bleibt unverändert'**
  String get keyPickerPreview;

  /// No description provided for @keyPickerTemporary.
  ///
  /// In de, this message translates to:
  /// **'Meine Tonart für jetzt – nur auf diesem Gerät, bis du den Live-Modus verlässt'**
  String get keyPickerTemporary;

  /// No description provided for @liveKeyTemporary.
  ///
  /// In de, this message translates to:
  /// **'temporär (Set: {key})'**
  String liveKeyTemporary(String key);

  /// No description provided for @keyUseForBand.
  ///
  /// In de, this message translates to:
  /// **'Als Tonart der Band übernehmen'**
  String get keyUseForBand;

  /// No description provided for @keyUseForBandTitle.
  ///
  /// In de, this message translates to:
  /// **'{key} als Tonart der Band?'**
  String keyUseForBandTitle(String key);

  /// No description provided for @keyUseForBandMessage.
  ///
  /// In de, this message translates to:
  /// **'Die Band spielt den Song künftig in dieser Tonart, in allen ihren Sets. Dieses Set klingt gleich wie jetzt.'**
  String get keyUseForBandMessage;

  /// No description provided for @keyUseForBandOtherSets.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 weiteres Set mit diesem Song ändert seine Tonart mit.} other{{count} weitere Sets mit diesem Song ändern ihre Tonart mit.}}'**
  String keyUseForBandOtherSets(int count);

  /// No description provided for @keyUseForBandAction.
  ///
  /// In de, this message translates to:
  /// **'Übernehmen'**
  String get keyUseForBandAction;

  /// No description provided for @keyUseForBandDone.
  ///
  /// In de, this message translates to:
  /// **'Tonart der Band: {key}'**
  String keyUseForBandDone(String key);

  /// No description provided for @editTitle.
  ///
  /// In de, this message translates to:
  /// **'Titel bearbeiten'**
  String get editTitle;

  /// No description provided for @title.
  ///
  /// In de, this message translates to:
  /// **'Titel'**
  String get title;

  /// No description provided for @artist.
  ///
  /// In de, this message translates to:
  /// **'Interpret'**
  String get artist;

  /// No description provided for @noContent.
  ///
  /// In de, this message translates to:
  /// **'Dieser Song hat noch keinen ChordPro-Text.'**
  String get noContent;

  /// No description provided for @addChordPro.
  ///
  /// In de, this message translates to:
  /// **'ChordPro-Text erfassen'**
  String get addChordPro;

  /// No description provided for @keyLabel.
  ///
  /// In de, this message translates to:
  /// **'Tonart: {key}'**
  String keyLabel(String key);

  /// No description provided for @bpm.
  ///
  /// In de, this message translates to:
  /// **'{tempo} BPM'**
  String bpm(int tempo);

  /// No description provided for @noKeyForDegrees.
  ///
  /// In de, this message translates to:
  /// **'Für Nashville-Zahlen und Stufen braucht der Song eine Tonart.'**
  String get noKeyForDegrees;

  /// No description provided for @firstVerseChordsOnly.
  ///
  /// In de, this message translates to:
  /// **'Akkorde nur in Verse 1'**
  String get firstVerseChordsOnly;

  /// No description provided for @noVersesForFirstVerseChords.
  ///
  /// In de, this message translates to:
  /// **'Der Song hat keine weiteren Verses mit Akkorden.'**
  String get noVersesForFirstVerseChords;

  /// No description provided for @verseChords.
  ///
  /// In de, this message translates to:
  /// **'Akkorde in Verses'**
  String get verseChords;

  /// No description provided for @verseChordsAll.
  ///
  /// In de, this message translates to:
  /// **'Akkorde in allen Verses'**
  String get verseChordsAll;

  /// No description provided for @verseChordsStacked.
  ///
  /// In de, this message translates to:
  /// **'Verses untereinander'**
  String get verseChordsStacked;

  /// No description provided for @chorusesStacked.
  ///
  /// In de, this message translates to:
  /// **'Choruses untereinander'**
  String get chorusesStacked;

  /// No description provided for @settingsVerseChordsHint.
  ///
  /// In de, this message translates to:
  /// **'Gilt auf diesem Gerät für alle Songs. Pro Song kannst du in den persönlichen Anpassungen oder im Live-Modus etwas anderes wählen.'**
  String get settingsVerseChordsHint;

  /// No description provided for @settingsChorusesStackedHint.
  ///
  /// In de, this message translates to:
  /// **'Choruses, deren Text sich ändert, stehen auf diesem Gerät in allen Songs untereinander. Pro Song kannst du etwas anderes wählen.'**
  String get settingsChorusesStackedHint;

  /// No description provided for @editorTitleNew.
  ///
  /// In de, this message translates to:
  /// **'Neuer Song'**
  String get editorTitleNew;

  /// No description provided for @editorTitleEdit.
  ///
  /// In de, this message translates to:
  /// **'Song bearbeiten'**
  String get editorTitleEdit;

  /// No description provided for @insertChord.
  ///
  /// In de, this message translates to:
  /// **'Akkord einfügen'**
  String get insertChord;

  /// Short label of the editor toolbar button that inserts a chord (#1466).
  ///
  /// In de, this message translates to:
  /// **'Akkord'**
  String get editorChordButton;

  /// No description provided for @discardChangesTitle.
  ///
  /// In de, this message translates to:
  /// **'Änderungen verwerfen?'**
  String get discardChangesTitle;

  /// No description provided for @discardChangesMessage.
  ///
  /// In de, this message translates to:
  /// **'Deine Änderungen wurden noch nicht gespeichert.'**
  String get discardChangesMessage;

  /// No description provided for @settingsEditorFontSizeHint.
  ///
  /// In de, this message translates to:
  /// **'Gilt nur auf diesem Gerät.'**
  String get settingsEditorFontSizeHint;

  /// No description provided for @editorSettings.
  ///
  /// In de, this message translates to:
  /// **'Editor-Einstellungen'**
  String get editorSettings;

  /// No description provided for @settingsEditorFontSize.
  ///
  /// In de, this message translates to:
  /// **'Schriftgrösse im Editor'**
  String get settingsEditorFontSize;

  /// No description provided for @transposeText.
  ///
  /// In de, this message translates to:
  /// **'Transponieren'**
  String get transposeText;

  /// No description provided for @transposeAction.
  ///
  /// In de, this message translates to:
  /// **'Transponieren'**
  String get transposeAction;

  /// No description provided for @transposeSelection.
  ///
  /// In de, this message translates to:
  /// **'Auswahl'**
  String get transposeSelection;

  /// No description provided for @transposeSong.
  ///
  /// In de, this message translates to:
  /// **'Ganzer Song'**
  String get transposeSong;

  /// No description provided for @transposeKey.
  ///
  /// In de, this message translates to:
  /// **'Neue Tonart'**
  String get transposeKey;

  /// No description provided for @transposeUp.
  ///
  /// In de, this message translates to:
  /// **'Einen Halbton höher'**
  String get transposeUp;

  /// No description provided for @transposeDown.
  ///
  /// In de, this message translates to:
  /// **'Einen Halbton tiefer'**
  String get transposeDown;

  /// No description provided for @transposeHint.
  ///
  /// In de, this message translates to:
  /// **'Ändert die Akkorde und die Tonart im Text, also für alle. Tabulaturen und Noten bleiben, wie sie sind.'**
  String get transposeHint;

  /// No description provided for @transposeHintSets.
  ///
  /// In de, this message translates to:
  /// **'Tonarten, die ihr in Sets, für die Band oder für dich gewählt habt, verschieben sich mit.'**
  String get transposeHintSets;

  /// No description provided for @transposeNone.
  ///
  /// In de, this message translates to:
  /// **'Hier gibt es keine Akkorde zum Transponieren.'**
  String get transposeNone;

  /// No description provided for @editorStartHint.
  ///
  /// In de, this message translates to:
  /// **'Schreib einfach los oder beginne so:'**
  String get editorStartHint;

  /// No description provided for @editorStartPaste.
  ///
  /// In de, this message translates to:
  /// **'Text einfügen'**
  String get editorStartPaste;

  /// No description provided for @editorStartPasteHint.
  ///
  /// In de, this message translates to:
  /// **'Aus der Zwischenablage. Akkorde über dem Text und Abschnitte wie «Vers 1» werden erkannt.'**
  String get editorStartPasteHint;

  /// No description provided for @editorStartTemplate.
  ///
  /// In de, this message translates to:
  /// **'Mit Vorlage beginnen'**
  String get editorStartTemplate;

  /// No description provided for @editorStartTemplateHint.
  ///
  /// In de, this message translates to:
  /// **'Titel, Interpret, Tonart, ein Vers und ein Refrain zum Ausfüllen.'**
  String get editorStartTemplateHint;

  /// No description provided for @editorStartNoText.
  ///
  /// In de, this message translates to:
  /// **'In der Zwischenablage ist kein Text, oder setDING darf ihn nicht lesen. Füge ihn mit Ctrl+V oder langem Tippen ein.'**
  String get editorStartNoText;

  /// No description provided for @editorProblems.
  ///
  /// In de, this message translates to:
  /// **'Probleme im Text'**
  String get editorProblems;

  /// No description provided for @editorProblemsHint.
  ///
  /// In de, this message translates to:
  /// **'Diese Stellen werden wahrscheinlich nicht wie gewünscht angezeigt. Tippe auf eine, um dorthin zu springen.'**
  String get editorProblemsHint;

  /// No description provided for @editorProblemsNone.
  ///
  /// In de, this message translates to:
  /// **'Keine Probleme gefunden.'**
  String get editorProblemsNone;

  /// No description provided for @editorOutline.
  ///
  /// In de, this message translates to:
  /// **'Gliederung'**
  String get editorOutline;

  /// No description provided for @editorOutlineEmpty.
  ///
  /// In de, this message translates to:
  /// **'Der Song hat noch keine Abschnitte. Mit «Abschnitt» in der Leiste fügst du einen ein.'**
  String get editorOutlineEmpty;

  /// No description provided for @editorOutlineDuplicate.
  ///
  /// In de, this message translates to:
  /// **'Abschnitt duplizieren'**
  String get editorOutlineDuplicate;

  /// No description provided for @editorOutlineMove.
  ///
  /// In de, this message translates to:
  /// **'Ziehen zum Verschieben'**
  String get editorOutlineMove;

  /// No description provided for @renameSection.
  ///
  /// In de, this message translates to:
  /// **'Abschnitt umbenennen'**
  String get renameSection;

  /// No description provided for @renameSectionNone.
  ///
  /// In de, this message translates to:
  /// **'Setze den Cursor zuerst in einen Abschnitt.'**
  String get renameSectionNone;

  /// No description provided for @renumberVerses.
  ///
  /// In de, this message translates to:
  /// **'Verse neu nummerieren'**
  String get renumberVerses;

  /// No description provided for @renumberVersesNone.
  ///
  /// In de, this message translates to:
  /// **'Keine Verse neu zu nummerieren.'**
  String get renumberVersesNone;

  /// No description provided for @renumberVersesDone.
  ///
  /// In de, this message translates to:
  /// **'Verse neu nummeriert.'**
  String get renumberVersesDone;

  /// No description provided for @renumberVersesBands.
  ///
  /// In de, this message translates to:
  /// **'Verse neu nummeriert. Hat eine Band einen eigenen Songablauf, passe die Nummern dort selbst an.'**
  String get renumberVersesBands;

  /// No description provided for @copyChords.
  ///
  /// In de, this message translates to:
  /// **'Akkorde übernehmen'**
  String get copyChords;

  /// No description provided for @copyChordsFrom.
  ///
  /// In de, this message translates to:
  /// **'Von'**
  String get copyChordsFrom;

  /// No description provided for @copyChordsTo.
  ///
  /// In de, this message translates to:
  /// **'Nach'**
  String get copyChordsTo;

  /// No description provided for @copyChordsAction.
  ///
  /// In de, this message translates to:
  /// **'Übernehmen'**
  String get copyChordsAction;

  /// No description provided for @copyChordsHas.
  ///
  /// In de, this message translates to:
  /// **'Hat schon Akkorde'**
  String get copyChordsHas;

  /// No description provided for @copyChordsHint.
  ///
  /// In de, this message translates to:
  /// **'Zeile für Zeile, auf die passenden Silben. Kontrolliere danach, ob die Akkorde stimmen.'**
  String get copyChordsHint;

  /// No description provided for @copyChordsReplaces.
  ///
  /// In de, this message translates to:
  /// **'Ein gewählter Abschnitt hat schon Akkorde. Sie werden ersetzt.'**
  String get copyChordsReplaces;

  /// No description provided for @copyChordsNone.
  ///
  /// In de, this message translates to:
  /// **'Dafür braucht der Song zwei Abschnitte mit Text, einen davon mit Akkorden.'**
  String get copyChordsNone;

  /// No description provided for @chordMode.
  ///
  /// In de, this message translates to:
  /// **'Akkorde bearbeiten'**
  String get chordMode;

  /// No description provided for @chordModeTooltip.
  ///
  /// In de, this message translates to:
  /// **'Akkorde in der Vorschau durch Tippen setzen, ändern und verschieben'**
  String get chordModeTooltip;

  /// No description provided for @chordModeHint.
  ///
  /// In de, this message translates to:
  /// **'Tippe auf eine Silbe, eine Lücke oder einen Akkord.'**
  String get chordModeHint;

  /// No description provided for @chordModeSet.
  ///
  /// In de, this message translates to:
  /// **'Akkord für diese Stelle wählen'**
  String get chordModeSet;

  /// No description provided for @chordModeChange.
  ///
  /// In de, this message translates to:
  /// **'Akkord ändern, oder in der Vorschau ziehen'**
  String get chordModeChange;

  /// No description provided for @chordModeOther.
  ///
  /// In de, this message translates to:
  /// **'Anderer Akkord'**
  String get chordModeOther;

  /// No description provided for @chordModeInvalid.
  ///
  /// In de, this message translates to:
  /// **'Das ist kein Akkord, z. B. Am7 oder D/F#.'**
  String get chordModeInvalid;

  /// No description provided for @chordModeRemove.
  ///
  /// In de, this message translates to:
  /// **'Akkord löschen'**
  String get chordModeRemove;

  /// No description provided for @chordModeDone.
  ///
  /// In de, this message translates to:
  /// **'Akkorde bearbeiten beenden'**
  String get chordModeDone;

  /// No description provided for @nudgeChordLeft.
  ///
  /// In de, this message translates to:
  /// **'Ein Zeichen nach links'**
  String get nudgeChordLeft;

  /// No description provided for @nudgeChordRight.
  ///
  /// In de, this message translates to:
  /// **'Ein Zeichen nach rechts'**
  String get nudgeChordRight;

  /// No description provided for @editorImprovements.
  ///
  /// In de, this message translates to:
  /// **'{count} Verbesserungen möglich'**
  String editorImprovements(int count);

  /// No description provided for @editorImprovementsApplyAll.
  ///
  /// In de, this message translates to:
  /// **'Alle anwenden'**
  String get editorImprovementsApplyAll;

  /// No description provided for @editorImprovementsShowList.
  ///
  /// In de, this message translates to:
  /// **'Verbesserungen einzeln anzeigen'**
  String get editorImprovementsShowList;

  /// No description provided for @editorImprovementsHideList.
  ///
  /// In de, this message translates to:
  /// **'Liste schliessen'**
  String get editorImprovementsHideList;

  /// No description provided for @editorSection.
  ///
  /// In de, this message translates to:
  /// **'Abschnitt'**
  String get editorSection;

  /// No description provided for @editorInsert.
  ///
  /// In de, this message translates to:
  /// **'Einfügen'**
  String get editorInsert;

  /// No description provided for @editorComment.
  ///
  /// In de, this message translates to:
  /// **'Kommentar'**
  String get editorComment;

  /// No description provided for @editorMoreSections.
  ///
  /// In de, this message translates to:
  /// **'Weitere Abschnitte'**
  String get editorMoreSections;

  /// No description provided for @editorGroupTextFormat.
  ///
  /// In de, this message translates to:
  /// **'Textformat'**
  String get editorGroupTextFormat;

  /// No description provided for @editorGroupSpecialChords.
  ///
  /// In de, this message translates to:
  /// **'Besondere Akkorde'**
  String get editorGroupSpecialChords;

  /// No description provided for @editorGroupLayout.
  ///
  /// In de, this message translates to:
  /// **'Layout'**
  String get editorGroupLayout;

  /// No description provided for @editorGroupMoveChord.
  ///
  /// In de, this message translates to:
  /// **'Akkord verschieben'**
  String get editorGroupMoveChord;

  /// No description provided for @showPreview.
  ///
  /// In de, this message translates to:
  /// **'Vorschau anzeigen'**
  String get showPreview;

  /// No description provided for @hidePreview.
  ///
  /// In de, this message translates to:
  /// **'Vorschau ausblenden'**
  String get hidePreview;

  /// No description provided for @songDetailsMore.
  ///
  /// In de, this message translates to:
  /// **'Weitere Angaben'**
  String get songDetailsMore;

  /// No description provided for @editorSaved.
  ///
  /// In de, this message translates to:
  /// **'Gespeichert'**
  String get editorSaved;

  /// No description provided for @draftTitle.
  ///
  /// In de, this message translates to:
  /// **'Nicht gespeicherten Text wiederherstellen?'**
  String get draftTitle;

  /// No description provided for @draftMessage.
  ///
  /// In de, this message translates to:
  /// **'Beim letzten Bearbeiten wurden Änderungen nicht gespeichert. Sie sind nur auf diesem Gerät vorhanden.'**
  String get draftMessage;

  /// No description provided for @draftMessageChanged.
  ///
  /// In de, this message translates to:
  /// **'Beim letzten Bearbeiten wurden Änderungen nicht gespeichert. Sie sind nur auf diesem Gerät vorhanden. Der Song wurde seither geändert; wenn du den wiederhergestellten Text speicherst, ersetzt er diese Änderungen.'**
  String get draftMessageChanged;

  /// No description provided for @songChangedMeanwhileTitle.
  ///
  /// In de, this message translates to:
  /// **'Song inzwischen geändert'**
  String get songChangedMeanwhileTitle;

  /// No description provided for @songChangedMeanwhileMessage.
  ///
  /// In de, this message translates to:
  /// **'Während du den Song bearbeitet hast, wurde er an anderer Stelle geändert. Beim Überschreiben gehen diese Änderungen verloren.'**
  String get songChangedMeanwhileMessage;

  /// No description provided for @overwrite.
  ///
  /// In de, this message translates to:
  /// **'Überschreiben'**
  String get overwrite;

  /// No description provided for @restore.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellen'**
  String get restore;

  /// No description provided for @sectionVerse.
  ///
  /// In de, this message translates to:
  /// **'Verse'**
  String get sectionVerse;

  /// No description provided for @sectionChorus.
  ///
  /// In de, this message translates to:
  /// **'Chorus'**
  String get sectionChorus;

  /// No description provided for @sectionBridge.
  ///
  /// In de, this message translates to:
  /// **'Bridge'**
  String get sectionBridge;

  /// No description provided for @sectionTab.
  ///
  /// In de, this message translates to:
  /// **'Tab'**
  String get sectionTab;

  /// No description provided for @sectionGrid.
  ///
  /// In de, this message translates to:
  /// **'Grid'**
  String get sectionGrid;

  /// No description provided for @setsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Sets. Erstelle ein Set für deinen nächsten Auftritt.'**
  String get setsEmpty;

  /// No description provided for @newSet.
  ///
  /// In de, this message translates to:
  /// **'Neues Set'**
  String get newSet;

  /// No description provided for @editSet.
  ///
  /// In de, this message translates to:
  /// **'Set bearbeiten'**
  String get editSet;

  /// No description provided for @setName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get setName;

  /// No description provided for @gigDate.
  ///
  /// In de, this message translates to:
  /// **'Datum'**
  String get gigDate;

  /// No description provided for @venue.
  ///
  /// In de, this message translates to:
  /// **'Ort'**
  String get venue;

  /// No description provided for @noDate.
  ///
  /// In de, this message translates to:
  /// **'Kein Datum'**
  String get noDate;

  /// No description provided for @pickDate.
  ///
  /// In de, this message translates to:
  /// **'Datum wählen'**
  String get pickDate;

  /// No description provided for @clearDate.
  ///
  /// In de, this message translates to:
  /// **'Datum entfernen'**
  String get clearDate;

  /// The last two items of a list, e.g. times of day: "9:30 und 11:00"; items holds the others, joined with commas.
  ///
  /// In de, this message translates to:
  /// **'{items} und {last}'**
  String listAnd(String items, String last);

  /// No description provided for @addSetDate.
  ///
  /// In de, this message translates to:
  /// **'Termin hinzufügen'**
  String get addSetDate;

  /// No description provided for @removeSetDate.
  ///
  /// In de, this message translates to:
  /// **'Diesen Termin entfernen'**
  String get removeSetDate;

  /// No description provided for @noTime.
  ///
  /// In de, this message translates to:
  /// **'Keine Uhrzeit'**
  String get noTime;

  /// No description provided for @pickTime.
  ///
  /// In de, this message translates to:
  /// **'Uhrzeit wählen'**
  String get pickTime;

  /// No description provided for @clearTime.
  ///
  /// In de, this message translates to:
  /// **'Uhrzeit entfernen'**
  String get clearTime;

  /// No description provided for @itemCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Leer} =1{1 Eintrag} other{{count} Einträge}}'**
  String itemCount(int count);

  /// No description provided for @offlineMissing.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song nicht offline} other{{count} Songs nicht offline}}'**
  String offlineMissing(int count);

  /// No description provided for @offlineMissingTooltip.
  ///
  /// In de, this message translates to:
  /// **'Nicht alle Songs und PDFs dieses Sets sind auf dem Gerät. Verbinde es mit dem Netz und warte den Abgleich ab.'**
  String get offlineMissingTooltip;

  /// No description provided for @syncStale.
  ///
  /// In de, this message translates to:
  /// **'Letzter Abgleich mit dem Server: {time}. Die Sets auf diesem Gerät sind vielleicht nicht aktuell.'**
  String syncStale(String time);

  /// No description provided for @syncStaleNever.
  ///
  /// In de, this message translates to:
  /// **'Dieses Gerät hat sich noch nicht mit dem Server abgeglichen. Die Sets sind vielleicht nicht aktuell.'**
  String get syncStaleNever;

  /// No description provided for @syncUnsent.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Änderung von diesem Gerät ist} other{{count} Änderungen von diesem Gerät sind}} noch nicht auf dem Server.'**
  String syncUnsent(int count);

  /// No description provided for @addSongs.
  ///
  /// In de, this message translates to:
  /// **'Songs hinzufügen'**
  String get addSongs;

  /// No description provided for @pause.
  ///
  /// In de, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @textItem.
  ///
  /// In de, this message translates to:
  /// **'Text'**
  String get textItem;

  /// No description provided for @markerIconBreak.
  ///
  /// In de, this message translates to:
  /// **'Pause'**
  String get markerIconBreak;

  /// No description provided for @markerIconDrinks.
  ///
  /// In de, this message translates to:
  /// **'Getränke'**
  String get markerIconDrinks;

  /// No description provided for @markerIconAnnouncement.
  ///
  /// In de, this message translates to:
  /// **'Ansage'**
  String get markerIconAnnouncement;

  /// No description provided for @markerIconMicrophone.
  ///
  /// In de, this message translates to:
  /// **'Rede'**
  String get markerIconMicrophone;

  /// No description provided for @markerIconGuest.
  ///
  /// In de, this message translates to:
  /// **'Gast'**
  String get markerIconGuest;

  /// No description provided for @markerIconEncore.
  ///
  /// In de, this message translates to:
  /// **'Zugabe'**
  String get markerIconEncore;

  /// No description provided for @markerIconTransition.
  ///
  /// In de, this message translates to:
  /// **'Übergang'**
  String get markerIconTransition;

  /// No description provided for @markerIconSolo.
  ///
  /// In de, this message translates to:
  /// **'Solo'**
  String get markerIconSolo;

  /// No description provided for @markerIconApplause.
  ///
  /// In de, this message translates to:
  /// **'Applaus'**
  String get markerIconApplause;

  /// No description provided for @markerIconInstrument.
  ///
  /// In de, this message translates to:
  /// **'Instrumentwechsel'**
  String get markerIconInstrument;

  /// No description provided for @markerIconTuning.
  ///
  /// In de, this message translates to:
  /// **'Stimmen'**
  String get markerIconTuning;

  /// No description provided for @markerIconClick.
  ///
  /// In de, this message translates to:
  /// **'Click'**
  String get markerIconClick;

  /// No description provided for @markerIconLight.
  ///
  /// In de, this message translates to:
  /// **'Licht'**
  String get markerIconLight;

  /// No description provided for @markerIconEffects.
  ///
  /// In de, this message translates to:
  /// **'Effekte'**
  String get markerIconEffects;

  /// No description provided for @markerIconCelebration.
  ///
  /// In de, this message translates to:
  /// **'Feier'**
  String get markerIconCelebration;

  /// No description provided for @markerIconInfo.
  ///
  /// In de, this message translates to:
  /// **'Hinweis'**
  String get markerIconInfo;

  /// No description provided for @markerIconWarning.
  ///
  /// In de, this message translates to:
  /// **'Achtung'**
  String get markerIconWarning;

  /// No description provided for @marker.
  ///
  /// In de, this message translates to:
  /// **'Hinweis'**
  String get marker;

  /// No description provided for @addMarker.
  ///
  /// In de, this message translates to:
  /// **'Hinweis hinzufügen'**
  String get addMarker;

  /// No description provided for @editMarker.
  ///
  /// In de, this message translates to:
  /// **'Hinweis bearbeiten'**
  String get editMarker;

  /// No description provided for @markerText.
  ///
  /// In de, this message translates to:
  /// **'Titel'**
  String get markerText;

  /// No description provided for @markerDetails.
  ///
  /// In de, this message translates to:
  /// **'Notizen'**
  String get markerDetails;

  /// No description provided for @markerDetailsHint.
  ///
  /// In de, this message translates to:
  /// **'Zum Vorlesen im Live-Modus, z. B. ein Bibeltext oder eine Ansage. Die ganze Band kann sie lesen.'**
  String get markerDetailsHint;

  /// No description provided for @markerDetailsCut.
  ///
  /// In de, this message translates to:
  /// **'Höchstens {max} Zeichen: Der Rest wurde abgeschnitten.'**
  String markerDetailsCut(int max);

  /// No description provided for @markerHasDetails.
  ///
  /// In de, this message translates to:
  /// **'Mit Notizen'**
  String get markerHasDetails;

  /// No description provided for @markerPreview.
  ///
  /// In de, this message translates to:
  /// **'Vorschau'**
  String get markerPreview;

  /// No description provided for @markerGroupBreak.
  ///
  /// In de, this message translates to:
  /// **'Pause'**
  String get markerGroupBreak;

  /// No description provided for @markerGroupAnnouncement.
  ///
  /// In de, this message translates to:
  /// **'Ansage'**
  String get markerGroupAnnouncement;

  /// No description provided for @markerGroupFlow.
  ///
  /// In de, this message translates to:
  /// **'Ablauf'**
  String get markerGroupFlow;

  /// No description provided for @markerGroupStage.
  ///
  /// In de, this message translates to:
  /// **'Bühne'**
  String get markerGroupStage;

  /// No description provided for @markerGroupShow.
  ///
  /// In de, this message translates to:
  /// **'Show'**
  String get markerGroupShow;

  /// No description provided for @markerGroupGeneral.
  ///
  /// In de, this message translates to:
  /// **'Allgemein'**
  String get markerGroupGeneral;

  /// No description provided for @setEmpty.
  ///
  /// In de, this message translates to:
  /// **'Dieses Set ist leer. Füge Songs hinzu.'**
  String get setEmpty;

  /// No description provided for @deleteSetTitle.
  ///
  /// In de, this message translates to:
  /// **'Set löschen?'**
  String get deleteSetTitle;

  /// No description provided for @deleteSetMessage.
  ///
  /// In de, this message translates to:
  /// **'«{name}» wird gelöscht. Die Songs bleiben erhalten.'**
  String deleteSetMessage(String name);

  /// No description provided for @removeFromSet.
  ///
  /// In de, this message translates to:
  /// **'Aus dem Set entfernen'**
  String get removeFromSet;

  /// No description provided for @selectSongs.
  ///
  /// In de, this message translates to:
  /// **'Songs auswählen'**
  String get selectSongs;

  /// No description provided for @selectedCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine ausgewählt} =1{1 ausgewählt} other{{count} ausgewählt}}'**
  String selectedCount(int count);

  /// No description provided for @songMissing.
  ///
  /// In de, this message translates to:
  /// **'Song nicht mehr vorhanden'**
  String get songMissing;

  /// No description provided for @liveNext.
  ///
  /// In de, this message translates to:
  /// **'Nächster: {title}'**
  String liveNext(String title);

  /// No description provided for @liveWebNotice.
  ///
  /// In de, this message translates to:
  /// **'Im Browser nicht offline-sicher – auf der Bühne die App verwenden'**
  String get liveWebNotice;

  /// No description provided for @liveMidiConnected.
  ///
  /// In de, this message translates to:
  /// **'Keyboard verbunden: {name}'**
  String liveMidiConnected(String name);

  /// No description provided for @liveMidiNotConnected.
  ///
  /// In de, this message translates to:
  /// **'Keyboard nicht verbunden'**
  String get liveMidiNotConnected;

  /// No description provided for @liveMidiSendAgain.
  ///
  /// In de, this message translates to:
  /// **'Programm erneut senden'**
  String get liveMidiSendAgain;

  /// No description provided for @liveMidiButton.
  ///
  /// In de, this message translates to:
  /// **'Keyboard-Programm (lange drücken: erneut senden)'**
  String get liveMidiButton;

  /// No description provided for @liveMidiChange.
  ///
  /// In de, this message translates to:
  /// **'Programm ändern'**
  String get liveMidiChange;

  /// No description provided for @liveMidiSameAsPrevious.
  ///
  /// In de, this message translates to:
  /// **'Wie vorheriger Song'**
  String get liveMidiSameAsPrevious;

  /// No description provided for @liveMidiPreviousProgram.
  ///
  /// In de, this message translates to:
  /// **'{program} – aus «{title}»'**
  String liveMidiPreviousProgram(String program, String title);

  /// No description provided for @liveMidiNoPrevious.
  ///
  /// In de, this message translates to:
  /// **'Kein früherer Song mit Programm'**
  String get liveMidiNoPrevious;

  /// No description provided for @liveMidiSaved.
  ///
  /// In de, this message translates to:
  /// **'Keyboard-Programm gespeichert'**
  String get liveMidiSaved;

  /// No description provided for @liveMidiRemoved.
  ///
  /// In de, this message translates to:
  /// **'Keyboard-Programm entfernt'**
  String get liveMidiRemoved;

  /// No description provided for @liveMidiTakeOverWaiting.
  ///
  /// In de, this message translates to:
  /// **'Wähle am Keyboard einen Klang'**
  String get liveMidiTakeOverWaiting;

  /// No description provided for @liveMidiTakeOver.
  ///
  /// In de, this message translates to:
  /// **'Übernehmen: {program}'**
  String liveMidiTakeOver(String program);

  /// No description provided for @liveMidiTakeOverHint.
  ///
  /// In de, this message translates to:
  /// **'setDING übernimmt das Programm, das das Keyboard sendet.'**
  String get liveMidiTakeOverHint;

  /// No description provided for @liveMidiTakeOverNordHint.
  ///
  /// In de, this message translates to:
  /// **'Kommt nichts an? Stelle am Nord im MIDI-Menü «Program Change» auf «Send» oder «Send & Receive».'**
  String get liveMidiTakeOverNordHint;

  /// No description provided for @liveMidiTakeOverSame.
  ///
  /// In de, this message translates to:
  /// **'Das ist bereits das Programm des Songs'**
  String get liveMidiTakeOverSame;

  /// No description provided for @liveWakeLockNotice.
  ///
  /// In de, this message translates to:
  /// **'Bildschirm kann sich ausschalten – Energieeinstellungen des Geräts prüfen'**
  String get liveWakeLockNotice;

  /// No description provided for @liveEnd.
  ///
  /// In de, this message translates to:
  /// **'Ende des Sets'**
  String get liveEnd;

  /// No description provided for @liveSetOverview.
  ///
  /// In de, this message translates to:
  /// **'Set-Übersicht'**
  String get liveSetOverview;

  /// No description provided for @liveOrderForSet.
  ///
  /// In de, this message translates to:
  /// **'Songs verschieben ändert die Reihenfolge dieses Sets – für die ganze Band.'**
  String get liveOrderForSet;

  /// No description provided for @liveOrderForNow.
  ///
  /// In de, this message translates to:
  /// **'Verschieben ändert die Reihenfolge nur für jetzt – nur auf diesem Gerät, bis du den Live-Modus verlässt.'**
  String get liveOrderForNow;

  /// No description provided for @liveOrderTemporary.
  ///
  /// In de, this message translates to:
  /// **'Temporäre Reihenfolge'**
  String get liveOrderTemporary;

  /// No description provided for @liveOrderReset.
  ///
  /// In de, this message translates to:
  /// **'Zurück zur Set-Reihenfolge'**
  String get liveOrderReset;

  /// No description provided for @liveOrderMove.
  ///
  /// In de, this message translates to:
  /// **'Verschieben'**
  String get liveOrderMove;

  /// No description provided for @liveSyncUpToDate.
  ///
  /// In de, this message translates to:
  /// **'Alles ist aktuell.'**
  String get liveSyncUpToDate;

  /// No description provided for @liveSyncOffer.
  ///
  /// In de, this message translates to:
  /// **'Die anderen sehen deine Änderung erst, wenn du synchronisierst.'**
  String get liveSyncOffer;

  /// No description provided for @liveExit.
  ///
  /// In de, this message translates to:
  /// **'Live-Modus beenden'**
  String get liveExit;

  /// No description provided for @liveZonePrevious.
  ///
  /// In de, this message translates to:
  /// **'Zurückblättern'**
  String get liveZonePrevious;

  /// No description provided for @liveZoneControls.
  ///
  /// In de, this message translates to:
  /// **'Steuerung'**
  String get liveZoneControls;

  /// No description provided for @liveZoneNext.
  ///
  /// In de, this message translates to:
  /// **'Weiterblättern'**
  String get liveZoneNext;

  /// No description provided for @liveBackAgain.
  ///
  /// In de, this message translates to:
  /// **'Nochmals zurück, um den Live-Modus zu beenden'**
  String get liveBackAgain;

  /// No description provided for @liveLeaveProjectingTitle.
  ///
  /// In de, this message translates to:
  /// **'Live-Modus beenden?'**
  String get liveLeaveProjectingTitle;

  /// No description provided for @liveLeaveProjectingMessage.
  ///
  /// In de, this message translates to:
  /// **'Die Projektion der Liedtexte endet, das Publikum sieht dann keine Texte mehr.'**
  String get liveLeaveProjectingMessage;

  /// No description provided for @liveEnded.
  ///
  /// In de, this message translates to:
  /// **'Live-Modus beendet bei {title}'**
  String liveEnded(String title);

  /// No description provided for @liveResume.
  ///
  /// In de, this message translates to:
  /// **'Fortsetzen'**
  String get liveResume;

  /// No description provided for @liveSetEnd.
  ///
  /// In de, this message translates to:
  /// **'Ende des Sets'**
  String get liveSetEnd;

  /// No description provided for @liveSongEnd.
  ///
  /// In de, this message translates to:
  /// **'Ende des Songs'**
  String get liveSongEnd;

  /// No description provided for @liveLabelExit.
  ///
  /// In de, this message translates to:
  /// **'Beenden'**
  String get liveLabelExit;

  /// No description provided for @liveLabelSet.
  ///
  /// In de, this message translates to:
  /// **'Set'**
  String get liveLabelSet;

  /// No description provided for @liveLabelProgram.
  ///
  /// In de, this message translates to:
  /// **'Programm'**
  String get liveLabelProgram;

  /// No description provided for @liveLabelVerses.
  ///
  /// In de, this message translates to:
  /// **'Verses'**
  String get liveLabelVerses;

  /// No description provided for @liveLabelAnnotations.
  ///
  /// In de, this message translates to:
  /// **'Notizen'**
  String get liveLabelAnnotations;

  /// No description provided for @liveLabelDraw.
  ///
  /// In de, this message translates to:
  /// **'Zeichnen'**
  String get liveLabelDraw;

  /// No description provided for @liveLabelMore.
  ///
  /// In de, this message translates to:
  /// **'Mehr'**
  String get liveLabelMore;

  /// No description provided for @liveLabelFont.
  ///
  /// In de, this message translates to:
  /// **'Schrift'**
  String get liveLabelFont;

  /// No description provided for @liveFontMenu.
  ///
  /// In de, this message translates to:
  /// **'Schriftgrösse'**
  String get liveFontMenu;

  /// No description provided for @liveLabelKey.
  ///
  /// In de, this message translates to:
  /// **'Tonart'**
  String get liveLabelKey;

  /// Button on the projected lyrics page (in the browser) that switches to full screen.
  ///
  /// In de, this message translates to:
  /// **'Vollbild'**
  String get projectionFullScreen;

  /// No description provided for @projectionStart.
  ///
  /// In de, this message translates to:
  /// **'Liedtext projizieren'**
  String get projectionStart;

  /// No description provided for @projectionTitle.
  ///
  /// In de, this message translates to:
  /// **'Liedtext projizieren'**
  String get projectionTitle;

  /// No description provided for @projectionHint.
  ///
  /// In de, this message translates to:
  /// **'Öffne diese Adresse im Browser eines Geräts im selben Netzwerk (Beamer-Laptop, Fernseher, OBS). Der Text folgt dem Live-Modus.'**
  String get projectionHint;

  /// No description provided for @projectionLowerThird.
  ///
  /// In de, this message translates to:
  /// **'Bauchbinde (OBS)'**
  String get projectionLowerThird;

  /// No description provided for @projectionNoNetwork.
  ///
  /// In de, this message translates to:
  /// **'Kein Netzwerk gefunden. Verbinde dieses Gerät mit einem WLAN oder schalte seinen Hotspot ein.'**
  String get projectionNoNetwork;

  /// No description provided for @projectionStop.
  ///
  /// In de, this message translates to:
  /// **'Projektion beenden'**
  String get projectionStop;

  /// No description provided for @projectionLinks.
  ///
  /// In de, this message translates to:
  /// **'Projektion: Adressen'**
  String get projectionLinks;

  /// No description provided for @projectionCopyLink.
  ///
  /// In de, this message translates to:
  /// **'Adresse kopieren'**
  String get projectionCopyLink;

  /// No description provided for @projectionLinkCopied.
  ///
  /// In de, this message translates to:
  /// **'Adresse kopiert'**
  String get projectionLinkCopied;

  /// No description provided for @projectionPrevious.
  ///
  /// In de, this message translates to:
  /// **'Vorherige Folie'**
  String get projectionPrevious;

  /// No description provided for @projectionNext.
  ///
  /// In de, this message translates to:
  /// **'Nächste Folie'**
  String get projectionNext;

  /// No description provided for @projectionFollow.
  ///
  /// In de, this message translates to:
  /// **'Wieder dem Live-Modus folgen'**
  String get projectionFollow;

  /// No description provided for @projectionBlank.
  ///
  /// In de, this message translates to:
  /// **'Projektion schwarz'**
  String get projectionBlank;

  /// No description provided for @projectionUnblank.
  ///
  /// In de, this message translates to:
  /// **'Liedtext wieder zeigen'**
  String get projectionUnblank;

  /// Hint in live mode: the song has no {copyright} directive. The braces are quoted so they are shown literally.
  ///
  /// In de, this message translates to:
  /// **'Dieser Song hat kein Copyright und wird ohne projiziert.'**
  String get projectionNoCopyright;

  /// No description provided for @projectionStartFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Projektion konnte nicht gestartet werden.'**
  String get projectionStartFailed;

  /// No description provided for @settingsHeadingProjection.
  ///
  /// In de, this message translates to:
  /// **'Projektion'**
  String get settingsHeadingProjection;

  /// No description provided for @settingsProjectionEnabled.
  ///
  /// In de, this message translates to:
  /// **'Projektion des Liedtexts'**
  String get settingsProjectionEnabled;

  /// No description provided for @settingsProjectionEnabledHint.
  ///
  /// In de, this message translates to:
  /// **'Zeigt den Liedtext aus dem Live-Modus im Browser eines Beamers oder Fernsehers im selben Netzwerk. Gilt für dieses Gerät.'**
  String get settingsProjectionEnabledHint;

  /// No description provided for @settingsProjectionColours.
  ///
  /// In de, this message translates to:
  /// **'Farben'**
  String get settingsProjectionColours;

  /// No description provided for @projectionThemeDark.
  ///
  /// In de, this message translates to:
  /// **'Weiss auf Schwarz'**
  String get projectionThemeDark;

  /// No description provided for @projectionThemeLight.
  ///
  /// In de, this message translates to:
  /// **'Schwarz auf Weiss'**
  String get projectionThemeLight;

  /// No description provided for @settingsProjectionFont.
  ///
  /// In de, this message translates to:
  /// **'Schrift'**
  String get settingsProjectionFont;

  /// No description provided for @projectionFontSans.
  ///
  /// In de, this message translates to:
  /// **'Ohne Serifen'**
  String get projectionFontSans;

  /// No description provided for @projectionFontSerif.
  ///
  /// In de, this message translates to:
  /// **'Mit Serifen'**
  String get projectionFontSerif;

  /// No description provided for @settingsProjectionAlign.
  ///
  /// In de, this message translates to:
  /// **'Ausrichtung'**
  String get settingsProjectionAlign;

  /// No description provided for @projectionAlignCenter.
  ///
  /// In de, this message translates to:
  /// **'Zentriert'**
  String get projectionAlignCenter;

  /// No description provided for @projectionAlignLeft.
  ///
  /// In de, this message translates to:
  /// **'Links'**
  String get projectionAlignLeft;

  /// No description provided for @settingsProjectionLines.
  ///
  /// In de, this message translates to:
  /// **'Zeilen pro Folie'**
  String get settingsProjectionLines;

  /// No description provided for @settingsProjectionLinesHint.
  ///
  /// In de, this message translates to:
  /// **'Längere Abschnitte werden auf mehrere Folien verteilt. Für die Bauchbinde 2 bis 4.'**
  String get settingsProjectionLinesHint;

  /// No description provided for @settingsProjectionCopyright.
  ///
  /// In de, this message translates to:
  /// **'Copyright'**
  String get settingsProjectionCopyright;

  /// No description provided for @projectionCopyrightEvery.
  ///
  /// In de, this message translates to:
  /// **'Auf jeder Folie'**
  String get projectionCopyrightEvery;

  /// No description provided for @projectionCopyrightFirstAndLast.
  ///
  /// In de, this message translates to:
  /// **'Auf der ersten und letzten Folie'**
  String get projectionCopyrightFirstAndLast;

  /// No description provided for @settingsProjectionSecondLanguage.
  ///
  /// In de, this message translates to:
  /// **'Zweite Sprache'**
  String get settingsProjectionSecondLanguage;

  /// No description provided for @settingsProjectionSecondLanguageHint.
  ///
  /// In de, this message translates to:
  /// **'Hat ein Song eine Version in dieser Sprache, wird sie daneben projiziert.'**
  String get settingsProjectionSecondLanguageHint;

  /// No description provided for @projectionSecondLanguageOff.
  ///
  /// In de, this message translates to:
  /// **'Keine'**
  String get projectionSecondLanguageOff;

  /// No description provided for @settingsProjectionMarkers.
  ///
  /// In de, this message translates to:
  /// **'Marker als Text'**
  String get settingsProjectionMarkers;

  /// No description provided for @settingsProjectionMarkersHint.
  ///
  /// In de, this message translates to:
  /// **'Zeigt den Text eines Markers (z.B. Gebet) statt einer schwarzen Folie.'**
  String get settingsProjectionMarkersHint;

  /// No description provided for @settingsProjectionPreview.
  ///
  /// In de, this message translates to:
  /// **'Nächste Folie zeigen'**
  String get settingsProjectionPreview;

  /// No description provided for @settingsProjectionPreviewHint.
  ///
  /// In de, this message translates to:
  /// **'Klein unter dem Text, für einen Bühnenmonitor.'**
  String get settingsProjectionPreviewHint;

  /// No description provided for @settingsProjectionTurnsSlides.
  ///
  /// In de, this message translates to:
  /// **'Blättern schaltet die Folien'**
  String get settingsProjectionTurnsSlides;

  /// No description provided for @settingsProjectionTurnsSlidesHint.
  ///
  /// In de, this message translates to:
  /// **'Während projiziert wird, geht Vorwärts (Pageturner, Tastatur, Tippen) zuerst zur nächsten Folie des Songs und erst nach der letzten zum nächsten Song. Zurück ebenso.'**
  String get settingsProjectionTurnsSlidesHint;

  /// No description provided for @projectionRenew.
  ///
  /// In de, this message translates to:
  /// **'Neue Adresse'**
  String get projectionRenew;

  /// No description provided for @projectionRenewed.
  ///
  /// In de, this message translates to:
  /// **'Neue Adresse erstellt. Die alte funktioniert nicht mehr.'**
  String get projectionRenewed;

  /// No description provided for @settingsProjectionAddress.
  ///
  /// In de, this message translates to:
  /// **'Neue Projektionsadresse'**
  String get settingsProjectionAddress;

  /// No description provided for @settingsProjectionAddressHint.
  ///
  /// In de, this message translates to:
  /// **'Die Adresse bleibt auf diesem Gerät gleich, damit Beamer und OBS sie behalten. Eine neue Adresse sperrt alte Links.'**
  String get settingsProjectionAddressHint;

  /// No description provided for @settingsProjectionShowLabel.
  ///
  /// In de, this message translates to:
  /// **'Abschnitt anzeigen'**
  String get settingsProjectionShowLabel;

  /// No description provided for @settingsProjectionShowLabelHint.
  ///
  /// In de, this message translates to:
  /// **'Klein über dem Text, z.B. «Strophe 1» oder «Refrain».'**
  String get settingsProjectionShowLabelHint;

  /// Bottom bar of live mode: the next turn shows another page of the same song.
  ///
  /// In de, this message translates to:
  /// **'Weiter auf Seite {page}'**
  String liveContinues(int page);

  /// As liveContinues, with the song parts on that page as sequence codes, e.g. C2, Tag.
  ///
  /// In de, this message translates to:
  /// **'Weiter auf Seite {page}: {parts}'**
  String liveContinuesParts(int page, String parts);

  /// No description provided for @liveContinuesNext.
  ///
  /// In de, this message translates to:
  /// **'Weiter auf der nächsten Seite'**
  String get liveContinuesNext;

  /// No description provided for @liveSongPage.
  ///
  /// In de, this message translates to:
  /// **'Seite {page}/{count}'**
  String liveSongPage(int page, int count);

  /// No description provided for @livePosition.
  ///
  /// In de, this message translates to:
  /// **'{current} / {total}'**
  String livePosition(int current, int total);

  /// No description provided for @settingsSectionGeneral.
  ///
  /// In de, this message translates to:
  /// **'Allgemein'**
  String get settingsSectionGeneral;

  /// No description provided for @settingsSectionDisplay.
  ///
  /// In de, this message translates to:
  /// **'Darstellung'**
  String get settingsSectionDisplay;

  /// No description provided for @settingsSectionLive.
  ///
  /// In de, this message translates to:
  /// **'Bildschirm & Live-Modus'**
  String get settingsSectionLive;

  /// No description provided for @settingsSectionStorage.
  ///
  /// In de, this message translates to:
  /// **'Speicher & Info'**
  String get settingsSectionStorage;

  /// No description provided for @settingsSectionMusician.
  ///
  /// In de, this message translates to:
  /// **'Musiker'**
  String get settingsSectionMusician;

  /// No description provided for @settingsCategoryAccountHint.
  ///
  /// In de, this message translates to:
  /// **'Anmeldung, Server und Synchronisation'**
  String get settingsCategoryAccountHint;

  /// No description provided for @settingsCategoryGeneralHint.
  ///
  /// In de, this message translates to:
  /// **'Sprache und Design'**
  String get settingsCategoryGeneralHint;

  /// No description provided for @settingsCategoryMusicianHint.
  ///
  /// In de, this message translates to:
  /// **'Instrument, Stimme, Akkorddiagramme, Takt'**
  String get settingsCategoryMusicianHint;

  /// No description provided for @settingsCategoryDisplayHint.
  ///
  /// In de, this message translates to:
  /// **'Akkord-Notation, Nashville und Stufen, Inhalt, Chorus, Fortschritt'**
  String get settingsCategoryDisplayHint;

  /// No description provided for @settingsCategoryLiveHint.
  ///
  /// In de, this message translates to:
  /// **'Schriftgrösse, an Bildschirm anpassen, Spalten, Blättern'**
  String get settingsCategoryLiveHint;

  /// No description provided for @settingsCategoryAboutHint.
  ///
  /// In de, this message translates to:
  /// **'Speicher, Diagnoseprotokoll und Version'**
  String get settingsCategoryAboutHint;

  /// No description provided for @settingsInstrument.
  ///
  /// In de, this message translates to:
  /// **'Mein Instrument'**
  String get settingsInstrument;

  /// No description provided for @settingsInstrumentHint.
  ///
  /// In de, this message translates to:
  /// **'Wird für bedingte Abschnitte (z. B. nur für Gitarre) und für Griffdiagramme verwendet.'**
  String get settingsInstrumentHint;

  /// No description provided for @instrumentGuitar.
  ///
  /// In de, this message translates to:
  /// **'Gitarre'**
  String get instrumentGuitar;

  /// No description provided for @instrumentUkulele.
  ///
  /// In de, this message translates to:
  /// **'Ukulele'**
  String get instrumentUkulele;

  /// No description provided for @instrumentViolin.
  ///
  /// In de, this message translates to:
  /// **'Violine'**
  String get instrumentViolin;

  /// No description provided for @instrumentBass.
  ///
  /// In de, this message translates to:
  /// **'Bass'**
  String get instrumentBass;

  /// No description provided for @instrumentKeyboard.
  ///
  /// In de, this message translates to:
  /// **'Keyboard'**
  String get instrumentKeyboard;

  /// No description provided for @instrumentVocals.
  ///
  /// In de, this message translates to:
  /// **'Gesang'**
  String get instrumentVocals;

  /// No description provided for @instrumentDrums.
  ///
  /// In de, this message translates to:
  /// **'Schlagzeug'**
  String get instrumentDrums;

  /// No description provided for @instrumentOther.
  ///
  /// In de, this message translates to:
  /// **'Anderes …'**
  String get instrumentOther;

  /// No description provided for @settingsUserName.
  ///
  /// In de, this message translates to:
  /// **'Stimme oder Rolle (optional)'**
  String get settingsUserName;

  /// No description provided for @settingsUserNameHint.
  ///
  /// In de, this message translates to:
  /// **'Dein Instrument zählt schon. Nur nötig, wenn ein Song Teile für einzelne Stimmen oder Personen hat, z. B. «alto» oder «tenor».'**
  String get settingsUserNameHint;

  /// No description provided for @settingsUserNameIsInstrument.
  ///
  /// In de, this message translates to:
  /// **'«{name}» ist ein Instrument. Dafür reicht die Einstellung Instrument, dieses Feld kannst du leer lassen.'**
  String settingsUserNameIsInstrument(String name);

  /// No description provided for @settingsDiagrams.
  ///
  /// In de, this message translates to:
  /// **'Griffdiagramme'**
  String get settingsDiagrams;

  /// No description provided for @settingsDiagramsHint.
  ///
  /// In de, this message translates to:
  /// **'Zeigt die Griffe aller Akkorde des Songs für dein Instrument. Ein Song kann das mit der Direktive diagrams selbst festlegen.'**
  String get settingsDiagramsHint;

  /// No description provided for @settingsChordTones.
  ///
  /// In de, this message translates to:
  /// **'Akkordtöne'**
  String get settingsChordTones;

  /// No description provided for @settingsChordTonesHint.
  ///
  /// In de, this message translates to:
  /// **'Zeigt bei den Griffdiagrammen die Töne jedes Akkords, z. B. D F# A. Instrumente ohne Griffdiagramm sehen den Akkord mit seinen Tönen.'**
  String get settingsChordTonesHint;

  /// No description provided for @settingsBassStrings.
  ///
  /// In de, this message translates to:
  /// **'Saiten des Basses'**
  String get settingsBassStrings;

  /// No description provided for @settingsBassStringsHint.
  ///
  /// In de, this message translates to:
  /// **'Die Griffdiagramme zeigen einen 4-Saiter (E-A-D-G) oder einen 5-Saiter mit tiefer H-Saite.'**
  String get settingsBassStringsHint;

  /// No description provided for @settingsViolinChords.
  ///
  /// In de, this message translates to:
  /// **'Akkorde der Violine'**
  String get settingsViolinChords;

  /// No description provided for @settingsViolinChordsHint.
  ///
  /// In de, this message translates to:
  /// **'Die Griffdiagramme zeigen einen Doppelgriff auf zwei Saiten, wie ihn der Bogen halten kann, oder den vollen Akkord über alle vier Saiten.'**
  String get settingsViolinChordsHint;

  /// No description provided for @violinChordsDoubleStop.
  ///
  /// In de, this message translates to:
  /// **'Doppelgriff'**
  String get violinChordsDoubleStop;

  /// No description provided for @violinChordsFullChord.
  ///
  /// In de, this message translates to:
  /// **'Voller Akkord'**
  String get violinChordsFullChord;

  /// No description provided for @bassStringCount.
  ///
  /// In de, this message translates to:
  /// **'{count} Saiten'**
  String bassStringCount(int count);

  /// No description provided for @diagramsOff.
  ///
  /// In de, this message translates to:
  /// **'Aus'**
  String get diagramsOff;

  /// No description provided for @diagramsTop.
  ///
  /// In de, this message translates to:
  /// **'Oben'**
  String get diagramsTop;

  /// No description provided for @diagramsBottom.
  ///
  /// In de, this message translates to:
  /// **'Unten'**
  String get diagramsBottom;

  /// No description provided for @diagramsShow.
  ///
  /// In de, this message translates to:
  /// **'Griffdiagramme anzeigen'**
  String get diagramsShow;

  /// No description provided for @diagramsHide.
  ///
  /// In de, this message translates to:
  /// **'Griffdiagramme ausblenden'**
  String get diagramsHide;

  /// No description provided for @notSet.
  ///
  /// In de, this message translates to:
  /// **'Nicht festgelegt'**
  String get notSet;

  /// No description provided for @settingsLanguage.
  ///
  /// In de, this message translates to:
  /// **'Sprache'**
  String get settingsLanguage;

  /// No description provided for @languageSystem.
  ///
  /// In de, this message translates to:
  /// **'Systemsprache'**
  String get languageSystem;

  /// No description provided for @languageDe.
  ///
  /// In de, this message translates to:
  /// **'Deutsch'**
  String get languageDe;

  /// No description provided for @languageEn.
  ///
  /// In de, this message translates to:
  /// **'English'**
  String get languageEn;

  /// No description provided for @languageIt.
  ///
  /// In de, this message translates to:
  /// **'Italiano'**
  String get languageIt;

  /// No description provided for @languageFr.
  ///
  /// In de, this message translates to:
  /// **'Français'**
  String get languageFr;

  /// No description provided for @languageEs.
  ///
  /// In de, this message translates to:
  /// **'Español'**
  String get languageEs;

  /// No description provided for @languagePt.
  ///
  /// In de, this message translates to:
  /// **'Português'**
  String get languagePt;

  /// No description provided for @settingsTheme.
  ///
  /// In de, this message translates to:
  /// **'Design'**
  String get settingsTheme;

  /// No description provided for @themeSystem.
  ///
  /// In de, this message translates to:
  /// **'Wie System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In de, this message translates to:
  /// **'Hell'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In de, this message translates to:
  /// **'Dunkel'**
  String get themeDark;

  /// No description provided for @settingsFirstDayOfWeek.
  ///
  /// In de, this message translates to:
  /// **'Erster Wochentag'**
  String get settingsFirstDayOfWeek;

  /// No description provided for @firstDayOfWeekAuto.
  ///
  /// In de, this message translates to:
  /// **'Wie Sprache'**
  String get firstDayOfWeekAuto;

  /// No description provided for @firstDayOfWeekMonday.
  ///
  /// In de, this message translates to:
  /// **'Montag'**
  String get firstDayOfWeekMonday;

  /// No description provided for @firstDayOfWeekSunday.
  ///
  /// In de, this message translates to:
  /// **'Sonntag'**
  String get firstDayOfWeekSunday;

  /// No description provided for @settingsAccent.
  ///
  /// In de, this message translates to:
  /// **'Akzentfarbe'**
  String get settingsAccent;

  /// No description provided for @accentBrand.
  ///
  /// In de, this message translates to:
  /// **'setDING-Blau'**
  String get accentBrand;

  /// No description provided for @accentRed.
  ///
  /// In de, this message translates to:
  /// **'Rot'**
  String get accentRed;

  /// No description provided for @accentAmber.
  ///
  /// In de, this message translates to:
  /// **'Bernstein'**
  String get accentAmber;

  /// No description provided for @accentGreen.
  ///
  /// In de, this message translates to:
  /// **'Grün'**
  String get accentGreen;

  /// No description provided for @accentTeal.
  ///
  /// In de, this message translates to:
  /// **'Petrol'**
  String get accentTeal;

  /// No description provided for @accentPurple.
  ///
  /// In de, this message translates to:
  /// **'Violett'**
  String get accentPurple;

  /// No description provided for @accentPink.
  ///
  /// In de, this message translates to:
  /// **'Rosa'**
  String get accentPink;

  /// No description provided for @settingsNotation.
  ///
  /// In de, this message translates to:
  /// **'Akkord-Notation'**
  String get settingsNotation;

  /// No description provided for @notationInternational.
  ///
  /// In de, this message translates to:
  /// **'International (B, Bb)'**
  String get notationInternational;

  /// No description provided for @notationGerman.
  ///
  /// In de, this message translates to:
  /// **'Deutsch (H, B)'**
  String get notationGerman;

  /// No description provided for @settingsChordView.
  ///
  /// In de, this message translates to:
  /// **'Akkorde anzeigen als'**
  String get settingsChordView;

  /// No description provided for @settingsChordViewHint.
  ///
  /// In de, this message translates to:
  /// **'Akkorde (Am7), Nashville-Zahlen (6m7) oder Stufen in römischen Zahlen (vi7). Zahlen und Stufen brauchen eine Tonart im Song.'**
  String get settingsChordViewHint;

  /// No description provided for @settingsNumeralSpelling.
  ///
  /// In de, this message translates to:
  /// **'Schreibweise der Stufen'**
  String get settingsNumeralSpelling;

  /// No description provided for @settingsNumeralSpellingHint.
  ///
  /// In de, this message translates to:
  /// **'Wie Stufen den Akkord zeigen: mit Gross- und Kleinschreibung, ii7 – V7 – IΔ7, oder immer gross mit dem Akkordsymbol, IIm7 – V7 – Imaj7. Das Akkordsymbol folgt der Akkordschreibweise.'**
  String get settingsNumeralSpellingHint;

  /// No description provided for @numeralSpellingCasing.
  ///
  /// In de, this message translates to:
  /// **'Gross-/Kleinschreibung'**
  String get numeralSpellingCasing;

  /// No description provided for @numeralSpellingChordSymbol.
  ///
  /// In de, this message translates to:
  /// **'Akkordsymbol'**
  String get numeralSpellingChordSymbol;

  /// No description provided for @settingsChordStyle.
  ///
  /// In de, this message translates to:
  /// **'Akkordschreibweise'**
  String get settingsChordStyle;

  /// No description provided for @settingsChordStyleHint.
  ///
  /// In de, this message translates to:
  /// **'Wie Akkorde geschrieben werden, z. B. Am7, Cmaj7, Em7b5 (Standard) oder A−7, CΔ7, Eø7 (Jazz). Der Song selbst bleibt unverändert.'**
  String get settingsChordStyleHint;

  /// No description provided for @chordStyleAsWritten.
  ///
  /// In de, this message translates to:
  /// **'Wie geschrieben'**
  String get chordStyleAsWritten;

  /// No description provided for @chordStyleStandard.
  ///
  /// In de, this message translates to:
  /// **'Standard'**
  String get chordStyleStandard;

  /// No description provided for @chordStyleJazz.
  ///
  /// In de, this message translates to:
  /// **'Jazz'**
  String get chordStyleJazz;

  /// No description provided for @settingsChordSuperscript.
  ///
  /// In de, this message translates to:
  /// **'Erweiterungen hochstellen'**
  String get settingsChordSuperscript;

  /// No description provided for @settingsChordSuperscriptHint.
  ///
  /// In de, this message translates to:
  /// **'Erweiterungen und Alterationen klein und hochgestellt anzeigen, z. B. C⁷. Braucht die Schreibweise Standard oder Jazz.'**
  String get settingsChordSuperscriptHint;

  /// No description provided for @settingsDisplayMode.
  ///
  /// In de, this message translates to:
  /// **'Inhalt'**
  String get settingsDisplayMode;

  /// No description provided for @displayLyricsAndChords.
  ///
  /// In de, this message translates to:
  /// **'Text und Akkorde'**
  String get displayLyricsAndChords;

  /// No description provided for @displayLyricsOnly.
  ///
  /// In de, this message translates to:
  /// **'Nur Text'**
  String get displayLyricsOnly;

  /// No description provided for @settingsFontSize.
  ///
  /// In de, this message translates to:
  /// **'Schriftgrösse'**
  String get settingsFontSize;

  /// No description provided for @settingsColumns.
  ///
  /// In de, this message translates to:
  /// **'Spalten'**
  String get settingsColumns;

  /// No description provided for @columnsAuto.
  ///
  /// In de, this message translates to:
  /// **'Automatisch'**
  String get columnsAuto;

  /// No description provided for @columnsOne.
  ///
  /// In de, this message translates to:
  /// **'Eine'**
  String get columnsOne;

  /// No description provided for @columnsTwo.
  ///
  /// In de, this message translates to:
  /// **'Zwei'**
  String get columnsTwo;

  /// No description provided for @settingsPageTurn.
  ///
  /// In de, this message translates to:
  /// **'Blättern'**
  String get settingsPageTurn;

  /// No description provided for @pageTurnFull.
  ///
  /// In de, this message translates to:
  /// **'Ganze Seite'**
  String get pageTurnFull;

  /// No description provided for @pageTurnHalf.
  ///
  /// In de, this message translates to:
  /// **'Halbe Seite'**
  String get pageTurnHalf;

  /// No description provided for @settingsAutoFit.
  ///
  /// In de, this message translates to:
  /// **'Song an den Bildschirm anpassen'**
  String get settingsAutoFit;

  /// No description provided for @settingsAutoFitHint.
  ///
  /// In de, this message translates to:
  /// **'Der ganze Song passt ohne Scrollen auf den Bildschirm. Die Abschnitte werden automatisch in Spalten angeordnet und die Schrift so gross wie möglich gewählt.'**
  String get settingsAutoFitHint;

  /// No description provided for @settingsColumnsHint.
  ///
  /// In de, this message translates to:
  /// **'Beim Anpassen an den Bildschirm die höchste erlaubte Anzahl Spalten.'**
  String get settingsColumnsHint;

  /// No description provided for @columnsThree.
  ///
  /// In de, this message translates to:
  /// **'Drei'**
  String get columnsThree;

  /// No description provided for @settingsChorusRepeat.
  ///
  /// In de, this message translates to:
  /// **'Wiederholter Chorus'**
  String get settingsChorusRepeat;

  /// No description provided for @settingsChorusRepeatHint.
  ///
  /// In de, this message translates to:
  /// **'Automatisch: Ein wiederholter Chorus wird nur dann als kurzer Hinweis angezeigt, wenn der Song sonst nicht gut auf den Bildschirm passt.'**
  String get settingsChorusRepeatHint;

  /// No description provided for @chorusRepeatAuto.
  ///
  /// In de, this message translates to:
  /// **'Automatisch'**
  String get chorusRepeatAuto;

  /// No description provided for @chorusRepeatFull.
  ///
  /// In de, this message translates to:
  /// **'Ganz anzeigen'**
  String get chorusRepeatFull;

  /// No description provided for @chorusRepeatLabel.
  ///
  /// In de, this message translates to:
  /// **'Nur Hinweis'**
  String get chorusRepeatLabel;

  /// No description provided for @settingsPageTurnHint.
  ///
  /// In de, this message translates to:
  /// **'Tippe links oder rechts auf den Bildschirm, um zurück oder weiter zu blättern. Seitenwender (Fusspedal) und Tastatur: Pfeil rechts, Pfeil ab, Bild ab und Leertaste blättern weiter, Pfeil links, Pfeil auf und Bild auf zurück. Mit Takt (Tempo und Taktanzeige oder Klick eingeschaltet) startet und stoppt ihn langes Drücken von Vorwärts oder Enter.'**
  String get settingsPageTurnHint;

  /// No description provided for @settingsSetProgress.
  ///
  /// In de, this message translates to:
  /// **'Fortschrittsbalken des Sets'**
  String get settingsSetProgress;

  /// No description provided for @settingsSetProgressHint.
  ///
  /// In de, this message translates to:
  /// **'Ein schmaler Balken über der Fusszeile zeigt die Songs des Sets und die Seiten des aktuellen Songs: die aktuelle Seite in der Akzentfarbe, noch folgende Seiten heller. Hinweise wie Pausen sind gestrichelt.'**
  String get settingsSetProgressHint;

  /// No description provided for @settingsBeatSection.
  ///
  /// In de, this message translates to:
  /// **'Takt und Klick'**
  String get settingsBeatSection;

  /// No description provided for @settingsBeatSectionHint.
  ///
  /// In de, this message translates to:
  /// **'Tempo und Taktart des Songs oder das Tempo des Band-Arrangements. Standardmässig eingeschaltet, wenn dein Instrument Schlagzeug ist.'**
  String get settingsBeatSectionHint;

  /// No description provided for @settingsBeatDisplay.
  ///
  /// In de, this message translates to:
  /// **'Taktanzeige'**
  String get settingsBeatDisplay;

  /// No description provided for @settingsBeatDisplayHint.
  ///
  /// In de, this message translates to:
  /// **'Punkte neben Tempo und Taktart leuchten auf jedem Schlag; beim Einzählen erscheinen grosse Zahlen.'**
  String get settingsBeatDisplayHint;

  /// No description provided for @settingsEdgeFlash.
  ///
  /// In de, this message translates to:
  /// **'Bildschirmrand blinken lassen'**
  String get settingsEdgeFlash;

  /// No description provided for @settingsEdgeFlashHint.
  ///
  /// In de, this message translates to:
  /// **'Der Rand blinkt auf jedem Schlag, die 1 in einer anderen Farbe – sichtbar aus dem Augenwinkel.'**
  String get settingsEdgeFlashHint;

  /// No description provided for @settingsClick.
  ///
  /// In de, this message translates to:
  /// **'Klick'**
  String get settingsClick;

  /// No description provided for @settingsClickHint.
  ///
  /// In de, this message translates to:
  /// **'Spielt einen Klick über den Audio-Ausgang des Geräts, z. B. in den In-Ear-Mix.'**
  String get settingsClickHint;

  /// No description provided for @settingsClickStart.
  ///
  /// In de, this message translates to:
  /// **'Start'**
  String get settingsClickStart;

  /// No description provided for @settingsClickStartHint.
  ///
  /// In de, this message translates to:
  /// **'Manuell: aufs Tempo tippen, das Vorwärts-Pedal halten oder Enter drücken. Der Wechsel zu einem anderen Song des Sets stoppt den Takt.'**
  String get settingsClickStartHint;

  /// No description provided for @clickStartAutomatic.
  ///
  /// In de, this message translates to:
  /// **'Bei jedem Song'**
  String get clickStartAutomatic;

  /// No description provided for @clickStartManual.
  ///
  /// In de, this message translates to:
  /// **'Manuell'**
  String get clickStartManual;

  /// No description provided for @settingsClickDuration.
  ///
  /// In de, this message translates to:
  /// **'Dauer'**
  String get settingsClickDuration;

  /// No description provided for @clickDurationSong.
  ///
  /// In de, this message translates to:
  /// **'Ganzer Song'**
  String get clickDurationSong;

  /// No description provided for @clickDurationCountIn.
  ///
  /// In de, this message translates to:
  /// **'Nur Einzählen'**
  String get clickDurationCountIn;

  /// No description provided for @settingsClickInBackground.
  ///
  /// In de, this message translates to:
  /// **'Im Hintergrund'**
  String get settingsClickInBackground;

  /// No description provided for @settingsClickInBackgroundHint.
  ///
  /// In de, this message translates to:
  /// **'Wenn die App verkleinert, eine andere App geöffnet oder der Bildschirm gesperrt wird.'**
  String get settingsClickInBackgroundHint;

  /// No description provided for @clickInBackgroundStop.
  ///
  /// In de, this message translates to:
  /// **'Stoppen'**
  String get clickInBackgroundStop;

  /// No description provided for @clickInBackgroundKeepPlaying.
  ///
  /// In de, this message translates to:
  /// **'Weiterspielen'**
  String get clickInBackgroundKeepPlaying;

  /// No description provided for @settingsCountIn.
  ///
  /// In de, this message translates to:
  /// **'Einzählen'**
  String get settingsCountIn;

  /// No description provided for @countInOff.
  ///
  /// In de, this message translates to:
  /// **'Aus'**
  String get countInOff;

  /// No description provided for @countInOneBar.
  ///
  /// In de, this message translates to:
  /// **'1 Takt'**
  String get countInOneBar;

  /// No description provided for @countInTwoBars.
  ///
  /// In de, this message translates to:
  /// **'2 Takte'**
  String get countInTwoBars;

  /// No description provided for @settingsClickVolume.
  ///
  /// In de, this message translates to:
  /// **'Lautstärke'**
  String get settingsClickVolume;

  /// No description provided for @settingsClickAccent.
  ///
  /// In de, this message translates to:
  /// **'Betonung auf der 1'**
  String get settingsClickAccent;

  /// No description provided for @settingsClickAccentHint.
  ///
  /// In de, this message translates to:
  /// **'Betont den ersten Schlag jedes Takts. Jeder Song kann in den persönlichen Anpassungen eine eigene Betonung haben.'**
  String get settingsClickAccentHint;

  /// No description provided for @clickAccentOn.
  ///
  /// In de, this message translates to:
  /// **'Ein'**
  String get clickAccentOn;

  /// No description provided for @clickAccentOff.
  ///
  /// In de, this message translates to:
  /// **'Aus'**
  String get clickAccentOff;

  /// No description provided for @clickAccentAsInSettings.
  ///
  /// In de, this message translates to:
  /// **'Wie in den Einstellungen ({value})'**
  String clickAccentAsInSettings(String value);

  /// No description provided for @settingsClickSound.
  ///
  /// In de, this message translates to:
  /// **'Klang'**
  String get settingsClickSound;

  /// No description provided for @clickSoundClick.
  ///
  /// In de, this message translates to:
  /// **'Klick'**
  String get clickSoundClick;

  /// No description provided for @clickSoundWoodblock.
  ///
  /// In de, this message translates to:
  /// **'Woodblock'**
  String get clickSoundWoodblock;

  /// No description provided for @clickSoundBeep.
  ///
  /// In de, this message translates to:
  /// **'Piep'**
  String get clickSoundBeep;

  /// No description provided for @clickSoundListen.
  ///
  /// In de, this message translates to:
  /// **'Anhören'**
  String get clickSoundListen;

  /// No description provided for @settingsClickPitch.
  ///
  /// In de, this message translates to:
  /// **'Tonhöhe'**
  String get settingsClickPitch;

  /// No description provided for @clickPitchReset.
  ///
  /// In de, this message translates to:
  /// **'Tonhöhe zurücksetzen'**
  String get clickPitchReset;

  /// No description provided for @settingsClickSubdivision.
  ///
  /// In de, this message translates to:
  /// **'Unterteilung'**
  String get settingsClickSubdivision;

  /// No description provided for @settingsClickSubdivisionHint.
  ///
  /// In de, this message translates to:
  /// **'Leisere Klicks zwischen den Schlägen. «Standard» spielt in 6/8, 9/8 und 12/8 alle Achtel, sonst nur die Schläge. Jeder Song kann in den persönlichen Anpassungen eine eigene Unterteilung haben.'**
  String get settingsClickSubdivisionHint;

  /// No description provided for @settingsBeatSubdivision.
  ///
  /// In de, this message translates to:
  /// **'Unterteilung anzeigen'**
  String get settingsBeatSubdivision;

  /// No description provided for @settingsBeatSubdivisionHint.
  ///
  /// In de, this message translates to:
  /// **'Kleine Punkte zwischen den Schlägen der grossen Taktanzeige, auch ohne Klick. «Standard» zeigt nur die Schläge, in 6/8, 9/8 und 12/8 alle Achtel. «Wie der Klick» zeigt die Unterteilung des Klicks, auch die eigene eines Songs.'**
  String get settingsBeatSubdivisionHint;

  /// No description provided for @beatSubdivisionStandard.
  ///
  /// In de, this message translates to:
  /// **'Standard'**
  String get beatSubdivisionStandard;

  /// No description provided for @beatSubdivisionAsClick.
  ///
  /// In de, this message translates to:
  /// **'Wie der Klick'**
  String get beatSubdivisionAsClick;

  /// No description provided for @settingsBeatSubdivisionStyle.
  ///
  /// In de, this message translates to:
  /// **'Darstellung der Unterteilung'**
  String get settingsBeatSubdivisionStyle;

  /// No description provided for @settingsBeatSubdivisionStyleHint.
  ///
  /// In de, this message translates to:
  /// **'Punkte: kleine Punkte zwischen den Schlägen. Ringe: Ringe um die Punkte der Schläge, bei Sechzehnteln zwei (innen die Achtel, aussen die Sechzehntel). Torte: jeder Punkt in Stücke geteilt, die sich im Uhrzeigersinn füllen. Ball: ein Ball hüpft von Schlag zu Schlag und landet genau auf dem Schlag; wo die Höhe fehlt, Punkte.'**
  String get settingsBeatSubdivisionStyleHint;

  /// No description provided for @beatSubdivisionStyleDots.
  ///
  /// In de, this message translates to:
  /// **'Punkte'**
  String get beatSubdivisionStyleDots;

  /// No description provided for @beatSubdivisionStyleRings.
  ///
  /// In de, this message translates to:
  /// **'Ringe'**
  String get beatSubdivisionStyleRings;

  /// No description provided for @beatSubdivisionStylePie.
  ///
  /// In de, this message translates to:
  /// **'Torte'**
  String get beatSubdivisionStylePie;

  /// No description provided for @beatSubdivisionStyleBall.
  ///
  /// In de, this message translates to:
  /// **'Ball'**
  String get beatSubdivisionStyleBall;

  /// No description provided for @settingsBeatPieFlowing.
  ///
  /// In de, this message translates to:
  /// **'Torte fliessend füllen'**
  String get settingsBeatPieFlowing;

  /// No description provided for @settingsBeatPieFlowingHint.
  ///
  /// In de, this message translates to:
  /// **'Die Torte füllt sich stetig wie ein Uhrzeiger statt Stück für Stück; so sieht man den nächsten Schlag kommen.'**
  String get settingsBeatPieFlowingHint;

  /// No description provided for @subdivisionOff.
  ///
  /// In de, this message translates to:
  /// **'Nur Hauptschläge'**
  String get subdivisionOff;

  /// No description provided for @subdivisionEighths.
  ///
  /// In de, this message translates to:
  /// **'Achtel'**
  String get subdivisionEighths;

  /// No description provided for @subdivisionSixteenths.
  ///
  /// In de, this message translates to:
  /// **'Sechzehntel'**
  String get subdivisionSixteenths;

  /// No description provided for @subdivisionTriplets.
  ///
  /// In de, this message translates to:
  /// **'Triolen'**
  String get subdivisionTriplets;

  /// No description provided for @clickSubdivisionAsInSettings.
  ///
  /// In de, this message translates to:
  /// **'Wie in den Einstellungen ({value})'**
  String clickSubdivisionAsInSettings(String value);

  /// No description provided for @clickGrouping.
  ///
  /// In de, this message translates to:
  /// **'Gruppierung'**
  String get clickGrouping;

  /// No description provided for @clickGroupingNone.
  ///
  /// In de, this message translates to:
  /// **'Ohne Gruppen'**
  String get clickGroupingNone;

  /// No description provided for @clickGroupingAsInSong.
  ///
  /// In de, this message translates to:
  /// **'Wie im Song ({grouping})'**
  String clickGroupingAsInSong(String grouping);

  /// No description provided for @clickGroupingHint.
  ///
  /// In de, this message translates to:
  /// **'Betonte Schläge im ungeraden Takt, nur für dich.'**
  String get clickGroupingHint;

  /// No description provided for @settingsAudioLatency.
  ///
  /// In de, this message translates to:
  /// **'Audio-Verzögerung'**
  String get settingsAudioLatency;

  /// No description provided for @settingsAudioLatencyHint.
  ///
  /// In de, this message translates to:
  /// **'Verschiebt die Anzeige, damit sie zum Gehörten passt. Kabel-Kopfhörer brauchen wenig, Bluetooth-Kopfhörer 100–300 ms.'**
  String get settingsAudioLatencyHint;

  /// No description provided for @audioLatencyValue.
  ///
  /// In de, this message translates to:
  /// **'{ms} ms'**
  String audioLatencyValue(int ms);

  /// No description provided for @audioLatencyCalibrate.
  ///
  /// In de, this message translates to:
  /// **'Audio-Verzögerung messen'**
  String get audioLatencyCalibrate;

  /// No description provided for @audioLatencyCalibrateTitle.
  ///
  /// In de, this message translates to:
  /// **'Audio-Verzögerung messen'**
  String get audioLatencyCalibrateTitle;

  /// No description provided for @audioLatencyCalibrateHint.
  ///
  /// In de, this message translates to:
  /// **'Setze die Kopfhörer auf, die du auf der Bühne trägst, und tippe auf jeden Schlag des Klicks mit.'**
  String get audioLatencyCalibrateHint;

  /// No description provided for @audioLatencyTap.
  ///
  /// In de, this message translates to:
  /// **'Tippen'**
  String get audioLatencyTap;

  /// No description provided for @audioLatencyTaps.
  ///
  /// In de, this message translates to:
  /// **'{count}-mal getippt'**
  String audioLatencyTaps(int count);

  /// No description provided for @audioLatencyResult.
  ///
  /// In de, this message translates to:
  /// **'Gemessen: {ms} ms'**
  String audioLatencyResult(int ms);

  /// No description provided for @audioLatencyApply.
  ///
  /// In de, this message translates to:
  /// **'Übernehmen'**
  String get audioLatencyApply;

  /// No description provided for @clickNoAudio.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Gerät gibt es keinen Audio-Ausgang für den Klick.'**
  String get clickNoAudio;

  /// No description provided for @beatStart.
  ///
  /// In de, this message translates to:
  /// **'Takt starten'**
  String get beatStart;

  /// No description provided for @beatStop.
  ///
  /// In de, this message translates to:
  /// **'Takt stoppen'**
  String get beatStop;

  /// No description provided for @beatDisplayLabel.
  ///
  /// In de, this message translates to:
  /// **'Takt'**
  String get beatDisplayLabel;

  /// No description provided for @countInBar.
  ///
  /// In de, this message translates to:
  /// **'Takt {bar} von {count}'**
  String countInBar(int bar, int count);

  /// No description provided for @tempoSlower.
  ///
  /// In de, this message translates to:
  /// **'Langsamer'**
  String get tempoSlower;

  /// No description provided for @tempoFaster.
  ///
  /// In de, this message translates to:
  /// **'Schneller'**
  String get tempoFaster;

  /// No description provided for @tapTempo.
  ///
  /// In de, this message translates to:
  /// **'Tempo tippen'**
  String get tapTempo;

  /// No description provided for @tempoReset.
  ///
  /// In de, this message translates to:
  /// **'Zurück zum Tempo des Songs'**
  String get tempoReset;

  /// No description provided for @clickNoAudioLive.
  ///
  /// In de, this message translates to:
  /// **'Kein Audio für den Klick'**
  String get clickNoAudioLive;

  /// No description provided for @settingsSongMap.
  ///
  /// In de, this message translates to:
  /// **'Song-Landkarte statt Akkorde'**
  String get settingsSongMap;

  /// No description provided for @settingsSongMapHint.
  ///
  /// In de, this message translates to:
  /// **'Der Live-Modus zeigt die Teile des Songs mit einem Stichwort aus dem Text und den Schlagzeug-Notizen.'**
  String get settingsSongMapHint;

  /// No description provided for @songMapEmpty.
  ///
  /// In de, this message translates to:
  /// **'Dieser Song hat keine Teile (Verse, Chorus, …) für eine Song-Landkarte.'**
  String get songMapEmpty;

  /// No description provided for @songMapNoTempo.
  ///
  /// In de, this message translates to:
  /// **'Kein Tempo für diesen Song'**
  String get songMapNoTempo;

  /// No description provided for @drumPanelSet.
  ///
  /// In de, this message translates to:
  /// **'Set'**
  String get drumPanelSet;

  /// No description provided for @drumPanelSongMap.
  ///
  /// In de, this message translates to:
  /// **'Song-Landkarte'**
  String get drumPanelSongMap;

  /// No description provided for @settingsLiveAppearance.
  ///
  /// In de, this message translates to:
  /// **'Aussehen auf der Bühne'**
  String get settingsLiveAppearance;

  /// No description provided for @settingsLiveAppearanceHint.
  ///
  /// In de, this message translates to:
  /// **'Live-Modus unabhängig vom App-Design. Schwarz spart Strom auf OLED-Bildschirmen.'**
  String get settingsLiveAppearanceHint;

  /// No description provided for @liveAppearanceApp.
  ///
  /// In de, this message translates to:
  /// **'Wie App'**
  String get liveAppearanceApp;

  /// No description provided for @liveAppearanceDark.
  ///
  /// In de, this message translates to:
  /// **'Dunkel'**
  String get liveAppearanceDark;

  /// No description provided for @liveAppearanceBlack.
  ///
  /// In de, this message translates to:
  /// **'Schwarz'**
  String get liveAppearanceBlack;

  /// No description provided for @settingsLiveClock.
  ///
  /// In de, this message translates to:
  /// **'Uhrzeit anzeigen'**
  String get settingsLiveClock;

  /// No description provided for @settingsLiveClockHint.
  ///
  /// In de, this message translates to:
  /// **'Im Live-Modus steht die Uhrzeit in der Zeile unter dem Song'**
  String get settingsLiveClockHint;

  /// No description provided for @settingsLiveClockFormat.
  ///
  /// In de, this message translates to:
  /// **'Format der Uhrzeit'**
  String get settingsLiveClockFormat;

  /// No description provided for @clockFormatSystem.
  ///
  /// In de, this message translates to:
  /// **'Wie System'**
  String get clockFormatSystem;

  /// No description provided for @clockFormat24.
  ///
  /// In de, this message translates to:
  /// **'24 Stunden'**
  String get clockFormat24;

  /// No description provided for @clockFormat12.
  ///
  /// In de, this message translates to:
  /// **'12 Stunden'**
  String get clockFormat12;

  /// No description provided for @settingsLiveElapsed.
  ///
  /// In de, this message translates to:
  /// **'Spielzeit anzeigen'**
  String get settingsLiveElapsed;

  /// No description provided for @settingsLiveElapsedHint.
  ///
  /// In de, this message translates to:
  /// **'Im Live-Modus stehen die Minuten seit dem Start in der Zeile unter dem Song. Antippen beginnt wieder bei null.'**
  String get settingsLiveElapsedHint;

  /// No description provided for @liveElapsedMinutes.
  ///
  /// In de, this message translates to:
  /// **'{minutes} min'**
  String liveElapsedMinutes(int minutes);

  /// No description provided for @liveElapsedTooltip.
  ///
  /// In de, this message translates to:
  /// **'Spielzeit – antippen, um neu zu beginnen'**
  String get liveElapsedTooltip;

  /// No description provided for @liveElapsedRestarted.
  ///
  /// In de, this message translates to:
  /// **'Spielzeit beginnt wieder bei null'**
  String get liveElapsedRestarted;

  /// No description provided for @settingsLiveBattery.
  ///
  /// In de, this message translates to:
  /// **'Akkustand anzeigen'**
  String get settingsLiveBattery;

  /// No description provided for @settingsLiveBatteryHint.
  ///
  /// In de, this message translates to:
  /// **'Im Live-Modus steht der Akkustand in der Zeile unter dem Song, bei tiefem Stand ohne Ladegerät in Rot. Auf Geräten ohne Akku erscheint nichts.'**
  String get settingsLiveBatteryHint;

  /// No description provided for @liveBatteryLevel.
  ///
  /// In de, this message translates to:
  /// **'{percent} %'**
  String liveBatteryLevel(int percent);

  /// No description provided for @liveBattery.
  ///
  /// In de, this message translates to:
  /// **'Akkustand'**
  String get liveBattery;

  /// No description provided for @liveBatteryOnCharger.
  ///
  /// In de, this message translates to:
  /// **'Akku am Ladegerät'**
  String get liveBatteryOnCharger;

  /// No description provided for @liveBatteryLow.
  ///
  /// In de, this message translates to:
  /// **'Akku fast leer – Ladegerät anschliessen'**
  String get liveBatteryLow;

  /// No description provided for @settingsStorageUsed.
  ///
  /// In de, this message translates to:
  /// **'PDF-Anhänge belegen {size}'**
  String settingsStorageUsed(String size);

  /// Settings (Linux AppImage only): adds setDING with its icon to the desktop's application menu (#1006).
  ///
  /// In de, this message translates to:
  /// **'Zum Anwendungsmenü hinzufügen'**
  String get appMenuEntryAdd;

  /// No description provided for @appMenuEntryAddHint.
  ///
  /// In de, this message translates to:
  /// **'setDING mit seinem Icon im Startmenü deines Desktops'**
  String get appMenuEntryAddHint;

  /// No description provided for @appMenuEntryInstalled.
  ///
  /// In de, this message translates to:
  /// **'Im Anwendungsmenü'**
  String get appMenuEntryInstalled;

  /// No description provided for @appMenuEntryInstalledHint.
  ///
  /// In de, this message translates to:
  /// **'Das Startmenü startet diese AppImage-Datei'**
  String get appMenuEntryInstalledHint;

  /// No description provided for @appMenuEntryRemove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get appMenuEntryRemove;

  /// No description provided for @appMenuEntryAdded.
  ///
  /// In de, this message translates to:
  /// **'setDING ist jetzt im Anwendungsmenü'**
  String get appMenuEntryAdded;

  /// No description provided for @appMenuEntryRemoved.
  ///
  /// In de, this message translates to:
  /// **'setDING aus dem Anwendungsmenü entfernt'**
  String get appMenuEntryRemoved;

  /// No description provided for @appMenuEntryFailed.
  ///
  /// In de, this message translates to:
  /// **'Anwendungsmenü nicht geändert: {error}'**
  String appMenuEntryFailed(String error);

  /// No description provided for @settingsLogCopy.
  ///
  /// In de, this message translates to:
  /// **'Diagnoseprotokoll kopieren'**
  String get settingsLogCopy;

  /// No description provided for @settingsLogCopyHint.
  ///
  /// In de, this message translates to:
  /// **'Die letzten Meldungen der App, z. B. warum eine Synchronisation fehlschlug – zum Einfügen in eine Nachricht an den Support.'**
  String get settingsLogCopyHint;

  /// No description provided for @settingsLogCopied.
  ///
  /// In de, this message translates to:
  /// **'Diagnoseprotokoll kopiert'**
  String get settingsLogCopied;

  /// No description provided for @startFailedTitle.
  ///
  /// In de, this message translates to:
  /// **'setDING konnte nicht starten'**
  String get startFailedTitle;

  /// No description provided for @startFailedHint.
  ///
  /// In de, this message translates to:
  /// **'Deine Songs und Sets sind weiterhin auf diesem Gerät gespeichert. Schliesse setDING ganz und öffne es noch einmal. Hilft das nicht, installiere die neuste Version über die bestehende und schick das Diagnoseprotokoll der Person, die dir mit setDING hilft. Deinstalliere setDING nicht: Dabei geht verloren, was noch nicht synchronisiert ist.'**
  String get startFailedHint;

  /// No description provided for @startFailedNewerHint.
  ///
  /// In de, this message translates to:
  /// **'Die Daten auf diesem Gerät stammen von einer neueren Version von setDING, und diese ältere Version kann sie nicht lesen. Installiere die neuste Version über die bestehende; deine Songs und Sets sind weiterhin gespeichert. Deinstalliere setDING nicht: Dabei geht verloren, was noch nicht synchronisiert ist.'**
  String get startFailedNewerHint;

  /// No description provided for @settingsAbout.
  ///
  /// In de, this message translates to:
  /// **'setDING läuft lokal auf diesem Gerät. Alle Daten sind offline verfügbar.'**
  String get settingsAbout;

  /// No description provided for @settingsVersion.
  ///
  /// In de, this message translates to:
  /// **'Version {version}'**
  String settingsVersion(String version);

  /// No description provided for @lilypondNotice.
  ///
  /// In de, this message translates to:
  /// **'Diese Lilypond-Noten verwenden Funktionen, die setDING nicht darstellen kann. Quelltext:'**
  String get lilypondNotice;

  /// No description provided for @sequenceLabel.
  ///
  /// In de, this message translates to:
  /// **'Songablauf'**
  String get sequenceLabel;

  /// No description provided for @sectionIntro.
  ///
  /// In de, this message translates to:
  /// **'Intro'**
  String get sectionIntro;

  /// No description provided for @sectionPreChorus.
  ///
  /// In de, this message translates to:
  /// **'Pre-chorus'**
  String get sectionPreChorus;

  /// No description provided for @sectionPostChorus.
  ///
  /// In de, this message translates to:
  /// **'Post-chorus'**
  String get sectionPostChorus;

  /// No description provided for @sectionInterlude.
  ///
  /// In de, this message translates to:
  /// **'Interlude'**
  String get sectionInterlude;

  /// No description provided for @sectionInstrumental.
  ///
  /// In de, this message translates to:
  /// **'Instrumental'**
  String get sectionInstrumental;

  /// No description provided for @sectionSolo.
  ///
  /// In de, this message translates to:
  /// **'Solo'**
  String get sectionSolo;

  /// No description provided for @sectionTag.
  ///
  /// In de, this message translates to:
  /// **'Tag'**
  String get sectionTag;

  /// No description provided for @sectionOutro.
  ///
  /// In de, this message translates to:
  /// **'Outro'**
  String get sectionOutro;

  /// No description provided for @sectionEnding.
  ///
  /// In de, this message translates to:
  /// **'Ending'**
  String get sectionEnding;

  /// No description provided for @sectionTurnaround.
  ///
  /// In de, this message translates to:
  /// **'Turnaround'**
  String get sectionTurnaround;

  /// No description provided for @sectionVamp.
  ///
  /// In de, this message translates to:
  /// **'Vamp'**
  String get sectionVamp;

  /// No description provided for @sectionRefrain.
  ///
  /// In de, this message translates to:
  /// **'Refrain'**
  String get sectionRefrain;

  /// No description provided for @sectionBreakdown.
  ///
  /// In de, this message translates to:
  /// **'Breakdown'**
  String get sectionBreakdown;

  /// No description provided for @editorGroupMore.
  ///
  /// In de, this message translates to:
  /// **'Mehr'**
  String get editorGroupMore;

  /// No description provided for @searchMatchCase.
  ///
  /// In de, this message translates to:
  /// **'Gross-/Kleinschreibung beachten'**
  String get searchMatchCase;

  /// No description provided for @replaceToggle.
  ///
  /// In de, this message translates to:
  /// **'Ersetzen'**
  String get replaceToggle;

  /// No description provided for @replaceWith.
  ///
  /// In de, this message translates to:
  /// **'Ersetzen durch'**
  String get replaceWith;

  /// No description provided for @replace.
  ///
  /// In de, this message translates to:
  /// **'Ersetzen'**
  String get replace;

  /// No description provided for @replaceAll.
  ///
  /// In de, this message translates to:
  /// **'Alle ersetzen'**
  String get replaceAll;

  /// No description provided for @replacedCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 ersetzt} other{{count} ersetzt}}'**
  String replacedCount(int count);

  /// No description provided for @convertChordsOverLyrics.
  ///
  /// In de, this message translates to:
  /// **'Akkorde über Text umwandeln'**
  String get convertChordsOverLyrics;

  /// No description provided for @pastedChordsOverLyrics.
  ///
  /// In de, this message translates to:
  /// **'Der eingefügte Text hat Akkorde über dem Liedtext.'**
  String get pastedChordsOverLyrics;

  /// No description provided for @convert.
  ///
  /// In de, this message translates to:
  /// **'Umwandeln'**
  String get convert;

  /// No description provided for @convertCcliGrids.
  ///
  /// In de, this message translates to:
  /// **'Taktzeilen in Chord-Grid umwandeln'**
  String get convertCcliGrids;

  /// No description provided for @ccliGridsHint.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Ein Block mit Taktzeilen kann} other{{count} Blöcke mit Taktzeilen können}} als Chord-Grid dargestellt werden.'**
  String ccliGridsHint(int count);

  /// No description provided for @convertBarMarks.
  ///
  /// In de, this message translates to:
  /// **'Taktstriche in Akkordklammern in Anmerkungen umwandeln'**
  String get convertBarMarks;

  /// No description provided for @barMarksHint.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Ein Takt- oder Schlagzeichen steht} other{{count} Takt- oder Schlagzeichen stehen}} als Akkord im Text, z. B. [|]. Umwandeln schreibt sie nach der ChordPro-Spezifikation als Anmerkung [*|]; der Song sieht gleich aus.'**
  String barMarksHint(int count);

  /// No description provided for @splitLongGridRows.
  ///
  /// In de, this message translates to:
  /// **'Lange Grid-Zeilen in Zeilen zu vier Takten aufteilen'**
  String get splitLongGridRows;

  /// No description provided for @longGridRowsHint.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Eine Grid-Zeile hat} other{{count} Grid-Zeilen haben}} mehr als vier Takte. Aufteilen schreibt sie an den Taktstrichen in kürzere Zeilen, wie sie das PDF druckt.'**
  String longGridRowsHint(int count);

  /// No description provided for @split.
  ///
  /// In de, this message translates to:
  /// **'Aufteilen'**
  String get split;

  /// No description provided for @convertCommentHeadings.
  ///
  /// In de, this message translates to:
  /// **'Kommentar-Überschriften in Abschnitte umwandeln'**
  String get convertCommentHeadings;

  /// No description provided for @translateSectionLabels.
  ///
  /// In de, this message translates to:
  /// **'Abschnitts-Beschriftungen ins Englische übersetzen'**
  String get translateSectionLabels;

  /// No description provided for @commentHeadingsHint.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Ein Abschnitt ist} other{{count} Abschnitte sind}} mit einem Kommentar wie «Vers 1» markiert. Umwandeln macht ChordPro-Abschnitte daraus; der Song sieht gleich aus.'**
  String commentHeadingsHint(int count);

  /// No description provided for @remove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get remove;

  /// No description provided for @ccliFooterHint.
  ///
  /// In de, this message translates to:
  /// **'Am Ende steht der CCLI-Footer von SongSelect. Entfernen übernimmt Songnummer und Copyright in die Songdetails.'**
  String get ccliFooterHint;

  /// No description provided for @legacyLabelsHint.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Eine Abschnitts-Beschriftung steht} other{{count} Abschnitts-Beschriftungen stehen}} in der Kurzform. Die ChordPro-Spezifikation empfiehlt label=\"…\".'**
  String legacyLabelsHint(int count);

  /// No description provided for @songSelectDirectivesHint.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Eine CCLI-Direktive entspricht} other{{count} CCLI-Direktiven entsprechen}} nicht der ChordPro-Spezifikation: ccli wird zu x_ccli, footer zu x_ccli_footer, ccli_license wird entfernt.'**
  String songSelectDirectivesHint(int count);

  /// No description provided for @conversionBannerTitle.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Im ChordPro kann 1 Stelle umgewandelt werden} other{Im ChordPro können {count} Stellen umgewandelt werden}}'**
  String conversionBannerTitle(int count);

  /// No description provided for @germanLabelsHint.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Eine Abschnitts-Beschriftung ist} other{{count} Abschnitts-Beschriftungen sind}} deutsch. Abschnittsnamen sind englisch, z. B. Verse statt Vers.'**
  String germanLabelsHint(int count);

  /// No description provided for @translate.
  ///
  /// In de, this message translates to:
  /// **'Übersetzen'**
  String get translate;

  /// No description provided for @importLegacyLabelsMessage.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 importierter Song schreibt} other{{count} importierte Songs schreiben}} Abschnitts-Beschriftungen in der Kurzform. Umwandeln schreibt sie als label=\"…\", wie es die ChordPro-Spezifikation empfiehlt; die Songs sehen gleich aus.'**
  String importLegacyLabelsMessage(int count);

  /// No description provided for @convertLabels.
  ///
  /// In de, this message translates to:
  /// **'Beschriftungen umwandeln'**
  String get convertLabels;

  /// No description provided for @songsLabelsConverted.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Beschriftungen umgewandelt} =1{Beschriftungen in 1 Song umgewandelt} other{Beschriftungen in {count} Songs umgewandelt}}'**
  String songsLabelsConverted(int count);

  /// No description provided for @hideHint.
  ///
  /// In de, this message translates to:
  /// **'Hinweis ausblenden'**
  String get hideHint;

  /// No description provided for @searchInSong.
  ///
  /// In de, this message translates to:
  /// **'Suchen'**
  String get searchInSong;

  /// No description provided for @searchNoMatches.
  ///
  /// In de, this message translates to:
  /// **'Keine Treffer'**
  String get searchNoMatches;

  /// No description provided for @searchPrevious.
  ///
  /// In de, this message translates to:
  /// **'Vorheriger Treffer'**
  String get searchPrevious;

  /// No description provided for @searchNext.
  ///
  /// In de, this message translates to:
  /// **'Nächster Treffer'**
  String get searchNext;

  /// No description provided for @searchClose.
  ///
  /// In de, this message translates to:
  /// **'Suche schliessen'**
  String get searchClose;

  /// No description provided for @searchMatchCount.
  ///
  /// In de, this message translates to:
  /// **'{current} von {total}'**
  String searchMatchCount(int current, int total);

  /// No description provided for @editorGroupLines.
  ///
  /// In de, this message translates to:
  /// **'Zeilen'**
  String get editorGroupLines;

  /// No description provided for @redo.
  ///
  /// In de, this message translates to:
  /// **'Wiederholen'**
  String get redo;

  /// No description provided for @moveLinesUp.
  ///
  /// In de, this message translates to:
  /// **'Zeile nach oben'**
  String get moveLinesUp;

  /// No description provided for @moveLinesDown.
  ///
  /// In de, this message translates to:
  /// **'Zeile nach unten'**
  String get moveLinesDown;

  /// No description provided for @moveChordLeft.
  ///
  /// In de, this message translates to:
  /// **'Akkord nach links'**
  String get moveChordLeft;

  /// No description provided for @moveChordRight.
  ///
  /// In de, this message translates to:
  /// **'Akkord nach rechts'**
  String get moveChordRight;

  /// No description provided for @duplicateLines.
  ///
  /// In de, this message translates to:
  /// **'Zeile duplizieren'**
  String get duplicateLines;

  /// No description provided for @deleteLines.
  ///
  /// In de, this message translates to:
  /// **'Zeile löschen'**
  String get deleteLines;

  /// No description provided for @toggleComment.
  ///
  /// In de, this message translates to:
  /// **'Zeile auskommentieren (#)'**
  String get toggleComment;

  /// No description provided for @insertOptionalChord.
  ///
  /// In de, this message translates to:
  /// **'Optionaler Akkord'**
  String get insertOptionalChord;

  /// No description provided for @insertAnnotation.
  ///
  /// In de, this message translates to:
  /// **'Anmerkung'**
  String get insertAnnotation;

  /// No description provided for @insertNoChord.
  ///
  /// In de, this message translates to:
  /// **'Kein Akkord (N.C.)'**
  String get insertNoChord;

  /// No description provided for @insertDefine.
  ///
  /// In de, this message translates to:
  /// **'Akkord-Definition'**
  String get insertDefine;

  /// No description provided for @insertChordDiagram.
  ///
  /// In de, this message translates to:
  /// **'Akkord-Diagramm'**
  String get insertChordDiagram;

  /// No description provided for @insertTranspose.
  ///
  /// In de, this message translates to:
  /// **'Transponieren'**
  String get insertTranspose;

  /// No description provided for @insertTab.
  ///
  /// In de, this message translates to:
  /// **'Tabulatur'**
  String get insertTab;

  /// No description provided for @insertGrid.
  ///
  /// In de, this message translates to:
  /// **'Akkord-Grid'**
  String get insertGrid;

  /// No description provided for @insertChorusRecall.
  ///
  /// In de, this message translates to:
  /// **'Chorus wiederholen'**
  String get insertChorusRecall;

  /// No description provided for @metaSubtitle.
  ///
  /// In de, this message translates to:
  /// **'Untertitel'**
  String get metaSubtitle;

  /// No description provided for @metaComposer.
  ///
  /// In de, this message translates to:
  /// **'Komponist'**
  String get metaComposer;

  /// No description provided for @metaLyricist.
  ///
  /// In de, this message translates to:
  /// **'Texter'**
  String get metaLyricist;

  /// No description provided for @metaCopyright.
  ///
  /// In de, this message translates to:
  /// **'Copyright'**
  String get metaCopyright;

  /// No description provided for @metaTag.
  ///
  /// In de, this message translates to:
  /// **'Tag'**
  String get metaTag;

  /// No description provided for @metaYear.
  ///
  /// In de, this message translates to:
  /// **'Jahr'**
  String get metaYear;

  /// No description provided for @metaAlbum.
  ///
  /// In de, this message translates to:
  /// **'Album'**
  String get metaAlbum;

  /// No description provided for @metaDuration.
  ///
  /// In de, this message translates to:
  /// **'Dauer'**
  String get metaDuration;

  /// No description provided for @metaTempo.
  ///
  /// In de, this message translates to:
  /// **'Tempo (BPM)'**
  String get metaTempo;

  /// No description provided for @metaTime.
  ///
  /// In de, this message translates to:
  /// **'Taktart'**
  String get metaTime;

  /// No description provided for @metaKey.
  ///
  /// In de, this message translates to:
  /// **'Tonart'**
  String get metaKey;

  /// No description provided for @insertCommentItalic.
  ///
  /// In de, this message translates to:
  /// **'Kommentar (kursiv)'**
  String get insertCommentItalic;

  /// No description provided for @insertCommentBox.
  ///
  /// In de, this message translates to:
  /// **'Kommentar (Rahmen)'**
  String get insertCommentBox;

  /// No description provided for @insertHighlight.
  ///
  /// In de, this message translates to:
  /// **'Hervorhebung'**
  String get insertHighlight;

  /// No description provided for @insertBold.
  ///
  /// In de, this message translates to:
  /// **'Fett'**
  String get insertBold;

  /// No description provided for @insertItalic.
  ///
  /// In de, this message translates to:
  /// **'Kursiv'**
  String get insertItalic;

  /// No description provided for @insertUnderline.
  ///
  /// In de, this message translates to:
  /// **'Unterstrichen'**
  String get insertUnderline;

  /// No description provided for @insertColour.
  ///
  /// In de, this message translates to:
  /// **'Farbe'**
  String get insertColour;

  /// No description provided for @insertColumnBreak.
  ///
  /// In de, this message translates to:
  /// **'Spaltenumbruch'**
  String get insertColumnBreak;

  /// No description provided for @insertNewPage.
  ///
  /// In de, this message translates to:
  /// **'Seitenumbruch'**
  String get insertNewPage;

  /// No description provided for @insertColumns.
  ///
  /// In de, this message translates to:
  /// **'Spalten'**
  String get insertColumns;

  /// No description provided for @insertImage.
  ///
  /// In de, this message translates to:
  /// **'Bild'**
  String get insertImage;

  /// No description provided for @insertAbc.
  ///
  /// In de, this message translates to:
  /// **'ABC-Notation'**
  String get insertAbc;

  /// No description provided for @insertTextblock.
  ///
  /// In de, this message translates to:
  /// **'Textblock'**
  String get insertTextblock;

  /// No description provided for @insertNewSong.
  ///
  /// In de, this message translates to:
  /// **'Nächster Song in derselben Datei'**
  String get insertNewSong;

  /// No description provided for @sequenceEdit.
  ///
  /// In de, this message translates to:
  /// **'Songablauf für dieses Set'**
  String get sequenceEdit;

  /// No description provided for @sequenceFromSet.
  ///
  /// In de, this message translates to:
  /// **'Ablauf für dieses Set angepasst'**
  String get sequenceFromSet;

  /// No description provided for @sequenceFromBand.
  ///
  /// In de, this message translates to:
  /// **'Abfolge der Band'**
  String get sequenceFromBand;

  /// No description provided for @bandArrangement.
  ///
  /// In de, this message translates to:
  /// **'Band-Arrangement'**
  String get bandArrangement;

  /// No description provided for @arrangementOf.
  ///
  /// In de, this message translates to:
  /// **'Arrangement von {band}'**
  String arrangementOf(String band);

  /// No description provided for @arrangementBand.
  ///
  /// In de, this message translates to:
  /// **'Band'**
  String get arrangementBand;

  /// No description provided for @arrangementAsWritten.
  ///
  /// In de, this message translates to:
  /// **'Wie im Song'**
  String get arrangementAsWritten;

  /// The song's own key, sequence or tempo, below the band's different one (#2195).
  ///
  /// In de, this message translates to:
  /// **'Im Song: {value}'**
  String arrangementInSong(String value);

  /// No description provided for @arrangementNotInSong.
  ///
  /// In de, this message translates to:
  /// **'Im Song nicht angegeben'**
  String get arrangementNotInSong;

  /// No description provided for @arrangementKey.
  ///
  /// In de, this message translates to:
  /// **'Tonart {key}'**
  String arrangementKey(String key);

  /// No description provided for @arrangementSequence.
  ///
  /// In de, this message translates to:
  /// **'Abfolge'**
  String get arrangementSequence;

  /// No description provided for @arrangementTempo.
  ///
  /// In de, this message translates to:
  /// **'Tempo'**
  String get arrangementTempo;

  /// No description provided for @arrangementTempoLabel.
  ///
  /// In de, this message translates to:
  /// **'Tempo in BPM (leer = wie im Song)'**
  String get arrangementTempoLabel;

  /// No description provided for @arrangementReset.
  ///
  /// In de, this message translates to:
  /// **'Band-Arrangement auf den Song zurücksetzen'**
  String get arrangementReset;

  /// No description provided for @sequenceOriginal.
  ///
  /// In de, this message translates to:
  /// **'Im Song: {sequence}'**
  String sequenceOriginal(Object sequence);

  /// No description provided for @sequenceNoneInSong.
  ///
  /// In de, this message translates to:
  /// **'Der Song hat keinen Ablauf.'**
  String get sequenceNoneInSong;

  /// No description provided for @sequenceRestore.
  ///
  /// In de, this message translates to:
  /// **'Ablauf des Songs verwenden'**
  String get sequenceRestore;

  /// No description provided for @sequenceHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Intro, V1, C, V2, PreC, C x2, B, Outro'**
  String get sequenceHint;

  /// No description provided for @sequenceAbbreviations.
  ///
  /// In de, this message translates to:
  /// **'Intro · V Verse · PreC Pre-chorus · C Chorus · PostC Post-chorus · B Bridge · Inter Interlude · Inst Instrumental · Solo · Tag · Turn Turnaround · Break Breakdown · Outro · C x2 = zweimal'**
  String get sequenceAbbreviations;

  /// No description provided for @sequenceEmpty.
  ///
  /// In de, this message translates to:
  /// **'Tippe unten auf die Teile oder ziehe sie hierher, um den Ablauf zusammenzustellen.'**
  String get sequenceEmpty;

  /// No description provided for @sequenceReorderHint.
  ///
  /// In de, this message translates to:
  /// **'Teil lange drücken, um ihn an eine andere Stelle zu verschieben.'**
  String get sequenceReorderHint;

  /// No description provided for @sequenceSongParts.
  ///
  /// In de, this message translates to:
  /// **'Teile des Songs'**
  String get sequenceSongParts;

  /// No description provided for @sequenceCommonParts.
  ///
  /// In de, this message translates to:
  /// **'Übliche Teile (der Song hat noch keine Abschnitte)'**
  String get sequenceCommonParts;

  /// No description provided for @sequenceClear.
  ///
  /// In de, this message translates to:
  /// **'Leeren'**
  String get sequenceClear;

  /// No description provided for @sequenceAsText.
  ///
  /// In de, this message translates to:
  /// **'Als Text bearbeiten'**
  String get sequenceAsText;

  /// No description provided for @settingsSectionAccount.
  ///
  /// In de, this message translates to:
  /// **'Konto & Synchronisation'**
  String get settingsSectionAccount;

  /// No description provided for @accountSignedOut.
  ///
  /// In de, this message translates to:
  /// **'Nicht angemeldet'**
  String get accountSignedOut;

  /// No description provided for @accountSignedOutHint.
  ///
  /// In de, this message translates to:
  /// **'Melde dich an, um Songs und Sets mit deiner Band zu teilen. Ohne Konto funktioniert setDING weiterhin lokal auf diesem Gerät.'**
  String get accountSignedOutHint;

  /// No description provided for @accountSignIn.
  ///
  /// In de, this message translates to:
  /// **'Anmelden'**
  String get accountSignIn;

  /// No description provided for @accountSignUp.
  ///
  /// In de, this message translates to:
  /// **'Konto erstellen'**
  String get accountSignUp;

  /// No description provided for @accountJoin.
  ///
  /// In de, this message translates to:
  /// **'Mit Einladung beitreten'**
  String get accountJoin;

  /// No description provided for @accountSignOut.
  ///
  /// In de, this message translates to:
  /// **'Abmelden'**
  String get accountSignOut;

  /// No description provided for @accountSignOutTitle.
  ///
  /// In de, this message translates to:
  /// **'Abmelden?'**
  String get accountSignOutTitle;

  /// No description provided for @accountSignOutMessage.
  ///
  /// In de, this message translates to:
  /// **'Songs und Sets auf diesem Gerät bleiben erhalten.'**
  String get accountSignOutMessage;

  /// No description provided for @accountSignOutMessageWeb.
  ///
  /// In de, this message translates to:
  /// **'Die Daten in diesem Browser werden gelöscht. Songs und Sets bleiben auf dem Server.'**
  String get accountSignOutMessageWeb;

  /// No description provided for @accountSwitch.
  ///
  /// In de, this message translates to:
  /// **'Konto wechseln'**
  String get accountSwitch;

  /// No description provided for @accountAdd.
  ///
  /// In de, this message translates to:
  /// **'Konto hinzufügen'**
  String get accountAdd;

  /// No description provided for @accountAddHint.
  ///
  /// In de, this message translates to:
  /// **'Für eine weitere Person, die dieses Gerät benutzt.'**
  String get accountAddHint;

  /// No description provided for @accountManage.
  ///
  /// In de, this message translates to:
  /// **'Konten verwalten'**
  String get accountManage;

  /// No description provided for @accountOthers.
  ///
  /// In de, this message translates to:
  /// **'Weitere Konten auf diesem Gerät'**
  String get accountOthers;

  /// No description provided for @accountPendingMark.
  ///
  /// In de, this message translates to:
  /// **'Änderungen noch nicht gesendet'**
  String get accountPendingMark;

  /// No description provided for @accountSwitched.
  ///
  /// In de, this message translates to:
  /// **'Angemeldet als {name}'**
  String accountSwitched(String name);

  /// No description provided for @accountRemove.
  ///
  /// In de, this message translates to:
  /// **'Vom Gerät entfernen'**
  String get accountRemove;

  /// No description provided for @accountRemoveTitle.
  ///
  /// In de, this message translates to:
  /// **'{name} von diesem Gerät entfernen?'**
  String accountRemoveTitle(String name);

  /// No description provided for @accountRemoveMessage.
  ///
  /// In de, this message translates to:
  /// **'Songs und Sets auf diesem Gerät bleiben erhalten. Das Konto bleibt auf dem Server bestehen; mit E-Mail und Passwort kann es wieder hinzugefügt werden.'**
  String get accountRemoveMessage;

  /// No description provided for @accountRemoveSendFirst.
  ///
  /// In de, this message translates to:
  /// **'Änderungen zuerst senden'**
  String get accountRemoveSendFirst;

  /// No description provided for @accountRemoveSendFirstHint.
  ///
  /// In de, this message translates to:
  /// **'Dieses Konto hat Änderungen, die noch nicht auf dem Server sind.'**
  String get accountRemoveSendFirstHint;

  /// No description provided for @accountRemoveDeletePersonal.
  ///
  /// In de, this message translates to:
  /// **'Auch die Anpassungen und Notizen dieser Person von diesem Gerät löschen'**
  String get accountRemoveDeletePersonal;

  /// No description provided for @accountRemoveNotSent.
  ///
  /// In de, this message translates to:
  /// **'Die Änderungen konnten nicht gesendet werden, das Konto wurde nicht entfernt.'**
  String get accountRemoveNotSent;

  /// No description provided for @accountRemoveRefused.
  ///
  /// In de, this message translates to:
  /// **'Der Server hat nicht alle Änderungen angenommen.'**
  String get accountRemoveRefused;

  /// No description provided for @accountRemoved.
  ///
  /// In de, this message translates to:
  /// **'{name} wurde von diesem Gerät entfernt.'**
  String accountRemoved(String name);

  /// No description provided for @accountAddNotice.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Gerät ist bereits {name} angemeldet. Das neue Konto kommt dazu: Alle, die dieses Gerät benutzen, können danach ohne Passwort zwischen den Konten wechseln.'**
  String accountAddNotice(String name);

  /// No description provided for @accountEmail.
  ///
  /// In de, this message translates to:
  /// **'E-Mail'**
  String get accountEmail;

  /// No description provided for @accountPassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort'**
  String get accountPassword;

  /// No description provided for @accountPasswordConfirm.
  ///
  /// In de, this message translates to:
  /// **'Passwort bestätigen'**
  String get accountPasswordConfirm;

  /// No description provided for @accountPasswordShow.
  ///
  /// In de, this message translates to:
  /// **'Passwort anzeigen'**
  String get accountPasswordShow;

  /// No description provided for @accountPasswordHide.
  ///
  /// In de, this message translates to:
  /// **'Passwort verbergen'**
  String get accountPasswordHide;

  /// No description provided for @accountKeepSignedIn.
  ///
  /// In de, this message translates to:
  /// **'Angemeldet bleiben'**
  String get accountKeepSignedIn;

  /// No description provided for @accountKeepSignedInHint.
  ///
  /// In de, this message translates to:
  /// **'Nur auf deinem eigenen Gerät. Sonst endet die Anmeldung, wenn du den Browser schliesst.'**
  String get accountKeepSignedInHint;

  /// No description provided for @accountNameHint.
  ///
  /// In de, this message translates to:
  /// **'Z. B. «Andi». Deine Bandmitglieder sehen ihn in Listen statt des vollen Namens.'**
  String get accountNameHint;

  /// No description provided for @accountFirstName.
  ///
  /// In de, this message translates to:
  /// **'Vorname'**
  String get accountFirstName;

  /// No description provided for @accountLastName.
  ///
  /// In de, this message translates to:
  /// **'Nachname'**
  String get accountLastName;

  /// No description provided for @accountNickname.
  ///
  /// In de, this message translates to:
  /// **'Anzeigename (optional)'**
  String get accountNickname;

  /// No description provided for @accountCompleteName.
  ///
  /// In de, this message translates to:
  /// **'Vollen Namen ergänzen'**
  String get accountCompleteName;

  /// No description provided for @accountCompleteNameMessage.
  ///
  /// In de, this message translates to:
  /// **'Bitte gib deinen Vor- und Nachnamen ein. So finden dich deine Bandmitglieder leichter.'**
  String get accountCompleteNameMessage;

  /// No description provided for @settingsHeadingPeople.
  ///
  /// In de, this message translates to:
  /// **'Personen'**
  String get settingsHeadingPeople;

  /// No description provided for @settingsNameFormat.
  ///
  /// In de, this message translates to:
  /// **'Namen anzeigen als'**
  String get settingsNameFormat;

  /// No description provided for @settingsNameFormatHint.
  ///
  /// In de, this message translates to:
  /// **'So erscheinen andere Personen in Mitgliederlisten, im Lineup und bei Änderungen.'**
  String get settingsNameFormatHint;

  /// No description provided for @nameFormatNickname.
  ///
  /// In de, this message translates to:
  /// **'Anzeigename (sonst voller Name)'**
  String get nameFormatNickname;

  /// No description provided for @nameFormatFirstLast.
  ///
  /// In de, this message translates to:
  /// **'Vorname Nachname'**
  String get nameFormatFirstLast;

  /// No description provided for @nameFormatLastFirst.
  ///
  /// In de, this message translates to:
  /// **'Nachname Vorname'**
  String get nameFormatLastFirst;

  /// No description provided for @nameFormatFullWithNickname.
  ///
  /// In de, this message translates to:
  /// **'Vorname Nachname (Anzeigename)'**
  String get nameFormatFullWithNickname;

  /// No description provided for @accountToSignUp.
  ///
  /// In de, this message translates to:
  /// **'Noch kein Konto? Konto erstellen'**
  String get accountToSignUp;

  /// No description provided for @accountToSignIn.
  ///
  /// In de, this message translates to:
  /// **'Bereits ein Konto? Anmelden'**
  String get accountToSignIn;

  /// No description provided for @accountForgotPassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort vergessen?'**
  String get accountForgotPassword;

  /// No description provided for @accountResetTitle.
  ///
  /// In de, this message translates to:
  /// **'Passwort zurücksetzen'**
  String get accountResetTitle;

  /// No description provided for @accountResetSent.
  ///
  /// In de, this message translates to:
  /// **'Falls es ein Konto mit dieser Adresse gibt, wurde eine E-Mail zum Zurücksetzen gesendet.'**
  String get accountResetSent;

  /// No description provided for @accountFieldRequired.
  ///
  /// In de, this message translates to:
  /// **'Bitte ausfüllen.'**
  String get accountFieldRequired;

  /// No description provided for @accountPasswordTooShort.
  ///
  /// In de, this message translates to:
  /// **'Mindestens {min} Zeichen.'**
  String accountPasswordTooShort(int min);

  /// No description provided for @accountPasswordMismatch.
  ///
  /// In de, this message translates to:
  /// **'Die Passwörter stimmen nicht überein.'**
  String get accountPasswordMismatch;

  /// No description provided for @accountChangeName.
  ///
  /// In de, this message translates to:
  /// **'Name ändern'**
  String get accountChangeName;

  /// No description provided for @accountNameChanged.
  ///
  /// In de, this message translates to:
  /// **'Name geändert.'**
  String get accountNameChanged;

  /// No description provided for @accountChangePassword.
  ///
  /// In de, this message translates to:
  /// **'Passwort ändern'**
  String get accountChangePassword;

  /// No description provided for @accountChangePasswordHint.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Gerät bleibst du angemeldet. Deine anderen Geräte werden abgemeldet.'**
  String get accountChangePasswordHint;

  /// No description provided for @accountCurrentPassword.
  ///
  /// In de, this message translates to:
  /// **'Aktuelles Passwort'**
  String get accountCurrentPassword;

  /// No description provided for @accountNewPassword.
  ///
  /// In de, this message translates to:
  /// **'Neues Passwort'**
  String get accountNewPassword;

  /// No description provided for @accountPasswordWrongCurrent.
  ///
  /// In de, this message translates to:
  /// **'Das aktuelle Passwort ist falsch.'**
  String get accountPasswordWrongCurrent;

  /// No description provided for @accountPasswordChanged.
  ///
  /// In de, this message translates to:
  /// **'Passwort geändert. Melde dich auf deinen anderen Geräten neu an.'**
  String get accountPasswordChanged;

  /// No description provided for @accountDelete.
  ///
  /// In de, this message translates to:
  /// **'Konto löschen'**
  String get accountDelete;

  /// No description provided for @accountDeleteHint.
  ///
  /// In de, this message translates to:
  /// **'Löscht dein Konto und deine persönlichen Daten endgültig.'**
  String get accountDeleteHint;

  /// No description provided for @accountDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'Konto löschen?'**
  String get accountDeleteTitle;

  /// No description provided for @accountDeleteMessage.
  ///
  /// In de, this message translates to:
  /// **'Dein Konto, deine persönlichen Anpassungen, Annotationen und Einstellungen werden endgültig gelöscht, und du wirst auf allen Geräten abgemeldet. Songs und Sets bleiben bei deinen Organisationen. Die Backups des Servers behalten bis zu 14 Tage eine Kopie. Gib zur Bestätigung dein Passwort ein.'**
  String get accountDeleteMessage;

  /// No description provided for @accountDeleteSoleAdmin.
  ///
  /// In de, this message translates to:
  /// **'Du bist der einzige Admin dieser Organisationen. Ernenne zuerst jemand anderen zum Admin oder schliesse die Organisation:'**
  String get accountDeleteSoleAdmin;

  /// No description provided for @accountDeleted.
  ///
  /// In de, this message translates to:
  /// **'Dein Konto wurde gelöscht.'**
  String get accountDeleted;

  /// No description provided for @dangerZone.
  ///
  /// In de, this message translates to:
  /// **'Gefahrenzone'**
  String get dangerZone;

  /// No description provided for @accountErrorNetwork.
  ///
  /// In de, this message translates to:
  /// **'Keine Verbindung zum Server. Prüfe die Internetverbindung.'**
  String get accountErrorNetwork;

  /// Sign-in or sync got an HTTP 4xx answer that is not from a setDING server, e.g. the block page of a company proxy (#1335).
  ///
  /// In de, this message translates to:
  /// **'Die Antwort kam nicht von einem setDING-Server. Prüfe die Server-Adresse. In einem Firmen- oder Schulnetz blockiert vielleicht eine Firewall oder ein Proxy die Verbindung; frag die IT nach einer Freigabe für setding.app.'**
  String get accountErrorForeignResponse;

  /// No description provided for @accountErrorInvalidCredentials.
  ///
  /// In de, this message translates to:
  /// **'E-Mail oder Passwort ist falsch.'**
  String get accountErrorInvalidCredentials;

  /// No description provided for @accountErrorEmailTaken.
  ///
  /// In de, this message translates to:
  /// **'Mit dieser E-Mail-Adresse gibt es bereits ein Konto.'**
  String get accountErrorEmailTaken;

  /// No description provided for @accountErrorInvalidEmail.
  ///
  /// In de, this message translates to:
  /// **'Die E-Mail-Adresse ist ungültig.'**
  String get accountErrorInvalidEmail;

  /// No description provided for @accountErrorWeakPassword.
  ///
  /// In de, this message translates to:
  /// **'Das Passwort erfüllt die Anforderungen des Servers nicht.'**
  String get accountErrorWeakPassword;

  /// No description provided for @accountErrorServer.
  ///
  /// In de, this message translates to:
  /// **'Der Server hat einen Fehler gemeldet. Versuche es später nochmals.'**
  String get accountErrorServer;

  /// No description provided for @accountErrorRateLimited.
  ///
  /// In de, this message translates to:
  /// **'Zu viele Versuche. Warte eine Minute und versuche es dann nochmals.'**
  String get accountErrorRateLimited;

  /// No description provided for @accountErrorUpdateRequired.
  ///
  /// In de, this message translates to:
  /// **'Diese Version von setDING ist zu alt für den Server. Bitte aktualisiere die App.'**
  String get accountErrorUpdateRequired;

  /// No description provided for @updateRequiredTitle.
  ///
  /// In de, this message translates to:
  /// **'Bitte setDING aktualisieren'**
  String get updateRequiredTitle;

  /// No description provided for @updateRequiredBody.
  ///
  /// In de, this message translates to:
  /// **'Der Server akzeptiert diese Version nicht mehr, deshalb wird nichts synchronisiert. Deine Änderungen bleiben auf diesem Gerät und werden nach dem Update übertragen.'**
  String get updateRequiredBody;

  /// No description provided for @updateRequiredVersions.
  ///
  /// In de, this message translates to:
  /// **'Installiert: {current}, benötigt: {minimum} oder neuer.'**
  String updateRequiredVersions(String current, String minimum);

  /// No description provided for @updateRequiredHowTo.
  ///
  /// In de, this message translates to:
  /// **'Auf Android aktualisierst du sie in Obtainium, sonst lädst du die neue Version bei den setDING-Releases auf GitHub herunter.'**
  String get updateRequiredHowTo;

  /// No description provided for @updateHowToGooglePlay.
  ///
  /// In de, this message translates to:
  /// **'Aktualisiere sie in Google Play.'**
  String get updateHowToGooglePlay;

  /// No description provided for @updateOpenGooglePlay.
  ///
  /// In de, this message translates to:
  /// **'In Google Play öffnen'**
  String get updateOpenGooglePlay;

  /// No description provided for @updateRequiredReload.
  ///
  /// In de, this message translates to:
  /// **'Neu laden'**
  String get updateRequiredReload;

  /// No description provided for @updateRequiredCopyLink.
  ///
  /// In de, this message translates to:
  /// **'Download-Link kopieren'**
  String get updateRequiredCopyLink;

  /// No description provided for @updateRequiredCopied.
  ///
  /// In de, this message translates to:
  /// **'Link kopiert.'**
  String get updateRequiredCopied;

  /// No description provided for @updateAvailableTitle.
  ///
  /// In de, this message translates to:
  /// **'setDING {version} ist verfügbar'**
  String updateAvailableTitle(String version);

  /// No description provided for @updateAvailableDetails.
  ///
  /// In de, this message translates to:
  /// **'Details'**
  String get updateAvailableDetails;

  /// No description provided for @updateCheckNow.
  ///
  /// In de, this message translates to:
  /// **'Auf Update prüfen'**
  String get updateCheckNow;

  /// No description provided for @updateCheckNowHint.
  ///
  /// In de, this message translates to:
  /// **'setDING prüft sonst einmal am Tag von selbst.'**
  String get updateCheckNowHint;

  /// No description provided for @updatePrereleases.
  ///
  /// In de, this message translates to:
  /// **'Auch Beta-Versionen anbieten'**
  String get updatePrereleases;

  /// No description provided for @updatePrereleasesHint.
  ///
  /// In de, this message translates to:
  /// **'Testversionen, die noch Fehler haben können. setDING fragt dafür zusätzlich bei GitHub nach.'**
  String get updatePrereleasesHint;

  /// No description provided for @updateUpToDate.
  ///
  /// In de, this message translates to:
  /// **'setDING ist aktuell ({version}).'**
  String updateUpToDate(String version);

  /// No description provided for @updateCheckFailed.
  ///
  /// In de, this message translates to:
  /// **'Prüfen nicht möglich. Versuche es wieder, wenn du online bist.'**
  String get updateCheckFailed;

  /// No description provided for @updateAvailableInstalled.
  ///
  /// In de, this message translates to:
  /// **'Installiert: {current}.'**
  String updateAvailableInstalled(String current);

  /// No description provided for @olderServerHint.
  ///
  /// In de, this message translates to:
  /// **'Der Server läuft noch mit setDING {server}. Neue Funktionen dieser App gehen erst nach seinem Update.'**
  String olderServerHint(String server);

  /// No description provided for @olderServerTitle.
  ///
  /// In de, this message translates to:
  /// **'Der Server läuft mit setDING {server}'**
  String olderServerTitle(String server);

  /// No description provided for @olderServerBody.
  ///
  /// In de, this message translates to:
  /// **'Diese App ist {app}. Ihre neuen Funktionen gehen erst, wenn der Server aktualisiert ist.'**
  String olderServerBody(String app);

  /// No description provided for @settingsServer.
  ///
  /// In de, this message translates to:
  /// **'Server'**
  String get settingsServer;

  /// No description provided for @settingsServerHint.
  ///
  /// In de, this message translates to:
  /// **'Beim Wechsel wirst du abgemeldet.'**
  String get settingsServerHint;

  /// No description provided for @settingsServerInvalid.
  ///
  /// In de, this message translates to:
  /// **'Die Adresse muss mit http:// oder https:// beginnen.'**
  String get settingsServerInvalid;

  /// No description provided for @settingsServerHttpTitle.
  ///
  /// In de, this message translates to:
  /// **'Unverschlüsselte Verbindung?'**
  String get settingsServerHttpTitle;

  /// No description provided for @settingsServerHttpMessage.
  ///
  /// In de, this message translates to:
  /// **'{host} ist kein lokaler Server. Mit http:// gehen dein Passwort und deine Daten unverschlüsselt durchs Netz, und andere können sie mitlesen. Verwende https://, wenn der Server es unterstützt.'**
  String settingsServerHttpMessage(String host);

  /// No description provided for @settingsServerHttpUse.
  ///
  /// In de, this message translates to:
  /// **'Trotzdem verwenden'**
  String get settingsServerHttpUse;

  /// No description provided for @bandLocal.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Gerät'**
  String get bandLocal;

  /// No description provided for @bandLocalHint.
  ///
  /// In de, this message translates to:
  /// **'Nur auf diesem Gerät, wird nicht synchronisiert.'**
  String get bandLocalHint;

  /// No description provided for @bandSwitch.
  ///
  /// In de, this message translates to:
  /// **'Band wechseln'**
  String get bandSwitch;

  /// No description provided for @bandManage.
  ///
  /// In de, this message translates to:
  /// **'Bands verwalten'**
  String get bandManage;

  /// No description provided for @bandNone.
  ///
  /// In de, this message translates to:
  /// **'Keine Band'**
  String get bandNone;

  /// No description provided for @noBandInLibrary.
  ///
  /// In de, this message translates to:
  /// **'Du bist in keiner Band von {organization}. Sets gehören zu einer Band: Erstelle eine oder lass dich hinzufügen.'**
  String noBandInLibrary(String organization);

  /// No description provided for @librarySwitch.
  ///
  /// In de, this message translates to:
  /// **'Songbibliothek wechseln'**
  String get librarySwitch;

  /// No description provided for @bandsTitle.
  ///
  /// In de, this message translates to:
  /// **'Bands'**
  String get bandsTitle;

  /// No description provided for @bandsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Du bist noch in keiner Band. Erstelle eine Band für deine Songs und Sets.'**
  String get bandsEmpty;

  /// No description provided for @bandsSignInHint.
  ///
  /// In de, this message translates to:
  /// **'Melde dich an, um Bands zu erstellen.'**
  String get bandsSignInHint;

  /// No description provided for @bandNew.
  ///
  /// In de, this message translates to:
  /// **'Neue Band'**
  String get bandNew;

  /// No description provided for @bandName.
  ///
  /// In de, this message translates to:
  /// **'Bandname'**
  String get bandName;

  /// No description provided for @bandRoleAdmin.
  ///
  /// In de, this message translates to:
  /// **'Admin'**
  String get bandRoleAdmin;

  /// No description provided for @bandRoleMember.
  ///
  /// In de, this message translates to:
  /// **'Mitglied'**
  String get bandRoleMember;

  /// No description provided for @bandMembers.
  ///
  /// In de, this message translates to:
  /// **'Mitglieder'**
  String get bandMembers;

  /// No description provided for @bandYou.
  ///
  /// In de, this message translates to:
  /// **'{name} (du)'**
  String bandYou(String name);

  /// No description provided for @bandMakeAdmin.
  ///
  /// In de, this message translates to:
  /// **'Zum Admin machen'**
  String get bandMakeAdmin;

  /// No description provided for @bandMakeMember.
  ///
  /// In de, this message translates to:
  /// **'Zum Mitglied machen'**
  String get bandMakeMember;

  /// No description provided for @bandRoleLeader.
  ///
  /// In de, this message translates to:
  /// **'Leitung'**
  String get bandRoleLeader;

  /// No description provided for @bandRolePlanner.
  ///
  /// In de, this message translates to:
  /// **'Setplanung'**
  String get bandRolePlanner;

  /// No description provided for @orgRoleLibrarian.
  ///
  /// In de, this message translates to:
  /// **'Songpflege'**
  String get orgRoleLibrarian;

  /// No description provided for @bandMakeLeader.
  ///
  /// In de, this message translates to:
  /// **'Zur Leitung machen'**
  String get bandMakeLeader;

  /// No description provided for @bandMakePlanner.
  ///
  /// In de, this message translates to:
  /// **'Für die Setplanung einsetzen'**
  String get bandMakePlanner;

  /// No description provided for @orgMakeLibrarian.
  ///
  /// In de, this message translates to:
  /// **'Für die Songpflege einsetzen'**
  String get orgMakeLibrarian;

  /// No description provided for @orgEditName.
  ///
  /// In de, this message translates to:
  /// **'Name bearbeiten'**
  String get orgEditName;

  /// No description provided for @orgEditNameHint.
  ///
  /// In de, this message translates to:
  /// **'Der Name gehört zum Konto der Person: Er ändert sich überall, auch in ihren anderen Organisationen. Die Person kann ihn selbst wieder ändern.'**
  String get orgEditNameHint;

  /// No description provided for @orgLibrarianHint.
  ///
  /// In de, this message translates to:
  /// **'Die Songpflege erstellt, bearbeitet und löscht die Songs der Organisation.'**
  String get orgLibrarianHint;

  /// No description provided for @bandPlannerHint.
  ///
  /// In de, this message translates to:
  /// **'Die Setplanung stellt die Sets der Band zusammen.'**
  String get bandPlannerHint;

  /// No description provided for @inviteBandHint.
  ///
  /// In de, this message translates to:
  /// **'Erstellt einen Link, der 7 Tage gilt. Wer ihn öffnet, kommt als Mitglied in die Organisation und in diese Band. Unter Mitglieder kannst du die Rolle in der Band danach ändern.'**
  String get inviteBandHint;

  /// No description provided for @joinQuestionBand.
  ///
  /// In de, this message translates to:
  /// **'{band} ({org}) beitreten?'**
  String joinQuestionBand(String band, String org);

  /// No description provided for @joinExplanationBand.
  ///
  /// In de, this message translates to:
  /// **'Du wirst Mitglied der Organisation und der Band und siehst ihre Songs und Sets.'**
  String get joinExplanationBand;

  /// No description provided for @bandRemoveMember.
  ///
  /// In de, this message translates to:
  /// **'Aus der Band entfernen'**
  String get bandRemoveMember;

  /// No description provided for @bandRemoveTitle.
  ///
  /// In de, this message translates to:
  /// **'{name} entfernen?'**
  String bandRemoveTitle(String name);

  /// No description provided for @bandRemoveMessage.
  ///
  /// In de, this message translates to:
  /// **'{name} sieht die Songs und Sets der Band danach nicht mehr.'**
  String bandRemoveMessage(String name);

  /// No description provided for @bandLeave.
  ///
  /// In de, this message translates to:
  /// **'Band verlassen'**
  String get bandLeave;

  /// No description provided for @bandLeaveTitle.
  ///
  /// In de, this message translates to:
  /// **'{band} verlassen?'**
  String bandLeaveTitle(String band);

  /// No description provided for @bandLeaveMessage.
  ///
  /// In de, this message translates to:
  /// **'Du siehst die Songs und Sets der Band danach nicht mehr. Ein Admin kann dich wieder einladen.'**
  String get bandLeaveMessage;

  /// No description provided for @bandRefresh.
  ///
  /// In de, this message translates to:
  /// **'Aktualisieren'**
  String get bandRefresh;

  /// No description provided for @bandErrorLastAdmin.
  ///
  /// In de, this message translates to:
  /// **'Eine Band braucht mindestens einen Admin.'**
  String get bandErrorLastAdmin;

  /// No description provided for @bandErrorNotAllowed.
  ///
  /// In de, this message translates to:
  /// **'Dazu fehlt die Berechtigung, oder die Band gibt es nicht mehr.'**
  String get bandErrorNotAllowed;

  /// No description provided for @accountErrorSignedOut.
  ///
  /// In de, this message translates to:
  /// **'Bitte melde dich an.'**
  String get accountErrorSignedOut;

  /// No description provided for @setDuplicate.
  ///
  /// In de, this message translates to:
  /// **'Duplizieren'**
  String get setDuplicate;

  /// No description provided for @setCopyName.
  ///
  /// In de, this message translates to:
  /// **'{name} (Kopie)'**
  String setCopyName(String name);

  /// No description provided for @copyToBand.
  ///
  /// In de, this message translates to:
  /// **'In Band kopieren'**
  String get copyToBand;

  /// No description provided for @copyToBandTitle.
  ///
  /// In de, this message translates to:
  /// **'In welche Band kopieren?'**
  String get copyToBandTitle;

  /// No description provided for @copyToBandNoTarget.
  ///
  /// In de, this message translates to:
  /// **'Es gibt keine andere Band, in die du kopieren darfst.'**
  String get copyToBandNoTarget;

  /// No description provided for @copiedSongs.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song nach {band} kopiert} other{{count} Songs nach {band} kopiert}}'**
  String copiedSongs(int count, String band);

  /// No description provided for @copiedSet.
  ///
  /// In de, this message translates to:
  /// **'Set nach {band} kopiert'**
  String copiedSet(String band);

  /// No description provided for @songsSelected.
  ///
  /// In de, this message translates to:
  /// **'{count} ausgewählt'**
  String songsSelected(int count);

  /// No description provided for @selectAll.
  ///
  /// In de, this message translates to:
  /// **'Alle auswählen'**
  String get selectAll;

  /// No description provided for @selectMode.
  ///
  /// In de, this message translates to:
  /// **'Auswählen'**
  String get selectMode;

  /// No description provided for @deleteSelected.
  ///
  /// In de, this message translates to:
  /// **'Ausgewählte löschen'**
  String get deleteSelected;

  /// No description provided for @deleteSongsTitle.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song löschen?} other{{count} Songs löschen?}}'**
  String deleteSongsTitle(int count);

  /// No description provided for @deleteSongsMessage.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Der ausgewählte Song wird gelöscht und aus allen Sets entfernt.} other{Die {count} ausgewählten Songs werden gelöscht und aus allen Sets entfernt.}} Im Papierkorb kannst du sie wiederherstellen.'**
  String deleteSongsMessage(int count);

  /// No description provided for @songsDeleted.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song gelöscht} other{{count} Songs gelöscht}}'**
  String songsDeleted(int count);

  /// No description provided for @bandRoleOrgAdmin.
  ///
  /// In de, this message translates to:
  /// **'Admin der Organisation'**
  String get bandRoleOrgAdmin;

  /// No description provided for @bandOrganization.
  ///
  /// In de, this message translates to:
  /// **'Organisation'**
  String get bandOrganization;

  /// No description provided for @bandNewOrganization.
  ///
  /// In de, this message translates to:
  /// **'Neue Organisation'**
  String get bandNewOrganization;

  /// No description provided for @bandNewHint.
  ///
  /// In de, this message translates to:
  /// **'Die Bands einer Organisation teilen ihre Songs.'**
  String get bandNewHint;

  /// No description provided for @bandAddMember.
  ///
  /// In de, this message translates to:
  /// **'Mitglied hinzufügen'**
  String get bandAddMember;

  /// No description provided for @bandAddMemberHint.
  ///
  /// In de, this message translates to:
  /// **'Jemand, der schon in der Organisation ist, kommt in diese Band.'**
  String get bandAddMemberHint;

  /// No description provided for @bandAddMemberTitle.
  ///
  /// In de, this message translates to:
  /// **'Wen hinzufügen?'**
  String get bandAddMemberTitle;

  /// No description provided for @bandAddMemberNone.
  ///
  /// In de, this message translates to:
  /// **'Alle Personen der Organisation sind schon in dieser Band.'**
  String get bandAddMemberNone;

  /// No description provided for @bandOrgAdminHint.
  ///
  /// In de, this message translates to:
  /// **'Du verwaltest diese Band als Admin der Organisation.'**
  String get bandOrgAdminHint;

  /// No description provided for @bandErrorNotOrgMember.
  ///
  /// In de, this message translates to:
  /// **'Diese Person gehört nicht zur Organisation.'**
  String get bandErrorNotOrgMember;

  /// No description provided for @orgName.
  ///
  /// In de, this message translates to:
  /// **'Name der Organisation'**
  String get orgName;

  /// No description provided for @orgPeople.
  ///
  /// In de, this message translates to:
  /// **'Personen'**
  String get orgPeople;

  /// No description provided for @orgBands.
  ///
  /// In de, this message translates to:
  /// **'Bands'**
  String get orgBands;

  /// No description provided for @orgRemove.
  ///
  /// In de, this message translates to:
  /// **'Aus der Organisation entfernen'**
  String get orgRemove;

  /// No description provided for @orgRemoveTitle.
  ///
  /// In de, this message translates to:
  /// **'{name} entfernen?'**
  String orgRemoveTitle(String name);

  /// No description provided for @orgRemoveMessage.
  ///
  /// In de, this message translates to:
  /// **'{name} verlässt damit auch alle Bands der Organisation und sieht ihre Songs nicht mehr.'**
  String orgRemoveMessage(String name);

  /// No description provided for @orgLeave.
  ///
  /// In de, this message translates to:
  /// **'Organisation verlassen'**
  String get orgLeave;

  /// No description provided for @orgLeaveTitle.
  ///
  /// In de, this message translates to:
  /// **'{org} verlassen?'**
  String orgLeaveTitle(String org);

  /// No description provided for @orgLeaveMessage.
  ///
  /// In de, this message translates to:
  /// **'Du verlässt damit auch alle ihre Bands und siehst ihre Songs nicht mehr.'**
  String get orgLeaveMessage;

  /// No description provided for @orgSongsShared.
  ///
  /// In de, this message translates to:
  /// **'Alle Bands der Organisation teilen dieselben Songs.'**
  String get orgSongsShared;

  /// No description provided for @copyToLibrary.
  ///
  /// In de, this message translates to:
  /// **'In Songbibliothek kopieren'**
  String get copyToLibrary;

  /// No description provided for @copyToLibraryNoTarget.
  ///
  /// In de, this message translates to:
  /// **'Es gibt keine andere Songbibliothek, in die du kopieren darfst.'**
  String get copyToLibraryNoTarget;

  /// No description provided for @copyToLibraryTitle.
  ///
  /// In de, this message translates to:
  /// **'In welche Songbibliothek kopieren?'**
  String get copyToLibraryTitle;

  /// No description provided for @inviteShort.
  ///
  /// In de, this message translates to:
  /// **'Einladen'**
  String get inviteShort;

  /// No description provided for @contactNewShort.
  ///
  /// In de, this message translates to:
  /// **'Neue Person'**
  String get contactNewShort;

  /// No description provided for @invitesOpen.
  ///
  /// In de, this message translates to:
  /// **'Offene Einladungslinks ({count})'**
  String invitesOpen(int count);

  /// No description provided for @inviteCreateHint.
  ///
  /// In de, this message translates to:
  /// **'Erstellt einen Link, der 7 Tage gilt. Wer ihn öffnet, kommt als Mitglied in die Organisation, aber noch in keine Band. Füge die Person danach einer Band hinzu; unter Personen kannst du ihre Rolle ändern.'**
  String get inviteCreateHint;

  /// No description provided for @inviteLinkTitle.
  ///
  /// In de, this message translates to:
  /// **'Einladungslink'**
  String get inviteLinkTitle;

  /// No description provided for @inviteLinkHint.
  ///
  /// In de, this message translates to:
  /// **'Teile den Link, z. B. im Gruppenchat, oder lass den QR-Code scannen. Gültig bis {date}. Du kannst ihn in der Liste der Einladungslinks wieder anzeigen.'**
  String inviteLinkHint(String date);

  /// No description provided for @inviteCopy.
  ///
  /// In de, this message translates to:
  /// **'Link kopieren'**
  String get inviteCopy;

  /// No description provided for @inviteCopied.
  ///
  /// In de, this message translates to:
  /// **'Link kopiert'**
  String get inviteCopied;

  /// No description provided for @inviteDates.
  ///
  /// In de, this message translates to:
  /// **'Erstellt am {created}, gültig bis {expires}'**
  String inviteDates(String created, String expires);

  /// No description provided for @inviteOrganizationOnly.
  ///
  /// In de, this message translates to:
  /// **'Nur Organisation'**
  String get inviteOrganizationOnly;

  /// No description provided for @inviteShow.
  ///
  /// In de, this message translates to:
  /// **'Link anzeigen'**
  String get inviteShow;

  /// No description provided for @inviteJoined.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Noch niemand beigetreten} =1{Beigetreten: {names}} other{{count} beigetreten: {names}}}'**
  String inviteJoined(int count, String names);

  /// No description provided for @inviteRevoke.
  ///
  /// In de, this message translates to:
  /// **'Widerrufen'**
  String get inviteRevoke;

  /// No description provided for @inviteRevokeTitle.
  ///
  /// In de, this message translates to:
  /// **'Link widerrufen?'**
  String get inviteRevokeTitle;

  /// No description provided for @inviteRevokeMessage.
  ///
  /// In de, this message translates to:
  /// **'Der Link funktioniert danach nicht mehr. Wer schon beigetreten ist, bleibt Mitglied.'**
  String get inviteRevokeMessage;

  /// No description provided for @inviteAskAdmin.
  ///
  /// In de, this message translates to:
  /// **'Für eine Einladung wende dich an einen Admin der Organisation oder an die Leitung einer Band.'**
  String get inviteAskAdmin;

  /// No description provided for @inviteErrorUnknown.
  ///
  /// In de, this message translates to:
  /// **'Diese Einladung gibt es nicht. Prüfe den Link.'**
  String get inviteErrorUnknown;

  /// No description provided for @inviteErrorExpired.
  ///
  /// In de, this message translates to:
  /// **'Diese Einladung ist abgelaufen. Bitte um einen neuen Link.'**
  String get inviteErrorExpired;

  /// No description provided for @inviteErrorRevoked.
  ///
  /// In de, this message translates to:
  /// **'Diese Einladung wurde widerrufen. Bitte um einen neuen Link.'**
  String get inviteErrorRevoked;

  /// No description provided for @joinTitle.
  ///
  /// In de, this message translates to:
  /// **'Beitreten'**
  String get joinTitle;

  /// No description provided for @joinHint.
  ///
  /// In de, this message translates to:
  /// **'Füge den Einladungslink ein, den du erhalten hast.'**
  String get joinHint;

  /// No description provided for @joinLink.
  ///
  /// In de, this message translates to:
  /// **'Einladungslink'**
  String get joinLink;

  /// No description provided for @joinContinue.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get joinContinue;

  /// No description provided for @joinInvalidLink.
  ///
  /// In de, this message translates to:
  /// **'Das ist kein gültiger Einladungslink.'**
  String get joinInvalidLink;

  /// No description provided for @joinScan.
  ///
  /// In de, this message translates to:
  /// **'QR-Code scannen'**
  String get joinScan;

  /// No description provided for @joinScanHint.
  ///
  /// In de, this message translates to:
  /// **'Richte die Kamera auf den QR-Code der Einladung'**
  String get joinScanHint;

  /// No description provided for @scannerClose.
  ///
  /// In de, this message translates to:
  /// **'Scanner schliessen'**
  String get scannerClose;

  /// No description provided for @scannerTorchOn.
  ///
  /// In de, this message translates to:
  /// **'Licht einschalten'**
  String get scannerTorchOn;

  /// No description provided for @scannerTorchOff.
  ///
  /// In de, this message translates to:
  /// **'Licht ausschalten'**
  String get scannerTorchOff;

  /// No description provided for @scannerSwitchCamera.
  ///
  /// In de, this message translates to:
  /// **'Kamera wechseln'**
  String get scannerSwitchCamera;

  /// No description provided for @scannerPickImage.
  ///
  /// In de, this message translates to:
  /// **'Code aus einem Foto lesen'**
  String get scannerPickImage;

  /// No description provided for @scannerStarting.
  ///
  /// In de, this message translates to:
  /// **'Kamera wird gestartet …'**
  String get scannerStarting;

  /// No description provided for @scannerPermissionTitle.
  ///
  /// In de, this message translates to:
  /// **'Kein Zugriff auf die Kamera'**
  String get scannerPermissionTitle;

  /// No description provided for @scannerPermissionMessage.
  ///
  /// In de, this message translates to:
  /// **'Erlaube setDING in den Einstellungen den Zugriff auf die Kamera, um QR-Codes zu scannen.'**
  String get scannerPermissionMessage;

  /// No description provided for @scannerUnavailableTitle.
  ///
  /// In de, this message translates to:
  /// **'Die Kamera ist nicht verfügbar'**
  String get scannerUnavailableTitle;

  /// No description provided for @scannerUnavailableMessage.
  ///
  /// In de, this message translates to:
  /// **'Vielleicht verwendet sie eine andere App, oder das Gerät hat keine.'**
  String get scannerUnavailableMessage;

  /// No description provided for @scannerInUseMessage.
  ///
  /// In de, this message translates to:
  /// **'Eine andere App verwendet die Kamera. Schliesse sie und versuche es erneut.'**
  String get scannerInUseMessage;

  /// No description provided for @scannerPhotoFallback.
  ///
  /// In de, this message translates to:
  /// **'Du kannst den Code auch aus einem Foto lesen.'**
  String get scannerPhotoFallback;

  /// No description provided for @scannerOpenSettings.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen öffnen'**
  String get scannerOpenSettings;

  /// No description provided for @scannerTryAgain.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get scannerTryAgain;

  /// No description provided for @scannerChoosePhoto.
  ///
  /// In de, this message translates to:
  /// **'Foto auswählen'**
  String get scannerChoosePhoto;

  /// No description provided for @scannerNoCodeInPhoto.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Foto ist kein Code'**
  String get scannerNoCodeInPhoto;

  /// No description provided for @joinQuestion.
  ///
  /// In de, this message translates to:
  /// **'{org} beitreten?'**
  String joinQuestion(String org);

  /// No description provided for @joinExplanation.
  ///
  /// In de, this message translates to:
  /// **'Du wirst Mitglied der Organisation und siehst ihre Songs. Ein Admin kann dich danach in eine Band aufnehmen.'**
  String get joinExplanation;

  /// No description provided for @joinAlreadyMember.
  ///
  /// In de, this message translates to:
  /// **'Du bist bereits Mitglied von {org}.'**
  String joinAlreadyMember(String org);

  /// No description provided for @joinButton.
  ///
  /// In de, this message translates to:
  /// **'Beitreten'**
  String get joinButton;

  /// No description provided for @joinDone.
  ///
  /// In de, this message translates to:
  /// **'Du bist {org} beigetreten.'**
  String joinDone(String org);

  /// No description provided for @joinSignInFirst.
  ///
  /// In de, this message translates to:
  /// **'Melde dich an oder erstelle ein Konto, um beizutreten.'**
  String get joinSignInFirst;

  /// No description provided for @joinHaveAccount.
  ///
  /// In de, this message translates to:
  /// **'Ich habe schon ein Konto'**
  String get joinHaveAccount;

  /// No description provided for @inviteErrorUsed.
  ///
  /// In de, this message translates to:
  /// **'Diese Einladung wurde bereits verwendet. Bitte um einen neuen Link.'**
  String get inviteErrorUsed;

  /// No description provided for @inviteErrorNotStored.
  ///
  /// In de, this message translates to:
  /// **'Dieser Link kann nicht mehr angezeigt werden. Erstelle einen neuen.'**
  String get inviteErrorNotStored;

  /// No description provided for @accountErrorInvitationRequired.
  ///
  /// In de, this message translates to:
  /// **'Dieser Server nimmt neue Konten nur mit einem Einladungslink an.'**
  String get accountErrorInvitationRequired;

  /// No description provided for @accountErrorEmailNotVerified.
  ///
  /// In de, this message translates to:
  /// **'Bitte bestätige zuerst deine E-Mail-Adresse. Wir haben dir eine neue Mail geschickt.'**
  String get accountErrorEmailNotVerified;

  /// No description provided for @bandErrorFounderInvitationRequired.
  ///
  /// In de, this message translates to:
  /// **'Neue Organisationen brauchen eine Gründungs-Einladung vom Server-Betreiber.'**
  String get bandErrorFounderInvitationRequired;

  /// No description provided for @accountInviteOnlyHint.
  ///
  /// In de, this message translates to:
  /// **'Neue Konten brauchen auf diesem Server einen Einladungslink.'**
  String get accountInviteOnlyHint;

  /// No description provided for @accountVerifyEmail.
  ///
  /// In de, this message translates to:
  /// **'Fast geschafft: Wir haben eine Mail an {email} geschickt. Bestätige deine Adresse mit dem Link darin und melde dich dann an.'**
  String accountVerifyEmail(String email);

  /// No description provided for @accountVerifyResend.
  ///
  /// In de, this message translates to:
  /// **'Mail erneut senden'**
  String get accountVerifyResend;

  /// No description provided for @accountVerifySent.
  ///
  /// In de, this message translates to:
  /// **'Mail gesendet.'**
  String get accountVerifySent;

  /// No description provided for @joinFoundQuestion.
  ///
  /// In de, this message translates to:
  /// **'{org} gründen?'**
  String joinFoundQuestion(String org);

  /// No description provided for @joinFoundExplanation.
  ///
  /// In de, this message translates to:
  /// **'Du erstellst die Organisation und wirst ihr Admin. Danach kannst du Bands anlegen und Leute einladen.'**
  String get joinFoundExplanation;

  /// No description provided for @joinFoundButton.
  ///
  /// In de, this message translates to:
  /// **'Organisation gründen'**
  String get joinFoundButton;

  /// No description provided for @joinFoundDone.
  ///
  /// In de, this message translates to:
  /// **'Du hast {org} gegründet.'**
  String joinFoundDone(String org);

  /// No description provided for @syncTitle.
  ///
  /// In de, this message translates to:
  /// **'Synchronisation'**
  String get syncTitle;

  /// No description provided for @syncNow.
  ///
  /// In de, this message translates to:
  /// **'Jetzt synchronisieren'**
  String get syncNow;

  /// No description provided for @settingsSyncMode.
  ///
  /// In de, this message translates to:
  /// **'Synchronisieren'**
  String get settingsSyncMode;

  /// No description provided for @syncModeAutomatic.
  ///
  /// In de, this message translates to:
  /// **'Automatisch'**
  String get syncModeAutomatic;

  /// No description provided for @syncModeOnStart.
  ///
  /// In de, this message translates to:
  /// **'Beim Start'**
  String get syncModeOnStart;

  /// No description provided for @syncModeManual.
  ///
  /// In de, this message translates to:
  /// **'Manuell'**
  String get syncModeManual;

  /// No description provided for @syncModeAutomaticHint.
  ///
  /// In de, this message translates to:
  /// **'Synchronisiert beim Start, wenige Sekunden nach Änderungen, bei Änderungen auf dem Server und alle 5 Minuten.'**
  String get syncModeAutomaticHint;

  /// No description provided for @syncModeOnStartHint.
  ///
  /// In de, this message translates to:
  /// **'Synchronisiert einmal beim Start der App und nach dem Anmelden. Sonst mit «Jetzt synchronisieren».'**
  String get syncModeOnStartHint;

  /// No description provided for @syncModeManualHint.
  ///
  /// In de, this message translates to:
  /// **'Synchronisiert nur, wenn du auf «Jetzt synchronisieren» tippst.'**
  String get syncModeManualHint;

  /// No description provided for @syncRunning.
  ///
  /// In de, this message translates to:
  /// **'Synchronisiere …'**
  String get syncRunning;

  /// No description provided for @syncLast.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt synchronisiert: {time}'**
  String syncLast(String time);

  /// No description provided for @syncNever.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht synchronisiert'**
  String get syncNever;

  /// No description provided for @syncPending.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Alle Änderungen sind auf dem Server.} =1{1 Änderung ist noch nicht auf dem Server.} other{{count} Änderungen sind noch nicht auf dem Server.}}'**
  String syncPending(int count);

  /// No description provided for @syncOffline.
  ///
  /// In de, this message translates to:
  /// **'Keine Verbindung – Änderungen werden später übertragen.'**
  String get syncOffline;

  /// No description provided for @syncConflicts.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song mit Konflikt – öffne ihn, um zu entscheiden.} other{{count} Songs mit Konflikt – öffne sie, um zu entscheiden.}}'**
  String syncConflicts(int count);

  /// No description provided for @stuckTitle.
  ///
  /// In de, this message translates to:
  /// **'Nicht gesendete Änderungen'**
  String get stuckTitle;

  /// No description provided for @stuckHint.
  ///
  /// In de, this message translates to:
  /// **'Der Server konnte diese Änderungen mehrmals nicht speichern. setDING versucht es bei jeder Synchronisation wieder. Bleiben sie hier stehen, melde dich bei der Person, die den Server betreut.'**
  String get stuckHint;

  /// No description provided for @stuckKind.
  ///
  /// In de, this message translates to:
  /// **'{kind, select, song{Song} set{Set} attachment{Anhang} adjustment{Persönliche Anpassungen} annotations{Notizen} arrangement{Arrangement} report{Fehlermeldung} contact{Person ohne Konto} settings{Persönliche Einstellungen} other{Song}}'**
  String stuckKind(String kind);

  /// No description provided for @stuckAttempts.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Versuch} other{{count} Versuche}}'**
  String stuckAttempts(int count);

  /// No description provided for @stuckSendAgain.
  ///
  /// In de, this message translates to:
  /// **'Erneut senden'**
  String get stuckSendAgain;

  /// No description provided for @stuckDiscard.
  ///
  /// In de, this message translates to:
  /// **'Verwerfen'**
  String get stuckDiscard;

  /// No description provided for @stuckDiscardTitle.
  ///
  /// In de, this message translates to:
  /// **'Änderung verwerfen?'**
  String get stuckDiscardTitle;

  /// No description provided for @stuckDiscardServer.
  ///
  /// In de, this message translates to:
  /// **'«{name}»: Deine Änderung geht verloren. Du bekommst wieder, was auf dem Server ist.'**
  String stuckDiscardServer(String name);

  /// No description provided for @stuckDiscardKept.
  ///
  /// In de, this message translates to:
  /// **'«{name}» ist noch nicht auf dem Server. setDING sendet es nicht mehr; es bleibt nur auf diesem Gerät.'**
  String stuckDiscardKept(String name);

  /// No description provided for @stuckDiscardNew.
  ///
  /// In de, this message translates to:
  /// **'«{name}» ist noch nicht auf dem Server und wird von diesem Gerät gelöscht.'**
  String stuckDiscardNew(String name);

  /// No description provided for @stuckDiscarded.
  ///
  /// In de, this message translates to:
  /// **'Änderung verworfen. Die nächste Synchronisation holt den Stand des Servers.'**
  String get stuckDiscarded;

  /// No description provided for @conflictBanner.
  ///
  /// In de, this message translates to:
  /// **'Dieser Song wurde auf dem Server und auf diesem Gerät geändert.'**
  String get conflictBanner;

  /// No description provided for @conflictBannerDeleted.
  ///
  /// In de, this message translates to:
  /// **'Dieser Song wurde auf dem Server gelöscht und auf diesem Gerät geändert.'**
  String get conflictBannerDeleted;

  /// No description provided for @conflictKeepMine.
  ///
  /// In de, this message translates to:
  /// **'Meine Version behalten'**
  String get conflictKeepMine;

  /// No description provided for @conflictTakeServer.
  ///
  /// In de, this message translates to:
  /// **'Server-Version übernehmen'**
  String get conflictTakeServer;

  /// No description provided for @conflictKeepBoth.
  ///
  /// In de, this message translates to:
  /// **'Beide behalten'**
  String get conflictKeepBoth;

  /// No description provided for @conflictCompare.
  ///
  /// In de, this message translates to:
  /// **'Versionen vergleichen'**
  String get conflictCompare;

  /// No description provided for @conflictMyVersion.
  ///
  /// In de, this message translates to:
  /// **'Meine Version'**
  String get conflictMyVersion;

  /// No description provided for @conflictServerVersion.
  ///
  /// In de, this message translates to:
  /// **'Version auf dem Server'**
  String get conflictServerVersion;

  /// No description provided for @conflictChangedAt.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt geändert: {date}'**
  String conflictChangedAt(String date);

  /// No description provided for @conflictChangedBy.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt geändert von {name}'**
  String conflictChangedBy(String name);

  /// No description provided for @conflictChangedByYou.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt geändert von dir auf einem anderen Gerät'**
  String get conflictChangedByYou;

  /// No description provided for @conflictDifferences.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Unterschied} other{{count} Unterschiede}}'**
  String conflictDifferences(int count);

  /// No description provided for @conflictSameText.
  ///
  /// In de, this message translates to:
  /// **'Beide Versionen haben denselben Text.'**
  String get conflictSameText;

  /// No description provided for @conflictSameLines.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 gleiche Zeile anzeigen} other{{count} gleiche Zeilen anzeigen}}'**
  String conflictSameLines(int count);

  /// No description provided for @conflictLineChanged.
  ///
  /// In de, this message translates to:
  /// **'Geändert'**
  String get conflictLineChanged;

  /// No description provided for @conflictLineOnly.
  ///
  /// In de, this message translates to:
  /// **'Nur in dieser Version'**
  String get conflictLineOnly;

  /// No description provided for @conflictLineMissing.
  ///
  /// In de, this message translates to:
  /// **'Fehlt in dieser Version'**
  String get conflictLineMissing;

  /// No description provided for @conflictNone.
  ///
  /// In de, this message translates to:
  /// **'Dieser Song hat keinen offenen Sync-Konflikt.'**
  String get conflictNone;

  /// No description provided for @conflictKeptBoth.
  ///
  /// In de, this message translates to:
  /// **'Deine Version wurde als eigener Song gespeichert.'**
  String get conflictKeptBoth;

  /// No description provided for @accountErrorConflict.
  ///
  /// In de, this message translates to:
  /// **'Der Song wurde inzwischen auf dem Server geändert.'**
  String get accountErrorConflict;

  /// No description provided for @pdfMissing.
  ///
  /// In de, this message translates to:
  /// **'Das PDF ist noch nicht auf diesem Gerät. Es wird beim nächsten Sync geladen.'**
  String get pdfMissing;

  /// No description provided for @pdfLoadFailed.
  ///
  /// In de, this message translates to:
  /// **'Das PDF konnte nicht vom Server geladen werden. Prüfe die Verbindung und öffne den Song erneut.'**
  String get pdfLoadFailed;

  /// No description provided for @openAttachment.
  ///
  /// In de, this message translates to:
  /// **'Anzeigen'**
  String get openAttachment;

  /// No description provided for @imageMissing.
  ///
  /// In de, this message translates to:
  /// **'Das Bild ist nicht auf diesem Gerät.'**
  String get imageMissing;

  /// No description provided for @syncMissingFiles.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Anhang wird noch geladen.} other{{count} Anhänge werden noch geladen.}}'**
  String syncMissingFiles(int count);

  /// No description provided for @invalidChordProTitle.
  ///
  /// In de, this message translates to:
  /// **'ChordPro prüfen?'**
  String get invalidChordProTitle;

  /// No description provided for @invalidChordProMessage.
  ///
  /// In de, this message translates to:
  /// **'Der Song enthält Stellen, die wahrscheinlich nicht wie gewollt angezeigt werden:'**
  String get invalidChordProMessage;

  /// No description provided for @problemUnclosedDirective.
  ///
  /// In de, this message translates to:
  /// **'Zeile {line}: Eine geschweifte Klammer (Direktive) wird nicht geschlossen.'**
  String problemUnclosedDirective(int line);

  /// No description provided for @problemUnclosedChord.
  ///
  /// In de, this message translates to:
  /// **'Zeile {line}: Eine eckige Klammer (Akkord) wird nicht geschlossen.'**
  String problemUnclosedChord(int line);

  /// No description provided for @problemUnclosedEnvironment.
  ///
  /// In de, this message translates to:
  /// **'Zeile {line}: Der Block wird nie beendet und enthält den ganzen Rest des Songs.'**
  String problemUnclosedEnvironment(int line);

  /// No description provided for @problemTextAfterDirective.
  ///
  /// In de, this message translates to:
  /// **'Zeile {line}: Nach der Direktive steht noch Text; die ganze Zeile wird als Liedtext angezeigt.'**
  String problemTextAfterDirective(int line);

  /// No description provided for @problemInvalidKey.
  ///
  /// In de, this message translates to:
  /// **'Zeile {line}: Die Direktive key nennt keine Tonart; der Song hat keine Tonart zum Transponieren und für die Akkord-Ansichten.'**
  String problemInvalidKey(int line);

  /// No description provided for @problemUnknownChord.
  ///
  /// In de, this message translates to:
  /// **'Zeile {line}: Den Akkord {chord} versteht setDING nicht; Transponieren und die Akkord-Ansichten zeigen ihn unverändert. Ist er falsch geschrieben?'**
  String problemUnknownChord(int line, String chord);

  /// No description provided for @problemKeyMismatch.
  ///
  /// In de, this message translates to:
  /// **'Zeile {line}: Die Akkorde passen nicht zur Tonart {key}, sondern zu {fitting}. Wurde der Song transponiert, ohne die Direktive key anzupassen?'**
  String problemKeyMismatch(int line, String key, String fitting);

  /// No description provided for @problemKeyMismatchCapo.
  ///
  /// In de, this message translates to:
  /// **'Zeile {line}: Die Akkorde sind Griffe in {fitting} für Kapo {capo}; die Direktive key nennt aber die klingende Tonart {key}. Mit Kapo im Song nennt die Direktive key die Tonart der Griffe: {fitting}.'**
  String problemKeyMismatchCapo(int line, String key, int capo, String fitting);

  /// No description provided for @chordProProblemsTooltip.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Stelle im ChordPro wird wahrscheinlich nicht wie gewünscht angezeigt} other{{count} Stellen im ChordPro werden wahrscheinlich nicht wie gewünscht angezeigt}}'**
  String chordProProblemsTooltip(int count);

  /// No description provided for @chordProProblemsShow.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{ChordPro-Problem anzeigen} other{{count} ChordPro-Probleme anzeigen}}'**
  String chordProProblemsShow(int count);

  /// No description provided for @setChordProProblemsTooltip.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song mit ChordPro-Problemen} other{{count} Songs mit ChordPro-Problemen}}'**
  String setChordProProblemsTooltip(int count);

  /// No description provided for @importProblemsTitle.
  ///
  /// In de, this message translates to:
  /// **'Import prüfen'**
  String get importProblemsTitle;

  /// No description provided for @importProblemsMessage.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 importierter Song enthält Stellen} other{{count} importierte Songs enthalten Stellen}}, die wahrscheinlich nicht wie gewünscht angezeigt werden:'**
  String importProblemsMessage(int count);

  /// No description provided for @importProblemItem.
  ///
  /// In de, this message translates to:
  /// **'{title} ({count, plural, =1{1 Stelle} other{{count} Stellen}})'**
  String importProblemItem(String title, int count);

  /// No description provided for @importProblemsHint.
  ///
  /// In de, this message translates to:
  /// **'Die Songs sind in der Songliste markiert. Automatisch korrigiert werden nur Stellen mit eindeutiger Korrektur; den Rest im Editor beheben.'**
  String get importProblemsHint;

  /// No description provided for @songsFixed.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Kein Song korrigiert} =1{1 Song korrigiert} other{{count} Songs korrigiert}}'**
  String songsFixed(int count);

  /// No description provided for @moreProblems.
  ///
  /// In de, this message translates to:
  /// **'… und {count} weitere.'**
  String moreProblems(int count);

  /// No description provided for @saveAnyway.
  ///
  /// In de, this message translates to:
  /// **'Trotzdem speichern'**
  String get saveAnyway;

  /// No description provided for @fixProblems.
  ///
  /// In de, this message translates to:
  /// **'Automatisch korrigieren'**
  String get fixProblems;

  /// No description provided for @keepEditing.
  ///
  /// In de, this message translates to:
  /// **'Weiter bearbeiten'**
  String get keepEditing;

  /// No description provided for @webSignInHint.
  ///
  /// In de, this message translates to:
  /// **'Melde dich an, um Organisationen, Bands, Songs und Sets im Browser zu verwalten.'**
  String get webSignInHint;

  /// No description provided for @webNoBandTitle.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Band'**
  String get webNoBandTitle;

  /// No description provided for @webNoBandMessage.
  ///
  /// In de, this message translates to:
  /// **'Du bist noch in keiner Band. Erstelle eine Organisation mit einer Band oder tritt mit einem Einladungslink bei.'**
  String get webNoBandMessage;

  /// No description provided for @songDetails.
  ///
  /// In de, this message translates to:
  /// **'Songdetails'**
  String get songDetails;

  /// No description provided for @songDetailsTooltip.
  ///
  /// In de, this message translates to:
  /// **'Titel, Tonart, Tempo und mehr des Songs bearbeiten – für alle'**
  String get songDetailsTooltip;

  /// No description provided for @noKey.
  ///
  /// In de, this message translates to:
  /// **'Keine Tonart'**
  String get noKey;

  /// No description provided for @timeHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. 4/4'**
  String get timeHint;

  /// No description provided for @noSequence.
  ///
  /// In de, this message translates to:
  /// **'Kein Songablauf'**
  String get noSequence;

  /// No description provided for @sequenceChange.
  ///
  /// In de, this message translates to:
  /// **'Songablauf ändern'**
  String get sequenceChange;

  /// No description provided for @sortSongs.
  ///
  /// In de, this message translates to:
  /// **'Sortieren'**
  String get sortSongs;

  /// No description provided for @sortByTitle.
  ///
  /// In de, this message translates to:
  /// **'Titel'**
  String get sortByTitle;

  /// No description provided for @sortByArtist.
  ///
  /// In de, this message translates to:
  /// **'Interpret'**
  String get sortByArtist;

  /// No description provided for @sortByKey.
  ///
  /// In de, this message translates to:
  /// **'Tonart'**
  String get sortByKey;

  /// No description provided for @sortByBandKey.
  ///
  /// In de, this message translates to:
  /// **'Tonart der Band'**
  String get sortByBandKey;

  /// No description provided for @sortByRecent.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt bearbeitet'**
  String get sortByRecent;

  /// No description provided for @noArtist.
  ///
  /// In de, this message translates to:
  /// **'Ohne Interpret'**
  String get noArtist;

  /// No description provided for @songConflictTooltip.
  ///
  /// In de, this message translates to:
  /// **'Hier und auf dem Server geändert – zum Entscheiden den Song öffnen'**
  String get songConflictTooltip;

  /// No description provided for @pdfOnlyTooltip.
  ///
  /// In de, this message translates to:
  /// **'Nur Noten (PDF), keine Akkorde'**
  String get pdfOnlyTooltip;

  /// No description provided for @upcomingGigTooltip.
  ///
  /// In de, this message translates to:
  /// **'In «{set}» am {date}'**
  String upcomingGigTooltip(String set, String date);

  /// No description provided for @foundInLyrics.
  ///
  /// In de, this message translates to:
  /// **'Im Liedtext gefunden'**
  String get foundInLyrics;

  /// No description provided for @hiddenPartsShown.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Teil eingeblendet} other{{count} Teile eingeblendet}}: {parts}'**
  String hiddenPartsShown(int count, String parts);

  /// No description provided for @hiddenRepeatedChorus.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Chorus (wiederholt)} other{{count}× Chorus (wiederholt)}}'**
  String hiddenRepeatedChorus(int count);

  /// No description provided for @hiddenPartsShow.
  ///
  /// In de, this message translates to:
  /// **'Ausgeblendete Teile einblenden'**
  String get hiddenPartsShow;

  /// No description provided for @hiddenPartsHide.
  ///
  /// In de, this message translates to:
  /// **'Teile wieder ausblenden'**
  String get hiddenPartsHide;

  /// No description provided for @hiddenParts.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Teil ausgeblendet} other{{count} Teile ausgeblendet}}: {parts}'**
  String hiddenParts(int count, String parts);

  /// No description provided for @setsUpcoming.
  ///
  /// In de, this message translates to:
  /// **'Bevorstehend'**
  String get setsUpcoming;

  /// No description provided for @setsUndated.
  ///
  /// In de, this message translates to:
  /// **'Ohne Datum'**
  String get setsUndated;

  /// No description provided for @setsPast.
  ///
  /// In de, this message translates to:
  /// **'Vergangen ({count})'**
  String setsPast(int count);

  /// No description provided for @showPastSets.
  ///
  /// In de, this message translates to:
  /// **'Vergangene Sets anzeigen'**
  String get showPastSets;

  /// No description provided for @hidePastSets.
  ///
  /// In de, this message translates to:
  /// **'Vergangene Sets ausblenden'**
  String get hidePastSets;

  /// No description provided for @nextGig.
  ///
  /// In de, this message translates to:
  /// **'Nächster Auftritt'**
  String get nextGig;

  /// No description provided for @gigInDays.
  ///
  /// In de, this message translates to:
  /// **'{days, plural, =0{Heute} =1{Morgen} other{In {days} Tagen}}'**
  String gigInDays(int days);

  /// No description provided for @undo.
  ///
  /// In de, this message translates to:
  /// **'Rückgängig'**
  String get undo;

  /// No description provided for @songDeleted.
  ///
  /// In de, this message translates to:
  /// **'«{title}» gelöscht'**
  String songDeleted(String title);

  /// No description provided for @setDeleted.
  ///
  /// In de, this message translates to:
  /// **'Set «{name}» gelöscht'**
  String setDeleted(String name);

  /// No description provided for @attachmentDeleted.
  ///
  /// In de, this message translates to:
  /// **'Anhang «{name}» gelöscht'**
  String attachmentDeleted(String name);

  /// No description provided for @setItemRemoved.
  ///
  /// In de, this message translates to:
  /// **'«{title}» aus dem Set entfernt'**
  String setItemRemoved(String title);

  /// No description provided for @settingsGroupPersonal.
  ///
  /// In de, this message translates to:
  /// **'Persönlich – auf allen deinen Geräten'**
  String get settingsGroupPersonal;

  /// No description provided for @settingsGroupDevice.
  ///
  /// In de, this message translates to:
  /// **'Dieses Gerät'**
  String get settingsGroupDevice;

  /// No description provided for @settingsGroupAccount.
  ///
  /// In de, this message translates to:
  /// **'Konto & Organisation'**
  String get settingsGroupAccount;

  /// No description provided for @settingsScopePersonalHint.
  ///
  /// In de, this message translates to:
  /// **'Diese Einstellungen gehören zu deinem Konto und gelten auf allen Geräten, auf denen du angemeldet bist.'**
  String get settingsScopePersonalHint;

  /// No description provided for @settingsScopePersonalSignedOutHint.
  ///
  /// In de, this message translates to:
  /// **'Abgemeldet gelten diese Einstellungen nur auf diesem Gerät. Nach dem Anmelden werden sie mit deinem Konto synchronisiert.'**
  String get settingsScopePersonalSignedOutHint;

  /// No description provided for @settingsScopeDeviceHint.
  ///
  /// In de, this message translates to:
  /// **'Diese Einstellungen gelten nur auf diesem Gerät und werden nicht synchronisiert.'**
  String get settingsScopeDeviceHint;

  /// No description provided for @settingsTakenOver.
  ///
  /// In de, this message translates to:
  /// **'Die Einstellungen deines Kontos wurden übernommen.'**
  String get settingsTakenOver;

  /// No description provided for @annotationsDraw.
  ///
  /// In de, this message translates to:
  /// **'Freihand-Notizen zeichnen'**
  String get annotationsDraw;

  /// No description provided for @annotationsShow.
  ///
  /// In de, this message translates to:
  /// **'Notizen anzeigen'**
  String get annotationsShow;

  /// No description provided for @annotationsHide.
  ///
  /// In de, this message translates to:
  /// **'Notizen ausblenden'**
  String get annotationsHide;

  /// No description provided for @annotationPen.
  ///
  /// In de, this message translates to:
  /// **'Stift'**
  String get annotationPen;

  /// No description provided for @annotationHighlighter.
  ///
  /// In de, this message translates to:
  /// **'Leuchtstift'**
  String get annotationHighlighter;

  /// No description provided for @annotationText.
  ///
  /// In de, this message translates to:
  /// **'Text'**
  String get annotationText;

  /// No description provided for @annotationTextHint.
  ///
  /// In de, this message translates to:
  /// **'Text eingeben'**
  String get annotationTextHint;

  /// No description provided for @annotationEraser.
  ///
  /// In de, this message translates to:
  /// **'Radierer (ganzer Strich)'**
  String get annotationEraser;

  /// No description provided for @annotationPartialEraser.
  ///
  /// In de, this message translates to:
  /// **'Radierer (Teil eines Strichs)'**
  String get annotationPartialEraser;

  /// No description provided for @annotationLasso.
  ///
  /// In de, this message translates to:
  /// **'Auswählen (Lasso)'**
  String get annotationLasso;

  /// No description provided for @annotationStamps.
  ///
  /// In de, this message translates to:
  /// **'Stempel'**
  String get annotationStamps;

  /// No description provided for @annotationStampsMusic.
  ///
  /// In de, this message translates to:
  /// **'Musikzeichen'**
  String get annotationStampsMusic;

  /// No description provided for @annotationStampsRepeats.
  ///
  /// In de, this message translates to:
  /// **'Wiederholungen'**
  String get annotationStampsRepeats;

  /// No description provided for @annotationStampsCues.
  ///
  /// In de, this message translates to:
  /// **'Hinweise'**
  String get annotationStampsCues;

  /// No description provided for @annotationColor.
  ///
  /// In de, this message translates to:
  /// **'Farbe {number}'**
  String annotationColor(Object number);

  /// No description provided for @annotationSize.
  ///
  /// In de, this message translates to:
  /// **'Strichbreite'**
  String get annotationSize;

  /// No description provided for @annotationColorPicker.
  ///
  /// In de, this message translates to:
  /// **'Farbe'**
  String get annotationColorPicker;

  /// No description provided for @annotationSizeFine.
  ///
  /// In de, this message translates to:
  /// **'Fein'**
  String get annotationSizeFine;

  /// No description provided for @annotationSizeMedium.
  ///
  /// In de, this message translates to:
  /// **'Mittel'**
  String get annotationSizeMedium;

  /// No description provided for @annotationSizeBold.
  ///
  /// In de, this message translates to:
  /// **'Fett'**
  String get annotationSizeBold;

  /// No description provided for @annotationSmaller.
  ///
  /// In de, this message translates to:
  /// **'Kleiner'**
  String get annotationSmaller;

  /// No description provided for @annotationLarger.
  ///
  /// In de, this message translates to:
  /// **'Grösser'**
  String get annotationLarger;

  /// No description provided for @annotationDeleteSelection.
  ///
  /// In de, this message translates to:
  /// **'Auswahl löschen'**
  String get annotationDeleteSelection;

  /// No description provided for @annotationUndo.
  ///
  /// In de, this message translates to:
  /// **'Rückgängig'**
  String get annotationUndo;

  /// No description provided for @annotationRedo.
  ///
  /// In de, this message translates to:
  /// **'Wiederholen'**
  String get annotationRedo;

  /// Drawing toolbar (ADR-0032): back to the whole page after zooming in with two fingers (#1790).
  ///
  /// In de, this message translates to:
  /// **'Ganze Seite'**
  String get annotationZoomReset;

  /// No description provided for @annotationMore.
  ///
  /// In de, this message translates to:
  /// **'Mehr'**
  String get annotationMore;

  /// No description provided for @annotationDrawWithFinger.
  ///
  /// In de, this message translates to:
  /// **'Mit dem Finger zeichnen'**
  String get annotationDrawWithFinger;

  /// No description provided for @annotationDone.
  ///
  /// In de, this message translates to:
  /// **'Fertig'**
  String get annotationDone;

  /// No description provided for @annotationsDeleteAll.
  ///
  /// In de, this message translates to:
  /// **'Alle Notizen dieses Songs löschen'**
  String get annotationsDeleteAll;

  /// No description provided for @annotationsDeleted.
  ///
  /// In de, this message translates to:
  /// **'Notizen gelöscht'**
  String get annotationsDeleted;

  /// No description provided for @annotationsOtherLayout.
  ///
  /// In de, this message translates to:
  /// **'Für eine andere Ansicht gezeichnet'**
  String get annotationsOtherLayout;

  /// No description provided for @annotationsOtherLayoutLandscape.
  ///
  /// In de, this message translates to:
  /// **'Im Querformat gezeichnet'**
  String get annotationsOtherLayoutLandscape;

  /// No description provided for @annotationsOtherLayoutPortrait.
  ///
  /// In de, this message translates to:
  /// **'Im Hochformat gezeichnet'**
  String get annotationsOtherLayoutPortrait;

  /// No description provided for @annotationsOrphaned.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Notiz ohne ihre Zeile} other{{count} Notizen ohne ihre Zeile}}'**
  String annotationsOrphaned(num count);

  /// No description provided for @annotationsFull.
  ///
  /// In de, this message translates to:
  /// **'Notizen voll: zum Weiterzeichnen etwas löschen'**
  String get annotationsFull;

  /// No description provided for @annotationsNearlyFull.
  ///
  /// In de, this message translates to:
  /// **'Notizen zu {percent} % voll'**
  String annotationsNearlyFull(int percent);

  /// No description provided for @annotationsPanelTitle.
  ///
  /// In de, this message translates to:
  /// **'Freihand-Notizen'**
  String get annotationsPanelTitle;

  /// No description provided for @annotationsPanelShow.
  ///
  /// In de, this message translates to:
  /// **'Meine Notizen anzeigen'**
  String get annotationsPanelShow;

  /// No description provided for @annotationsCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Noch keine: im Live-Modus zeichnen} =1{1 Notiz} other{{count} Notizen}}'**
  String annotationsCount(num count);

  /// No description provided for @settingsShowAnnotations.
  ///
  /// In de, this message translates to:
  /// **'Freihand-Notizen anzeigen'**
  String get settingsShowAnnotations;

  /// No description provided for @settingsShowAnnotationsHint.
  ///
  /// In de, this message translates to:
  /// **'Deine eigenen Zeichnungen auf Songs und Noten'**
  String get settingsShowAnnotationsHint;

  /// No description provided for @settingsRepeatedChorusOnce.
  ///
  /// In de, this message translates to:
  /// **'Ausgeschriebenen Chorus nur einmal zeigen'**
  String get settingsRepeatedChorusOnce;

  /// No description provided for @settingsRepeatedChorusOnceHint.
  ///
  /// In de, this message translates to:
  /// **'Ein Chorus, der später gleich nochmals ausgeschrieben ist, wird weggelassen'**
  String get settingsRepeatedChorusOnceHint;

  /// No description provided for @settingsShowOutsideSequence.
  ///
  /// In de, this message translates to:
  /// **'Teile ausserhalb des Ablaufs anzeigen'**
  String get settingsShowOutsideSequence;

  /// No description provided for @settingsShowOutsideSequenceHint.
  ///
  /// In de, this message translates to:
  /// **'Im Live-Modus abgeschwächt statt ausgeblendet'**
  String get settingsShowOutsideSequenceHint;

  /// No description provided for @settingsAnnotationFinger.
  ///
  /// In de, this message translates to:
  /// **'Notizen mit dem Finger zeichnen'**
  String get settingsAnnotationFinger;

  /// No description provided for @settingsAnnotationFingerHint.
  ///
  /// In de, this message translates to:
  /// **'Für Geräte ohne Stift; sonst blättern die Finger weiter'**
  String get settingsAnnotationFingerHint;

  /// No description provided for @settingsSpaceStartsBeat.
  ///
  /// In de, this message translates to:
  /// **'Leertaste startet den Takt'**
  String get settingsSpaceStartsBeat;

  /// No description provided for @settingsSpaceStartsBeatHint.
  ///
  /// In de, this message translates to:
  /// **'Die Leertaste startet und stoppt Takt und Klick wie Enter, statt vorwärts zu blättern'**
  String get settingsSpaceStartsBeatHint;

  /// No description provided for @stampFermata.
  ///
  /// In de, this message translates to:
  /// **'Fermate'**
  String get stampFermata;

  /// No description provided for @stampBreath.
  ///
  /// In de, this message translates to:
  /// **'Atemzeichen'**
  String get stampBreath;

  /// No description provided for @stampCrescendo.
  ///
  /// In de, this message translates to:
  /// **'Crescendo'**
  String get stampCrescendo;

  /// No description provided for @stampDecrescendo.
  ///
  /// In de, this message translates to:
  /// **'Decrescendo'**
  String get stampDecrescendo;

  /// No description provided for @stampRitardando.
  ///
  /// In de, this message translates to:
  /// **'Ritardando'**
  String get stampRitardando;

  /// No description provided for @stampAccent.
  ///
  /// In de, this message translates to:
  /// **'Akzent'**
  String get stampAccent;

  /// No description provided for @stampRepeat.
  ///
  /// In de, this message translates to:
  /// **'{times}× spielen'**
  String stampRepeat(Object times);

  /// No description provided for @stampRepeatStart.
  ///
  /// In de, this message translates to:
  /// **'Wiederholung Anfang'**
  String get stampRepeatStart;

  /// No description provided for @stampRepeatEnd.
  ///
  /// In de, this message translates to:
  /// **'Wiederholung Ende'**
  String get stampRepeatEnd;

  /// No description provided for @stampCoda.
  ///
  /// In de, this message translates to:
  /// **'Coda'**
  String get stampCoda;

  /// No description provided for @stampSegno.
  ///
  /// In de, this message translates to:
  /// **'Segno'**
  String get stampSegno;

  /// No description provided for @stampGlasses.
  ///
  /// In de, this message translates to:
  /// **'Aufpassen'**
  String get stampGlasses;

  /// No description provided for @stampStop.
  ///
  /// In de, this message translates to:
  /// **'Stopp'**
  String get stampStop;

  /// No description provided for @stampEye.
  ///
  /// In de, this message translates to:
  /// **'Hinschauen'**
  String get stampEye;

  /// No description provided for @stampExclamation.
  ///
  /// In de, this message translates to:
  /// **'Wichtig'**
  String get stampExclamation;

  /// No description provided for @stampStar.
  ///
  /// In de, this message translates to:
  /// **'Stern'**
  String get stampStar;

  /// No description provided for @settingsSectionBands.
  ///
  /// In de, this message translates to:
  /// **'Organisation & Bands'**
  String get settingsSectionBands;

  /// No description provided for @settingsCategoryBandsHint.
  ///
  /// In de, this message translates to:
  /// **'Organisationen, Bands, Mitglieder und Einladungen'**
  String get settingsCategoryBandsHint;

  /// No description provided for @settingsBandsJoinHint.
  ///
  /// In de, this message translates to:
  /// **'Mit einem Einladungslink einer Organisation oder Band beitreten.'**
  String get settingsBandsJoinHint;

  /// No description provided for @orgRequestTitle.
  ///
  /// In de, this message translates to:
  /// **'Organisation anfragen'**
  String get orgRequestTitle;

  /// No description provided for @orgRequestHint.
  ///
  /// In de, this message translates to:
  /// **'Den Betreiber dieses Servers um eine eigene Organisation bitten.'**
  String get orgRequestHint;

  /// No description provided for @orgRequestIntro.
  ///
  /// In de, this message translates to:
  /// **'Neue Organisationen richtet der Betreiber dieses Servers ein. Die App öffnet eine Mail an {address}; gesendet wird sie von deinem Mailprogramm. Mit der Einladung, die du zurückbekommst, wirst du Admin der Organisation.'**
  String orgRequestIntro(Object address);

  /// No description provided for @orgRequestName.
  ///
  /// In de, this message translates to:
  /// **'Name der Organisation'**
  String get orgRequestName;

  /// No description provided for @orgRequestNote.
  ///
  /// In de, this message translates to:
  /// **'Bemerkung (freiwillig)'**
  String get orgRequestNote;

  /// No description provided for @orgRequestWriteMail.
  ///
  /// In de, this message translates to:
  /// **'Mail schreiben'**
  String get orgRequestWriteMail;

  /// No description provided for @orgRequestMailSubject.
  ///
  /// In de, this message translates to:
  /// **'setDING: neue Organisation «{name}»'**
  String orgRequestMailSubject(Object name);

  /// No description provided for @orgRequestMailIntro.
  ///
  /// In de, this message translates to:
  /// **'Ich möchte auf diesem setDING-Server eine eigene Organisation einrichten.'**
  String get orgRequestMailIntro;

  /// No description provided for @orgRequestMailNote.
  ///
  /// In de, this message translates to:
  /// **'Bemerkung'**
  String get orgRequestMailNote;

  /// No description provided for @orgRequestMailFrom.
  ///
  /// In de, this message translates to:
  /// **'Angefragt von'**
  String get orgRequestMailFrom;

  /// No description provided for @orgRequestNoMailApp.
  ///
  /// In de, this message translates to:
  /// **'Kein Mailprogramm gefunden. Der Text ist kopiert: Schick ihn an {address}.'**
  String orgRequestNoMailApp(Object address);

  /// No description provided for @orgRequestServerIntro.
  ///
  /// In de, this message translates to:
  /// **'Der Betreiber dieses Servers entscheidet über deine Anfrage. Die Antwort bekommst du per Mail.'**
  String get orgRequestServerIntro;

  /// No description provided for @orgRequestSend.
  ///
  /// In de, this message translates to:
  /// **'Anfrage senden'**
  String get orgRequestSend;

  /// No description provided for @orgRequestSent.
  ///
  /// In de, this message translates to:
  /// **'Anfrage gesendet. Die Antwort kommt per Mail.'**
  String get orgRequestSent;

  /// No description provided for @orgRequestPerson.
  ///
  /// In de, this message translates to:
  /// **'Dein Name'**
  String get orgRequestPerson;

  /// No description provided for @orgRequestEmailHint.
  ///
  /// In de, this message translates to:
  /// **'An diese Adresse kommt die Antwort.'**
  String get orgRequestEmailHint;

  /// No description provided for @orgRequestPendingTitle.
  ///
  /// In de, this message translates to:
  /// **'Anfrage: {name}'**
  String orgRequestPendingTitle(Object name);

  /// No description provided for @orgRequestPendingHint.
  ///
  /// In de, this message translates to:
  /// **'Gesendet am {date}. Die Antwort kommt per Mail.'**
  String orgRequestPendingHint(Object date);

  /// No description provided for @orgRequestWithdraw.
  ///
  /// In de, this message translates to:
  /// **'Zurückziehen'**
  String get orgRequestWithdraw;

  /// No description provided for @orgRequestWithdrawTitle.
  ///
  /// In de, this message translates to:
  /// **'Anfrage zurückziehen?'**
  String get orgRequestWithdrawTitle;

  /// No description provided for @orgRequestWithdrawMessage.
  ///
  /// In de, this message translates to:
  /// **'Deine Anfrage für «{name}» wird gelöscht. Du kannst danach eine neue stellen.'**
  String orgRequestWithdrawMessage(Object name);

  /// No description provided for @orgRequestWithdrawn.
  ///
  /// In de, this message translates to:
  /// **'Anfrage zurückgezogen'**
  String get orgRequestWithdrawn;

  /// No description provided for @orgRequestErrorPending.
  ///
  /// In de, this message translates to:
  /// **'Du hast schon eine offene Anfrage. Warte auf die Antwort oder zieh sie zurück.'**
  String get orgRequestErrorPending;

  /// No description provided for @orgRequestErrorFull.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Server sind zu viele Anfragen offen. Versuch es später nochmals.'**
  String get orgRequestErrorFull;

  /// No description provided for @orgRequestErrorNotSent.
  ///
  /// In de, this message translates to:
  /// **'Die Anfrage konnte nicht gesendet werden. Versuch es später nochmals.'**
  String get orgRequestErrorNotSent;

  /// No description provided for @settingsSectionSongDisplay.
  ///
  /// In de, this message translates to:
  /// **'Songdarstellung'**
  String get settingsSectionSongDisplay;

  /// No description provided for @settingsCategorySongDisplayHint.
  ///
  /// In de, this message translates to:
  /// **'Stile pro Abschnitt: Akkorde, Text, Überschriften, Balken'**
  String get settingsCategorySongDisplayHint;

  /// No description provided for @songDisplayPreview.
  ///
  /// In de, this message translates to:
  /// **'Vorschau'**
  String get songDisplayPreview;

  /// No description provided for @songDisplayPreset.
  ///
  /// In de, this message translates to:
  /// **'Vorlage'**
  String get songDisplayPreset;

  /// No description provided for @songDisplayPresetClassic.
  ///
  /// In de, this message translates to:
  /// **'Klassisch'**
  String get songDisplayPresetClassic;

  /// No description provided for @songDisplayPresetColorCoded.
  ///
  /// In de, this message translates to:
  /// **'Farbcodiert'**
  String get songDisplayPresetColorCoded;

  /// No description provided for @songDisplayPresetChorusFocus.
  ///
  /// In de, this message translates to:
  /// **'Chorus im Fokus'**
  String get songDisplayPresetChorusFocus;

  /// No description provided for @songDisplayPresetSinger.
  ///
  /// In de, this message translates to:
  /// **'Gesang'**
  String get songDisplayPresetSinger;

  /// No description provided for @songDisplayPresetGuitar.
  ///
  /// In de, this message translates to:
  /// **'Gitarre'**
  String get songDisplayPresetGuitar;

  /// No description provided for @songDisplayPresetMinimal.
  ///
  /// In de, this message translates to:
  /// **'Minimal'**
  String get songDisplayPresetMinimal;

  /// No description provided for @songDisplayPresetBlackWhite.
  ///
  /// In de, this message translates to:
  /// **'Schwarz/Weiss'**
  String get songDisplayPresetBlackWhite;

  /// No description provided for @songDisplayPresetCustom.
  ///
  /// In de, this message translates to:
  /// **'Eigene'**
  String get songDisplayPresetCustom;

  /// No description provided for @songDisplayDiscardTitle.
  ///
  /// In de, this message translates to:
  /// **'Eigene Stile verwerfen?'**
  String get songDisplayDiscardTitle;

  /// No description provided for @songDisplayDiscardMessage.
  ///
  /// In de, this message translates to:
  /// **'Die Vorlage «{name}» ersetzt deine angepassten Stile.'**
  String songDisplayDiscardMessage(String name);

  /// No description provided for @songDisplayDiscard.
  ///
  /// In de, this message translates to:
  /// **'Verwerfen'**
  String get songDisplayDiscard;

  /// No description provided for @songDisplayFont.
  ///
  /// In de, this message translates to:
  /// **'Schrift'**
  String get songDisplayFont;

  /// No description provided for @songDisplayFontStandard.
  ///
  /// In de, this message translates to:
  /// **'Standard'**
  String get songDisplayFontStandard;

  /// No description provided for @songDisplayFontMonospace.
  ///
  /// In de, this message translates to:
  /// **'Monospace'**
  String get songDisplayFontMonospace;

  /// No description provided for @songDisplaySection.
  ///
  /// In de, this message translates to:
  /// **'Abschnitt'**
  String get songDisplaySection;

  /// No description provided for @songDisplayTypeStandard.
  ///
  /// In de, this message translates to:
  /// **'Standard'**
  String get songDisplayTypeStandard;

  /// No description provided for @songDisplayTypeIntro.
  ///
  /// In de, this message translates to:
  /// **'Intro'**
  String get songDisplayTypeIntro;

  /// No description provided for @songDisplayTypeVerse.
  ///
  /// In de, this message translates to:
  /// **'Verse'**
  String get songDisplayTypeVerse;

  /// No description provided for @songDisplayTypePreChorus.
  ///
  /// In de, this message translates to:
  /// **'Pre-chorus'**
  String get songDisplayTypePreChorus;

  /// No description provided for @songDisplayTypeChorus.
  ///
  /// In de, this message translates to:
  /// **'Chorus'**
  String get songDisplayTypeChorus;

  /// No description provided for @songDisplayTypeBridge.
  ///
  /// In de, this message translates to:
  /// **'Bridge'**
  String get songDisplayTypeBridge;

  /// No description provided for @songDisplayTypeInterlude.
  ///
  /// In de, this message translates to:
  /// **'Interlude'**
  String get songDisplayTypeInterlude;

  /// No description provided for @songDisplayTypeOutro.
  ///
  /// In de, this message translates to:
  /// **'Outro'**
  String get songDisplayTypeOutro;

  /// No description provided for @songDisplayStandardHint.
  ///
  /// In de, this message translates to:
  /// **'Grundstil für alle Abschnitte ohne eigenen Stil und für Abschnitte, die nicht erkannt werden (z. B. Tab, Grid, eigene Namen).'**
  String get songDisplayStandardHint;

  /// No description provided for @songDisplayStyle.
  ///
  /// In de, this message translates to:
  /// **'Stil'**
  String get songDisplayStyle;

  /// No description provided for @songDisplayOwnStyle.
  ///
  /// In de, this message translates to:
  /// **'Eigener Stil'**
  String get songDisplayOwnStyle;

  /// No description provided for @songDisplayLike.
  ///
  /// In de, this message translates to:
  /// **'Wie {name}'**
  String songDisplayLike(String name);

  /// No description provided for @songDisplayInheritsHint.
  ///
  /// In de, this message translates to:
  /// **'Übernimmt alles von: {chain}. Änderungen dort wirken auch hier.'**
  String songDisplayInheritsHint(String chain);

  /// No description provided for @songDisplayChords.
  ///
  /// In de, this message translates to:
  /// **'Akkorde'**
  String get songDisplayChords;

  /// No description provided for @songDisplayLyrics.
  ///
  /// In de, this message translates to:
  /// **'Liedtext'**
  String get songDisplayLyrics;

  /// No description provided for @songDisplayHeading.
  ///
  /// In de, this message translates to:
  /// **'Überschrift'**
  String get songDisplayHeading;

  /// No description provided for @songDisplayBar.
  ///
  /// In de, this message translates to:
  /// **'Einrückungsbalken'**
  String get songDisplayBar;

  /// No description provided for @songDisplayBold.
  ///
  /// In de, this message translates to:
  /// **'Fett'**
  String get songDisplayBold;

  /// No description provided for @songDisplayItalic.
  ///
  /// In de, this message translates to:
  /// **'Kursiv'**
  String get songDisplayItalic;

  /// No description provided for @songDisplaySize.
  ///
  /// In de, this message translates to:
  /// **'Grösse'**
  String get songDisplaySize;

  /// No description provided for @songDisplayColor.
  ///
  /// In de, this message translates to:
  /// **'Farbe'**
  String get songDisplayColor;

  /// No description provided for @songDisplayShowHeading.
  ///
  /// In de, this message translates to:
  /// **'Überschrift anzeigen'**
  String get songDisplayShowHeading;

  /// No description provided for @songDisplayShowBar.
  ///
  /// In de, this message translates to:
  /// **'Balken anzeigen'**
  String get songDisplayShowBar;

  /// No description provided for @songDisplayBarWidth.
  ///
  /// In de, this message translates to:
  /// **'Breite'**
  String get songDisplayBarWidth;

  /// No description provided for @songDisplayIndent.
  ///
  /// In de, this message translates to:
  /// **'Einrückung'**
  String get songDisplayIndent;

  /// No description provided for @songDisplayTint.
  ///
  /// In de, this message translates to:
  /// **'Hintergrund tönen'**
  String get songDisplayTint;

  /// No description provided for @songDisplaySizeSmall.
  ///
  /// In de, this message translates to:
  /// **'S'**
  String get songDisplaySizeSmall;

  /// No description provided for @songDisplaySizeMedium.
  ///
  /// In de, this message translates to:
  /// **'M'**
  String get songDisplaySizeMedium;

  /// No description provided for @songDisplaySizeLarge.
  ///
  /// In de, this message translates to:
  /// **'L'**
  String get songDisplaySizeLarge;

  /// No description provided for @songDisplaySizeExtraLarge.
  ///
  /// In de, this message translates to:
  /// **'XL'**
  String get songDisplaySizeExtraLarge;

  /// No description provided for @songDisplayBarThin.
  ///
  /// In de, this message translates to:
  /// **'Dünn'**
  String get songDisplayBarThin;

  /// No description provided for @songDisplayBarMedium.
  ///
  /// In de, this message translates to:
  /// **'Mittel'**
  String get songDisplayBarMedium;

  /// No description provided for @songDisplayBarWide.
  ///
  /// In de, this message translates to:
  /// **'Breit'**
  String get songDisplayBarWide;

  /// No description provided for @songDisplayIndentNone.
  ///
  /// In de, this message translates to:
  /// **'Keine'**
  String get songDisplayIndentNone;

  /// No description provided for @songDisplayIndentNormal.
  ///
  /// In de, this message translates to:
  /// **'Normal'**
  String get songDisplayIndentNormal;

  /// No description provided for @songDisplayIndentLarge.
  ///
  /// In de, this message translates to:
  /// **'Gross'**
  String get songDisplayIndentLarge;

  /// No description provided for @songColorAuto.
  ///
  /// In de, this message translates to:
  /// **'Automatisch'**
  String get songColorAuto;

  /// No description provided for @songColorBlue.
  ///
  /// In de, this message translates to:
  /// **'Blau'**
  String get songColorBlue;

  /// No description provided for @songColorAmber.
  ///
  /// In de, this message translates to:
  /// **'Bernstein'**
  String get songColorAmber;

  /// No description provided for @songColorRed.
  ///
  /// In de, this message translates to:
  /// **'Rot'**
  String get songColorRed;

  /// No description provided for @songColorGreen.
  ///
  /// In de, this message translates to:
  /// **'Grün'**
  String get songColorGreen;

  /// No description provided for @songColorTeal.
  ///
  /// In de, this message translates to:
  /// **'Türkis'**
  String get songColorTeal;

  /// No description provided for @songColorPurple.
  ///
  /// In de, this message translates to:
  /// **'Violett'**
  String get songColorPurple;

  /// No description provided for @songColorPink.
  ///
  /// In de, this message translates to:
  /// **'Pink'**
  String get songColorPink;

  /// No description provided for @songColorGrey.
  ///
  /// In de, this message translates to:
  /// **'Grau'**
  String get songColorGrey;

  /// No description provided for @songColorBlackWhite.
  ///
  /// In de, this message translates to:
  /// **'Schwarz/Weiss'**
  String get songColorBlackWhite;

  /// No description provided for @songDisplayCustomise.
  ///
  /// In de, this message translates to:
  /// **'Darstellung anpassen'**
  String get songDisplayCustomise;

  /// No description provided for @songDisplayCustomiseHint.
  ///
  /// In de, this message translates to:
  /// **'Akkorde, Text, Überschriften, Balken und Farben'**
  String get songDisplayCustomiseHint;

  /// No description provided for @songDisplayEditorTitle.
  ///
  /// In de, this message translates to:
  /// **'Songdarstellung anpassen'**
  String get songDisplayEditorTitle;

  /// No description provided for @songDisplayDemoSong.
  ///
  /// In de, this message translates to:
  /// **'Demo-Song'**
  String get songDisplayDemoSong;

  /// No description provided for @songDisplayLibrarySong.
  ///
  /// In de, this message translates to:
  /// **'Song aus der Bibliothek …'**
  String get songDisplayLibrarySong;

  /// No description provided for @songDisplayPickSong.
  ///
  /// In de, this message translates to:
  /// **'Song für die Vorschau'**
  String get songDisplayPickSong;

  /// No description provided for @songDisplayResizePreview.
  ///
  /// In de, this message translates to:
  /// **'Vorschau grösser oder kleiner ziehen'**
  String get songDisplayResizePreview;

  /// No description provided for @appUpdateInstall.
  ///
  /// In de, this message translates to:
  /// **'Installieren'**
  String get appUpdateInstall;

  /// No description provided for @appUpdateInstallTitle.
  ///
  /// In de, this message translates to:
  /// **'setDING {version} installieren?'**
  String appUpdateInstallTitle(String version);

  /// No description provided for @appUpdateInstallBody.
  ///
  /// In de, this message translates to:
  /// **'setDING wird geschlossen, die neue Version installiert und wieder gestartet. Deine Daten bleiben auf diesem Gerät.'**
  String get appUpdateInstallBody;

  /// No description provided for @appUpdateDownloading.
  ///
  /// In de, this message translates to:
  /// **'Update wird heruntergeladen …'**
  String get appUpdateDownloading;

  /// No description provided for @appUpdateFailed.
  ///
  /// In de, this message translates to:
  /// **'Das Update konnte nicht installiert werden. Bitte versuche es später nochmals.'**
  String get appUpdateFailed;

  /// No description provided for @appUpdateNotVerified.
  ///
  /// In de, this message translates to:
  /// **'setDING {version} wurde nicht installiert: Die Signatur des Updates fehlt oder stimmt nicht.'**
  String appUpdateNotVerified(String version);

  /// The release has no file for this system yet (#2001).
  ///
  /// In de, this message translates to:
  /// **'setDING {version} ist für dieses System noch nicht bereit. Bitte versuche es später nochmals.'**
  String appUpdateNotReady(String version);

  /// No description provided for @whatsNewTitle.
  ///
  /// In de, this message translates to:
  /// **'Was ist neu'**
  String get whatsNewTitle;

  /// No description provided for @whatsNewAvailable.
  ///
  /// In de, this message translates to:
  /// **'Neu in setDING {version}'**
  String whatsNewAvailable(String version);

  /// No description provided for @whatsNewShow.
  ///
  /// In de, this message translates to:
  /// **'Anzeigen'**
  String get whatsNewShow;

  /// No description provided for @whatsNewVersion.
  ///
  /// In de, this message translates to:
  /// **'Version {version}'**
  String whatsNewVersion(String version);

  /// No description provided for @whatsNewAllChanges.
  ///
  /// In de, this message translates to:
  /// **'Alle Änderungen'**
  String get whatsNewAllChanges;

  /// No description provided for @midiTestTitle.
  ///
  /// In de, this message translates to:
  /// **'MIDI-Test (Prototyp)'**
  String get midiTestTitle;

  /// No description provided for @midiTestTileHint.
  ///
  /// In de, this message translates to:
  /// **'Einen Programmwechsel an ein per USB verbundenes Keyboard senden, z. B. einen Nord Stage 3'**
  String get midiTestTileHint;

  /// No description provided for @midiTestHint.
  ///
  /// In de, this message translates to:
  /// **'Sendet einen Programmwechsel an ein per USB verbundenes Keyboard, um MIDI auf diesem Gerät zu testen. Was das Keyboard sendet, z. B. wenn du darauf ein Programm oder einen Song wählst, erscheint im Protokoll.'**
  String get midiTestHint;

  /// No description provided for @midiTestDevices.
  ///
  /// In de, this message translates to:
  /// **'Geräte'**
  String get midiTestDevices;

  /// No description provided for @midiTestRefresh.
  ///
  /// In de, this message translates to:
  /// **'Erneut suchen'**
  String get midiTestRefresh;

  /// No description provided for @midiTestNoDevices.
  ///
  /// In de, this message translates to:
  /// **'Kein MIDI-Gerät gefunden. Verbinde das Keyboard per USB und suche erneut.'**
  String get midiTestNoDevices;

  /// No description provided for @midiTestConnect.
  ///
  /// In de, this message translates to:
  /// **'Verbinden'**
  String get midiTestConnect;

  /// No description provided for @midiTestDisconnect.
  ///
  /// In de, this message translates to:
  /// **'Trennen'**
  String get midiTestDisconnect;

  /// No description provided for @midiTestConnected.
  ///
  /// In de, this message translates to:
  /// **'Verbunden'**
  String get midiTestConnected;

  /// No description provided for @midiTestChannel.
  ///
  /// In de, this message translates to:
  /// **'MIDI-Kanal'**
  String get midiTestChannel;

  /// No description provided for @midiTestModeNordProgram.
  ///
  /// In de, this message translates to:
  /// **'Nord-Programm'**
  String get midiTestModeNordProgram;

  /// No description provided for @midiTestModeNordSong.
  ///
  /// In de, this message translates to:
  /// **'Nord-Song'**
  String get midiTestModeNordSong;

  /// No description provided for @midiTestModeNordLive.
  ///
  /// In de, this message translates to:
  /// **'Nord Live'**
  String get midiTestModeNordLive;

  /// No description provided for @midiTestModeRaw.
  ///
  /// In de, this message translates to:
  /// **'Rohwerte'**
  String get midiTestModeRaw;

  /// No description provided for @midiTestBank.
  ///
  /// In de, this message translates to:
  /// **'Bank'**
  String get midiTestBank;

  /// No description provided for @midiTestLive.
  ///
  /// In de, this message translates to:
  /// **'Live-Speicher'**
  String get midiTestLive;

  /// No description provided for @midiTestMsb.
  ///
  /// In de, this message translates to:
  /// **'Bank Select MSB (CC 0, 0–127)'**
  String get midiTestMsb;

  /// No description provided for @midiTestLsb.
  ///
  /// In de, this message translates to:
  /// **'Bank Select LSB (CC 32, 0–127)'**
  String get midiTestLsb;

  /// No description provided for @midiTestProgram.
  ///
  /// In de, this message translates to:
  /// **'Programm (1–128)'**
  String get midiTestProgram;

  /// No description provided for @midiTestEmptyNotSent.
  ///
  /// In de, this message translates to:
  /// **'Ein leeres Bank Select wird nicht gesendet.'**
  String get midiTestEmptyNotSent;

  /// No description provided for @midiTestInvalid.
  ///
  /// In de, this message translates to:
  /// **'Werte prüfen'**
  String get midiTestInvalid;

  /// No description provided for @midiTestSend.
  ///
  /// In de, this message translates to:
  /// **'Senden'**
  String get midiTestSend;

  /// No description provided for @midiTestLog.
  ///
  /// In de, this message translates to:
  /// **'Protokoll'**
  String get midiTestLog;

  /// No description provided for @midiTestCopy.
  ///
  /// In de, this message translates to:
  /// **'Protokoll kopieren'**
  String get midiTestCopy;

  /// No description provided for @midiTestCopied.
  ///
  /// In de, this message translates to:
  /// **'Protokoll kopiert'**
  String get midiTestCopied;

  /// No description provided for @midiTestClear.
  ///
  /// In de, this message translates to:
  /// **'Protokoll leeren'**
  String get midiTestClear;

  /// No description provided for @midiTestSent.
  ///
  /// In de, this message translates to:
  /// **'Gesendet: {bytes}'**
  String midiTestSent(String bytes);

  /// No description provided for @midiTestReceivedCc.
  ///
  /// In de, this message translates to:
  /// **'Empfangen: CC {controller} = {value} (Kanal {channel}) – {bytes}'**
  String midiTestReceivedCc(
    int controller,
    int value,
    int channel,
    String bytes,
  );

  /// No description provided for @midiTestReceivedPc.
  ///
  /// In de, this message translates to:
  /// **'Empfangen: Programmwechsel {number} (Wert {program}, Kanal {channel}) – {bytes}'**
  String midiTestReceivedPc(int number, int program, int channel, String bytes);

  /// No description provided for @midiTestReceivedOther.
  ///
  /// In de, this message translates to:
  /// **'Empfangen: {bytes}'**
  String midiTestReceivedOther(String bytes);

  /// No description provided for @midiTestError.
  ///
  /// In de, this message translates to:
  /// **'Fehler: {message}'**
  String midiTestError(String message);

  /// No description provided for @midiTestModeCc.
  ///
  /// In de, this message translates to:
  /// **'Controller'**
  String get midiTestModeCc;

  /// No description provided for @midiTestController.
  ///
  /// In de, this message translates to:
  /// **'Controller (CC 0–127)'**
  String get midiTestController;

  /// No description provided for @midiTestValue.
  ///
  /// In de, this message translates to:
  /// **'Wert (0–127)'**
  String get midiTestValue;

  /// No description provided for @midiTestCcHint.
  ///
  /// In de, this message translates to:
  /// **'Nord Stage 3 laut midi.guide: CC 2 Live-Modus, CC 3 Song-Modus, CC 5 Song-Teil. Welche Werte was bewirken, gehört zum Test.'**
  String get midiTestCcHint;

  /// No description provided for @midiGuideTitle.
  ///
  /// In de, this message translates to:
  /// **'Geführter Test'**
  String get midiGuideTitle;

  /// No description provided for @midiGuideHint.
  ///
  /// In de, this message translates to:
  /// **'Tippe auf «Senden», schau aufs Display des Nord und tippe an, was passiert ist. Am Nord musst du nichts einstellen. Die Antworten stehen im Protokoll.'**
  String get midiGuideHint;

  /// No description provided for @midiGuideNordSend.
  ///
  /// In de, this message translates to:
  /// **'Nord Stage 3 – senden'**
  String get midiGuideNordSend;

  /// No description provided for @midiGuideNordReceive.
  ///
  /// In de, this message translates to:
  /// **'Nord Stage 3 – empfangen'**
  String get midiGuideNordReceive;

  /// No description provided for @midiGuideMotifSend.
  ///
  /// In de, this message translates to:
  /// **'Motif XF – senden'**
  String get midiGuideMotifSend;

  /// No description provided for @midiGuideMotifReceive.
  ///
  /// In de, this message translates to:
  /// **'Motif XF – empfangen'**
  String get midiGuideMotifReceive;

  /// No description provided for @midiGuideNordReceiveHint.
  ///
  /// In de, this message translates to:
  /// **'Stelle am Nord im MIDI-Menü «Program Change» auf «Send» oder «Send & Receive» und den Kanal hier auf den globalen Kanal des Nord. Wähle dann am Nord irgendein Programm, einen Live-Speicher oder einen Song-Teil, z. B. mit dem Drehregler oder den Modus-Tasten. setDING zeigt, was angekommen ist; tippe an, ob es mit dem Display übereinstimmt. Die Ergebnisse stehen im Protokoll.'**
  String get midiGuideNordReceiveHint;

  /// No description provided for @midiGuideMotifSendHint.
  ///
  /// In de, this message translates to:
  /// **'Stelle am Motif XF unter Utility → Control (F5) → MIDI (SF2): MIDI IN/OUT auf USB, den Empfang von Bank Select und Program Change ein, den Basic Receive Channel auf den Kanal hier und die Device Number auf «all» oder 1, dann mit Store speichern. Tippe auf «Senden», schau aufs Display des Motif und tippe an, was passiert ist. Die Antworten stehen im Protokoll.'**
  String get midiGuideMotifSendHint;

  /// No description provided for @midiGuideMotifReceiveHint.
  ///
  /// In de, this message translates to:
  /// **'Stelle am Motif XF unter Utility → Control (F5) → MIDI (SF2): MIDI IN/OUT auf USB, das Senden von Bank Select und Program Change ein und den Transmit Channel auf den Kanal hier, dann mit Store speichern. Wähle dann am Motif irgendeine Voice oder Performance, auch in verschiedenen Bänken und zweimal in derselben Bank. setDING zeigt, was angekommen ist; tippe an, ob es mit dem Display übereinstimmt. Die Ergebnisse stehen im Protokoll.'**
  String get midiGuideMotifReceiveHint;

  /// No description provided for @midiGuideMotifExpected.
  ///
  /// In de, this message translates to:
  /// **'Der Motif zeigt {name}.'**
  String midiGuideMotifExpected(String name);

  /// No description provided for @midiGuideWaiting.
  ///
  /// In de, this message translates to:
  /// **'Wähle am Keyboard einen Klang …'**
  String get midiGuideWaiting;

  /// No description provided for @midiGuideFreeReceived.
  ///
  /// In de, this message translates to:
  /// **'Empfangen: {name}'**
  String midiGuideFreeReceived(String name);

  /// No description provided for @midiGuideMatches.
  ///
  /// In de, this message translates to:
  /// **'Stimmt mit dem Display'**
  String get midiGuideMatches;

  /// No description provided for @midiGuideNoMatch.
  ///
  /// In de, this message translates to:
  /// **'Stimmt nicht'**
  String get midiGuideNoMatch;

  /// No description provided for @midiGuideFreeResult.
  ///
  /// In de, this message translates to:
  /// **'Empfangen {name} ({values}): {answer}'**
  String midiGuideFreeResult(String name, String values, String answer);

  /// No description provided for @midiGuideChecked.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Noch nichts geprüft} =1{1 Klang geprüft} other{{count} Klänge geprüft}}'**
  String midiGuideChecked(int count);

  /// No description provided for @midiGuideStep.
  ///
  /// In de, this message translates to:
  /// **'Schritt {current} von {total}: {title}'**
  String midiGuideStep(int current, int total, String title);

  /// No description provided for @midiGuideExpected.
  ///
  /// In de, this message translates to:
  /// **'Erwartet: {expected}'**
  String midiGuideExpected(String expected);

  /// No description provided for @midiGuideDone.
  ///
  /// In de, this message translates to:
  /// **'Test fertig. Die Antworten stehen im Protokoll.'**
  String get midiGuideDone;

  /// No description provided for @midiGuideRestart.
  ///
  /// In de, this message translates to:
  /// **'Neu beginnen'**
  String get midiGuideRestart;

  /// No description provided for @midiGuideBack.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get midiGuideBack;

  /// No description provided for @midiGuideSkip.
  ///
  /// In de, this message translates to:
  /// **'Überspringen'**
  String get midiGuideSkip;

  /// No description provided for @midiGuideResult.
  ///
  /// In de, this message translates to:
  /// **'Schritt {current} ({title}): {answer}'**
  String midiGuideResult(int current, String title, String answer);

  /// No description provided for @midiGuideProgram.
  ///
  /// In de, this message translates to:
  /// **'Programm {name}'**
  String midiGuideProgram(String name);

  /// No description provided for @midiGuideProgramExpected.
  ///
  /// In de, this message translates to:
  /// **'Das Nord zeigt {name}.'**
  String midiGuideProgramExpected(String name);

  /// No description provided for @midiGuideLive.
  ///
  /// In de, this message translates to:
  /// **'Live-Speicher {number}'**
  String midiGuideLive(int number);

  /// No description provided for @midiGuideLiveExpected.
  ///
  /// In de, this message translates to:
  /// **'Das Nord zeigt Live {number}.'**
  String midiGuideLiveExpected(int number);

  /// No description provided for @midiGuideSongModeOn.
  ///
  /// In de, this message translates to:
  /// **'Song-Modus ein (CC 3 = 127)'**
  String get midiGuideSongModeOn;

  /// No description provided for @midiGuideSongModeOnExpected.
  ///
  /// In de, this message translates to:
  /// **'Das Nord wechselt in den Song-Modus.'**
  String get midiGuideSongModeOnExpected;

  /// No description provided for @midiGuideSongModeOff.
  ///
  /// In de, this message translates to:
  /// **'Song-Modus aus (CC 3 = 0)'**
  String get midiGuideSongModeOff;

  /// No description provided for @midiGuideSongModeOffExpected.
  ///
  /// In de, this message translates to:
  /// **'Das Nord verlässt den Song-Modus.'**
  String get midiGuideSongModeOffExpected;

  /// No description provided for @midiGuideAnswerAsExpected.
  ///
  /// In de, this message translates to:
  /// **'Wie erwartet'**
  String get midiGuideAnswerAsExpected;

  /// No description provided for @midiGuideAnswerDifferent.
  ///
  /// In de, this message translates to:
  /// **'Etwas anderes'**
  String get midiGuideAnswerDifferent;

  /// No description provided for @midiGuideAnswerNothing.
  ///
  /// In de, this message translates to:
  /// **'Nichts passiert'**
  String get midiGuideAnswerNothing;

  /// No description provided for @midiTestFree.
  ///
  /// In de, this message translates to:
  /// **'Frei senden'**
  String get midiTestFree;

  /// No description provided for @midiTestPage.
  ///
  /// In de, this message translates to:
  /// **'Seite'**
  String get midiTestPage;

  /// No description provided for @midiTestButton.
  ///
  /// In de, this message translates to:
  /// **'Taste'**
  String get midiTestButton;

  /// No description provided for @midiGuideSong.
  ///
  /// In de, this message translates to:
  /// **'Song {song}, Teil {part}'**
  String midiGuideSong(int song, int part);

  /// No description provided for @midiGuideSongExpected.
  ///
  /// In de, this message translates to:
  /// **'Das Nord zeigt Song {song}, Teil {part}.'**
  String midiGuideSongExpected(int song, int part);

  /// No description provided for @midiTestSong.
  ///
  /// In de, this message translates to:
  /// **'Song'**
  String get midiTestSong;

  /// No description provided for @midiTestPart.
  ///
  /// In de, this message translates to:
  /// **'Teil'**
  String get midiTestPart;

  /// No description provided for @settingsEditorCommandRow.
  ///
  /// In de, this message translates to:
  /// **'Zweite Zeile mit Befehlen im Editor'**
  String get settingsEditorCommandRow;

  /// No description provided for @settingsEditorCommandRowHint.
  ///
  /// In de, this message translates to:
  /// **'Knöpfe zum Verschieben von Akkorden und Zeilen, zum Duplizieren, Löschen und Auskommentieren. Nur auf Tablets und Computern; gilt nur auf diesem Gerät.'**
  String get settingsEditorCommandRowHint;

  /// No description provided for @settingsEditorTypingAids.
  ///
  /// In de, this message translates to:
  /// **'Klammern und Abschnitte automatisch schliessen'**
  String get settingsEditorTypingAids;

  /// No description provided for @settingsEditorTypingAidsHint.
  ///
  /// In de, this message translates to:
  /// **'Im ChordPro-Editor: [ ergänzt ], Enter nach einem Abschnittsanfang ergänzt sein Ende, und ein umbenannter Abschnittsanfang benennt sein Ende mit um.'**
  String get settingsEditorTypingAidsHint;

  /// No description provided for @settingsDeveloperMode.
  ///
  /// In de, this message translates to:
  /// **'Entwickler-Modus'**
  String get settingsDeveloperMode;

  /// No description provided for @settingsDeveloperModeHint.
  ///
  /// In de, this message translates to:
  /// **'Zeigt die Kategorie «Entwicklung» mit experimentellen Funktionen zum Testen. Für den normalen Gebrauch nicht nötig.'**
  String get settingsDeveloperModeHint;

  /// No description provided for @settingsGroupDevelopment.
  ///
  /// In de, this message translates to:
  /// **'Entwicklung'**
  String get settingsGroupDevelopment;

  /// No description provided for @settingsSectionDevelopment.
  ///
  /// In de, this message translates to:
  /// **'Test-Funktionen'**
  String get settingsSectionDevelopment;

  /// No description provided for @settingsCategoryDevelopmentHint.
  ///
  /// In de, this message translates to:
  /// **'Experimentell, nur zum Testen'**
  String get settingsCategoryDevelopmentHint;

  /// No description provided for @settingsDevelopmentNoteTitle.
  ///
  /// In de, this message translates to:
  /// **'Experimentelle Funktionen'**
  String get settingsDevelopmentNoteTitle;

  /// No description provided for @settingsDevelopmentNote.
  ///
  /// In de, this message translates to:
  /// **'Diese Funktionen sind zum Testen da. Sie können sich ändern, fehlerhaft sein oder wieder verschwinden. Nicht für Auftritte gedacht. Ausblenden mit «Entwickler-Modus» unter Allgemein.'**
  String get settingsDevelopmentNote;

  /// No description provided for @settingsSectionMidi.
  ///
  /// In de, this message translates to:
  /// **'Keyboard (MIDI)'**
  String get settingsSectionMidi;

  /// No description provided for @settingsCategoryMidiHint.
  ///
  /// In de, this message translates to:
  /// **'Programmwechsel an ein per USB verbundenes Keyboard'**
  String get settingsCategoryMidiHint;

  /// No description provided for @settingsMidiEnabled.
  ///
  /// In de, this message translates to:
  /// **'MIDI-Programmwechsel'**
  String get settingsMidiEnabled;

  /// No description provided for @settingsMidiEnabledHint.
  ///
  /// In de, this message translates to:
  /// **'Im Live-Modus wechselt das Keyboard zum Programm, das beim Song hinterlegt ist.'**
  String get settingsMidiEnabledHint;

  /// No description provided for @settingsMidiConnected.
  ///
  /// In de, this message translates to:
  /// **'Verbunden mit {name}'**
  String settingsMidiConnected(String name);

  /// No description provided for @settingsMidiNotConnected.
  ///
  /// In de, this message translates to:
  /// **'Nicht verbunden'**
  String get settingsMidiNotConnected;

  /// No description provided for @settingsMidiOutput.
  ///
  /// In de, this message translates to:
  /// **'Ausgang'**
  String get settingsMidiOutput;

  /// No description provided for @settingsMidiOutputHint.
  ///
  /// In de, this message translates to:
  /// **'Das per USB verbundene Keyboard. setDING verbindet sich von selbst wieder, wenn es eingesteckt wird.'**
  String get settingsMidiOutputHint;

  /// No description provided for @settingsMidiNoDevices.
  ///
  /// In de, this message translates to:
  /// **'Kein MIDI-Gerät gefunden. Verbinde das Keyboard per USB und suche erneut.'**
  String get settingsMidiNoDevices;

  /// No description provided for @settingsMidiSearch.
  ///
  /// In de, this message translates to:
  /// **'Erneut suchen'**
  String get settingsMidiSearch;

  /// No description provided for @settingsMidiOutputMissing.
  ///
  /// In de, this message translates to:
  /// **'{name} (nicht eingesteckt)'**
  String settingsMidiOutputMissing(String name);

  /// No description provided for @settingsMidiProfile.
  ///
  /// In de, this message translates to:
  /// **'Geräteprofil'**
  String get settingsMidiProfile;

  /// No description provided for @settingsMidiProfileHint.
  ///
  /// In de, this message translates to:
  /// **'Wie Keyboard-Programme eingegeben und angezeigt werden. «Allgemein» verwendet Bank Select und Programmnummer und funktioniert mit jedem Keyboard.'**
  String get settingsMidiProfileHint;

  /// No description provided for @midiProfileNordStage3.
  ///
  /// In de, this message translates to:
  /// **'Nord Stage 3'**
  String get midiProfileNordStage3;

  /// No description provided for @midiProfileGeneric.
  ///
  /// In de, this message translates to:
  /// **'Allgemein'**
  String get midiProfileGeneric;

  /// No description provided for @settingsMidiChannel.
  ///
  /// In de, this message translates to:
  /// **'MIDI-Kanal'**
  String get settingsMidiChannel;

  /// No description provided for @settingsMidiChannelHint.
  ///
  /// In de, this message translates to:
  /// **'Der Kanal, auf dem das Keyboard empfängt.'**
  String get settingsMidiChannelHint;

  /// No description provided for @settingsMidiTakeOver.
  ///
  /// In de, this message translates to:
  /// **'Programme vom Keyboard übernehmen'**
  String get settingsMidiTakeOver;

  /// No description provided for @settingsMidiTakeOverHint.
  ///
  /// In de, this message translates to:
  /// **'Ist im Live-Modus das Keyboard-Programm offen, zeigt setDING den Klang, den du am Keyboard wählst, und übernimmt ihn auf Wunsch in den Song. Das Keyboard muss dafür Bank Select und Program Change senden.'**
  String get settingsMidiTakeOverHint;

  /// No description provided for @settingsMidiTakeOverNordHint.
  ///
  /// In de, this message translates to:
  /// **'Ist im Live-Modus das Keyboard-Programm offen, zeigt setDING den Klang, den du am Nord wählst, und übernimmt ihn auf Wunsch in den Song. Stelle dafür am Nord im MIDI-Menü «Program Change» auf «Send» oder «Send & Receive».'**
  String get settingsMidiTakeOverNordHint;

  /// No description provided for @settingsMidiNordHint.
  ///
  /// In de, this message translates to:
  /// **'Schalte am Nord Stage 3 im MIDI-Menü den Empfang von «Program Change» ein und stelle hier den globalen Kanal des Nord ein. Die Nummerierung der Nord-Songs hängt von der OS-Version des Nord ab (geprüft mit OS 2.54); passt ein Song nicht, verwende das Profil «Allgemein».'**
  String get settingsMidiNordHint;

  /// No description provided for @midiProgramTitle.
  ///
  /// In de, this message translates to:
  /// **'Keyboard-Programm'**
  String get midiProgramTitle;

  /// No description provided for @midiProgramHint.
  ///
  /// In de, this message translates to:
  /// **'Wird im Live-Modus ans Keyboard gesendet, wenn dieser Song an der Reihe ist.'**
  String get midiProgramHint;

  /// No description provided for @midiProgramNone.
  ///
  /// In de, this message translates to:
  /// **'Keines: das Keyboard behält seinen Klang'**
  String get midiProgramNone;

  /// No description provided for @midiProgramChoose.
  ///
  /// In de, this message translates to:
  /// **'Programm wählen'**
  String get midiProgramChoose;

  /// No description provided for @midiProgramPreviewSwitch.
  ///
  /// In de, this message translates to:
  /// **'Beim Auswählen senden'**
  String get midiProgramPreviewSwitch;

  /// No description provided for @midiProgramPreviewHint.
  ///
  /// In de, this message translates to:
  /// **'Jede Auswahl geht sofort ans Keyboard; «Abbrechen» stellt das bisherige Programm wieder her.'**
  String get midiProgramPreviewHint;

  /// No description provided for @midiProgramRemove.
  ///
  /// In de, this message translates to:
  /// **'Programm entfernen'**
  String get midiProgramRemove;

  /// No description provided for @midiProgramTest.
  ///
  /// In de, this message translates to:
  /// **'Test'**
  String get midiProgramTest;

  /// No description provided for @midiProgramTestHint.
  ///
  /// In de, this message translates to:
  /// **'Sendet das Programm einmal ans Keyboard'**
  String get midiProgramTestHint;

  /// No description provided for @midiProgramNotConnected.
  ///
  /// In de, this message translates to:
  /// **'Keyboard nicht verbunden'**
  String get midiProgramNotConnected;

  /// No description provided for @midiProgramOff.
  ///
  /// In de, this message translates to:
  /// **'MIDI-Programmwechsel sind auf diesem Gerät ausgeschaltet (Einstellungen: Keyboard (MIDI)).'**
  String get midiProgramOff;

  /// No description provided for @midiProgramSent.
  ///
  /// In de, this message translates to:
  /// **'An {device} gesendet'**
  String midiProgramSent(String device);

  /// No description provided for @midiProgramSendFailed.
  ///
  /// In de, this message translates to:
  /// **'Das Programm konnte nicht gesendet werden'**
  String get midiProgramSendFailed;

  /// No description provided for @midiProgramKindProgram.
  ///
  /// In de, this message translates to:
  /// **'Programm'**
  String get midiProgramKindProgram;

  /// No description provided for @midiProgramKindLive.
  ///
  /// In de, this message translates to:
  /// **'Live-Speicher'**
  String get midiProgramKindLive;

  /// No description provided for @midiProgramKindSong.
  ///
  /// In de, this message translates to:
  /// **'Song'**
  String get midiProgramKindSong;

  /// No description provided for @midiProgramKindGeneric.
  ///
  /// In de, this message translates to:
  /// **'Andere Werte'**
  String get midiProgramKindGeneric;

  /// No description provided for @midiProgramBank.
  ///
  /// In de, this message translates to:
  /// **'Bank'**
  String get midiProgramBank;

  /// No description provided for @midiProgramPageButton.
  ///
  /// In de, this message translates to:
  /// **'Seite (Zeile) und Taste'**
  String get midiProgramPageButton;

  /// No description provided for @midiProgramSongNumber.
  ///
  /// In de, this message translates to:
  /// **'Song'**
  String get midiProgramSongNumber;

  /// No description provided for @midiProgramPreviousSong.
  ///
  /// In de, this message translates to:
  /// **'Vorheriger Song'**
  String get midiProgramPreviousSong;

  /// No description provided for @midiProgramNextSong.
  ///
  /// In de, this message translates to:
  /// **'Nächster Song'**
  String get midiProgramNextSong;

  /// No description provided for @midiProgramPart.
  ///
  /// In de, this message translates to:
  /// **'Teil'**
  String get midiProgramPart;

  /// No description provided for @midiProgramSongHint.
  ///
  /// In de, this message translates to:
  /// **'Die Nummerierung der Nord-Songs hängt von der OS-Version des Nord ab (geprüft mit OS 2.54). Passt ein Song nicht, verwende in den Einstellungen das Profil «Allgemein».'**
  String get midiProgramSongHint;

  /// No description provided for @midiProgramsTitle.
  ///
  /// In de, this message translates to:
  /// **'Keyboard-Programme'**
  String get midiProgramsTitle;

  /// Above the keyboard programs of a song: the MIDI profile set on this device.
  ///
  /// In de, this message translates to:
  /// **'Dieses Gerät: {profile}'**
  String midiProgramDevice(String profile);

  /// No description provided for @midiProgramForOtherKeyboard.
  ///
  /// In de, this message translates to:
  /// **'Programm für ein anderes Keyboard'**
  String get midiProgramForOtherKeyboard;

  /// No description provided for @midiProgramUnknownKeyboard.
  ///
  /// In de, this message translates to:
  /// **'Unbekanntes Keyboard ({id})'**
  String midiProgramUnknownKeyboard(String id);

  /// No description provided for @midiProgramMsb.
  ///
  /// In de, this message translates to:
  /// **'Bank Select MSB (optional)'**
  String get midiProgramMsb;

  /// No description provided for @midiProgramLsb.
  ///
  /// In de, this message translates to:
  /// **'Bank Select LSB (optional)'**
  String get midiProgramLsb;

  /// No description provided for @midiProgramNumber.
  ///
  /// In de, this message translates to:
  /// **'Programm'**
  String get midiProgramNumber;

  /// No description provided for @midiProgramRange.
  ///
  /// In de, this message translates to:
  /// **'{min}–{max}'**
  String midiProgramRange(int min, int max);

  /// No description provided for @midiProgramOutOfRange.
  ///
  /// In de, this message translates to:
  /// **'Eine Zahl von {min} bis {max} eingeben'**
  String midiProgramOutOfRange(int min, int max);

  /// No description provided for @midiProgramValueNord.
  ///
  /// In de, this message translates to:
  /// **'Programm {name}'**
  String midiProgramValueNord(String name);

  /// No description provided for @midiProfileMotifXf.
  ///
  /// In de, this message translates to:
  /// **'Yamaha Motif XF'**
  String get midiProfileMotifXf;

  /// No description provided for @settingsMidiMotifHint.
  ///
  /// In de, this message translates to:
  /// **'Stelle am Motif XF unter Utility → Control (F5) → MIDI (SF2): MIDI IN/OUT auf USB, den Empfang von Bank Select und Program Change ein, den Basic Receive Channel auf den Kanal hier und die Device Number auf «all» oder 1, dann mit Store speichern. setDING schaltet den Motif vor jedem Programm selbst in den Voice- oder Performance-Modus.'**
  String get settingsMidiMotifHint;

  /// No description provided for @midiProgramKindPerformance.
  ///
  /// In de, this message translates to:
  /// **'Performance'**
  String get midiProgramKindPerformance;

  /// No description provided for @midiProgramKindVoice.
  ///
  /// In de, this message translates to:
  /// **'Voice'**
  String get midiProgramKindVoice;

  /// No description provided for @midiProgramGroup.
  ///
  /// In de, this message translates to:
  /// **'Gruppe'**
  String get midiProgramGroup;

  /// No description provided for @midiProgramMotifNumber.
  ///
  /// In de, this message translates to:
  /// **'Nummer'**
  String get midiProgramMotifNumber;

  /// No description provided for @midiProgramMotifHint.
  ///
  /// In de, this message translates to:
  /// **'Wie auf dem Display des Motif XF, z.B. USR1 A01. setDING schaltet den Motif vor dem Senden in den Voice- oder Performance-Modus.'**
  String get midiProgramMotifHint;

  /// No description provided for @midiProgramValueMotifVoice.
  ///
  /// In de, this message translates to:
  /// **'Voice {name}'**
  String midiProgramValueMotifVoice(String name);

  /// No description provided for @midiProgramValueMotifPerformance.
  ///
  /// In de, this message translates to:
  /// **'Performance {name}'**
  String midiProgramValueMotifPerformance(String name);

  /// No description provided for @midiTestModeMotif.
  ///
  /// In de, this message translates to:
  /// **'Motif XF'**
  String get midiTestModeMotif;

  /// Short form of a program in the keyboard program list (#599): a Nord live memory.
  ///
  /// In de, this message translates to:
  /// **'Live {number}'**
  String midiProgramShortLive(int number);

  /// No description provided for @midiProgramShortSong.
  ///
  /// In de, this message translates to:
  /// **'S{song}:{part}'**
  String midiProgramShortSong(int song, int part);

  /// No description provided for @midiProgramShortPerformance.
  ///
  /// In de, this message translates to:
  /// **'P {name}'**
  String midiProgramShortPerformance(String name);

  /// No description provided for @midiProgramShortGeneric.
  ///
  /// In de, this message translates to:
  /// **'{program} ({msb}/{lsb})'**
  String midiProgramShortGeneric(int program, String msb, String lsb);

  /// No description provided for @midiProgramValueLive.
  ///
  /// In de, this message translates to:
  /// **'Live-Speicher {number}'**
  String midiProgramValueLive(int number);

  /// No description provided for @midiProgramValueSong.
  ///
  /// In de, this message translates to:
  /// **'Song {song}, Teil {part}'**
  String midiProgramValueSong(int song, int part);

  /// No description provided for @midiProgramValueGeneric.
  ///
  /// In de, this message translates to:
  /// **'Programm {program}'**
  String midiProgramValueGeneric(int program);

  /// No description provided for @midiProgramValueMsb.
  ///
  /// In de, this message translates to:
  /// **'MSB {value}'**
  String midiProgramValueMsb(int value);

  /// No description provided for @midiProgramValueLsb.
  ///
  /// In de, this message translates to:
  /// **'LSB {value}'**
  String midiProgramValueLsb(int value);

  /// No description provided for @trash.
  ///
  /// In de, this message translates to:
  /// **'Papierkorb'**
  String get trash;

  /// Link at the end of the sets list to the deleted sets, with their number (#888).
  ///
  /// In de, this message translates to:
  /// **'Papierkorb ({count})'**
  String trashWithCount(int count);

  /// No description provided for @trashSongsTitle.
  ///
  /// In de, this message translates to:
  /// **'Gelöschte Songs'**
  String get trashSongsTitle;

  /// No description provided for @trashSetsTitle.
  ///
  /// In de, this message translates to:
  /// **'Gelöschte Sets'**
  String get trashSetsTitle;

  /// No description provided for @trashEmpty.
  ///
  /// In de, this message translates to:
  /// **'Der Papierkorb ist leer. Gelöschte Songs und Sets lassen sich hier {days} Tage lang wiederherstellen.'**
  String trashEmpty(int days);

  /// No description provided for @trashHint.
  ///
  /// In de, this message translates to:
  /// **'Gelöschte Songs und Sets lassen sich {days} Tage lang wiederherstellen. Danach werden sie endgültig entfernt.'**
  String trashHint(int days);

  /// No description provided for @trashDeletedOn.
  ///
  /// In de, this message translates to:
  /// **'gelöscht am {date}'**
  String trashDeletedOn(String date);

  /// No description provided for @trashDaysLeft.
  ///
  /// In de, this message translates to:
  /// **'{days, plural, =0{letzter Tag} =1{noch 1 Tag} other{noch {days} Tage}}'**
  String trashDaysLeft(int days);

  /// No description provided for @trashRestore.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellen'**
  String get trashRestore;

  /// No description provided for @trashRestored.
  ///
  /// In de, this message translates to:
  /// **'«{title}» wiederhergestellt'**
  String trashRestored(String title);

  /// No description provided for @trashGroupToday.
  ///
  /// In de, this message translates to:
  /// **'Heute'**
  String get trashGroupToday;

  /// No description provided for @trashGroupWeek.
  ///
  /// In de, this message translates to:
  /// **'Diese Woche'**
  String get trashGroupWeek;

  /// No description provided for @trashGroupOlder.
  ///
  /// In de, this message translates to:
  /// **'Älter'**
  String get trashGroupOlder;

  /// No description provided for @trashMenu.
  ///
  /// In de, this message translates to:
  /// **'Aktionen für «{title}»'**
  String trashMenu(String title);

  /// No description provided for @trashPurge.
  ///
  /// In de, this message translates to:
  /// **'Endgültig löschen'**
  String get trashPurge;

  /// No description provided for @trashPurgeTitle.
  ///
  /// In de, this message translates to:
  /// **'Endgültig löschen?'**
  String get trashPurgeTitle;

  /// No description provided for @trashPurgeOne.
  ///
  /// In de, this message translates to:
  /// **'«{title}» wird endgültig gelöscht. Das lässt sich nicht rückgängig machen.'**
  String trashPurgeOne(String title);

  /// No description provided for @trashPurgeMany.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Eintrag wird} other{{count} Einträge werden}} endgültig gelöscht. Das lässt sich nicht rückgängig machen.'**
  String trashPurgeMany(int count);

  /// No description provided for @trashEmptyAction.
  ///
  /// In de, this message translates to:
  /// **'Papierkorb leeren'**
  String get trashEmptyAction;

  /// No description provided for @trashEmptyTitle.
  ///
  /// In de, this message translates to:
  /// **'Papierkorb leeren?'**
  String get trashEmptyTitle;

  /// No description provided for @trashPurged.
  ///
  /// In de, this message translates to:
  /// **'«{title}» endgültig gelöscht'**
  String trashPurged(String title);

  /// No description provided for @trashPurgedMany.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Eintrag} other{{count} Einträge}} endgültig gelöscht'**
  String trashPurgedMany(int count);

  /// No description provided for @trashRestoredMany.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Eintrag} other{{count} Einträge}} wiederhergestellt'**
  String trashRestoredMany(int count);

  /// No description provided for @backupExport.
  ///
  /// In de, this message translates to:
  /// **'Bibliothek sichern'**
  String get backupExport;

  /// No description provided for @backupSyncing.
  ///
  /// In de, this message translates to:
  /// **'Mit dem Server synchronisieren …'**
  String get backupSyncing;

  /// No description provided for @backupCollecting.
  ///
  /// In de, this message translates to:
  /// **'Sicherung wird erstellt …'**
  String get backupCollecting;

  /// No description provided for @backupSaved.
  ///
  /// In de, this message translates to:
  /// **'Sicherung gespeichert.'**
  String get backupSaved;

  /// No description provided for @backupFailedTitle.
  ///
  /// In de, this message translates to:
  /// **'Sichern nicht möglich'**
  String get backupFailedTitle;

  /// No description provided for @backupSyncDeferred.
  ///
  /// In de, this message translates to:
  /// **'Der Live-Modus ist offen. Schliesse ihn und versuche es noch einmal.'**
  String get backupSyncDeferred;

  /// No description provided for @backupSyncFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Abgleich mit dem Server ist fehlgeschlagen. Eine Sicherung einer Organisation braucht eine Verbindung, damit sie alles enthält. Versuche es wieder, wenn du online bist.'**
  String get backupSyncFailed;

  /// No description provided for @backupPendingChanges.
  ///
  /// In de, this message translates to:
  /// **'Änderungen auf diesem Gerät sind noch nicht auf dem Server. Warte den Abgleich ab und versuche es noch einmal.'**
  String get backupPendingChanges;

  /// No description provided for @backupConflicts.
  ///
  /// In de, this message translates to:
  /// **'Einige Songs haben einen Konflikt. Löse zuerst die Konflikte.'**
  String get backupConflicts;

  /// No description provided for @backupMissingFiles.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht alle Anhänge sind heruntergeladen. Warte den Download ab und versuche es noch einmal.'**
  String get backupMissingFiles;

  /// No description provided for @backupFileMissing.
  ///
  /// In de, this message translates to:
  /// **'Der Anhang «{name}» von «{song}» konnte nicht geladen werden.'**
  String backupFileMissing(String name, String song);

  /// No description provided for @backupInvalid.
  ///
  /// In de, this message translates to:
  /// **'Diese Datei ist keine setDING-Sicherung.'**
  String get backupInvalid;

  /// Shown when an archive to import has too many or too large files, e.g. a ZIP bomb (#1244).
  ///
  /// In de, this message translates to:
  /// **'Diese Datei enthält zu viele oder zu grosse Dateien und wird nicht importiert.'**
  String get archiveTooLarge;

  /// No description provided for @backupNewer.
  ///
  /// In de, this message translates to:
  /// **'Diese Sicherung stammt von einer neueren setDING-Version. Aktualisiere die App, um sie zu importieren.'**
  String get backupNewer;

  /// No description provided for @backupImportTitle.
  ///
  /// In de, this message translates to:
  /// **'Sicherung importieren'**
  String get backupImportTitle;

  /// No description provided for @backupImportSummary.
  ///
  /// In de, this message translates to:
  /// **'Sicherung von «{library}»: {songs, plural, =1{1 Song} other{{songs} Songs}}, {sets, plural, =1{1 Set} other{{sets} Sets}}.'**
  String backupImportSummary(String library, int songs, int sets);

  /// No description provided for @backupImportCopyHint.
  ///
  /// In de, this message translates to:
  /// **'Alles wird als Kopie in die aktuelle Bibliothek importiert. Bestehendes wird nicht verändert.'**
  String get backupImportCopyHint;

  /// No description provided for @backupImportIdentical.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song ist} other{{count} Songs sind}} schon mit gleichem Text hier und werden so verwendet.'**
  String backupImportIdentical(int count);

  /// No description provided for @backupImportDiffering.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song gibt} other{{count} Songs gibt}} es hier mit anderem Text:'**
  String backupImportDiffering(int count);

  /// No description provided for @backupKeepExisting.
  ///
  /// In de, this message translates to:
  /// **'Bestehende Songs behalten'**
  String get backupKeepExisting;

  /// No description provided for @backupAddAll.
  ///
  /// In de, this message translates to:
  /// **'Als zusätzliche Songs importieren'**
  String get backupAddAll;

  /// No description provided for @backupImportSetsTo.
  ///
  /// In de, this message translates to:
  /// **'Sets kommen nach:'**
  String get backupImportSetsTo;

  /// No description provided for @backupBandSets.
  ///
  /// In de, this message translates to:
  /// **'{band} ({count, plural, =1{1 Set} other{{count} Sets}})'**
  String backupBandSets(String band, int count);

  /// No description provided for @backupSkipSets.
  ///
  /// In de, this message translates to:
  /// **'Nicht importieren'**
  String get backupSkipSets;

  /// No description provided for @backupImportStart.
  ///
  /// In de, this message translates to:
  /// **'Importieren'**
  String get backupImportStart;

  /// No description provided for @backupImportDone.
  ///
  /// In de, this message translates to:
  /// **'Sicherung importiert'**
  String get backupImportDone;

  /// No description provided for @backupResultSongs.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song importiert} other{{count} Songs importiert}}'**
  String backupResultSongs(int count);

  /// No description provided for @backupResultIdentical.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song war schon hier} other{{count} Songs waren schon hier}}'**
  String backupResultIdentical(int count);

  /// No description provided for @backupResultKept.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 bestehender Song behalten} other{{count} bestehende Songs behalten}}'**
  String backupResultKept(int count);

  /// No description provided for @backupResultSets.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Sets} =1{1 Set} other{{count} Sets}} importiert'**
  String backupResultSets(int count);

  /// No description provided for @backupResultFiles.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Anhang} other{{count} Anhänge}}'**
  String backupResultFiles(int count);

  /// No description provided for @backupResultAdditional.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Diesen Song gibt es jetzt zweimal. Vergleiche ihn mit dem bestehenden und lösche den, den du nicht brauchst:} other{Diese Songs gibt es jetzt zweimal. Vergleiche sie mit den bestehenden und lösche die, die du nicht brauchst:}}'**
  String backupResultAdditional(int count);

  /// No description provided for @bandDelete.
  ///
  /// In de, this message translates to:
  /// **'Band löschen'**
  String get bandDelete;

  /// No description provided for @bandDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'{band} löschen?'**
  String bandDeleteTitle(String band);

  /// No description provided for @bandDeleteMessage.
  ///
  /// In de, this message translates to:
  /// **'Ihre Sets, Band-Arrangements und Mitgliedschaften werden mitgelöscht und ihre offenen Einladungen widerrufen. Die Songs bleiben in der Bibliothek der Organisation. Admins der Organisation können die Band {days} Tage lang aus dem Papierkorb wiederherstellen. Für eine Kopie ausserhalb von setDING sichere vorher die Bibliothek.'**
  String bandDeleteMessage(int days);

  /// No description provided for @bandDeleteSets.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{keine Sets} =1{1 Set} other{{count} Sets}}'**
  String bandDeleteSets(int count);

  /// No description provided for @bandDeleteMembers.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{keine Mitglieder} =1{1 Mitglied} other{{count} Mitglieder}}'**
  String bandDeleteMembers(int count);

  /// No description provided for @bandDeleteInvites.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{keine offenen Einladungen} =1{1 offene Einladung} other{{count} offene Einladungen}}'**
  String bandDeleteInvites(int count);

  /// No description provided for @bandDeleteLastBand.
  ///
  /// In de, this message translates to:
  /// **'Das ist die letzte Band der Organisation. Die Organisation und ihre Song-Bibliothek bleiben bestehen.'**
  String get bandDeleteLastBand;

  /// No description provided for @bandDeleteConfirmName.
  ///
  /// In de, this message translates to:
  /// **'Zum Bestätigen «{band}» eintippen'**
  String bandDeleteConfirmName(String band);

  /// No description provided for @bandDeleted.
  ///
  /// In de, this message translates to:
  /// **'{band} gelöscht'**
  String bandDeleted(String band);

  /// No description provided for @trashBandsTitle.
  ///
  /// In de, this message translates to:
  /// **'Gelöschte Bands'**
  String get trashBandsTitle;

  /// No description provided for @trashBandsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine gelöschten Bands. Gelöschte Bands lassen sich hier {days} Tage lang wiederherstellen.'**
  String trashBandsEmpty(int days);

  /// No description provided for @trashBandsHint.
  ///
  /// In de, this message translates to:
  /// **'Gelöschte Bands lassen sich mit ihren Sets, Arrangements und Mitgliedern {days} Tage lang wiederherstellen. Danach werden sie endgültig entfernt.'**
  String trashBandsHint(int days);

  /// No description provided for @bandsGone.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{{names} ist für dich nicht mehr verfügbar: Die Band wurde gelöscht oder du bist kein Mitglied mehr.} other{{names} sind für dich nicht mehr verfügbar: Die Bands wurden gelöscht oder du bist kein Mitglied mehr.}}'**
  String bandsGone(int count, String names);

  /// No description provided for @backupAll.
  ///
  /// In de, this message translates to:
  /// **'Alles sichern'**
  String get backupAll;

  /// No description provided for @backupAllName.
  ///
  /// In de, this message translates to:
  /// **'alles'**
  String get backupAllName;

  /// No description provided for @backupAllHint.
  ///
  /// In de, this message translates to:
  /// **'Deine Bibliotheken mit Songs, Sets und Anhängen, deine persönlichen Anpassungen und Notizen und deine Einstellungen in einer Datei.'**
  String get backupAllHint;

  /// No description provided for @backupNever.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Gerät noch nie gesichert.'**
  String get backupNever;

  /// No description provided for @backupLast.
  ///
  /// In de, this message translates to:
  /// **'Letzte Sicherung: {date}'**
  String backupLast(String date);

  /// No description provided for @backupRestore.
  ///
  /// In de, this message translates to:
  /// **'Sicherung wiederherstellen'**
  String get backupRestore;

  /// No description provided for @backupRestoreHint.
  ///
  /// In de, this message translates to:
  /// **'Importiert eine Sicherungsdatei als Kopie oder ersetzt die Bibliothek «Auf diesem Gerät» durch ihre Sicherung.'**
  String get backupRestoreHint;

  /// No description provided for @backupRestoreTitle.
  ///
  /// In de, this message translates to:
  /// **'Sicherung wiederherstellen'**
  String get backupRestoreTitle;

  /// No description provided for @backupLibraryTo.
  ///
  /// In de, this message translates to:
  /// **'«{library}» ({songs, plural, =1{1 Song} other{{songs} Songs}}, {sets, plural, =1{1 Set} other{{sets} Sets}}) nach'**
  String backupLibraryTo(String library, int songs, int sets);

  /// No description provided for @backupImportDifferingAll.
  ///
  /// In de, this message translates to:
  /// **'Songs, die es hier mit anderem Text gibt:'**
  String get backupImportDifferingAll;

  /// No description provided for @backupRestorePersonal.
  ///
  /// In de, this message translates to:
  /// **'Meine persönlichen Anpassungen und Notizen wiederherstellen'**
  String get backupRestorePersonal;

  /// No description provided for @backupPersonalOf.
  ///
  /// In de, this message translates to:
  /// **'{library}: {count, plural, =1{1 Song} other{{count} Songs}}'**
  String backupPersonalOf(String library, int count);

  /// No description provided for @backupRestoreSettings.
  ///
  /// In de, this message translates to:
  /// **'Meine Einstellungen übernehmen'**
  String get backupRestoreSettings;

  /// No description provided for @backupRestoreSettingsHint.
  ///
  /// In de, this message translates to:
  /// **'Ersetzt deine aktuellen Einstellungen durch die der Sicherung.'**
  String get backupRestoreSettingsHint;

  /// No description provided for @backupRestoreStart.
  ///
  /// In de, this message translates to:
  /// **'Wiederherstellen'**
  String get backupRestoreStart;

  /// No description provided for @backupRestoreDone.
  ///
  /// In de, this message translates to:
  /// **'Sicherung wiederhergestellt'**
  String get backupRestoreDone;

  /// No description provided for @backupResultPersonal.
  ///
  /// In de, this message translates to:
  /// **'Persönliche Anpassungen und Notizen von {count, plural, =1{1 Song} other{{count} Songs}} wiederhergestellt'**
  String backupResultPersonal(int count);

  /// No description provided for @backupResultSettings.
  ///
  /// In de, this message translates to:
  /// **'Einstellungen übernommen'**
  String get backupResultSettings;

  /// No description provided for @backupReminder.
  ///
  /// In de, this message translates to:
  /// **'Deine Bibliothek auf diesem Gerät ist seit {days} Tagen nicht gesichert.'**
  String backupReminder(int days);

  /// No description provided for @backupReminderAction.
  ///
  /// In de, this message translates to:
  /// **'Sichern'**
  String get backupReminderAction;

  /// No description provided for @orgClose.
  ///
  /// In de, this message translates to:
  /// **'Organisation schliessen'**
  String get orgClose;

  /// No description provided for @orgCloseTitle.
  ///
  /// In de, this message translates to:
  /// **'{org} schliessen?'**
  String orgCloseTitle(String org);

  /// No description provided for @orgCloseMessage.
  ///
  /// In de, this message translates to:
  /// **'Ihre Bands, Sets, Songs und Anhänge sowie die persönlichen Anpassungen aller zu ihren Songs werden entfernt und ihre Einladungen widerrufen. Die Mitglieder erfahren es beim nächsten Sync. Ihre Admins können sie {days} Tage lang aus dem Papierkorb wiederherstellen; danach wird alles endgültig gelöscht.'**
  String orgCloseMessage(int days);

  /// No description provided for @orgCloseBands.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{keine Bands} =1{1 Band} other{{count} Bands}}'**
  String orgCloseBands(int count);

  /// No description provided for @orgCloseSongs.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{keine Songs} =1{1 Song} other{{count} Songs}}'**
  String orgCloseSongs(int count);

  /// No description provided for @orgClosePeople.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Person} other{{count} Personen}}'**
  String orgClosePeople(int count);

  /// No description provided for @orgCloseBackup.
  ///
  /// In de, this message translates to:
  /// **'Vorher sichern'**
  String get orgCloseBackup;

  /// No description provided for @orgClosed.
  ///
  /// In de, this message translates to:
  /// **'{org} geschlossen'**
  String orgClosed(String org);

  /// No description provided for @orgsClosedTitle.
  ///
  /// In de, this message translates to:
  /// **'Geschlossene Organisationen'**
  String get orgsClosedTitle;

  /// No description provided for @orgsClosedEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine geschlossenen Organisationen. Ihre Admins können geschlossene Organisationen hier {days} Tage lang wiederherstellen.'**
  String orgsClosedEmpty(int days);

  /// No description provided for @orgsClosedHint.
  ///
  /// In de, this message translates to:
  /// **'Geschlossene Organisationen lassen sich mit allem, was darin war, {days} Tage lang wiederherstellen. Danach werden sie endgültig gelöscht.'**
  String orgsClosedHint(int days);

  /// No description provided for @orgClosedOn.
  ///
  /// In de, this message translates to:
  /// **'geschlossen am {date}'**
  String orgClosedOn(String date);

  /// No description provided for @orgClosedBy.
  ///
  /// In de, this message translates to:
  /// **'von {name}'**
  String orgClosedBy(String name);

  /// No description provided for @orgClosedNotice.
  ///
  /// In de, this message translates to:
  /// **'{org} wurde von {name} geschlossen. Ihre Admins können sie {days} Tage lang wiederherstellen.'**
  String orgClosedNotice(String org, String name, int days);

  /// No description provided for @orgClosedNoticeAnonymous.
  ///
  /// In de, this message translates to:
  /// **'{org} wurde geschlossen. Ihre Admins können sie {days} Tage lang wiederherstellen.'**
  String orgClosedNoticeAnonymous(String org, int days);

  /// No description provided for @navOverview.
  ///
  /// In de, this message translates to:
  /// **'Übersicht'**
  String get navOverview;

  /// No description provided for @overviewNextSet.
  ///
  /// In de, this message translates to:
  /// **'Nächstes Set'**
  String get overviewNextSet;

  /// No description provided for @overviewLastEditedSet.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt bearbeitetes Set'**
  String get overviewLastEditedSet;

  /// No description provided for @overviewSongCount.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Songs} =1{1 Song} other{{count} Songs}}'**
  String overviewSongCount(int count);

  /// No description provided for @overviewStartLive.
  ///
  /// In de, this message translates to:
  /// **'Live starten'**
  String get overviewStartLive;

  /// No description provided for @overviewOpenSet.
  ///
  /// In de, this message translates to:
  /// **'Set öffnen'**
  String get overviewOpenSet;

  /// No description provided for @overviewTodo.
  ///
  /// In de, this message translates to:
  /// **'Zu erledigen'**
  String get overviewTodo;

  /// No description provided for @overviewTodoProblems.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song mit ChordPro-Problemen} other{{count} Songs mit ChordPro-Problemen}}'**
  String overviewTodoProblems(int count);

  /// No description provided for @overviewTodoConflicts.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song mit Sync-Konflikt} other{{count} Songs mit Sync-Konflikt}}'**
  String overviewTodoConflicts(int count);

  /// No description provided for @overviewTodoSheetMusicOnly.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song nur mit Noten (PDF)} other{{count} Songs nur mit Noten (PDF)}}'**
  String overviewTodoSheetMusicOnly(int count);

  /// No description provided for @attentionProblems.
  ///
  /// In de, this message translates to:
  /// **'ChordPro-Probleme'**
  String get attentionProblems;

  /// No description provided for @attentionConflicts.
  ///
  /// In de, this message translates to:
  /// **'Sync-Konflikte'**
  String get attentionConflicts;

  /// No description provided for @attentionSheetMusicOnly.
  ///
  /// In de, this message translates to:
  /// **'Nur Noten (PDF)'**
  String get attentionSheetMusicOnly;

  /// No description provided for @chordProConversionsTooltip.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Stelle im ChordPro umwandeln} other{{count} Stellen im ChordPro umwandeln}}'**
  String chordProConversionsTooltip(int count);

  /// No description provided for @overviewTodoConversions.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song mit möglichen Umwandlungen} other{{count} Songs mit möglichen Umwandlungen}}'**
  String overviewTodoConversions(int count);

  /// No description provided for @attentionConversions.
  ///
  /// In de, this message translates to:
  /// **'Umwandelbar'**
  String get attentionConversions;

  /// No description provided for @convertAllSongs.
  ///
  /// In de, this message translates to:
  /// **'Alle umwandeln'**
  String get convertAllSongs;

  /// No description provided for @convertAllSongsTitle.
  ///
  /// In de, this message translates to:
  /// **'Alle Songs umwandeln?'**
  String get convertAllSongsTitle;

  /// No description provided for @convertAllSongsMessage.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Der Song wird} other{Die {count} Songs werden}} für alle umgewandelt: CCLI-Direktiven und Abschnitts-Beschriftungen nach der ChordPro-Spezifikation, CCLI-Taktzeilen als Grid, der CCLI-Footer entfernt.'**
  String convertAllSongsMessage(int count);

  /// No description provided for @songsConverted.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song umgewandelt} other{{count} Songs umgewandelt}}'**
  String songsConverted(int count);

  /// No description provided for @songConverted.
  ///
  /// In de, this message translates to:
  /// **'«{title}» umgewandelt'**
  String songConverted(String title);

  /// No description provided for @songsFilterEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Songs mehr in diesem Filter.'**
  String get songsFilterEmpty;

  /// Above the song list while a search or filter narrows it (#2199): how many of the library's songs it shows.
  ///
  /// In de, this message translates to:
  /// **'{shown} von {total, plural, =1{1 Song} other{{total} Songs}}'**
  String songsShown(int shown, int total);

  /// No description provided for @playHistory.
  ///
  /// In de, this message translates to:
  /// **'Gespielt'**
  String get playHistory;

  /// No description provided for @playHistoryOf.
  ///
  /// In de, this message translates to:
  /// **'Gespielt von {band}'**
  String playHistoryOf(String band);

  /// No description provided for @playHistoryNone.
  ///
  /// In de, this message translates to:
  /// **'{band} hat diesen Song noch in keinem vergangenen Set gespielt.'**
  String playHistoryNone(String band);

  /// No description provided for @playHistoryTotal.
  ///
  /// In de, this message translates to:
  /// **'gesamt'**
  String get playHistoryTotal;

  /// No description provided for @playHistoryLastYear.
  ///
  /// In de, this message translates to:
  /// **'letzte 12 Monate'**
  String get playHistoryLastYear;

  /// No description provided for @playHistoryLast.
  ///
  /// In de, this message translates to:
  /// **'zuletzt'**
  String get playHistoryLast;

  /// No description provided for @playHistoryFirst.
  ///
  /// In de, this message translates to:
  /// **'Erstmals am {date}'**
  String playHistoryFirst(String date);

  /// No description provided for @playHistoryShowAll.
  ///
  /// In de, this message translates to:
  /// **'Alle {count} anzeigen'**
  String playHistoryShowAll(int count);

  /// No description provided for @playHistoryDiffers.
  ///
  /// In de, this message translates to:
  /// **'Hervorgehoben: eine andere Tonart als heute ({key})'**
  String playHistoryDiffers(String key);

  /// No description provided for @playHistoryApproximate.
  ///
  /// In de, this message translates to:
  /// **'≈ abgeleitet aus dem heutigen Arrangement: das Set hat keine gespeicherten Werte'**
  String get playHistoryApproximate;

  /// No description provided for @keyHistoryLast.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt {key} am {date}'**
  String keyHistoryLast(String key, String date);

  /// No description provided for @keyHistoryMostly.
  ///
  /// In de, this message translates to:
  /// **'meist {key} ({count} von {total})'**
  String keyHistoryMostly(String key, int count, int total);

  /// No description provided for @songLastPlayed.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt gespielt am {date}'**
  String songLastPlayed(String date);

  /// No description provided for @songNeverPlayed.
  ///
  /// In de, this message translates to:
  /// **'Noch nie gespielt'**
  String get songNeverPlayed;

  /// No description provided for @overviewRecentChanges.
  ///
  /// In de, this message translates to:
  /// **'Letzte Änderungen'**
  String get overviewRecentChanges;

  /// No description provided for @overviewShowAll.
  ///
  /// In de, this message translates to:
  /// **'Alle anzeigen'**
  String get overviewShowAll;

  /// No description provided for @overviewMoreSets.
  ///
  /// In de, this message translates to:
  /// **'Weitere Sets'**
  String get overviewMoreSets;

  /// No description provided for @overviewNewestSongs.
  ///
  /// In de, this message translates to:
  /// **'Neueste Songs'**
  String get overviewNewestSongs;

  /// No description provided for @recentChangesEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Änderungen von anderen in den letzten 30 Tagen.'**
  String get recentChangesEmpty;

  /// No description provided for @changeSongAdded.
  ///
  /// In de, this message translates to:
  /// **'Neuer Song'**
  String get changeSongAdded;

  /// No description provided for @changeNewSet.
  ///
  /// In de, this message translates to:
  /// **'Neues Set'**
  String get changeNewSet;

  /// No description provided for @changeSongText.
  ///
  /// In de, this message translates to:
  /// **'Text geändert'**
  String get changeSongText;

  /// No description provided for @changeSongAttachment.
  ///
  /// In de, this message translates to:
  /// **'Anhang geändert'**
  String get changeSongAttachment;

  /// No description provided for @changeSongTextAndAttachment.
  ///
  /// In de, this message translates to:
  /// **'Text und Anhang geändert'**
  String get changeSongTextAndAttachment;

  /// No description provided for @changeSetAdded.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song hinzugefügt} other{{count} Songs hinzugefügt}}'**
  String changeSetAdded(int count);

  /// No description provided for @changeSetRemoved.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song entfernt} other{{count} Songs entfernt}}'**
  String changeSetRemoved(int count);

  /// No description provided for @changeSetAlsoRemoved.
  ///
  /// In de, this message translates to:
  /// **'{count} entfernt'**
  String changeSetAlsoRemoved(int count);

  /// No description provided for @changeSetSequence.
  ///
  /// In de, this message translates to:
  /// **'Ablauf von {songs} geändert'**
  String changeSetSequence(String songs);

  /// No description provided for @changeQuoted.
  ///
  /// In de, this message translates to:
  /// **'«{title}»'**
  String changeQuoted(String title);

  /// No description provided for @changeBy.
  ///
  /// In de, this message translates to:
  /// **'von {name}'**
  String changeBy(String name);

  /// Tooltip of the song tile hint: a set of another band of the organization with the song (ADR-0081)
  ///
  /// In de, this message translates to:
  /// **'{band}: {set} am {date}'**
  String otherBandGigTooltip(String band, String set, String date);

  /// Sets tab button and title: the sets of the other bands of the organization, read-only (ADR-0081)
  ///
  /// In de, this message translates to:
  /// **'Sets anderer Bands'**
  String get otherBandSets;

  /// No description provided for @otherBandSetsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Die anderen Bands der Organisation haben keine Sets aus den letzten 12 Monaten und keine geplanten.'**
  String get otherBandSetsEmpty;

  /// No description provided for @otherBandSetsAllBands.
  ///
  /// In de, this message translates to:
  /// **'Alle Bands'**
  String get otherBandSetsAllBands;

  /// No description provided for @otherBandSetReadOnly.
  ///
  /// In de, this message translates to:
  /// **'Nur ansehen: ein Set von {band}'**
  String otherBandSetReadOnly(String band);

  /// No description provided for @otherBandSetCopy.
  ///
  /// In de, this message translates to:
  /// **'Als neues Set kopieren'**
  String get otherBandSetCopy;

  /// No description provided for @otherBandSetCopyTo.
  ///
  /// In de, this message translates to:
  /// **'Kopieren in'**
  String get otherBandSetCopyTo;

  /// No description provided for @otherBandSetCopied.
  ///
  /// In de, this message translates to:
  /// **'Als neues Set in {band} kopiert. Lege Datum und Besetzung fest.'**
  String otherBandSetCopied(String band);

  /// No description provided for @otherBandSetGone.
  ///
  /// In de, this message translates to:
  /// **'Dieses Set ist nicht mehr verfügbar.'**
  String get otherBandSetGone;

  /// No description provided for @repertoire.
  ///
  /// In de, this message translates to:
  /// **'Repertoire'**
  String get repertoire;

  /// No description provided for @repertoireOf.
  ///
  /// In de, this message translates to:
  /// **'Repertoire von {band}'**
  String repertoireOf(String band);

  /// No description provided for @repertoireScope.
  ///
  /// In de, this message translates to:
  /// **'Band oder Organisation wählen'**
  String get repertoireScope;

  /// No description provided for @repertoireAllBands.
  ///
  /// In de, this message translates to:
  /// **'Ganze Organisation'**
  String get repertoireAllBands;

  /// No description provided for @repertoirePeriod.
  ///
  /// In de, this message translates to:
  /// **'Zeitraum'**
  String get repertoirePeriod;

  /// No description provided for @repertoirePeriodChoose.
  ///
  /// In de, this message translates to:
  /// **'Zeitraum wählen …'**
  String get repertoirePeriodChoose;

  /// No description provided for @repertoireLeastPlayed.
  ///
  /// In de, this message translates to:
  /// **'Am wenigsten gespielt'**
  String get repertoireLeastPlayed;

  /// No description provided for @repertoireEmptyOrg.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Band der Organisation hat Songs in vergangenen Sets gespielt.'**
  String get repertoireEmptyOrg;

  /// No description provided for @repertoireNeverPlayedOrgHint.
  ///
  /// In de, this message translates to:
  /// **'Songs der Bibliothek, die in keinem vergangenen Set einer Band waren'**
  String get repertoireNeverPlayedOrgHint;

  /// No description provided for @repertoireLastYear.
  ///
  /// In de, this message translates to:
  /// **'12 Monate'**
  String get repertoireLastYear;

  /// No description provided for @repertoireAllTime.
  ///
  /// In de, this message translates to:
  /// **'Gesamt'**
  String get repertoireAllTime;

  /// No description provided for @repertoireMostPlayed.
  ///
  /// In de, this message translates to:
  /// **'Meistgespielt'**
  String get repertoireMostPlayed;

  /// No description provided for @repertoireStale.
  ///
  /// In de, this message translates to:
  /// **'Länger nicht gespielt'**
  String get repertoireStale;

  /// No description provided for @repertoireStaleHint.
  ///
  /// In de, this message translates to:
  /// **'{months, plural, =1{Zuletzt vor mehr als einem Monat gespielt} other{Zuletzt vor mehr als {months} Monaten gespielt}}'**
  String repertoireStaleHint(int months);

  /// No description provided for @playedFilter.
  ///
  /// In de, this message translates to:
  /// **'Gespielt'**
  String get playedFilter;

  /// No description provided for @playedAll.
  ///
  /// In de, this message translates to:
  /// **'Alle'**
  String get playedAll;

  /// No description provided for @filterByPlayed.
  ///
  /// In de, this message translates to:
  /// **'Nach Einsätzen der Band filtern'**
  String get filterByPlayed;

  /// No description provided for @repertoireNeverPlayed.
  ///
  /// In de, this message translates to:
  /// **'Nie gespielt'**
  String get repertoireNeverPlayed;

  /// No description provided for @repertoireNeverPlayedHint.
  ///
  /// In de, this message translates to:
  /// **'Songs der Bibliothek, die in keinem vergangenen Set der Band waren'**
  String get repertoireNeverPlayedHint;

  /// No description provided for @repertoireNone.
  ///
  /// In de, this message translates to:
  /// **'Keine'**
  String get repertoireNone;

  /// No description provided for @repertoireEmpty.
  ///
  /// In de, this message translates to:
  /// **'Die Band hat noch keine Songs in vergangenen Sets gespielt.'**
  String get repertoireEmpty;

  /// No description provided for @repertoirePlays.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1-mal} other{{count}-mal}}'**
  String repertoirePlays(int count);

  /// No description provided for @repertoireThreshold.
  ///
  /// In de, this message translates to:
  /// **'Wann gilt ein Song als länger nicht gespielt?'**
  String get repertoireThreshold;

  /// No description provided for @repertoireMonths.
  ///
  /// In de, this message translates to:
  /// **'{months, plural, =1{Nach 1 Monat} other{Nach {months} Monaten}}'**
  String repertoireMonths(int months);

  /// No description provided for @repertoireDefault.
  ///
  /// In de, this message translates to:
  /// **'Standard: nach {months} Monaten'**
  String repertoireDefault(int months);

  /// No description provided for @sortByLastPlayed.
  ///
  /// In de, this message translates to:
  /// **'Zuletzt gespielt'**
  String get sortByLastPlayed;

  /// No description provided for @playHistoryOtherBands.
  ///
  /// In de, this message translates to:
  /// **'Andere Bands'**
  String get playHistoryOtherBands;

  /// No description provided for @playHistoryFetched.
  ///
  /// In de, this message translates to:
  /// **'Stand: {date}'**
  String playHistoryFetched(String date);

  /// No description provided for @libraryUsage.
  ///
  /// In de, this message translates to:
  /// **'Bibliothek · Nutzung'**
  String get libraryUsage;

  /// No description provided for @libraryUsageSummary.
  ///
  /// In de, this message translates to:
  /// **'{count} von {total} Songs spielt keine Band'**
  String libraryUsageSummary(int count, int total);

  /// No description provided for @libraryUsageHint.
  ///
  /// In de, this message translates to:
  /// **'Songs, die in keinem vergangenen Set einer Band der Organisation waren. Was keine Band mehr braucht, kannst du in den Papierkorb legen.'**
  String get libraryUsageHint;

  /// No description provided for @libraryUsageNotLoaded.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht geladen: Synchronisiere einmal mit Verbindung zum Server.'**
  String get libraryUsageNotLoaded;

  /// No description provided for @libraryUsageAllPlayed.
  ///
  /// In de, this message translates to:
  /// **'Jeder Song der Bibliothek wurde schon von einer Band gespielt.'**
  String get libraryUsageAllPlayed;

  /// No description provided for @syncHintSongChanged.
  ///
  /// In de, this message translates to:
  /// **'«{title}» wurde von {name} geändert.'**
  String syncHintSongChanged(String title, String name);

  /// No description provided for @syncHintSongDeleted.
  ///
  /// In de, this message translates to:
  /// **'«{title}» wurde von {name} gelöscht.'**
  String syncHintSongDeleted(String title, String name);

  /// No description provided for @syncHintSetChanged.
  ///
  /// In de, this message translates to:
  /// **'Das Set «{title}» wurde von {name} geändert.'**
  String syncHintSetChanged(String title, String name);

  /// No description provided for @syncHintSetDeleted.
  ///
  /// In de, this message translates to:
  /// **'Das Set «{title}» wurde von {name} gelöscht.'**
  String syncHintSetDeleted(String title, String name);

  /// No description provided for @syncHintSongChangedAnonymous.
  ///
  /// In de, this message translates to:
  /// **'«{title}» wurde von jemand anderem geändert.'**
  String syncHintSongChangedAnonymous(String title);

  /// No description provided for @syncHintSongDeletedAnonymous.
  ///
  /// In de, this message translates to:
  /// **'«{title}» wurde von jemand anderem gelöscht.'**
  String syncHintSongDeletedAnonymous(String title);

  /// No description provided for @syncHintSetChangedAnonymous.
  ///
  /// In de, this message translates to:
  /// **'Das Set «{title}» wurde von jemand anderem geändert.'**
  String syncHintSetChangedAnonymous(String title);

  /// No description provided for @syncHintSetDeletedAnonymous.
  ///
  /// In de, this message translates to:
  /// **'Das Set «{title}» wurde von jemand anderem gelöscht.'**
  String syncHintSetDeletedAnonymous(String title);

  /// No description provided for @syncHintAfterLive.
  ///
  /// In de, this message translates to:
  /// **'Während du live gespielt hast: {changes}.'**
  String syncHintAfterLive(String changes);

  /// No description provided for @syncHintSongsChanged.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song geändert} other{{count} Songs geändert}}'**
  String syncHintSongsChanged(int count);

  /// No description provided for @syncHintSongsDeleted.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song gelöscht} other{{count} Songs gelöscht}}'**
  String syncHintSongsDeleted(int count);

  /// No description provided for @syncHintSetsChanged.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Set geändert} other{{count} Sets geändert}}'**
  String syncHintSetsChanged(int count);

  /// No description provided for @syncHintSetsDeleted.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Set gelöscht} other{{count} Sets gelöscht}}'**
  String syncHintSetsDeleted(int count);

  /// No description provided for @syncHintShowChanges.
  ///
  /// In de, this message translates to:
  /// **'Anzeigen'**
  String get syncHintShowChanges;

  /// No description provided for @setExportTitle.
  ///
  /// In de, this message translates to:
  /// **'Set exportieren'**
  String get setExportTitle;

  /// No description provided for @setExportHint.
  ///
  /// In de, this message translates to:
  /// **'Das ZIP enthält die ChordPro-Dateien der Songs und eine Beschreibung, mit der setDING das Set wieder als Set importiert.'**
  String get setExportHint;

  /// No description provided for @setArchiveArrangements.
  ///
  /// In de, this message translates to:
  /// **'Band-Arrangements der Songs (Tonart, Abfolge, Tempo)'**
  String get setArchiveArrangements;

  /// No description provided for @setArchiveSetSettings.
  ///
  /// In de, this message translates to:
  /// **'Tonart und Songablauf der Songs in diesem Set'**
  String get setArchiveSetSettings;

  /// No description provided for @setArchiveAttachments.
  ///
  /// In de, this message translates to:
  /// **'Anhänge (PDFs, Bilder)'**
  String get setArchiveAttachments;

  /// No description provided for @setArchivePersonal.
  ///
  /// In de, this message translates to:
  /// **'Meine persönlichen Anpassungen und Notizen'**
  String get setArchivePersonal;

  /// No description provided for @setArchivePersonalHint.
  ///
  /// In de, this message translates to:
  /// **'Lass das aus, wenn du die Datei weitergibst.'**
  String get setArchivePersonalHint;

  /// No description provided for @setExportStart.
  ///
  /// In de, this message translates to:
  /// **'Exportieren'**
  String get setExportStart;

  /// No description provided for @exportMenu.
  ///
  /// In de, this message translates to:
  /// **'Exportieren …'**
  String get exportMenu;

  /// No description provided for @exportFormat.
  ///
  /// In de, this message translates to:
  /// **'Format'**
  String get exportFormat;

  /// No description provided for @exportFormatChordPro.
  ///
  /// In de, this message translates to:
  /// **'ChordPro-Datei'**
  String get exportFormatChordPro;

  /// No description provided for @exportFormatChordProHint.
  ///
  /// In de, this message translates to:
  /// **'Für andere Apps, ohne Anhänge und Arrangements'**
  String get exportFormatChordProHint;

  /// No description provided for @exportFormatSetListPdf.
  ///
  /// In de, this message translates to:
  /// **'Set-Liste als PDF'**
  String get exportFormatSetListPdf;

  /// No description provided for @exportFormatSetListPdfHint.
  ///
  /// In de, this message translates to:
  /// **'Zum Ausdrucken'**
  String get exportFormatSetListPdfHint;

  /// No description provided for @exportFormatArchive.
  ///
  /// In de, this message translates to:
  /// **'setDING-Archiv (ZIP)'**
  String get exportFormatArchive;

  /// No description provided for @exportFormatArchiveHint.
  ///
  /// In de, this message translates to:
  /// **'Zum Importieren in setDING, wahlweise mit Anhängen und Arrangements'**
  String get exportFormatArchiveHint;

  /// No description provided for @songExportHintChordPro.
  ///
  /// In de, this message translates to:
  /// **'Die ChordPro-Datei enthält Text und Akkorde des Songs und lässt sich in jeder App öffnen, die ChordPro kennt.'**
  String get songExportHintChordPro;

  /// No description provided for @setExportHintPdf.
  ///
  /// In de, this message translates to:
  /// **'Die Set-Liste zeigt jeden Song mit Tonart, Tempo und Ablauf, zum Ausdrucken für die Bühne.'**
  String get setExportHintPdf;

  /// No description provided for @setImport.
  ///
  /// In de, this message translates to:
  /// **'Set importieren'**
  String get setImport;

  /// No description provided for @setImportFromFile.
  ///
  /// In de, this message translates to:
  /// **'Aus Datei importieren …'**
  String get setImportFromFile;

  /// No description provided for @setImportTitle.
  ///
  /// In de, this message translates to:
  /// **'Set importieren'**
  String get setImportTitle;

  /// No description provided for @setImportBand.
  ///
  /// In de, this message translates to:
  /// **'Band'**
  String get setImportBand;

  /// No description provided for @setImportNoBand.
  ///
  /// In de, this message translates to:
  /// **'In dieser Bibliothek gibt es keine Band, deren Sets du verwalten darfst.'**
  String get setImportNoBand;

  /// No description provided for @setImportExisting.
  ///
  /// In de, this message translates to:
  /// **'Die Band hat dieses Set schon als «{name}».'**
  String setImportExisting(String name);

  /// No description provided for @setImportReplace.
  ///
  /// In de, this message translates to:
  /// **'Ersetzen'**
  String get setImportReplace;

  /// No description provided for @setImportCopy.
  ///
  /// In de, this message translates to:
  /// **'Als Kopie hinzufügen'**
  String get setImportCopy;

  /// No description provided for @setImportOverwriteArrangements.
  ///
  /// In de, this message translates to:
  /// **'Band-Arrangements von {count, plural, =1{1 Song} other{{count} Songs}} überschreiben'**
  String setImportOverwriteArrangements(int count);

  /// No description provided for @setImportDone.
  ///
  /// In de, this message translates to:
  /// **'Set importiert'**
  String get setImportDone;

  /// No description provided for @setImportReplaced.
  ///
  /// In de, this message translates to:
  /// **'Das bestehende Set wurde ersetzt.'**
  String get setImportReplaced;

  /// No description provided for @setImportResultArrangements.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Band-Arrangement gespeichert} other{{count} Band-Arrangements gespeichert}}'**
  String setImportResultArrangements(int count);

  /// No description provided for @setImportResultMissing.
  ///
  /// In de, this message translates to:
  /// **'Nicht in der Bibliothek, im Set als Text:'**
  String get setImportResultMissing;

  /// No description provided for @setImportOpen.
  ///
  /// In de, this message translates to:
  /// **'Set öffnen'**
  String get setImportOpen;

  /// No description provided for @setImportMissingNote.
  ///
  /// In de, this message translates to:
  /// **'Fehlt: {title}'**
  String setImportMissingNote(String title);

  /// No description provided for @setArchiveInvalid.
  ///
  /// In de, this message translates to:
  /// **'Diese Datei ist kein exportiertes Set.'**
  String get setArchiveInvalid;

  /// No description provided for @setArchiveNewer.
  ///
  /// In de, this message translates to:
  /// **'Dieses Set wurde mit einer neueren Version von setDING exportiert. Aktualisiere die App, um es zu importieren.'**
  String get setArchiveNewer;

  /// No description provided for @setImportFrom.
  ///
  /// In de, this message translates to:
  /// **'von {band} · {songs, plural, =0{keine Songs} =1{1 Song} other{{songs} Songs}}'**
  String setImportFrom(String band, int songs);

  /// No description provided for @setImportHeadingTarget.
  ///
  /// In de, this message translates to:
  /// **'Ziel'**
  String get setImportHeadingTarget;

  /// No description provided for @setImportHeadingExisting.
  ///
  /// In de, this message translates to:
  /// **'Set schon vorhanden'**
  String get setImportHeadingExisting;

  /// No description provided for @setImportHeadingSongs.
  ///
  /// In de, this message translates to:
  /// **'Songs'**
  String get setImportHeadingSongs;

  /// No description provided for @setImportHeadingInclude.
  ///
  /// In de, this message translates to:
  /// **'Übernehmen'**
  String get setImportHeadingInclude;

  /// No description provided for @setExportHeadingInclude.
  ///
  /// In de, this message translates to:
  /// **'Ins Archiv'**
  String get setExportHeadingInclude;

  /// No description provided for @setImportNewName.
  ///
  /// In de, this message translates to:
  /// **'Wird angelegt als «{name}».'**
  String setImportNewName(String name);

  /// No description provided for @setImportSongsHere.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 schon hier mit gleichem Text} other{{count} schon hier mit gleichem Text}}'**
  String setImportSongsHere(int count);

  /// No description provided for @setImportSongsNew.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 neu, kommt in die Bibliothek} other{{count} neu, kommen in die Bibliothek}}'**
  String setImportSongsNew(int count);

  /// No description provided for @setImportSongsDiffering.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 hier mit anderem Text} other{{count} hier mit anderem Text}}'**
  String setImportSongsDiffering(int count);

  /// No description provided for @setImportSongsMissing.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 nicht in der Bibliothek – du darfst keine Songs hinzufügen, es wird Text im Set} other{{count} nicht in der Bibliothek – du darfst keine Songs hinzufügen, sie werden Text im Set}}'**
  String setImportSongsMissing(int count);

  /// No description provided for @setImportKeep.
  ///
  /// In de, this message translates to:
  /// **'Bestehende behalten'**
  String get setImportKeep;

  /// No description provided for @setImportAddAll.
  ///
  /// In de, this message translates to:
  /// **'Zusätzlich importieren'**
  String get setImportAddAll;

  /// No description provided for @setImportCopyName.
  ///
  /// In de, this message translates to:
  /// **'{name} (Kopie)'**
  String setImportCopyName(String name);

  /// No description provided for @setImportCopyNameNumbered.
  ///
  /// In de, this message translates to:
  /// **'{name} (Kopie {number})'**
  String setImportCopyNameNumbered(String name, int number);

  /// No description provided for @keyboardShortcuts.
  ///
  /// In de, this message translates to:
  /// **'Tastenkürzel'**
  String get keyboardShortcuts;

  /// No description provided for @shortcutsEverywhere.
  ///
  /// In de, this message translates to:
  /// **'Überall'**
  String get shortcutsEverywhere;

  /// No description provided for @shortcutsSong.
  ///
  /// In de, this message translates to:
  /// **'Song'**
  String get shortcutsSong;

  /// No description provided for @shortcutsSet.
  ///
  /// In de, this message translates to:
  /// **'Set'**
  String get shortcutsSet;

  /// No description provided for @shortcutsSongList.
  ///
  /// In de, this message translates to:
  /// **'Songliste'**
  String get shortcutsSongList;

  /// No description provided for @shortcutsLive.
  ///
  /// In de, this message translates to:
  /// **'Live-Modus'**
  String get shortcutsLive;

  /// No description provided for @shortcutBack.
  ///
  /// In de, this message translates to:
  /// **'Zurück'**
  String get shortcutBack;

  /// No description provided for @shortcutHelp.
  ///
  /// In de, this message translates to:
  /// **'Tastenkürzel anzeigen'**
  String get shortcutHelp;

  /// No description provided for @shortcutEditSong.
  ///
  /// In de, this message translates to:
  /// **'Song bearbeiten'**
  String get shortcutEditSong;

  /// No description provided for @shortcutEditSet.
  ///
  /// In de, this message translates to:
  /// **'Set bearbeiten'**
  String get shortcutEditSet;

  /// No description provided for @shortcutLive.
  ///
  /// In de, this message translates to:
  /// **'Live-Modus starten'**
  String get shortcutLive;

  /// No description provided for @shortcutTranspose.
  ///
  /// In de, this message translates to:
  /// **'Höher / tiefer transponieren'**
  String get shortcutTranspose;

  /// No description provided for @shortcutPreviousNextSong.
  ///
  /// In de, this message translates to:
  /// **'Vorheriger / nächster Song des Sets'**
  String get shortcutPreviousNextSong;

  /// No description provided for @shortcutSearch.
  ///
  /// In de, this message translates to:
  /// **'Songs durchsuchen'**
  String get shortcutSearch;

  /// No description provided for @shortcutNextPage.
  ///
  /// In de, this message translates to:
  /// **'Nächste Seite'**
  String get shortcutNextPage;

  /// No description provided for @shortcutPreviousPage.
  ///
  /// In de, this message translates to:
  /// **'Vorherige Seite'**
  String get shortcutPreviousPage;

  /// No description provided for @shortcutBeat.
  ///
  /// In de, this message translates to:
  /// **'Takt starten / stoppen'**
  String get shortcutBeat;

  /// No description provided for @shortcutKeyPageDown.
  ///
  /// In de, this message translates to:
  /// **'Bild ab'**
  String get shortcutKeyPageDown;

  /// No description provided for @shortcutKeyPageUp.
  ///
  /// In de, this message translates to:
  /// **'Bild auf'**
  String get shortcutKeyPageUp;

  /// No description provided for @shortcutKeySpace.
  ///
  /// In de, this message translates to:
  /// **'Leertaste'**
  String get shortcutKeySpace;

  /// No description provided for @shortcutCloseSelection.
  ///
  /// In de, this message translates to:
  /// **'Auswahl schliessen'**
  String get shortcutCloseSelection;

  /// No description provided for @settingsHeadingLanguageTheme.
  ///
  /// In de, this message translates to:
  /// **'Sprache & Design'**
  String get settingsHeadingLanguageTheme;

  /// No description provided for @settingsHeadingEditor.
  ///
  /// In de, this message translates to:
  /// **'Editor'**
  String get settingsHeadingEditor;

  /// No description provided for @settingsHeadingAdvanced.
  ///
  /// In de, this message translates to:
  /// **'Erweitert'**
  String get settingsHeadingAdvanced;

  /// No description provided for @settingsHeadingChords.
  ///
  /// In de, this message translates to:
  /// **'Akkorde'**
  String get settingsHeadingChords;

  /// No description provided for @settingsHeadingContent.
  ///
  /// In de, this message translates to:
  /// **'Inhalt'**
  String get settingsHeadingContent;

  /// No description provided for @settingsHeadingSetNotes.
  ///
  /// In de, this message translates to:
  /// **'Set & Notizen'**
  String get settingsHeadingSetNotes;

  /// No description provided for @settingsHeadingInstrument.
  ///
  /// In de, this message translates to:
  /// **'Instrument & Stimme'**
  String get settingsHeadingInstrument;

  /// No description provided for @settingsHeadingScreen.
  ///
  /// In de, this message translates to:
  /// **'Bildschirm'**
  String get settingsHeadingScreen;

  /// No description provided for @settingsHeadingControls.
  ///
  /// In de, this message translates to:
  /// **'Bedienung'**
  String get settingsHeadingControls;

  /// No description provided for @settingsHeadingClick.
  ///
  /// In de, this message translates to:
  /// **'Klick auf diesem Gerät'**
  String get settingsHeadingClick;

  /// No description provided for @settingsHeadingBackup.
  ///
  /// In de, this message translates to:
  /// **'Sicherung'**
  String get settingsHeadingBackup;

  /// No description provided for @settingsHeadingThisDevice.
  ///
  /// In de, this message translates to:
  /// **'Dieses Gerät'**
  String get settingsHeadingThisDevice;

  /// No description provided for @settingsHeadingHelp.
  ///
  /// In de, this message translates to:
  /// **'Hilfe & Info'**
  String get settingsHeadingHelp;

  /// No description provided for @settingsHeadingConnection.
  ///
  /// In de, this message translates to:
  /// **'Verbindung'**
  String get settingsHeadingConnection;

  /// No description provided for @settingsHeadingKeyboard.
  ///
  /// In de, this message translates to:
  /// **'Keyboard'**
  String get settingsHeadingKeyboard;

  /// No description provided for @settingsHeadingStyle.
  ///
  /// In de, this message translates to:
  /// **'Stil'**
  String get settingsHeadingStyle;

  /// No description provided for @settingsHeadingPrototypes.
  ///
  /// In de, this message translates to:
  /// **'Prototypen'**
  String get settingsHeadingPrototypes;

  /// No description provided for @songExportTitle.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Song exportieren} other{{count} Songs exportieren}}'**
  String songExportTitle(int count);

  /// No description provided for @songExportHint.
  ///
  /// In de, this message translates to:
  /// **'Das ZIP enthält die ChordPro-Dateien und eine Beschreibung, mit der setDING die Songs wieder importiert, dazu, was du unten auswählst.'**
  String get songExportHint;

  /// No description provided for @songExportArrangements.
  ///
  /// In de, this message translates to:
  /// **'Arrangements von «{band}» (Tonart, Ablauf, Tempo)'**
  String songExportArrangements(String band);

  /// No description provided for @songImportTitle.
  ///
  /// In de, this message translates to:
  /// **'Songs importieren'**
  String get songImportTitle;

  /// No description provided for @songImportFrom.
  ///
  /// In de, this message translates to:
  /// **'aus {library} · {count, plural, =1{1 Song} other{{count} Songs}}'**
  String songImportFrom(String library, int count);

  /// No description provided for @songImportLibrary.
  ///
  /// In de, this message translates to:
  /// **'In die Bibliothek «{name}»'**
  String songImportLibrary(String name);

  /// No description provided for @songImportArrangementsBand.
  ///
  /// In de, this message translates to:
  /// **'Band für die Arrangements'**
  String get songImportArrangementsBand;

  /// No description provided for @songImportNoBand.
  ///
  /// In de, this message translates to:
  /// **'In dieser Bibliothek gibt es keine Band, deren Arrangements du ändern darfst.'**
  String get songImportNoBand;

  /// No description provided for @songImportDone.
  ///
  /// In de, this message translates to:
  /// **'Songs importiert'**
  String get songImportDone;

  /// No description provided for @songArchiveNewer.
  ///
  /// In de, this message translates to:
  /// **'Diese Songs wurden mit einer neueren Version von setDING exportiert. Aktualisiere die App, um sie zu importieren.'**
  String get songArchiveNewer;

  /// No description provided for @archiveImportAttachmentsAdded.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Anhang wird} other{{count} Anhänge werden}} bei Songs ergänzt, die schon hier sind'**
  String archiveImportAttachmentsAdded(int count);

  /// No description provided for @archiveResultCompleted.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Anhang} other{{count} Anhänge}} bei vorhandenen Songs ergänzt'**
  String archiveResultCompleted(int count);

  /// No description provided for @songLanguageName.
  ///
  /// In de, this message translates to:
  /// **'{language, select, de{Deutsch} gsw{Schweizerdeutsch} en{Englisch} fr{Französisch} it{Italienisch} es{Spanisch} pt{Portugiesisch} nl{Niederländisch} other{Andere}}'**
  String songLanguageName(String language);

  /// No description provided for @songLanguageShort.
  ///
  /// In de, this message translates to:
  /// **'{language, select, de{DE} gsw{CH} en{EN} fr{FR} it{IT} es{ES} pt{PT} nl{NL} other{–}}'**
  String songLanguageShort(String language);

  /// No description provided for @songLanguage.
  ///
  /// In de, this message translates to:
  /// **'Sprache'**
  String get songLanguage;

  /// No description provided for @songLanguageMenu.
  ///
  /// In de, this message translates to:
  /// **'Sprache …'**
  String get songLanguageMenu;

  /// No description provided for @allLanguages.
  ///
  /// In de, this message translates to:
  /// **'Alle Sprachen'**
  String get allLanguages;

  /// No description provided for @noLanguage.
  ///
  /// In de, this message translates to:
  /// **'Keine Sprache'**
  String get noLanguage;

  /// No description provided for @filterByLanguage.
  ///
  /// In de, this message translates to:
  /// **'Nach Sprache filtern'**
  String get filterByLanguage;

  /// No description provided for @songLanguageAutomatic.
  ///
  /// In de, this message translates to:
  /// **'Automatisch: {language}'**
  String songLanguageAutomatic(String language);

  /// No description provided for @songLanguageNotDetected.
  ///
  /// In de, this message translates to:
  /// **'Automatisch (nicht erkannt)'**
  String get songLanguageNotDetected;

  /// No description provided for @songLanguageAutomaticHint.
  ///
  /// In de, this message translates to:
  /// **'Aus dem Liedtext erkannt; eine Wahl von Hand gilt immer.'**
  String get songLanguageAutomaticHint;

  /// No description provided for @songLanguageDetectedTooltip.
  ///
  /// In de, this message translates to:
  /// **'{language} (aus dem Text erkannt)'**
  String songLanguageDetectedTooltip(String language);

  /// No description provided for @songLanguageByHandTooltip.
  ///
  /// In de, this message translates to:
  /// **'{language} (von Hand gesetzt)'**
  String songLanguageByHandTooltip(String language);

  /// No description provided for @languageVersions.
  ///
  /// In de, this message translates to:
  /// **'Versionen'**
  String get languageVersions;

  /// No description provided for @linkLanguageVersion.
  ///
  /// In de, this message translates to:
  /// **'Versionen …'**
  String get linkLanguageVersion;

  /// No description provided for @unlinkLanguageVersion.
  ///
  /// In de, this message translates to:
  /// **'Aus den Versionen lösen'**
  String get unlinkLanguageVersion;

  /// No description provided for @createVersion.
  ///
  /// In de, this message translates to:
  /// **'Version erstellen …'**
  String get createVersion;

  /// No description provided for @createVersionTitle.
  ///
  /// In de, this message translates to:
  /// **'Neue Version von {title}'**
  String createVersionTitle(String title);

  /// No description provided for @languageVersionPickerEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine weiteren Songs, die du verknüpfen darfst'**
  String get languageVersionPickerEmpty;

  /// No description provided for @languageVersionsOf.
  ///
  /// In de, this message translates to:
  /// **'Versionen von {title}'**
  String languageVersionsOf(String title);

  /// No description provided for @languageVersionsChosen.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Verknüpfte Versionen} other{Verknüpfte Versionen ({count})}}'**
  String languageVersionsChosen(int count);

  /// No description provided for @languageVersionsChosenEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine anderen Versionen. Wähle Songs aus der Bibliothek.'**
  String get languageVersionsChosenEmpty;

  /// No description provided for @languageVersionsSaved.
  ///
  /// In de, this message translates to:
  /// **'Versionen gespeichert'**
  String get languageVersionsSaved;

  /// No description provided for @languageVersionsNotAllowed.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Ein Song wurde nicht verknüpft: Du darfst seine anderen Versionen nicht ändern.} other{{count} Songs wurden nicht verknüpft: Du darfst ihre anderen Versionen nicht ändern.}}'**
  String languageVersionsNotAllowed(int count);

  /// No description provided for @languageVersionUnlinked.
  ///
  /// In de, this message translates to:
  /// **'Aus den Versionen gelöst'**
  String get languageVersionUnlinked;

  /// No description provided for @otherLanguageVersionsTooltip.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Eine weitere Version} other{{count} weitere Versionen}}'**
  String otherLanguageVersionsTooltip(int count);

  /// No description provided for @switchLanguageVersion.
  ///
  /// In de, this message translates to:
  /// **'Version wechseln …'**
  String get switchLanguageVersion;

  /// No description provided for @switchedLanguageVersion.
  ///
  /// In de, this message translates to:
  /// **'Gewechselt zu: {version}'**
  String switchedLanguageVersion(String version);

  /// No description provided for @switchedLanguageVersionKey.
  ///
  /// In de, this message translates to:
  /// **'Gewechselt zu: {version}, im Set in {newKey} statt {oldKey}'**
  String switchedLanguageVersionKey(
    String version,
    String newKey,
    String oldKey,
  );

  /// No description provided for @switchedLanguageVersionSequence.
  ///
  /// In de, this message translates to:
  /// **'Die eigene Reihenfolge des Sets passt nicht zur neuen Version und wurde entfernt.'**
  String get switchedLanguageVersionSequence;

  /// No description provided for @languageVersionInSet.
  ///
  /// In de, this message translates to:
  /// **'{title} · im Set in {key}'**
  String languageVersionInSet(String title, String key);

  /// No description provided for @switchLanguageVersionTitle.
  ///
  /// In de, this message translates to:
  /// **'Version wechseln'**
  String get switchLanguageVersionTitle;

  /// No description provided for @versionLabel.
  ///
  /// In de, this message translates to:
  /// **'Bezeichnung'**
  String get versionLabel;

  /// No description provided for @versionLabelOf.
  ///
  /// In de, this message translates to:
  /// **'Bezeichnung für {title}'**
  String versionLabelOf(String title);

  /// No description provided for @versionLabelField.
  ///
  /// In de, this message translates to:
  /// **'Bezeichnung (optional)'**
  String get versionLabelField;

  /// No description provided for @versionLabelSet.
  ///
  /// In de, this message translates to:
  /// **'Bezeichnung …'**
  String get versionLabelSet;

  /// No description provided for @versionThisSong.
  ///
  /// In de, this message translates to:
  /// **'Dieser Song'**
  String get versionThisSong;

  /// No description provided for @versionLabelAcoustic.
  ///
  /// In de, this message translates to:
  /// **'Akustik'**
  String get versionLabelAcoustic;

  /// No description provided for @versionLabelShort.
  ///
  /// In de, this message translates to:
  /// **'Kurz'**
  String get versionLabelShort;

  /// No description provided for @versionLabelSimplified.
  ///
  /// In de, this message translates to:
  /// **'Vereinfacht'**
  String get versionLabelSimplified;

  /// No description provided for @versionLabelLive.
  ///
  /// In de, this message translates to:
  /// **'Live'**
  String get versionLabelLive;

  /// No description provided for @versionLabelTooltip.
  ///
  /// In de, this message translates to:
  /// **'Bezeichnung: {label}'**
  String versionLabelTooltip(String label);

  /// No description provided for @adjustmentOfferOne.
  ///
  /// In de, this message translates to:
  /// **'Deine Anpassungen in «{version}»: {what}. Für diese Version übernehmen?'**
  String adjustmentOfferOne(String version, String what);

  /// No description provided for @adjustmentOfferMany.
  ///
  /// In de, this message translates to:
  /// **'Andere Sprachversionen haben deine Anpassungen. Für diese Version übernehmen?'**
  String get adjustmentOfferMany;

  /// No description provided for @adjustmentKindTranspose.
  ///
  /// In de, this message translates to:
  /// **'Tonart'**
  String get adjustmentKindTranspose;

  /// No description provided for @adjustmentKindCapo.
  ///
  /// In de, this message translates to:
  /// **'Capo'**
  String get adjustmentKindCapo;

  /// No description provided for @adjustmentKindMidi.
  ///
  /// In de, this message translates to:
  /// **'Keyboard-Programm'**
  String get adjustmentKindMidi;

  /// No description provided for @adjustmentKindClick.
  ///
  /// In de, this message translates to:
  /// **'Click'**
  String get adjustmentKindClick;

  /// No description provided for @adjustmentOfferCopy.
  ///
  /// In de, this message translates to:
  /// **'Übernehmen'**
  String get adjustmentOfferCopy;

  /// No description provided for @adjustmentOfferDismiss.
  ///
  /// In de, this message translates to:
  /// **'Nein danke'**
  String get adjustmentOfferDismiss;

  /// No description provided for @adjustmentOfferPick.
  ///
  /// In de, this message translates to:
  /// **'Anpassungen übernehmen von'**
  String get adjustmentOfferPick;

  /// No description provided for @adjustmentsCopied.
  ///
  /// In de, this message translates to:
  /// **'Anpassungen von «{version}» übernommen'**
  String adjustmentsCopied(String version);

  /// No description provided for @autoBackup.
  ///
  /// In de, this message translates to:
  /// **'Automatische Sicherung'**
  String get autoBackup;

  /// No description provided for @autoBackupSwitch.
  ///
  /// In de, this message translates to:
  /// **'Automatisch sichern'**
  String get autoBackupSwitch;

  /// No description provided for @autoBackupHint.
  ///
  /// In de, this message translates to:
  /// **'Speichert die Bibliothek «Auf diesem Gerät» in einen Ordner deiner Wahl, höchstens einmal täglich nach Änderungen. Wähle einen Ordner in deinem Cloud-Speicher, damit sie auch sicher ist, wenn das Gerät verloren geht.'**
  String get autoBackupHint;

  /// No description provided for @autoBackupFolder.
  ///
  /// In de, this message translates to:
  /// **'Ordner'**
  String get autoBackupFolder;

  /// No description provided for @autoBackupFolderNone.
  ///
  /// In de, this message translates to:
  /// **'Kein Ordner gewählt'**
  String get autoBackupFolderNone;

  /// No description provided for @autoBackupChooseFolder.
  ///
  /// In de, this message translates to:
  /// **'Ordner wählen'**
  String get autoBackupChooseFolder;

  /// No description provided for @autoBackupDevice.
  ///
  /// In de, this message translates to:
  /// **'Gerätename'**
  String get autoBackupDevice;

  /// No description provided for @autoBackupDeviceHint.
  ///
  /// In de, this message translates to:
  /// **'Teil der Dateinamen, damit mehrere Geräte denselben Ordner nutzen können.'**
  String get autoBackupDeviceHint;

  /// No description provided for @autoBackupDeviceTitle.
  ///
  /// In de, this message translates to:
  /// **'Gerätename für Sicherungen'**
  String get autoBackupDeviceTitle;

  /// No description provided for @autoBackupKeep.
  ///
  /// In de, this message translates to:
  /// **'Aufbewahrte Sicherungen'**
  String get autoBackupKeep;

  /// No description provided for @autoBackupKeepHint.
  ///
  /// In de, this message translates to:
  /// **'Ältere automatische Sicherungen dieses Geräts werden aus dem Ordner gelöscht.'**
  String get autoBackupKeepHint;

  /// No description provided for @autoBackupNow.
  ///
  /// In de, this message translates to:
  /// **'Jetzt in den Ordner sichern'**
  String get autoBackupNow;

  /// No description provided for @autoBackupRunning.
  ///
  /// In de, this message translates to:
  /// **'Wird gesichert …'**
  String get autoBackupRunning;

  /// No description provided for @autoBackupNever.
  ///
  /// In de, this message translates to:
  /// **'Noch keine automatische Sicherung.'**
  String get autoBackupNever;

  /// No description provided for @autoBackupLast.
  ///
  /// In de, this message translates to:
  /// **'Letzte automatische Sicherung: {date}'**
  String autoBackupLast(String date);

  /// No description provided for @autoBackupFailed.
  ///
  /// In de, this message translates to:
  /// **'Fehlgeschlagen am {date}: {reason}'**
  String autoBackupFailed(String date, String reason);

  /// No description provided for @autoBackupErrorUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Der Ordner ist nicht erreichbar.'**
  String get autoBackupErrorUnavailable;

  /// No description provided for @autoBackupErrorPermission.
  ///
  /// In de, this message translates to:
  /// **'setDING darf nicht mehr in den Ordner schreiben. Wähle ihn erneut.'**
  String get autoBackupErrorPermission;

  /// No description provided for @autoBackupErrorFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Sicherung konnte nicht geschrieben werden.'**
  String get autoBackupErrorFailed;

  /// No description provided for @autoBackupHintFailed.
  ///
  /// In de, this message translates to:
  /// **'Automatische Sicherung fehlgeschlagen: {reason}'**
  String autoBackupHintFailed(String reason);

  /// No description provided for @autoBackupSaved.
  ///
  /// In de, this message translates to:
  /// **'Gespeichert als «{file}»'**
  String autoBackupSaved(String file);

  /// No description provided for @backupModeCopy.
  ///
  /// In de, this message translates to:
  /// **'Als Kopie hinzufügen'**
  String get backupModeCopy;

  /// No description provided for @backupModeCopyHint.
  ///
  /// In de, this message translates to:
  /// **'Songs und Sets kommen mit neuen IDs dazu; Bestehendes wird nicht verändert.'**
  String get backupModeCopyHint;

  /// No description provided for @backupModeReplace.
  ///
  /// In de, this message translates to:
  /// **'Lokale Bibliothek ersetzen'**
  String get backupModeReplace;

  /// No description provided for @backupModeReplaceHint.
  ///
  /// In de, this message translates to:
  /// **'Die Bibliothek «Auf diesem Gerät» wird genau wie in der Sicherung, z. B. auf einem neuen Gerät oder um zu einem früheren Stand zurückzukehren.'**
  String get backupModeReplaceHint;

  /// No description provided for @backupReplaceTitle.
  ///
  /// In de, this message translates to:
  /// **'Lokale Bibliothek ersetzen?'**
  String get backupReplaceTitle;

  /// No description provided for @backupReplaceFromDevice.
  ///
  /// In de, this message translates to:
  /// **'Sicherung von «{device}» vom {date}: {songs, plural, =1{1 Song} other{{songs} Songs}}, {sets, plural, =1{1 Set} other{{sets} Sets}}.'**
  String backupReplaceFromDevice(
    String device,
    String date,
    int songs,
    int sets,
  );

  /// No description provided for @backupReplaceFrom.
  ///
  /// In de, this message translates to:
  /// **'Sicherung vom {date}: {songs, plural, =1{1 Song} other{{songs} Songs}}, {sets, plural, =1{1 Set} other{{sets} Sets}}.'**
  String backupReplaceFrom(String date, int songs, int sets);

  /// No description provided for @backupReplaceNow.
  ///
  /// In de, this message translates to:
  /// **'Jetzt auf diesem Gerät: {songs, plural, =1{1 Song} other{{songs} Songs}}, {sets, plural, =1{1 Set} other{{sets} Sets}}. Sie werden entfernt, auch die im Papierkorb.'**
  String backupReplaceNow(int songs, int sets);

  /// No description provided for @backupReplaceKeeps.
  ///
  /// In de, this message translates to:
  /// **'Der Spielverlauf kommt mit den Sets der Sicherung zurück. Einstellungen und Organisationen werden nicht verändert.'**
  String get backupReplaceKeeps;

  /// No description provided for @backupReplaceSafety.
  ///
  /// In de, this message translates to:
  /// **'Zuerst eine Sicherheitskopie speichern'**
  String get backupReplaceSafety;

  /// No description provided for @backupReplaceSafetyFolder.
  ///
  /// In de, this message translates to:
  /// **'In den Ordner der automatischen Sicherung ({folder}).'**
  String backupReplaceSafetyFolder(String folder);

  /// No description provided for @backupReplaceSafetyChoose.
  ///
  /// In de, this message translates to:
  /// **'Du wählst, wo sie gespeichert wird.'**
  String get backupReplaceSafetyChoose;

  /// No description provided for @backupReplaceSafetySkip.
  ///
  /// In de, this message translates to:
  /// **'Ohne Sicherheitskopie lässt sich die jetzige Bibliothek nicht wiederherstellen.'**
  String get backupReplaceSafetySkip;

  /// No description provided for @backupReplaceAction.
  ///
  /// In de, this message translates to:
  /// **'Ersetzen'**
  String get backupReplaceAction;

  /// No description provided for @backupReplaceRunning.
  ///
  /// In de, this message translates to:
  /// **'Lokale Bibliothek wird ersetzt …'**
  String get backupReplaceRunning;

  /// No description provided for @backupReplaceDone.
  ///
  /// In de, this message translates to:
  /// **'Lokale Bibliothek ersetzt: {songs, plural, =1{1 Song} other{{songs} Songs}}, {sets, plural, =1{1 Set} other{{sets} Sets}}.'**
  String backupReplaceDone(int songs, int sets);

  /// No description provided for @backupReplaceSafetyFailed.
  ///
  /// In de, this message translates to:
  /// **'Die Sicherheitskopie konnte nicht gespeichert werden, darum wurde nichts ersetzt: {reason}'**
  String backupReplaceSafetyFailed(String reason);

  /// No description provided for @showLocalLibrary.
  ///
  /// In de, this message translates to:
  /// **'Lokale Bibliothek anzeigen'**
  String get showLocalLibrary;

  /// No description provided for @showLocalLibraryHint.
  ///
  /// In de, this message translates to:
  /// **'«Auf diesem Gerät» in den Listen der Bibliotheken und Bands. Spielst du nur in Organisationen, kannst du sie ausblenden; ihre Songs und Sets bleiben auf diesem Gerät.'**
  String get showLocalLibraryHint;

  /// No description provided for @showLocalLibrarySignedOut.
  ///
  /// In de, this message translates to:
  /// **'Ohne Anmeldung wird die lokale Bibliothek immer angezeigt.'**
  String get showLocalLibrarySignedOut;

  /// No description provided for @localLibraryHidden.
  ///
  /// In de, this message translates to:
  /// **'Die lokale Bibliothek ist ausgeblendet. Ihre {songs, plural, =1{1 Song} other{{songs} Songs}} und {sets, plural, =1{1 Set} other{{sets} Sets}} bleiben auf diesem Gerät und kommen zurück, wenn du sie wieder anzeigst.'**
  String localLibraryHidden(int songs, int sets);

  /// No description provided for @localLibraryHiddenAutoBackup.
  ///
  /// In de, this message translates to:
  /// **'Die automatische Sicherung läuft weiter; du kannst sie hier ausschalten.'**
  String get localLibraryHiddenAutoBackup;

  /// No description provided for @chordViewChords.
  ///
  /// In de, this message translates to:
  /// **'Akkorde'**
  String get chordViewChords;

  /// No description provided for @chordViewNashville.
  ///
  /// In de, this message translates to:
  /// **'Nashville'**
  String get chordViewNashville;

  /// No description provided for @chordViewNumerals.
  ///
  /// In de, this message translates to:
  /// **'Stufen'**
  String get chordViewNumerals;

  /// No description provided for @liveChordViewChords.
  ///
  /// In de, this message translates to:
  /// **'C'**
  String get liveChordViewChords;

  /// No description provided for @liveChordViewNashville.
  ///
  /// In de, this message translates to:
  /// **'1'**
  String get liveChordViewNashville;

  /// No description provided for @liveChordViewNumerals.
  ///
  /// In de, this message translates to:
  /// **'I'**
  String get liveChordViewNumerals;

  /// No description provided for @chordViewDocs.
  ///
  /// In de, this message translates to:
  /// **'So liest du Nashville-Zahlen und Stufen'**
  String get chordViewDocs;

  /// No description provided for @docsHelp.
  ///
  /// In de, this message translates to:
  /// **'Hilfe: {topic}'**
  String docsHelp(String topic);

  /// No description provided for @editorDocsTopic.
  ///
  /// In de, this message translates to:
  /// **'ChordPro-Editor'**
  String get editorDocsTopic;

  /// No description provided for @settingsDocs.
  ///
  /// In de, this message translates to:
  /// **'Anleitung'**
  String get settingsDocs;

  /// No description provided for @settingsDocsHint.
  ///
  /// In de, this message translates to:
  /// **'Die Dokumentation von setDING auf setding.app öffnen. Das Buch-Symbol oben öffnet die Seite zum gerade offenen Bereich.'**
  String get settingsDocsHint;

  /// Entry in Storage & info that opens the support page of the website (tips on Ko-fi); only in builds outside the stores (ADR-0075).
  ///
  /// In de, this message translates to:
  /// **'setDING unterstützen'**
  String get supportTitle;

  /// No description provided for @supportHint.
  ///
  /// In de, this message translates to:
  /// **'setDING ist kostenlos. Ein freiwilliges Trinkgeld über Ko-fi hilft bei den Kosten.'**
  String get supportHint;

  /// One-time hint at a start, after the app has been used for a while; only in builds outside the stores (ADR-0075).
  ///
  /// In de, this message translates to:
  /// **'Gefällt dir setDING? Ein Trinkgeld hilft, es weiterzuentwickeln.'**
  String get supportHintMessage;

  /// No description provided for @supportHintAction.
  ///
  /// In de, this message translates to:
  /// **'Unterstützen'**
  String get supportHintAction;

  /// No description provided for @overviewReadiness.
  ///
  /// In de, this message translates to:
  /// **'Bühnencheck'**
  String get overviewReadiness;

  /// No description provided for @readinessAllSet.
  ///
  /// In de, this message translates to:
  /// **'Alles bereit für «{set}»'**
  String readinessAllSet(String set);

  /// No description provided for @readinessAllSetNoSet.
  ///
  /// In de, this message translates to:
  /// **'Alles bereit'**
  String get readinessAllSetNoSet;

  /// No description provided for @readinessShowDetails.
  ///
  /// In de, this message translates to:
  /// **'Details anzeigen'**
  String get readinessShowDetails;

  /// No description provided for @readinessHideDetails.
  ///
  /// In de, this message translates to:
  /// **'Details ausblenden'**
  String get readinessHideDetails;

  /// No description provided for @readinessMusician.
  ///
  /// In de, this message translates to:
  /// **'Musiker: {who}'**
  String readinessMusician(String who);

  /// No description provided for @readinessNoInstrument.
  ///
  /// In de, this message translates to:
  /// **'Kein Instrument gewählt'**
  String get readinessNoInstrument;

  /// No description provided for @readinessMidiConnected.
  ///
  /// In de, this message translates to:
  /// **'MIDI: {device} verbunden'**
  String readinessMidiConnected(String device);

  /// No description provided for @readinessMidiNotConnected.
  ///
  /// In de, this message translates to:
  /// **'MIDI: Keyboard nicht verbunden'**
  String get readinessMidiNotConnected;

  /// No description provided for @readinessMidiNoOutput.
  ///
  /// In de, this message translates to:
  /// **'MIDI: kein Keyboard gewählt'**
  String get readinessMidiNoOutput;

  /// No description provided for @readinessMidiProfile.
  ///
  /// In de, this message translates to:
  /// **'Profil: {profile}'**
  String readinessMidiProfile(String profile);

  /// No description provided for @readinessOfflineReady.
  ///
  /// In de, this message translates to:
  /// **'Nächstes Set offline verfügbar'**
  String get readinessOfflineReady;

  /// No description provided for @readinessOfflineMissing.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song des nächsten Sets ist} other{{count} Songs des nächsten Sets sind}} nicht offline verfügbar'**
  String readinessOfflineMissing(int count);

  /// No description provided for @readinessSynced.
  ///
  /// In de, this message translates to:
  /// **'Synchronisiert: {time}'**
  String readinessSynced(String time);

  /// No description provided for @readinessSyncNever.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Gerät noch nicht synchronisiert'**
  String get readinessSyncNever;

  /// No description provided for @readinessSyncStale.
  ///
  /// In de, this message translates to:
  /// **'Daten evtl. nicht aktuell'**
  String get readinessSyncStale;

  /// No description provided for @readinessSyncManual.
  ///
  /// In de, this message translates to:
  /// **'Synchronisation ist manuell: vor dem Auftritt synchronisieren.'**
  String get readinessSyncManual;

  /// No description provided for @readinessPageTurnerResponds.
  ///
  /// In de, this message translates to:
  /// **'Seitenwender reagiert'**
  String get readinessPageTurnerResponds;

  /// No description provided for @readinessPageTurnerLastUsed.
  ///
  /// In de, this message translates to:
  /// **'Seitenwender: zuletzt benutzt {time}'**
  String readinessPageTurnerLastUsed(String time);

  /// No description provided for @readinessPageTurnerNever.
  ///
  /// In de, this message translates to:
  /// **'Seitenwender: auf diesem Gerät noch nicht benutzt'**
  String get readinessPageTurnerNever;

  /// No description provided for @readinessPageTurnerDetail.
  ///
  /// In de, this message translates to:
  /// **'Blättern: {mode} · zum Testen hier aufs Pedal treten'**
  String readinessPageTurnerDetail(String mode);

  /// No description provided for @readinessBatteryLow.
  ///
  /// In de, this message translates to:
  /// **'Akku bei {percent} % – Ladegerät anschliessen'**
  String readinessBatteryLow(int percent);

  /// No description provided for @readinessBackupNoFolder.
  ///
  /// In de, this message translates to:
  /// **'Automatische Sicherung: kein Ordner gewählt'**
  String get readinessBackupNoFolder;

  /// No description provided for @readinessBackupFailed.
  ///
  /// In de, this message translates to:
  /// **'Automatische Sicherung fehlgeschlagen'**
  String get readinessBackupFailed;

  /// No description provided for @sequenceGuessHint.
  ///
  /// In de, this message translates to:
  /// **'Aus den Teilen des Songs:'**
  String get sequenceGuessHint;

  /// No description provided for @sequenceGuessUse.
  ///
  /// In de, this message translates to:
  /// **'Diesen Ablauf übernehmen'**
  String get sequenceGuessUse;

  /// No description provided for @keyGuessHint.
  ///
  /// In de, this message translates to:
  /// **'Aus den Akkorden erraten:'**
  String get keyGuessHint;

  /// No description provided for @keyGuessUse.
  ///
  /// In de, this message translates to:
  /// **'{key} als Tonart nehmen'**
  String keyGuessUse(String key);

  /// No description provided for @attentionNoKey.
  ///
  /// In de, this message translates to:
  /// **'Ohne Tonart'**
  String get attentionNoKey;

  /// No description provided for @overviewTodoNoKey.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song ohne Tonart} other{{count} Songs ohne Tonart}}'**
  String overviewTodoNoKey(int count);

  /// No description provided for @readinessPageTurnerConnected.
  ///
  /// In de, this message translates to:
  /// **'Seitenwender {name} verbunden'**
  String readinessPageTurnerConnected(String name);

  /// No description provided for @readinessPageTurnerNotConnected.
  ///
  /// In de, this message translates to:
  /// **'Seitenwender {name} nicht verbunden'**
  String readinessPageTurnerNotConnected(String name);

  /// No description provided for @readinessKeyboardConnected.
  ///
  /// In de, this message translates to:
  /// **'Eine Tastatur ist verbunden'**
  String get readinessKeyboardConnected;

  /// No description provided for @readinessKeyboardNotConnected.
  ///
  /// In de, this message translates to:
  /// **'Seitenwender: keine Tastatur verbunden'**
  String get readinessKeyboardNotConnected;

  /// No description provided for @settingsPageTurner.
  ///
  /// In de, this message translates to:
  /// **'Seitenwender'**
  String get settingsPageTurner;

  /// No description provided for @settingsPageTurnerNone.
  ///
  /// In de, this message translates to:
  /// **'Nicht zugeordnet'**
  String get settingsPageTurnerNone;

  /// No description provided for @settingsPageTurnerConnected.
  ///
  /// In de, this message translates to:
  /// **'verbunden'**
  String get settingsPageTurnerConnected;

  /// No description provided for @settingsPageTurnerNotConnected.
  ///
  /// In de, this message translates to:
  /// **'nicht verbunden'**
  String get settingsPageTurnerNotConnected;

  /// No description provided for @settingsPageTurnerHint.
  ///
  /// In de, this message translates to:
  /// **'Ordne dein Pedal zu, damit die Übersicht zeigt, ob es verbunden ist.'**
  String get settingsPageTurnerHint;

  /// No description provided for @settingsPageTurnerPair.
  ///
  /// In de, this message translates to:
  /// **'Zuordnen'**
  String get settingsPageTurnerPair;

  /// No description provided for @settingsPageTurnerPairAgain.
  ///
  /// In de, this message translates to:
  /// **'Neu zuordnen'**
  String get settingsPageTurnerPairAgain;

  /// No description provided for @settingsPageTurnerForget.
  ///
  /// In de, this message translates to:
  /// **'Seitenwender vergessen'**
  String get settingsPageTurnerForget;

  /// No description provided for @settingsPageTurnerKeyboardOnly.
  ///
  /// In de, this message translates to:
  /// **'Dieses Gerät meldet nur, ob eine Tastatur verbunden ist, nicht welche. Das zeigt die Übersicht.'**
  String get settingsPageTurnerKeyboardOnly;

  /// No description provided for @settingsPageTurnerUnsupported.
  ///
  /// In de, this message translates to:
  /// **'Auf dieser Plattform nicht möglich. Die Übersicht zeigt, wann der Seitenwender zuletzt benutzt wurde.'**
  String get settingsPageTurnerUnsupported;

  /// No description provided for @pairPageTurnerTitle.
  ///
  /// In de, this message translates to:
  /// **'Seitenwender zuordnen'**
  String get pairPageTurnerTitle;

  /// No description provided for @pairPageTurnerPrompt.
  ///
  /// In de, this message translates to:
  /// **'Tritt jetzt aufs Pedal.'**
  String get pairPageTurnerPrompt;

  /// No description provided for @pageTurnerPaired.
  ///
  /// In de, this message translates to:
  /// **'Seitenwender zugeordnet: {name}'**
  String pageTurnerPaired(String name);

  /// No description provided for @pageTurnerForgotten.
  ///
  /// In de, this message translates to:
  /// **'Seitenwender vergessen: {name}'**
  String pageTurnerForgotten(String name);

  /// No description provided for @pageTurnerUnnamed.
  ///
  /// In de, this message translates to:
  /// **'Gerät ohne Namen'**
  String get pageTurnerUnnamed;

  /// No description provided for @importKeySuggestionsMessage.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 importierter Song hat} other{{count} importierte Songs haben}} keine Tonart. Aus den Akkorden erraten; ein Tipp setzt die Tonart:'**
  String importKeySuggestionsMessage(int count);

  /// No description provided for @importKeySuggestionsMore.
  ///
  /// In de, this message translates to:
  /// **'… und {count} weitere: Zu tun auf der Übersicht, Ohne Tonart.'**
  String importKeySuggestionsMore(int count);

  /// No description provided for @importKeysSet.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =0{Keine Tonart gesetzt} =1{Tonart in 1 Song gesetzt} other{Tonart in {count} Songs gesetzt}}'**
  String importKeysSet(int count);

  /// No description provided for @readinessPageTurnerNotPaired.
  ///
  /// In de, this message translates to:
  /// **'Seitenwender nicht zugeordnet'**
  String get readinessPageTurnerNotPaired;

  /// No description provided for @readinessPageTurnerPairDetail.
  ///
  /// In de, this message translates to:
  /// **'Zuordnen, damit die Übersicht zeigt, ob er verbunden ist · Blättern: {mode}'**
  String readinessPageTurnerPairDetail(String mode);

  /// No description provided for @settingsPageTurnerUse.
  ///
  /// In de, this message translates to:
  /// **'Ich verwende einen Seitenwender'**
  String get settingsPageTurnerUse;

  /// No description provided for @settingsPageTurnerUseHint.
  ///
  /// In de, this message translates to:
  /// **'Ein Fusspedal, das die Seiten wendet. Zeigt ihn auf der Übersicht und bietet an, einen erkannten zuzuordnen.'**
  String get settingsPageTurnerUseHint;

  /// No description provided for @pageTurnerDetected.
  ///
  /// In de, this message translates to:
  /// **'Seitenwender erkannt: {name}'**
  String pageTurnerDetected(String name);

  /// No description provided for @attentionToReview.
  ///
  /// In de, this message translates to:
  /// **'Zu prüfen'**
  String get attentionToReview;

  /// No description provided for @attentionReported.
  ///
  /// In de, this message translates to:
  /// **'Gemeldet'**
  String get attentionReported;

  /// No description provided for @overviewTodoToReview.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song zu prüfen} other{{count} Songs zu prüfen}}'**
  String overviewTodoToReview(int count);

  /// No description provided for @overviewTodoReported.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song mit gemeldetem Fehler} other{{count} Songs mit gemeldeten Fehlern}}'**
  String overviewTodoReported(int count);

  /// No description provided for @songToReviewTooltip.
  ///
  /// In de, this message translates to:
  /// **'Noch nicht geprüft'**
  String get songToReviewTooltip;

  /// No description provided for @songReportedTooltip.
  ///
  /// In de, this message translates to:
  /// **'Fehler gemeldet'**
  String get songReportedTooltip;

  /// No description provided for @songToReviewHint.
  ///
  /// In de, this message translates to:
  /// **'Dieser Song ist noch nicht geprüft.'**
  String get songToReviewHint;

  /// No description provided for @songReportedHint.
  ///
  /// In de, this message translates to:
  /// **'In diesem Song wurde ein Fehler gemeldet.'**
  String get songReportedHint;

  /// No description provided for @reviewBannerToReview.
  ///
  /// In de, this message translates to:
  /// **'Zu prüfen: {reason}'**
  String reviewBannerToReview(String reason);

  /// No description provided for @reviewBannerReports.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 offene Fehlermeldung} other{{count} offene Fehlermeldungen}}'**
  String reviewBannerReports(int count);

  /// No description provided for @showReports.
  ///
  /// In de, this message translates to:
  /// **'Anzeigen'**
  String get showReports;

  /// No description provided for @approveSong.
  ///
  /// In de, this message translates to:
  /// **'Freigeben'**
  String get approveSong;

  /// No description provided for @songApproved.
  ///
  /// In de, this message translates to:
  /// **'Song freigegeben'**
  String get songApproved;

  /// No description provided for @approveAllSongs.
  ///
  /// In de, this message translates to:
  /// **'Alle freigeben'**
  String get approveAllSongs;

  /// No description provided for @approveAllSongsTitle.
  ///
  /// In de, this message translates to:
  /// **'Alle Songs freigeben?'**
  String get approveAllSongsTitle;

  /// No description provided for @approveAllSongsMessage.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song gilt danach als geprüft.} other{{count} Songs gelten danach als geprüft.}}'**
  String approveAllSongsMessage(int count);

  /// No description provided for @songsApproved.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song freigegeben} other{{count} Songs freigegeben}}'**
  String songsApproved(int count);

  /// No description provided for @resolveReportsTitle.
  ///
  /// In de, this message translates to:
  /// **'Fehlermeldungen erledigen?'**
  String get resolveReportsTitle;

  /// No description provided for @resolveReportsMessage.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Der Song hat 1 offene Fehlermeldung. Auch als erledigt markieren?} other{Der Song hat {count} offene Fehlermeldungen. Auch als erledigt markieren?}}'**
  String resolveReportsMessage(int count);

  /// No description provided for @resolveReports.
  ///
  /// In de, this message translates to:
  /// **'Erledigen'**
  String get resolveReports;

  /// No description provided for @setToReviewMenu.
  ///
  /// In de, this message translates to:
  /// **'Zur Prüfung markieren …'**
  String get setToReviewMenu;

  /// No description provided for @setToReviewTitle.
  ///
  /// In de, this message translates to:
  /// **'Zur Prüfung markieren'**
  String get setToReviewTitle;

  /// No description provided for @reviewReasonLabel.
  ///
  /// In de, this message translates to:
  /// **'Grund'**
  String get reviewReasonLabel;

  /// No description provided for @reviewReasonHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Bridge stimmt nicht'**
  String get reviewReasonHint;

  /// No description provided for @reviewReasonAfterImport.
  ///
  /// In de, this message translates to:
  /// **'Nach Import'**
  String get reviewReasonAfterImport;

  /// No description provided for @setReviewHint.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Song ist noch nicht geprüft oder hat einen gemeldeten Fehler} other{{count} Songs sind noch nicht geprüft oder haben gemeldete Fehler}}'**
  String setReviewHint(int count);

  /// No description provided for @reportMistake.
  ///
  /// In de, this message translates to:
  /// **'Fehler melden'**
  String get reportMistake;

  /// No description provided for @reportMistakeMenu.
  ///
  /// In de, this message translates to:
  /// **'Fehler melden …'**
  String get reportMistakeMenu;

  /// No description provided for @reportCategoryChords.
  ///
  /// In de, this message translates to:
  /// **'Akkorde'**
  String get reportCategoryChords;

  /// No description provided for @reportCategoryLyrics.
  ///
  /// In de, this message translates to:
  /// **'Text'**
  String get reportCategoryLyrics;

  /// No description provided for @reportCategoryKey.
  ///
  /// In de, this message translates to:
  /// **'Tonart'**
  String get reportCategoryKey;

  /// No description provided for @reportCategorySequence.
  ///
  /// In de, this message translates to:
  /// **'Ablauf'**
  String get reportCategorySequence;

  /// No description provided for @reportCategoryTempo.
  ///
  /// In de, this message translates to:
  /// **'Tempo'**
  String get reportCategoryTempo;

  /// No description provided for @reportCategoryFormatting.
  ///
  /// In de, this message translates to:
  /// **'Darstellung'**
  String get reportCategoryFormatting;

  /// No description provided for @reportCategorySheetMusic.
  ///
  /// In de, this message translates to:
  /// **'Noten (PDF)'**
  String get reportCategorySheetMusic;

  /// No description provided for @reportCategoryOther.
  ///
  /// In de, this message translates to:
  /// **'Anderes'**
  String get reportCategoryOther;

  /// No description provided for @reportComment.
  ///
  /// In de, this message translates to:
  /// **'Kommentar'**
  String get reportComment;

  /// No description provided for @reportCommentHint.
  ///
  /// In de, this message translates to:
  /// **'Was stimmt nicht?'**
  String get reportCommentHint;

  /// No description provided for @reportSend.
  ///
  /// In de, this message translates to:
  /// **'Senden'**
  String get reportSend;

  /// No description provided for @reportSent.
  ///
  /// In de, this message translates to:
  /// **'Fehler gemeldet. Danke!'**
  String get reportSent;

  /// No description provided for @reportLocation.
  ///
  /// In de, this message translates to:
  /// **'Stelle: {place}'**
  String reportLocation(String place);

  /// No description provided for @reportLocationPage.
  ///
  /// In de, this message translates to:
  /// **'Seite {page}'**
  String reportLocationPage(int page);

  /// No description provided for @reportLocationPdfPage.
  ///
  /// In de, this message translates to:
  /// **'PDF-Seite {page}'**
  String reportLocationPdfPage(int page);

  /// No description provided for @reportLocationLine.
  ///
  /// In de, this message translates to:
  /// **'Zeile {line}'**
  String reportLocationLine(int line);

  /// No description provided for @reportsTitle.
  ///
  /// In de, this message translates to:
  /// **'Fehlermeldungen'**
  String get reportsTitle;

  /// No description provided for @reportsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Keine Fehlermeldungen'**
  String get reportsEmpty;

  /// No description provided for @reportsClosed.
  ///
  /// In de, this message translates to:
  /// **'Erledigt und zurückgezogen ({count})'**
  String reportsClosed(int count);

  /// No description provided for @reportByYou.
  ///
  /// In de, this message translates to:
  /// **'von dir'**
  String get reportByYou;

  /// No description provided for @reportBy.
  ///
  /// In de, this message translates to:
  /// **'von {name}'**
  String reportBy(String name);

  /// No description provided for @reportWithdrawn.
  ///
  /// In de, this message translates to:
  /// **'zurückgezogen'**
  String get reportWithdrawn;

  /// No description provided for @reportWithdraw.
  ///
  /// In de, this message translates to:
  /// **'Zurückziehen'**
  String get reportWithdraw;

  /// No description provided for @reportWithdrawnMessage.
  ///
  /// In de, this message translates to:
  /// **'Meldung zurückgezogen'**
  String get reportWithdrawnMessage;

  /// No description provided for @resolveReport.
  ///
  /// In de, this message translates to:
  /// **'Meldung erledigen'**
  String get resolveReport;

  /// No description provided for @reportAnswerLabel.
  ///
  /// In de, this message translates to:
  /// **'Antwort'**
  String get reportAnswerLabel;

  /// No description provided for @reportAnswerHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Korrigiert, danke!'**
  String get reportAnswerHint;

  /// No description provided for @reportResolvedMessage.
  ///
  /// In de, this message translates to:
  /// **'Meldung erledigt'**
  String get reportResolvedMessage;

  /// No description provided for @reportReopen.
  ///
  /// In de, this message translates to:
  /// **'Wieder öffnen'**
  String get reportReopen;

  /// No description provided for @reportReopenedMessage.
  ///
  /// In de, this message translates to:
  /// **'Meldung wieder geöffnet'**
  String get reportReopenedMessage;

  /// No description provided for @reportResolvedNoAnswer.
  ///
  /// In de, this message translates to:
  /// **'Erledigt'**
  String get reportResolvedNoAnswer;

  /// No description provided for @reportAnswer.
  ///
  /// In de, this message translates to:
  /// **'Erledigt: {answer}'**
  String reportAnswer(String answer);

  /// No description provided for @reportAnswered.
  ///
  /// In de, this message translates to:
  /// **'Deine Meldung zu «{song}» wurde erledigt: {answer}'**
  String reportAnswered(String song, String answer);

  /// No description provided for @reportAnsweredNoText.
  ///
  /// In de, this message translates to:
  /// **'Deine Meldung zu «{song}» wurde erledigt.'**
  String reportAnsweredNoText(String song);

  /// No description provided for @reportsAnswered.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 deiner Meldungen wurde erledigt.} other{{count} deiner Meldungen wurden erledigt.}}'**
  String reportsAnswered(int count);

  /// No description provided for @screenshotAdd.
  ///
  /// In de, this message translates to:
  /// **'Screenshot anhängen'**
  String get screenshotAdd;

  /// No description provided for @screenshotRemove.
  ///
  /// In de, this message translates to:
  /// **'Entfernen'**
  String get screenshotRemove;

  /// No description provided for @screenshotMarkTitle.
  ///
  /// In de, this message translates to:
  /// **'Stelle markieren'**
  String get screenshotMarkTitle;

  /// No description provided for @screenshotMarkHint.
  ///
  /// In de, this message translates to:
  /// **'Zeichne auf den Screenshot, wo der Fehler ist.'**
  String get screenshotMarkHint;

  /// No description provided for @screenshotAttach.
  ///
  /// In de, this message translates to:
  /// **'Anhängen'**
  String get screenshotAttach;

  /// No description provided for @screenshotShow.
  ///
  /// In de, this message translates to:
  /// **'Screenshot gross anzeigen'**
  String get screenshotShow;

  /// No description provided for @screenshotLoading.
  ///
  /// In de, this message translates to:
  /// **'Screenshot wird geladen …'**
  String get screenshotLoading;

  /// No description provided for @screenshotUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Screenshot nicht verfügbar (offline?)'**
  String get screenshotUnavailable;

  /// No description provided for @lineup.
  ///
  /// In de, this message translates to:
  /// **'Besetzung'**
  String get lineup;

  /// No description provided for @lineupWholeBand.
  ///
  /// In de, this message translates to:
  /// **'Ganze Band'**
  String get lineupWholeBand;

  /// No description provided for @lineupSubstitute.
  ///
  /// In de, this message translates to:
  /// **'Aushilfe'**
  String get lineupSubstitute;

  /// No description provided for @lineupBandMembers.
  ///
  /// In de, this message translates to:
  /// **'Bandmitglieder'**
  String get lineupBandMembers;

  /// No description provided for @lineupSubstitutes.
  ///
  /// In de, this message translates to:
  /// **'Aushilfen'**
  String get lineupSubstitutes;

  /// No description provided for @lineupNotPlanned.
  ///
  /// In de, this message translates to:
  /// **'Nicht für dich eingeplant'**
  String get lineupNotPlanned;

  /// No description provided for @lineupEdit.
  ///
  /// In de, this message translates to:
  /// **'Besetzung wählen'**
  String get lineupEdit;

  /// No description provided for @lineupAddPeople.
  ///
  /// In de, this message translates to:
  /// **'Personen hinzufügen'**
  String get lineupAddPeople;

  /// No description provided for @lineupSearchPeople.
  ///
  /// In de, this message translates to:
  /// **'Personen suchen'**
  String get lineupSearchPeople;

  /// No description provided for @lineupNoMorePeople.
  ///
  /// In de, this message translates to:
  /// **'Alle Personen der Organisation sind schon in der Besetzung.'**
  String get lineupNoMorePeople;

  /// No description provided for @lineupNoAccount.
  ///
  /// In de, this message translates to:
  /// **'Ohne Konto'**
  String get lineupNoAccount;

  /// No description provided for @lineupPeopleWithoutAccount.
  ///
  /// In de, this message translates to:
  /// **'Personen ohne Konto'**
  String get lineupPeopleWithoutAccount;

  /// No description provided for @lineupNewContact.
  ///
  /// In de, this message translates to:
  /// **'Neue Person ohne Konto'**
  String get lineupNewContact;

  /// No description provided for @contactEmail.
  ///
  /// In de, this message translates to:
  /// **'Mailadresse (optional)'**
  String get contactEmail;

  /// No description provided for @contactEmailHint.
  ///
  /// In de, this message translates to:
  /// **'Sehen nur Personen, die Sets planen. «Besetzung benachrichtigen» schreibt an diese Adresse.'**
  String get contactEmailHint;

  /// No description provided for @contactNameHint.
  ///
  /// In de, this message translates to:
  /// **'Nur der Vorname ist nötig.'**
  String get contactNameHint;

  /// No description provided for @contactsHint.
  ///
  /// In de, this message translates to:
  /// **'Personen, die mitspielen, aber setDING nicht benutzen. Sie können in die Besetzung von Sets aufgenommen werden.'**
  String get contactsHint;

  /// No description provided for @contactEditTitle.
  ///
  /// In de, this message translates to:
  /// **'Person bearbeiten'**
  String get contactEditTitle;

  /// No description provided for @contactInvite.
  ///
  /// In de, this message translates to:
  /// **'Zu setDING einladen'**
  String get contactInvite;

  /// No description provided for @contactInviteChooseBand.
  ///
  /// In de, this message translates to:
  /// **'In welche Band einladen?'**
  String get contactInviteChooseBand;

  /// No description provided for @contactDeleteTitle.
  ///
  /// In de, this message translates to:
  /// **'{name} löschen?'**
  String contactDeleteTitle(String name);

  /// No description provided for @contactDeleteMessage.
  ///
  /// In de, this message translates to:
  /// **'{name} wird nicht mehr für Besetzungen angeboten und die Mailadresse wird entfernt. Sets, in denen {name} steht, behalten den Namen.'**
  String contactDeleteMessage(String name);

  /// No description provided for @contactInviteTitle.
  ///
  /// In de, this message translates to:
  /// **'Persönliche Einladung für {name}'**
  String contactInviteTitle(String name);

  /// No description provided for @contactInviteHint.
  ///
  /// In de, this message translates to:
  /// **'Der Link gilt einmal, bis {date}. Wer damit ein Konto erstellt, übernimmt die Sets, in denen {name} eingeplant ist.'**
  String contactInviteHint(String date, String name);

  /// No description provided for @contactInviteSubject.
  ///
  /// In de, this message translates to:
  /// **'Einladung zu setDING'**
  String get contactInviteSubject;

  /// No description provided for @contactInviteBody.
  ///
  /// In de, this message translates to:
  /// **'Hallo {name}\n\nDu bist eingeladen, {organization} auf setDING beizutreten. Dort findest du die Akkorde unserer Songs und die Sets, in denen du eingeplant bist. Öffne diesen Link, um dein Konto zu erstellen:\n{url}'**
  String contactInviteBody(String name, String organization, String url);

  /// No description provided for @joinPersonal.
  ///
  /// In de, this message translates to:
  /// **'Diese Einladung ist für {name}.'**
  String joinPersonal(String name);

  /// No description provided for @joinPersonalExplanation.
  ///
  /// In de, this message translates to:
  /// **'Dein Konto übernimmt die Sets, in denen {name} eingeplant ist.'**
  String joinPersonalExplanation(String name);

  /// No description provided for @joinPersonalButton.
  ///
  /// In de, this message translates to:
  /// **'Einladung annehmen'**
  String get joinPersonalButton;

  /// No description provided for @lineupNobody.
  ///
  /// In de, this message translates to:
  /// **'Niemand eingeplant'**
  String get lineupNobody;

  /// No description provided for @lineupWholeBandHint.
  ///
  /// In de, this message translates to:
  /// **'Die Besetzung folgt der Band, auch neuen Mitgliedern.'**
  String get lineupWholeBandHint;

  /// No description provided for @bandSubstituteHint.
  ///
  /// In de, this message translates to:
  /// **'Du spielst einzelne Sets dieser Band als Aushilfe und siehst nur diese Sets.'**
  String get bandSubstituteHint;

  /// No description provided for @overviewAsSubstitute.
  ///
  /// In de, this message translates to:
  /// **'Als Aushilfe'**
  String get overviewAsSubstitute;

  /// No description provided for @lineupNotify.
  ///
  /// In de, this message translates to:
  /// **'Besetzung benachrichtigen'**
  String get lineupNotify;

  /// No description provided for @lineupCopy.
  ///
  /// In de, this message translates to:
  /// **'Kopieren'**
  String get lineupCopy;

  /// No description provided for @lineupCopied.
  ///
  /// In de, this message translates to:
  /// **'Text kopiert'**
  String get lineupCopied;

  /// No description provided for @lineupMail.
  ///
  /// In de, this message translates to:
  /// **'Per Mail'**
  String get lineupMail;

  /// No description provided for @lineupShare.
  ///
  /// In de, this message translates to:
  /// **'Teilen …'**
  String get lineupShare;

  /// No description provided for @lineupNoAddresses.
  ///
  /// In de, this message translates to:
  /// **'Ohne Verbindung zum Server: Empfänger selbst wählen.'**
  String get lineupNoAddresses;

  /// No description provided for @lineupMessageIntro.
  ///
  /// In de, this message translates to:
  /// **'Ihr seid für «{set}» eingeplant.'**
  String lineupMessageIntro(String set);

  /// No description provided for @lineupMessageFooter.
  ///
  /// In de, this message translates to:
  /// **'Die Songs findet ihr in setDING.'**
  String get lineupMessageFooter;

  /// No description provided for @overviewPlanned.
  ///
  /// In de, this message translates to:
  /// **'Du bist eingeplant'**
  String get overviewPlanned;

  /// No description provided for @overviewPlannedSeen.
  ///
  /// In de, this message translates to:
  /// **'Verstanden'**
  String get overviewPlannedSeen;

  /// No description provided for @linkSwitchedTo.
  ///
  /// In de, this message translates to:
  /// **'Gewechselt zu {name}'**
  String linkSwitchedTo(String name);

  /// No description provided for @linkNotAvailableTitle.
  ///
  /// In de, this message translates to:
  /// **'Auf diesem Gerät nicht verfügbar'**
  String get linkNotAvailableTitle;

  /// No description provided for @linkNotAvailableMessage.
  ///
  /// In de, this message translates to:
  /// **'Es ist noch nicht auf dieses Gerät synchronisiert, oder du hast keinen Zugriff darauf.'**
  String get linkNotAvailableMessage;

  /// No description provided for @linkNoAccessMessage.
  ///
  /// In de, this message translates to:
  /// **'Nicht verfügbar: Es wurde gelöscht, oder du hast keinen Zugriff darauf.'**
  String get linkNoAccessMessage;

  /// No description provided for @linkSignInMessage.
  ///
  /// In de, this message translates to:
  /// **'Melde dich an, um es zu sehen.'**
  String get linkSignInMessage;

  /// No description provided for @linkShare.
  ///
  /// In de, this message translates to:
  /// **'Link teilen'**
  String get linkShare;

  /// No description provided for @linkCopied.
  ///
  /// In de, this message translates to:
  /// **'Link kopiert'**
  String get linkCopied;

  /// Marker of an attachment (#1225) or a new mistake report (#1269) the server refused; reason is one of uploadRefusal* or reportRefusal*.
  ///
  /// In de, this message translates to:
  /// **'Nur auf diesem Gerät: {reason}'**
  String attachmentOnlyHere(String reason);

  /// No description provided for @uploadRefusalNotAllowed.
  ///
  /// In de, this message translates to:
  /// **'keine Berechtigung zum Hochladen'**
  String get uploadRefusalNotAllowed;

  /// No description provided for @uploadRefusalTooLarge.
  ///
  /// In de, this message translates to:
  /// **'die Datei ist für den Server zu gross'**
  String get uploadRefusalTooLarge;

  /// No description provided for @uploadRefusalOther.
  ///
  /// In de, this message translates to:
  /// **'vom Server abgelehnt'**
  String get uploadRefusalOther;

  /// No description provided for @attachmentUploadRefused.
  ///
  /// In de, this message translates to:
  /// **'Der Server hat «{name}» von «{song}» nicht angenommen ({reason}). Der Anhang bleibt nur auf diesem Gerät.'**
  String attachmentUploadRefused(String name, String song, String reason);

  /// No description provided for @attachmentUploadsRefused.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Der Server hat 1 Anhang nicht angenommen. Er bleibt nur auf diesem Gerät.} other{Der Server hat {count} Anhänge nicht angenommen. Sie bleiben nur auf diesem Gerät.}}'**
  String attachmentUploadsRefused(int count);

  /// No description provided for @retryUpload.
  ///
  /// In de, this message translates to:
  /// **'Erneut hochladen'**
  String get retryUpload;

  /// No description provided for @uploadRefusalStorageFull.
  ///
  /// In de, this message translates to:
  /// **'der Speicher der Organisation ist voll'**
  String get uploadRefusalStorageFull;

  /// No description provided for @uploadRefusalPersonalStorageFull.
  ///
  /// In de, this message translates to:
  /// **'dein Speicher für persönliche PDFs ist voll'**
  String get uploadRefusalPersonalStorageFull;

  /// A change of an attachment on the server (rename, deletion, restore, purge) the server refused; undone on this device (#1229).
  ///
  /// In de, this message translates to:
  /// **'Der Server hat die Änderung an «{name}» von «{song}» nicht angenommen. Sie wurde auf diesem Gerät rückgängig gemacht.'**
  String attachmentChangeUndone(String name, String song);

  /// No description provided for @attachmentChangesUndone.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Der Server hat die Änderung an 1 Anhang nicht angenommen. Sie wurde auf diesem Gerät rückgängig gemacht.} other{Der Server hat die Änderungen an {count} Anhängen nicht angenommen. Sie wurden auf diesem Gerät rückgängig gemacht.}}'**
  String attachmentChangesUndone(int count);

  /// A change of a song the server refused for good; undone on this device (#1260).
  ///
  /// In de, this message translates to:
  /// **'Der Server hat die Änderung am Song «{song}» nicht angenommen. Sie wurde auf diesem Gerät rückgängig gemacht.'**
  String songChangeUndone(String song);

  /// A change of a set the server refused for good; undone on this device (#1260).
  ///
  /// In de, this message translates to:
  /// **'Der Server hat die Änderung am Set «{set}» nicht angenommen. Sie wurde auf diesem Gerät rückgängig gemacht.'**
  String setChangeUndone(String set);

  /// A change of a set that someone else had changed meanwhile; undone in favour of the newer version (#2029).
  ///
  /// In de, this message translates to:
  /// **'Das Set «{set}» wurde inzwischen auf einem anderen Gerät geändert. Deine Änderung wurde deshalb nicht übernommen.'**
  String setChangeOutdated(String set);

  /// A change of the personal adjustments of a song the server refused for good; undone on this device (#1260).
  ///
  /// In de, this message translates to:
  /// **'Der Server hat deine persönlichen Anpassungen an «{song}» nicht angenommen. Sie wurden auf diesem Gerät rückgängig gemacht.'**
  String adjustmentChangeUndone(String song);

  /// Several changes (songs, sets, adjustments, attachments) the server refused for good in one sync; undone on this device (#1260).
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Der Server hat 1 Änderung nicht angenommen. Sie wurde auf diesem Gerät rückgängig gemacht.} other{Der Server hat {count} Änderungen nicht angenommen. Sie wurden auf diesem Gerät rückgängig gemacht.}}'**
  String syncChangesUndone(int count);

  /// A new song the server refused for good; kept in the local library "On this device" (#1263).
  ///
  /// In de, this message translates to:
  /// **'Der Server hat den neuen Song «{song}» nicht angenommen. Er wurde in «Auf diesem Gerät» behalten.'**
  String songKeptOnDevice(String song);

  /// Several new songs the server refused for good in one sync; kept in the local library "On this device" (#1263).
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Der Server hat 1 neuen Song nicht angenommen. Er wurde in «Auf diesem Gerät» behalten.} other{Der Server hat {count} neue Songs nicht angenommen. Sie wurden in «Auf diesem Gerät» behalten.}}'**
  String songsKeptOnDevice(int count);

  /// A change of a mistake report on the server the server refused for good; undone on this device (#1264).
  ///
  /// In de, this message translates to:
  /// **'Der Server hat die Änderung an der Fehlermeldung zu «{song}» nicht angenommen. Sie wurde auf diesem Gerät rückgängig gemacht.'**
  String reportChangeUndone(String song);

  /// A change (or creation) of a person without an account (ADR-0064) the server refused for good; undone on this device (#1264).
  ///
  /// In de, this message translates to:
  /// **'Der Server hat die Änderung an der Person ohne Konto «{name}» nicht angenommen. Sie wurde auf diesem Gerät rückgängig gemacht.'**
  String contactChangeUndone(String name);

  /// A change of a band arrangement (ADR-0025) the server refused for good; undone on this device (#1264).
  ///
  /// In de, this message translates to:
  /// **'Der Server hat die Änderung am Band-Arrangement von «{song}» nicht angenommen. Sie wurde auf diesem Gerät rückgängig gemacht.'**
  String arrangementChangeUndone(String song);

  /// A new mistake report the server refused for good; it stays on this device as written (#1264).
  ///
  /// In de, this message translates to:
  /// **'Der Server hat deine Fehlermeldung zu «{song}» nicht angenommen. Sie bleibt nur auf diesem Gerät.'**
  String reportKeptOnDevice(String song);

  /// Freehand annotations of a song the server refused for good; they stay on this device and are not sent again (#1264).
  ///
  /// In de, this message translates to:
  /// **'Der Server hat deine Freihand-Notizen zu «{song}» nicht angenommen. Sie bleiben nur auf diesem Gerät.'**
  String annotationsKeptOnDevice(String song);

  /// Personal settings the server refused for good; they stay on this device and are not sent again (#1264).
  ///
  /// In de, this message translates to:
  /// **'Der Server hat deine persönlichen Einstellungen nicht angenommen. Sie bleiben nur auf diesem Gerät.'**
  String get settingsKeptOnDevice;

  /// Several changes the server refused for good in one sync that stay on this device (new songs, mistake reports, annotations, personal settings) (#1264).
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{Der Server hat 1 Änderung nicht angenommen. Sie bleibt nur auf diesem Gerät.} other{Der Server hat {count} Änderungen nicht angenommen. Sie bleiben nur auf diesem Gerät.}}'**
  String syncChangesKeptOnDevice(int count);

  /// Shown before a file is picked (ADR-0070); limit is e.g. "5 MB".
  ///
  /// In de, this message translates to:
  /// **'PDF oder Bild, höchstens {limit}'**
  String attachmentPdfLimit(String limit);

  /// Free storage of the organization (ADR-0070), after attachmentPdfLimit.
  ///
  /// In de, this message translates to:
  /// **'{free} von {limit} frei'**
  String storageFree(String free, String limit);

  /// No description provided for @storageTitle.
  ///
  /// In de, this message translates to:
  /// **'Speicher'**
  String get storageTitle;

  /// Storage the organization's PDFs use on the server, the trash included (ADR-0070).
  ///
  /// In de, this message translates to:
  /// **'Speicher: {used} von {limit}'**
  String storageUsage(String used, String limit);

  /// Storage usage on a server without a limit (ADR-0070).
  ///
  /// In de, this message translates to:
  /// **'Speicher: {used}'**
  String storageUsageUnlimited(String used);

  /// No description provided for @storageTrashCounts.
  ///
  /// In de, this message translates to:
  /// **'Gelöschte Anhänge zählen mit, bis sie endgültig gelöscht sind.'**
  String get storageTrashCounts;

  /// No description provided for @storageNearlyFull.
  ///
  /// In de, this message translates to:
  /// **'Der Speicher der Organisation ist fast voll.'**
  String get storageNearlyFull;

  /// A picked PDF does not fit into the organization's storage any more (ADR-0070).
  ///
  /// In de, this message translates to:
  /// **'«{name}» ({size}) passt nicht mehr in den Speicher der Organisation: {used} von {limit} belegt. Gelöschte Anhänge zählen mit, bis sie endgültig gelöscht sind.'**
  String attachmentDoesNotFit(
    String name,
    String size,
    String used,
    String limit,
  );

  /// A PDF deleted on its own in the trash (ADR-0070): its song and size.
  ///
  /// In de, this message translates to:
  /// **'Anhang in «{song}» · {size}'**
  String trashAttachmentOf(String song, String size);

  /// Import summary (ADR-0070): attachments left out because they are over the maximum size; a list follows.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Anhang wurde nicht importiert, weil er zu gross ist:} other{{count} Anhänge wurden nicht importiert, weil sie zu gross sind:}}'**
  String importSkippedFiles(int count);

  /// One attachment left out by an import (ADR-0070): its song, its size and the maximum size.
  ///
  /// In de, this message translates to:
  /// **'«{song}» · {size} (höchstens {limit})'**
  String importSkippedFile(String song, String size, String limit);

  /// An image whose content is not the type its extension says (#1227); type is e.g. "PNG".
  ///
  /// In de, this message translates to:
  /// **'«{name}» ist keine gültige {type}-Datei und kann nicht angehängt werden.'**
  String attachmentWrongType(String name, String type);

  /// Heading of the images an import left out because their content does not match their extension (#1227).
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Bild wurde nicht importiert, weil sein Inhalt nicht zu seinem Dateityp passt:} other{{count} Bilder wurden nicht importiert, weil ihr Inhalt nicht zu ihrem Dateityp passt:}}'**
  String importSkippedWrongType(int count);

  /// Why the server refused a new mistake report (#1269), the end of attachmentOnlyHere.
  ///
  /// In de, this message translates to:
  /// **'keine Berechtigung, Fehler zu melden'**
  String get reportRefusalNotAllowed;

  /// Why the server refused a new mistake report (#1269): its screenshot is too large; the end of attachmentOnlyHere.
  ///
  /// In de, this message translates to:
  /// **'der Screenshot ist für den Server zu gross'**
  String get reportRefusalTooLarge;

  /// Action on a mistake report the server refused (#1269): send it again with the next sync, like retryUpload.
  ///
  /// In de, this message translates to:
  /// **'Erneut senden'**
  String get reportSendAgain;

  /// Message after reportSendAgain (#1269).
  ///
  /// In de, this message translates to:
  /// **'Die Meldung wird erneut gesendet'**
  String get reportSentAgainMessage;

  /// Heading of the paper size and orientation in a PDF export (ADR-0074 §4).
  ///
  /// In de, this message translates to:
  /// **'Seite'**
  String get pdfPageSetup;

  /// The US Letter paper size.
  ///
  /// In de, this message translates to:
  /// **'US Letter'**
  String get pdfPaperLetter;

  /// Page orientation.
  ///
  /// In de, this message translates to:
  /// **'Hochformat'**
  String get pdfPortrait;

  /// Page orientation.
  ///
  /// In de, this message translates to:
  /// **'Querformat'**
  String get pdfLandscape;

  /// Footer of every PDF export, followed by ' · setding.app' (ADR-0074 §10).
  ///
  /// In de, this message translates to:
  /// **'Erstellt mit setDING'**
  String get pdfMadeWith;

  /// Left of the footer of the set list PDF: the export date (ADR-0074 §10).
  ///
  /// In de, this message translates to:
  /// **'Stand {date}'**
  String pdfAsOf(String date);

  /// Label below the QR code with the set's link on the set list PDF.
  ///
  /// In de, this message translates to:
  /// **'Set in setDING öffnen'**
  String get pdfQrOpenSet;

  /// Label below the QR code to the website on the set list PDF of a local set.
  ///
  /// In de, this message translates to:
  /// **'Mehr über setDING'**
  String get pdfQrWebsite;

  /// Export format: song sheets as one PDF (ADR-0074).
  ///
  /// In de, this message translates to:
  /// **'Songblatt als PDF'**
  String get exportFormatSongPdf;

  /// Hint below exportFormatSongPdf.
  ///
  /// In de, this message translates to:
  /// **'Zum Ausdrucken oder Weitergeben, auch an Leute ohne setDING'**
  String get exportFormatSongPdfHint;

  /// Text at the top of the song export dialog for the PDF format.
  ///
  /// In de, this message translates to:
  /// **'Jeder Song beginnt auf einer neuen Seite, mit Tonart und Ablauf der Band. Jeder Teil steht nur einmal; der Ablauf zeigt die Reihenfolge.'**
  String get songExportHintPdf;

  /// Option of the song PDF: include personal adjustments (ADR-0074 §3).
  ///
  /// In de, this message translates to:
  /// **'Mit meinen Anpassungen'**
  String get songPdfWithAdjustments;

  /// Hint below songPdfWithAdjustments.
  ///
  /// In de, this message translates to:
  /// **'Deine eigene Tonart, Darstellung und Notizen dieser Songs – nur für dich'**
  String get songPdfWithAdjustmentsHint;

  /// Printed in a song PDF instead of ABC or LilyPond notation; kind is ABC or LilyPond.
  ///
  /// In de, this message translates to:
  /// **'{kind}-Noten: nur in der App sichtbar'**
  String pdfNotationPlaceholder(String kind);

  /// Printed in a song PDF for an {image} that is not available; name is the file name.
  ///
  /// In de, this message translates to:
  /// **'Bild «{name}» nicht verfügbar'**
  String pdfImageMissing(String name);

  /// Heading of the options of a song PDF in the export dialog.
  ///
  /// In de, this message translates to:
  /// **'Im PDF'**
  String get songPdfHeadingInclude;

  /// Option of the set list PDF: the song sheets follow the set list (ADR-0074 §7).
  ///
  /// In de, this message translates to:
  /// **'Songs anhängen'**
  String get setExportAttachSongs;

  /// Hint below setExportAttachSongs.
  ///
  /// In de, this message translates to:
  /// **'Jeder Song als Songblatt nach der Set-Liste; die Liste nennt seine Seite'**
  String get setExportAttachSongsHint;

  /// Label above the orientation of the attached song sheets.
  ///
  /// In de, this message translates to:
  /// **'Songblätter'**
  String get pdfSongSheetsOrientation;

  /// Page of a song in the set list PDF with the songs attached; page is a number.
  ///
  /// In de, this message translates to:
  /// **'S. {page}'**
  String pdfPageRef(int page);

  /// Heading of the hint on the web sign-in page for visitors who opened a set or song link (ADR-0074 §10).
  ///
  /// In de, this message translates to:
  /// **'Was ist setDING?'**
  String get webLinkHintTitle;

  /// Text of that hint.
  ///
  /// In de, this message translates to:
  /// **'Jemand hat dir ein Set oder einen Song aus setDING geschickt. Mit setDING hat eine Band die Akkorde ihrer Songs auf Tablet, Handy und Computer, in der richtigen Reihenfolge und Tonart – auch ohne WLAN. Bist du in der Band, melde dich an, um es zu öffnen.'**
  String get webLinkHint;

  /// Button of that hint that opens the website.
  ///
  /// In de, this message translates to:
  /// **'Mehr auf setding.app'**
  String get webLinkHintWebsite;

  /// Title of the first welcome page on the first start (ADR-0076).
  ///
  /// In de, this message translates to:
  /// **'Willkommen bei setDING'**
  String get introductionWelcomeTitle;

  /// Text of the first welcome page, above the choice of the instrument.
  ///
  /// In de, this message translates to:
  /// **'Wähle zuerst dein Instrument: setDING zeigt dir die Akkorde, Griffbilder und Teile dafür. Du kannst es jederzeit in den Einstellungen ändern.'**
  String get introductionWelcomeBody;

  /// Title of the welcome page about joining a band.
  ///
  /// In de, this message translates to:
  /// **'Deiner Band beitreten'**
  String get introductionJoinTitle;

  /// Text of the welcome page about joining a band with an invitation.
  ///
  /// In de, this message translates to:
  /// **'Die Leitung deiner Band oder ein Admin schickt dir einen Einladungslink oder QR-Code. Öffne ihn, um der Band beizutreten und ihre Songs und Sets zu bekommen. Ohne Band funktioniert deine eigene Bibliothek auch für sich allein.'**
  String get introductionJoinBody;

  /// Title of the welcome page about sets.
  ///
  /// In de, this message translates to:
  /// **'Sets für den Auftritt'**
  String get introductionSetsTitle;

  /// Text of the welcome page about sets.
  ///
  /// In de, this message translates to:
  /// **'Unter «Sets» findest du die Setlisten deiner Band, in der Reihenfolge, in der ihr spielt. Öffne ein Set, um seine Songs zu sehen.'**
  String get introductionSetsBody;

  /// Title of the welcome page about the song editor.
  ///
  /// In de, this message translates to:
  /// **'Songs schreiben und bearbeiten'**
  String get introductionEditorTitle;

  /// Text of the welcome page about the ChordPro editor.
  ///
  /// In de, this message translates to:
  /// **'Songs werden in ChordPro geschrieben: die Akkorde in eckigen Klammern direkt im Text. Öffne einen Song und tippe auf den Stift, um ihn zu bearbeiten; die Vorschau zeigt das Ergebnis.'**
  String get introductionEditorBody;

  /// Title of the welcome page about live mode.
  ///
  /// In de, this message translates to:
  /// **'Live auf der Bühne'**
  String get introductionLiveTitle;

  /// Text of the welcome page about live mode.
  ///
  /// In de, this message translates to:
  /// **'Tippe in einem Set oder Song auf «Live». Blättere mit einem Tipp aufs rechte oder linke Drittel, mit Wischen oder mit einem Fusspedal.'**
  String get introductionLiveBody;

  /// Button that closes the welcome pages.
  ///
  /// In de, this message translates to:
  /// **'Überspringen'**
  String get introductionSkip;

  /// Button to the next welcome page.
  ///
  /// In de, this message translates to:
  /// **'Weiter'**
  String get introductionNext;

  /// Button on the last welcome page that closes them.
  ///
  /// In de, this message translates to:
  /// **'Los geht\'s'**
  String get introductionDone;

  /// Settings tile that shows the welcome pages again.
  ///
  /// In de, this message translates to:
  /// **'Einführung anzeigen'**
  String get introductionShow;

  /// Subtitle of that settings tile.
  ///
  /// In de, this message translates to:
  /// **'Die Willkommensseiten und die Hinweise für Live-Modus und Editor'**
  String get introductionShowHint;

  /// One-time hint the first time live mode opens on this device.
  ///
  /// In de, this message translates to:
  /// **'Blättern: rechtes oder linkes Drittel antippen, wischen oder Fusspedal. Die Mitte zeigt die Steuerung, der Pfeil oben links (oder Esc) beendet den Live-Modus.'**
  String get introductionLiveHint;

  /// One-time hint the first time the song editor opens on this device.
  ///
  /// In de, this message translates to:
  /// **'Akkorde stehen in eckigen Klammern direkt im Text, z. B. [G]Amazing. Die Einfügemenüs helfen bei Teilen und Angaben, die Vorschau zeigt den Song.'**
  String get introductionEditorHint;

  /// No description provided for @noteSpace.
  ///
  /// In de, this message translates to:
  /// **'Platz für Notizen'**
  String get noteSpace;

  /// No description provided for @noteSpaceNone.
  ///
  /// In de, this message translates to:
  /// **'Keiner'**
  String get noteSpaceNone;

  /// No description provided for @noteSpaceSmall.
  ///
  /// In de, this message translates to:
  /// **'Klein'**
  String get noteSpaceSmall;

  /// No description provided for @noteSpaceLarge.
  ///
  /// In de, this message translates to:
  /// **'Gross'**
  String get noteSpaceLarge;

  /// No description provided for @noteSpaceAsInSettings.
  ///
  /// In de, this message translates to:
  /// **'Wie in den Einstellungen ({value})'**
  String noteSpaceAsInSettings(String value);

  /// No description provided for @settingsNoteSpaceHint.
  ///
  /// In de, this message translates to:
  /// **'Freier Platz unter dem Ablauf für Freihand-Notizen in der Live-Ansicht, für Songs ohne eigene Wahl. Die Schrift wird dafür kleiner, wenn nötig.'**
  String get settingsNoteSpaceHint;

  /// Section of the person's own PDFs of a song, only they see them (ADR-0083).
  ///
  /// In de, this message translates to:
  /// **'Meine PDFs'**
  String get myPdfs;

  /// Hint below the section of one's own PDFs (ADR-0083).
  ///
  /// In de, this message translates to:
  /// **'Nur du siehst sie, auch im Live-Modus.'**
  String get myPdfsHint;

  /// Button: add a PDF that only oneself sees (ADR-0083).
  ///
  /// In de, this message translates to:
  /// **'Eigenes PDF hinzufügen'**
  String get addMyPdf;

  /// The limits of one's own PDFs, shown before a file is picked (ADR-0083).
  ///
  /// In de, this message translates to:
  /// **'PDF, höchstens {limit}, bis {count} pro Song'**
  String myPdfLimit(String limit, int count);

  /// The person's own storage for personal PDFs (ADR-0083).
  ///
  /// In de, this message translates to:
  /// **'Dein Speicher: {free} von {limit} frei'**
  String myStorageFree(String free, String limit);

  /// One's own PDFs of a song are at the maximum (ADR-0083).
  ///
  /// In de, this message translates to:
  /// **'Du hast schon {count} eigene PDFs für diesen Song. Lösche eines, um ein anderes hinzuzufügen.'**
  String myPdfsFull(int count);

  /// A picked PDF does not fit into the person's own storage (ADR-0083).
  ///
  /// In de, this message translates to:
  /// **'«{name}» ({size}) passt nicht mehr in deinen Speicher für eigene PDFs: {used} von {limit} belegt. Gelöschte zählen mit, bis sie endgültig gelöscht sind.'**
  String myPdfDoesNotFit(String name, String size, String used, String limit);

  /// A deleted own PDF of a song, still restorable (ADR-0083).
  ///
  /// In de, this message translates to:
  /// **'Gelöscht, zählt noch zu deinem Speicher'**
  String get myPdfDeleted;

  /// The person's own storage for personal PDFs in the organization's storage view (ADR-0083).
  ///
  /// In de, this message translates to:
  /// **'Meine PDFs: {used} von {limit}'**
  String myStorageUsage(String used, String limit);

  /// Subtitle of the person's own storage in the storage view (ADR-0083).
  ///
  /// In de, this message translates to:
  /// **'PDFs, die nur du siehst. Sie zählen auch zum Speicher der Organisation.'**
  String get myStorageHint;

  /// Export option: include the person's own PDFs (ADR-0083).
  ///
  /// In de, this message translates to:
  /// **'Meine PDFs'**
  String get archiveMyPdfs;

  /// Hint of the export option for one's own PDFs (ADR-0083).
  ///
  /// In de, this message translates to:
  /// **'Die PDFs, die nur du siehst. Beim Importieren werden sie gewöhnliche Anhänge, die alle sehen.'**
  String get archiveMyPdfsHint;

  /// Restore option of a full backup: the person's own PDFs (ADR-0083).
  ///
  /// In de, this message translates to:
  /// **'Meine PDFs ({count})'**
  String backupRestoreMyPdfs(int count);

  /// Hint of the restore option for one's own PDFs (ADR-0083).
  ///
  /// In de, this message translates to:
  /// **'Zu den Songs, die auf diesem Gerät sind; nur du siehst sie.'**
  String get backupRestoreMyPdfsHint;

  /// Result of a restore: own PDFs restored (ADR-0083).
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 eigenes PDF} other{{count} eigene PDFs}} wiederhergestellt'**
  String backupResultMyPdfs(int count);

  /// No description provided for @proPresenterTitle.
  ///
  /// In de, this message translates to:
  /// **'ProPresenter'**
  String get proPresenterTitle;

  /// No description provided for @proPresenterEnabled.
  ///
  /// In de, this message translates to:
  /// **'Export nach ProPresenter'**
  String get proPresenterEnabled;

  /// No description provided for @proPresenterEnabledHint.
  ///
  /// In de, this message translates to:
  /// **'Leitung und Setplanung können ein Set als Playlist in ein ProPresenter im selben Netzwerk exportieren. Gilt für dieses Gerät.'**
  String get proPresenterEnabledHint;

  /// No description provided for @proPresenterAddressLabel.
  ///
  /// In de, this message translates to:
  /// **'IP-Adresse und Port'**
  String get proPresenterAddressLabel;

  /// No description provided for @proPresenterConnection.
  ///
  /// In de, this message translates to:
  /// **'Verbindung'**
  String get proPresenterConnection;

  /// No description provided for @proPresenterConnectionHint.
  ///
  /// In de, this message translates to:
  /// **'Prüft die Adresse, ohne etwas zu exportieren'**
  String get proPresenterConnectionHint;

  /// No description provided for @proPresenterConnectionTest.
  ///
  /// In de, this message translates to:
  /// **'Testen'**
  String get proPresenterConnectionTest;

  /// No description provided for @proPresenterConnecting.
  ///
  /// In de, this message translates to:
  /// **'Verbinde mit ProPresenter …'**
  String get proPresenterConnecting;

  /// Export of a set to ProPresenter (ADR-0086).
  ///
  /// In de, this message translates to:
  /// **'ProPresenter ist unter {address} nicht erreichbar.'**
  String proPresenterUnreachable(String address);

  /// No description provided for @proPresenterUnreachableHint.
  ///
  /// In de, this message translates to:
  /// **'Sind beide Geräte im selben Netzwerk, und ist das Netzwerk in den Einstellungen von ProPresenter eingeschaltet?'**
  String get proPresenterUnreachableHint;

  /// No description provided for @proPresenterPlaylistNameEmpty.
  ///
  /// In de, this message translates to:
  /// **'Name des Sets. Ein Muster gilt auf allen deinen Geräten.'**
  String get proPresenterPlaylistNameEmpty;

  /// No description provided for @proPresenterNotAvailable.
  ///
  /// In de, this message translates to:
  /// **'Der Export nach ProPresenter ist hier nicht verfügbar. Schalte ihn unter Einstellungen → Bildschirm & Live-Modus ein. Exportieren können Leitung und Setplanung in der installierten App.'**
  String get proPresenterNotAvailable;

  /// No description provided for @proPresenterEnterAddress.
  ///
  /// In de, this message translates to:
  /// **'Adresse eingeben'**
  String get proPresenterEnterAddress;

  /// No description provided for @proPresenterChangeAddress.
  ///
  /// In de, this message translates to:
  /// **'Adresse ändern'**
  String get proPresenterChangeAddress;

  /// No description provided for @proPresenterExportTitle.
  ///
  /// In de, this message translates to:
  /// **'Nach ProPresenter exportieren'**
  String get proPresenterExportTitle;

  /// No description provided for @proPresenterExportStart.
  ///
  /// In de, this message translates to:
  /// **'Playlist anlegen'**
  String get proPresenterExportStart;

  /// No description provided for @proPresenterExporting.
  ///
  /// In de, this message translates to:
  /// **'Die Playlist wird angelegt …'**
  String get proPresenterExporting;

  /// No description provided for @proPresenterExportFailed.
  ///
  /// In de, this message translates to:
  /// **'Der Export wurde abgebrochen'**
  String get proPresenterExportFailed;

  /// No description provided for @proPresenterExportFailedHint.
  ///
  /// In de, this message translates to:
  /// **'ProPresenter hat nicht mehr geantwortet oder die Playlist abgelehnt. Eine angefangene Playlist kannst du dort löschen.'**
  String get proPresenterExportFailedHint;

  /// No description provided for @proPresenterNewPlaylist.
  ///
  /// In de, this message translates to:
  /// **'Neue Playlist in ProPresenter'**
  String get proPresenterNewPlaylist;

  /// Export of a set to ProPresenter (ADR-0086).
  ///
  /// In de, this message translates to:
  /// **'{found} von {songs} Songs gefunden'**
  String proPresenterSongsFound(int found, int songs);

  /// No description provided for @proPresenterSongMissing.
  ///
  /// In de, this message translates to:
  /// **'Nicht gefunden, wird ein Platzhalter'**
  String get proPresenterSongMissing;

  /// Export of a set to ProPresenter (ADR-0086).
  ///
  /// In de, this message translates to:
  /// **'Playlist «{name}» angelegt'**
  String proPresenterExported(String name);

  /// No description provided for @proPresenterAttention.
  ///
  /// In de, this message translates to:
  /// **'In ProPresenter prüfen'**
  String get proPresenterAttention;

  /// No description provided for @proPresenterEntryRefused.
  ///
  /// In de, this message translates to:
  /// **'Von ProPresenter abgelehnt, fehlt in der Playlist'**
  String get proPresenterEntryRefused;

  /// No description provided for @proPresenterEntryPlaceholder.
  ///
  /// In de, this message translates to:
  /// **'Platzhalter, in ProPresenter ersetzen'**
  String get proPresenterEntryPlaceholder;

  /// Export of a set to ProPresenter (ADR-0086).
  ///
  /// In de, this message translates to:
  /// **'Präsentation für «{song}»'**
  String proPresenterChoose(String song);

  /// No description provided for @proPresenterSearch.
  ///
  /// In de, this message translates to:
  /// **'Präsentation suchen'**
  String get proPresenterSearch;

  /// No description provided for @proPresenterUsePlaceholder.
  ///
  /// In de, this message translates to:
  /// **'Platzhalter mit dem Songtitel'**
  String get proPresenterUsePlaceholder;

  /// No description provided for @exportFormatProPresenterHint.
  ///
  /// In de, this message translates to:
  /// **'Neue Playlist für die Liedtexte, im selben Netzwerk'**
  String get exportFormatProPresenterHint;

  /// No description provided for @setExportHintProPresenter.
  ///
  /// In de, this message translates to:
  /// **'Legt in ProPresenter eine neue Playlist mit den Songs und Hinweisen des Sets an. Zuerst siehst du, welche Präsentation jeder Song bekommt.'**
  String get setExportHintProPresenter;

  /// No description provided for @proPresenterTestTitle.
  ///
  /// In de, this message translates to:
  /// **'ProPresenter-Test (Prototyp)'**
  String get proPresenterTestTitle;

  /// No description provided for @proPresenterTestTileHint.
  ///
  /// In de, this message translates to:
  /// **'Aus einem Set eine neue Playlist in ProPresenter anlegen'**
  String get proPresenterTestTileHint;

  /// No description provided for @proPresenterTestHint.
  ///
  /// In de, this message translates to:
  /// **'Legt in einem ProPresenter im selben Netzwerk eine neue Playlist an und zeigt, was ProPresenter annimmt. Bestehende Playlists und Präsentationen bleiben unverändert. Im Browser funktioniert der Test nicht, nimm dafür die App.'**
  String get proPresenterTestHint;

  /// No description provided for @proPresenterTestAddress.
  ///
  /// In de, this message translates to:
  /// **'Adresse von ProPresenter'**
  String get proPresenterTestAddress;

  /// No description provided for @proPresenterTestAddressHint.
  ///
  /// In de, this message translates to:
  /// **'IP-Adresse und Port aus den Netzwerk-Einstellungen von ProPresenter. Das Netzwerk muss dort eingeschaltet sein.'**
  String get proPresenterTestAddressHint;

  /// No description provided for @proPresenterTestAddressInvalid.
  ///
  /// In de, this message translates to:
  /// **'Gib eine Adresse im lokalen Netzwerk ein, z. B. 192.168.1.50:50001'**
  String get proPresenterTestAddressInvalid;

  /// ProPresenter test (ADR-0086).
  ///
  /// In de, this message translates to:
  /// **'Präsentationen: {presentations}, Bibliotheken: {libraries}'**
  String proPresenterTestConnected(int presentations, int libraries);

  /// No description provided for @proPresenterTestErrorHint.
  ///
  /// In de, this message translates to:
  /// **'Sind beide Geräte im selben Netzwerk, und ist das Netzwerk in ProPresenter eingeschaltet? Details stehen im Protokoll.'**
  String get proPresenterTestErrorHint;

  /// No description provided for @proPresenterTestSet.
  ///
  /// In de, this message translates to:
  /// **'Set'**
  String get proPresenterTestSet;

  /// No description provided for @proPresenterTestNoSets.
  ///
  /// In de, this message translates to:
  /// **'Diese Band hat noch kein Set. Lege zuerst eines an.'**
  String get proPresenterTestNoSets;

  /// No description provided for @proPresenterTestSongMissing.
  ///
  /// In de, this message translates to:
  /// **'Nicht in ProPresenter gefunden, wird ein Platzhalter'**
  String get proPresenterTestSongMissing;

  /// No description provided for @proPresenterPlaylistName.
  ///
  /// In de, this message translates to:
  /// **'Name der Playlist'**
  String get proPresenterPlaylistName;

  /// ProPresenter test (ADR-0086): the placeholders of the pattern, e.g. {yyyy}.
  ///
  /// In de, this message translates to:
  /// **'Platzhalter: {placeholders}'**
  String proPresenterPlaylistNameHint(String placeholders);

  /// No description provided for @proPresenterTestRun.
  ///
  /// In de, this message translates to:
  /// **'Test-Playlist anlegen'**
  String get proPresenterTestRun;

  /// No description provided for @proPresenterTestResult.
  ///
  /// In de, this message translates to:
  /// **'Ergebnis'**
  String get proPresenterTestResult;

  /// ProPresenter test (ADR-0086).
  ///
  /// In de, this message translates to:
  /// **'{stored} von {sent} Einträgen übernommen'**
  String proPresenterTestStored(int stored, int sent);

  /// ProPresenter test (ADR-0086).
  ///
  /// In de, this message translates to:
  /// **'Schau in ProPresenter nach der Playlist «{name}» und starte einen Song daraus. Danach kannst du sie dort löschen.'**
  String proPresenterTestLook(String name);

  /// No description provided for @proPresenterTestKindHeader.
  ///
  /// In de, this message translates to:
  /// **'Überschrift'**
  String get proPresenterTestKindHeader;

  /// ProPresenter test (ADR-0086).
  ///
  /// In de, this message translates to:
  /// **'Song (Variante {variant})'**
  String proPresenterTestKindSong(int variant);

  /// No description provided for @proPresenterTestKindPlaceholder.
  ///
  /// In de, this message translates to:
  /// **'Platzhalter'**
  String get proPresenterTestKindPlaceholder;

  /// No description provided for @proPresenterTestAccepted.
  ///
  /// In de, this message translates to:
  /// **'Angenommen'**
  String get proPresenterTestAccepted;

  /// No description provided for @proPresenterTestRefused.
  ///
  /// In de, this message translates to:
  /// **'Nicht angenommen'**
  String get proPresenterTestRefused;

  /// No description provided for @proPresenterTestArrangementsRun.
  ///
  /// In de, this message translates to:
  /// **'Arrangements testen'**
  String get proPresenterTestArrangementsRun;

  /// No description provided for @proPresenterTestArrangementsHint.
  ///
  /// In de, this message translates to:
  /// **'Legt eine weitere neue Playlist an: jeden gefundenen Song des Sets einmal pro Arrangement, das er in ProPresenter hat.'**
  String get proPresenterTestArrangementsHint;

  /// No description provided for @proPresenterTestArrangementsNone.
  ///
  /// In de, this message translates to:
  /// **'Kein Song des Sets hat in ProPresenter ein anderes Arrangement als das, das ProPresenter selbst setzt. Lege dort bei einem Song ein zweites an und teste erneut.'**
  String get proPresenterTestArrangementsNone;

  /// ProPresenter test of arrangements (ADR-0086).
  ///
  /// In de, this message translates to:
  /// **'{stored} von {sent} Arrangements übernommen'**
  String proPresenterTestArrangementsStored(int stored, int sent);

  /// ProPresenter test of arrangements (ADR-0086).
  ///
  /// In de, this message translates to:
  /// **'Öffne in ProPresenter die Playlist «{name}» und prüfe, ob jeder Eintrag das Arrangement aus seinem Namen hat. Danach kannst du sie dort löschen.'**
  String proPresenterTestArrangementsLook(String name);

  /// ProPresenter test of arrangements (ADR-0086).
  ///
  /// In de, this message translates to:
  /// **'Arrangement (Variante {variant})'**
  String proPresenterTestArrangementsWay(int variant);

  /// No description provided for @proPresenterTestArrangementsDefault.
  ///
  /// In de, this message translates to:
  /// **'setzt ProPresenter selbst'**
  String get proPresenterTestArrangementsDefault;

  /// No description provided for @tunerTitle.
  ///
  /// In de, this message translates to:
  /// **'Stimmgerät'**
  String get tunerTitle;

  /// No description provided for @tunerChromatic.
  ///
  /// In de, this message translates to:
  /// **'Chromatisch'**
  String get tunerChromatic;

  /// Tuner (ADR-0085).
  ///
  /// In de, this message translates to:
  /// **'Bass, {count} Saiten'**
  String tunerBassStrings(int count);

  /// No description provided for @tunerPlay.
  ///
  /// In de, this message translates to:
  /// **'Spiele eine Saite'**
  String get tunerPlay;

  /// No description provided for @tunerInTune.
  ///
  /// In de, this message translates to:
  /// **'Stimmt'**
  String get tunerInTune;

  /// Tuner (ADR-0085).
  ///
  /// In de, this message translates to:
  /// **'{cents} Cent zu tief'**
  String tunerTooLow(int cents);

  /// Tuner (ADR-0085).
  ///
  /// In de, this message translates to:
  /// **'{cents} Cent zu hoch'**
  String tunerTooHigh(int cents);

  /// No description provided for @tunerReferencePitch.
  ///
  /// In de, this message translates to:
  /// **'Kammerton A'**
  String get tunerReferencePitch;

  /// No description provided for @tunerReferenceLower.
  ///
  /// In de, this message translates to:
  /// **'Kammerton tiefer'**
  String get tunerReferenceLower;

  /// No description provided for @tunerReferenceHigher.
  ///
  /// In de, this message translates to:
  /// **'Kammerton höher'**
  String get tunerReferenceHigher;

  /// Tuner (ADR-0085): error when the typed reference pitch is outside the range.
  ///
  /// In de, this message translates to:
  /// **'Gib eine ganze Zahl von {min} bis {max} Hz ein.'**
  String tunerReferenceRange(int min, int max);

  /// No description provided for @tunerMicrophoneDenied.
  ///
  /// In de, this message translates to:
  /// **'setDING darf das Mikrofon nicht verwenden. Erlaube es in den Einstellungen des Geräts, damit das Stimmgerät die Saite hört.'**
  String get tunerMicrophoneDenied;

  /// No description provided for @tunerMicrophoneUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Das Mikrofon ist nicht verfügbar.'**
  String get tunerMicrophoneUnavailable;

  /// No description provided for @tunerRetry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get tunerRetry;

  /// No description provided for @tunerTuning.
  ///
  /// In de, this message translates to:
  /// **'Stimmung'**
  String get tunerTuning;

  /// Tuner tunings (ADR-0085, #1835).
  ///
  /// In de, this message translates to:
  /// **'{instrument}: {tuning}'**
  String tunerTuningOf(String instrument, String tuning);

  /// No description provided for @tunerStandard.
  ///
  /// In de, this message translates to:
  /// **'Standard'**
  String get tunerStandard;

  /// No description provided for @tunerDropD.
  ///
  /// In de, this message translates to:
  /// **'Drop D'**
  String get tunerDropD;

  /// No description provided for @tunerHalfStepDown.
  ///
  /// In de, this message translates to:
  /// **'Halbton tiefer'**
  String get tunerHalfStepDown;

  /// No description provided for @tunerDadgad.
  ///
  /// In de, this message translates to:
  /// **'DADGAD'**
  String get tunerDadgad;

  /// No description provided for @tunerOpenG.
  ///
  /// In de, this message translates to:
  /// **'Open G'**
  String get tunerOpenG;

  /// No description provided for @tunerEditTunings.
  ///
  /// In de, this message translates to:
  /// **'Eigene Stimmungen bearbeiten …'**
  String get tunerEditTunings;

  /// No description provided for @tunerTuningsTitle.
  ///
  /// In de, this message translates to:
  /// **'Eigene Stimmungen'**
  String get tunerTuningsTitle;

  /// No description provided for @tunerTuningsHint.
  ///
  /// In de, this message translates to:
  /// **'Deine eigenen Stimmungen siehst nur du. Sie stehen im Stimmgerät auf all deinen Geräten zur Auswahl.'**
  String get tunerTuningsHint;

  /// No description provided for @tunerTuningsEmpty.
  ///
  /// In de, this message translates to:
  /// **'Du hast noch keine eigenen Stimmungen.'**
  String get tunerTuningsEmpty;

  /// No description provided for @tunerNewTuning.
  ///
  /// In de, this message translates to:
  /// **'Neue Stimmung'**
  String get tunerNewTuning;

  /// No description provided for @tunerEditTuning.
  ///
  /// In de, this message translates to:
  /// **'Stimmung bearbeiten'**
  String get tunerEditTuning;

  /// No description provided for @tunerTuningName.
  ///
  /// In de, this message translates to:
  /// **'Name'**
  String get tunerTuningName;

  /// No description provided for @tunerTuningTemplate.
  ///
  /// In de, this message translates to:
  /// **'Vorlage'**
  String get tunerTuningTemplate;

  /// No description provided for @tunerTuningEmpty.
  ///
  /// In de, this message translates to:
  /// **'Leer'**
  String get tunerTuningEmpty;

  /// Tuner tunings (ADR-0085, #1835).
  ///
  /// In de, this message translates to:
  /// **'Saite {number}'**
  String tunerString(int number);

  /// No description provided for @tunerNote.
  ///
  /// In de, this message translates to:
  /// **'Ton'**
  String get tunerNote;

  /// No description provided for @tunerOctave.
  ///
  /// In de, this message translates to:
  /// **'Oktave'**
  String get tunerOctave;

  /// No description provided for @tunerAddString.
  ///
  /// In de, this message translates to:
  /// **'Saite hinzufügen'**
  String get tunerAddString;

  /// No description provided for @tunerRemoveString.
  ///
  /// In de, this message translates to:
  /// **'Saite entfernen'**
  String get tunerRemoveString;

  /// Tuner tunings (ADR-0085, #1835).
  ///
  /// In de, this message translates to:
  /// **'«{name}» gelöscht'**
  String tunerTuningDeleted(String name);

  /// Tooltip of the + button in the song picker of a set that adds a chosen song once more (#1903).
  ///
  /// In de, this message translates to:
  /// **'Nochmals hinzufügen'**
  String get pickSongAgain;

  /// No description provided for @settingsHeadingLiveQuick.
  ///
  /// In de, this message translates to:
  /// **'Schnelltaste im Live-Modus'**
  String get settingsHeadingLiveQuick;

  /// No description provided for @settingsLiveQuickButton.
  ///
  /// In de, this message translates to:
  /// **'Schnelltaste anzeigen'**
  String get settingsLiveQuickButton;

  /// No description provided for @settingsLiveQuickButtonHint.
  ///
  /// In de, this message translates to:
  /// **'Ein halb durchsichtiger Knopf unten am Rand öffnet deine Aktionen. Mit nur einer Aktion löst er sie direkt aus.'**
  String get settingsLiveQuickButtonHint;

  /// No description provided for @settingsLiveQuickActions.
  ///
  /// In de, this message translates to:
  /// **'Aktionen der Schnelltaste'**
  String get settingsLiveQuickActions;

  /// No description provided for @settingsLiveQuickActionsHint.
  ///
  /// In de, this message translates to:
  /// **'Eine bis fünf Aktionen. Ziehe sie in deine Reihenfolge.'**
  String get settingsLiveQuickActionsHint;

  /// No description provided for @settingsLiveQuickLabels.
  ///
  /// In de, this message translates to:
  /// **'Schnellaktionen beschriften'**
  String get settingsLiveQuickLabels;

  /// No description provided for @settingsLiveQuickLabelsHint.
  ///
  /// In de, this message translates to:
  /// **'Mit Namen neben dem Symbol. Ohne zeigt langes Drücken den Namen.'**
  String get settingsLiveQuickLabelsHint;

  /// No description provided for @settingsLiveQuickButtonLeft.
  ///
  /// In de, this message translates to:
  /// **'Schnelltaste links'**
  String get settingsLiveQuickButtonLeft;

  /// No description provided for @settingsLiveQuickButtonLeftHint.
  ///
  /// In de, this message translates to:
  /// **'Unten links statt unten rechts.'**
  String get settingsLiveQuickButtonLeftHint;

  /// Tooltip of the floating button of live mode that opens the chosen actions (#2097).
  ///
  /// In de, this message translates to:
  /// **'Schnellaktionen öffnen'**
  String get liveQuickOpen;

  /// No description provided for @liveQuickClose.
  ///
  /// In de, this message translates to:
  /// **'Schnellaktionen schliessen'**
  String get liveQuickClose;

  /// Label of the drag handle of an action of the quick button (#2097).
  ///
  /// In de, this message translates to:
  /// **'Aktion verschieben'**
  String get liveQuickMove;

  /// No description provided for @liveQuickControls.
  ///
  /// In de, this message translates to:
  /// **'Steuerleiste'**
  String get liveQuickControls;

  /// No description provided for @liveQuickAnnotations.
  ///
  /// In de, this message translates to:
  /// **'Notizen ein- und ausblenden'**
  String get liveQuickAnnotations;

  /// No description provided for @liveQuickChordView.
  ///
  /// In de, this message translates to:
  /// **'Akkordansicht wechseln'**
  String get liveQuickChordView;

  /// No description provided for @liveQuickBeat.
  ///
  /// In de, this message translates to:
  /// **'Takt starten und stoppen'**
  String get liveQuickBeat;

  /// No description provided for @partNoteAdd.
  ///
  /// In de, this message translates to:
  /// **'Notiz zu diesem Teil'**
  String get partNoteAdd;

  /// No description provided for @partNoteTitle.
  ///
  /// In de, this message translates to:
  /// **'Notiz: {part}'**
  String partNoteTitle(String part);

  /// No description provided for @partNoteHint.
  ///
  /// In de, this message translates to:
  /// **'z. B. Break vor der letzten Zeile'**
  String get partNoteHint;

  /// No description provided for @partNoteAll.
  ///
  /// In de, this message translates to:
  /// **'{part} (alle)'**
  String partNoteAll(String part);

  /// No description provided for @partNotePass.
  ///
  /// In de, this message translates to:
  /// **'{part}, {time}. Mal'**
  String partNotePass(String part, int time);

  /// No description provided for @partNoteEvery.
  ///
  /// In de, this message translates to:
  /// **'Für alle gleichen Teile'**
  String get partNoteEvery;

  /// No description provided for @partNoteEveryOn.
  ///
  /// In de, this message translates to:
  /// **'Erscheint bei jedem Teil «{part}»'**
  String partNoteEveryOn(String part);

  /// No description provided for @partNoteEveryOff.
  ///
  /// In de, this message translates to:
  /// **'Erscheint nur an dieser Stelle'**
  String get partNoteEveryOff;

  /// No description provided for @partNoteTooLong.
  ///
  /// In de, this message translates to:
  /// **'Dort steht schon eine Notiz. Zusammen sind sie länger als {max} Zeichen.'**
  String partNoteTooLong(int max);

  /// No description provided for @partNoteDeleted.
  ///
  /// In de, this message translates to:
  /// **'Notiz gelöscht'**
  String get partNoteDeleted;

  /// No description provided for @partNotesLost.
  ///
  /// In de, this message translates to:
  /// **'Notizen ohne ihren Teil'**
  String get partNotesLost;

  /// No description provided for @partNoteBreak.
  ///
  /// In de, this message translates to:
  /// **'Break'**
  String get partNoteBreak;

  /// No description provided for @partNoteFill.
  ///
  /// In de, this message translates to:
  /// **'Fill'**
  String get partNoteFill;

  /// No description provided for @partNoteStop.
  ///
  /// In de, this message translates to:
  /// **'Stopp'**
  String get partNoteStop;

  /// No description provided for @partNoteAccent.
  ///
  /// In de, this message translates to:
  /// **'Betonung'**
  String get partNoteAccent;

  /// No description provided for @partNoteSofter.
  ///
  /// In de, this message translates to:
  /// **'leiser'**
  String get partNoteSofter;

  /// No description provided for @partNoteLouder.
  ///
  /// In de, this message translates to:
  /// **'lauter'**
  String get partNoteLouder;

  /// No description provided for @songChanges.
  ///
  /// In de, this message translates to:
  /// **'Änderungsverlauf'**
  String get songChanges;

  /// No description provided for @songChangesOf.
  ///
  /// In de, this message translates to:
  /// **'Änderungsverlauf · {title}'**
  String songChangesOf(String title);

  /// No description provided for @songChangesEmpty.
  ///
  /// In de, this message translates to:
  /// **'Noch keine Änderungen aufgezeichnet.'**
  String get songChangesEmpty;

  /// No description provided for @songChangesOffline.
  ///
  /// In de, this message translates to:
  /// **'Der Änderungsverlauf kommt vom Server. Verbinde dich mit dem Internet und versuche es erneut.'**
  String get songChangesOffline;

  /// No description provided for @songChangesUnavailable.
  ///
  /// In de, this message translates to:
  /// **'Der Änderungsverlauf ist nicht verfügbar: Der Server kennt ihn noch nicht, oder du gehörst nicht mehr zur Organisation.'**
  String get songChangesUnavailable;

  /// No description provided for @songChangesRetry.
  ///
  /// In de, this message translates to:
  /// **'Erneut versuchen'**
  String get songChangesRetry;

  /// No description provided for @songChangesMore.
  ///
  /// In de, this message translates to:
  /// **'Ältere Änderungen laden'**
  String get songChangesMore;

  /// No description provided for @songChangeUnknown.
  ///
  /// In de, this message translates to:
  /// **'Unbekannte Person'**
  String get songChangeUnknown;

  /// No description provided for @songChangeBaseline.
  ///
  /// In de, this message translates to:
  /// **'Stand zu Beginn des Verlaufs'**
  String get songChangeBaseline;

  /// No description provided for @songChangeAttachmentAdded.
  ///
  /// In de, this message translates to:
  /// **'Anhang «{name}» hinzugefügt'**
  String songChangeAttachmentAdded(String name);

  /// No description provided for @songChangeAttachmentRemoved.
  ///
  /// In de, this message translates to:
  /// **'Anhang «{name}» entfernt'**
  String songChangeAttachmentRemoved(String name);

  /// No description provided for @songChangeTitle.
  ///
  /// In de, this message translates to:
  /// **'Titel {after} statt {before}'**
  String songChangeTitle(String before, String after);

  /// No description provided for @songChangeKey.
  ///
  /// In de, this message translates to:
  /// **'Tonart {after} statt {before}'**
  String songChangeKey(String before, String after);

  /// No description provided for @songChangeTempo.
  ///
  /// In de, this message translates to:
  /// **'Tempo {after} statt {before}'**
  String songChangeTempo(String before, String after);

  /// No description provided for @songChangeLines.
  ///
  /// In de, this message translates to:
  /// **'{count, plural, =1{1 Zeile geändert} other{{count} Zeilen geändert}}'**
  String songChangeLines(int count);

  /// No description provided for @songChangeBefore.
  ///
  /// In de, this message translates to:
  /// **'Vorher'**
  String get songChangeBefore;

  /// No description provided for @songChangeAfter.
  ///
  /// In de, this message translates to:
  /// **'Nachher'**
  String get songChangeAfter;

  /// No description provided for @songChangeOpenSong.
  ///
  /// In de, this message translates to:
  /// **'Song öffnen'**
  String get songChangeOpenSong;

  /// No description provided for @dayToday.
  ///
  /// In de, this message translates to:
  /// **'Heute'**
  String get dayToday;

  /// No description provided for @dayYesterday.
  ///
  /// In de, this message translates to:
  /// **'Gestern'**
  String get dayYesterday;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'it',
    'pt',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
    case 'it':
      return AppLocalizationsIt();
    case 'pt':
      return AppLocalizationsPt();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

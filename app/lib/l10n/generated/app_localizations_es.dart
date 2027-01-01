// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'setDING';

  @override
  String get navSets => 'Sets';

  @override
  String get navSongs => 'Canciones';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get settingsSearch => 'Buscar ajustes';

  @override
  String get settingsSearchEmpty => 'No se ha encontrado ningún ajuste';

  @override
  String get cancel => 'Cancelar';

  @override
  String get save => 'Guardar';

  @override
  String get delete => 'Eliminar';

  @override
  String get edit => 'Editar';

  @override
  String get add => 'Añadir';

  @override
  String get ok => 'OK';

  @override
  String get close => 'Cerrar';

  @override
  String get rename => 'Renombrar';

  @override
  String get discard => 'Descartar';

  @override
  String get untitled => 'Sin título';

  @override
  String errorGeneric(String error) {
    return 'Algo salió mal: $error';
  }

  @override
  String get songsEmpty =>
      'Aún no hay canciones. Crea una canción nueva o importa archivos ChordPro.';

  @override
  String get searchSongs => 'Buscar canciones';

  @override
  String get searchClear => 'Borrar búsqueda';

  @override
  String get searchSongTitles => 'Buscar títulos';

  @override
  String get searchTitlesOnly => 'Buscar solo en los títulos';

  @override
  String songIndexJump(String section) {
    return 'Ir a $section';
  }

  @override
  String get newSong => 'Nueva canción';

  @override
  String get newPdfSong => 'Nueva canción PDF';

  @override
  String get importFiles => 'Importar archivos';

  @override
  String get importTitle => 'Importar archivos ChordPro';

  @override
  String get importDescription =>
      'Compatibles: .cho, .chordpro, .chopro, .crd, .pro, .txt, archivos ZIP con estos archivos y copias de seguridad de setDING.';

  @override
  String get importGermanNotation =>
      'Los archivos usan la notación alemana (H/B)';

  @override
  String get importGermanNotationHint =>
      'Los acordes se convierten a la notación internacional al importar.';

  @override
  String get importOpenAfter => 'Abrir después de importar';

  @override
  String get importOpenAfterHint =>
      'Si se importa una sola canción, se abre enseguida.';

  @override
  String get chooseFiles => 'Elegir archivos';

  @override
  String importResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones importadas',
      one: '1 canción importada',
      zero: 'No se importó ninguna canción',
    );
    return '$_temp0';
  }

  @override
  String importSkipped(String files) {
    return 'Omitidos: $files';
  }

  @override
  String get deleteSongTitle => '¿Eliminar la canción?';

  @override
  String deleteSongMessage(String title) {
    return '\"$title\" se eliminará y se quitará de todos los sets.';
  }

  @override
  String get attachmentsTooltip => 'Tiene adjuntos (PDF, imágenes)';

  @override
  String get keyOriginal => 'Original';

  @override
  String get keyOfBand => 'Banda';

  @override
  String get keyOfSet => 'Set';

  @override
  String get capo => 'Cejilla';

  @override
  String capoValue(int fret) {
    return 'Cejilla $fret';
  }

  @override
  String capoLabel(int fret) {
    return 'Cejilla: $fret';
  }

  @override
  String capoLabelWithKey(int fret, String key) {
    return 'Cejilla: $fret ($key)';
  }

  @override
  String capoAsInSongLabel(String capo) {
    return '$capo, como en la canción';
  }

  @override
  String get noCapo => 'Sin cejilla';

  @override
  String capoAsInSong(int fret) {
    return 'Cejilla $fret (como en la canción)';
  }

  @override
  String get allTags => 'Todas';

  @override
  String get tagsFilter => 'Etiquetas';

  @override
  String get filterByTags => 'Filtrar por etiquetas';

  @override
  String get addTag => 'Añadir etiqueta';

  @override
  String get songTags => 'Etiquetas';

  @override
  String showSongsWithTag(String tag) {
    return 'Mostrar las canciones con la etiqueta «$tag»';
  }

  @override
  String get tagsNone => 'Sin etiquetas';

  @override
  String get tagsMatchAll => 'Solo canciones con todas las etiquetas elegidas';

  @override
  String get importTagsHint =>
      'Cada canción importada recibe estas etiquetas, p. ej. \"Navidad 2026\".';

  @override
  String get tagSelected => 'Etiquetas de la selección';

  @override
  String get tagSelectedAdd => 'Añadir';

  @override
  String get tagSelectedRemove => 'Quitar';

  @override
  String get tagSelectedRemoveHint =>
      'Toca las etiquetas que se quitarán de las canciones seleccionadas.';

  @override
  String tagsNotEditable(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones que no puedes editar',
      one: '1 canción que no puedes editar',
    );
    return '$_temp0';
  }

  @override
  String get manageTags => 'Gestionar etiquetas …';

  @override
  String get manageTagsTitle => 'Gestionar etiquetas';

  @override
  String get renameTag => 'Renombrar etiqueta';

  @override
  String get removeTag => 'Quitar etiqueta';

  @override
  String get renameTagTitle => '¿Renombrar etiqueta?';

  @override
  String renameTagMessage(String from, String to, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '\"$from\" pasa a ser \"$to\" en $_temp0.';
  }

  @override
  String get mergeTagsTitle => '¿Combinar etiquetas?';

  @override
  String mergeTagsMessage(String from, String to, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '\"$to\" ya existe. \"$from\" se sustituye por \"$to\" en $_temp0.';
  }

  @override
  String get mergeTags => 'Combinar';

  @override
  String get removeTagTitle => '¿Quitar etiqueta?';

  @override
  String removeTagMessage(String tag, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '\"$tag\" se quita de $_temp0. Las canciones se conservan.';
  }

  @override
  String tagsChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones modificadas',
      one: '1 canción modificada',
      zero: 'Ninguna canción modificada',
    );
    return '$_temp0';
  }

  @override
  String tagsSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones con un conflicto abierto omitidas',
      one: '1 canción con un conflicto abierto omitida',
    );
    return '$_temp0';
  }

  @override
  String tagSpellingHint(String tags) {
    return 'La biblioteca escribe estas etiquetas de otra forma: $tags';
  }

  @override
  String get tagSpellingAdopt => 'Usar';

  @override
  String tagsFilterMore(String tag, int count) {
    return '$tag +$count';
  }

  @override
  String get notes => 'Mis notas';

  @override
  String get notesHint => 'Solo tú ves esta nota.';

  @override
  String get editSource => 'Editar ChordPro';

  @override
  String get attachments => 'Adjuntos';

  @override
  String get addAttachment => 'Adjuntar archivo';

  @override
  String get noAttachments => 'Aún no hay adjuntos.';

  @override
  String attachmentTooLarge(String limit) {
    return 'El archivo supera $limit y no se puede adjuntar.';
  }

  @override
  String get songLinks => 'Fuentes';

  @override
  String get noSongLinks =>
      'Aún no hay fuentes. Añade grabaciones de YouTube, Spotify y similares.';

  @override
  String get addSongLink => 'Añadir enlace';

  @override
  String get editSongLink => 'Editar enlace';

  @override
  String get deleteSongLink => 'Quitar fuente';

  @override
  String get deleteSongLinkMessage => '¿Quitar esta fuente de la canción?';

  @override
  String get songLinkUrl => 'Enlace (URL)';

  @override
  String get songLinkLabel => 'Etiqueta (opcional)';

  @override
  String get songLinkLabelHint => 'Live 2009';

  @override
  String get songLinkInvalid =>
      'Introduce un enlace web que empiece por https:// (sin |).';

  @override
  String get songLinkFailed => 'No se pudo abrir el enlace.';

  @override
  String songSelectNumber(String number) {
    return 'Número CCLI $number';
  }

  @override
  String get attachmentName => 'Nombre del adjunto';

  @override
  String pagesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
    );
    return '$_temp0';
  }

  @override
  String get liveView => 'Mostrar en modo en vivo';

  @override
  String get liveViewChordPro => 'Texto ChordPro';

  @override
  String get pdfCropMargin => 'Recortar el margen blanco de los PDF';

  @override
  String get pdfCropMarginHint =>
      'En modo en vivo, el contenido de las páginas llena la pantalla';

  @override
  String get exportSong => 'Exportar';

  @override
  String get exported => 'Exportado';

  @override
  String get fileSaved => 'Guardado';

  @override
  String get exportedOpen => 'Abrir';

  @override
  String get openFileFailed => 'Ninguna app pudo abrir el archivo.';

  @override
  String get playLive => 'Tocar en vivo';

  @override
  String get live => 'En vivo';

  @override
  String get chordView => 'Vista de acordes';

  @override
  String get useDeviceSetting => 'Como en los ajustes';

  @override
  String get on => 'Activado';

  @override
  String get off => 'Desactivado';

  @override
  String get fontLarger => 'Texto más grande';

  @override
  String get fontSmaller => 'Texto más pequeño';

  @override
  String get fitToPage => 'Ajustar a la página';

  @override
  String get resetAdjustments => 'Restablecer ajustes personales';

  @override
  String get personalAdjustments => 'Ajustes personales';

  @override
  String get scopePersonal =>
      'Solo para ti: la canción no cambia para nadie más.';

  @override
  String get scopeSet => 'Para este set: se aplica a toda la banda.';

  @override
  String get scopeBand => 'Para toda la banda: se aplica en todos sus sets.';

  @override
  String get scopeSong =>
      'Para la canción: la cambia para todos en la organización.';

  @override
  String get keyPickerPersonal => 'Mi tonalidad – solo para mí';

  @override
  String get keyPickerSet => 'Tonalidad en este set – para toda la banda';

  @override
  String get keyPickerBand => 'Tonalidad de la banda – para todos sus sets';

  @override
  String get keyPickerPreview =>
      'Tonalidad de la vista previa – solo para ver, la canción no cambia';

  @override
  String get keyPickerTemporary =>
      'Mi tonalidad por ahora – solo en este dispositivo, hasta que salgas del modo en vivo';

  @override
  String liveKeyTemporary(String key) {
    return 'temporal (set: $key)';
  }

  @override
  String get keyUseForBand => 'Usar como tonalidad de la banda';

  @override
  String keyUseForBandTitle(String key) {
    return '¿$key como tonalidad de la banda?';
  }

  @override
  String get keyUseForBandMessage =>
      'A partir de ahora la banda toca la canción en esta tonalidad, en todos sus sets. Este set suena igual que ahora.';

  @override
  String keyUseForBandOtherSets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sets más con esta canción también cambian de tonalidad.',
      one: '1 set más con esta canción también cambia de tonalidad.',
    );
    return '$_temp0';
  }

  @override
  String get keyUseForBandAction => 'Usar';

  @override
  String keyUseForBandDone(String key) {
    return 'Tonalidad de la banda: $key';
  }

  @override
  String get editTitle => 'Editar título';

  @override
  String get title => 'Título';

  @override
  String get artist => 'Artista';

  @override
  String get noContent => 'Esta canción aún no tiene texto ChordPro.';

  @override
  String get addChordPro => 'Añadir texto ChordPro';

  @override
  String keyLabel(String key) {
    return 'Tonalidad: $key';
  }

  @override
  String bpm(int tempo) {
    return '$tempo BPM';
  }

  @override
  String get noKeyForDegrees =>
      'Los números Nashville y los números romanos necesitan una tonalidad en la canción.';

  @override
  String get firstVerseChordsOnly => 'Acordes solo en la estrofa 1';

  @override
  String get noVersesForFirstVerseChords =>
      'La canción no tiene más estrofas con acordes.';

  @override
  String get verseChords => 'Acordes en las estrofas';

  @override
  String get verseChordsAll => 'Acordes en todas las estrofas';

  @override
  String get verseChordsStacked => 'Estrofas apiladas';

  @override
  String get chorusesStacked => 'Estribillos apilados';

  @override
  String get settingsVerseChordsHint =>
      'Se aplica a todas las canciones en este dispositivo. Para una canción puedes elegir otra cosa en los ajustes personales o en el modo en vivo.';

  @override
  String get settingsChorusesStackedHint =>
      'Los estribillos cuya letra cambia se apilan en todas las canciones en este dispositivo. Para una canción puedes elegir otra cosa.';

  @override
  String get editorTitleNew => 'Nueva canción';

  @override
  String get editorTitleEdit => 'Editar canción';

  @override
  String get insertChord => 'Insertar acorde';

  @override
  String get editorChordButton => 'Acorde';

  @override
  String get discardChangesTitle => '¿Descartar los cambios?';

  @override
  String get discardChangesMessage => 'Tus cambios aún no se han guardado.';

  @override
  String get settingsEditorFontSizeHint => 'Solo vale en este dispositivo.';

  @override
  String get editorSettings => 'Ajustes del editor';

  @override
  String get settingsEditorFontSize => 'Tamaño de letra en el editor';

  @override
  String get transposeText => 'Transportar';

  @override
  String get transposeAction => 'Transportar';

  @override
  String get transposeSelection => 'Selección';

  @override
  String get transposeSong => 'Toda la canción';

  @override
  String get transposeKey => 'Nueva tonalidad';

  @override
  String get transposeUp => 'Un semitono más alto';

  @override
  String get transposeDown => 'Un semitono más bajo';

  @override
  String get transposeHint =>
      'Cambia los acordes y la tonalidad en el texto, es decir, para todos. Las tablaturas y partituras se quedan como están.';

  @override
  String get transposeHintSets =>
      'Las tonalidades elegidas en los sets, para la banda o para ti se desplazan también.';

  @override
  String get transposeNone => 'Aquí no hay acordes que transportar.';

  @override
  String get editorStartHint => 'Empieza a escribir o comienza así:';

  @override
  String get editorStartPaste => 'Pegar texto';

  @override
  String get editorStartPasteHint =>
      'Desde el portapapeles. Se reconocen los acordes sobre la letra y las secciones como «Verse 1».';

  @override
  String get editorStartTemplate => 'Empezar con una plantilla';

  @override
  String get editorStartTemplateHint =>
      'Título, artista, tonalidad, una estrofa y un estribillo para rellenar.';

  @override
  String get editorStartNoText =>
      'No hay texto en el portapapeles o setDING no puede leerlo. Pégalo con Ctrl+V o con una pulsación larga.';

  @override
  String get editorProblems => 'Problemas en el texto';

  @override
  String get editorProblemsHint =>
      'Estos lugares probablemente no se muestran como se desea. Toca uno para ir allí.';

  @override
  String get editorProblemsNone => 'No se han encontrado problemas.';

  @override
  String get editorOutline => 'Esquema';

  @override
  String get editorOutlineEmpty =>
      'La canción aún no tiene secciones. Inserta una con «Sección» en la barra.';

  @override
  String get editorOutlineDuplicate => 'Duplicar sección';

  @override
  String get editorOutlineMove => 'Arrastra para mover';

  @override
  String get renameSection => 'Renombrar sección';

  @override
  String get renameSectionNone => 'Coloca primero el cursor en una sección.';

  @override
  String get renumberVerses => 'Renumerar las estrofas';

  @override
  String get renumberVersesNone => 'No hay estrofas que renumerar.';

  @override
  String get renumberVersesDone => 'Estrofas renumeradas.';

  @override
  String get renumberVersesBands =>
      'Estrofas renumeradas. Si una banda tiene su propia secuencia, cambia allí los números a mano.';

  @override
  String get copyChords => 'Copiar acordes';

  @override
  String get copyChordsFrom => 'De';

  @override
  String get copyChordsTo => 'A';

  @override
  String get copyChordsAction => 'Copiar';

  @override
  String get copyChordsHas => 'Ya tiene acordes';

  @override
  String get copyChordsHint =>
      'Línea por línea, en las sílabas correspondientes. Comprueba después si los acordes son correctos.';

  @override
  String get copyChordsReplaces =>
      'Una sección elegida ya tiene acordes. Se reemplazan.';

  @override
  String get copyChordsNone =>
      'Para ello, la canción necesita dos secciones con letra, una de ellas con acordes.';

  @override
  String get chordMode => 'Editar acordes';

  @override
  String get chordModeTooltip =>
      'Poner, cambiar y mover acordes tocando la vista previa';

  @override
  String get chordModeHint => 'Toca una sílaba, un espacio o un acorde.';

  @override
  String get chordModeSet => 'Elige un acorde para este lugar';

  @override
  String get chordModeChange =>
      'Cambia el acorde o arrástralo en la vista previa';

  @override
  String get chordModeOther => 'Otro acorde';

  @override
  String get chordModeInvalid => 'No es un acorde, p. ej. Am7 o D/F#.';

  @override
  String get chordModeRemove => 'Eliminar acorde';

  @override
  String get chordModeDone => 'Terminar de editar acordes';

  @override
  String get nudgeChordLeft => 'Un carácter a la izquierda';

  @override
  String get nudgeChordRight => 'Un carácter a la derecha';

  @override
  String editorImprovements(int count) {
    return '$count mejoras posibles';
  }

  @override
  String get editorImprovementsApplyAll => 'Aplicar todas';

  @override
  String get editorImprovementsShowList => 'Mostrar las mejoras';

  @override
  String get editorImprovementsHideList => 'Cerrar la lista';

  @override
  String get editorSection => 'Sección';

  @override
  String get editorInsert => 'Insertar';

  @override
  String get editorComment => 'Comentario';

  @override
  String get editorMoreSections => 'Más secciones';

  @override
  String get editorGroupTextFormat => 'Formato de texto';

  @override
  String get editorGroupSpecialChords => 'Acordes especiales';

  @override
  String get editorGroupLayout => 'Diseño';

  @override
  String get editorGroupMoveChord => 'Mover acorde';

  @override
  String get showPreview => 'Mostrar vista previa';

  @override
  String get hidePreview => 'Ocultar vista previa';

  @override
  String get songDetailsMore => 'Más datos';

  @override
  String get editorSaved => 'Guardado';

  @override
  String get draftTitle => '¿Restaurar el texto no guardado?';

  @override
  String get draftMessage =>
      'La última vez no se guardaron algunos cambios. Solo existen en este dispositivo.';

  @override
  String get draftMessageChanged =>
      'La última vez no se guardaron algunos cambios. Solo existen en este dispositivo. La canción ha cambiado desde entonces; si guardas el texto restaurado, reemplaza esos cambios.';

  @override
  String get songChangedMeanwhileTitle => 'La canción cambió mientras tanto';

  @override
  String get songChangedMeanwhileMessage =>
      'Mientras editabas la canción, se cambió en otro lugar. Si la sobrescribes, se pierden esos cambios.';

  @override
  String get overwrite => 'Sobrescribir';

  @override
  String get restore => 'Restaurar';

  @override
  String get sectionVerse => 'Verse';

  @override
  String get sectionChorus => 'Chorus';

  @override
  String get sectionBridge => 'Bridge';

  @override
  String get sectionTab => 'Tab';

  @override
  String get sectionGrid => 'Grid';

  @override
  String get setsEmpty =>
      'Aún no hay sets. Crea un set para tu próximo concierto.';

  @override
  String get newSet => 'Nuevo set';

  @override
  String get editSet => 'Editar set';

  @override
  String get setName => 'Nombre';

  @override
  String get gigDate => 'Fecha';

  @override
  String get venue => 'Lugar';

  @override
  String get noDate => 'Sin fecha';

  @override
  String get pickDate => 'Elegir fecha';

  @override
  String get clearDate => 'Quitar fecha';

  @override
  String listAnd(String items, String last) {
    return '$items y $last';
  }

  @override
  String get addSetDate => 'Añadir fecha';

  @override
  String get removeSetDate => 'Quitar esta fecha';

  @override
  String get noTime => 'Sin hora';

  @override
  String get pickTime => 'Elegir hora';

  @override
  String get clearTime => 'Quitar hora';

  @override
  String itemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos',
      one: '1 elemento',
      zero: 'Vacío',
    );
    return '$_temp0';
  }

  @override
  String offlineMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones no disponibles sin conexión',
      one: '1 canción no disponible sin conexión',
    );
    return '$_temp0';
  }

  @override
  String get offlineMissingTooltip =>
      'No todas las canciones y PDF de este set están en el dispositivo. Conéctalo a la red y espera la sincronización.';

  @override
  String syncStale(String time) {
    return 'Última sincronización con el servidor: $time. Puede que los sets de este dispositivo no estén actualizados.';
  }

  @override
  String get syncStaleNever =>
      'Este dispositivo aún no se ha sincronizado con el servidor. Puede que los sets no estén actualizados.';

  @override
  String syncUnsent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cambios de este dispositivo aún no han llegado',
      one: '1 cambio de este dispositivo aún no ha llegado',
    );
    return '$_temp0 al servidor.';
  }

  @override
  String get addSongs => 'Añadir canciones';

  @override
  String get pause => 'Pausa';

  @override
  String get textItem => 'Texto';

  @override
  String get markerIconBreak => 'Pausa';

  @override
  String get markerIconDrinks => 'Bebidas';

  @override
  String get markerIconAnnouncement => 'Anuncio';

  @override
  String get markerIconMicrophone => 'Discurso';

  @override
  String get markerIconGuest => 'Invitado';

  @override
  String get markerIconEncore => 'Bis';

  @override
  String get markerIconTransition => 'Transición';

  @override
  String get markerIconSolo => 'Solo';

  @override
  String get markerIconApplause => 'Aplausos';

  @override
  String get markerIconInstrument => 'Cambio de instrumento';

  @override
  String get markerIconTuning => 'Afinación';

  @override
  String get markerIconClick => 'Clic';

  @override
  String get markerIconLight => 'Luz';

  @override
  String get markerIconEffects => 'Efectos';

  @override
  String get markerIconCelebration => 'Celebración';

  @override
  String get markerIconInfo => 'Nota';

  @override
  String get markerIconWarning => 'Atención';

  @override
  String get marker => 'Marcador';

  @override
  String get addMarker => 'Añadir marcador';

  @override
  String get editMarker => 'Editar marcador';

  @override
  String get markerText => 'Título';

  @override
  String get markerDetails => 'Notas';

  @override
  String get markerDetailsHint =>
      'Para leer en el modo en vivo, p. ej. un texto bíblico o un anuncio. Toda la banda puede leerlas.';

  @override
  String markerDetailsCut(int max) {
    return 'Como máximo $max caracteres: el resto se ha cortado.';
  }

  @override
  String get markerHasDetails => 'Con notas';

  @override
  String get markerPreview => 'Vista previa';

  @override
  String get markerGroupBreak => 'Pausa';

  @override
  String get markerGroupAnnouncement => 'Anuncio';

  @override
  String get markerGroupFlow => 'Desarrollo';

  @override
  String get markerGroupStage => 'Escenario';

  @override
  String get markerGroupShow => 'Show';

  @override
  String get markerGroupGeneral => 'General';

  @override
  String get setEmpty => 'Este set está vacío. Añade algunas canciones.';

  @override
  String get deleteSetTitle => '¿Eliminar el set?';

  @override
  String deleteSetMessage(String name) {
    return '\"$name\" se eliminará. Las canciones se conservan.';
  }

  @override
  String get removeFromSet => 'Quitar del set';

  @override
  String get selectSongs => 'Seleccionar canciones';

  @override
  String selectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seleccionadas',
      one: '1 seleccionada',
      zero: 'Ninguna seleccionada',
    );
    return '$_temp0';
  }

  @override
  String get songMissing => 'La canción ya no existe';

  @override
  String liveNext(String title) {
    return 'Siguiente: $title';
  }

  @override
  String get liveWebNotice =>
      'En el navegador no es seguro sin conexión: en el escenario, usa la app';

  @override
  String liveMidiConnected(String name) {
    return 'Teclado conectado: $name';
  }

  @override
  String get liveMidiNotConnected => 'Teclado no conectado';

  @override
  String get liveMidiSendAgain => 'Enviar programa de nuevo';

  @override
  String get liveMidiButton =>
      'Programa del teclado (pulsación larga: enviar de nuevo)';

  @override
  String get liveMidiChange => 'Cambiar programa';

  @override
  String get liveMidiSameAsPrevious => 'Igual que la canción anterior';

  @override
  String liveMidiPreviousProgram(String program, String title) {
    return '$program – de “$title”';
  }

  @override
  String get liveMidiNoPrevious => 'Ninguna canción anterior con un programa';

  @override
  String get liveMidiSaved => 'Programa del teclado guardado';

  @override
  String get liveMidiRemoved => 'Programa del teclado quitado';

  @override
  String get liveMidiTakeOverWaiting => 'Elige un sonido en el teclado';

  @override
  String liveMidiTakeOver(String program) {
    return 'Adoptar: $program';
  }

  @override
  String get liveMidiTakeOverHint =>
      'setDING adopta el programa que envía el teclado.';

  @override
  String get liveMidiTakeOverNordHint =>
      '¿No llega nada? En el Nord, ajusta “Program Change” a “Send” o “Send & Receive” en el menú MIDI.';

  @override
  String get liveMidiTakeOverSame => 'Este ya es el programa de la canción';

  @override
  String get liveWakeLockNotice =>
      'La pantalla podría apagarse: revisa los ajustes de energía del dispositivo';

  @override
  String get liveEnd => 'Fin del set';

  @override
  String get liveSetOverview => 'Resumen del set';

  @override
  String get liveOrderForSet =>
      'Mover canciones cambia el orden de este set – para toda la banda.';

  @override
  String get liveOrderForNow =>
      'Mover cambia el orden por ahora – solo en este dispositivo, hasta que salgas del modo en vivo.';

  @override
  String get liveOrderTemporary => 'Orden temporal';

  @override
  String get liveOrderReset => 'Volver al orden del set';

  @override
  String get liveOrderMove => 'Mover';

  @override
  String get liveSyncUpToDate => 'Todo está al día.';

  @override
  String get liveSyncOffer =>
      'Los demás solo ven tu cambio cuando sincronizas.';

  @override
  String get liveExit => 'Salir del modo en vivo';

  @override
  String get liveZonePrevious => 'Página anterior';

  @override
  String get liveZoneControls => 'Controles';

  @override
  String get liveZoneNext => 'Página siguiente';

  @override
  String get liveBackAgain =>
      'Vuelve atrás otra vez para salir del modo en vivo';

  @override
  String get liveLeaveProjectingTitle => '¿Salir del modo en vivo?';

  @override
  String get liveLeaveProjectingMessage =>
      'La proyección de las letras termina y el público ya no ve ninguna letra.';

  @override
  String liveEnded(String title) {
    return 'Modo en vivo cerrado en $title';
  }

  @override
  String get liveResume => 'Continuar';

  @override
  String get liveSetEnd => 'Fin del set';

  @override
  String get liveSongEnd => 'Fin de la canción';

  @override
  String get liveLabelExit => 'Salir';

  @override
  String get liveLabelSet => 'Set';

  @override
  String get liveLabelProgram => 'Programa';

  @override
  String get liveLabelVerses => 'Estrofas';

  @override
  String get liveLabelAnnotations => 'Anotaciones';

  @override
  String get liveLabelDraw => 'Dibujar';

  @override
  String get liveLabelMore => 'Más';

  @override
  String get liveLabelFont => 'Letra';

  @override
  String get liveFontMenu => 'Tamaño de letra';

  @override
  String get liveLabelKey => 'Tono';

  @override
  String get projectionFullScreen => 'Pantalla completa';

  @override
  String get projectionStart => 'Proyectar la letra';

  @override
  String get projectionTitle => 'Proyección de la letra';

  @override
  String get projectionHint =>
      'Abre esta dirección en el navegador de un dispositivo de la misma red (portátil del proyector, televisor, OBS). La letra sigue el modo en vivo.';

  @override
  String get projectionLowerThird => 'Rótulo inferior (OBS)';

  @override
  String get projectionNoNetwork =>
      'No se encontró ninguna red. Conecta este dispositivo a una wifi o activa su punto de acceso.';

  @override
  String get projectionStop => 'Detener la proyección';

  @override
  String get projectionLinks => 'Proyección: direcciones';

  @override
  String get projectionCopyLink => 'Copiar la dirección';

  @override
  String get projectionLinkCopied => 'Dirección copiada';

  @override
  String get projectionPrevious => 'Diapositiva anterior';

  @override
  String get projectionNext => 'Diapositiva siguiente';

  @override
  String get projectionFollow => 'Volver a seguir el modo en vivo';

  @override
  String get projectionBlank => 'Pantalla en negro';

  @override
  String get projectionUnblank => 'Volver a mostrar la letra';

  @override
  String get projectionNoCopyright =>
      'Esta canción no tiene copyright y se proyecta sin él.';

  @override
  String get projectionStartFailed => 'No se pudo iniciar la proyección.';

  @override
  String get settingsHeadingProjection => 'Proyección';

  @override
  String get settingsProjectionEnabled => 'Proyección de la letra';

  @override
  String get settingsProjectionEnabledHint =>
      'Muestra la letra del modo en vivo en el navegador de un proyector o televisor de la misma red. Para este dispositivo.';

  @override
  String get settingsProjectionColours => 'Colores';

  @override
  String get projectionThemeDark => 'Blanco sobre negro';

  @override
  String get projectionThemeLight => 'Negro sobre blanco';

  @override
  String get settingsProjectionFont => 'Fuente';

  @override
  String get projectionFontSans => 'Sin serifa';

  @override
  String get projectionFontSerif => 'Con serifa';

  @override
  String get settingsProjectionAlign => 'Alineación';

  @override
  String get projectionAlignCenter => 'Centrado';

  @override
  String get projectionAlignLeft => 'A la izquierda';

  @override
  String get settingsProjectionLines => 'Líneas por diapositiva';

  @override
  String get settingsProjectionLinesHint =>
      'Las secciones más largas se reparten en varias diapositivas. Para el rótulo inferior, de 2 a 4.';

  @override
  String get settingsProjectionCopyright => 'Copyright';

  @override
  String get projectionCopyrightEvery => 'En cada diapositiva';

  @override
  String get projectionCopyrightFirstAndLast =>
      'En la primera y la última diapositiva';

  @override
  String get settingsProjectionSecondLanguage => 'Segundo idioma';

  @override
  String get settingsProjectionSecondLanguageHint =>
      'Si una canción tiene una versión en este idioma, se proyecta al lado.';

  @override
  String get projectionSecondLanguageOff => 'Ninguno';

  @override
  String get settingsProjectionMarkers => 'Marcadores como texto';

  @override
  String get settingsProjectionMarkersHint =>
      'Muestra el texto de un marcador (p. ej. Oración) en lugar de una diapositiva negra.';

  @override
  String get settingsProjectionPreview => 'Mostrar la diapositiva siguiente';

  @override
  String get settingsProjectionPreviewHint =>
      'En pequeño bajo la letra, para un monitor de escenario.';

  @override
  String get settingsProjectionTurnsSlides =>
      'Pasar página avanza las diapositivas';

  @override
  String get settingsProjectionTurnsSlidesHint =>
      'Mientras se proyecta, avanzar (pasapáginas, teclado, toque) pasa primero a la siguiente diapositiva de la canción y solo después de la última a la siguiente canción. Igual hacia atrás.';

  @override
  String get projectionRenew => 'Nueva dirección';

  @override
  String get projectionRenewed =>
      'Nueva dirección creada. La anterior ya no funciona.';

  @override
  String get settingsProjectionAddress => 'Nueva dirección de proyección';

  @override
  String get settingsProjectionAddressHint =>
      'La dirección se mantiene en este dispositivo para que el proyector y OBS la conserven. Una nueva dirección bloquea los enlaces antiguos.';

  @override
  String get settingsProjectionShowLabel => 'Mostrar la sección';

  @override
  String get settingsProjectionShowLabelHint =>
      'En pequeño sobre la letra, p. ej. «Estrofa 1» o «Estribillo».';

  @override
  String liveContinues(int page) {
    return 'Continúa en la página $page';
  }

  @override
  String liveContinuesParts(int page, String parts) {
    return 'Continúa en la página $page: $parts';
  }

  @override
  String get liveContinuesNext => 'Continúa en la página siguiente';

  @override
  String liveSongPage(int page, int count) {
    return 'Página $page/$count';
  }

  @override
  String livePosition(int current, int total) {
    return '$current / $total';
  }

  @override
  String get settingsSectionGeneral => 'General';

  @override
  String get settingsSectionDisplay => 'Visualización';

  @override
  String get settingsSectionLive => 'Pantalla y modo en vivo';

  @override
  String get settingsSectionStorage => 'Almacenamiento e información';

  @override
  String get settingsSectionMusician => 'Músico';

  @override
  String get settingsCategoryAccountHint =>
      'Inicio de sesión, servidor y sincronización';

  @override
  String get settingsCategoryGeneralHint => 'Idioma y tema';

  @override
  String get settingsCategoryMusicianHint =>
      'Instrumento, voz, diagramas de acordes, pulso';

  @override
  String get settingsCategoryDisplayHint =>
      'Notación de acordes, Nashville y números romanos, contenido, estribillo, progreso';

  @override
  String get settingsCategoryLiveHint =>
      'Tamaño de letra, ajustar a la pantalla, columnas, pasar página';

  @override
  String get settingsCategoryAboutHint =>
      'Almacenamiento, registro de diagnóstico y versión';

  @override
  String get settingsInstrument => 'Mi instrumento';

  @override
  String get settingsInstrumentHint =>
      'Se usa para las partes condicionales (p. ej. solo guitarra) y para los diagramas de acordes.';

  @override
  String get instrumentGuitar => 'Guitarra';

  @override
  String get instrumentUkulele => 'Ukelele';

  @override
  String get instrumentViolin => 'Violín';

  @override
  String get instrumentBass => 'Bajo';

  @override
  String get instrumentKeyboard => 'Teclado';

  @override
  String get instrumentVocals => 'Voz';

  @override
  String get instrumentDrums => 'Batería';

  @override
  String get instrumentOther => 'Otro …';

  @override
  String get settingsUserName => 'Voz o papel (opcional)';

  @override
  String get settingsUserNameHint =>
      'Tu instrumento ya cuenta. Solo hace falta si una canción tiene partes para voces o personas concretas, p. ej. “alto” o “tenor”.';

  @override
  String settingsUserNameIsInstrument(String name) {
    return '“$name” es un instrumento. El ajuste de instrumento ya lo cubre, así que puedes dejar este campo vacío.';
  }

  @override
  String get settingsDiagrams => 'Diagramas de acordes';

  @override
  String get settingsDiagramsHint =>
      'Muestra las digitaciones de todos los acordes de la canción para tu instrumento. Una canción puede definirlo ella misma con la directiva diagrams.';

  @override
  String get settingsChordTones => 'Notas de los acordes';

  @override
  String get settingsChordTonesHint =>
      'Muestra las notas de cada acorde junto a los diagramas de acordes, p. ej. D F# A. Los instrumentos sin diagrama ven el acorde con sus notas.';

  @override
  String get settingsBassStrings => 'Cuerdas del bajo';

  @override
  String get settingsBassStringsHint =>
      'Los diagramas de acordes muestran un bajo de 4 cuerdas (E-A-D-G) o un bajo de 5 cuerdas con una cuerda de si grave.';

  @override
  String get settingsViolinChords => 'Acordes del violín';

  @override
  String get settingsViolinChordsHint =>
      'Los diagramas de acordes muestran una doble cuerda, que el arco puede sostener, o el acorde completo en las cuatro cuerdas.';

  @override
  String get violinChordsDoubleStop => 'Doble cuerda';

  @override
  String get violinChordsFullChord => 'Acorde completo';

  @override
  String bassStringCount(int count) {
    return '$count cuerdas';
  }

  @override
  String get diagramsOff => 'Desactivados';

  @override
  String get diagramsTop => 'Arriba';

  @override
  String get diagramsBottom => 'Abajo';

  @override
  String get diagramsShow => 'Mostrar diagramas de acordes';

  @override
  String get diagramsHide => 'Ocultar diagramas de acordes';

  @override
  String get notSet => 'Sin definir';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get languageSystem => 'Idioma del sistema';

  @override
  String get languageDe => 'Deutsch';

  @override
  String get languageEn => 'English';

  @override
  String get languageIt => 'Italiano';

  @override
  String get languageFr => 'Français';

  @override
  String get languageEs => 'Español';

  @override
  String get languagePt => 'Português';

  @override
  String get settingsTheme => 'Tema';

  @override
  String get themeSystem => 'Como el sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get settingsFirstDayOfWeek => 'Primer día de la semana';

  @override
  String get firstDayOfWeekAuto => 'Según el idioma';

  @override
  String get firstDayOfWeekMonday => 'Lunes';

  @override
  String get firstDayOfWeekSunday => 'Domingo';

  @override
  String get settingsAccent => 'Color de acento';

  @override
  String get accentBrand => 'Azul setDING';

  @override
  String get accentRed => 'Rojo';

  @override
  String get accentAmber => 'Ámbar';

  @override
  String get accentGreen => 'Verde';

  @override
  String get accentTeal => 'Verde azulado';

  @override
  String get accentPurple => 'Morado';

  @override
  String get accentPink => 'Rosa';

  @override
  String get settingsNotation => 'Notación de acordes';

  @override
  String get notationInternational => 'Internacional (B, Bb)';

  @override
  String get notationGerman => 'Alemana (H, B)';

  @override
  String get settingsChordView => 'Mostrar acordes como';

  @override
  String get settingsChordViewHint =>
      'Acordes (Am7), números Nashville (6m7) o números romanos (vi7). Los números necesitan una tonalidad en la canción.';

  @override
  String get settingsNumeralSpelling => 'Escritura de números romanos';

  @override
  String get settingsNumeralSpellingHint =>
      'Cómo muestran el acorde los números romanos: con mayúsculas y minúsculas, ii7 – V7 – IΔ7, o en mayúsculas con el símbolo del acorde, IIm7 – V7 – Imaj7. El símbolo del acorde sigue el estilo de acordes.';

  @override
  String get numeralSpellingCasing => 'Mayúsculas/minúsculas';

  @override
  String get numeralSpellingChordSymbol => 'Símbolo del acorde';

  @override
  String get settingsChordStyle => 'Estilo de acordes';

  @override
  String get settingsChordStyleHint =>
      'Cómo se escriben los acordes, p. ej. Am7, Cmaj7, Em7b5 (estándar) o A−7, CΔ7, Eø7 (jazz). La canción en sí no se modifica.';

  @override
  String get chordStyleAsWritten => 'Tal como está escrito';

  @override
  String get chordStyleStandard => 'Estándar';

  @override
  String get chordStyleJazz => 'Jazz';

  @override
  String get settingsChordSuperscript => 'Extensiones en superíndice';

  @override
  String get settingsChordSuperscriptHint =>
      'Muestra extensiones y alteraciones más pequeñas y elevadas, p. ej. C⁷. Requiere el estilo estándar o jazz.';

  @override
  String get settingsDisplayMode => 'Contenido';

  @override
  String get displayLyricsAndChords => 'Letra y acordes';

  @override
  String get displayLyricsOnly => 'Solo letra';

  @override
  String get settingsFontSize => 'Tamaño de letra';

  @override
  String get settingsColumns => 'Columnas';

  @override
  String get columnsAuto => 'Automático';

  @override
  String get columnsOne => 'Una';

  @override
  String get columnsTwo => 'Dos';

  @override
  String get settingsPageTurn => 'Pasar página';

  @override
  String get pageTurnFull => 'Página completa';

  @override
  String get pageTurnHalf => 'Media página';

  @override
  String get settingsAutoFit => 'Ajustar la canción a la pantalla';

  @override
  String get settingsAutoFitHint =>
      'Toda la canción cabe en la pantalla sin desplazarse. Las secciones se organizan automáticamente en columnas y el texto es lo más grande posible.';

  @override
  String get settingsColumnsHint =>
      'Al ajustar a la pantalla, el número máximo de columnas permitido.';

  @override
  String get columnsThree => 'Tres';

  @override
  String get settingsChorusRepeat => 'Estribillo repetido';

  @override
  String get settingsChorusRepeatHint =>
      'Automático: un estribillo repetido se muestra solo como etiqueta corta si la canción de otro modo no cabría bien en la pantalla.';

  @override
  String get chorusRepeatAuto => 'Automático';

  @override
  String get chorusRepeatFull => 'Mostrar completo';

  @override
  String get chorusRepeatLabel => 'Solo etiqueta';

  @override
  String get settingsPageTurnHint =>
      'Toca el lado izquierdo o derecho de la pantalla para retroceder o avanzar. Pasapáginas (pedal) y teclado: flecha derecha, flecha abajo, Av Pág y Espacio avanzan; flecha izquierda, flecha arriba y Re Pág retroceden. Con un pulso (tempo y pulso o clic activados), mantener avanzar o pulsar Intro lo inicia y lo detiene.';

  @override
  String get settingsSetProgress => 'Barra de progreso del set';

  @override
  String get settingsSetProgressHint =>
      'Una barra fina sobre la barra inferior muestra las canciones del set y las páginas de la canción actual: la página actual en el color de acento, las páginas siguientes en un tono más claro. Los marcadores como las pausas aparecen discontinuos.';

  @override
  String get settingsBeatSection => 'Pulso y clic';

  @override
  String get settingsBeatSectionHint =>
      'Tempo y compás de la canción, o el tempo del arreglo de la banda. Activado por defecto si tu instrumento es la batería.';

  @override
  String get settingsBeatDisplay => 'Indicador de pulso';

  @override
  String get settingsBeatDisplayHint =>
      'Los puntos junto al tempo y al compás se iluminan en cada tiempo; la cuenta previa muestra números grandes.';

  @override
  String get settingsEdgeFlash => 'Hacer parpadear el borde de la pantalla';

  @override
  String get settingsEdgeFlashHint =>
      'El borde parpadea en cada tiempo, el 1 en otro color: visible con el rabillo del ojo.';

  @override
  String get settingsClick => 'Clic';

  @override
  String get settingsClickHint =>
      'Reproduce un clic en la salida de audio del dispositivo, p. ej. en la mezcla in-ear.';

  @override
  String get settingsClickStart => 'Inicio';

  @override
  String get settingsClickStartHint =>
      'Manualmente: toca el tempo, mantén el pedal de avanzar o pulsa Intro. Pasar a otra canción del set detiene el pulso.';

  @override
  String get clickStartAutomatic => 'Con cada canción';

  @override
  String get clickStartManual => 'Manualmente';

  @override
  String get settingsClickDuration => 'Duración';

  @override
  String get clickDurationSong => 'Toda la canción';

  @override
  String get clickDurationCountIn => 'Solo cuenta previa';

  @override
  String get settingsClickInBackground => 'En segundo plano';

  @override
  String get settingsClickInBackgroundHint =>
      'Cuando la app está minimizada, se abre otra app o la pantalla está bloqueada.';

  @override
  String get clickInBackgroundStop => 'Detener';

  @override
  String get clickInBackgroundKeepPlaying => 'Seguir sonando';

  @override
  String get settingsCountIn => 'Cuenta previa';

  @override
  String get countInOff => 'Desactivada';

  @override
  String get countInOneBar => '1 compás';

  @override
  String get countInTwoBars => '2 compases';

  @override
  String get settingsClickVolume => 'Volumen';

  @override
  String get settingsClickAccent => 'Acento en el 1';

  @override
  String get settingsClickAccentHint =>
      'Acentúa el primer tiempo de cada compás. Cada canción puede tener el suyo en sus ajustes personales.';

  @override
  String get clickAccentOn => 'Activado';

  @override
  String get clickAccentOff => 'Desactivado';

  @override
  String clickAccentAsInSettings(String value) {
    return 'Como en los ajustes ($value)';
  }

  @override
  String get settingsClickSound => 'Sonido';

  @override
  String get clickSoundClick => 'Clic';

  @override
  String get clickSoundWoodblock => 'Woodblock';

  @override
  String get clickSoundBeep => 'Pitido';

  @override
  String get clickSoundListen => 'Escuchar';

  @override
  String get settingsClickPitch => 'Altura del sonido';

  @override
  String get clickPitchReset => 'Restablecer la altura del sonido';

  @override
  String get settingsClickSubdivision => 'Subdivisiones';

  @override
  String get settingsClickSubdivisionHint =>
      'Clics más suaves entre los tiempos. «Estándar» toca todas las corcheas en 6/8, 9/8 y 12/8, y si no, solo los tiempos. Cada canción puede tener las suyas en sus ajustes personales.';

  @override
  String get settingsBeatSubdivision => 'Mostrar subdivisiones';

  @override
  String get settingsBeatSubdivisionHint =>
      'Pequeños puntos entre los tiempos del indicador de pulso grande, también sin clic. «Estándar» muestra solo los tiempos, en 6/8, 9/8 y 12/8 todas las corcheas. «Como el clic» muestra las subdivisiones del clic, también las propias de una canción.';

  @override
  String get beatSubdivisionStandard => 'Estándar';

  @override
  String get beatSubdivisionAsClick => 'Como el clic';

  @override
  String get settingsBeatSubdivisionStyle => 'Estilo de las subdivisiones';

  @override
  String get settingsBeatSubdivisionStyleHint =>
      'Puntos: pequeños puntos entre los tiempos. Anillos: anillos alrededor de los puntos de los tiempos, dos para las semicorcheas (dentro las corcheas, fuera las semicorcheas). Tarta: cada punto dividido en piezas que se llenan en el sentido de las agujas del reloj. Pelota: una pelota rebota de tiempo en tiempo y cae justo en el tiempo; puntos donde falta altura.';

  @override
  String get beatSubdivisionStyleDots => 'Puntos';

  @override
  String get beatSubdivisionStyleRings => 'Anillos';

  @override
  String get beatSubdivisionStylePie => 'Tarta';

  @override
  String get beatSubdivisionStyleBall => 'Pelota';

  @override
  String get settingsBeatPieFlowing => 'Llenar la tarta de forma continua';

  @override
  String get settingsBeatPieFlowingHint =>
      'La tarta se llena de forma continua como una aguja de reloj en lugar de pieza a pieza: se ve venir el siguiente tiempo.';

  @override
  String get subdivisionOff => 'Solo tiempos principales';

  @override
  String get subdivisionEighths => 'Corcheas';

  @override
  String get subdivisionSixteenths => 'Semicorcheas';

  @override
  String get subdivisionTriplets => 'Tresillos';

  @override
  String clickSubdivisionAsInSettings(String value) {
    return 'Como en los ajustes ($value)';
  }

  @override
  String get clickGrouping => 'Agrupación';

  @override
  String get clickGroupingNone => 'Sin grupos';

  @override
  String clickGroupingAsInSong(String grouping) {
    return 'Como en la canción ($grouping)';
  }

  @override
  String get clickGroupingHint =>
      'Tiempos acentuados de un compás irregular, solo para ti.';

  @override
  String get settingsAudioLatency => 'Retardo de audio';

  @override
  String get settingsAudioLatencyHint =>
      'Desplaza la visualización para que coincida con lo que oyes. Los auriculares con cable necesitan poco, los Bluetooth 100–300 ms.';

  @override
  String audioLatencyValue(int ms) {
    return '$ms ms';
  }

  @override
  String get audioLatencyCalibrate => 'Medir el retardo de audio';

  @override
  String get audioLatencyCalibrateTitle => 'Medir el retardo de audio';

  @override
  String get audioLatencyCalibrateHint =>
      'Ponte los auriculares que usas en el escenario y toca al ritmo de cada tiempo del clic.';

  @override
  String get audioLatencyTap => 'Tocar';

  @override
  String audioLatencyTaps(int count) {
    return '$count toques';
  }

  @override
  String audioLatencyResult(int ms) {
    return 'Medido: $ms ms';
  }

  @override
  String get audioLatencyApply => 'Aplicar';

  @override
  String get clickNoAudio =>
      'En este dispositivo no hay salida de audio para el clic.';

  @override
  String get beatStart => 'Iniciar el pulso';

  @override
  String get beatStop => 'Detener el pulso';

  @override
  String get beatDisplayLabel => 'Pulso';

  @override
  String countInBar(int bar, int count) {
    return 'Compás $bar de $count';
  }

  @override
  String get tempoSlower => 'Más lento';

  @override
  String get tempoFaster => 'Más rápido';

  @override
  String get tapTempo => 'Tap tempo';

  @override
  String get tempoReset => 'Volver al tempo de la canción';

  @override
  String get clickNoAudioLive => 'Sin audio para el clic';

  @override
  String get settingsSongMap => 'Mapa de la canción en lugar de acordes';

  @override
  String get settingsSongMapHint =>
      'El modo en vivo muestra las partes de la canción con una referencia de la letra y las notas de batería.';

  @override
  String get songMapEmpty =>
      'Esta canción no tiene partes (verse, chorus, …) para mostrar como mapa de la canción.';

  @override
  String get songMapNoTempo => 'Sin tempo para esta canción';

  @override
  String get drumPanelSet => 'Set';

  @override
  String get drumPanelSongMap => 'Mapa de la canción';

  @override
  String get settingsLiveAppearance => 'Aspecto en el escenario';

  @override
  String get settingsLiveAppearanceHint =>
      'El modo en vivo, independiente del tema de la app. El negro ahorra energía en pantallas OLED.';

  @override
  String get liveAppearanceApp => 'Como la app';

  @override
  String get liveAppearanceDark => 'Oscuro';

  @override
  String get liveAppearanceBlack => 'Negro';

  @override
  String get settingsLiveClock => 'Mostrar la hora';

  @override
  String get settingsLiveClockHint =>
      'En el modo en vivo, la hora aparece en la línea debajo de la canción';

  @override
  String get settingsLiveClockFormat => 'Formato de la hora';

  @override
  String get clockFormatSystem => 'Como el sistema';

  @override
  String get clockFormat24 => '24 horas';

  @override
  String get clockFormat12 => '12 horas';

  @override
  String get settingsLiveElapsed => 'Mostrar el tiempo de actuación';

  @override
  String get settingsLiveElapsedHint =>
      'En el modo en vivo, los minutos desde el inicio aparecen en la línea debajo de la canción. Un toque vuelve a empezar de cero.';

  @override
  String liveElapsedMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get liveElapsedTooltip =>
      'Tiempo de actuación: toca para volver a empezar';

  @override
  String get liveElapsedRestarted =>
      'El tiempo de actuación vuelve a empezar de cero';

  @override
  String get settingsLiveBattery => 'Mostrar el nivel de batería';

  @override
  String get settingsLiveBatteryHint =>
      'En el modo en vivo, el nivel de batería aparece en la línea debajo de la canción, en rojo si es bajo y sin cargador. En dispositivos sin batería no aparece nada.';

  @override
  String liveBatteryLevel(int percent) {
    return '$percent %';
  }

  @override
  String get liveBattery => 'Nivel de batería';

  @override
  String get liveBatteryOnCharger => 'Batería en el cargador';

  @override
  String get liveBatteryLow => 'Batería casi vacía: conecta el cargador';

  @override
  String settingsStorageUsed(String size) {
    return 'Los adjuntos PDF ocupan $size';
  }

  @override
  String get appMenuEntryAdd => 'Añadir al menú de aplicaciones';

  @override
  String get appMenuEntryAddHint =>
      'setDING con su icono en el menú de inicio de tu escritorio';

  @override
  String get appMenuEntryInstalled => 'En el menú de aplicaciones';

  @override
  String get appMenuEntryInstalledHint =>
      'El menú de inicio abre este archivo AppImage';

  @override
  String get appMenuEntryRemove => 'Quitar';

  @override
  String get appMenuEntryAdded => 'setDING ya está en el menú de aplicaciones';

  @override
  String get appMenuEntryRemoved => 'setDING quitado del menú de aplicaciones';

  @override
  String appMenuEntryFailed(String error) {
    return 'Menú de aplicaciones sin cambios: $error';
  }

  @override
  String get settingsLogCopy => 'Copiar registro de diagnóstico';

  @override
  String get settingsLogCopyHint =>
      'Los mensajes recientes de la app, p. ej. por qué falló una sincronización, para pegarlos en un mensaje al soporte.';

  @override
  String get settingsLogCopied => 'Registro de diagnóstico copiado';

  @override
  String get startFailedTitle => 'No se pudo iniciar setDING';

  @override
  String get startFailedHint =>
      'Tus canciones y sets siguen guardados en este dispositivo. Cierra setDING por completo y vuelve a abrirlo. Si no ayuda, instala la versión más reciente encima de esta y envía el registro de diagnóstico a la persona que te ayuda con setDING. No desinstales setDING: se perdería lo que aún no está sincronizado.';

  @override
  String get startFailedNewerHint =>
      'Los datos de este dispositivo son de una versión más reciente de setDING, que esta versión anterior no puede leer. Instala la versión más reciente encima de esta; tus canciones y sets siguen guardados. No desinstales setDING: se perdería lo que aún no está sincronizado.';

  @override
  String get settingsAbout =>
      'setDING funciona localmente en este dispositivo. Todos los datos están disponibles sin conexión.';

  @override
  String settingsVersion(String version) {
    return 'Versión $version';
  }

  @override
  String get lilypondNotice =>
      'Esta notación Lilypond usa funciones que setDING no puede dibujar. Fuente:';

  @override
  String get sequenceLabel => 'Secuencia de la canción';

  @override
  String get sectionIntro => 'Intro';

  @override
  String get sectionPreChorus => 'Pre-chorus';

  @override
  String get sectionPostChorus => 'Post-chorus';

  @override
  String get sectionInterlude => 'Interlude';

  @override
  String get sectionInstrumental => 'Instrumental';

  @override
  String get sectionSolo => 'Solo';

  @override
  String get sectionTag => 'Tag';

  @override
  String get sectionOutro => 'Outro';

  @override
  String get sectionEnding => 'Ending';

  @override
  String get sectionTurnaround => 'Turnaround';

  @override
  String get sectionVamp => 'Vamp';

  @override
  String get sectionRefrain => 'Refrain';

  @override
  String get sectionBreakdown => 'Breakdown';

  @override
  String get editorGroupMore => 'Más';

  @override
  String get searchMatchCase => 'Distinguir mayúsculas';

  @override
  String get replaceToggle => 'Reemplazar';

  @override
  String get replaceWith => 'Reemplazar por';

  @override
  String get replace => 'Reemplazar';

  @override
  String get replaceAll => 'Reemplazar todo';

  @override
  String replacedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reemplazados',
      one: '1 reemplazado',
    );
    return '$_temp0';
  }

  @override
  String get convertChordsOverLyrics => 'Convertir acordes sobre la letra';

  @override
  String get pastedChordsOverLyrics =>
      'El texto pegado tiene los acordes sobre la letra.';

  @override
  String get convert => 'Convertir';

  @override
  String get convertCcliGrids =>
      'Convertir barras de compás en cuadrículas de acordes';

  @override
  String ccliGridsHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bloques de barras de compás se pueden',
      one: 'Un bloque de barras de compás se puede',
    );
    return '$_temp0 mostrar como cuadrícula de acordes.';
  }

  @override
  String get convertBarMarks =>
      'Convertir las barras de compás entre corchetes en anotaciones';

  @override
  String barMarksHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count barras de compás o tiempos están escritos',
      one: 'Una barra de compás o un tiempo está escrito',
    );
    return '$_temp0 como acorde, p. ej. [|]. Al convertir se escriben como anotaciones [*|], según la especificación ChordPro; la canción se ve igual.';
  }

  @override
  String get splitLongGridRows =>
      'Dividir las filas largas de la cuadrícula en filas de cuatro compases';

  @override
  String longGridRowsHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count filas de la cuadrícula tienen',
      one: 'Una fila de la cuadrícula tiene',
    );
    return '$_temp0 más de cuatro compases. Dividir las escribe en filas más cortas en las barras de compás, como las imprime el PDF.';
  }

  @override
  String get split => 'Dividir';

  @override
  String get convertCommentHeadings =>
      'Convertir títulos de comentario en secciones';

  @override
  String get translateSectionLabels =>
      'Traducir los nombres de sección al inglés';

  @override
  String commentHeadingsHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count secciones están marcadas',
      one: 'Una sección está marcada',
    );
    return '$_temp0 con un comentario como \"Verse 1\". Al convertir se crean secciones ChordPro; la canción se ve igual.';
  }

  @override
  String get remove => 'Quitar';

  @override
  String get ccliFooterHint =>
      'La canción termina con el pie CCLI de SongSelect. Al quitarlo, el número de canción y el copyright se mantienen en los detalles de la canción.';

  @override
  String legacyLabelsHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count etiquetas de sección están',
      one: 'Una etiqueta de sección está',
    );
    return '$_temp0 en la forma corta. La especificación ChordPro recomienda label=\"…\".';
  }

  @override
  String songSelectDirectivesHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count directivas CCLI no siguen',
      one: 'Una directiva CCLI no sigue',
    );
    return '$_temp0 la especificación ChordPro: ccli pasa a x_ccli, footer pasa a x_ccli_footer, ccli_license se elimina.';
  }

  @override
  String conversionBannerTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se pueden convertir $count puntos del ChordPro',
      one: 'Se puede convertir 1 punto del ChordPro',
    );
    return '$_temp0';
  }

  @override
  String germanLabelsHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count etiquetas de sección están',
      one: 'Una etiqueta de sección está',
    );
    return '$_temp0 en alemán. Los nombres de sección están en inglés, p. ej. Verse en lugar de Vers.';
  }

  @override
  String get translate => 'Traducir';

  @override
  String importLegacyLabelsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones importadas escriben',
      one: '1 canción importada escribe',
    );
    return '$_temp0 las etiquetas de sección en la forma corta. Al convertir se escriben como label=\"…\", como recomienda la especificación ChordPro; las canciones se ven igual.';
  }

  @override
  String get convertLabels => 'Convertir etiquetas';

  @override
  String songsLabelsConverted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Etiquetas convertidas en $count canciones',
      one: 'Etiquetas convertidas en 1 canción',
      zero: 'No se convirtió ninguna etiqueta',
    );
    return '$_temp0';
  }

  @override
  String get hideHint => 'Ocultar sugerencia';

  @override
  String get searchInSong => 'Buscar';

  @override
  String get searchNoMatches => 'Sin coincidencias';

  @override
  String get searchPrevious => 'Coincidencia anterior';

  @override
  String get searchNext => 'Coincidencia siguiente';

  @override
  String get searchClose => 'Cerrar búsqueda';

  @override
  String searchMatchCount(int current, int total) {
    return '$current de $total';
  }

  @override
  String get editorGroupLines => 'Líneas';

  @override
  String get redo => 'Rehacer';

  @override
  String get moveLinesUp => 'Subir línea';

  @override
  String get moveLinesDown => 'Bajar línea';

  @override
  String get moveChordLeft => 'Mover acorde a la izquierda';

  @override
  String get moveChordRight => 'Mover acorde a la derecha';

  @override
  String get duplicateLines => 'Duplicar línea';

  @override
  String get deleteLines => 'Eliminar línea';

  @override
  String get toggleComment => 'Comentar línea (#)';

  @override
  String get insertOptionalChord => 'Acorde opcional';

  @override
  String get insertAnnotation => 'Anotación';

  @override
  String get insertNoChord => 'Sin acorde (N.C.)';

  @override
  String get insertDefine => 'Definición de acorde';

  @override
  String get insertChordDiagram => 'Diagrama de acorde';

  @override
  String get insertTranspose => 'Transponer';

  @override
  String get insertTab => 'Tab';

  @override
  String get insertGrid => 'Cuadrícula de acordes';

  @override
  String get insertChorusRecall => 'Repetir chorus';

  @override
  String get metaSubtitle => 'Subtítulo';

  @override
  String get metaComposer => 'Compositor';

  @override
  String get metaLyricist => 'Letrista';

  @override
  String get metaCopyright => 'Copyright';

  @override
  String get metaTag => 'Etiqueta';

  @override
  String get metaYear => 'Año';

  @override
  String get metaAlbum => 'Álbum';

  @override
  String get metaDuration => 'Duración';

  @override
  String get metaTempo => 'Tempo (BPM)';

  @override
  String get metaTime => 'Compás';

  @override
  String get metaKey => 'Tonalidad';

  @override
  String get insertCommentItalic => 'Comentario (cursiva)';

  @override
  String get insertCommentBox => 'Comentario (recuadro)';

  @override
  String get insertHighlight => 'Resaltado';

  @override
  String get insertBold => 'Negrita';

  @override
  String get insertItalic => 'Cursiva';

  @override
  String get insertUnderline => 'Subrayado';

  @override
  String get insertColour => 'Color';

  @override
  String get insertColumnBreak => 'Salto de columna';

  @override
  String get insertNewPage => 'Salto de página';

  @override
  String get insertColumns => 'Columnas';

  @override
  String get insertImage => 'Imagen';

  @override
  String get insertAbc => 'Notación ABC';

  @override
  String get insertTextblock => 'Bloque de texto';

  @override
  String get insertNewSong => 'Siguiente canción en el mismo archivo';

  @override
  String get sequenceEdit => 'Secuencia de la canción para este set';

  @override
  String get sequenceFromSet => 'Secuencia cambiada para este set';

  @override
  String get sequenceFromBand => 'Secuencia de la banda';

  @override
  String get bandArrangement => 'Arreglo de la banda';

  @override
  String arrangementOf(String band) {
    return 'Arreglo de $band';
  }

  @override
  String get arrangementBand => 'Banda';

  @override
  String get arrangementAsWritten => 'Como en la canción';

  @override
  String arrangementInSong(String value) {
    return 'En la canción: $value';
  }

  @override
  String get arrangementNotInSong => 'No indicado en la canción';

  @override
  String arrangementKey(String key) {
    return 'Tonalidad $key';
  }

  @override
  String get arrangementSequence => 'Secuencia';

  @override
  String get arrangementTempo => 'Tempo';

  @override
  String get arrangementTempoLabel =>
      'Tempo en BPM (vacío = como en la canción)';

  @override
  String get arrangementReset =>
      'Restablecer el arreglo de la banda a la canción';

  @override
  String sequenceOriginal(Object sequence) {
    return 'En la canción: $sequence';
  }

  @override
  String get sequenceNoneInSong => 'La canción no tiene secuencia.';

  @override
  String get sequenceRestore => 'Usar la secuencia de la canción';

  @override
  String get sequenceHint => 'p. ej. Intro, V1, C, V2, PreC, C x2, B, Outro';

  @override
  String get sequenceAbbreviations =>
      'Intro · V Verse · PreC Pre-chorus · C Chorus · PostC Post-chorus · B Bridge · Inter Interlude · Inst Instrumental · Solo · Tag · Turn Turnaround · Break Breakdown · Outro · C x2 = dos veces';

  @override
  String get sequenceEmpty =>
      'Toca las partes de abajo para construir la secuencia, o arrástralas aquí.';

  @override
  String get sequenceReorderHint =>
      'Mantén pulsada una parte para moverla a otra posición.';

  @override
  String get sequenceSongParts => 'Partes de la canción';

  @override
  String get sequenceCommonParts =>
      'Partes comunes (la canción aún no tiene secciones)';

  @override
  String get sequenceClear => 'Vaciar';

  @override
  String get sequenceAsText => 'Editar como texto';

  @override
  String get settingsSectionAccount => 'Cuenta y sincronización';

  @override
  String get accountSignedOut => 'Sin sesión iniciada';

  @override
  String get accountSignedOutHint =>
      'Inicia sesión para compartir canciones y sets con tu banda. Sin cuenta, setDING sigue funcionando localmente en este dispositivo.';

  @override
  String get accountSignIn => 'Iniciar sesión';

  @override
  String get accountSignUp => 'Crear cuenta';

  @override
  String get accountJoin => 'Unirse con una invitación';

  @override
  String get accountSignOut => 'Cerrar sesión';

  @override
  String get accountSignOutTitle => '¿Cerrar sesión?';

  @override
  String get accountSignOutMessage =>
      'Las canciones y los sets de este dispositivo se conservan.';

  @override
  String get accountSignOutMessageWeb =>
      'Los datos de este navegador se eliminan. Las canciones y los sets se quedan en el servidor.';

  @override
  String get accountSwitch => 'Cambiar de cuenta';

  @override
  String get accountAdd => 'Añadir cuenta';

  @override
  String get accountAddHint => 'Para otra persona que usa este dispositivo.';

  @override
  String get accountManage => 'Gestionar cuentas';

  @override
  String get accountOthers => 'Otras cuentas en este dispositivo';

  @override
  String get accountPendingMark => 'Cambios aún no enviados';

  @override
  String accountSwitched(String name) {
    return 'Sesión iniciada como $name';
  }

  @override
  String get accountRemove => 'Quitar del dispositivo';

  @override
  String accountRemoveTitle(String name) {
    return '¿Quitar a $name de este dispositivo?';
  }

  @override
  String get accountRemoveMessage =>
      'Las canciones y los sets de este dispositivo se conservan. La cuenta sigue en el servidor; se puede volver a añadir con el correo y la contraseña.';

  @override
  String get accountRemoveSendFirst => 'Enviar primero los cambios';

  @override
  String get accountRemoveSendFirstHint =>
      'Esta cuenta tiene cambios que aún no están en el servidor.';

  @override
  String get accountRemoveDeletePersonal =>
      'Eliminar también de este dispositivo los ajustes y las notas de esta persona';

  @override
  String get accountRemoveNotSent =>
      'No se pudieron enviar los cambios, la cuenta no se ha quitado.';

  @override
  String get accountRemoveRefused => 'El servidor no aceptó todos los cambios.';

  @override
  String accountRemoved(String name) {
    return '$name se ha quitado de este dispositivo.';
  }

  @override
  String accountAddNotice(String name) {
    return '$name ya tiene la sesión iniciada en este dispositivo. La nueva cuenta se añade: todas las personas que usan este dispositivo pueden después cambiar de cuenta sin contraseña.';
  }

  @override
  String get accountEmail => 'Correo electrónico';

  @override
  String get accountPassword => 'Contraseña';

  @override
  String get accountPasswordConfirm => 'Confirmar contraseña';

  @override
  String get accountPasswordShow => 'Mostrar contraseña';

  @override
  String get accountPasswordHide => 'Ocultar contraseña';

  @override
  String get accountKeepSignedIn => 'Mantener la sesión iniciada';

  @override
  String get accountKeepSignedInHint =>
      'Solo en tu propio dispositivo. Si no, se cierra la sesión al cerrar el navegador.';

  @override
  String get accountNameHint =>
      'P. ej. «Andi». Tus compañeros de banda lo ven en las listas en lugar de tu nombre completo.';

  @override
  String get accountFirstName => 'Nombre';

  @override
  String get accountLastName => 'Apellido';

  @override
  String get accountNickname => 'Nombre visible (opcional)';

  @override
  String get accountCompleteName => 'Completa tu nombre';

  @override
  String get accountCompleteNameMessage =>
      'Introduce tu nombre y apellido, así tus compañeros de banda te encuentran más fácilmente.';

  @override
  String get settingsHeadingPeople => 'Personas';

  @override
  String get settingsNameFormat => 'Mostrar nombres como';

  @override
  String get settingsNameFormatHint =>
      'Cómo aparecen otras personas en las listas de miembros, en las formaciones y en los cambios.';

  @override
  String get nameFormatNickname => 'Nombre visible (si no, nombre completo)';

  @override
  String get nameFormatFirstLast => 'Nombre Apellido';

  @override
  String get nameFormatLastFirst => 'Apellido Nombre';

  @override
  String get nameFormatFullWithNickname => 'Nombre Apellido (nombre visible)';

  @override
  String get accountToSignUp => '¿Aún no tienes cuenta? Crea una';

  @override
  String get accountToSignIn => '¿Ya tienes cuenta? Inicia sesión';

  @override
  String get accountForgotPassword => '¿Olvidaste la contraseña?';

  @override
  String get accountResetTitle => 'Restablecer contraseña';

  @override
  String get accountResetSent =>
      'Si existe una cuenta con esta dirección, se ha enviado un correo para restablecer la contraseña.';

  @override
  String get accountFieldRequired => 'Obligatorio.';

  @override
  String accountPasswordTooShort(int min) {
    return 'Al menos $min caracteres.';
  }

  @override
  String get accountPasswordMismatch => 'Las contraseñas no coinciden.';

  @override
  String get accountChangeName => 'Cambiar nombre';

  @override
  String get accountNameChanged => 'Nombre cambiado.';

  @override
  String get accountChangePassword => 'Cambiar contraseña';

  @override
  String get accountChangePasswordHint =>
      'Sigues con la sesión iniciada en este dispositivo. En tus otros dispositivos se cierra.';

  @override
  String get accountCurrentPassword => 'Contraseña actual';

  @override
  String get accountNewPassword => 'Contraseña nueva';

  @override
  String get accountPasswordWrongCurrent =>
      'La contraseña actual es incorrecta.';

  @override
  String get accountPasswordChanged =>
      'Contraseña cambiada. Vuelve a iniciar sesión en tus otros dispositivos.';

  @override
  String get accountDelete => 'Eliminar cuenta';

  @override
  String get accountDeleteHint =>
      'Elimina definitivamente tu cuenta y tus datos personales.';

  @override
  String get accountDeleteTitle => '¿Eliminar la cuenta?';

  @override
  String get accountDeleteMessage =>
      'Tu cuenta, tus ajustes personales, anotaciones y configuración se eliminan definitivamente y se cierra la sesión en todos los dispositivos. Las canciones y los sets se quedan en tus organizaciones. Las copias de seguridad del servidor guardan una copia hasta 14 días. Introduce tu contraseña para confirmar.';

  @override
  String get accountDeleteSoleAdmin =>
      'Eres el único admin de estas organizaciones. Primero haz admin a otra persona o cierra la organización:';

  @override
  String get accountDeleted => 'Tu cuenta se ha eliminado.';

  @override
  String get dangerZone => 'Zona de peligro';

  @override
  String get accountErrorNetwork =>
      'No hay conexión con el servidor. Comprueba tu conexión a Internet.';

  @override
  String get accountErrorForeignResponse =>
      'La respuesta no procede de un servidor setDING. Comprueba la dirección del servidor. En una red de empresa o de escuela, un cortafuegos o un proxy puede estar bloqueando la conexión; pide a tu departamento de informática que permita setding.app.';

  @override
  String get accountErrorInvalidCredentials =>
      'Correo o contraseña incorrectos.';

  @override
  String get accountErrorEmailTaken =>
      'Ya existe una cuenta con esta dirección de correo.';

  @override
  String get accountErrorInvalidEmail => 'La dirección de correo no es válida.';

  @override
  String get accountErrorWeakPassword =>
      'La contraseña no cumple los requisitos del servidor.';

  @override
  String get accountErrorServer =>
      'El servidor informó de un error. Inténtalo de nuevo más tarde.';

  @override
  String get accountErrorRateLimited =>
      'Demasiados intentos. Espera un minuto y vuelve a intentarlo.';

  @override
  String get accountErrorUpdateRequired =>
      'Esta versión de setDING es demasiado antigua para el servidor. Actualiza la app.';

  @override
  String get updateRequiredTitle => 'Actualiza setDING';

  @override
  String get updateRequiredBody =>
      'El servidor ya no acepta esta versión, así que no se sincroniza nada. Tus cambios se quedan en este dispositivo y se envían tras la actualización.';

  @override
  String updateRequiredVersions(String current, String minimum) {
    return 'Instalada: $current, necesaria: $minimum o posterior.';
  }

  @override
  String get updateRequiredHowTo =>
      'En Android, actualízala en Obtainium; si no, descarga la nueva versión de las releases de setDING en GitHub.';

  @override
  String get updateHowToGooglePlay => 'Actualízala en Google Play.';

  @override
  String get updateOpenGooglePlay => 'Abrir en Google Play';

  @override
  String get updateRequiredReload => 'Recargar';

  @override
  String get updateRequiredCopyLink => 'Copiar enlace de descarga';

  @override
  String get updateRequiredCopied => 'Enlace copiado.';

  @override
  String updateAvailableTitle(String version) {
    return 'setDING $version está disponible';
  }

  @override
  String get updateAvailableDetails => 'Detalles';

  @override
  String get updateCheckNow => 'Buscar actualización';

  @override
  String get updateCheckNowHint =>
      'setDING también lo comprueba solo una vez al día.';

  @override
  String get updatePrereleases => 'Ofrecer también versiones beta';

  @override
  String get updatePrereleasesHint =>
      'Versiones de prueba que aún pueden tener errores. Para ello, setDING también consulta GitHub.';

  @override
  String updateUpToDate(String version) {
    return 'setDING está actualizado ($version).';
  }

  @override
  String get updateCheckFailed =>
      'No se pudo comprobar. Vuelve a intentarlo cuando estés en línea.';

  @override
  String updateAvailableInstalled(String current) {
    return 'Instalada: $current.';
  }

  @override
  String olderServerHint(String server) {
    return 'El servidor aún usa setDING $server. Las nuevas funciones de esta app solo funcionan tras su actualización.';
  }

  @override
  String olderServerTitle(String server) {
    return 'El servidor usa setDING $server';
  }

  @override
  String olderServerBody(String app) {
    return 'Esta app es la versión $app. Sus nuevas funciones solo funcionan cuando el servidor esté actualizado.';
  }

  @override
  String get settingsServer => 'Servidor';

  @override
  String get settingsServerHint => 'Cambiarlo cierra tu sesión.';

  @override
  String get settingsServerInvalid =>
      'La dirección debe empezar por http:// o https://.';

  @override
  String get settingsServerHttpTitle => '¿Conexión sin cifrar?';

  @override
  String settingsServerHttpMessage(String host) {
    return '$host no es un servidor local. Con http://, tu contraseña y tus datos viajan por la red sin cifrar y otros pueden leerlos. Usa https:// si el servidor lo admite.';
  }

  @override
  String get settingsServerHttpUse => 'Usar de todos modos';

  @override
  String get bandLocal => 'En este dispositivo';

  @override
  String get bandLocalHint => 'Solo en este dispositivo, sin sincronizar.';

  @override
  String get bandSwitch => 'Cambiar de banda';

  @override
  String get bandManage => 'Gestionar bandas';

  @override
  String get bandNone => 'Sin banda';

  @override
  String noBandInLibrary(String organization) {
    return 'No estás en ninguna banda de $organization. Los sets pertenecen a una banda: crea una o pide que te añadan.';
  }

  @override
  String get librarySwitch => 'Cambiar de biblioteca de canciones';

  @override
  String get bandsTitle => 'Bandas';

  @override
  String get bandsEmpty =>
      'Aún no estás en ninguna banda. Crea una banda para tus canciones y sets.';

  @override
  String get bandsSignInHint => 'Inicia sesión para crear bandas.';

  @override
  String get bandNew => 'Nueva banda';

  @override
  String get bandName => 'Nombre de la banda';

  @override
  String get bandRoleAdmin => 'Admin';

  @override
  String get bandRoleMember => 'Miembro';

  @override
  String get bandMembers => 'Miembros';

  @override
  String bandYou(String name) {
    return '$name (tú)';
  }

  @override
  String get bandMakeAdmin => 'Hacer admin';

  @override
  String get bandMakeMember => 'Hacer miembro';

  @override
  String get bandRoleLeader => 'Líder';

  @override
  String get bandRolePlanner => 'Planificador de sets';

  @override
  String get orgRoleLibrarian => 'Bibliotecario';

  @override
  String get bandMakeLeader => 'Hacer líder';

  @override
  String get bandMakePlanner => 'Hacer planificador de sets';

  @override
  String get orgMakeLibrarian => 'Hacer bibliotecario';

  @override
  String get orgEditName => 'Editar nombre';

  @override
  String get orgEditNameHint =>
      'El nombre pertenece a la cuenta de la persona: cambia en todas partes, también en sus otras organizaciones. La persona puede volver a cambiarlo ella misma.';

  @override
  String get orgLibrarianHint =>
      'Los bibliotecarios crean, editan y eliminan las canciones de la organización.';

  @override
  String get bandPlannerHint =>
      'Los planificadores de sets preparan los sets de la banda.';

  @override
  String get inviteBandHint =>
      'Crea un enlace válido durante 7 días. Quien lo abra se une a la organización y a esta banda como miembro. En Miembros puedes cambiar después su papel en la banda.';

  @override
  String joinQuestionBand(String band, String org) {
    return '¿Unirte a $band ($org)?';
  }

  @override
  String get joinExplanationBand =>
      'Te conviertes en miembro de la organización y de la banda y ves sus canciones y sets.';

  @override
  String get bandRemoveMember => 'Quitar de la banda';

  @override
  String bandRemoveTitle(String name) {
    return '¿Quitar a $name?';
  }

  @override
  String bandRemoveMessage(String name) {
    return '$name dejará de ver las canciones y los sets de la banda.';
  }

  @override
  String get bandLeave => 'Dejar la banda';

  @override
  String bandLeaveTitle(String band) {
    return '¿Dejar $band?';
  }

  @override
  String get bandLeaveMessage =>
      'Dejarás de ver las canciones y los sets de la banda. Un admin puede volver a invitarte.';

  @override
  String get bandRefresh => 'Actualizar';

  @override
  String get bandErrorLastAdmin => 'Una banda necesita al menos un admin.';

  @override
  String get bandErrorNotAllowed => 'No permitido, o la banda ya no existe.';

  @override
  String get accountErrorSignedOut => 'Inicia sesión.';

  @override
  String get setDuplicate => 'Duplicar';

  @override
  String setCopyName(String name) {
    return '$name (copia)';
  }

  @override
  String get copyToBand => 'Copiar a una banda';

  @override
  String get copyToBandTitle => '¿Copiar a qué banda?';

  @override
  String get copyToBandNoTarget =>
      'No hay ninguna otra banda a la que puedas copiar.';

  @override
  String copiedSongs(int count, String band) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones copiadas a $band',
      one: '1 canción copiada a $band',
    );
    return '$_temp0';
  }

  @override
  String copiedSet(String band) {
    return 'Set copiado a $band';
  }

  @override
  String songsSelected(int count) {
    return '$count seleccionadas';
  }

  @override
  String get selectAll => 'Seleccionar todo';

  @override
  String get selectMode => 'Seleccionar';

  @override
  String get deleteSelected => 'Eliminar selección';

  @override
  String deleteSongsTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Eliminar $count canciones?',
      one: '¿Eliminar 1 canción?',
    );
    return '$_temp0';
  }

  @override
  String deleteSongsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Las $count canciones seleccionadas se eliminarán y se quitarán de todos los sets.',
      one: 'La canción seleccionada se eliminará y se quitará de todos los sets.',
    );
    return '$_temp0 Puedes restaurarlas desde la papelera.';
  }

  @override
  String songsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones eliminadas',
      one: '1 canción eliminada',
    );
    return '$_temp0';
  }

  @override
  String get bandRoleOrgAdmin => 'Admin de la organización';

  @override
  String get bandOrganization => 'Organización';

  @override
  String get bandNewOrganization => 'Nueva organización';

  @override
  String get bandNewHint =>
      'Las bandas de una organización comparten sus canciones.';

  @override
  String get bandAddMember => 'Añadir miembro';

  @override
  String get bandAddMemberHint =>
      'Alguien que ya está en la organización se une a esta banda.';

  @override
  String get bandAddMemberTitle => '¿A quién añadir?';

  @override
  String get bandAddMemberNone =>
      'Todos en la organización ya están en esta banda.';

  @override
  String get bandOrgAdminHint =>
      'Gestionas esta banda como admin de la organización.';

  @override
  String get bandErrorNotOrgMember =>
      'Esta persona no es miembro de la organización.';

  @override
  String get orgName => 'Nombre de la organización';

  @override
  String get orgPeople => 'Personas';

  @override
  String get orgBands => 'Bandas';

  @override
  String get orgRemove => 'Quitar de la organización';

  @override
  String orgRemoveTitle(String name) {
    return '¿Quitar a $name?';
  }

  @override
  String orgRemoveMessage(String name) {
    return '$name también dejará todas las bandas de la organización y ya no verá sus canciones.';
  }

  @override
  String get orgLeave => 'Dejar la organización';

  @override
  String orgLeaveTitle(String org) {
    return '¿Dejar $org?';
  }

  @override
  String get orgLeaveMessage =>
      'También dejarás todas sus bandas y ya no verás sus canciones.';

  @override
  String get orgSongsShared =>
      'Todas las bandas de la organización comparten las mismas canciones.';

  @override
  String get copyToLibrary => 'Copiar a una biblioteca de canciones';

  @override
  String get copyToLibraryNoTarget =>
      'No hay ninguna otra biblioteca de canciones a la que puedas copiar.';

  @override
  String get copyToLibraryTitle => '¿Copiar a qué biblioteca de canciones?';

  @override
  String get inviteShort => 'Invitar';

  @override
  String get contactNewShort => 'Nueva persona';

  @override
  String invitesOpen(int count) {
    return 'Enlaces de invitación abiertos ($count)';
  }

  @override
  String get inviteCreateHint =>
      'Crea un enlace válido durante 7 días. Quien lo abra se une a la organización como miembro, pero aún a ninguna banda. Después añádelo a una banda; en Personas puedes cambiar su papel.';

  @override
  String get inviteLinkTitle => 'Enlace de invitación';

  @override
  String inviteLinkHint(String date) {
    return 'Comparte el enlace, p. ej. en un chat de grupo, o deja que escaneen el código QR. Válido hasta el $date. Puedes volver a mostrarlo desde la lista de enlaces.';
  }

  @override
  String get inviteCopy => 'Copiar enlace';

  @override
  String get inviteCopied => 'Enlace copiado';

  @override
  String inviteDates(String created, String expires) {
    return 'Creado el $created, válido hasta el $expires';
  }

  @override
  String get inviteOrganizationOnly => 'Solo la organización';

  @override
  String get inviteShow => 'Mostrar enlace';

  @override
  String inviteJoined(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se han unido $count: $names',
      one: 'Se ha unido: $names',
      zero: 'Aún no se ha unido nadie',
    );
    return '$_temp0';
  }

  @override
  String get inviteRevoke => 'Revocar';

  @override
  String get inviteRevokeTitle => '¿Revocar el enlace?';

  @override
  String get inviteRevokeMessage =>
      'El enlace dejará de funcionar. Quienes ya se unieron siguen siendo miembros.';

  @override
  String get inviteAskAdmin =>
      'Pide una invitación a un admin de la organización o a un líder de banda.';

  @override
  String get inviteErrorUnknown =>
      'Esta invitación no existe. Comprueba el enlace.';

  @override
  String get inviteErrorExpired =>
      'Esta invitación ha caducado. Pide un enlace nuevo.';

  @override
  String get inviteErrorRevoked =>
      'Esta invitación se revocó. Pide un enlace nuevo.';

  @override
  String get joinTitle => 'Unirse';

  @override
  String get joinHint => 'Pega el enlace de invitación que recibiste.';

  @override
  String get joinLink => 'Enlace de invitación';

  @override
  String get joinContinue => 'Continuar';

  @override
  String get joinInvalidLink => 'Este no es un enlace de invitación válido.';

  @override
  String get joinScan => 'Escanear código QR';

  @override
  String get joinScanHint => 'Apunta la cámara al código QR de la invitación';

  @override
  String get scannerClose => 'Cerrar el escáner';

  @override
  String get scannerTorchOn => 'Encender la luz';

  @override
  String get scannerTorchOff => 'Apagar la luz';

  @override
  String get scannerSwitchCamera => 'Cambiar de cámara';

  @override
  String get scannerPickImage => 'Leer un código de una foto';

  @override
  String get scannerStarting => 'Iniciando la cámara …';

  @override
  String get scannerPermissionTitle => 'Sin acceso a la cámara';

  @override
  String get scannerPermissionMessage =>
      'Permite a setDING usar la cámara en los ajustes para escanear códigos QR.';

  @override
  String get scannerUnavailableTitle => 'La cámara no está disponible';

  @override
  String get scannerUnavailableMessage =>
      'Quizá otra app la está usando, o este dispositivo no tiene.';

  @override
  String get scannerInUseMessage =>
      'Otra app está usando la cámara. Ciérrala e inténtalo de nuevo.';

  @override
  String get scannerPhotoFallback =>
      'También puedes leer el código de una foto.';

  @override
  String get scannerOpenSettings => 'Abrir ajustes';

  @override
  String get scannerTryAgain => 'Intentar de nuevo';

  @override
  String get scannerChoosePhoto => 'Elegir una foto';

  @override
  String get scannerNoCodeInPhoto => 'No hay ningún código en esta foto';

  @override
  String joinQuestion(String org) {
    return '¿Unirte a $org?';
  }

  @override
  String get joinExplanation =>
      'Te conviertes en miembro de la organización y ves sus canciones. Después, un admin puede añadirte a una banda.';

  @override
  String joinAlreadyMember(String org) {
    return 'Ya eres miembro de $org.';
  }

  @override
  String get joinButton => 'Unirse';

  @override
  String joinDone(String org) {
    return 'Te uniste a $org.';
  }

  @override
  String get joinSignInFirst => 'Inicia sesión o crea una cuenta para unirte.';

  @override
  String get joinHaveAccount => 'Ya tengo una cuenta';

  @override
  String get inviteErrorUsed =>
      'Esta invitación ya se usó. Pide un enlace nuevo.';

  @override
  String get inviteErrorNotStored =>
      'Este enlace no se puede volver a mostrar. Crea uno nuevo.';

  @override
  String get accountErrorInvitationRequired =>
      'Este servidor solo acepta cuentas nuevas con un enlace de invitación.';

  @override
  String get accountErrorEmailNotVerified =>
      'Confirma primero tu dirección de correo. Te hemos enviado un correo nuevo.';

  @override
  String get bandErrorFounderInvitationRequired =>
      'Las organizaciones nuevas necesitan una invitación de fundador del operador del servidor.';

  @override
  String get accountInviteOnlyHint =>
      'En este servidor, las cuentas nuevas necesitan un enlace de invitación.';

  @override
  String accountVerifyEmail(String email) {
    return 'Casi listo: enviamos un correo a $email. Confirma tu dirección con el enlace que contiene y luego inicia sesión.';
  }

  @override
  String get accountVerifyResend => 'Enviar el correo de nuevo';

  @override
  String get accountVerifySent => 'Correo enviado.';

  @override
  String joinFoundQuestion(String org) {
    return '¿Fundar $org?';
  }

  @override
  String get joinFoundExplanation =>
      'Creas la organización y te conviertes en su admin. Después puedes crear bandas e invitar a personas.';

  @override
  String get joinFoundButton => 'Fundar organización';

  @override
  String joinFoundDone(String org) {
    return 'Fundaste $org.';
  }

  @override
  String get syncTitle => 'Sincronización';

  @override
  String get syncNow => 'Sincronizar ahora';

  @override
  String get settingsSyncMode => 'Sincronización';

  @override
  String get syncModeAutomatic => 'Automática';

  @override
  String get syncModeOnStart => 'Al iniciar';

  @override
  String get syncModeManual => 'Manual';

  @override
  String get syncModeAutomaticHint =>
      'Sincroniza al iniciar, unos segundos después de los cambios, cuando algo cambia en el servidor y cada 5 minutos.';

  @override
  String get syncModeOnStartHint =>
      'Sincroniza una vez al iniciar la app y tras iniciar sesión. Si no, con \"Sincronizar ahora\".';

  @override
  String get syncModeManualHint =>
      'Sincroniza solo cuando tocas \"Sincronizar ahora\".';

  @override
  String get syncRunning => 'Sincronizando …';

  @override
  String syncLast(String time) {
    return 'Última sincronización: $time';
  }

  @override
  String get syncNever => 'Aún no sincronizado';

  @override
  String syncPending(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cambios aún no están en el servidor.',
      one: '1 cambio aún no está en el servidor.',
      zero: 'Todos los cambios están en el servidor.',
    );
    return '$_temp0';
  }

  @override
  String get syncOffline => 'Sin conexión: los cambios se enviarán más tarde.';

  @override
  String syncConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones con un conflicto: ábrelas para decidir.',
      one: '1 canción con un conflicto: ábrela para decidir.',
    );
    return '$_temp0';
  }

  @override
  String get stuckTitle => 'Cambios no enviados';

  @override
  String get stuckHint =>
      'El servidor no pudo guardar estos cambios varias veces. setDING lo intenta de nuevo en cada sincronización. Si siguen aquí, contacta con la persona que administra el servidor.';

  @override
  String stuckKind(String kind) {
    String _temp0 = intl.Intl.selectLogic(kind, {
      'song': 'Canción',
      'set': 'Set',
      'attachment': 'Adjunto',
      'adjustment': 'Ajustes personales de la canción',
      'annotations': 'Notas',
      'arrangement': 'Arreglo',
      'report': 'Aviso de error',
      'contact': 'Persona sin cuenta',
      'settings': 'Configuración personal',
      'other': 'Canción',
    });
    return '$_temp0';
  }

  @override
  String stuckAttempts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count intentos',
      one: '1 intento',
    );
    return '$_temp0';
  }

  @override
  String get stuckSendAgain => 'Enviar de nuevo';

  @override
  String get stuckDiscard => 'Descartar';

  @override
  String get stuckDiscardTitle => '¿Descartar el cambio?';

  @override
  String stuckDiscardServer(String name) {
    return '«$name»: tu cambio se perderá. Recuperas lo que hay en el servidor.';
  }

  @override
  String stuckDiscardKept(String name) {
    return '«$name» aún no está en el servidor. setDING ya no lo enviará; queda solo en este dispositivo.';
  }

  @override
  String stuckDiscardNew(String name) {
    return '«$name» aún no está en el servidor y se eliminará de este dispositivo.';
  }

  @override
  String get stuckDiscarded =>
      'Cambio descartado. La próxima sincronización trae la versión del servidor.';

  @override
  String get conflictBanner =>
      'Esta canción se cambió en el servidor y en este dispositivo.';

  @override
  String get conflictBannerDeleted =>
      'Esta canción se eliminó en el servidor y se cambió en este dispositivo.';

  @override
  String get conflictKeepMine => 'Mantener la mía';

  @override
  String get conflictTakeServer => 'Usar la versión del servidor';

  @override
  String get conflictKeepBoth => 'Mantener ambas';

  @override
  String get conflictCompare => 'Comparar versiones';

  @override
  String get conflictMyVersion => 'Mi versión';

  @override
  String get conflictServerVersion => 'Versión del servidor';

  @override
  String conflictChangedAt(String date) {
    return 'Último cambio: $date';
  }

  @override
  String conflictChangedBy(String name) {
    return 'Último cambio de $name';
  }

  @override
  String get conflictChangedByYou =>
      'Último cambio hecho por ti en otro dispositivo';

  @override
  String conflictDifferences(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count diferencias',
      one: '1 diferencia',
    );
    return '$_temp0';
  }

  @override
  String get conflictSameText => 'Las dos versiones tienen el mismo texto.';

  @override
  String conflictSameLines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mostrar $count líneas iguales',
      one: 'Mostrar 1 línea igual',
    );
    return '$_temp0';
  }

  @override
  String get conflictLineChanged => 'Cambiado';

  @override
  String get conflictLineOnly => 'Solo en esta versión';

  @override
  String get conflictLineMissing => 'Falta en esta versión';

  @override
  String get conflictNone =>
      'Esta canción no tiene ningún conflicto de sincronización abierto.';

  @override
  String get conflictKeptBoth =>
      'Tu versión se guardó como una canción aparte.';

  @override
  String get accountErrorConflict =>
      'La canción se cambió en el servidor mientras tanto.';

  @override
  String get pdfMissing =>
      'El PDF aún no está en este dispositivo. Se descargará con la próxima sincronización.';

  @override
  String get pdfLoadFailed =>
      'No se pudo cargar el PDF desde el servidor. Comprueba la conexión y vuelve a abrir la canción.';

  @override
  String get openAttachment => 'Abrir';

  @override
  String get imageMissing => 'La imagen no está en este dispositivo.';

  @override
  String syncMissingFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count adjuntos aún se están descargando.',
      one: '1 adjunto aún se está descargando.',
    );
    return '$_temp0';
  }

  @override
  String get invalidChordProTitle => '¿Revisar el ChordPro?';

  @override
  String get invalidChordProMessage =>
      'La canción contiene partes que probablemente no se mostrarán como se esperaba:';

  @override
  String problemUnclosedDirective(int line) {
    return 'Línea $line: una llave (directiva) no está cerrada.';
  }

  @override
  String problemUnclosedChord(int line) {
    return 'Línea $line: un corchete (acorde) no está cerrado.';
  }

  @override
  String problemUnclosedEnvironment(int line) {
    return 'Línea $line: el bloque nunca se cierra y contiene todo el resto de la canción.';
  }

  @override
  String problemTextAfterDirective(int line) {
    return 'Línea $line: texto después de una directiva; toda la línea se muestra como letra.';
  }

  @override
  String problemInvalidKey(int line) {
    return 'Línea $line: la directiva key no indica ninguna tonalidad; la canción no tiene tonalidad para transponer ni para las vistas de acordes.';
  }

  @override
  String problemUnknownChord(int line, String chord) {
    return 'Línea $line: setDING no entiende el acorde $chord; la transposición y las vistas de acordes lo muestran sin cambios. ¿Está mal escrito?';
  }

  @override
  String problemKeyMismatch(int line, String key, String fitting) {
    return 'Línea $line: los acordes no encajan con la tonalidad $key sino con $fitting. ¿Se transpuso la canción sin cambiar la directiva key?';
  }

  @override
  String problemKeyMismatchCapo(
    int line,
    String key,
    int capo,
    String fitting,
  ) {
    return 'Línea $line: los acordes son posiciones en $fitting para la cejilla en $capo, pero la directiva key indica la tonalidad real $key. Con cejilla en la canción, la directiva key indica la tonalidad de las posiciones: $fitting.';
  }

  @override
  String chordProProblemsTooltip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count partes del ChordPro probablemente no se mostrarán como se esperaba',
      one: '1 parte del ChordPro probablemente no se mostrará como se esperaba',
    );
    return '$_temp0';
  }

  @override
  String chordProProblemsShow(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mostrar los $count problemas de ChordPro',
      one: 'Mostrar el problema de ChordPro',
    );
    return '$_temp0';
  }

  @override
  String setChordProProblemsTooltip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones con problemas de ChordPro',
      one: '1 canción con problemas de ChordPro',
    );
    return '$_temp0';
  }

  @override
  String get importProblemsTitle => 'Revisar la importación';

  @override
  String importProblemsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones importadas contienen partes',
      one: '1 canción importada contiene partes',
    );
    return '$_temp0 que probablemente no se mostrarán como se esperaba:';
  }

  @override
  String importProblemItem(String title, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count partes',
      one: '1 parte',
    );
    return '$title ($_temp0)';
  }

  @override
  String get importProblemsHint =>
      'Las canciones están marcadas en la lista de canciones. La corrección automática solo cambia las partes con una reparación clara; corrige el resto en el editor.';

  @override
  String songsFixed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones corregidas',
      one: '1 canción corregida',
      zero: 'No se corrigió ninguna canción',
    );
    return '$_temp0';
  }

  @override
  String moreProblems(int count) {
    return '… y $count más.';
  }

  @override
  String get saveAnyway => 'Guardar de todos modos';

  @override
  String get fixProblems => 'Corregir automáticamente';

  @override
  String get keepEditing => 'Seguir editando';

  @override
  String get webSignInHint =>
      'Inicia sesión para gestionar organizaciones, bandas, canciones y sets en el navegador.';

  @override
  String get webNoBandTitle => 'Aún no hay banda';

  @override
  String get webNoBandMessage =>
      'Aún no estás en ninguna banda. Crea una organización con una banda o únete con un enlace de invitación.';

  @override
  String get songDetails => 'Detalles de la canción';

  @override
  String get songDetailsTooltip =>
      'Editar título, tonalidad, tempo y más de la canción, para todos';

  @override
  String get noKey => 'Sin tonalidad';

  @override
  String get timeHint => 'p. ej. 4/4';

  @override
  String get noSequence => 'Sin secuencia';

  @override
  String get sequenceChange => 'Cambiar la secuencia de la canción';

  @override
  String get sortSongs => 'Ordenar';

  @override
  String get sortByTitle => 'Título';

  @override
  String get sortByArtist => 'Artista';

  @override
  String get sortByKey => 'Tonalidad';

  @override
  String get sortByBandKey => 'Tonalidad de la banda';

  @override
  String get sortByRecent => 'Editadas recientemente';

  @override
  String get noArtist => 'Sin artista';

  @override
  String get songConflictTooltip =>
      'Cambiada aquí y en el servidor: abre la canción para decidir';

  @override
  String get pdfOnlyTooltip => 'Solo partitura (PDF), sin acordes';

  @override
  String upcomingGigTooltip(String set, String date) {
    return 'En “$set” el $date';
  }

  @override
  String get foundInLyrics => 'Encontrado en la letra';

  @override
  String hiddenPartsShown(int count, String parts) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count partes ocultas mostradas',
      one: '1 parte oculta mostrada',
    );
    return '$_temp0: $parts';
  }

  @override
  String hiddenRepeatedChorus(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count× Chorus (repetido)',
      one: 'Chorus (repetido)',
    );
    return '$_temp0';
  }

  @override
  String get hiddenPartsShow => 'Mostrar partes ocultas';

  @override
  String get hiddenPartsHide => 'Volver a ocultar las partes';

  @override
  String hiddenParts(int count, String parts) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count partes ocultas',
      one: '1 parte oculta',
    );
    return '$_temp0: $parts';
  }

  @override
  String get setsUpcoming => 'Próximos';

  @override
  String get setsUndated => 'Sin fecha';

  @override
  String setsPast(int count) {
    return 'Pasados ($count)';
  }

  @override
  String get showPastSets => 'Mostrar sets pasados';

  @override
  String get hidePastSets => 'Ocultar sets pasados';

  @override
  String get nextGig => 'Próximo concierto';

  @override
  String gigInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'En $days días',
      one: 'Mañana',
      zero: 'Hoy',
    );
    return '$_temp0';
  }

  @override
  String get undo => 'Deshacer';

  @override
  String songDeleted(String title) {
    return '“$title” eliminada';
  }

  @override
  String setDeleted(String name) {
    return 'Set “$name” eliminado';
  }

  @override
  String attachmentDeleted(String name) {
    return 'Adjunto “$name” eliminado';
  }

  @override
  String setItemRemoved(String title) {
    return '“$title” quitada del set';
  }

  @override
  String get settingsGroupPersonal => 'Personal: en todos tus dispositivos';

  @override
  String get settingsGroupDevice => 'Este dispositivo';

  @override
  String get settingsGroupAccount => 'Cuenta y organización';

  @override
  String get settingsScopePersonalHint =>
      'Estos ajustes pertenecen a tu cuenta y se aplican en todos los dispositivos en los que hayas iniciado sesión.';

  @override
  String get settingsScopePersonalSignedOutHint =>
      'Sin sesión iniciada, estos ajustes solo se aplican en este dispositivo. Tras iniciar sesión, se sincronizan con tu cuenta.';

  @override
  String get settingsScopeDeviceHint =>
      'Estos ajustes solo se aplican en este dispositivo y no se sincronizan.';

  @override
  String get settingsTakenOver => 'Se han aplicado los ajustes de tu cuenta.';

  @override
  String get annotationsDraw => 'Dibujar anotaciones';

  @override
  String get annotationsShow => 'Mostrar anotaciones';

  @override
  String get annotationsHide => 'Ocultar anotaciones';

  @override
  String get annotationPen => 'Bolígrafo';

  @override
  String get annotationHighlighter => 'Rotulador';

  @override
  String get annotationText => 'Texto';

  @override
  String get annotationTextHint => 'Escribe un texto';

  @override
  String get annotationEraser => 'Borrador (trazo entero)';

  @override
  String get annotationPartialEraser => 'Borrador (parte de un trazo)';

  @override
  String get annotationLasso => 'Seleccionar (lazo)';

  @override
  String get annotationStamps => 'Sellos';

  @override
  String get annotationStampsMusic => 'Signos musicales';

  @override
  String get annotationStampsRepeats => 'Repeticiones';

  @override
  String get annotationStampsCues => 'Señales';

  @override
  String annotationColor(Object number) {
    return 'Color $number';
  }

  @override
  String get annotationSize => 'Grosor de línea';

  @override
  String get annotationColorPicker => 'Color';

  @override
  String get annotationSizeFine => 'Fino';

  @override
  String get annotationSizeMedium => 'Medio';

  @override
  String get annotationSizeBold => 'Grueso';

  @override
  String get annotationSmaller => 'Más pequeño';

  @override
  String get annotationLarger => 'Más grande';

  @override
  String get annotationDeleteSelection => 'Eliminar selección';

  @override
  String get annotationUndo => 'Deshacer';

  @override
  String get annotationRedo => 'Rehacer';

  @override
  String get annotationZoomReset => 'Página completa';

  @override
  String get annotationMore => 'Más';

  @override
  String get annotationDrawWithFinger => 'Dibujar con el dedo';

  @override
  String get annotationDone => 'Hecho';

  @override
  String get annotationsDeleteAll =>
      'Eliminar todas las anotaciones de esta canción';

  @override
  String get annotationsDeleted => 'Anotaciones eliminadas';

  @override
  String get annotationsOtherLayout => 'Dibujadas para otra vista';

  @override
  String get annotationsOtherLayoutLandscape => 'Dibujadas en horizontal';

  @override
  String get annotationsOtherLayoutPortrait => 'Dibujadas en vertical';

  @override
  String annotationsOrphaned(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anotaciones sin su línea',
      one: '1 anotación sin su línea',
    );
    return '$_temp0';
  }

  @override
  String get annotationsFull =>
      'Anotaciones llenas: borra algunas para dibujar más';

  @override
  String annotationsNearlyFull(int percent) {
    return 'Anotaciones al $percent %';
  }

  @override
  String get annotationsPanelTitle => 'Anotaciones a mano alzada';

  @override
  String get annotationsPanelShow => 'Mostrar mis anotaciones';

  @override
  String annotationsCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anotaciones',
      one: '1 anotación',
      zero: 'Ninguna aún: dibújalas en el modo en vivo',
    );
    return '$_temp0';
  }

  @override
  String get settingsShowAnnotations => 'Mostrar anotaciones a mano alzada';

  @override
  String get settingsShowAnnotationsHint =>
      'Tus propios dibujos en canciones y partituras';

  @override
  String get settingsRepeatedChorusOnce =>
      'Mostrar solo una vez un estribillo escrito completo';

  @override
  String get settingsRepeatedChorusOnceHint =>
      'Se omite un estribillo que vuelve a aparecer más adelante palabra por palabra';

  @override
  String get settingsShowOutsideSequence =>
      'Mostrar las partes fuera de la secuencia';

  @override
  String get settingsShowOutsideSequenceHint =>
      'Atenuadas en el modo en vivo en lugar de ocultas';

  @override
  String get settingsAnnotationFinger => 'Dibujar anotaciones con el dedo';

  @override
  String get settingsAnnotationFingerHint =>
      'Para dispositivos sin lápiz; si no, los dedos siguen pasando páginas';

  @override
  String get settingsSpaceStartsBeat => 'Espacio inicia el pulso';

  @override
  String get settingsSpaceStartsBeatHint =>
      'Espacio inicia y detiene el pulso y el clic como Intro, en lugar de avanzar';

  @override
  String get stampFermata => 'Calderón';

  @override
  String get stampBreath => 'Respiración';

  @override
  String get stampCrescendo => 'Crescendo';

  @override
  String get stampDecrescendo => 'Decrescendo';

  @override
  String get stampRitardando => 'Ritardando';

  @override
  String get stampAccent => 'Acento';

  @override
  String stampRepeat(Object times) {
    return 'Tocar $times×';
  }

  @override
  String get stampRepeatStart => 'Inicio de repetición';

  @override
  String get stampRepeatEnd => 'Fin de repetición';

  @override
  String get stampCoda => 'Coda';

  @override
  String get stampSegno => 'Segno';

  @override
  String get stampGlasses => 'Atención';

  @override
  String get stampStop => 'Stop';

  @override
  String get stampEye => 'Mirar';

  @override
  String get stampExclamation => 'Importante';

  @override
  String get stampStar => 'Estrella';

  @override
  String get settingsSectionBands => 'Organización y bandas';

  @override
  String get settingsCategoryBandsHint =>
      'Organizaciones, bandas, miembros e invitaciones';

  @override
  String get settingsBandsJoinHint =>
      'Únete a una organización o banda con un enlace de invitación.';

  @override
  String get orgRequestTitle => 'Solicitar una organización';

  @override
  String get orgRequestHint =>
      'Pide al operador de este servidor una organización propia.';

  @override
  String orgRequestIntro(Object address) {
    return 'Las organizaciones nuevas las crea el operador de este servidor. La app abre un correo para $address; lo envía tu programa de correo. Con la invitación que recibes de vuelta pasas a ser admin de la organización.';
  }

  @override
  String get orgRequestName => 'Nombre de la organización';

  @override
  String get orgRequestNote => 'Nota (opcional)';

  @override
  String get orgRequestWriteMail => 'Escribir correo';

  @override
  String orgRequestMailSubject(Object name) {
    return 'setDING: nueva organización «$name»';
  }

  @override
  String get orgRequestMailIntro =>
      'Me gustaría crear una organización propia en este servidor de setDING.';

  @override
  String get orgRequestMailNote => 'Nota';

  @override
  String get orgRequestMailFrom => 'Solicitado por';

  @override
  String orgRequestNoMailApp(Object address) {
    return 'No se encontró ningún programa de correo. El texto está copiado: envíalo a $address.';
  }

  @override
  String get orgRequestServerIntro =>
      'El operador de este servidor decide sobre tu solicitud. Recibes la respuesta por correo.';

  @override
  String get orgRequestSend => 'Enviar solicitud';

  @override
  String get orgRequestSent =>
      'Solicitud enviada. La respuesta llega por correo.';

  @override
  String get orgRequestPerson => 'Tu nombre';

  @override
  String get orgRequestEmailHint => 'La respuesta se envía a esta dirección.';

  @override
  String orgRequestPendingTitle(Object name) {
    return 'Solicitud: $name';
  }

  @override
  String orgRequestPendingHint(Object date) {
    return 'Enviada el $date. La respuesta llega por correo.';
  }

  @override
  String get orgRequestWithdraw => 'Retirar';

  @override
  String get orgRequestWithdrawTitle => '¿Retirar la solicitud?';

  @override
  String orgRequestWithdrawMessage(Object name) {
    return 'Tu solicitud para «$name» se elimina. Después puedes hacer una nueva.';
  }

  @override
  String get orgRequestWithdrawn => 'Solicitud retirada';

  @override
  String get orgRequestErrorPending =>
      'Ya tienes una solicitud abierta. Espera la respuesta o retírala.';

  @override
  String get orgRequestErrorFull =>
      'Este servidor tiene demasiadas solicitudes abiertas. Inténtalo más tarde.';

  @override
  String get orgRequestErrorNotSent =>
      'No se pudo enviar la solicitud. Inténtalo más tarde.';

  @override
  String get settingsSectionSongDisplay => 'Visualización de canciones';

  @override
  String get settingsCategorySongDisplayHint =>
      'Estilos por sección: acordes, letra, títulos, barras';

  @override
  String get songDisplayPreview => 'Vista previa';

  @override
  String get songDisplayPreset => 'Preajuste';

  @override
  String get songDisplayPresetClassic => 'Clásico';

  @override
  String get songDisplayPresetColorCoded => 'Por colores';

  @override
  String get songDisplayPresetChorusFocus => 'Foco en el estribillo';

  @override
  String get songDisplayPresetSinger => 'Voz';

  @override
  String get songDisplayPresetGuitar => 'Guitarra';

  @override
  String get songDisplayPresetMinimal => 'Mínimo';

  @override
  String get songDisplayPresetBlackWhite => 'Blanco/negro';

  @override
  String get songDisplayPresetCustom => 'Personalizado';

  @override
  String get songDisplayDiscardTitle =>
      '¿Descartar los estilos personalizados?';

  @override
  String songDisplayDiscardMessage(String name) {
    return 'El preajuste “$name” reemplaza tus estilos personalizados.';
  }

  @override
  String get songDisplayDiscard => 'Descartar';

  @override
  String get songDisplayFont => 'Fuente';

  @override
  String get songDisplayFontStandard => 'Estándar';

  @override
  String get songDisplayFontMonospace => 'Monoespaciada';

  @override
  String get songDisplaySection => 'Sección';

  @override
  String get songDisplayTypeStandard => 'Estándar';

  @override
  String get songDisplayTypeIntro => 'Intro';

  @override
  String get songDisplayTypeVerse => 'Verse';

  @override
  String get songDisplayTypePreChorus => 'Pre-chorus';

  @override
  String get songDisplayTypeChorus => 'Chorus';

  @override
  String get songDisplayTypeBridge => 'Bridge';

  @override
  String get songDisplayTypeInterlude => 'Interlude';

  @override
  String get songDisplayTypeOutro => 'Outro';

  @override
  String get songDisplayStandardHint =>
      'Estilo base para cada sección sin estilo propio y para las secciones no reconocidas (p. ej. tabs, cuadrículas, nombres personalizados).';

  @override
  String get songDisplayStyle => 'Estilo';

  @override
  String get songDisplayOwnStyle => 'Estilo propio';

  @override
  String songDisplayLike(String name) {
    return 'Como $name';
  }

  @override
  String songDisplayInheritsHint(String chain) {
    return 'Lo toma todo de: $chain. Los cambios allí también se aplican aquí.';
  }

  @override
  String get songDisplayChords => 'Acordes';

  @override
  String get songDisplayLyrics => 'Letra';

  @override
  String get songDisplayHeading => 'Título';

  @override
  String get songDisplayBar => 'Barra de sangría';

  @override
  String get songDisplayBold => 'Negrita';

  @override
  String get songDisplayItalic => 'Cursiva';

  @override
  String get songDisplaySize => 'Tamaño';

  @override
  String get songDisplayColor => 'Color';

  @override
  String get songDisplayShowHeading => 'Mostrar título';

  @override
  String get songDisplayShowBar => 'Mostrar barra';

  @override
  String get songDisplayBarWidth => 'Ancho';

  @override
  String get songDisplayIndent => 'Sangría';

  @override
  String get songDisplayTint => 'Teñir el fondo';

  @override
  String get songDisplaySizeSmall => 'S';

  @override
  String get songDisplaySizeMedium => 'M';

  @override
  String get songDisplaySizeLarge => 'L';

  @override
  String get songDisplaySizeExtraLarge => 'XL';

  @override
  String get songDisplayBarThin => 'Fina';

  @override
  String get songDisplayBarMedium => 'Media';

  @override
  String get songDisplayBarWide => 'Ancha';

  @override
  String get songDisplayIndentNone => 'Ninguna';

  @override
  String get songDisplayIndentNormal => 'Normal';

  @override
  String get songDisplayIndentLarge => 'Grande';

  @override
  String get songColorAuto => 'Automático';

  @override
  String get songColorBlue => 'Azul';

  @override
  String get songColorAmber => 'Ámbar';

  @override
  String get songColorRed => 'Rojo';

  @override
  String get songColorGreen => 'Verde';

  @override
  String get songColorTeal => 'Verde azulado';

  @override
  String get songColorPurple => 'Morado';

  @override
  String get songColorPink => 'Rosa';

  @override
  String get songColorGrey => 'Gris';

  @override
  String get songColorBlackWhite => 'Blanco/negro';

  @override
  String get songDisplayCustomise => 'Personalizar la visualización';

  @override
  String get songDisplayCustomiseHint =>
      'Acordes, letra, títulos, barras y colores';

  @override
  String get songDisplayEditorTitle =>
      'Personalizar la visualización de canciones';

  @override
  String get songDisplayDemoSong => 'Canción de demostración';

  @override
  String get songDisplayLibrarySong => 'Canción de la biblioteca …';

  @override
  String get songDisplayPickSong => 'Canción para la vista previa';

  @override
  String get songDisplayResizePreview =>
      'Arrastra para cambiar el tamaño de la vista previa';

  @override
  String get appUpdateInstall => 'Instalar';

  @override
  String appUpdateInstallTitle(String version) {
    return '¿Instalar setDING $version?';
  }

  @override
  String get appUpdateInstallBody =>
      'setDING se cierra, instala la nueva versión y se vuelve a iniciar. Tus datos se quedan en este dispositivo.';

  @override
  String get appUpdateDownloading => 'Descargando la actualización …';

  @override
  String get appUpdateFailed =>
      'No se pudo instalar la actualización. Inténtalo de nuevo más tarde.';

  @override
  String appUpdateNotVerified(String version) {
    return 'setDING $version no se instaló: la firma de la actualización falta o no es válida.';
  }

  @override
  String appUpdateNotReady(String version) {
    return 'setDING $version aún no está listo para este sistema. Inténtalo de nuevo más tarde.';
  }

  @override
  String get whatsNewTitle => 'Novedades';

  @override
  String whatsNewAvailable(String version) {
    return 'Novedades en setDING $version';
  }

  @override
  String get whatsNewShow => 'Mostrar';

  @override
  String whatsNewVersion(String version) {
    return 'Versión $version';
  }

  @override
  String get whatsNewAllChanges => 'Todos los cambios';

  @override
  String get midiTestTitle => 'Prueba MIDI (prototipo)';

  @override
  String get midiTestTileHint =>
      'Enviar un program change a un teclado conectado por USB, p. ej. un Nord Stage 3';

  @override
  String get midiTestHint =>
      'Envía un program change a un teclado conectado por USB, para probar el MIDI en este dispositivo. Lo que envía el teclado, p. ej. al elegir en él un programa o un song, aparece en el registro.';

  @override
  String get midiTestDevices => 'Dispositivos';

  @override
  String get midiTestRefresh => 'Buscar de nuevo';

  @override
  String get midiTestNoDevices =>
      'No se encontró ningún dispositivo MIDI. Conecta el teclado por USB y busca de nuevo.';

  @override
  String get midiTestConnect => 'Conectar';

  @override
  String get midiTestDisconnect => 'Desconectar';

  @override
  String get midiTestConnected => 'Conectado';

  @override
  String get midiTestChannel => 'Canal MIDI';

  @override
  String get midiTestModeNordProgram => 'Programa Nord';

  @override
  String get midiTestModeNordSong => 'Song Nord';

  @override
  String get midiTestModeNordLive => 'Live Nord';

  @override
  String get midiTestModeRaw => 'Valores sin procesar';

  @override
  String get midiTestBank => 'Banco';

  @override
  String get midiTestLive => 'Memoria live';

  @override
  String get midiTestMsb => 'Bank select MSB (CC 0, 0–127)';

  @override
  String get midiTestLsb => 'Bank select LSB (CC 32, 0–127)';

  @override
  String get midiTestProgram => 'Programa (1–128)';

  @override
  String get midiTestEmptyNotSent => 'Un bank select vacío no se envía.';

  @override
  String get midiTestInvalid => 'Revisa los valores';

  @override
  String get midiTestSend => 'Enviar';

  @override
  String get midiTestLog => 'Registro';

  @override
  String get midiTestCopy => 'Copiar registro';

  @override
  String get midiTestCopied => 'Registro copiado';

  @override
  String get midiTestClear => 'Vaciar registro';

  @override
  String midiTestSent(String bytes) {
    return 'Enviado: $bytes';
  }

  @override
  String midiTestReceivedCc(
    int controller,
    int value,
    int channel,
    String bytes,
  ) {
    return 'Recibido: CC $controller = $value (canal $channel) – $bytes';
  }

  @override
  String midiTestReceivedPc(
    int number,
    int program,
    int channel,
    String bytes,
  ) {
    return 'Recibido: program change $number (valor $program, canal $channel) – $bytes';
  }

  @override
  String midiTestReceivedOther(String bytes) {
    return 'Recibido: $bytes';
  }

  @override
  String midiTestError(String message) {
    return 'Error: $message';
  }

  @override
  String get midiTestModeCc => 'Control change';

  @override
  String get midiTestController => 'Controlador (CC 0–127)';

  @override
  String get midiTestValue => 'Valor (0–127)';

  @override
  String get midiTestCcHint =>
      'Nord Stage 3 según midi.guide: CC 2 modo live, CC 3 modo song, CC 5 parte del song. Qué valores hacen qué forma parte de la prueba.';

  @override
  String get midiGuideTitle => 'Prueba guiada';

  @override
  String get midiGuideHint =>
      'Toca “Enviar”, mira la pantalla del Nord y toca lo que ocurrió. No hay que ajustar nada en el Nord. Las respuestas se guardan en el registro.';

  @override
  String get midiGuideNordSend => 'Nord Stage 3 – enviar';

  @override
  String get midiGuideNordReceive => 'Nord Stage 3 – recibir';

  @override
  String get midiGuideMotifSend => 'Motif XF – enviar';

  @override
  String get midiGuideMotifReceive => 'Motif XF – recibir';

  @override
  String get midiGuideNordReceiveHint =>
      'En el Nord, ajusta “Program Change” a “Send” o “Send & Receive” en el menú MIDI y ajusta aquí el canal al canal global del Nord. Luego elige en el Nord cualquier programa, live memory o parte de song, p. ej. con la rueda o los botones de modo. setDING muestra lo que llegó; toca si coincide con la pantalla. Los resultados se guardan en el registro.';

  @override
  String get midiGuideMotifSendHint =>
      'En el Motif XF, en Utility → Control (F5) → MIDI (SF2): ajusta MIDI IN/OUT a USB, activa la recepción de bank select y program change, ajusta el Basic Receive Channel al canal de aquí y el Device Number a “all” o 1, y guarda con Store. Toca “Enviar”, mira la pantalla del Motif y toca lo que ocurrió. Las respuestas se guardan en el registro.';

  @override
  String get midiGuideMotifReceiveHint =>
      'En el Motif XF, en Utility → Control (F5) → MIDI (SF2): ajusta MIDI IN/OUT a USB, activa el envío de bank select y program change y ajusta el Transmit Channel al canal de aquí, y guarda con Store. Luego elige en el Motif cualquier voice o performance, también en distintos bancos y dos veces en el mismo banco. setDING muestra lo que llegó; toca si coincide con la pantalla. Los resultados se guardan en el registro.';

  @override
  String midiGuideMotifExpected(String name) {
    return 'El Motif muestra $name.';
  }

  @override
  String get midiGuideWaiting => 'Elige un sonido en el teclado …';

  @override
  String midiGuideFreeReceived(String name) {
    return 'Recibido: $name';
  }

  @override
  String get midiGuideMatches => 'Coincide con la pantalla';

  @override
  String get midiGuideNoMatch => 'No coincide';

  @override
  String midiGuideFreeResult(String name, String values, String answer) {
    return 'Recibido $name ($values): $answer';
  }

  @override
  String midiGuideChecked(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sonidos comprobados',
      one: '1 sonido comprobado',
      zero: 'Aún no se ha comprobado nada',
    );
    return '$_temp0';
  }

  @override
  String midiGuideStep(int current, int total, String title) {
    return 'Paso $current de $total: $title';
  }

  @override
  String midiGuideExpected(String expected) {
    return 'Esperado: $expected';
  }

  @override
  String get midiGuideDone =>
      'Prueba terminada. Las respuestas están en el registro.';

  @override
  String get midiGuideRestart => 'Empezar de nuevo';

  @override
  String get midiGuideBack => 'Atrás';

  @override
  String get midiGuideSkip => 'Omitir';

  @override
  String midiGuideResult(int current, String title, String answer) {
    return 'Paso $current ($title): $answer';
  }

  @override
  String midiGuideProgram(String name) {
    return 'Programa $name';
  }

  @override
  String midiGuideProgramExpected(String name) {
    return 'El Nord muestra $name.';
  }

  @override
  String midiGuideLive(int number) {
    return 'Live memory $number';
  }

  @override
  String midiGuideLiveExpected(int number) {
    return 'El Nord muestra Live $number.';
  }

  @override
  String get midiGuideSongModeOn => 'Modo song activado (CC 3 = 127)';

  @override
  String get midiGuideSongModeOnExpected => 'El Nord pasa al modo song.';

  @override
  String get midiGuideSongModeOff => 'Modo song desactivado (CC 3 = 0)';

  @override
  String get midiGuideSongModeOffExpected => 'El Nord sale del modo song.';

  @override
  String get midiGuideAnswerAsExpected => 'Como se esperaba';

  @override
  String get midiGuideAnswerDifferent => 'Otra cosa';

  @override
  String get midiGuideAnswerNothing => 'No pasó nada';

  @override
  String get midiTestFree => 'Envío libre';

  @override
  String get midiTestPage => 'Página';

  @override
  String get midiTestButton => 'Botón';

  @override
  String midiGuideSong(int song, int part) {
    return 'Song $song, parte $part';
  }

  @override
  String midiGuideSongExpected(int song, int part) {
    return 'El Nord muestra el song $song, parte $part.';
  }

  @override
  String get midiTestSong => 'Song';

  @override
  String get midiTestPart => 'Parte';

  @override
  String get settingsEditorCommandRow =>
      'Segunda fila de comandos en el editor';

  @override
  String get settingsEditorCommandRowHint =>
      'Botones para mover acordes y líneas, y para duplicar, eliminar y comentar líneas. Solo en tabletas y ordenadores; se aplica solo a este dispositivo.';

  @override
  String get settingsEditorTypingAids =>
      'Cerrar corchetes y secciones automáticamente';

  @override
  String get settingsEditorTypingAidsHint =>
      'En el editor ChordPro: [ añade ], Intro tras el inicio de una sección añade su final, y renombrar el inicio de una sección también renombra su final.';

  @override
  String get settingsDeveloperMode => 'Modo desarrollador';

  @override
  String get settingsDeveloperModeHint =>
      'Muestra la categoría “Desarrollo” con funciones experimentales para probar. No es necesario para el uso normal.';

  @override
  String get settingsGroupDevelopment => 'Desarrollo';

  @override
  String get settingsSectionDevelopment => 'Funciones de prueba';

  @override
  String get settingsCategoryDevelopmentHint =>
      'Experimental, solo para pruebas';

  @override
  String get settingsDevelopmentNoteTitle => 'Funciones experimentales';

  @override
  String get settingsDevelopmentNote =>
      'Estas funciones son para pruebas. Pueden cambiar, tener errores o volver a desaparecer. No están pensadas para actuaciones. Ocúltalas con “Modo desarrollador” en General.';

  @override
  String get settingsSectionMidi => 'Teclado (MIDI)';

  @override
  String get settingsCategoryMidiHint =>
      'Program changes a un teclado conectado por USB';

  @override
  String get settingsMidiEnabled => 'Program changes MIDI';

  @override
  String get settingsMidiEnabledHint =>
      'En el modo en vivo, el teclado cambia al programa guardado para cada canción.';

  @override
  String settingsMidiConnected(String name) {
    return 'Conectado a $name';
  }

  @override
  String get settingsMidiNotConnected => 'No conectado';

  @override
  String get settingsMidiOutput => 'Salida';

  @override
  String get settingsMidiOutputHint =>
      'El teclado conectado por USB. setDING se vuelve a conectar solo cuando se enchufa.';

  @override
  String get settingsMidiNoDevices =>
      'No se encontró ningún dispositivo MIDI. Conecta el teclado por USB y busca de nuevo.';

  @override
  String get settingsMidiSearch => 'Buscar de nuevo';

  @override
  String settingsMidiOutputMissing(String name) {
    return '$name (no enchufado)';
  }

  @override
  String get settingsMidiProfile => 'Perfil del dispositivo';

  @override
  String get settingsMidiProfileHint =>
      'Cómo se introducen y muestran los programas del teclado. “Genérico” usa bank select y número de programa y funciona con cualquier teclado.';

  @override
  String get midiProfileNordStage3 => 'Nord Stage 3';

  @override
  String get midiProfileGeneric => 'Genérico';

  @override
  String get settingsMidiChannel => 'Canal MIDI';

  @override
  String get settingsMidiChannelHint => 'El canal en el que recibe el teclado.';

  @override
  String get settingsMidiTakeOver => 'Adoptar programas del teclado';

  @override
  String get settingsMidiTakeOverHint =>
      'Mientras el programa del teclado está abierto en el modo en vivo, setDING muestra el sonido que eliges en el teclado y, si quieres, lo adopta en la canción. El teclado tiene que enviar bank select y program change.';

  @override
  String get settingsMidiTakeOverNordHint =>
      'Mientras el programa del teclado está abierto en el modo en vivo, setDING muestra el sonido que eliges en el Nord y, si quieres, lo adopta en la canción. En el Nord, ajusta “Program Change” a “Send” o “Send & Receive” en el menú MIDI.';

  @override
  String get settingsMidiNordHint =>
      'En el Nord Stage 3, activa la recepción de “Program Change” en su menú MIDI y ajusta aquí el canal al canal global del Nord. La numeración de los songs del Nord depende de la versión del SO del Nord (comprobado con el SO 2.54); si un song no coincide, usa el perfil “Genérico”.';

  @override
  String get midiProgramTitle => 'Programa del teclado';

  @override
  String get midiProgramHint =>
      'Se envía al teclado en el modo en vivo cuando llega esta canción.';

  @override
  String get midiProgramNone => 'Ninguno: el teclado mantiene su sonido';

  @override
  String get midiProgramChoose => 'Elegir programa';

  @override
  String get midiProgramPreviewSwitch => 'Enviar al seleccionar';

  @override
  String get midiProgramPreviewHint =>
      'Cada elección va al teclado al instante; Cancelar restaura el programa anterior.';

  @override
  String get midiProgramRemove => 'Quitar programa';

  @override
  String get midiProgramTest => 'Probar';

  @override
  String get midiProgramTestHint => 'Envía el programa al teclado una vez';

  @override
  String get midiProgramNotConnected => 'Teclado no conectado';

  @override
  String get midiProgramOff =>
      'Los program changes MIDI están desactivados en este dispositivo (ajustes: Teclado (MIDI)).';

  @override
  String midiProgramSent(String device) {
    return 'Enviado a $device';
  }

  @override
  String get midiProgramSendFailed => 'No se pudo enviar el programa';

  @override
  String get midiProgramKindProgram => 'Programa';

  @override
  String get midiProgramKindLive => 'Live memory';

  @override
  String get midiProgramKindSong => 'Song';

  @override
  String get midiProgramKindGeneric => 'Otros valores';

  @override
  String get midiProgramBank => 'Banco';

  @override
  String get midiProgramPageButton => 'Página (fila) y botón';

  @override
  String get midiProgramSongNumber => 'Song';

  @override
  String get midiProgramPreviousSong => 'Song anterior';

  @override
  String get midiProgramNextSong => 'Song siguiente';

  @override
  String get midiProgramPart => 'Parte';

  @override
  String get midiProgramSongHint =>
      'La numeración de los songs del Nord depende de la versión del SO del Nord (comprobado con el SO 2.54). Si un song no coincide, usa el perfil “Genérico” en los ajustes.';

  @override
  String get midiProgramsTitle => 'Programas del teclado';

  @override
  String midiProgramDevice(String profile) {
    return 'Este dispositivo: $profile';
  }

  @override
  String get midiProgramForOtherKeyboard => 'Programa para otro teclado';

  @override
  String midiProgramUnknownKeyboard(String id) {
    return 'Teclado desconocido ($id)';
  }

  @override
  String get midiProgramMsb => 'Bank select MSB (opcional)';

  @override
  String get midiProgramLsb => 'Bank select LSB (opcional)';

  @override
  String get midiProgramNumber => 'Programa';

  @override
  String midiProgramRange(int min, int max) {
    return '$min–$max';
  }

  @override
  String midiProgramOutOfRange(int min, int max) {
    return 'Introduce un número de $min a $max';
  }

  @override
  String midiProgramValueNord(String name) {
    return 'Programa $name';
  }

  @override
  String get midiProfileMotifXf => 'Yamaha Motif XF';

  @override
  String get settingsMidiMotifHint =>
      'En el Motif XF, en Utility → Control (F5) → MIDI (SF2): ajusta MIDI IN/OUT a USB, activa la recepción de Bank Select y Program Change, ajusta el Basic Receive Channel al canal de aquí y el Device Number a “all” o 1, y guarda con Store. setDING pone el Motif en modo voice o performance por sí mismo antes de cada programa.';

  @override
  String get midiProgramKindPerformance => 'Performance';

  @override
  String get midiProgramKindVoice => 'Voice';

  @override
  String get midiProgramGroup => 'Grupo';

  @override
  String get midiProgramMotifNumber => 'Número';

  @override
  String get midiProgramMotifHint =>
      'Como en la pantalla del Motif XF, p. ej. USR1 A01. setDING pone el Motif en modo voice o performance antes de enviar.';

  @override
  String midiProgramValueMotifVoice(String name) {
    return 'Voice $name';
  }

  @override
  String midiProgramValueMotifPerformance(String name) {
    return 'Performance $name';
  }

  @override
  String get midiTestModeMotif => 'Motif XF';

  @override
  String midiProgramShortLive(int number) {
    return 'Live $number';
  }

  @override
  String midiProgramShortSong(int song, int part) {
    return 'S$song:$part';
  }

  @override
  String midiProgramShortPerformance(String name) {
    return 'P $name';
  }

  @override
  String midiProgramShortGeneric(int program, String msb, String lsb) {
    return '$program ($msb/$lsb)';
  }

  @override
  String midiProgramValueLive(int number) {
    return 'Live memory $number';
  }

  @override
  String midiProgramValueSong(int song, int part) {
    return 'Song $song, parte $part';
  }

  @override
  String midiProgramValueGeneric(int program) {
    return 'Programa $program';
  }

  @override
  String midiProgramValueMsb(int value) {
    return 'MSB $value';
  }

  @override
  String midiProgramValueLsb(int value) {
    return 'LSB $value';
  }

  @override
  String get trash => 'Papelera';

  @override
  String trashWithCount(int count) {
    return 'Papelera ($count)';
  }

  @override
  String get trashSongsTitle => 'Canciones eliminadas';

  @override
  String get trashSetsTitle => 'Sets eliminados';

  @override
  String trashEmpty(int days) {
    return 'La papelera está vacía. Las canciones y los sets eliminados se pueden restaurar aquí durante $days días.';
  }

  @override
  String trashHint(int days) {
    return 'Las canciones y los sets eliminados se pueden restaurar durante $days días. Después se eliminan definitivamente.';
  }

  @override
  String trashDeletedOn(String date) {
    return 'eliminado el $date';
  }

  @override
  String trashDaysLeft(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'quedan $days días',
      one: 'queda 1 día',
      zero: 'último día',
    );
    return '$_temp0';
  }

  @override
  String get trashRestore => 'Restaurar';

  @override
  String trashRestored(String title) {
    return '\"$title\" restaurado';
  }

  @override
  String get trashGroupToday => 'Hoy';

  @override
  String get trashGroupWeek => 'Esta semana';

  @override
  String get trashGroupOlder => 'Más antiguos';

  @override
  String trashMenu(String title) {
    return 'Acciones para \"$title\"';
  }

  @override
  String get trashPurge => 'Eliminar definitivamente';

  @override
  String get trashPurgeTitle => '¿Eliminar definitivamente?';

  @override
  String trashPurgeOne(String title) {
    return '\"$title\" se eliminará definitivamente. No se puede deshacer.';
  }

  @override
  String trashPurgeMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos se eliminarán',
      one: '1 elemento se eliminará',
    );
    return '$_temp0 definitivamente. No se puede deshacer.';
  }

  @override
  String get trashEmptyAction => 'Vaciar papelera';

  @override
  String get trashEmptyTitle => '¿Vaciar la papelera?';

  @override
  String trashPurged(String title) {
    return '\"$title\" eliminado definitivamente';
  }

  @override
  String trashPurgedMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos eliminados',
      one: '1 elemento eliminado',
    );
    return '$_temp0 definitivamente';
  }

  @override
  String trashRestoredMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos restaurados',
      one: '1 elemento restaurado',
    );
    return '$_temp0';
  }

  @override
  String get backupExport => 'Hacer copia de la biblioteca';

  @override
  String get backupSyncing => 'Sincronizando con el servidor …';

  @override
  String get backupCollecting => 'Creando la copia de seguridad …';

  @override
  String get backupSaved => 'Copia de seguridad guardada.';

  @override
  String get backupFailedTitle => 'Copia de seguridad no posible';

  @override
  String get backupSyncDeferred =>
      'El modo en vivo está abierto. Ciérralo e inténtalo de nuevo.';

  @override
  String get backupSyncFailed =>
      'La sincronización con el servidor falló. La copia de seguridad de una organización necesita una conexión que funcione, para que lo contenga todo. Inténtalo de nuevo cuando tengas conexión.';

  @override
  String get backupPendingChanges =>
      'Hay cambios de este dispositivo que aún no han llegado al servidor. Espera la sincronización e inténtalo de nuevo.';

  @override
  String get backupConflicts =>
      'Algunas canciones tienen un conflicto de sincronización. Resuelve primero los conflictos.';

  @override
  String get backupMissingFiles =>
      'Aún no se han descargado todos los adjuntos. Espera a la descarga e inténtalo de nuevo.';

  @override
  String backupFileMissing(String name, String song) {
    return 'No se pudo cargar el adjunto \"$name\" de \"$song\".';
  }

  @override
  String get backupInvalid =>
      'Este archivo no es una copia de seguridad de setDING.';

  @override
  String get archiveTooLarge =>
      'Este archivo contiene demasiados archivos o archivos demasiado grandes y no se importa.';

  @override
  String get backupNewer =>
      'Esta copia de seguridad se hizo con una versión más reciente de setDING. Actualiza la app para importarla.';

  @override
  String get backupImportTitle => 'Importar copia de seguridad';

  @override
  String backupImportSummary(String library, int songs, int sets) {
    String _temp0 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songs canciones',
      one: '1 canción',
    );
    String _temp1 = intl.Intl.pluralLogic(
      sets,
      locale: localeName,
      other: '$sets sets',
      one: '1 set',
    );
    return 'Copia de seguridad de \"$library\": $_temp0, $_temp1.';
  }

  @override
  String get backupImportCopyHint =>
      'Todo se importa como copia en la biblioteca actual. No se cambia nada existente.';

  @override
  String backupImportIdentical(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones ya están',
      one: '1 canción ya está',
    );
    return '$_temp0 aquí con el mismo texto y se usarán tal cual.';
  }

  @override
  String backupImportDiffering(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones existen',
      one: '1 canción existe',
    );
    return '$_temp0 aquí con un texto distinto:';
  }

  @override
  String get backupKeepExisting => 'Mantener las canciones existentes';

  @override
  String get backupAddAll => 'Importar como canciones adicionales';

  @override
  String get backupImportSetsTo => 'Los sets van a:';

  @override
  String backupBandSets(String band, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sets',
      one: '1 set',
    );
    return '$band ($_temp0)';
  }

  @override
  String get backupSkipSets => 'No importar';

  @override
  String get backupImportStart => 'Importar';

  @override
  String get backupImportDone => 'Copia de seguridad importada';

  @override
  String backupResultSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones importadas',
      one: '1 canción importada',
    );
    return '$_temp0';
  }

  @override
  String backupResultIdentical(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones ya estaban aquí',
      one: '1 canción ya estaba aquí',
    );
    return '$_temp0';
  }

  @override
  String backupResultKept(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones existentes mantenidas',
      one: '1 canción existente mantenida',
    );
    return '$_temp0';
  }

  @override
  String backupResultSets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sets importados',
      one: '1 set importado',
      zero: 'Ningún set importado',
    );
    return '$_temp0';
  }

  @override
  String backupResultFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count adjuntos',
      one: '1 adjunto',
    );
    return '$_temp0';
  }

  @override
  String backupResultAdditional(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Estas canciones ahora existen dos veces. Compáralas con las existentes y elimina las que no necesites:',
      one: 'Esta canción ahora existe dos veces. Compárala con la existente y elimina la que no necesites:',
    );
    return '$_temp0';
  }

  @override
  String get bandDelete => 'Eliminar banda';

  @override
  String bandDeleteTitle(String band) {
    return '¿Eliminar $band?';
  }

  @override
  String bandDeleteMessage(int days) {
    return 'Sus sets, arreglos de banda y membresías se eliminan con ella, y sus invitaciones abiertas se revocan. Las canciones se quedan en la biblioteca de la organización. Los admins de la organización pueden restaurar la banda desde la papelera durante $days días. Para guardar una copia fuera de setDING, haz primero una copia de la biblioteca.';
  }

  @override
  String bandDeleteSets(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sets',
      one: '1 set',
      zero: 'ningún set',
    );
    return '$_temp0';
  }

  @override
  String bandDeleteMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count miembros',
      one: '1 miembro',
      zero: 'ningún miembro',
    );
    return '$_temp0';
  }

  @override
  String bandDeleteInvites(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count invitaciones abiertas',
      one: '1 invitación abierta',
      zero: 'ninguna invitación abierta',
    );
    return '$_temp0';
  }

  @override
  String get bandDeleteLastBand =>
      'Esta es la última banda de la organización. La organización y su biblioteca de canciones se mantienen.';

  @override
  String bandDeleteConfirmName(String band) {
    return 'Escribe \"$band\" para confirmar';
  }

  @override
  String bandDeleted(String band) {
    return '$band eliminada';
  }

  @override
  String get trashBandsTitle => 'Bandas eliminadas';

  @override
  String trashBandsEmpty(int days) {
    return 'No hay bandas eliminadas. Las bandas eliminadas se pueden restaurar aquí durante $days días.';
  }

  @override
  String trashBandsHint(int days) {
    return 'Las bandas eliminadas se pueden restaurar con sus sets, arreglos y miembros durante $days días. Después se eliminan definitivamente.';
  }

  @override
  String bandsGone(int count, String names) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$names ya no están disponibles para ti: las bandas se eliminaron o ya no eres miembro.',
      one:
          '$names ya no está disponible para ti: la banda se eliminó o ya no eres miembro.',
    );
    return '$_temp0';
  }

  @override
  String get backupAll => 'Hacer copia de todo';

  @override
  String get backupAllName => 'todo';

  @override
  String get backupAllHint =>
      'Tus bibliotecas con canciones, sets y adjuntos, tus ajustes personales y notas, y tu configuración, en un solo archivo.';

  @override
  String get backupNever =>
      'Aún no hay copia de seguridad en este dispositivo.';

  @override
  String backupLast(String date) {
    return 'Última copia de seguridad: $date';
  }

  @override
  String get backupRestore => 'Restaurar copia de seguridad';

  @override
  String get backupRestoreHint =>
      'Importa un archivo de copia de seguridad como copia, o reemplaza la biblioteca “En este dispositivo” por su copia de seguridad.';

  @override
  String get backupRestoreTitle => 'Restaurar copia de seguridad';

  @override
  String backupLibraryTo(String library, int songs, int sets) {
    String _temp0 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songs canciones',
      one: '1 canción',
    );
    String _temp1 = intl.Intl.pluralLogic(
      sets,
      locale: localeName,
      other: '$sets sets',
      one: '1 set',
    );
    return '\"$library\" ($_temp0, $_temp1) en';
  }

  @override
  String get backupImportDifferingAll =>
      'Canciones que existen aquí con un texto distinto:';

  @override
  String get backupRestorePersonal =>
      'Restaurar mis ajustes personales y notas';

  @override
  String backupPersonalOf(String library, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return '$library: $_temp0';
  }

  @override
  String get backupRestoreSettings => 'Restaurar mi configuración';

  @override
  String get backupRestoreSettingsHint =>
      'Reemplaza tu configuración actual por la de la copia de seguridad.';

  @override
  String get backupRestoreStart => 'Restaurar';

  @override
  String get backupRestoreDone => 'Copia de seguridad restaurada';

  @override
  String backupResultPersonal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Ajustes personales y notas de $_temp0 restaurados';
  }

  @override
  String get backupResultSettings => 'Configuración restaurada';

  @override
  String backupReminder(int days) {
    return 'Tu biblioteca en este dispositivo no tiene copia de seguridad desde hace $days días.';
  }

  @override
  String get backupReminderAction => 'Hacer copia';

  @override
  String get orgClose => 'Cerrar organización';

  @override
  String orgCloseTitle(String org) {
    return '¿Cerrar $org?';
  }

  @override
  String orgCloseMessage(int days) {
    return 'Se quitan sus bandas, sets, canciones y adjuntos y los ajustes personales de todos para sus canciones, y se revocan sus invitaciones. Los miembros se enteran en su próxima sincronización. Sus admins pueden restaurarla desde la papelera durante $days días; después todo se elimina definitivamente.';
  }

  @override
  String orgCloseBands(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bandas',
      one: '1 banda',
      zero: 'ninguna banda',
    );
    return '$_temp0';
  }

  @override
  String orgCloseSongs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
      zero: 'ninguna canción',
    );
    return '$_temp0';
  }

  @override
  String orgClosePeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count personas',
      one: '1 persona',
    );
    return '$_temp0';
  }

  @override
  String get orgCloseBackup => 'Hacer copia primero';

  @override
  String orgClosed(String org) {
    return '$org cerrada';
  }

  @override
  String get orgsClosedTitle => 'Organizaciones cerradas';

  @override
  String orgsClosedEmpty(int days) {
    return 'No hay organizaciones cerradas. Sus admins pueden restaurar aquí las organizaciones cerradas durante $days días.';
  }

  @override
  String orgsClosedHint(int days) {
    return 'Las organizaciones cerradas se pueden restaurar con todo su contenido durante $days días. Después se eliminan definitivamente.';
  }

  @override
  String orgClosedOn(String date) {
    return 'cerrada el $date';
  }

  @override
  String orgClosedBy(String name) {
    return 'por $name';
  }

  @override
  String orgClosedNotice(String org, String name, int days) {
    return '$name cerró $org. Sus admins pueden restaurarla durante $days días.';
  }

  @override
  String orgClosedNoticeAnonymous(String org, int days) {
    return '$org se cerró. Sus admins pueden restaurarla durante $days días.';
  }

  @override
  String get navOverview => 'Resumen';

  @override
  String get overviewNextSet => 'Próximo set';

  @override
  String get overviewLastEditedSet => 'Último set editado';

  @override
  String overviewSongCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
      zero: 'Ninguna canción',
    );
    return '$_temp0';
  }

  @override
  String get overviewStartLive => 'Empezar en vivo';

  @override
  String get overviewOpenSet => 'Abrir set';

  @override
  String get overviewTodo => 'Pendiente';

  @override
  String overviewTodoProblems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones con problemas de ChordPro',
      one: '1 canción con problemas de ChordPro',
    );
    return '$_temp0';
  }

  @override
  String overviewTodoConflicts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones con conflictos de sincronización',
      one: '1 canción con un conflicto de sincronización',
    );
    return '$_temp0';
  }

  @override
  String overviewTodoSheetMusicOnly(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones solo con partitura (PDF)',
      one: '1 canción solo con partitura (PDF)',
    );
    return '$_temp0';
  }

  @override
  String get attentionProblems => 'Problemas de ChordPro';

  @override
  String get attentionConflicts => 'Conflictos de sincronización';

  @override
  String get attentionSheetMusicOnly => 'Solo partitura';

  @override
  String chordProConversionsTooltip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Convertir $count partes del ChordPro',
      one: 'Convertir 1 parte del ChordPro',
    );
    return '$_temp0';
  }

  @override
  String overviewTodoConversions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones con posibles conversiones',
      one: '1 canción con posibles conversiones',
    );
    return '$_temp0';
  }

  @override
  String get attentionConversions => 'Convertibles';

  @override
  String get convertAllSongs => 'Convertir todas';

  @override
  String get convertAllSongsTitle => '¿Convertir todas las canciones?';

  @override
  String convertAllSongsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Las $count canciones se convierten',
      one: 'La canción se convierte',
    );
    return '$_temp0 para todos: directivas CCLI y etiquetas de sección como recomienda la especificación ChordPro, barras de compás CCLI como cuadrículas, pie CCLI quitado.';
  }

  @override
  String songsConverted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones convertidas',
      one: '1 canción convertida',
    );
    return '$_temp0';
  }

  @override
  String songConverted(String title) {
    return '“$title” convertida';
  }

  @override
  String get songsFilterEmpty => 'No quedan canciones en este filtro.';

  @override
  String songsShown(int shown, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$total canciones',
      one: '1 canción',
    );
    return '$shown de $_temp0';
  }

  @override
  String get playHistory => 'Tocada';

  @override
  String playHistoryOf(String band) {
    return 'Tocada por $band';
  }

  @override
  String playHistoryNone(String band) {
    return '$band aún no ha tocado esta canción en un set pasado.';
  }

  @override
  String get playHistoryTotal => 'en total';

  @override
  String get playHistoryLastYear => 'últimos 12 meses';

  @override
  String get playHistoryLast => 'última vez';

  @override
  String playHistoryFirst(String date) {
    return 'Primera vez el $date';
  }

  @override
  String playHistoryShowAll(int count) {
    return 'Mostrar las $count';
  }

  @override
  String playHistoryDiffers(String key) {
    return 'Resaltado: una tonalidad distinta de la de hoy ($key)';
  }

  @override
  String get playHistoryApproximate =>
      '≈ derivado del arreglo de hoy: el set no tiene valores guardados';

  @override
  String keyHistoryLast(String key, String date) {
    return 'Última vez en $key el $date';
  }

  @override
  String keyHistoryMostly(String key, int count, int total) {
    return 'sobre todo en $key ($count de $total)';
  }

  @override
  String songLastPlayed(String date) {
    return 'Tocada por última vez el $date';
  }

  @override
  String get songNeverPlayed => 'Nunca tocada';

  @override
  String get overviewRecentChanges => 'Cambios recientes';

  @override
  String get overviewShowAll => 'Mostrar todo';

  @override
  String get overviewMoreSets => 'Más sets';

  @override
  String get overviewNewestSongs => 'Canciones más recientes';

  @override
  String get recentChangesEmpty =>
      'Ningún cambio de otros en los últimos 30 días.';

  @override
  String get changeSongAdded => 'Nueva canción';

  @override
  String get changeNewSet => 'Nuevo set';

  @override
  String get changeSongText => 'Texto cambiado';

  @override
  String get changeSongAttachment => 'Adjunto cambiado';

  @override
  String get changeSongTextAndAttachment => 'Texto y adjunto cambiados';

  @override
  String changeSetAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones añadidas',
      one: '1 canción añadida',
    );
    return '$_temp0';
  }

  @override
  String changeSetRemoved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones quitadas',
      one: '1 canción quitada',
    );
    return '$_temp0';
  }

  @override
  String changeSetAlsoRemoved(int count) {
    return '$count quitadas';
  }

  @override
  String changeSetSequence(String songs) {
    return 'secuencia de $songs cambiada';
  }

  @override
  String changeQuoted(String title) {
    return '\"$title\"';
  }

  @override
  String changeBy(String name) {
    return 'por $name';
  }

  @override
  String otherBandGigTooltip(String band, String set, String date) {
    return '$band: $set el $date';
  }

  @override
  String get otherBandSets => 'Sets de otras bandas';

  @override
  String get otherBandSetsEmpty =>
      'Las otras bandas de la organización no tienen sets de los últimos 12 meses ni sets previstos.';

  @override
  String get otherBandSetsAllBands => 'Todas las bandas';

  @override
  String otherBandSetReadOnly(String band) {
    return 'Solo lectura: un set de $band';
  }

  @override
  String get otherBandSetCopy => 'Copiar como set nuevo';

  @override
  String get otherBandSetCopyTo => 'Copiar a';

  @override
  String otherBandSetCopied(String band) {
    return 'Copiado como set nuevo en $band. Fija su fecha y su formación.';
  }

  @override
  String get otherBandSetGone => 'Este set ya no está disponible.';

  @override
  String get repertoire => 'Repertorio';

  @override
  String repertoireOf(String band) {
    return 'Repertorio de $band';
  }

  @override
  String get repertoireScope => 'Elegir una banda o la organización';

  @override
  String get repertoireAllBands => 'Toda la organización';

  @override
  String get repertoirePeriod => 'Período';

  @override
  String get repertoirePeriodChoose => 'Elegir período…';

  @override
  String get repertoireLeastPlayed => 'Menos tocadas';

  @override
  String get repertoireEmptyOrg =>
      'Ninguna banda de la organización ha tocado canciones en sets pasados todavía.';

  @override
  String get repertoireNeverPlayedOrgHint =>
      'Canciones de la biblioteca que no estuvieron en ningún set pasado de ninguna banda';

  @override
  String get repertoireLastYear => '12 meses';

  @override
  String get repertoireAllTime => 'Desde siempre';

  @override
  String get repertoireMostPlayed => 'Más tocadas';

  @override
  String get repertoireStale => 'Sin tocar desde hace tiempo';

  @override
  String repertoireStaleHint(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: 'Tocada por última vez hace más de $months meses',
      one: 'Tocada por última vez hace más de un mes',
    );
    return '$_temp0';
  }

  @override
  String get playedFilter => 'Tocadas';

  @override
  String get playedAll => 'Todas';

  @override
  String get filterByPlayed => 'Filtrar por interpretaciones de la banda';

  @override
  String get repertoireNeverPlayed => 'Nunca tocadas';

  @override
  String get repertoireNeverPlayedHint =>
      'Canciones de la biblioteca que no estuvieron en ningún set pasado de la banda';

  @override
  String get repertoireNone => 'Ninguna';

  @override
  String get repertoireEmpty =>
      'La banda aún no ha tocado canciones en sets pasados.';

  @override
  String repertoirePlays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count veces',
      one: 'una vez',
    );
    return '$_temp0';
  }

  @override
  String get repertoireThreshold =>
      '¿Cuándo cuenta una canción como sin tocar desde hace tiempo?';

  @override
  String repertoireMonths(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: 'Tras $months meses',
      one: 'Tras 1 mes',
    );
    return '$_temp0';
  }

  @override
  String repertoireDefault(int months) {
    return 'Por defecto: tras $months meses';
  }

  @override
  String get sortByLastPlayed => 'Última vez tocada';

  @override
  String get playHistoryOtherBands => 'Otras bandas';

  @override
  String playHistoryFetched(String date) {
    return 'A fecha de $date';
  }

  @override
  String get libraryUsage => 'Uso de la biblioteca';

  @override
  String libraryUsageSummary(int count, int total) {
    return 'Ninguna banda toca $count de $total canciones';
  }

  @override
  String get libraryUsageHint =>
      'Canciones que no estuvieron en ningún set pasado de ninguna banda de la organización. Mueve a la papelera lo que ninguna banda necesite ya.';

  @override
  String get libraryUsageNotLoaded =>
      'Aún no cargado: sincroniza una vez con conexión al servidor.';

  @override
  String get libraryUsageAllPlayed =>
      'Todas las canciones de la biblioteca han sido tocadas por alguna banda.';

  @override
  String syncHintSongChanged(String title, String name) {
    return '$name cambió \"$title\".';
  }

  @override
  String syncHintSongDeleted(String title, String name) {
    return '$name eliminó \"$title\".';
  }

  @override
  String syncHintSetChanged(String title, String name) {
    return '$name cambió el set \"$title\".';
  }

  @override
  String syncHintSetDeleted(String title, String name) {
    return '$name eliminó el set \"$title\".';
  }

  @override
  String syncHintSongChangedAnonymous(String title) {
    return 'Otra persona cambió \"$title\".';
  }

  @override
  String syncHintSongDeletedAnonymous(String title) {
    return 'Otra persona eliminó \"$title\".';
  }

  @override
  String syncHintSetChangedAnonymous(String title) {
    return 'Otra persona cambió el set \"$title\".';
  }

  @override
  String syncHintSetDeletedAnonymous(String title) {
    return 'Otra persona eliminó el set \"$title\".';
  }

  @override
  String syncHintAfterLive(String changes) {
    return 'Mientras tocabas en vivo: $changes.';
  }

  @override
  String syncHintSongsChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones cambiadas',
      one: '1 canción cambiada',
    );
    return '$_temp0';
  }

  @override
  String syncHintSongsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones eliminadas',
      one: '1 canción eliminada',
    );
    return '$_temp0';
  }

  @override
  String syncHintSetsChanged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sets cambiados',
      one: '1 set cambiado',
    );
    return '$_temp0';
  }

  @override
  String syncHintSetsDeleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sets eliminados',
      one: '1 set eliminado',
    );
    return '$_temp0';
  }

  @override
  String get syncHintShowChanges => 'Mostrar';

  @override
  String get setExportTitle => 'Exportar set';

  @override
  String get setExportHint =>
      'El ZIP contiene los archivos ChordPro de las canciones y una descripción con la que setDING vuelve a importar el set como set.';

  @override
  String get setArchiveArrangements =>
      'Arreglos de la banda para las canciones (tonalidad, secuencia, tempo)';

  @override
  String get setArchiveSetSettings =>
      'Tonalidad y secuencia de las canciones en este set';

  @override
  String get setArchiveAttachments => 'Adjuntos (PDF, imágenes)';

  @override
  String get setArchivePersonal => 'Mis ajustes personales y notas';

  @override
  String get setArchivePersonalHint =>
      'Déjalo desactivado si pasas el archivo a otros.';

  @override
  String get setExportStart => 'Exportar';

  @override
  String get exportMenu => 'Exportar …';

  @override
  String get exportFormat => 'Formato';

  @override
  String get exportFormatChordPro => 'Archivo ChordPro';

  @override
  String get exportFormatChordProHint =>
      'Para otras apps, sin adjuntos ni arreglos';

  @override
  String get exportFormatSetListPdf => 'Setlist en PDF';

  @override
  String get exportFormatSetListPdfHint => 'Para imprimir';

  @override
  String get exportFormatArchive => 'Archivo setDING (ZIP)';

  @override
  String get exportFormatArchiveHint =>
      'Para importar en setDING, con adjuntos y arreglos si quieres';

  @override
  String get songExportHintChordPro =>
      'El archivo ChordPro contiene la letra y los acordes de la canción y se abre en cualquier app que conozca ChordPro.';

  @override
  String get setExportHintPdf =>
      'El setlist muestra cada canción con su tonalidad, tempo y secuencia, para imprimirlo para el escenario.';

  @override
  String get setImport => 'Importar set';

  @override
  String get setImportFromFile => 'Importar desde archivo …';

  @override
  String get setImportTitle => 'Importar set';

  @override
  String get setImportBand => 'Banda';

  @override
  String get setImportNoBand =>
      'En esta biblioteca no hay ninguna banda cuyos sets puedas gestionar.';

  @override
  String setImportExisting(String name) {
    return 'La banda ya tiene este set como \"$name\".';
  }

  @override
  String get setImportReplace => 'Reemplazarlo';

  @override
  String get setImportCopy => 'Añadir como copia';

  @override
  String setImportOverwriteArrangements(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'Sobrescribir los arreglos de la banda de $_temp0';
  }

  @override
  String get setImportDone => 'Set importado';

  @override
  String get setImportReplaced => 'El set existente se reemplazó.';

  @override
  String setImportResultArrangements(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count arreglos de banda guardados',
      one: '1 arreglo de banda guardado',
    );
    return '$_temp0';
  }

  @override
  String get setImportResultMissing =>
      'No están en la biblioteca, se muestran como elementos de texto en el set:';

  @override
  String get setImportOpen => 'Abrir set';

  @override
  String setImportMissingNote(String title) {
    return 'Falta: $title';
  }

  @override
  String get setArchiveInvalid => 'Este archivo no es un set exportado.';

  @override
  String get setArchiveNewer =>
      'Este set se exportó con una versión más reciente de setDING. Actualiza la app para importarlo.';

  @override
  String setImportFrom(String band, int songs) {
    String _temp0 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songs canciones',
      one: '1 canción',
      zero: 'ninguna canción',
    );
    return 'de $band · $_temp0';
  }

  @override
  String get setImportHeadingTarget => 'Destino';

  @override
  String get setImportHeadingExisting => 'Set ya existente';

  @override
  String get setImportHeadingSongs => 'Canciones';

  @override
  String get setImportHeadingInclude => 'Incluir';

  @override
  String get setExportHeadingInclude => 'Incluir en el archivo';

  @override
  String setImportNewName(String name) {
    return 'Se añadirá como \"$name\".';
  }

  @override
  String setImportSongsHere(int count) {
    return '$count ya aquí con el mismo texto';
  }

  @override
  String setImportSongsNew(int count) {
    return '$count nuevas, añadidas a la biblioteca';
  }

  @override
  String setImportSongsDiffering(int count) {
    return '$count aquí con un texto distinto';
  }

  @override
  String setImportSongsMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'las muestra',
      one: 'la muestra',
    );
    return '$count no están en la biblioteca: no puedes añadir canciones, así que el set $_temp0 como texto';
  }

  @override
  String get setImportKeep => 'Mantener existentes';

  @override
  String get setImportAddAll => 'Importar también';

  @override
  String setImportCopyName(String name) {
    return '$name (copia)';
  }

  @override
  String setImportCopyNameNumbered(String name, int number) {
    return '$name (copia $number)';
  }

  @override
  String get keyboardShortcuts => 'Atajos de teclado';

  @override
  String get shortcutsEverywhere => 'En todas partes';

  @override
  String get shortcutsSong => 'Canción';

  @override
  String get shortcutsSet => 'Set';

  @override
  String get shortcutsSongList => 'Lista de canciones';

  @override
  String get shortcutsLive => 'Modo en vivo';

  @override
  String get shortcutBack => 'Atrás';

  @override
  String get shortcutHelp => 'Mostrar los atajos de teclado';

  @override
  String get shortcutEditSong => 'Editar la canción';

  @override
  String get shortcutEditSet => 'Editar el set';

  @override
  String get shortcutLive => 'Iniciar el modo en vivo';

  @override
  String get shortcutTranspose => 'Transponer arriba / abajo';

  @override
  String get shortcutPreviousNextSong => 'Canción anterior / siguiente del set';

  @override
  String get shortcutSearch => 'Buscar canciones';

  @override
  String get shortcutNextPage => 'Página siguiente';

  @override
  String get shortcutPreviousPage => 'Página anterior';

  @override
  String get shortcutBeat => 'Iniciar / detener el pulso';

  @override
  String get shortcutKeyPageDown => 'Av Pág';

  @override
  String get shortcutKeyPageUp => 'Re Pág';

  @override
  String get shortcutKeySpace => 'Espacio';

  @override
  String get shortcutCloseSelection => 'Cerrar la selección';

  @override
  String get settingsHeadingLanguageTheme => 'Idioma y tema';

  @override
  String get settingsHeadingEditor => 'Editor';

  @override
  String get settingsHeadingAdvanced => 'Avanzado';

  @override
  String get settingsHeadingChords => 'Acordes';

  @override
  String get settingsHeadingContent => 'Contenido';

  @override
  String get settingsHeadingSetNotes => 'Set y notas';

  @override
  String get settingsHeadingInstrument => 'Instrumento y voz';

  @override
  String get settingsHeadingScreen => 'Pantalla';

  @override
  String get settingsHeadingControls => 'Controles';

  @override
  String get settingsHeadingClick => 'Clic en este dispositivo';

  @override
  String get settingsHeadingBackup => 'Copia de seguridad';

  @override
  String get settingsHeadingThisDevice => 'Este dispositivo';

  @override
  String get settingsHeadingHelp => 'Ayuda e información';

  @override
  String get settingsHeadingConnection => 'Conexión';

  @override
  String get settingsHeadingKeyboard => 'Teclado';

  @override
  String get settingsHeadingStyle => 'Estilo';

  @override
  String get settingsHeadingPrototypes => 'Prototipos';

  @override
  String songExportTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Exportar $count canciones',
      one: 'Exportar canción',
    );
    return '$_temp0';
  }

  @override
  String get songExportHint =>
      'El ZIP contiene los archivos ChordPro y una descripción con la que setDING vuelve a importar las canciones, más lo que elijas abajo.';

  @override
  String songExportArrangements(String band) {
    return 'Arreglos de \"$band\" (tonalidad, secuencia, tempo)';
  }

  @override
  String get songImportTitle => 'Importar canciones';

  @override
  String songImportFrom(String library, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones',
      one: '1 canción',
    );
    return 'de $library · $_temp0';
  }

  @override
  String songImportLibrary(String name) {
    return 'En la biblioteca \"$name\"';
  }

  @override
  String get songImportArrangementsBand => 'Banda para los arreglos';

  @override
  String get songImportNoBand =>
      'En esta biblioteca no hay ninguna banda cuyos arreglos puedas cambiar.';

  @override
  String get songImportDone => 'Canciones importadas';

  @override
  String get songArchiveNewer =>
      'Estas canciones se exportaron con una versión más reciente de setDING. Actualiza la app para importarlas.';

  @override
  String archiveImportAttachmentsAdded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count adjuntos añadidos',
      one: '1 adjunto añadido',
    );
    return '$_temp0 a canciones que ya están aquí';
  }

  @override
  String archiveResultCompleted(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count adjuntos añadidos',
      one: '1 adjunto añadido',
    );
    return '$_temp0 a canciones existentes';
  }

  @override
  String songLanguageName(String language) {
    String _temp0 = intl.Intl.selectLogic(language, {
      'de': 'Alemán',
      'gsw': 'Alemán suizo',
      'en': 'Inglés',
      'fr': 'Francés',
      'it': 'Italiano',
      'es': 'Español',
      'pt': 'Portugués',
      'nl': 'Neerlandés',
      'other': 'Otro',
    });
    return '$_temp0';
  }

  @override
  String songLanguageShort(String language) {
    String _temp0 = intl.Intl.selectLogic(language, {
      'de': 'DE',
      'gsw': 'CH',
      'en': 'EN',
      'fr': 'FR',
      'it': 'IT',
      'es': 'ES',
      'pt': 'PT',
      'nl': 'NL',
      'other': '–',
    });
    return '$_temp0';
  }

  @override
  String get songLanguage => 'Idioma';

  @override
  String get songLanguageMenu => 'Idioma …';

  @override
  String get allLanguages => 'Todos los idiomas';

  @override
  String get noLanguage => 'Sin idioma';

  @override
  String get filterByLanguage => 'Filtrar por idioma';

  @override
  String songLanguageAutomatic(String language) {
    return 'Automático: $language';
  }

  @override
  String get songLanguageNotDetected => 'Automático (no detectado)';

  @override
  String get songLanguageAutomaticHint =>
      'Detectado a partir de la letra; una elección manual siempre tiene prioridad.';

  @override
  String songLanguageDetectedTooltip(String language) {
    return '$language (detectado a partir de la letra)';
  }

  @override
  String songLanguageByHandTooltip(String language) {
    return '$language (elegido a mano)';
  }

  @override
  String get languageVersions => 'Versiones';

  @override
  String get linkLanguageVersion => 'Versiones …';

  @override
  String get unlinkLanguageVersion => 'Quitar de las versiones';

  @override
  String get createVersion => 'Crear versión …';

  @override
  String createVersionTitle(String title) {
    return 'Nueva versión de $title';
  }

  @override
  String get languageVersionPickerEmpty =>
      'No hay más canciones que puedas vincular';

  @override
  String languageVersionsOf(String title) {
    return 'Versiones de $title';
  }

  @override
  String languageVersionsChosen(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Versiones vinculadas ($count)',
      zero: 'Versiones vinculadas',
    );
    return '$_temp0';
  }

  @override
  String get languageVersionsChosenEmpty =>
      'Aún no hay otras versiones. Elige canciones de la biblioteca.';

  @override
  String get languageVersionsSaved => 'Versiones guardadas';

  @override
  String languageVersionsNotAllowed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count canciones no se vincularon: no puedes cambiar sus otras versiones.',
      one: 'Una canción no se vinculó: no puedes cambiar sus otras versiones.',
    );
    return '$_temp0';
  }

  @override
  String get languageVersionUnlinked => 'Quitada de las versiones';

  @override
  String otherLanguageVersionsTooltip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Otras $count versiones',
      one: 'Otra versión',
    );
    return '$_temp0';
  }

  @override
  String get switchLanguageVersion => 'Cambiar de versión …';

  @override
  String switchedLanguageVersion(String version) {
    return 'Cambiado a: $version';
  }

  @override
  String switchedLanguageVersionKey(
    String version,
    String newKey,
    String oldKey,
  ) {
    return 'Cambiado a: $version, en $newKey en lugar de $oldKey en este set';
  }

  @override
  String get switchedLanguageVersionSequence =>
      'La secuencia propia del set no encaja con la nueva versión y se quitó.';

  @override
  String languageVersionInSet(String title, String key) {
    return '$title · en $key en este set';
  }

  @override
  String get switchLanguageVersionTitle => 'Cambiar de versión';

  @override
  String get versionLabel => 'Etiqueta';

  @override
  String versionLabelOf(String title) {
    return 'Etiqueta para $title';
  }

  @override
  String get versionLabelField => 'Etiqueta (opcional)';

  @override
  String get versionLabelSet => 'Etiqueta …';

  @override
  String get versionThisSong => 'Esta canción';

  @override
  String get versionLabelAcoustic => 'Acústica';

  @override
  String get versionLabelShort => 'Corta';

  @override
  String get versionLabelSimplified => 'Simplificada';

  @override
  String get versionLabelLive => 'En directo';

  @override
  String versionLabelTooltip(String label) {
    return 'Etiqueta: $label';
  }

  @override
  String adjustmentOfferOne(String version, String what) {
    return 'Tus ajustes en “$version”: $what. ¿Usarlos también para esta versión?';
  }

  @override
  String get adjustmentOfferMany =>
      'Otras versiones de idioma tienen tus ajustes. ¿Usarlos también para esta versión?';

  @override
  String get adjustmentKindTranspose => 'tonalidad';

  @override
  String get adjustmentKindCapo => 'cejilla';

  @override
  String get adjustmentKindMidi => 'programa del teclado';

  @override
  String get adjustmentKindClick => 'clic';

  @override
  String get adjustmentOfferCopy => 'Usarlos';

  @override
  String get adjustmentOfferDismiss => 'No, gracias';

  @override
  String get adjustmentOfferPick => 'Usar los ajustes de';

  @override
  String adjustmentsCopied(String version) {
    return 'Ajustes de “$version” usados';
  }

  @override
  String get autoBackup => 'Copia de seguridad automática';

  @override
  String get autoBackupSwitch => 'Hacer copia automáticamente';

  @override
  String get autoBackupHint =>
      'Guarda la biblioteca “En este dispositivo” en una carpeta que elijas, como mucho una vez al día tras cambios. Usa una carpeta de tu almacenamiento en la nube para tenerla a salvo si pierdes el dispositivo.';

  @override
  String get autoBackupFolder => 'Carpeta';

  @override
  String get autoBackupFolderNone => 'Ninguna carpeta elegida';

  @override
  String get autoBackupChooseFolder => 'Elegir carpeta';

  @override
  String get autoBackupDevice => 'Nombre del dispositivo';

  @override
  String get autoBackupDeviceHint =>
      'Forma parte de los nombres de archivo, para que varios dispositivos puedan usar la misma carpeta.';

  @override
  String get autoBackupDeviceTitle => 'Nombre del dispositivo para las copias';

  @override
  String get autoBackupKeep => 'Copias conservadas';

  @override
  String get autoBackupKeepHint =>
      'Las copias automáticas más antiguas de este dispositivo se eliminan de la carpeta.';

  @override
  String get autoBackupNow => 'Hacer copia en la carpeta ahora';

  @override
  String get autoBackupRunning => 'Haciendo copia …';

  @override
  String get autoBackupNever => 'Aún no hay copia automática.';

  @override
  String autoBackupLast(String date) {
    return 'Última copia automática: $date';
  }

  @override
  String autoBackupFailed(String date, String reason) {
    return 'Falló el $date: $reason';
  }

  @override
  String get autoBackupErrorUnavailable => 'No se puede acceder a la carpeta.';

  @override
  String get autoBackupErrorPermission =>
      'setDING ya no puede escribir en la carpeta. Vuelve a elegirla.';

  @override
  String get autoBackupErrorFailed =>
      'No se pudo escribir la copia de seguridad.';

  @override
  String autoBackupHintFailed(String reason) {
    return 'La copia automática falló: $reason';
  }

  @override
  String autoBackupSaved(String file) {
    return 'Guardado como “$file”';
  }

  @override
  String get backupModeCopy => 'Añadir como copia';

  @override
  String get backupModeCopyHint =>
      'Las canciones y los sets se añaden con nuevos ID; no se cambia nada existente.';

  @override
  String get backupModeReplace => 'Reemplazar la biblioteca local';

  @override
  String get backupModeReplaceHint =>
      'La biblioteca “En este dispositivo” queda exactamente como en la copia, p. ej. en un dispositivo nuevo o para volver a un estado anterior.';

  @override
  String get backupReplaceTitle => '¿Reemplazar la biblioteca local?';

  @override
  String backupReplaceFromDevice(
    String device,
    String date,
    int songs,
    int sets,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songs canciones',
      one: '1 canción',
    );
    String _temp1 = intl.Intl.pluralLogic(
      sets,
      locale: localeName,
      other: '$sets sets',
      one: '1 set',
    );
    return 'Copia de “$device” del $date: $_temp0, $_temp1.';
  }

  @override
  String backupReplaceFrom(String date, int songs, int sets) {
    String _temp0 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songs canciones',
      one: '1 canción',
    );
    String _temp1 = intl.Intl.pluralLogic(
      sets,
      locale: localeName,
      other: '$sets sets',
      one: '1 set',
    );
    return 'Copia del $date: $_temp0, $_temp1.';
  }

  @override
  String backupReplaceNow(int songs, int sets) {
    String _temp0 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songs canciones',
      one: '1 canción',
    );
    String _temp1 = intl.Intl.pluralLogic(
      sets,
      locale: localeName,
      other: '$sets sets',
      one: '1 set',
    );
    return 'Ahora en este dispositivo: $_temp0, $_temp1. Se quitan, también los de la papelera.';
  }

  @override
  String get backupReplaceKeeps =>
      'El historial de interpretaciones vuelve con los sets de la copia. La configuración y las organizaciones no cambian.';

  @override
  String get backupReplaceSafety =>
      'Guardar primero una copia de seguridad de respaldo';

  @override
  String backupReplaceSafetyFolder(String folder) {
    return 'En la carpeta de la copia automática ($folder).';
  }

  @override
  String get backupReplaceSafetyChoose => 'Tú eliges dónde guardarla.';

  @override
  String get backupReplaceSafetySkip =>
      'Sin una copia de respaldo, la biblioteca actual no se puede restaurar.';

  @override
  String get backupReplaceAction => 'Reemplazar';

  @override
  String get backupReplaceRunning => 'Reemplazando la biblioteca local …';

  @override
  String backupReplaceDone(int songs, int sets) {
    String _temp0 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songs canciones',
      one: '1 canción',
    );
    String _temp1 = intl.Intl.pluralLogic(
      sets,
      locale: localeName,
      other: '$sets sets',
      one: '1 set',
    );
    return 'Biblioteca local reemplazada: $_temp0, $_temp1.';
  }

  @override
  String backupReplaceSafetyFailed(String reason) {
    return 'No se pudo guardar la copia de respaldo, así que no se reemplazó nada: $reason';
  }

  @override
  String get showLocalLibrary => 'Mostrar la biblioteca local';

  @override
  String get showLocalLibraryHint =>
      '“En este dispositivo” en las listas de bibliotecas y bandas. Si solo tocas en organizaciones, puedes ocultarla; sus canciones y sets se quedan en este dispositivo.';

  @override
  String get showLocalLibrarySignedOut =>
      'Sin sesión iniciada, la biblioteca local siempre se muestra.';

  @override
  String localLibraryHidden(int songs, int sets) {
    String _temp0 = intl.Intl.pluralLogic(
      songs,
      locale: localeName,
      other: '$songs canciones',
      one: '1 canción',
    );
    String _temp1 = intl.Intl.pluralLogic(
      sets,
      locale: localeName,
      other: '$sets sets',
      one: '1 set',
    );
    return 'La biblioteca local está oculta. Sus $_temp0 y $_temp1 se quedan en este dispositivo y vuelven cuando la muestres de nuevo.';
  }

  @override
  String get localLibraryHiddenAutoBackup =>
      'La copia automática sigue funcionando; puedes desactivarla aquí.';

  @override
  String get chordViewChords => 'Acordes';

  @override
  String get chordViewNashville => 'Nashville';

  @override
  String get chordViewNumerals => 'Números romanos';

  @override
  String get liveChordViewChords => 'C';

  @override
  String get liveChordViewNashville => '1';

  @override
  String get liveChordViewNumerals => 'I';

  @override
  String get chordViewDocs =>
      'Cómo leer los números Nashville y los números romanos';

  @override
  String docsHelp(String topic) {
    return 'Ayuda: $topic';
  }

  @override
  String get editorDocsTopic => 'Editor ChordPro';

  @override
  String get settingsDocs => 'Guía de uso';

  @override
  String get settingsDocsHint =>
      'Abrir la documentación de setDING en setding.app (en inglés). El icono del libro arriba abre la página de la sección abierta.';

  @override
  String get supportTitle => 'Apoya setDING';

  @override
  String get supportHint =>
      'setDING es gratuito. Una propina voluntaria en Ko-fi ayuda a cubrir sus costes.';

  @override
  String get supportHintMessage =>
      '¿Te gusta setDING? Una propina ayuda a que siga adelante.';

  @override
  String get supportHintAction => 'Apoyar';

  @override
  String get overviewReadiness => 'Listos para tocar';

  @override
  String readinessAllSet(String set) {
    return 'Todo listo para “$set”';
  }

  @override
  String get readinessAllSetNoSet => 'Todo listo';

  @override
  String get readinessShowDetails => 'Mostrar detalles';

  @override
  String get readinessHideDetails => 'Ocultar detalles';

  @override
  String readinessMusician(String who) {
    return 'Músico: $who';
  }

  @override
  String get readinessNoInstrument => 'Ningún instrumento elegido';

  @override
  String readinessMidiConnected(String device) {
    return 'MIDI: $device conectado';
  }

  @override
  String get readinessMidiNotConnected => 'MIDI: teclado no conectado';

  @override
  String get readinessMidiNoOutput => 'MIDI: ningún teclado elegido';

  @override
  String readinessMidiProfile(String profile) {
    return 'Perfil: $profile';
  }

  @override
  String get readinessOfflineReady => 'Próximo set disponible sin conexión';

  @override
  String readinessOfflineMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones del próximo set no están disponibles',
      one: '1 canción del próximo set no está disponible',
    );
    return '$_temp0 sin conexión';
  }

  @override
  String readinessSynced(String time) {
    return 'Sincronizado: $time';
  }

  @override
  String get readinessSyncNever => 'Aún no sincronizado en este dispositivo';

  @override
  String get readinessSyncStale => 'Puede que los datos no estén actualizados';

  @override
  String get readinessSyncManual =>
      'La sincronización es manual: sincroniza antes del concierto.';

  @override
  String get readinessPageTurnerResponds => 'El pasapáginas responde';

  @override
  String readinessPageTurnerLastUsed(String time) {
    return 'Pasapáginas: usado por última vez $time';
  }

  @override
  String get readinessPageTurnerNever =>
      'Pasapáginas: aún no usado en este dispositivo';

  @override
  String readinessPageTurnerDetail(String mode) {
    return 'Pasa: $mode · pulsa aquí el pedal para probarlo';
  }

  @override
  String readinessBatteryLow(int percent) {
    return 'Batería al $percent %: conecta el cargador';
  }

  @override
  String get readinessBackupNoFolder =>
      'Copia automática: ninguna carpeta elegida';

  @override
  String get readinessBackupFailed => 'La copia automática falló';

  @override
  String get sequenceGuessHint =>
      'Sugerida a partir de las partes de la canción:';

  @override
  String get sequenceGuessUse => 'Usar esta secuencia';

  @override
  String get keyGuessHint => 'Sugerida a partir de los acordes:';

  @override
  String keyGuessUse(String key) {
    return 'Usar $key como tonalidad';
  }

  @override
  String get attentionNoKey => 'Sin tonalidad';

  @override
  String overviewTodoNoKey(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones sin tonalidad',
      one: '1 canción sin tonalidad',
    );
    return '$_temp0';
  }

  @override
  String readinessPageTurnerConnected(String name) {
    return 'Pasapáginas $name conectado';
  }

  @override
  String readinessPageTurnerNotConnected(String name) {
    return 'Pasapáginas $name no conectado';
  }

  @override
  String get readinessKeyboardConnected => 'Hay un teclado conectado';

  @override
  String get readinessKeyboardNotConnected =>
      'Pasapáginas: ningún teclado conectado';

  @override
  String get settingsPageTurner => 'Pasapáginas';

  @override
  String get settingsPageTurnerNone => 'No emparejado';

  @override
  String get settingsPageTurnerConnected => 'conectado';

  @override
  String get settingsPageTurnerNotConnected => 'no conectado';

  @override
  String get settingsPageTurnerHint =>
      'Empareja tu pedal para que el resumen muestre si está conectado.';

  @override
  String get settingsPageTurnerPair => 'Emparejar';

  @override
  String get settingsPageTurnerPairAgain => 'Emparejar de nuevo';

  @override
  String get settingsPageTurnerForget => 'Olvidar pasapáginas';

  @override
  String get settingsPageTurnerKeyboardOnly =>
      'Este dispositivo solo indica si hay un teclado conectado, no cuál. El resumen lo muestra.';

  @override
  String get settingsPageTurnerUnsupported =>
      'No es posible en esta plataforma. El resumen muestra cuándo se usó el pasapáginas por última vez.';

  @override
  String get pairPageTurnerTitle => 'Emparejar pasapáginas';

  @override
  String get pairPageTurnerPrompt => 'Pulsa ahora el pedal.';

  @override
  String pageTurnerPaired(String name) {
    return 'Pasapáginas emparejado: $name';
  }

  @override
  String pageTurnerForgotten(String name) {
    return 'Pasapáginas olvidado: $name';
  }

  @override
  String get pageTurnerUnnamed => 'Dispositivo sin nombre';

  @override
  String importKeySuggestionsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones importadas no tienen',
      one: '1 canción importada no tiene',
    );
    return '$_temp0 tonalidad. Sugerida a partir de los acordes; un toque fija la tonalidad:';
  }

  @override
  String importKeySuggestionsMore(int count) {
    return '… y $count más: Pendiente en el resumen, Sin tonalidad.';
  }

  @override
  String importKeysSet(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tonalidades fijadas en $count canciones',
      one: 'Tonalidad fijada en 1 canción',
      zero: 'Ninguna tonalidad fijada',
    );
    return '$_temp0';
  }

  @override
  String get readinessPageTurnerNotPaired => 'Pasapáginas no emparejado';

  @override
  String readinessPageTurnerPairDetail(String mode) {
    return 'Emparéjalo para que el resumen muestre si está conectado · Pasa: $mode';
  }

  @override
  String get settingsPageTurnerUse => 'Uso un pasapáginas';

  @override
  String get settingsPageTurnerUseHint =>
      'Un pedal que pasa las páginas. Lo muestra en el resumen y ofrece emparejar uno detectado.';

  @override
  String pageTurnerDetected(String name) {
    return 'Pasapáginas detectado: $name';
  }

  @override
  String get attentionToReview => 'Por revisar';

  @override
  String get attentionReported => 'Reportado';

  @override
  String overviewTodoToReview(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones por revisar',
      one: '1 canción por revisar',
    );
    return '$_temp0';
  }

  @override
  String overviewTodoReported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones con errores reportados',
      one: '1 canción con un error reportado',
    );
    return '$_temp0';
  }

  @override
  String get songToReviewTooltip => 'Aún no revisada';

  @override
  String get songReportedTooltip => 'Error reportado';

  @override
  String get songToReviewHint => 'Esta canción aún no se ha revisado.';

  @override
  String get songReportedHint => 'Se ha reportado un error en esta canción.';

  @override
  String reviewBannerToReview(String reason) {
    return 'Por revisar: $reason';
  }

  @override
  String reviewBannerReports(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count reportes abiertos',
      one: '1 reporte abierto',
    );
    return '$_temp0';
  }

  @override
  String get showReports => 'Mostrar';

  @override
  String get approveSong => 'Aprobar';

  @override
  String get songApproved => 'Canción aprobada';

  @override
  String get approveAllSongs => 'Aprobar todas';

  @override
  String get approveAllSongsTitle => '¿Aprobar todas las canciones?';

  @override
  String approveAllSongsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones se considerarán revisadas.',
      one: '1 canción se considerará revisada.',
    );
    return '$_temp0';
  }

  @override
  String songsApproved(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count canciones aprobadas',
      one: '1 canción aprobada',
    );
    return '$_temp0';
  }

  @override
  String get resolveReportsTitle => '¿Resolver los reportes?';

  @override
  String resolveReportsMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'La canción tiene $count reportes abiertos. ¿Marcarlos también como resueltos?',
      one: 'La canción tiene 1 reporte abierto. ¿Marcarlo también como resuelto?',
    );
    return '$_temp0';
  }

  @override
  String get resolveReports => 'Resolver';

  @override
  String get setToReviewMenu => 'Marcar para revisar …';

  @override
  String get setToReviewTitle => 'Marcar para revisar';

  @override
  String get reviewReasonLabel => 'Motivo';

  @override
  String get reviewReasonHint => 'p. ej. el puente está mal';

  @override
  String get reviewReasonAfterImport => 'Tras la importación';

  @override
  String setReviewHint(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count canciones aún no están revisadas o tienen errores reportados',
      one: '1 canción aún no está revisada o tiene un error reportado',
    );
    return '$_temp0';
  }

  @override
  String get reportMistake => 'Reportar un error';

  @override
  String get reportMistakeMenu => 'Reportar un error …';

  @override
  String get reportCategoryChords => 'Acordes';

  @override
  String get reportCategoryLyrics => 'Letra';

  @override
  String get reportCategoryKey => 'Tonalidad';

  @override
  String get reportCategorySequence => 'Secuencia';

  @override
  String get reportCategoryTempo => 'Tempo';

  @override
  String get reportCategoryFormatting => 'Formato';

  @override
  String get reportCategorySheetMusic => 'Partitura (PDF)';

  @override
  String get reportCategoryOther => 'Otro';

  @override
  String get reportComment => 'Comentario';

  @override
  String get reportCommentHint => '¿Qué está mal?';

  @override
  String get reportSend => 'Enviar';

  @override
  String get reportSent => 'Error reportado. ¡Gracias!';

  @override
  String reportLocation(String place) {
    return 'Lugar: $place';
  }

  @override
  String reportLocationPage(int page) {
    return 'Página $page';
  }

  @override
  String reportLocationPdfPage(int page) {
    return 'Página PDF $page';
  }

  @override
  String reportLocationLine(int line) {
    return 'Línea $line';
  }

  @override
  String get reportsTitle => 'Reportes de errores';

  @override
  String get reportsEmpty => 'Sin reportes';

  @override
  String reportsClosed(int count) {
    return 'Resueltos y retirados ($count)';
  }

  @override
  String get reportByYou => 'por ti';

  @override
  String reportBy(String name) {
    return 'por $name';
  }

  @override
  String get reportWithdrawn => 'retirado';

  @override
  String get reportWithdraw => 'Retirar';

  @override
  String get reportWithdrawnMessage => 'Reporte retirado';

  @override
  String get resolveReport => 'Resolver el reporte';

  @override
  String get reportAnswerLabel => 'Respuesta';

  @override
  String get reportAnswerHint => 'p. ej. Corregido, ¡gracias!';

  @override
  String get reportResolvedMessage => 'Reporte resuelto';

  @override
  String get reportReopen => 'Reabrir';

  @override
  String get reportReopenedMessage => 'Reporte reabierto';

  @override
  String get reportResolvedNoAnswer => 'Resuelto';

  @override
  String reportAnswer(String answer) {
    return 'Resuelto: $answer';
  }

  @override
  String reportAnswered(String song, String answer) {
    return 'Tu reporte sobre «$song» se ha resuelto: $answer';
  }

  @override
  String reportAnsweredNoText(String song) {
    return 'Tu reporte sobre «$song» se ha resuelto.';
  }

  @override
  String reportsAnswered(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count de tus reportes se han resuelto.',
      one: '1 de tus reportes se ha resuelto.',
    );
    return '$_temp0';
  }

  @override
  String get screenshotAdd => 'Adjuntar captura';

  @override
  String get screenshotRemove => 'Quitar';

  @override
  String get screenshotMarkTitle => 'Marcar el lugar';

  @override
  String get screenshotMarkHint => 'Dibuja en la captura dónde está el error.';

  @override
  String get screenshotAttach => 'Adjuntar';

  @override
  String get screenshotShow => 'Ver la captura a tamaño completo';

  @override
  String get screenshotLoading => 'Cargando la captura …';

  @override
  String get screenshotUnavailable => 'Captura no disponible (¿sin conexión?)';

  @override
  String get lineup => 'Formación';

  @override
  String get lineupWholeBand => 'Toda la banda';

  @override
  String get lineupSubstitute => 'Sustituto';

  @override
  String get lineupBandMembers => 'Miembros de la banda';

  @override
  String get lineupSubstitutes => 'Sustitutos';

  @override
  String get lineupNotPlanned => 'No estás previsto';

  @override
  String get lineupEdit => 'Elegir la formación';

  @override
  String get lineupAddPeople => 'Añadir personas';

  @override
  String get lineupSearchPeople => 'Buscar personas';

  @override
  String get lineupNoMorePeople =>
      'Todas las personas de la organización ya están en la formación.';

  @override
  String get lineupNoAccount => 'Sin cuenta';

  @override
  String get lineupPeopleWithoutAccount => 'Personas sin cuenta';

  @override
  String get lineupNewContact => 'Nueva persona sin cuenta';

  @override
  String get contactEmail => 'Correo electrónico (opcional)';

  @override
  String get contactEmailHint =>
      'Solo la ven las personas que planifican sets. «Avisar a la formación» escribe a esta dirección.';

  @override
  String get contactNameHint => 'Solo hace falta el nombre.';

  @override
  String get contactsHint =>
      'Personas que tocan con vosotros pero no usan setDING. Pueden formar parte de la formación de los sets.';

  @override
  String get contactEditTitle => 'Editar persona';

  @override
  String get contactInvite => 'Invitar a setDING';

  @override
  String get contactInviteChooseBand => '¿Invitar a qué banda?';

  @override
  String contactDeleteTitle(String name) {
    return '¿Eliminar a $name?';
  }

  @override
  String contactDeleteMessage(String name) {
    return '$name ya no se ofrece para las formaciones y se elimina el correo electrónico. Los sets en los que figura $name conservan el nombre.';
  }

  @override
  String contactInviteTitle(String name) {
    return 'Invitación personal para $name';
  }

  @override
  String contactInviteHint(String date, String name) {
    return 'El enlace sirve una vez, hasta el $date. Quien cree una cuenta con él asume los sets en los que $name está previsto.';
  }

  @override
  String get contactInviteSubject => 'Invitación a setDING';

  @override
  String contactInviteBody(String name, String organization, String url) {
    return 'Hola, $name\n\nTe invitamos a unirte a $organization en setDING, donde encontrarás los acordes de nuestras canciones y los sets en los que estás previsto. Abre este enlace para crear tu cuenta:\n$url';
  }

  @override
  String joinPersonal(String name) {
    return 'Esta invitación es para $name.';
  }

  @override
  String joinPersonalExplanation(String name) {
    return 'Tu cuenta asume los sets en los que $name está previsto.';
  }

  @override
  String get joinPersonalButton => 'Aceptar la invitación';

  @override
  String get lineupNobody => 'Nadie previsto';

  @override
  String get lineupWholeBandHint =>
      'La formación sigue a la banda, incluidos los nuevos miembros.';

  @override
  String get bandSubstituteHint =>
      'Tocas algunos sets de esta banda como sustituto y solo ves esos sets.';

  @override
  String get overviewAsSubstitute => 'Como sustituto';

  @override
  String get lineupNotify => 'Avisar a la formación';

  @override
  String get lineupCopy => 'Copiar';

  @override
  String get lineupCopied => 'Texto copiado';

  @override
  String get lineupMail => 'Por correo';

  @override
  String get lineupShare => 'Compartir …';

  @override
  String get lineupNoAddresses =>
      'Sin conexión con el servidor: elige tú los destinatarios.';

  @override
  String lineupMessageIntro(String set) {
    return 'Estáis previstos para «$set».';
  }

  @override
  String get lineupMessageFooter => 'Encontráis las canciones en setDING.';

  @override
  String get overviewPlanned => 'Estás previsto';

  @override
  String get overviewPlannedSeen => 'Entendido';

  @override
  String linkSwitchedTo(String name) {
    return 'Cambiado a $name';
  }

  @override
  String get linkNotAvailableTitle => 'No disponible en este dispositivo';

  @override
  String get linkNotAvailableMessage =>
      'Aún no está sincronizado en este dispositivo, o no tienes acceso.';

  @override
  String get linkNoAccessMessage =>
      'No disponible: se eliminó, o no tienes acceso.';

  @override
  String get linkSignInMessage => 'Inicia sesión para verlo.';

  @override
  String get linkShare => 'Compartir enlace';

  @override
  String get linkCopied => 'Enlace copiado';

  @override
  String attachmentOnlyHere(String reason) {
    return 'Solo en este dispositivo: $reason';
  }

  @override
  String get uploadRefusalNotAllowed => 'sin permiso para subirlo';

  @override
  String get uploadRefusalTooLarge =>
      'el archivo es demasiado grande para el servidor';

  @override
  String get uploadRefusalOther => 'rechazado por el servidor';

  @override
  String attachmentUploadRefused(String name, String song, String reason) {
    return 'El servidor no aceptó “$name” de “$song” ($reason). El adjunto queda solo en este dispositivo.';
  }

  @override
  String attachmentUploadsRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'El servidor no aceptó $count adjuntos. Quedan solo en este dispositivo.',
      one: 'El servidor no aceptó 1 adjunto. Queda solo en este dispositivo.',
    );
    return '$_temp0';
  }

  @override
  String get retryUpload => 'Volver a subir';

  @override
  String get uploadRefusalStorageFull =>
      'el almacenamiento de la organización está lleno';

  @override
  String get uploadRefusalPersonalStorageFull =>
      'tu almacenamiento para PDF personales está lleno';

  @override
  String attachmentChangeUndone(String name, String song) {
    return 'El servidor no aceptó el cambio de “$name” de “$song”. Se deshizo en este dispositivo.';
  }

  @override
  String attachmentChangesUndone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'El servidor no aceptó los cambios de $count adjuntos. Se deshicieron en este dispositivo.',
      one: 'El servidor no aceptó el cambio de 1 adjunto. Se deshizo en este dispositivo.',
    );
    return '$_temp0';
  }

  @override
  String songChangeUndone(String song) {
    return 'El servidor no aceptó el cambio de la canción “$song”. Se deshizo en este dispositivo.';
  }

  @override
  String setChangeUndone(String set) {
    return 'El servidor no aceptó el cambio del set “$set”. Se deshizo en este dispositivo.';
  }

  @override
  String setChangeOutdated(String set) {
    return 'El set “$set” se modificó mientras tanto en otro dispositivo, por lo que tu cambio no se conservó.';
  }

  @override
  String adjustmentChangeUndone(String song) {
    return 'El servidor no aceptó tus ajustes personales de “$song”. Se deshicieron en este dispositivo.';
  }

  @override
  String syncChangesUndone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'El servidor no aceptó $count cambios. Se deshicieron en este dispositivo.',
      one: 'El servidor no aceptó 1 cambio. Se deshizo en este dispositivo.',
    );
    return '$_temp0';
  }

  @override
  String songKeptOnDevice(String song) {
    return 'El servidor no aceptó la canción nueva “$song”. Se conservó en “En este dispositivo”.';
  }

  @override
  String songsKeptOnDevice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'El servidor no aceptó $count canciones nuevas. Se conservaron en “En este dispositivo”.',
      one: 'El servidor no aceptó 1 canción nueva. Se conservó en “En este dispositivo”.',
    );
    return '$_temp0';
  }

  @override
  String reportChangeUndone(String song) {
    return 'El servidor no aceptó el cambio del reporte de error de “$song”. Se deshizo en este dispositivo.';
  }

  @override
  String contactChangeUndone(String name) {
    return 'El servidor no aceptó el cambio de la persona sin cuenta “$name”. Se deshizo en este dispositivo.';
  }

  @override
  String arrangementChangeUndone(String song) {
    return 'El servidor no aceptó el cambio del arreglo de la banda de “$song”. Se deshizo en este dispositivo.';
  }

  @override
  String reportKeptOnDevice(String song) {
    return 'El servidor no aceptó tu reporte de error de “$song”. Queda solo en este dispositivo.';
  }

  @override
  String annotationsKeptOnDevice(String song) {
    return 'El servidor no aceptó tus anotaciones de “$song”. Quedan solo en este dispositivo.';
  }

  @override
  String get settingsKeptOnDevice =>
      'El servidor no aceptó tus ajustes personales. Quedan solo en este dispositivo.';

  @override
  String syncChangesKeptOnDevice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'El servidor no aceptó $count cambios. Quedan solo en este dispositivo.',
      one: 'El servidor no aceptó 1 cambio. Queda solo en este dispositivo.',
    );
    return '$_temp0';
  }

  @override
  String attachmentPdfLimit(String limit) {
    return 'PDF o imagen, como máximo $limit';
  }

  @override
  String storageFree(String free, String limit) {
    return '$free libres de $limit';
  }

  @override
  String get storageTitle => 'Almacenamiento';

  @override
  String storageUsage(String used, String limit) {
    return 'Almacenamiento: $used de $limit';
  }

  @override
  String storageUsageUnlimited(String used) {
    return 'Almacenamiento: $used';
  }

  @override
  String get storageTrashCounts =>
      'Los adjuntos eliminados cuentan hasta que se eliminan definitivamente.';

  @override
  String get storageNearlyFull =>
      'El almacenamiento de la organización está casi lleno.';

  @override
  String attachmentDoesNotFit(
    String name,
    String size,
    String used,
    String limit,
  ) {
    return '«$name» ($size) ya no cabe en el almacenamiento de la organización: $used de $limit ocupados. Los adjuntos eliminados cuentan hasta que se eliminan definitivamente.';
  }

  @override
  String trashAttachmentOf(String song, String size) {
    return 'Adjunto en «$song» · $size';
  }

  @override
  String importSkippedFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count adjuntos no se importaron porque son demasiado grandes:',
      one: '1 adjunto no se importó porque es demasiado grande:',
    );
    return '$_temp0';
  }

  @override
  String importSkippedFile(String song, String size, String limit) {
    return '«$song» · $size (como máximo $limit)';
  }

  @override
  String attachmentWrongType(String name, String type) {
    return '«$name» no es un archivo $type válido y no se puede adjuntar.';
  }

  @override
  String importSkippedWrongType(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count imágenes no se importaron porque su contenido no coincide con su tipo de archivo:',
      one: '1 imagen no se importó porque su contenido no coincide con su tipo de archivo:',
    );
    return '$_temp0';
  }

  @override
  String get reportRefusalNotAllowed => 'sin permiso para reportar errores';

  @override
  String get reportRefusalTooLarge =>
      'la captura de pantalla es demasiado grande para el servidor';

  @override
  String get reportSendAgain => 'Volver a enviar';

  @override
  String get reportSentAgainMessage => 'El reporte se vuelve a enviar';

  @override
  String get pdfPageSetup => 'Página';

  @override
  String get pdfPaperLetter => 'US Letter';

  @override
  String get pdfPortrait => 'Vertical';

  @override
  String get pdfLandscape => 'Horizontal';

  @override
  String get pdfMadeWith => 'Creado con setDING';

  @override
  String pdfAsOf(String date) {
    return 'Actualizado el $date';
  }

  @override
  String get pdfQrOpenSet => 'Abrir el set en setDING';

  @override
  String get pdfQrWebsite => 'Más sobre setDING';

  @override
  String get exportFormatSongPdf => 'Hoja de canción en PDF';

  @override
  String get exportFormatSongPdfHint =>
      'Para imprimir o compartir, también con personas sin setDING';

  @override
  String get songExportHintPdf =>
      'Cada canción empieza en una página nueva, con la tonalidad y la estructura de la banda. Cada parte se imprime una sola vez; la estructura muestra el orden.';

  @override
  String get songPdfWithAdjustments => 'Con mis ajustes';

  @override
  String get songPdfWithAdjustmentsHint =>
      'Tu propia tonalidad, visualización y notas de estas canciones – solo para ti';

  @override
  String pdfNotationPlaceholder(String kind) {
    return 'Notación $kind: visible solo en la app';
  }

  @override
  String pdfImageMissing(String name) {
    return 'Imagen «$name» no disponible';
  }

  @override
  String get songPdfHeadingInclude => 'En el PDF';

  @override
  String get setExportAttachSongs => 'Adjuntar las canciones';

  @override
  String get setExportAttachSongsHint =>
      'Cada canción como hoja tras el setlist; la lista indica su página';

  @override
  String get pdfSongSheetsOrientation => 'Hojas de canciones';

  @override
  String pdfPageRef(int page) {
    return 'pág. $page';
  }

  @override
  String get webLinkHintTitle => '¿Qué es setDING?';

  @override
  String get webLinkHint =>
      'Alguien te ha enviado un set o una canción de setDING. Con setDING, una banda tiene los acordes de sus canciones en tableta, móvil y ordenador, en el orden y la tonalidad correctos – incluso sin wifi. Si estás en la banda, inicia sesión para abrirlo.';

  @override
  String get webLinkHintWebsite => 'Más en setding.app';

  @override
  String get introductionWelcomeTitle => 'Bienvenido a setDING';

  @override
  String get introductionWelcomeBody =>
      'Elige primero tu instrumento: setDING te muestra los acordes, diagramas y partes para él. Puedes cambiarlo en cualquier momento en los ajustes.';

  @override
  String get introductionJoinTitle => 'Únete a tu banda';

  @override
  String get introductionJoinBody =>
      'El líder de tu banda o un admin te envía un enlace de invitación o un código QR. Ábrelo para unirte a la banda y recibir sus canciones y sets. Sin banda, tu propia biblioteca también funciona por sí sola.';

  @override
  String get introductionSetsTitle => 'Sets para el concierto';

  @override
  String get introductionSetsBody =>
      'En «Sets» encuentras los setlists de tu banda, en el orden en que los tocáis. Abre un set para ver sus canciones.';

  @override
  String get introductionEditorTitle => 'Escribir y editar canciones';

  @override
  String get introductionEditorBody =>
      'Las canciones se escriben en ChordPro: los acordes entre corchetes, directamente en la letra. Abre una canción y toca el lápiz para editarla; la vista previa muestra el resultado.';

  @override
  String get introductionLiveTitle => 'En vivo en el escenario';

  @override
  String get introductionLiveBody =>
      'Toca «En vivo» en un set o una canción. Pasa las páginas tocando el tercio derecho o izquierdo, deslizando o con un pedal.';

  @override
  String get introductionSkip => 'Omitir';

  @override
  String get introductionNext => 'Siguiente';

  @override
  String get introductionDone => '¡Vamos!';

  @override
  String get introductionShow => 'Mostrar la introducción';

  @override
  String get introductionShowHint =>
      'Las páginas de bienvenida y las pistas para el modo en vivo y el editor';

  @override
  String get introductionLiveHint =>
      'Pasar página: toca el tercio derecho o izquierdo, desliza o usa un pedal. El centro muestra los controles; la flecha arriba a la izquierda (o Esc) sale del modo en vivo.';

  @override
  String get introductionEditorHint =>
      'Los acordes van entre corchetes directamente en la letra, p. ej. [G]Amazing. Los menús de inserción ayudan con secciones y datos, la vista previa muestra la canción.';

  @override
  String get noteSpace => 'Espacio para notas';

  @override
  String get noteSpaceNone => 'Ninguno';

  @override
  String get noteSpaceSmall => 'Pequeño';

  @override
  String get noteSpaceLarge => 'Grande';

  @override
  String noteSpaceAsInSettings(String value) {
    return 'Como en los ajustes ($value)';
  }

  @override
  String get settingsNoteSpaceHint =>
      'Espacio libre bajo la secuencia de la canción para notas a mano alzada en el modo en vivo, para canciones sin elección propia. El texto se reduce si es necesario.';

  @override
  String get myPdfs => 'Mis PDF';

  @override
  String get myPdfsHint => 'Solo tú los ves, también en el modo en vivo.';

  @override
  String get addMyPdf => 'Añadir mi PDF';

  @override
  String myPdfLimit(String limit, int count) {
    return 'PDF, como máximo $limit, hasta $count por canción';
  }

  @override
  String myStorageFree(String free, String limit) {
    return 'Tu espacio: $free libres de $limit';
  }

  @override
  String myPdfsFull(int count) {
    return 'Ya tienes $count PDF propios para esta canción. Elimina uno para añadir otro.';
  }

  @override
  String myPdfDoesNotFit(String name, String size, String used, String limit) {
    return '«$name» ($size) ya no cabe en tu espacio para tus PDF: $used usados de $limit. Los eliminados cuentan hasta que se eliminan definitivamente.';
  }

  @override
  String get myPdfDeleted => 'Eliminado, aún cuenta en tu espacio';

  @override
  String myStorageUsage(String used, String limit) {
    return 'Mis PDF: $used de $limit';
  }

  @override
  String get myStorageHint =>
      'Los PDF que solo tú ves. También cuentan en el espacio de la organización.';

  @override
  String get archiveMyPdfs => 'Mis PDF';

  @override
  String get archiveMyPdfsHint =>
      'Los PDF que solo tú ves. Al importarlos, se convierten en adjuntos normales que todos ven.';

  @override
  String backupRestoreMyPdfs(int count) {
    return 'Mis PDF ($count)';
  }

  @override
  String get backupRestoreMyPdfsHint =>
      'A las canciones que están en este dispositivo; solo tú los ves.';

  @override
  String backupResultMyPdfs(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count PDF propios restaurados',
      one: '1 PDF propio restaurado',
    );
    return '$_temp0';
  }

  @override
  String get proPresenterTitle => 'ProPresenter';

  @override
  String get proPresenterEnabled => 'Exportar a ProPresenter';

  @override
  String get proPresenterEnabledHint =>
      'Los responsables y quienes planifican los sets pueden exportar un set como lista de reproducción a un ProPresenter de la misma red. Para este dispositivo.';

  @override
  String get proPresenterAddressLabel => 'Dirección IP y puerto';

  @override
  String get proPresenterConnection => 'Conexión';

  @override
  String get proPresenterConnectionHint =>
      'Comprueba la dirección sin exportar nada';

  @override
  String get proPresenterConnectionTest => 'Probar';

  @override
  String get proPresenterConnecting => 'Conectando con ProPresenter …';

  @override
  String proPresenterUnreachable(String address) {
    return 'No se puede acceder a ProPresenter en $address.';
  }

  @override
  String get proPresenterUnreachableHint =>
      '¿Están ambos dispositivos en la misma red y está activada la red en los ajustes de ProPresenter?';

  @override
  String get proPresenterPlaylistNameEmpty =>
      'Nombre del set. Un patrón se aplica en todos tus dispositivos.';

  @override
  String get proPresenterNotAvailable =>
      'La exportación a ProPresenter no está disponible aquí. Actívala en Ajustes → Pantalla y modo en vivo. Los responsables y quienes planifican los sets pueden exportar en la aplicación instalada.';

  @override
  String get proPresenterEnterAddress => 'Introducir dirección';

  @override
  String get proPresenterChangeAddress => 'Cambiar dirección';

  @override
  String get proPresenterExportTitle => 'Exportar a ProPresenter';

  @override
  String get proPresenterExportStart => 'Crear lista';

  @override
  String get proPresenterExporting => 'Creando la lista …';

  @override
  String get proPresenterExportFailed => 'La exportación se interrumpió';

  @override
  String get proPresenterExportFailedHint =>
      'ProPresenter dejó de responder o rechazó la lista. Puedes eliminar allí una lista incompleta.';

  @override
  String get proPresenterNewPlaylist =>
      'Nueva lista de reproducción en ProPresenter';

  @override
  String proPresenterSongsFound(int found, int songs) {
    return '$found de $songs canciones encontradas';
  }

  @override
  String get proPresenterSongMissing =>
      'No encontrada, será un marcador de posición';

  @override
  String proPresenterExported(String name) {
    return 'Lista «$name» creada';
  }

  @override
  String get proPresenterAttention => 'Revisar en ProPresenter';

  @override
  String get proPresenterEntryRefused =>
      'Rechazado por ProPresenter, falta en la lista';

  @override
  String get proPresenterEntryPlaceholder =>
      'Marcador de posición, sustitúyelo en ProPresenter';

  @override
  String proPresenterChoose(String song) {
    return 'Presentación para «$song»';
  }

  @override
  String get proPresenterSearch => 'Buscar presentaciones';

  @override
  String get proPresenterUsePlaceholder =>
      'Marcador de posición con el título de la canción';

  @override
  String get exportFormatProPresenterHint =>
      'Nueva lista para las letras, en la misma red';

  @override
  String get setExportHintProPresenter =>
      'Crea en ProPresenter una nueva lista con las canciones y los marcadores del set. Primero ves qué presentación recibe cada canción.';

  @override
  String get proPresenterTestTitle => 'Prueba de ProPresenter (prototipo)';

  @override
  String get proPresenterTestTileHint =>
      'Crear una nueva lista de reproducción en ProPresenter a partir de un set';

  @override
  String get proPresenterTestHint =>
      'Crea una nueva lista de reproducción en un ProPresenter de la misma red y muestra qué acepta ProPresenter. Las listas y presentaciones existentes no cambian. La prueba no funciona en el navegador, usa la app.';

  @override
  String get proPresenterTestAddress => 'Dirección de ProPresenter';

  @override
  String get proPresenterTestAddressHint =>
      'Dirección IP y puerto de los ajustes de red de ProPresenter. La red debe estar activada allí.';

  @override
  String get proPresenterTestAddressInvalid =>
      'Introduce una dirección de la red local, p. ej. 192.168.1.50:50001';

  @override
  String proPresenterTestConnected(int presentations, int libraries) {
    return 'Presentaciones: $presentations, bibliotecas: $libraries';
  }

  @override
  String get proPresenterTestErrorHint =>
      '¿Están ambos dispositivos en la misma red y está activada la red en ProPresenter? Los detalles están en el registro.';

  @override
  String get proPresenterTestSet => 'Set';

  @override
  String get proPresenterTestNoSets =>
      'Esta banda aún no tiene ningún set. Crea uno primero.';

  @override
  String get proPresenterTestSongMissing =>
      'No encontrado en ProPresenter, será un marcador de posición';

  @override
  String get proPresenterPlaylistName => 'Nombre de la lista';

  @override
  String proPresenterPlaylistNameHint(String placeholders) {
    return 'Marcadores: $placeholders';
  }

  @override
  String get proPresenterTestRun => 'Crear lista de prueba';

  @override
  String get proPresenterTestResult => 'Resultado';

  @override
  String proPresenterTestStored(int stored, int sent) {
    return '$stored de $sent elementos aceptados';
  }

  @override
  String proPresenterTestLook(String name) {
    return 'Busca la lista «$name» en ProPresenter e inicia una canción. Después puedes eliminarla allí.';
  }

  @override
  String get proPresenterTestKindHeader => 'Encabezado';

  @override
  String proPresenterTestKindSong(int variant) {
    return 'Canción (variante $variant)';
  }

  @override
  String get proPresenterTestKindPlaceholder => 'Marcador de posición';

  @override
  String get proPresenterTestAccepted => 'Aceptado';

  @override
  String get proPresenterTestRefused => 'No aceptado';

  @override
  String get proPresenterTestArrangementsRun => 'Probar arreglos';

  @override
  String get proPresenterTestArrangementsHint =>
      'Crea otra lista nueva: cada canción encontrada del set, una vez por cada arreglo que tiene en ProPresenter.';

  @override
  String get proPresenterTestArrangementsNone =>
      'Ninguna canción del set tiene en ProPresenter un arreglo distinto del que elige el propio ProPresenter. Añade allí un segundo arreglo a una canción y repite la prueba.';

  @override
  String proPresenterTestArrangementsStored(int stored, int sent) {
    return '$stored de $sent arreglos aceptados';
  }

  @override
  String proPresenterTestArrangementsLook(String name) {
    return 'Abre la lista «$name» en ProPresenter y comprueba que cada elemento tiene el arreglo indicado en su nombre. Después puedes eliminarla allí.';
  }

  @override
  String proPresenterTestArrangementsWay(int variant) {
    return 'Arreglo (variante $variant)';
  }

  @override
  String get proPresenterTestArrangementsDefault => 'elegido por ProPresenter';

  @override
  String get tunerTitle => 'Afinador';

  @override
  String get tunerChromatic => 'Cromático';

  @override
  String tunerBassStrings(int count) {
    return 'Bajo, $count cuerdas';
  }

  @override
  String get tunerPlay => 'Toca una cuerda';

  @override
  String get tunerInTune => 'Afinado';

  @override
  String tunerTooLow(int cents) {
    return '$cents cents demasiado bajo';
  }

  @override
  String tunerTooHigh(int cents) {
    return '$cents cents demasiado alto';
  }

  @override
  String get tunerReferencePitch => 'Tono de referencia (la)';

  @override
  String get tunerReferenceLower => 'Bajar el tono de referencia';

  @override
  String get tunerReferenceHigher => 'Subir el tono de referencia';

  @override
  String tunerReferenceRange(int min, int max) {
    return 'Introduce un número entero de $min a $max Hz.';
  }

  @override
  String get tunerMicrophoneDenied =>
      'setDING no puede usar el micrófono. Permítelo en los ajustes del dispositivo para que el afinador oiga la cuerda.';

  @override
  String get tunerMicrophoneUnavailable => 'El micrófono no está disponible.';

  @override
  String get tunerRetry => 'Reintentar';

  @override
  String get tunerTuning => 'Afinación';

  @override
  String tunerTuningOf(String instrument, String tuning) {
    return '$instrument: $tuning';
  }

  @override
  String get tunerStandard => 'Estándar';

  @override
  String get tunerDropD => 'Drop D';

  @override
  String get tunerHalfStepDown => 'Medio tono abajo';

  @override
  String get tunerDadgad => 'DADGAD';

  @override
  String get tunerOpenG => 'Open G';

  @override
  String get tunerEditTunings => 'Editar mis afinaciones …';

  @override
  String get tunerTuningsTitle => 'Mis afinaciones';

  @override
  String get tunerTuningsHint =>
      'Solo tú ves tus afinaciones. Puedes elegirlas en el afinador en todos tus dispositivos.';

  @override
  String get tunerTuningsEmpty => 'Aún no tienes afinaciones propias.';

  @override
  String get tunerNewTuning => 'Nueva afinación';

  @override
  String get tunerEditTuning => 'Editar afinación';

  @override
  String get tunerTuningName => 'Nombre';

  @override
  String get tunerTuningTemplate => 'Plantilla';

  @override
  String get tunerTuningEmpty => 'Vacía';

  @override
  String tunerString(int number) {
    return 'Cuerda $number';
  }

  @override
  String get tunerNote => 'Nota';

  @override
  String get tunerOctave => 'Octava';

  @override
  String get tunerAddString => 'Añadir cuerda';

  @override
  String get tunerRemoveString => 'Quitar cuerda';

  @override
  String tunerTuningDeleted(String name) {
    return '«$name» eliminada';
  }

  @override
  String get pickSongAgain => 'Añadir otra vez';

  @override
  String get settingsHeadingLiveQuick => 'Botón rápido en el modo en vivo';

  @override
  String get settingsLiveQuickButton => 'Mostrar el botón rápido';

  @override
  String get settingsLiveQuickButtonHint =>
      'Un botón semitransparente en la parte inferior abre tus acciones. Con una sola acción, la ejecuta directamente.';

  @override
  String get settingsLiveQuickActions => 'Acciones del botón rápido';

  @override
  String get settingsLiveQuickActionsHint =>
      'De una a cinco acciones. Arrástralas para ordenarlas.';

  @override
  String get settingsLiveQuickLabels => 'Rotular las acciones rápidas';

  @override
  String get settingsLiveQuickLabelsHint =>
      'Con el nombre junto al icono. Si no, una pulsación larga muestra el nombre.';

  @override
  String get settingsLiveQuickButtonLeft => 'Botón rápido a la izquierda';

  @override
  String get settingsLiveQuickButtonLeftHint =>
      'Abajo a la izquierda en lugar de a la derecha.';

  @override
  String get liveQuickOpen => 'Abrir acciones rápidas';

  @override
  String get liveQuickClose => 'Cerrar acciones rápidas';

  @override
  String get liveQuickMove => 'Mover acción';

  @override
  String get liveQuickControls => 'Barra de control';

  @override
  String get liveQuickAnnotations => 'Mostrar y ocultar anotaciones';

  @override
  String get liveQuickChordView => 'Cambiar la vista de acordes';

  @override
  String get liveQuickBeat => 'Iniciar y detener el pulso';

  @override
  String get partNoteAdd => 'Nota en esta parte';

  @override
  String partNoteTitle(String part) {
    return 'Nota: $part';
  }

  @override
  String get partNoteHint => 'p. ej. break antes de la última línea';

  @override
  String partNoteAll(String part) {
    return '$part (todas)';
  }

  @override
  String partNotePass(String part, int time) {
    return '$part, pasada $time';
  }

  @override
  String get partNoteEvery => 'Para todas las partes de este tipo';

  @override
  String partNoteEveryOn(String part) {
    return 'Aparece en cada parte «$part»';
  }

  @override
  String get partNoteEveryOff => 'Aparece solo en este lugar';

  @override
  String partNoteTooLong(int max) {
    return 'Ahí ya hay una nota. Juntas superan los $max caracteres.';
  }

  @override
  String get partNoteDeleted => 'Nota eliminada';

  @override
  String get partNotesLost => 'Notas sin su parte';

  @override
  String get partNoteBreak => 'Break';

  @override
  String get partNoteFill => 'Fill';

  @override
  String get partNoteStop => 'Stop';

  @override
  String get partNoteAccent => 'Acento';

  @override
  String get partNoteSofter => 'más suave';

  @override
  String get partNoteLouder => 'más fuerte';

  @override
  String get songChanges => 'Historial de cambios';

  @override
  String songChangesOf(String title) {
    return 'Historial · $title';
  }

  @override
  String get songChangesEmpty => 'Todavía no hay cambios registrados.';

  @override
  String get songChangesOffline =>
      'El historial de cambios viene del servidor. Conéctate a Internet e inténtalo de nuevo.';

  @override
  String get songChangesUnavailable =>
      'El historial de cambios no está disponible: el servidor aún no lo ofrece o ya no perteneces a la organización.';

  @override
  String get songChangesRetry => 'Reintentar';

  @override
  String get songChangesMore => 'Cargar cambios anteriores';

  @override
  String get songChangeUnknown => 'Persona desconocida';

  @override
  String get songChangeBaseline => 'Estado al empezar el historial';

  @override
  String songChangeAttachmentAdded(String name) {
    return 'Adjunto \"$name\" añadido';
  }

  @override
  String songChangeAttachmentRemoved(String name) {
    return 'Adjunto \"$name\" eliminado';
  }

  @override
  String songChangeTitle(String before, String after) {
    return 'Título $after en lugar de $before';
  }

  @override
  String songChangeKey(String before, String after) {
    return 'Tonalidad $after en lugar de $before';
  }

  @override
  String songChangeTempo(String before, String after) {
    return 'Tempo $after en lugar de $before';
  }

  @override
  String songChangeLines(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count líneas cambiadas',
      one: '1 línea cambiada',
    );
    return '$_temp0';
  }

  @override
  String get songChangeBefore => 'Antes';

  @override
  String get songChangeAfter => 'Después';

  @override
  String get songChangeOpenSong => 'Abrir la canción';

  @override
  String get dayToday => 'Hoy';

  @override
  String get dayYesterday => 'Ayer';
}

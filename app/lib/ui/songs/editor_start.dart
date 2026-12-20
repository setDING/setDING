import 'package:material_ui/material_ui.dart';

import '../../l10n/generated/app_localizations.dart';
import '../widgets/page_width.dart';

/// What an empty editor of a new song offers (#1868). It lies over the
/// empty text field, whose first line stays free: typing right away works
/// as well.
class EditorStart extends StatelessWidget {
  const EditorStart({
    super.key,
    required this.onPaste,
    required this.onTemplate,
  });

  final VoidCallback onPaste;
  final VoidCallback onTemplate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget choice(
      Key key,
      IconData icon,
      String title,
      String hint,
      VoidCallback onTap,
    ) => Card.outlined(
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        key: key,
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(hint),
        onTap: onTap,
      ),
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(4, 48, 16, 16),
      // Taps beside the choices go to the text field below.
      hitTestBehavior: HitTestBehavior.deferToChild,
      child: PageWidth(
        maxWidth: formMaxWidth,
        alignment: Alignment.topLeft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // A tap on the text still goes to the field below it.
            IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  l10n.editorStartHint,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            choice(
              const ValueKey('editor-start-paste'),
              Icons.content_paste,
              l10n.editorStartPaste,
              l10n.editorStartPasteHint,
              onPaste,
            ),
            choice(
              const ValueKey('editor-start-template'),
              Icons.article_outlined,
              l10n.editorStartTemplate,
              l10n.editorStartTemplateHint,
              onTemplate,
            ),
          ],
        ),
      ),
    );
  }
}

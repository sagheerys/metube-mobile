import 'package:flutter/widgets.dart';

import '../icons/mt_icon.dart';
import '../icons/mt_icons.dart';
import '../theme/mt_theme.dart';
import '../tokens/tokens.dart';

/// The summary's own glyph, small, in a library card's line under the
/// title: this clip has a summary. Beside the line, never over the cover.
class MTSummaryMark extends StatelessWidget {
  const MTSummaryMark({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(end: MTSpace.xxs),
    child: ExcludeSemantics(
      child: MTIcon(
        MTIcons.summaryOn,
        size: 12,
        color: MTThemeX.of(context).palette.ink2,
      ),
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_ui/mt_ui.dart';

import 'provider_data.dart';
import 'provider_dialogs.dart';

/// What [pickModel]'s sheet returns when the user would rather type.
const _typeOwn = '\u0000type';

/// A model from those the provider lists, in a sheet that opens at the
/// tap and reads the list inside it: asked of the provider over the
/// network, the list used to arrive with nothing on screen until it did.
/// Typed when it lists none or cannot be read.
Future<String?> pickModel(
  BuildContext context,
  WidgetRef ref, {
  String? current,
}) async {
  final picked = await showMTSheet<String>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (sheet) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.5,
      maxChildSize: 0.9,
      builder: (sheet, scroll) => _ModelList(current: current, scroll: scroll),
    ),
  );
  if (picked != _typeOwn || !context.mounted) return picked;
  final l = context.mtl;
  return askText(
    context,
    title: l.aiModelPickerTitle,
    label: l.aiWizardTypeModel,
    initial: current,
  );
}

class _ModelList extends ConsumerWidget {
  const _ModelList({required this.current, required this.scroll});

  final String? current;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final models = ref.watch(aiModelsProvider);
    void pop(String id) => Navigator.of(context).pop(id);
    final typeOwn = ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const MTIcon(MTIcons.edit),
      title: Text(l.aiModelTypeOwn),
      onTap: () => pop(_typeOwn),
    );
    return ListView(
      controller: scroll,
      padding: EdgeInsets.fromLTRB(
        MTSpace.xl,
        MTSpace.lg,
        MTSpace.xl,
        mtSheetBottomPad(context),
      ),
      children: [
        Text(l.aiModelPickerTitle, style: text.titleMedium),
        const SizedBox(height: MTSpace.sm),
        ...switch (models) {
          AsyncData(:final value) when value.isNotEmpty => [
            for (final m in value)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(m.id, textDirection: TextDirection.ltr),
                trailing: m.id == current
                    ? MTIcon(MTIcons.check, color: p.accent)
                    : null,
                onTap: () => pop(m.id),
              ),
            typeOwn,
          ],
          AsyncData() || AsyncError() => [
            Text(
              l.aiModelPickerEmpty,
              style: text.bodySmall?.copyWith(color: p.ink2),
            ),
            typeOwn,
          ],
          _ => [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: MTSpace.md),
              child: Row(
                children: [
                  const MTSpinner(size: 18),
                  const SizedBox(width: MTSpace.sm),
                  Expanded(
                    child: Text(
                      l.aiModelsReading,
                      style: text.bodyMedium?.copyWith(color: p.ink2),
                    ),
                  ),
                ],
              ),
            ),
          ],
        },
      ],
    );
  }
}

/// What the saved key's row offers, in a sheet: replace it, or delete it
/// (in the error colour; it asks again before it does).
enum KeyAction { replace, delete }

Future<KeyAction?> pickKeyAction(BuildContext context) =>
    showMTSheet<KeyAction>(
      context: context,
      useRootNavigator: true,
      builder: (sheet) {
        final l = sheet.mtl;
        final p = MTThemeX.of(sheet).palette;
        final text = Theme.of(sheet).textTheme;
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            MTSpace.xl,
            MTSpace.lg,
            MTSpace.xl,
            mtSheetBottomPad(sheet),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l.aiProviderRowKey, style: text.titleMedium),
              const SizedBox(height: MTSpace.xs),
              Text(
                l.aiProviderKeyHint,
                style: text.bodySmall?.copyWith(color: p.ink2),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const MTIcon(MTIcons.refresh),
                title: Text(l.aiProviderReplaceKeyLong),
                onTap: () => Navigator.of(sheet).pop(KeyAction.replace),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: MTIcon(MTIcons.trash, color: p.err),
                title: Text(
                  l.aiProviderDeleteKeyLong,
                  style: TextStyle(color: p.err),
                ),
                onTap: () => Navigator.of(sheet).pop(KeyAction.delete),
              ),
            ],
          ),
        );
      },
    );

/// A feature's model as its row shows it, or that none is chosen yet: the
/// same words on every page.
String modelValue(MTLocalizations l, String? model) => model ?? l.aiModelNone;

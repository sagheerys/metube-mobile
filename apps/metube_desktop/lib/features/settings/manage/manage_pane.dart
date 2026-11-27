import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import '../setting_line.dart';
import 'manage_data.dart';
import 'manage_delete.dart';
import 'manage_list.dart';
import 'manage_table.dart';

/// **"Manage transcripts"**: how many each source, model and language
/// holds and the room they take, and deleting a model's work, a source's
/// or one transcript, on every synced device. Opened from "Transcripts".
class TranscriptsManagePane extends ConsumerStatefulWidget {
  const TranscriptsManagePane({super.key});

  @override
  ConsumerState<TranscriptsManagePane> createState() => _ManageState();
}

class _ManageState extends ConsumerState<TranscriptsManagePane> {
  String? _language;
  TranscriptPick? _pick;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final entries = ref.watch(transcriptEntriesProvider).valueOrNull;
    if (entries == null) return const SizedBox.shrink();
    if (entries.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.transcriptsManageEmptyTitle,
            style: text.titleMedium?.copyWith(color: p.ink),
          ),
          const SizedBox(height: MTSpace.xs),
          Text(
            l.transcriptsManageEmptyBody,
            style: text.bodyMedium?.copyWith(color: p.ink2),
          ),
        ],
      );
    }
    final census = TranscriptCensus.of(
      entries,
      language: entries.any((e) => e.language == _language) ? _language : null,
    );
    // A pick whose transcripts all went (deleted here, or by a sync) is
    // dropped rather than shown empty.
    final pick = switch (_pick) {
      final p? when census.of(p).isNotEmpty => p,
      _ => null,
    };
    final titles = ref.watch(clipTitlesProvider).valueOrNull ?? const {};
    final machine = census.machineMade;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          mtMetaLine([
            '${l.transcriptsManageCount(census.count)} '
                '${l.transcriptsManageForClips(census.clips)}',
            l.desktopTranscriptsManageHere(mtFormatSmallSize(census.bytes)),
          ]),
          style: text.bodyMedium?.copyWith(color: p.ink2),
        ),
        Text(
          l.transcriptsManageOnePerLanguage,
          style: text.labelSmall?.copyWith(color: p.ink3),
        ),
        const SizedBox(height: MTSpace.md),
        ManageLanguages(
          census: census,
          onPick: (code) => setState(() {
            _language = code;
            _all = false;
          }),
        ),
        const SizedBox(height: MTSpace.md),
        ManageTable(
          census: census,
          picked: pick,
          onPick: (picked) => setState(() {
            _pick = picked == pick ? null : picked;
            _all = false;
          }),
        ),
        if (pick != null)
          ManagePicked(
            census: census,
            pick: pick,
            titles: titles,
            all: _all,
            onShowAll: () => setState(() => _all = true),
            onDelete: (texts) =>
                unawaited(confirmAndDelete(context, ref, census, texts)),
          )
        else ...[
          const SizedBox(height: MTSpace.md),
          Text(
            l.transcriptsManagePick,
            style: text.labelSmall?.copyWith(color: p.ink3),
          ),
          if (census.language == null && machine.isNotEmpty) ...[
            const SizedBox(height: MTSpace.lg),
            SettingLine(
              title: l.transcriptsManageMachine,
              searchId: 'trm.machine',
              value: l.transcriptsManageMachineValue(
                l.transcriptsManageCount(machine.length),
                mtFormatSmallSize(machine.fold(0, (sum, e) => sum + e.bytes)),
              ),
              hint: l.transcriptsManageMachineHint,
              trailing: MTLinkButton(
                label: l.transcriptsManageDeleteDots,
                danger: true,
                onPressed: () => unawaited(
                  confirmAndDelete(
                    context,
                    ref,
                    census,
                    machine,
                    platformStays: census.all.length - machine.length,
                  ),
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

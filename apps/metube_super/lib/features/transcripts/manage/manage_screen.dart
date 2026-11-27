import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mt_transcripts/mt_transcripts.dart';
import 'package:mt_ui/mt_ui.dart';

import 'manage_data.dart';
import 'manage_delete.dart';
import 'manage_list.dart';
import 'manage_table.dart';

/// **"Manage transcripts"** on the phone: how many each source, model and
/// language holds and the room they take, and deleting a model's work, a
/// source's or one transcript, on every synced device. Pushed from
/// "Transcripts" on a phone; in its place beside the list on a tablet.
class TranscriptsManageScreen extends ConsumerStatefulWidget {
  const TranscriptsManageScreen({super.key, this.onBack});

  /// Back to "Transcripts" beside the settings list on a tablet; on a
  /// phone the page was pushed, and the bar's own arrow goes back.
  final VoidCallback? onBack;

  @override
  ConsumerState<TranscriptsManageScreen> createState() => _ManageState();
}

class _ManageState extends ConsumerState<TranscriptsManageScreen> {
  String? _language;
  TranscriptPick? _pick;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final entries = ref.watch(transcriptEntriesProvider).valueOrNull;
    final census = entries == null
        ? null
        : TranscriptCensus.of(
            entries,
            language: entries.any((e) => e.language == _language)
                ? _language
                : null,
          );
    // A pick whose transcripts all went is dropped rather than shown empty.
    final pick = switch ((_pick, census)) {
      (final p?, final c?) when c.of(p).isNotEmpty => p,
      _ => null,
    };
    void delete(List<TranscriptEntry> texts) =>
        unawaited(confirmAndDelete(context, ref, census!, texts));
    return Scaffold(
      appBar: AppBar(
        leading: widget.onBack == null
            ? null
            : BackButton(onPressed: widget.onBack),
        title: Text(l.transcriptsManage),
      ),
      body: MTReadableWidth(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            MTSpace.pagePad,
            0,
            MTSpace.pagePad,
            MTSpace.xl + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            if (census == null)
              const SizedBox.shrink()
            else if (census.all.isEmpty)
              const _Empty()
            else
              _body(context, census, pick, delete),
          ],
        ),
      ),
      // At the foot, where a thumb reaches, once there is something to
      // delete; the bar's own inset keeps it off the system buttons.
      bottomNavigationBar: pick == null || census == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(MTSpace.sm),
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: MTThemeX.of(context).palette.err,
                  ),
                  onPressed: () => delete(census.of(pick)),
                  icon: const MTIcon(MTIcons.trash, size: 18),
                  label: Text(l.transcriptsManageDeleteThese),
                ),
              ),
            ),
    );
  }

  Widget _body(
    BuildContext context,
    TranscriptCensus census,
    TranscriptPick? pick,
    ValueChanged<List<TranscriptEntry>> delete,
  ) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final titles = ref.watch(clipTitlesProvider).valueOrNull ?? const {};
    final machine = census.machineMade;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          mtMetaLine([
            '${l.transcriptsManageCount(census.count)} '
                '${l.transcriptsManageForClips(census.clips)}',
            l.transcriptsManageHere(mtFormatSmallSize(census.bytes)),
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
            onDelete: delete,
          )
        else ...[
          const SizedBox(height: MTSpace.md),
          Text(
            l.transcriptsManagePick,
            style: text.labelSmall?.copyWith(color: p.ink3),
          ),
          if (census.language == null && machine.isNotEmpty) ...[
            const SizedBox(height: MTSpace.lg),
            MTSettingFlash(
              id: 'trm.machine',
              child: Text(
                l.transcriptsManageMachine,
                style: text.titleSmall?.copyWith(color: p.ink),
              ),
            ),
            Text(
              l.transcriptsManageMachineValue(
                l.transcriptsManageCount(machine.length),
                mtFormatSmallSize(machine.fold(0, (sum, e) => sum + e.bytes)),
              ),
              style: text.bodySmall?.copyWith(color: p.ink2),
            ),
            Text(
              l.transcriptsManageMachineHint,
              style: text.labelSmall?.copyWith(color: p.ink3),
            ),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: p.err),
                onPressed: () => unawaited(
                  confirmAndDelete(
                    context,
                    ref,
                    census,
                    machine,
                    platformStays: census.all.length - machine.length,
                  ),
                ),
                icon: const MTIcon(MTIcons.trash, size: 18),
                label: Text(l.transcriptsManageDeleteDots),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final l = context.mtl;
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: MTSpace.lg),
      child: Column(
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
      ),
    );
  }
}

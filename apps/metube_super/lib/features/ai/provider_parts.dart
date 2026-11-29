import 'package:flutter/material.dart';
import 'package:mt_ai/mt_ai.dart';
import 'package:mt_ui/mt_ui.dart';

/// A card of the provider page, its heading inside on top, as the settings
/// home draws its groups.
class ProviderCard extends StatelessWidget {
  const ProviderCard({super.key, required this.children, this.title});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final x = MTThemeX.of(context);
    final p = x.palette;
    return Padding(
      padding: const EdgeInsets.only(top: MTSpace.md),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(MTRadius.card),
          border: Border.all(color: p.line, width: x.hairline),
        ),
        // A surface of its own, so a row's press shows over the card's
        // colour rather than beneath it, clipped to its corners.
        child: Material(
          type: MaterialType.transparency,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(MTRadius.card),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title case final t?)
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    MTSpace.md,
                    MTSpace.md,
                    MTSpace.md,
                    0,
                  ),
                  child: Text(
                    t,
                    style: Theme.of(context).textTheme.labelSmall!
                        .copyWith(color: p.ink3),
                  ),
                ),
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Divider(height: 1, indent: MTSpace.md, color: p.line),
                children[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// One row: its name, the setting as it stands, and a hint.
///
/// **On a phone the whole row is the button** ([onTap]), as in the
/// settings list and the system's own: it shows the press at the touch,
/// and an arrow says it opens something. Links under the text were the
/// computer's way, made for a mouse, and too small to aim at with a thumb.
class ProviderRow extends StatelessWidget {
  const ProviderRow({
    super.key,
    required this.title,
    this.value,
    this.hint,
    this.hintColor,
    this.actions = const [],
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? value;
  final String? hint;
  final Color? hintColor;
  final List<Widget> actions;

  /// A switch or a spinner, at the far end, in place of the arrow.
  final Widget? trailing;

  /// What a tap anywhere on the row does; null for a row only read.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    final text = Theme.of(context).textTheme;
    final end =
        trailing ??
        (onTap == null
            ? null
            : MTIcon(
                MTIcons.forward,
                matchTextDirection: true,
                size: 18,
                color: p.ink3,
              ));
    final row = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: MTSpace.md,
        vertical: MTSpace.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.bodyLarge?.copyWith(color: p.ink)),
                if (value case final v?)
                  Text(v, style: text.bodySmall?.copyWith(color: p.ink2)),
                if (hint case final h?)
                  Text(
                    h,
                    style: text.labelSmall?.copyWith(
                      color: hintColor ?? p.ink3,
                    ),
                  ),
                if (actions.isNotEmpty)
                  Wrap(spacing: MTSpace.md, children: actions),
              ],
            ),
          ),
          if (end case final t?) ...[const SizedBox(width: MTSpace.sm), t],
        ],
      ),
    );
    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: kMinInteractiveDimension),
        child: Align(alignment: AlignmentDirectional.centerStart, child: row),
      ),
    );
  }
}

String taskName(MTLocalizations l, AiTask t) => switch (t) {
  AiTask.summary => l.aiTaskSummary,
  AiTask.tags => l.aiTaskTags,
  AiTask.translation => l.aiTaskTranslation,
  AiTask.questions => l.aiTaskQuestions,
};

String taskCost(MTLocalizations l, AiTask t) => switch (t) {
  AiTask.summary => l.aiTaskSummaryCost,
  AiTask.tags => l.aiTaskTagsCost,
  AiTask.translation => l.aiTaskTranslationCost,
  AiTask.questions => l.aiTaskQuestionsCost,
};

String policyLine(MTLocalizations l, AiPolicy p) => switch (p) {
  AiPolicy.noTraining30Days => l.aiPolicyNoTraining30Days,
  AiPolicy.noTrainingAbuseCheck => l.aiPolicyNoTrainingAbuse,
  AiPolicy.freeKeyTrains => l.aiPolicyFreeKeyTrains,
  AiPolicy.dependsOnRoute => l.aiPolicyDependsOnRoute,
  AiPolicy.unchecked => l.aiPolicyUnchecked,
  AiPolicy.local => l.aiProviderDisclosureLocal,
};

String templateHint(MTLocalizations l, AiTemplate t) => switch (t.id) {
  'anthropic' => l.aiTemplateAnthropic,
  'openai' => l.aiTemplateOpenAi,
  'deepseek' => l.aiTemplateDeepSeek,
  'gemini' => l.aiTemplateGemini,
  'openrouter' => l.aiTemplateOpenRouter,
  'groq' => l.aiTemplateGroq,
  'ollama' => l.aiTemplateOllama,
  'lmstudio' => l.aiTemplateLmStudio,
  _ => l.aiTemplateOtherHint,
};

/// [n] with its thousands grouped.
String groupedTokens(int n) {
  final digits = n.abs().toString();
  final out = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return mtLtrRun(out.toString());
}

/// A secret field: masked, no suggestions, no learning, no copying out.
class KeyField extends StatelessWidget {
  const KeyField({
    super.key,
    required this.controller,
    this.hint,
    this.onChanged,
  });

  final TextEditingController controller;
  final String? hint;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    obscureText: true,
    autocorrect: false,
    enableSuggestions: false,
    enableIMEPersonalizedLearning: false,
    keyboardType: TextInputType.visiblePassword,
    contextMenuBuilder: (context, state) => const SizedBox.shrink(),
    textDirection: TextDirection.ltr,
    decoration: InputDecoration(hintText: hint),
    onChanged: onChanged,
  );
}

/// A line of the setup with a mark before it.
class Bullet extends StatelessWidget {
  const Bullet(this.text, {super.key, this.icon, this.color});

  final String text;
  final MTIconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = MTThemeX.of(context).palette;
    return Padding(
      padding: const EdgeInsets.only(top: MTSpace.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MTIcon(icon ?? MTIcons.info, size: 14, color: color ?? p.ink3),
          const SizedBox(width: MTSpace.sm),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

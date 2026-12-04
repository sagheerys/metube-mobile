/// AI features for MeTube Super and MeTube Ember.
///
/// Five parts so far. Reaching a model, through `provider.dart`. A clip's
/// card: its summary, key points, chapters and what it named, asked of a
/// model and checked by the app. The
/// library link: the app writes a snapshot of the clips the user chose to
/// share, and a companion MCP executable lets an
/// assistant on the same computer read them and ask for a clip to be
/// prepared, which the app does through the files they share. Speech
/// transcription's pure half: how the model is run and how its output is
/// read; the app runs the process. And reading what a clip's screen shows.
/// Lite never depends on this package, so it can never reach any of it.
library;

export 'provider.dart';
export 'src/asr/speech_voice.dart';
export 'src/asr/whisper_job.dart';
export 'src/asr/whisper_output.dart';
export 'src/ask/ask_engine.dart';
export 'src/ask/ask_models.dart';
export 'src/ask/ask_prompt.dart' show askPromptVersion;
export 'src/ask/ask_settings.dart';
export 'src/ask/library_source.dart';
export 'src/card/card_check.dart';
export 'src/card/card_copy.dart';
export 'src/card/card_from_draft.dart';
export 'src/card/card_join.dart';
export 'src/card/card_maker.dart';
export 'src/card/card_prompt.dart';
export 'src/card/card_search.dart';
export 'src/card/card_text.dart';
export 'src/card/clip_card.dart';
export 'src/course/course_blocks.dart';
export 'src/course/course_markdown.dart';
export 'src/course/course_models.dart';
export 'src/course/course_writer.dart';
export 'src/hear/clip_hearing.dart';
export 'src/hear/hear_models.dart';
export 'src/hear/hear_request.dart';
export 'src/hear/heard_clip.dart';
export 'src/hear/screen_seeing.dart';
export 'src/link/assistant_setup.dart';
export 'src/link/copy_files.dart';
export 'src/link/library_snapshot.dart';
export 'src/link/frame_pick.dart';
export 'src/link/link_files.dart';
export 'src/link/link_log.dart';
export 'src/link/link_scope.dart';
export 'src/link/look_files.dart';
export 'src/link/point_files.dart';
export 'src/link/prepare_files.dart';
export 'src/link/prepare_status.dart';
export 'src/link/save_requests.dart';
export 'src/link/style_card.dart';
export 'src/link/style_changes.dart';
export 'src/link/style_measure.dart';
export 'src/link/style_references.dart';
export 'src/link/style_shared.dart';
export 'src/link/summary_draft.dart';
export 'src/link/translation_draft.dart';
export 'src/queue/ai_batch.dart';
export 'src/queue/ai_job.dart';
export 'src/queue/ai_queue.dart';
export 'src/queue/ai_queue_runner.dart';
export 'src/screen/screen_findings.dart';
export 'src/screen/screen_languages.dart';
export 'src/screen/screen_reading.dart';
export 'src/settings/ai_connection_test.dart';
export 'src/settings/ai_provider_settings.dart';
export 'src/settings/ai_notice_rule.dart';
export 'src/settings/ai_provider_store.dart';
export 'src/settings/ai_templates.dart';
export 'src/store/ai_bad_replies.dart';
export 'src/store/ai_ledger.dart';
export 'src/store/ai_made.dart';
export 'src/store/artifact_store.dart';
export 'src/store/cards_on_text.dart';
export 'src/store/summary_bundle.dart';
export 'src/store/sync_results.dart';
export 'src/tags/auto_tag_check.dart';
export 'src/tags/auto_tag_prompt.dart';
export 'src/tags/auto_tag_run.dart';
export 'src/tags/auto_tag_store.dart';
export 'src/tags/auto_tag_view.dart';
export 'src/tags/auto_tag_words.dart';
export 'src/tags/auto_tagger.dart';
export 'src/text/text_pack.dart';
export 'src/translate/transcript_translator.dart';
export 'src/translate/translate_check.dart';
export 'src/translate/translate_choice.dart';
export 'src/translate/translate_prompt.dart';

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'mt_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class MTLocalizationsEn extends MTLocalizations {
  MTLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get about => 'About';

  @override
  String get aboutApp => 'About the app';

  @override
  String get aboutDescriptionLite =>
      'A light, fast app that downloads videos from many platforms through your MeTube server, pulls them to your device and cleans the server afterwards. It has its own player and playlists.';

  @override
  String get aboutDescriptionSuper =>
      'The server owner\'s edition: one library across server and device, streaming, tags, offline availability, batch downloads and server address switching.';

  @override
  String get activeDownloads => 'Active downloads';

  @override
  String activeDownloadsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count downloads in progress',
      one: '1 download in progress',
    );
    return '$_temp0';
  }

  @override
  String get activeDownloadsSheet => 'Active downloads';

  @override
  String get activeNow => 'Active now';

  @override
  String get addEndpoint => 'Add endpoint';

  @override
  String get addLinkFab => 'Add link';

  @override
  String get addTo => 'Add to…';

  @override
  String get addToFavorites => 'Add to favorites';

  @override
  String get addToPlaylist => 'Add to playlist';

  @override
  String get addUrl => 'Add URL';

  @override
  String addedNToServer(int count) {
    return 'Added $count to server';
  }

  @override
  String get addedToFavorites => 'Added to favorites';

  @override
  String addedToPlaylistCount(int count) {
    return '$count added to the playlist';
  }

  @override
  String get addingToServer => 'Sending to the server…';

  @override
  String get aiAllStopped => 'All stopped';

  @override
  String get aiAllStoppedBody =>
      'All AI is stopped: nothing is sent to a provider, a linked assistant reads nothing, and other work on this device waits; transcription and screen reading go on, as they send nothing. What was made stays.';

  @override
  String get aiAllStoppedBodyPhone =>
      'All AI is stopped: nothing is sent to a provider; hearing on the phone goes on, as it sends nothing. What was made stays.';

  @override
  String get aiAnswerCopied => 'Model\'s answer copied';

  @override
  String get aiAutoPerDay => 'Automatic work per day';

  @override
  String get aiAutoPerDayField => 'Clips a day';

  @override
  String get aiAutoPerDayHint =>
      'Anything beyond waits for your approval. Guards against a subscription downloading hundreds of clips at once.';

  @override
  String aiAutoPerDayValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Up to $count clips',
      one: 'Up to 1 clip',
    );
    return '$_temp0';
  }

  @override
  String get aiBackgroundText => 'Finishing AI work in the background…';

  @override
  String get aiBackgroundTitle => 'Processing';

  @override
  String get aiCapField => 'Tokens a month';

  @override
  String aiCapNear(int percent) {
    return '$percent% of this month\'s cap is spent. At the cap, AI work stops until you raise it.';
  }

  @override
  String get aiCapRaise => 'Raise the cap';

  @override
  String aiCapReached(String cap) {
    return 'This month spent its cap of $cap tokens, so no AI work is sent until you raise it or a new month begins.';
  }

  @override
  String get aiCapRemove => 'No cap';

  @override
  String get aiCapTitle => 'Monthly cap';

  @override
  String get aiChangeProviderBody =>
      'The key is bound to its provider\'s address, so it is never sent to another. You paste the new provider\'s key in the setup.';

  @override
  String get aiChangeProviderNote =>
      'What was written before stays and is not computed again.';

  @override
  String get aiChangeProviderTitle =>
      'Changing the provider clears the saved key';

  @override
  String get aiCheckKey => 'Key accepted';

  @override
  String get aiCheckKeyFailed => 'Key not accepted';

  @override
  String get aiCheckKeyLocal => 'No key needed';

  @override
  String get aiCheckModels => 'Model list read';

  @override
  String get aiCheckModelsFailed => 'No models listed';

  @override
  String aiCheckReach(String host) {
    return 'Reached $host';
  }

  @override
  String aiCheckReachFailed(String host) {
    return 'Could not reach $host';
  }

  @override
  String get aiCheckStructured => 'Structured output works';

  @override
  String get aiCheckStructuredFailed => 'No answer in the required shape';

  @override
  String get aiChooseOtherModel => 'Choose another model';

  @override
  String get aiContextField => 'Tokens';

  @override
  String get aiContextTitle => 'Model context';

  @override
  String get aiCopyAnswer => 'Copy the model\'s answer';

  @override
  String get aiCopyErrorDetails => 'Copy error details';

  @override
  String get aiDeleteKeyBody =>
      'Summaries, tags and translations from the app’s buttons stop; what was written stays.';

  @override
  String get aiDeleteKeyNote =>
      'Deleting it here does not cancel it at the provider. If you think it leaked, cancel it on the provider\'s keys page.';

  @override
  String get aiDeleteKeyTitle => 'Delete the key from this device?';

  @override
  String get aiEraseButton => 'Erase…';

  @override
  String get aiErased => 'What AI made was erased.';

  @override
  String get aiEraseEverywhere =>
      'Erased from this device and from your other devices; sync does not bring it back.';

  @override
  String get aiEraseGo => 'Erase all';

  @override
  String get aiEraseHint =>
      'Platform transcripts and the tags you added by hand are not touched.';

  @override
  String get aiEraseRow => 'Erase everything it made';

  @override
  String get aiEraseStays =>
      'Stays: the clips themselves, the platform transcripts, and the tags you added by hand. Making what was erased again costs again.';

  @override
  String get aiEraseTitle => 'Erase everything AI made?';

  @override
  String get aiEraseWhat => 'Erased:';

  @override
  String get aiErrorDetailsCopied => 'Error details copied';

  @override
  String get aiFailAiOff =>
      'All AI is stopped. Turn it back on at the top of the AI settings.';

  @override
  String get aiFailCancelled => 'Cancelled.';

  @override
  String get aiFailCertificate =>
      'The provider\'s certificate could not be checked. Check this device\'s date and time.';

  @override
  String get aiFailCutAfterSend =>
      'The answer was cut off. The provider may have counted this request.';

  @override
  String get aiFailDailyCap =>
      'Today\'s automatic work reached its cap. The rest waits for your approval.';

  @override
  String get aiFailDailyQuota =>
      'Today\'s free requests are used up. It resumes tomorrow.';

  @override
  String get aiFailInputTooLong =>
      'The clip is longer than this model can take.';

  @override
  String get aiFailKeyRejected =>
      'The provider refused the key. Check it on the provider page.';

  @override
  String get aiFailLocalInputCut =>
      'The model read only part of the text. Set the model context to what the program uses.';

  @override
  String get aiFailLocalModelMissing =>
      'No model is pulled in your local program. Pull one from it, then test again.';

  @override
  String get aiFailLocalModelTooBig =>
      'The model did not load in time. It may not fit this machine; choose a smaller one.';

  @override
  String get aiFailLocalOnly =>
      '\"Local only\" is on, and this address is outside your network.';

  @override
  String get aiFailMalformed =>
      'The model\'s answer did not come in the expected shape.';

  @override
  String aiFailModelUnavailable(String model) {
    return 'The model $model is not available. Choose another.';
  }

  @override
  String get aiFailMonthlyCap =>
      'This month reached the cap you set, so nothing was sent. Raise it on the provider page.';

  @override
  String get aiFailNotAProvider =>
      'This address does not answer as an AI provider. Check it.';

  @override
  String get aiFailOtherHost =>
      'The request was not sent: it pointed to another address than the provider’s.';

  @override
  String get aiFailOutOfCredit =>
      'Your balance at the provider ran out or reached its limit.';

  @override
  String get aiFailPlainHttp =>
      'An http address outside your network would send the text unencrypted. Use https.';

  @override
  String get aiFailPrivateClip =>
      'This clip is in a private folder or has a private tag, so it is not sent to a provider on the internet.';

  @override
  String get aiFailProviderDown => 'The provider is not answering right now.';

  @override
  String aiFailRateLimited(int seconds) {
    return 'The provider asks to slow down. It resumes in $seconds seconds.';
  }

  @override
  String get aiFailRateLimitedSoon =>
      'The provider asks to slow down. It resumes shortly.';

  @override
  String get aiFailRefused => 'The model declined this clip.';

  @override
  String get aiFailServer => 'Could not reach the server to fetch the clip.';

  @override
  String get aiFailThinkingSpent =>
      'The model spent its whole limit thinking and wrote no answer. Choose a model that does not think first.';

  @override
  String get aiFailTruncated => 'The answer stopped before it was complete.';

  @override
  String aiFailUnknown(String code) {
    return 'The provider returned an error ($code).';
  }

  @override
  String get aiFailUnreachable => 'The provider could not be reached.';

  @override
  String get aiFailUnreachableLocal =>
      'The machine running the model is off or outside your network.';

  @override
  String get aiHeldRun => 'Run them now';

  @override
  String get aiHeldSkip => 'Skip them';

  @override
  String get aiHeldTitle => 'Waiting for your approval';

  @override
  String aiHeldValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count automatic jobs past today\'s limit.',
      one: '1 automatic job past today\'s limit.',
    );
    return '$_temp0';
  }

  @override
  String get aiKeyClipboardNote =>
      'Once saved, the key is cleared from the clipboard if it is still there.';

  @override
  String get aiKeyPaste => 'Paste';

  @override
  String get aiKeyPasteNothing => 'There is no key on the clipboard.';

  @override
  String aiMadeAutoTagged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'automatic tags on $count clips',
      one: 'automatic tags on 1 clip',
    );
    return '$_temp0';
  }

  @override
  String get aiMadeNothing => 'Nothing made yet.';

  @override
  String aiMadeScreenTexts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count on-screen texts',
      one: '1 on-screen text',
    );
    return '$_temp0';
  }

  @override
  String aiMadeSummaries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count summaries',
      one: '1 summary',
    );
    return '$_temp0';
  }

  @override
  String get aiMadeTitle => 'What AI made';

  @override
  String aiMadeTranscriptions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transcriptions',
      one: '1 transcription',
    );
    return '$_temp0';
  }

  @override
  String aiMadeTranslations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count machine translations',
      one: '1 machine translation',
    );
    return '$_temp0';
  }

  @override
  String get aiMentionBook => 'book';

  @override
  String get aiMentionOnScreen => 'On screen';

  @override
  String get aiMentionOther => 'other';

  @override
  String get aiMentionPerson => 'person';

  @override
  String get aiMentionProgram => 'program';

  @override
  String get aiMentionRepository => 'repository';

  @override
  String get aiMentionService => 'service';

  @override
  String get aiMentionSystem => 'system';

  @override
  String get aiMentionTool => 'tool';

  @override
  String get aiMentionWebsite => 'website';

  @override
  String get aiModelNone => 'None chosen yet';

  @override
  String get aiModelPickerEmpty =>
      'The provider listed no models; type the name.';

  @override
  String get aiModelPickerTitle => 'Choose a model';

  @override
  String get aiModelTypeOwn => 'Type a model name';

  @override
  String get aiModelsReading => 'Reading the models from the provider…';

  @override
  String aiNoticeBatchDone(String where) {
    return 'Batch finished: $where';
  }

  @override
  String aiNoticeBatchStopped(String where) {
    return 'Batch stopped: $where';
  }

  @override
  String aiNoticeHearFailed(String title) {
    return 'Listening stopped: “$title”';
  }

  @override
  String aiNoticeHeard(String title) {
    return 'Text ready: “$title”';
  }

  @override
  String get aiNoticeHeardBody => 'Open it to read it.';

  @override
  String aiNoticeSummarised(String title) {
    return 'Summarised “$title”';
  }

  @override
  String get aiNoticeSummarisedBody => 'Open it to read the summary.';

  @override
  String aiNoticeSummaryFailed(String title) {
    return 'Summary stopped: “$title”';
  }

  @override
  String aiNoticeTagged(String title) {
    return 'Tagged “$title”';
  }

  @override
  String get aiNoticeTaggedBody => 'Open it in the library.';

  @override
  String aiNoticeTagsFailed(String title) {
    return 'Tagging stopped: “$title”';
  }

  @override
  String aiNoticeTranslateFailed(String title) {
    return 'Translation stopped: “$title”';
  }

  @override
  String aiNoticeTranslated(String title) {
    return 'Translated “$title”';
  }

  @override
  String aiNoticeTranslatedBody(String language) {
    return 'Open it to watch with $language subtitles.';
  }

  @override
  String get aiNoticesChannel => 'AI work';

  @override
  String get aiNoticesHint =>
      'When AI work takes a while and you are away from the app. Automatic work tells you only if it fails.';

  @override
  String get aiNoticesTitle => 'Processing notifications';

  @override
  String get aiPolicyDependsOnRoute =>
      'What happens to it depends on the provider a request is sent on to; those that keep it are not chosen.';

  @override
  String get aiPolicyFreeKeyTrains =>
      'With a free key, what you send trains its models and people may read it. A paid key does not.';

  @override
  String get aiPolicyNoTraining30Days =>
      'This provider\'s policy: no training on what is sent; kept for 30 days.';

  @override
  String get aiPolicyNoTrainingAbuse =>
      'This provider\'s policy: no training on what is sent; kept up to 30 days to check for abuse.';

  @override
  String get aiPolicyUnchecked =>
      'We have not checked this provider\'s policy. Read it on its own site before sending anything private.';

  @override
  String get aiPricesHint =>
      'Per million tokens, as the provider lists them. Prices change, so the app keeps none of its own.';

  @override
  String get aiPricesInput => 'Input';

  @override
  String get aiPricesNone => 'Choose a model for a job first.';

  @override
  String get aiPricesOutput => 'Output';

  @override
  String get aiPricesTitle => 'Price table';

  @override
  String aiPrivacyBoth(String folders, String tags) {
    return '$folders and $tags';
  }

  @override
  String aiPrivacyFolders(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count folders',
      one: '1 folder',
    );
    return '$_temp0';
  }

  @override
  String get aiPrivacyHint =>
      'What is sent to a provider, and what a linked assistant sees, is in your hands. Here you set aside what must not leave, see what left, and erase what was made.';

  @override
  String get aiPrivacyHintPhone =>
      'Here you set aside what must not leave, see what left your phone, and erase what was made.';

  @override
  String get aiPrivacyLinkLine =>
      'What a linked assistant sees is set on the \"Link an assistant (MCP)\" page.';

  @override
  String aiPrivacyTags(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tags',
      one: '1 tag',
    );
    return '$_temp0';
  }

  @override
  String get aiPrivacyTitle => 'Privacy';

  @override
  String get aiPrivateAdd => 'Add';

  @override
  String aiPrivateCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips set aside.',
      one: '1 clip set aside.',
      zero: 'No clip set aside yet.',
    );
    return '$_temp0';
  }

  @override
  String get aiPrivateEmptyLibrary => 'No folders or tags in the library yet.';

  @override
  String get aiPrivateFolders => 'Folders';

  @override
  String get aiPrivateHint =>
      'Nothing in them is sent to a provider on the internet, and a linked assistant never sees them, even when you ask for everything. A provider on your own network still works on them.';

  @override
  String get aiPrivateHintPhone =>
      'Nothing in them is sent to a provider on the internet. A provider on your own network still works on them.';

  @override
  String get aiPrivateNone =>
      'Nothing set aside: each clip\'s text is sent when you ask for its work.';

  @override
  String get aiPrivateNoneShort => 'Nothing set aside';

  @override
  String aiPrivatePickSum(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips will be set aside',
      one: '1 clip will be set aside',
      zero: 'No clip will be set aside',
    );
    return '$_temp0';
  }

  @override
  String aiPrivateRemove(String name) {
    return 'Take $name out of the private list';
  }

  @override
  String get aiPrivateSyncs =>
      'The list travels with sync, so it holds on your other devices too.';

  @override
  String get aiPrivateTags => 'Tags';

  @override
  String get aiPrivateTitle => 'Private folders and tags';

  @override
  String get aiProviderAdd => 'Add a provider';

  @override
  String get aiProviderAddKey => 'Add a key';

  @override
  String get aiProviderCap => 'Monthly cap';

  @override
  String get aiProviderCapHint =>
      'A warning at 80%; at the cap the queue stops until you raise it.';

  @override
  String get aiProviderCapNone => 'No cap';

  @override
  String get aiProviderChange => 'Change provider';

  @override
  String aiProviderCheckSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count models',
      one: '1 model',
    );
    return 'Key accepted · structured output works · $_temp0';
  }

  @override
  String aiProviderCheckSummaryLocal(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count models',
      one: '1 model',
    );
    return 'Structured output works · $_temp0 on the program';
  }

  @override
  String get aiProviderContext => 'Model context';

  @override
  String get aiProviderContextHint =>
      'Longer text is cut at its chapters and put back together. If you raise the context in the program, raise it here too.';

  @override
  String aiProviderContextValue(int count) {
    return '$count tokens';
  }

  @override
  String get aiProviderDeleteKey => 'Delete';

  @override
  String get aiProviderDeleteKeyLong => 'Delete the key';

  @override
  String get aiProviderDisclosure =>
      'Sent to the provider: the text of a clip you ask about, its title and its channel name. Never the video or the audio.';

  @override
  String get aiProviderDisclosureLocal =>
      'The text does not leave your network. Requests travel inside it unencrypted, so anyone watching the network sees them.';

  @override
  String get aiProviderEdit => 'Change';

  @override
  String get aiProviderHint =>
      'The service that writes summaries, tags and translations when you ask from the app\'s own buttons. You pay it by use with an API key, or run a model on your network at no cost. Linking an assistant (MCP) is another route and needs no provider.';

  @override
  String get aiProviderHintPhone =>
      'The service that writes summaries, tags and translations when you ask from the app\'s buttons. You pay it by use with an API key, or connect to a model on your network at no cost.';

  @override
  String get aiProviderKeyHint =>
      'Never shown after saving. Not part of backups or sync.';

  @override
  String get aiProviderKeyMissing => 'No key here: paste it again';

  @override
  String get aiProviderKeyMissingHint =>
      'A key is not restored from a backup or carried by sync.';

  @override
  String get aiProviderKeyNone => 'No key';

  @override
  String get aiProviderKeyNoneHint =>
      'This program asks for no key. If you put a proxy with a key in front of it, add it here.';

  @override
  String aiProviderKeySavedComputer(String date) {
    return 'Saved on this computer · added $date';
  }

  @override
  String aiProviderKeySavedPhone(String date) {
    return 'Saved on this phone · added $date';
  }

  @override
  String get aiProviderLocalOnly => 'Local only';

  @override
  String get aiProviderLocalOnlyHint =>
      'Nothing is sent except to an address on your network, judged by the address actually reached. Turning it on stops this provider, which is on the internet.';

  @override
  String get aiProviderLocalOnlyOn =>
      'On: nothing is sent outside your network.';

  @override
  String get aiProviderNoModel => 'Choose a model';

  @override
  String get aiProviderNoneBody =>
      'Add a provider and the Summarize and Translate buttons and the automatic tags work. The setup takes you step by step, creating the key included.';

  @override
  String get aiProviderNoneBodyPhone =>
      'Add a provider and the Summarize and Translate buttons work here. The setup takes you step by step.';

  @override
  String get aiProviderNoneKey =>
      'The key does not travel from the computer: paste it here too if you want the phone to write by itself.';

  @override
  String get aiProviderNoneSync =>
      'What the computer writes reaches this phone by sync, and is read here without a provider.';

  @override
  String get aiProviderNoneTitle => 'No provider yet';

  @override
  String get aiProviderNoneTitlePhone => 'No provider on this phone';

  @override
  String get aiProviderPrices => 'Price table';

  @override
  String get aiProviderReplaceKey => 'Replace';

  @override
  String get aiProviderReplaceKeyLong => 'Replace the key';

  @override
  String get aiProviderRowKey => 'Key';

  @override
  String get aiProviderRowProvider => 'Provider';

  @override
  String get aiProviderRowTest => 'Connection test';

  @override
  String get aiProviderSectionTasks => 'What it writes';

  @override
  String get aiProviderSectionUsage => 'Usage and limits';

  @override
  String get aiProviderSentEmpty => 'Nothing sent yet.';

  @override
  String aiProviderSentLine(String task, int count) {
    return '$task · $count tokens';
  }

  @override
  String get aiProviderSentLog => 'Sent log';

  @override
  String get aiProviderSubscriptionNote =>
      'Only have a Claude or ChatGPT subscription? A subscription does not include an API key. Use it through \"Link an assistant (MCP)\", with no key and no extra cost.';

  @override
  String get aiProviderTasksNote =>
      'A model for each job. Each feature is switched on from its own settings once it arrives.';

  @override
  String aiProviderTestFailed(String when) {
    return 'Failed $when';
  }

  @override
  String get aiProviderTesting => 'Testing…';

  @override
  String get aiProviderTestLoading =>
      'A local model can take a minute to load the first time.';

  @override
  String get aiProviderTestNever => 'Not tested yet';

  @override
  String get aiProviderTestNow => 'Test now';

  @override
  String aiProviderTestPassed(String when) {
    return 'Passed $when';
  }

  @override
  String get aiProviderThisMonth => 'This month';

  @override
  String get aiProviderThisMonthPhone => 'This month on this phone';

  @override
  String get aiProviderTitle => 'Provider';

  @override
  String aiProviderUsageAmount(String amount) {
    return 'About $amount by your price table.';
  }

  @override
  String get aiProviderUsageLocal => 'No cost, so no cap.';

  @override
  String get aiProviderUsageNoPrice => 'Add prices to see an amount.';

  @override
  String aiProviderUsedOfCap(String used, String cap) {
    return '$used of $cap tokens';
  }

  @override
  String aiProviderUsedTokens(String used) {
    return '$used tokens';
  }

  @override
  String get aiQueueResume => 'Resume the queue';

  @override
  String aiQueueStopped(String why) {
    return 'The queue stopped: $why';
  }

  @override
  String get aiSave => 'Save';

  @override
  String aiSearchMentionClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'in $count clips',
      one: 'in 1 clip',
    );
    return '$_temp0';
  }

  @override
  String get aiSearchMentions => 'Mentioned in clips';

  @override
  String get aiSearchSummaries => 'In summaries';

  @override
  String get aiSentAll => 'Full log';

  @override
  String get aiSentCancelled => 'Cancelled';

  @override
  String get aiSentClip => 'Clip';

  @override
  String get aiSentConnectionTest => 'Connection test';

  @override
  String get aiSentDone => 'Done';

  @override
  String get aiSentFailed => 'Sent, then failed';

  @override
  String get aiSentFoot =>
      '\"Sent, then failed\" did leave this device, and the provider may have charged for it.';

  @override
  String get aiSentHint =>
      'Every send to a provider and its outcome. No content.';

  @override
  String get aiSentHintPhone => 'From this phone · no content';

  @override
  String get aiSentHost => 'To';

  @override
  String get aiSentJob => 'Job';

  @override
  String get aiSentLead =>
      'Everything that left this device for a provider: the time, the job, the clip, the host, the tokens and the outcome. No clip text and no reply text.';

  @override
  String get aiSentOutcome => 'Outcome';

  @override
  String get aiSentTime => 'Time';

  @override
  String get aiSentTokens => 'Tokens';

  @override
  String get aiStarterAi => 'AI';

  @override
  String get aiStarterBusiness => 'Money and business';

  @override
  String get aiStarterCars => 'Cars';

  @override
  String get aiStarterCooking => 'Cooking';

  @override
  String get aiStarterDocumentary => 'Documentary';

  @override
  String get aiStarterEducation => 'Education';

  @override
  String get aiStarterEntertainment => 'Entertainment';

  @override
  String get aiStarterGaming => 'Gaming';

  @override
  String get aiStarterHealth => 'Health';

  @override
  String get aiStarterHistory => 'History';

  @override
  String get aiStarterKids => 'Kids';

  @override
  String get aiStarterLanguages => 'Languages';

  @override
  String get aiStarterMusic => 'Music';

  @override
  String get aiStarterNews => 'News';

  @override
  String get aiStarterProgramming => 'Programming';

  @override
  String get aiStarterReligion => 'Religion';

  @override
  String get aiStarterScience => 'Science';

  @override
  String get aiStarterSports => 'Sports';

  @override
  String get aiStarterTech => 'Tech';

  @override
  String get aiStarterTravel => 'Travel';

  @override
  String get aiSummarize => 'Summarize';

  @override
  String get aiSummary => 'Summary';

  @override
  String get aiSummaryAddressCopied => 'Address copied';

  @override
  String get aiSummaryAiOff =>
      'All AI is stopped. Turn it back on in Settings to summarize.';

  @override
  String get aiSummaryAssistantMark => 'From the assistant';

  @override
  String get aiSummaryBusy => 'Summarizing the clip';

  @override
  String aiSummaryByAssistant(String name, String date) {
    return 'Saved by your assistant · $name · $date';
  }

  @override
  String get aiSummaryCopied => 'Summary copied';

  @override
  String get aiSummaryCopy => 'Copy';

  @override
  String get aiSummaryCopyAddress => 'Copy the address';

  @override
  String get aiSummaryCopyInstructions => 'Copy the instructions';

  @override
  String aiSummaryCost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Summarizing it: about $count thousand tokens',
      one: 'Summarizing it: about a thousand tokens',
    );
    return '$_temp0';
  }

  @override
  String get aiSummaryCostUnder => 'Summarizing it: under a thousand tokens';

  @override
  String get aiSummaryDeleteMessage =>
      'It goes here and from your synced devices. The clip and its text stay.';

  @override
  String get aiSummaryDeleteTitle => 'Delete this summary?';

  @override
  String get aiSummaryEdit => 'Edit';

  @override
  String get aiSummaryEditTitle => 'Edit the summary';

  @override
  String get aiSummaryEditedKeep => 'Never written over without your say';

  @override
  String aiSummaryEditedLine(String date) {
    return 'You edited it · $date';
  }

  @override
  String get aiSummaryEditedMark => 'Edited by hand';

  @override
  String get aiSummaryExtra => 'Your instructions';

  @override
  String get aiSummaryExtraExample => 'Focus on the commands and tools';

  @override
  String get aiSummaryExtraHint =>
      'Sent with every summary, marked as yours. Up to 400 characters.';

  @override
  String get aiSummaryFailed => 'The summary was not made';

  @override
  String get aiSummaryFromBoth => 'From what was said and the screen text';

  @override
  String aiSummaryFromCaptions(String language) {
    return 'From the platform transcript ($language)';
  }

  @override
  String get aiSummaryFromScreen => 'From the screen text';

  @override
  String aiSummaryFromSpeech(String language) {
    return 'From a machine transcription ($language)';
  }

  @override
  String aiSummaryFromTranslation(String language) {
    return 'From a machine translation ($language)';
  }

  @override
  String get aiSummaryHas => 'Has a summary';

  @override
  String get aiSummaryInstructionsCopied => 'Instructions copied';

  @override
  String get aiSummaryInstructionsNote =>
      'Sent word for word with the clip’s text. The model’s rules are in English whatever language the summary is written in.';

  @override
  String get aiSummaryInstructionsTitle => 'The instructions sent';

  @override
  String aiSummaryJump(String time) {
    return 'Play from $time';
  }

  @override
  String get aiSummaryLength => 'Length';

  @override
  String aiSummaryLengthAt(String length) {
    return 'Length: $length';
  }

  @override
  String get aiSummaryLengthLong => 'Detailed';

  @override
  String get aiSummaryLengthLongHint => 'Seven sentences and eight key points';

  @override
  String get aiSummaryLengthMedium => 'Medium';

  @override
  String get aiSummaryLengthMediumHint => 'Four sentences and five key points';

  @override
  String get aiSummaryLengthNote =>
      'This summary is made again at the length you choose, and the next ones are written at it too.';

  @override
  String get aiSummaryLengthShort => 'Short';

  @override
  String get aiSummaryLengthShortHint => 'Two sentences and three key points';

  @override
  String get aiSummaryLengthTitle => 'Summary length';

  @override
  String aiSummaryMade(String model, String date) {
    return 'AI-generated · $model · $date';
  }

  @override
  String get aiSummaryMentions => 'Mentioned in the clip';

  @override
  String get aiSummaryNoModel =>
      'Choose a model for summaries on the provider page first.';

  @override
  String get aiSummaryNoProvider =>
      'Add a provider in Settings to summarize clips here.';

  @override
  String get aiSummaryNoText =>
      'A summary is made from the clip\'s text. Transcribe it first.';

  @override
  String get aiSummaryNoTextAction => 'Transcribe it';

  @override
  String get aiSummaryNoTextHere =>
      'A summary is made from the clip\'s text, and this phone has none for it.';

  @override
  String get aiSummaryNone => 'No summary for this clip';

  @override
  String get aiSummaryNoneYet => 'No summary for this clip yet';

  @override
  String get aiSummaryNoteEach =>
      'Nothing is summarized from here: a summary is asked for clip by clip, where its cost shows.';

  @override
  String get aiSummaryNoteKept =>
      'A summary already made stays as it is until you regenerate it.';

  @override
  String aiSummaryPart(int step, int steps) {
    return 'Part $step of $steps';
  }

  @override
  String get aiSummaryPoints => 'Key points';

  @override
  String get aiSummaryProviderPage => 'Provider page';

  @override
  String get aiSummaryRegenerate => 'Regenerate';

  @override
  String get aiSummaryReplace => 'Replace';

  @override
  String get aiSummaryReplaceMessage =>
      'A new summary is written over the one you edited.';

  @override
  String get aiSummaryReplaceTitle => 'Replace your edit?';

  @override
  String get aiSummaryScreenAfter =>
      'The screen was read after this summary, and it shows what was not said.';

  @override
  String get aiSummaryScreenAfterAction => 'Summarize it with the screen text';

  @override
  String get aiSummaryScreenNote =>
      'The screen text was read by machine and may misspell names.';

  @override
  String get aiSummaryScreenSetting => 'What is written on screen';

  @override
  String get aiSummaryScreenSettingHint =>
      'When a clip’s screen has been read, it is summarized from that and from what was said together. Sent as text, never as an image.';

  @override
  String get aiSummaryShowInstructions => 'Show the instructions';

  @override
  String get aiSummaryStale => 'The clip\'s text changed after this summary.';

  @override
  String get aiSummaryStaleAction => 'Summarize again from the current text';

  @override
  String get aiSummaryTerms => 'Names kept as written';

  @override
  String get aiSummaryTermsExample => 'e.g. RAG, Transformer, Claude Code';

  @override
  String get aiSummaryTermsHint =>
      'Tools, people and terms the summary spells exactly as you write them, even where a machine transcript misheard them.';

  @override
  String get aiSummaryTranscribeFirst =>
      'Transcribe the speech first, to summarize both';

  @override
  String aiSummaryWithScreen(String source) {
    return '$source and the screen text';
  }

  @override
  String get aiTaskQuestions => 'Questions';

  @override
  String get aiTaskQuestionsCost =>
      'One question: up to 20 thousand tokens, most far fewer';

  @override
  String get aiTaskSummary => 'Summary';

  @override
  String get aiTaskSummaryCost => 'An hour-long clip: about 9 thousand tokens';

  @override
  String get aiTaskTags => 'Automatic tags';

  @override
  String get aiTaskTagsCost => 'Many light jobs: the smaller model is enough';

  @override
  String get aiTaskTranslation => 'Translation';

  @override
  String get aiTaskTranslationCost =>
      'The dearest job: its output is as long as its input';

  @override
  String get aiTemplateAnthropic => 'Claude models';

  @override
  String get aiTemplateDeepSeek => 'Low cost, and the steadiest in our own use';

  @override
  String get aiTemplateGemini =>
      'Free, but often busy; a free key makes your texts training material that people read';

  @override
  String get aiTemplateGroq => 'Fast, with open models';

  @override
  String get aiTemplateLmStudio => 'The same, with a window of its own';

  @override
  String get aiTemplateOllama =>
      'You install it and pull its model; the app only connects to it';

  @override
  String get aiTemplateOpenAi => 'GPT models';

  @override
  String get aiTemplateOpenRouter => 'One key for many providers';

  @override
  String get aiTemplateOther => 'Another address…';

  @override
  String get aiTemplateOtherHint => 'Any server that speaks the OpenAI shape';

  @override
  String get aiUnfinishedRetry => 'Try again';

  @override
  String aiUnfinishedRow(int count, String why) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jobs: $why',
      one: '1 job: $why',
    );
    return '$_temp0';
  }

  @override
  String get aiUnfinishedSkip => 'Let them go';

  @override
  String get aiUnfinishedTitle => 'Did not finish';

  @override
  String get aiUnprotectedHolder =>
      'Whoever holds your unlocked device can spend the key through the app\'s buttons, but cannot read it.';

  @override
  String get aiUnprotectedNetwork =>
      'A provider on your own network is reached without encryption, so anyone watching the network sees its requests.';

  @override
  String get aiUnprotectedProgram =>
      'A program running under your account on this computer can read the key. A spending limit at the provider, and a key used by this app alone, limit the damage.';

  @override
  String get aiUnprotectedProvider =>
      'What the provider does with what it received, and what a linked assistant does with what it read.';

  @override
  String get aiUnprotectedProviderPhone =>
      'What the provider does with what it received.';

  @override
  String get aiUnprotectedTitle => 'What the app cannot protect';

  @override
  String get aiWizardAddLocal => 'Add the provider';

  @override
  String get aiWizardAddressBad => 'This is not an address a provider can use.';

  @override
  String get aiWizardAddressField => 'Address';

  @override
  String get aiWizardAddressFieldPhone =>
      'The program\'s address on your network';

  @override
  String get aiWizardAddressQuery =>
      'The key goes in its own field, not in the address.';

  @override
  String get aiWizardAddressTitle => 'The address';

  @override
  String get aiWizardAgree => 'Agree and add the provider';

  @override
  String get aiWizardBack => 'Back';

  @override
  String get aiWizardBeforePaste => 'Before you paste it';

  @override
  String get aiWizardChooseTitle => 'Choose the provider';

  @override
  String get aiWizardCloudGroup => 'On the internet, with a key';

  @override
  String get aiWizardDisclosureTitle => 'What leaves your device';

  @override
  String get aiWizardFeaturesOff =>
      'The features stay off after this step. You switch each one on from its own settings.';

  @override
  String get aiWizardKeyCreate => 'Create a key on the provider\'s keys page.';

  @override
  String get aiWizardKeyField => 'Paste the key';

  @override
  String get aiWizardKeyForeign => 'This looks like another provider\'s key.';

  @override
  String get aiWizardKeyNoteComputer =>
      'Kept encrypted on this computer alone, and never shown after saving. Clear the clipboard after pasting.';

  @override
  String get aiWizardKeyNotePhone =>
      'Kept encrypted on this phone alone, and never shown after saving. The keyboard does not learn it.';

  @override
  String get aiWizardKeyTitle => 'The key';

  @override
  String get aiWizardLocalAlwaysOn =>
      'For your phone to reach it too, run it on a machine that is always on and open it to the network.';

  @override
  String get aiWizardLocalGroup => 'On my network, no key';

  @override
  String get aiWizardLocalInstall =>
      'The app does not install the program or pull its models. Install it and pull a model from it first.';

  @override
  String get aiWizardLocalListens =>
      'The program listens on its own machine only until you open it to the network in its settings.';

  @override
  String get aiWizardLocalOpen =>
      'The program has no password: everyone on your network reaches it once it is opened to it.';

  @override
  String get aiWizardLocalPhoneAddress =>
      'Type the address of the machine the program runs on. localhost means the phone itself, so it does not work here.';

  @override
  String get aiWizardModelsTitle => 'A model for each job';

  @override
  String get aiWizardNext => 'Next';

  @override
  String get aiWizardNoCharge =>
      'Nothing is charged now. Every job starts when you ask, and its cost is shown first.';

  @override
  String get aiWizardNotSentBody =>
      'The video, the audio, your server\'s address, and anything in your library you did not ask about.';

  @override
  String get aiWizardNotSentTitle => 'Not sent';

  @override
  String get aiWizardOpenKeys => 'Open the keys page';

  @override
  String aiWizardPolicyTitle(String name) {
    return '$name\'s policy';
  }

  @override
  String get aiWizardProxyKey => 'Key (only if you put a proxy in front of it)';

  @override
  String get aiWizardProxyKeyHint => 'Leave it empty';

  @override
  String get aiWizardRecommended => 'Recommended';

  @override
  String get aiWizardRetest => 'Test again';

  @override
  String get aiWizardSentBody =>
      'The text of a clip you ask about, packed small, with its title, channel name and length.';

  @override
  String get aiWizardSentTitle => 'Sent to the provider';

  @override
  String aiWizardStep(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get aiWizardSubscription =>
      'A Claude or ChatGPT subscription does not include an API key. A key is created and paid for on the provider’s developer pages, and billed by use.';

  @override
  String get aiWizardSubscriptionOnly => 'I only have a subscription';

  @override
  String get aiWizardTestButton => 'Test the connection';

  @override
  String get aiWizardTestTitle => 'Connection test';

  @override
  String get aiWizardTipLimit =>
      'A spending limit at the provider itself. The app\'s cap is the second line of defence, not the first.';

  @override
  String get aiWizardTipOwnKey =>
      'A key for this app alone, not one other tools share: cancelling it stops nothing else.';

  @override
  String get aiWizardTipScope =>
      'The narrowest permission the provider allows for the key.';

  @override
  String get aiWizardTitle => 'Add a provider';

  @override
  String get aiWizardTypeModel => 'Model name';

  @override
  String get aiWizardYouSeeBody =>
      'Every send is listed in the sent log: the time, the clip and the tokens, never the content.';

  @override
  String get aiWizardYouSeeTitle => 'You see it';

  @override
  String get allDownloadsFinished => 'All downloads finished.';

  @override
  String get allFolders => 'All folders';

  @override
  String get allPlatforms => 'All platforms';

  @override
  String get alreadyInPlaylist => 'Already added';

  @override
  String get alreadySubscribed => 'This channel is already followed';

  @override
  String get appTitle => 'MeTube Super';

  @override
  String get appearanceAndLanguage => 'Appearance & language';

  @override
  String askAbout(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'about $count thousand tokens',
      one: 'about 1 thousand tokens',
    );
    return '$_temp0';
  }

  @override
  String get askAnother => 'Another question about this clip';

  @override
  String get askAnotherQuestion => 'Another question';

  @override
  String get askAnswerCopied => 'Answer copied';

  @override
  String get askClear => 'Clear conversation';

  @override
  String get askClipField => 'Ask this clip';

  @override
  String get askCost => 'Cost';

  @override
  String get askEnterToAsk => 'Enter asks. Nothing is sent before.';

  @override
  String get askFromModel => 'from the model\'s knowledge, not your library';

  @override
  String get askKeep => 'Keep conversations';

  @override
  String get askKeepHint =>
      'Off: a conversation is gone when you close the clip or the search. On keeps it on this computer only.';

  @override
  String askLibraryHere(String where) {
    return 'Searches your library on this computer, then sends only the matching excerpts to $where.';
  }

  @override
  String get askLibraryRow => 'Ask your library about this';

  @override
  String get askLibraryTitle => 'Ask your library';

  @override
  String get askLibraryType => 'Type your question after the ?';

  @override
  String askLimitsLine(String steps, String thousands) {
    return 'up to $steps and $thousands thousand tokens a question';
  }

  @override
  String get askModel => 'Model';

  @override
  String get askNoModel => 'No model yet: choose one for questions.';

  @override
  String get askNotKept =>
      'The conversation is not kept: it is gone when you close the clip.';

  @override
  String get askNotSent => 'Not sent';

  @override
  String get askNoteCited =>
      'Answers cite your clips\' transcripts, and each citation jumps to its second. Anything uncited is marked “from the model\'s knowledge, not your library”.';

  @override
  String get askNoteLocal =>
      'The search runs on this computer; only matching excerpts reach the provider.';

  @override
  String get askNoteLocalPhone =>
      'The search runs on this phone; only matching excerpts reach the provider.';

  @override
  String get askNotePrivate =>
      'Nothing from clips in your private folders and tags is sent to a provider on the internet.';

  @override
  String get askOffHint => 'Off: no question field, and nothing is sent.';

  @override
  String askPrivateBefore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nothing from $count clips in your private folders and tags.',
      one: 'Nothing from 1 clip in your private folders and tags.',
    );
    return '$_temp0';
  }

  @override
  String get askPrivateClip =>
      'This clip is in a private folder or tag, so its text is not sent to a provider on the internet. A provider on your own network can be asked about it.';

  @override
  String askPrivateNotSent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nothing was sent from $count private clips.',
      one: 'Nothing was sent from 1 private clip.',
    );
    return '$_temp0';
  }

  @override
  String askSearchOn(String thousands) {
    return 'Search on · about $thousands thousand tokens';
  }

  @override
  String get askSends => 'Sent';

  @override
  String get askSendsTo => 'To';

  @override
  String get askSendsWhat =>
      'Your question, and the excerpts the search finds in your library.';

  @override
  String get askSources => 'Citations';

  @override
  String askStepRead(String n, String of, String at) {
    return 'Step $n of $of · reading what was said at $at';
  }

  @override
  String askStepSearch(String n, String of, String query) {
    return 'Step $n of $of · searching for “$query”';
  }

  @override
  String get askSteps => 'Step limit per question';

  @override
  String get askStepsHint =>
      'A step is one search of your library or one excerpt read. At the limit it answers with what it found.';

  @override
  String askStepsValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count steps',
      one: '1 step',
    );
    return '$_temp0';
  }

  @override
  String get askStop => 'Stop';

  @override
  String askStoppedSteps(String steps) {
    return 'The search stopped at the limit of $steps steps. This is what it found so far:';
  }

  @override
  String get askStoppedTokens =>
      'The search stopped at the token limit. This is what it found so far:';

  @override
  String get askSwitchHint =>
      'An “Ask this clip” field appears in the reading room, and “Ask your library” in search (Ctrl+K).';

  @override
  String get askSwitchHintPhone =>
      'An “Ask” tab appears beside a clip’s transcript and summary, and “Ask your library about this” under the library search.';

  @override
  String get askTab => 'Ask';

  @override
  String get askThinking => 'Looking through the clip…';

  @override
  String get askTokens => 'Token limit per question';

  @override
  String get askTokensHint =>
      'It stops there even if steps remain. What is spent counts toward the month\'s usage and cap.';

  @override
  String askTokensUsed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tokens',
      one: '1 token',
    );
    return '$_temp0';
  }

  @override
  String askTokensValue(String thousands) {
    return '$thousands thousand tokens';
  }

  @override
  String assistantTranslationSourceLine(
    String assistant,
    String language,
    String date,
  ) {
    return 'Translated by $assistant from $language · $date';
  }

  @override
  String audioChannels(int count) {
    return '$count channels';
  }

  @override
  String get audioMono => 'Mono';

  @override
  String get audioOnly => 'Audio only';

  @override
  String get audioStereo => 'Stereo';

  @override
  String get authHelper => 'Leave empty for open servers (no password)';

  @override
  String get authentication => 'Authentication (optional)';

  @override
  String get autoBuilt => 'Automatic';

  @override
  String get autoCheckUpdates => 'Check automatically';

  @override
  String get autoCheckUpdatesHelp =>
      'Looks for a new version in the background about twice a day.';

  @override
  String get autoRestoreSuccess => 'Data restored from the backup.';

  @override
  String get autoRetry => 'Retry when the network returns';

  @override
  String get autoRetryHelp =>
      'Anything that failed because the network dropped is retried on its own when it returns. Server refusals are not retried: repeating them unchanged just fails again.';

  @override
  String get autoSwitchDisabledHint =>
      'Auto-switching is off, so the app uses the single Server URL from Settings.';

  @override
  String get autoTagsActAfter => 'After';

  @override
  String get autoTagsActAfterHome =>
      'Every new clip is tagged on its own once it finishes downloading.';

  @override
  String autoTagsActAfterValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Every new clip is tagged on its own once it finishes downloading, up to $count a day.',
      one: 'Every new clip is tagged on its own once it finishes downloading, up to 1 a day.',
    );
    return '$_temp0';
  }

  @override
  String get autoTagsActCost => 'Cost';

  @override
  String autoTagsActCostValue(String clips, String requests, String tokens) {
    return '$clips in $requests, about $tokens tokens.';
  }

  @override
  String get autoTagsActNotSent => 'Not sent';

  @override
  String autoTagsActNotSentValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips in your private folders and tags.',
      one: '1 clip in your private folders and tags.',
    );
    return '$_temp0';
  }

  @override
  String get autoTagsActSent => 'Sent';

  @override
  String get autoTagsActSentValue =>
      'Each clip’s title, channel, platform and folder, and a piece of its transcript when it has one.';

  @override
  String get autoTagsActTitle => 'Turn on automatic tags';

  @override
  String get autoTagsActTo => 'To';

  @override
  String get autoTagsActYours => 'Your tags';

  @override
  String get autoTagsActYoursValue =>
      'The ones you added by hand are never touched, and they are the first in the list.';

  @override
  String get autoTagsApprove => 'Tag them now';

  @override
  String autoTagsBusy(String done, String total) {
    return 'Tagging now: $done of $total';
  }

  @override
  String get autoTagsBusyHint =>
      'What is tagged shows in the library as it goes. Pausing keeps what is done.';

  @override
  String autoTagsClipCost(String tokens) {
    return 'about $tokens tokens';
  }

  @override
  String get autoTagsClipNone =>
      'No automatic tag for this clip: the model found none it was sure enough of.';

  @override
  String get autoTagsClipNote =>
      'Keeping it makes it your tag. Removing it never brings it back to this clip.';

  @override
  String autoTagsClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips',
      one: '1 clip',
    );
    return '$_temp0';
  }

  @override
  String get autoTagsCounting => 'Counting…';

  @override
  String get autoTagsDelete => 'Delete them';

  @override
  String get autoTagsDeleteHint =>
      'Erased from all your devices. Bringing them back costs the tagging again.';

  @override
  String get autoTagsDetails => 'Automatic tags';

  @override
  String get autoTagsEmberNote =>
      'Tagging the whole library, and every new clip, runs in MeTube Ember on the computer. What it tags arrives here through sync, even with this switch off.';

  @override
  String get autoTagsHere => 'Tagging from this phone';

  @override
  String get autoTagsHereHint =>
      '“Tag this clip” appears among a clip’s tags, with its cost shown first.';

  @override
  String get autoTagsHide => 'Hide them';

  @override
  String get autoTagsHideHint =>
      'They stay kept and come back when turned on, at no cost.';

  @override
  String get autoTagsInLibrary => 'In your library';

  @override
  String get autoTagsKeep => 'Keep it';

  @override
  String get autoTagsListEmpty =>
      'The list is made from your library’s titles when tagging starts.';

  @override
  String get autoTagsListFoot =>
      'A rename applies to every clip, and the old name is kept as a synonym so it does not return as a second tag.';

  @override
  String get autoTagsListNote =>
      'The model picks from this list only, up to three tags a clip.';

  @override
  String get autoTagsListShared => 'One for all your devices';

  @override
  String get autoTagsListTitle => 'Tag list';

  @override
  String get autoTagsModel => 'Model';

  @override
  String get autoTagsModelFirst => 'Choose a model for it first.';

  @override
  String get autoTagsNoModel =>
      'No model is chosen for automatic tags. Choose one in the provider page.';

  @override
  String get autoTagsNotYet => 'The library is not tagged yet.';

  @override
  String get autoTagsOffGo => 'Turn off';

  @override
  String get autoTagsOffHint =>
      'Off. Turning them on shows what is sent and what it costs before anything starts.';

  @override
  String get autoTagsOffNote =>
      'Either way: a tag you kept became yours and stays.';

  @override
  String get autoTagsOffTitle => 'Turn off automatic tags';

  @override
  String get autoTagsOffValue => 'Off';

  @override
  String get autoTagsOnValue => 'On';

  @override
  String get autoTagsOtherModel => 'Change the model';

  @override
  String get autoTagsPause => 'Pause';

  @override
  String get autoTagsPaused => 'Paused. What was tagged is kept.';

  @override
  String get autoTagsRemoveAll => 'Remove from every clip';

  @override
  String get autoTagsRemoveAllBody =>
      'It leaves the list too, so it is not given again. Your own tags are not touched.';

  @override
  String autoTagsRemoveAllTitle(String name) {
    return 'Remove “$name” from every clip?';
  }

  @override
  String get autoTagsRemoveOne => 'Remove from this clip';

  @override
  String get autoTagsRename => 'Rename';

  @override
  String get autoTagsRenameTitle => 'Rename the tag';

  @override
  String autoTagsRequests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count requests',
      one: '1 request',
    );
    return '$_temp0';
  }

  @override
  String get autoTagsResume => 'Resume';

  @override
  String get autoTagsRetag => 'Tag this clip again';

  @override
  String get autoTagsSection => 'Automatic';

  @override
  String get autoTagsSheetNote =>
      'A rename applies to every clip on all your devices. Removing it never brings it back to them.';

  @override
  String get autoTagsStatus => 'Status';

  @override
  String get autoTagsStatusHint =>
      'Those left untagged have a vague title and no transcript. Each is tried once more when a transcript arrives.';

  @override
  String get autoTagsSwitchHint =>
      'Your library is sorted by what each clip is about, then every new clip once it finishes downloading. Tags you added by hand are never touched.';

  @override
  String get autoTagsTagLibrary => 'Tag the library';

  @override
  String get autoTagsTagRest => 'Tag the rest';

  @override
  String get autoTagsTagThis => 'Tag this clip';

  @override
  String autoTagsTagged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips tagged',
      one: '1 clip tagged',
    );
    return '$_temp0';
  }

  @override
  String get autoTagsTagging => 'Tagging…';

  @override
  String get autoTagsTryFive => 'Try on five';

  @override
  String autoTagsTryFiveCost(String spent, String rest) {
    return 'What the five really cost: $spent tokens. The rest of the library is about $rest.';
  }

  @override
  String get autoTagsTryFiveLead =>
      'Five clips from your library with this model. See whether the tags fit before the rest is tagged.';

  @override
  String get autoTagsTryFiveNone => 'No tag: vague title and no transcript';

  @override
  String get autoTagsTrying => 'Tagging five clips…';

  @override
  String autoTagsUntagged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count without a tag',
      one: '1 without a tag',
    );
    return '$_temp0';
  }

  @override
  String autoTagsWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new clips wait: past today’s cap.',
      one: '1 new clip waits: past today’s cap.',
    );
    return '$_temp0';
  }

  @override
  String get autoUrlSwitching => 'Automatic URL switching';

  @override
  String get autoUrlSwitchingDesc =>
      'Connect through the local URL when it is reachable, and use external connections elsewhere';

  @override
  String get availability => 'Availability';

  @override
  String get availabilityOffline => 'Offline (local copy)';

  @override
  String get availabilityServer => 'Server (stream)';

  @override
  String get availableOfflineNow => 'Now available offline';

  @override
  String get backgroundDownload => 'Downloading files in the background…';

  @override
  String get backupNote =>
      'Includes playlists, tags, the offline index, artwork links and settings. Passwords and usernames are never backed up, and media files are not included.';

  @override
  String get backupSettings => 'Back up all data';

  @override
  String get backupSettingsSubtitle =>
      'Seven dated copies that refresh themselves. Restore any of them, or export one to share';

  @override
  String backupSuccess(Object path) {
    return 'Backup saved to: $path';
  }

  @override
  String backupsKept(int count) {
    return '$count backups kept';
  }

  @override
  String get batchCap => 'Cap';

  @override
  String batchCapValue(String tokens) {
    return '$tokens tokens remain of this month’s cap.';
  }

  @override
  String get batchClips => 'Clips';

  @override
  String batchClipsSummary(int all, int work) {
    return '$all here. $work will be summarised.';
  }

  @override
  String batchClipsTranslate(int all, int work) {
    return '$all here. $work will be translated.';
  }

  @override
  String get batchCost => 'Cost';

  @override
  String batchCostAmount(String tokens, String amount) {
    return 'About $tokens tokens, roughly $amount by your price table.';
  }

  @override
  String batchCostValue(String tokens) {
    return 'About $tokens tokens.';
  }

  @override
  String batchDone(int done, int total) {
    return 'Finished: $done of $total';
  }

  @override
  String batchDoneMissed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count clips did not finish: their text could not be read, or the provider refused them.',
      one: '1 clip did not finish: its text could not be read, or the provider refused it.',
    );
    return '$_temp0';
  }

  @override
  String get batchDownloadSelected => 'Download selected';

  @override
  String batchGoSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Summarise $count clips',
      one: 'Summarise 1 clip',
    );
    return '$_temp0';
  }

  @override
  String batchGoTranslate(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Translate $count clips',
      one: 'Translate 1 clip',
    );
    return '$_temp0';
  }

  @override
  String batchLarge(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'This job is above 50 thousand tokens, because it covers $count clips.',
      one:
          'This job is above 50 thousand tokens, because its one clip is long.',
    );
    return '$_temp0';
  }

  @override
  String batchLinePaused(int done, int total) {
    return 'Paused: $done of $total';
  }

  @override
  String get batchLinePausedNote =>
      'What finished is kept, and nothing is counted until you go on.';

  @override
  String get batchLineRunningNote =>
      'Each clip shows its result as it finishes. Close the app and it goes on from here next time.';

  @override
  String batchLineStopped(String why) {
    return 'Stopped: $why';
  }

  @override
  String batchLineSummary(int done, int total) {
    return 'Summarising: $done of $total';
  }

  @override
  String batchLineTranslate(int done, int total) {
    return 'Translating: $done of $total';
  }

  @override
  String get batchLoading => 'Reading the playlist…';

  @override
  String get batchMenu => 'AI work';

  @override
  String get batchModel => 'Model';

  @override
  String get batchNoCap =>
      'You have not set a monthly cap, so the batch is limited by nothing but its size.';

  @override
  String get batchNothing => 'Nothing here needs it.';

  @override
  String get batchNothingSelected => 'Select at least one item';

  @override
  String get batchOpenNote =>
      'It runs while the app is open. If you close it, it resumes where it stopped when you open it again.';

  @override
  String get batchPause => 'Pause';

  @override
  String batchProgress(int done, int total) {
    return '$done of $total';
  }

  @override
  String get batchResume => 'Continue';

  @override
  String get batchRetag => 'Tag the clips again…';

  @override
  String batchRetagBody(int count, String tokens) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count clips will be tagged again with the current list of tags: about $tokens tokens.',
      one:
          '1 clip will be tagged again with the current list of tags: about $tokens tokens.',
    );
    return '$_temp0';
  }

  @override
  String batchRetagDone(int done, int total) {
    return 'Tagged again: $done of $total';
  }

  @override
  String get batchRetagGo => 'Tag again';

  @override
  String get batchRetagKeep =>
      'Tags you set yourself are not touched, and a tag you refused does not come back.';

  @override
  String batchRetagLine(int done, int total) {
    return 'Tagging again: $done of $total';
  }

  @override
  String get batchRetagOff => 'Off';

  @override
  String batchRetagStopped(int done, int total) {
    return 'Stopped at $done of $total. What was tagged stays.';
  }

  @override
  String batchRetagTitle(String where) {
    return 'Tag $where again';
  }

  @override
  String get batchRuleCap => 'Rule\'s cap';

  @override
  String get batchRuleCapNote =>
      'When it is reached, the rule alone stops until next month.';

  @override
  String batchRuleCapValue(String tokens) {
    return '$tokens tokens a month';
  }

  @override
  String get batchRuleCapped => 'Its cap is spent';

  @override
  String batchRuleCostValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Worked out for each clip as it arrives. $count clips came into the folder in the last thirty days.',
      one: 'Worked out for each clip as it arrives. 1 clip came into the folder in the last thirty days.',
      zero: 'Worked out for each clip as it arrives. No clip came into the folder in the last thirty days.',
    );
    return '$_temp0';
  }

  @override
  String get batchRuleDay => 'A day';

  @override
  String batchRuleDayValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Within the daily limit on automatic work: up to $count clips a day; beyond that waits for your approval.',
      one: 'Within the daily limit on automatic work: up to 1 clip a day; beyond that waits for your approval.',
    );
    return '$_temp0';
  }

  @override
  String get batchRuleGo => 'Turn the rule on';

  @override
  String get batchRuleMenu => 'Summarise every new clip in this folder';

  @override
  String batchRuleTitle(String where) {
    return 'Summarise every new clip in $where';
  }

  @override
  String get batchRuleWhen => 'When';

  @override
  String get batchRuleWhenValue =>
      'Each new clip that comes into this folder is summarised once its text arrives, without asking.';

  @override
  String get batchRunningNow => 'Running now';

  @override
  String get batchSaveToDevice => 'Save a copy on the device';

  @override
  String batchSelectedOf(int selected, int total) {
    return '$selected of $total selected';
  }

  @override
  String get batchSetCap => 'Set a cap';

  @override
  String get batchSkipped => 'Skipped';

  @override
  String batchSkippedHad(int count) {
    return '$count already have a summary';
  }

  @override
  String batchSkippedHadLanguage(int count) {
    return '$count are in that language already';
  }

  @override
  String batchSkippedNoText(int count) {
    return '$count have no transcript';
  }

  @override
  String get batchSkippedNone => 'None';

  @override
  String batchSkippedPrivate(int count) {
    return '$count are in your private folders and tags';
  }

  @override
  String get batchStop => 'Stop the rest';

  @override
  String get batchSummarise => 'Summarise the clips…';

  @override
  String get batchThisVideoOnly => 'Download this video only';

  @override
  String get batchTitle => 'Batch download';

  @override
  String batchTitleSummary(String where) {
    return 'Summarise $where';
  }

  @override
  String batchTitleTranslate(String where, String language) {
    return 'Translate $where into $language';
  }

  @override
  String get batchTranslate => 'Translate the clips…';

  @override
  String batchTrialDone(int done, int total) {
    return 'The trial is done: $done of $total';
  }

  @override
  String get batchTrialRest => 'Do the rest…';

  @override
  String get batchTryFive => 'Try on five';

  @override
  String batchWhereFolder(String name) {
    return 'the “$name” folder';
  }

  @override
  String get batchWhereLibrary => 'the library';

  @override
  String batchWhereList(String name) {
    return 'the “$name” list';
  }

  @override
  String bitrateKbps(String value) {
    return '$value kb/s';
  }

  @override
  String bitrateMbps(String value) {
    return '$value Mb/s';
  }

  @override
  String get builtWith => 'Built with';

  @override
  String get cancel => 'Cancel';

  @override
  String get cancelSaveToDevice => 'Stop saving to the phone';

  @override
  String get changeQuality => 'Change quality';

  @override
  String get channelNameFolder => 'Named after the channel';

  @override
  String get channelUrl => 'Channel or playlist link';

  @override
  String get channelUrlHint => 'https://www.youtube.com/@name';

  @override
  String chapterCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chapters',
      one: '1 chapter',
    );
    return '$_temp0';
  }

  @override
  String chapterNumber(int number) {
    return 'Chapter $number';
  }

  @override
  String get chaptersFold => 'Hide chapters';

  @override
  String chaptersFromTranscript(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chapters from the transcript',
      one: '1 chapter from the transcript',
    );
    return '$_temp0';
  }

  @override
  String get chaptersShowAll => 'View all chapters';

  @override
  String get chaptersUnfold => 'Show chapters';

  @override
  String get checkEvery => 'How often to look';

  @override
  String get checkForUpdates => 'Check for updates';

  @override
  String get checkNow => 'Check now';

  @override
  String get checkQueued =>
      'Checking now. Anything new appears in the library.';

  @override
  String get chooseFolder => 'Choose a folder';

  @override
  String get chooseOptions => 'Options';

  @override
  String get cleaningServer => 'Cleaning up the server...';

  @override
  String get clear => 'Clear';

  @override
  String get clearLogs => 'Clear logs';

  @override
  String get clearLogsConfirm => 'Delete all diagnostic logs?';

  @override
  String get clipboardFound => 'A link is ready in your clipboard';

  @override
  String get clipboardLinkReady => 'Paste link';

  @override
  String get closePlayer => 'Close player';

  @override
  String get cloudflareAccess => 'Cloudflare Access (optional)';

  @override
  String get cloudflareAccessHelp =>
      'Only for a server behind Cloudflare Access. Create a service token in Cloudflare Zero Trust, allow it with a Service Auth policy on this server\'s address, and paste its two values here. They are sent to https addresses only.';

  @override
  String get cloudflareBothRequired =>
      'Enter both the Client ID and the Client Secret, or leave both empty';

  @override
  String get cloudflareClientId => 'Client ID';

  @override
  String get cloudflareClientSecret => 'Client Secret';

  @override
  String get cloudflareHideSecret => 'Hide the secret';

  @override
  String get cloudflareShowSecret => 'Show the secret';

  @override
  String get cloudflareTokenSaved => 'Service token saved';

  @override
  String get columnAdded => 'Added';

  @override
  String get columnLength => 'Length';

  @override
  String get compactView => 'Compact view';

  @override
  String get compatiblePlayback => 'Best playback compatibility';

  @override
  String get compatiblePlaybackHelp =>
      'Asks the server for H.264/AAC, which every phone decodes in hardware. Without it YouTube may deliver AV1, which many devices render as a garbled picture. Turning it off allows the highest resolution at the cost of compatibility.';

  @override
  String get completed => 'Completed';

  @override
  String get connectionFailed => 'Connection failed';

  @override
  String get connectionSuccessful => 'Connected. Settings saved.';

  @override
  String get continueAsAudio => 'Continue as audio';

  @override
  String get continueAsAudioBody =>
      'Keep playing this as audio from the same second?';

  @override
  String get continueAsAudioNo => 'No, stop';

  @override
  String get continueAsAudioTitle => 'Continue in the background?';

  @override
  String get cookies => 'Cookies';

  @override
  String get cookiesAbsent => 'The server has no cookies';

  @override
  String get cookiesDelete => 'Delete the cookies';

  @override
  String get cookiesDeleteBody =>
      'The server stops using them, and the platforms that needed a login will refuse again.';

  @override
  String get cookiesDeleted => 'Cookies deleted from the server';

  @override
  String get cookiesHelp =>
      'In your browser, use an extension that exports cookies in the Netscape format (one file per platform) and pick the files here. The server then uses them for every download, and yt-dlp decides when it needs them. Cookies expire, so a download that starts failing again usually means a fresh export is due.';

  @override
  String get cookiesNotNetscape =>
      'None of these files holds cookies in the Netscape format';

  @override
  String get cookiesPresent => 'The server has cookies';

  @override
  String get cookiesPrivacy =>
      'The file is sent straight to your server and never stored on this phone. It is your accounts\' sign-in material, so only ever upload it to a server you own.';

  @override
  String get cookiesReplace => 'Replace the cookies files';

  @override
  String get cookiesReplaceNote =>
      'Each upload replaces the server\'s whole cookies file. To keep several platforms, pick all their files together every time, the ones you sent before too. To pick more than one, long-press the first file.';

  @override
  String cookiesSentFor(String sites) {
    return 'Cookies sent for: $sites';
  }

  @override
  String get cookiesSubtitle =>
      'For the platforms that will not download without a login';

  @override
  String get cookiesTooLarge =>
      'That file is larger than 1 MB, which is more than the server accepts.';

  @override
  String get cookiesUnknown => 'This MeTube cannot say whether it has cookies';

  @override
  String get cookiesUpload => 'Choose cookies files';

  @override
  String get cookiesUploaded => 'Cookies sent to the server';

  @override
  String get cookiesWhat =>
      'Some platforms refuse to hand a video over unless the request looks like a signed-in browser. A cookies file exported from your browser gives the server that.';

  @override
  String get copiedToClipboard => 'Copied to clipboard';

  @override
  String copyingToPhone(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips to this phone',
      one: '1 clip to this phone',
    );
    return '$_temp0';
  }

  @override
  String get copyright => '© 2026 Yasir Sagheer';

  @override
  String get couldNotLoadPlaylist =>
      'Couldn\'t load this playlist. Check the URL and your connection.';

  @override
  String courseAboutHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'about $count hours',
      one: 'about an hour',
    );
    return '$_temp0';
  }

  @override
  String courseAboutMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'about $count minutes',
      one: 'about a minute',
    );
    return '$_temp0';
  }

  @override
  String courseBackFolder(String name) {
    return 'Folder: $name';
  }

  @override
  String courseBackList(String name) {
    return 'Playlist: $name';
  }

  @override
  String get courseBrief => 'Brief';

  @override
  String get courseBriefNotYet => 'The brief is not written yet';

  @override
  String courseCardCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cards',
      one: '1 card',
    );
    return '$_temp0';
  }

  @override
  String get courseCards => 'Review cards';

  @override
  String get courseCardsNotYet => 'The review cards are not written yet';

  @override
  String courseCite(String lesson, String at) {
    return 'Lesson $lesson · $at';
  }

  @override
  String courseCostWith(String thousands, String model) {
    return 'About $thousands thousand tokens with $model.';
  }

  @override
  String get courseExportAnki => 'Anki import file';

  @override
  String get courseExportAnkiHint => 'The review cards alone';

  @override
  String get courseExportMarkdownHint =>
      'Each lesson and moment linked to its second';

  @override
  String get courseExportPdfHint => 'To print or keep';

  @override
  String get courseFaq => 'FAQ';

  @override
  String get courseFaqNotYet => 'The FAQ is not written yet';

  @override
  String courseFromSummaries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'from the summaries of $count lessons',
      one: 'from the summary of 1 lesson',
    );
    return '$_temp0';
  }

  @override
  String get courseHideAnswer => 'Hide the answer';

  @override
  String get courseHideEntry => 'Hide course summary';

  @override
  String get courseIndex => 'Index';

  @override
  String get courseIndexNoteComputer =>
      'The index is put together from the lessons\' summaries on this computer: nothing is sent, and it costs nothing.';

  @override
  String get courseIndexNotePhone =>
      'The index is put together from the lessons\' summaries on this phone: nothing is sent, and it costs nothing.';

  @override
  String courseLessons(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lessons',
      one: '1 lesson',
    );
    return '$_temp0';
  }

  @override
  String courseMissing(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count lessons have no summary, so they are left out of the index and the guides.',
      one: '1 lesson has no summary, so it is left out of the index and the guides.',
    );
    return '$_temp0';
  }

  @override
  String get courseMissingWhere =>
      'They are summarised on the computer, or each one from its own page.';

  @override
  String get courseNeedsProvider =>
      'Writing a guide needs a provider. Set one up on the provider page.';

  @override
  String get courseNoSummary => 'No summary';

  @override
  String get courseNoneBody =>
      'A course summary is built from its lessons\' summaries. Summarise the lessons first; the index then gathers itself, at no cost.';

  @override
  String get courseNoneTitle => 'No summaries for these lessons yet';

  @override
  String get courseNotACourse => 'Not a course? Hide the button';

  @override
  String coursePrivateLeftOut(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count private lessons are left out of what is sent.',
      one: '1 private lesson is left out of what is sent.',
    );
    return '$_temp0';
  }

  @override
  String get courseRewrite => 'Write again';

  @override
  String courseRowHint(String summarised, String total) {
    return '$summarised of $total lessons have a summary';
  }

  @override
  String get courseShowAnswer => 'Show the answer';

  @override
  String get courseShowEntry => 'Show course summary';

  @override
  String get courseStale =>
      'A lesson was added or summarised after this was written.';

  @override
  String get courseStudyGuide => 'Study guide';

  @override
  String get courseStudyNotYet => 'The study guide is not written yet';

  @override
  String get courseSummariseAll => 'Summarise the lessons';

  @override
  String get courseSummariseOne => 'Summarise';

  @override
  String get courseSummariseThem => 'Summarise them';

  @override
  String courseSummarisedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count have a summary',
      one: '1 has a summary',
    );
    return '$_temp0';
  }

  @override
  String get courseTitle => 'Course summary';

  @override
  String get courseUpdate => 'Update';

  @override
  String get courseWrite => 'Write it';

  @override
  String get courseWriting => 'Writing… it takes a few seconds.';

  @override
  String courseWrittenFrom(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Written from the summaries of $count lessons; no lesson\'s text is sent.',
      one: 'Written from the summary of 1 lesson; no lesson\'s text is sent.',
    );
    return '$_temp0';
  }

  @override
  String get create => 'Create';

  @override
  String get createPlaylist => 'Create playlist';

  @override
  String get creator => 'Creator';

  @override
  String get defaultQuality => 'Default video quality';

  @override
  String get delete => 'Delete';

  @override
  String get deleteFromServer => 'Delete from server';

  @override
  String get deleteFromServerConfirm => 'Remove this item from the server?';

  @override
  String deleteMultipleConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Delete $count videos?\n\nThis will remove the files from your device.',
      one: 'Delete 1 video?\n\nThis will remove the file from your device.',
    );
    return '$_temp0';
  }

  @override
  String deletePlaylistConfirm(Object name) {
    return 'Delete \"$name\"?';
  }

  @override
  String get deleteSelected => 'Delete selected';

  @override
  String get deleteTag => 'Delete tag';

  @override
  String deleteTagConfirm(Object tag) {
    return 'Delete the tag \"$tag\" from all items? The videos themselves are not deleted.';
  }

  @override
  String get deleteVideo => 'Delete video';

  @override
  String deleteVideoConfirm(Object title) {
    return 'Delete \"$title\"?\n\nThis will remove the file from your device.';
  }

  @override
  String deletedCount(Object count) {
    return '$count deleted';
  }

  @override
  String get deletedFromServer => 'Deleted from the server';

  @override
  String deletedTitle(Object title) {
    return 'Deleted: $title';
  }

  @override
  String get deselectAll => 'Deselect all';

  @override
  String desktopAddLinks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count links',
      one: 'Add 1 link',
      zero: 'Nothing to add',
    );
    return '$_temp0';
  }

  @override
  String get desktopAddressAdd => 'Add';

  @override
  String get desktopAddressInUse => 'In use';

  @override
  String get desktopAddressInvalid => 'Not an address, or already in the list';

  @override
  String get desktopAddressNew =>
      'New address, e.g. https://metube.example.com';

  @override
  String get desktopAddressStatusNotMeTube => 'Not a MeTube server';

  @override
  String get desktopAddressStatusOk => 'Answers';

  @override
  String get desktopAddressStatusRefused => 'Refuses the password';

  @override
  String get desktopAddressStatusUnreachable => 'Not reachable';

  @override
  String get desktopAddressTest => 'Test';

  @override
  String get desktopAddressUse => 'Use';

  @override
  String get desktopAddresses => 'Addresses';

  @override
  String get desktopAddressesHint =>
      'The app uses the address you choose and never switches by itself.';

  @override
  String get desktopAskEachTime => 'Ask me every time';

  @override
  String get desktopAskEachTimeHint =>
      'Windows asks for a folder at each download.';

  @override
  String get desktopAssistantAccept => 'Accept';

  @override
  String desktopAssistantAcceptAll(int count) {
    return 'Accept those that replace nothing ($count)';
  }

  @override
  String get desktopAssistantAllow => 'Allow reading';

  @override
  String get desktopAssistantAllowOff => 'Off. No assistant can read anything.';

  @override
  String get desktopAssistantAllowOn =>
      'Works even while Ember is closed, on the library as it last stood.';

  @override
  String desktopAssistantAskNotice(String assistant) {
    return '$assistant asks you to approve';
  }

  @override
  String get desktopAssistantAskNoticeAny =>
      'Your assistant asks you to approve';

  @override
  String desktopAssistantAskNoticeMany(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count requests wait on the link page',
      one: '1 request waits on the link page',
    );
    return '$_temp0';
  }

  @override
  String get desktopAssistantChange => 'Change';

  @override
  String get desktopAssistantChoiceShared =>
      'While the link is on, the assistant can read which clips of the link scope you selected in the library, or the one open in the player, so you can say “these clips”. Private clips never reach it.';

  @override
  String get desktopAssistantChosen => 'Folders and tags I choose';

  @override
  String desktopAssistantChosenCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips chosen',
      one: '1 clip chosen',
    );
    return '$_temp0';
  }

  @override
  String get desktopAssistantClearLog => 'Clear log';

  @override
  String get desktopAssistantClipMissing =>
      'That clip is no longer in your library.';

  @override
  String get desktopAssistantCodeHint => 'Run the copied command in a terminal';

  @override
  String get desktopAssistantCopyCommand => 'Copy command';

  @override
  String get desktopAssistantCopySetup => 'Copy MCP setup';

  @override
  String get desktopAssistantDecline => 'Decline';

  @override
  String desktopAssistantDialogAfter(String name) {
    return 'Then quit $name completely and open it again.';
  }

  @override
  String desktopAssistantDialogBody(String name) {
    return 'This entry will be added to $name’s settings file, and a copy of the file is kept before it is changed.';
  }

  @override
  String get desktopAssistantDialogFile => 'File';

  @override
  String desktopAssistantDialogTitle(String name) {
    return 'Link $name';
  }

  @override
  String get desktopAssistantEmpty =>
      'Nothing chosen yet, so the assistant sees no clips.';

  @override
  String get desktopAssistantFix => 'Fix the link';

  @override
  String get desktopAssistantFoot =>
      'The assistant cannot reach your settings, your server address or its password.';

  @override
  String get desktopAssistantFullLog => 'Full log';

  @override
  String get desktopAssistantGivenNothing => 'Given nothing';

  @override
  String get desktopAssistantGone =>
      'The link file is not in the app folder. Your antivirus may have removed it.';

  @override
  String get desktopAssistantGoneHow => 'How to restore it';

  @override
  String get desktopAssistantGuide => 'Linking guide';

  @override
  String get desktopAssistantHint =>
      'Lets an assistant installed on this computer, such as Claude, search your library and read the transcripts of its clips, so you can ask about them in your own words. Read only: it cannot delete, download or change anything. What the assistant reads reaches the company that runs it.';

  @override
  String get desktopAssistantHintSave =>
      'Lets an assistant installed on this computer, such as Claude, search your library and read the transcripts of its clips, and save into it what you permit. What the assistant reads reaches the company that runs it.';

  @override
  String get desktopAssistantKeep => 'Keep the current one';

  @override
  String desktopAssistantLastContact(String time) {
    return 'Last contact $time';
  }

  @override
  String get desktopAssistantLink => 'Link';

  @override
  String get desktopAssistantLinked => 'Linked';

  @override
  String get desktopAssistantLocalModel =>
      'for a model that runs on your machine';

  @override
  String get desktopAssistantLogNote =>
      'Kept here: what was read and when. Not the content, and not what was asked.';

  @override
  String desktopAssistantMoved(String name) {
    return 'An update moved the link file, and $name still looks for it in the old place.';
  }

  @override
  String get desktopAssistantNever => 'No assistant has connected yet.';

  @override
  String get desktopAssistantNoAnswer => 'Could not answer';

  @override
  String get desktopAssistantNoFolders => 'No folders in the library yet.';

  @override
  String get desktopAssistantNoTags => 'No tags yet.';

  @override
  String get desktopAssistantNotInstalled => 'Not installed on this computer';

  @override
  String get desktopAssistantNotLinked => 'Not linked';

  @override
  String get desktopAssistantNotWritten =>
      'The assistant’s settings file could not be written.';

  @override
  String get desktopAssistantOldPlace =>
      'Looks for the link file in an old place';

  @override
  String get desktopAssistantOpenList => 'Open it';

  @override
  String get desktopAssistantOther => 'Another assistant';

  @override
  String get desktopAssistantOtherHint => 'Paste the setup into it yourself';

  @override
  String get desktopAssistantOutside => 'Asked for a clip outside your choice';

  @override
  String get desktopAssistantPending => 'Requests waiting for your approval';

  @override
  String desktopAssistantPendingAddTo(String name) {
    return 'To playlist “$name”';
  }

  @override
  String desktopAssistantPendingAlready(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count already in it',
      one: '1 already in it',
    );
    return '$_temp0';
  }

  @override
  String desktopAssistantPendingList(String name) {
    return 'Playlist “$name”';
  }

  @override
  String desktopAssistantPendingNewList(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'New playlist · $count clips',
      one: 'New playlist · 1 clip',
    );
    return '$_temp0';
  }

  @override
  String desktopAssistantPendingNewTag(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'New tag · added to $count clips',
      one: 'New tag · added to 1 clip',
    );
    return '$_temp0';
  }

  @override
  String get desktopAssistantPendingNote =>
      'Click a row to open the request with its clips. A request waits here until you decide, even if Ember is closed and opened again.';

  @override
  String desktopAssistantPendingOldList(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Existing playlist · $count new clips',
      one: 'Existing playlist · 1 new clip',
      zero: 'Existing playlist · every clip is in it already',
    );
    return '$_temp0';
  }

  @override
  String desktopAssistantPendingOldTag(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Existing tag · added to $count clips',
      one: 'Existing tag · added to 1 clip',
      zero: 'Existing tag · every clip has it already',
    );
    return '$_temp0';
  }

  @override
  String desktopAssistantPendingSummary(String title) {
    return 'Summary of “$title”';
  }

  @override
  String get desktopAssistantPendingSummaryBusy =>
      'Being summarized here · waits until it is done';

  @override
  String get desktopAssistantPendingSummaryNew => 'No summary yet';

  @override
  String get desktopAssistantPendingSummaryReplaces =>
      'Has a summary · this one would replace it';

  @override
  String desktopAssistantPendingTag(String name) {
    return 'Tag “$name”';
  }

  @override
  String desktopAssistantPendingTranslation(String title, String language) {
    return 'Translation of “$title” into $language';
  }

  @override
  String desktopAssistantPendingTranslationLines(
    String count,
    String language,
  ) {
    return 'Lines: $count · from $language';
  }

  @override
  String get desktopAssistantPendingTranslationReplaces =>
      'Has a translation by an assistant · the lines this one covers replace its own';

  @override
  String get desktopAssistantPick => 'Choose folders and tags';

  @override
  String desktopAssistantPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places',
      one: '1 place',
      zero: 'no places',
    );
    return '$_temp0';
  }

  @override
  String get desktopAssistantPoint => 'Let the assistant point at clips';

  @override
  String get desktopAssistantPointOff =>
      'Off. The assistant names clips in its answers only.';

  @override
  String get desktopAssistantPointOn =>
      'The assistant can bring MeTube Ember to the front and mark with a glow the clips it means in your library. It only points: it never deletes or changes a clip.';

  @override
  String desktopAssistantPointedBy(String assistant) {
    return 'Pointed out by $assistant';
  }

  @override
  String get desktopAssistantPointedByAny => 'Pointed out by your assistant';

  @override
  String get desktopAssistantPointedClear => 'Clear';

  @override
  String get desktopAssistantPointedNext => 'Next clip';

  @override
  String desktopAssistantPointedPosition(int at, int count) {
    return '$at of $count';
  }

  @override
  String get desktopAssistantPointedPrevious => 'Previous clip';

  @override
  String get desktopAssistantPromptCopied => 'Prompt copied';

  @override
  String get desktopAssistantPromptCopy => 'Copy';

  @override
  String get desktopAssistantPromptFind => 'Where was it said?';

  @override
  String get desktopAssistantPromptFindText =>
      'In my MeTube library, where was [the phrase] said? Give me the clips and the second of each place.';

  @override
  String get desktopAssistantPromptMake =>
      'Make a video in the style of selected clips';

  @override
  String get desktopAssistantPromptMakeText =>
      'From my MeTube library, take the clips I selected in MeTube Ember (if none is selected, three to five clips tagged [the tag]), and study their style together with the shared style card, then from their transcripts and frames: the opening, the length of the shots, the text on screen, the colours and the rhythm. Then write me a plan for a new video about [your topic] in that style: every shot with its seconds, what is said in it and what is written on screen. If you have a terminal, as in Claude Code, write the Remotion or HyperFrames code that makes it, and the ffmpeg commands it needs. The making happens on your side: MeTube gives you the clips and does not make the video.';

  @override
  String get desktopAssistantPromptSteps => 'Extract the steps';

  @override
  String get desktopAssistantPromptStepsText =>
      'From my MeTube library, take the tutorial I selected in MeTube Ember (if none is selected, the clip [its name]) and prepare it if it needs it. Read what is said in it and what is written on its screen, and look at its frames where each step is shown; look closer where the writing is small. Then write its steps as a checklist in order, each with its second, and copy exactly every command, setting, address and link written on screen. Mark anything you could not read clearly instead of guessing.';

  @override
  String get desktopAssistantPromptStudy => 'Study the series';

  @override
  String get desktopAssistantPromptStudyText =>
      'From my MeTube library, take the clips I selected in MeTube Ember as one series, in their order (if none is selected, the clips in the folder or with the tag [its name]). Read the whole transcript of each in parts. For each clip write a short summary with its key moments and their seconds; then for the whole series write ten questions to test myself, with the answers apart, and flash cards of its terms and ideas, one line on each side. Say which clip and second each answer comes from.';

  @override
  String get desktopAssistantPromptStyle => 'Analyse a clip\'s style';

  @override
  String get desktopAssistantPromptStyleText =>
      'From my MeTube library, take the clips I selected in MeTube Ember (if none is selected, the clip [its name]) and prepare each if it needs it. Read what is said in each, what is written on its screen, and its chapters, look at its frames from start to end, and ask for its style card to see the cuts, the motion, the timing of the words and the sound. Then describe their style to me: how they open, the length of their shots and the rhythm of their cuts, how text looks on screen, their colours and fonts, and how they are built. End with a short description I can use to ask for a clip in the same style.';

  @override
  String get desktopAssistantPromptSummary =>
      'Summarize it and save the summary';

  @override
  String get desktopAssistantPromptSummaryText =>
      'From my MeTube library, take the clips I selected in MeTube Ember (if none is selected, the clip [its name]). For each, read its whole transcript in parts, write a one-paragraph summary, its key points with their seconds, and the tools, sites and people it mentions, then save it in MeTube.';

  @override
  String get desktopAssistantPrompts => 'Ready prompts';

  @override
  String get desktopAssistantPromptsHint =>
      'Select clips in the library, or play one, then copy a prompt, paste it into your assistant, and fill in what is between the brackets.';

  @override
  String desktopAssistantReach(int shared, int total, int withText) {
    return '$shared of $total clips; $withText of them have a transcript to read.';
  }

  @override
  String get desktopAssistantRead => 'What the assistant read';

  @override
  String desktopAssistantReadToday(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'read $count clips today',
      one: 'read 1 clip today',
      zero: 'read nothing today',
    );
    return '$_temp0';
  }

  @override
  String get desktopAssistantReferencesList => 'Style references · a list';

  @override
  String desktopAssistantReferencesReady(int ready, int count) {
    return '$ready of $count ready';
  }

  @override
  String desktopAssistantReferencesTag(String tag) {
    return 'Style references · tag “$tag”';
  }

  @override
  String get desktopAssistantReferencesView => 'View the shared card';

  @override
  String get desktopAssistantRefused =>
      'The assistant’s settings file is damaged, so nothing was written to it.';

  @override
  String desktopAssistantReplacedSummary(String title) {
    return 'Summary of “$title” replaced';
  }

  @override
  String get desktopAssistantRestart =>
      'Restart the assistant after linking it. Phone and browser apps cannot reach this link.';

  @override
  String get desktopAssistantRisk =>
      'A clip’s text may carry instructions planted for your assistant. If the assistant has other tools that send data out, such as browsing or mail, it can be led to leak what it read from your library. The app cannot prevent this: narrow what the assistant sees, and review its tools.';

  @override
  String get desktopAssistantSave => 'Allow saving';

  @override
  String get desktopAssistantSaveAddButton => 'Add';

  @override
  String desktopAssistantSaveAddCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new clips go to the end of the playlist.',
      one: '1 new clip goes to the end of the playlist.',
      zero: 'Nothing ticked, so nothing is added.',
    );
    return '$_temp0';
  }

  @override
  String get desktopAssistantSaveAddTitle =>
      'The assistant wants to add clips to a playlist';

  @override
  String get desktopAssistantSaveBusy =>
      'This clip is being summarized here. The request waits until that is done.';

  @override
  String get desktopAssistantSaveButton => 'Save';

  @override
  String get desktopAssistantSaveChanged =>
      'This clip has a summary now. Look at the request again.';

  @override
  String get desktopAssistantSaveGone => 'That request was already decided.';

  @override
  String get desktopAssistantSaveHasTag => 'Already has the tag';

  @override
  String get desktopAssistantSaveInList => 'Already in the playlist';

  @override
  String desktopAssistantSaveListCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips, in the assistant\'s order.',
      one: '1 clip, in the assistant\'s order.',
      zero: 'Nothing ticked, so no playlist is made.',
    );
    return '$_temp0';
  }

  @override
  String get desktopAssistantSaveListTitle =>
      'The assistant wants to make a playlist';

  @override
  String get desktopAssistantSaveNever =>
      'It cannot delete or download, and never touches the server or the settings.';

  @override
  String get desktopAssistantSaveNewListNote => 'A new playlist in Playlists.';

  @override
  String get desktopAssistantSaveNewTagNote =>
      'A new tag. It shows in your tags like any tag you add yourself.';

  @override
  String get desktopAssistantSaveOff =>
      'Off. The assistant cannot ask to save anything.';

  @override
  String get desktopAssistantSaveOn =>
      'The assistant asks to save a summary it wrote, to add a tag to clips, or to make a playlist of them. Each request waits for your approval here.';

  @override
  String get desktopAssistantSaveSummaryTitle =>
      'The assistant wants to save a summary';

  @override
  String desktopAssistantSaveSummaryWarn(String date) {
    return 'This clip has a summary from $date. If you replace it, that one is kept as the previous version, and Undo brings it back.';
  }

  @override
  String desktopAssistantSaveTagCount(int count, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Added to $count of the $total clips the assistant asked for.',
      one: 'Added to 1 of the $total clips the assistant asked for.',
      zero: 'Nothing ticked, so nothing is added.',
    );
    return '$_temp0';
  }

  @override
  String get desktopAssistantSaveTagTitle => 'The assistant wants to add a tag';

  @override
  String desktopAssistantSaveTranslationMore(String count) {
    return 'Lines not shown here: $count';
  }

  @override
  String get desktopAssistantSaveTranslationNote =>
      'It is kept beside the clip’s other texts as the assistant’s translation. The platform’s text and the provider’s translation stay as they are.';

  @override
  String get desktopAssistantSaveTranslationTitle =>
      'The assistant wants to save a translation';

  @override
  String desktopAssistantSaveTranslationWarn(String date) {
    return 'This clip has a translation by an assistant in this language from $date. The lines this one covers replace those of that one, and the rest stays.';
  }

  @override
  String desktopAssistantSavedAdded(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips added to “$name”',
      one: '1 clip added to “$name”',
      zero: 'Nothing new added to “$name”',
    );
    return '$_temp0';
  }

  @override
  String desktopAssistantSavedList(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Playlist “$name” made · $count clips',
      one: 'Playlist “$name” made · 1 clip',
    );
    return '$_temp0';
  }

  @override
  String desktopAssistantSavedSummary(String title) {
    return 'Summary of “$title” saved';
  }

  @override
  String desktopAssistantSavedTag(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Tag “$name” added to $count clips',
      one: 'Tag “$name” added to 1 clip',
    );
    return '$_temp0';
  }

  @override
  String desktopAssistantSavedTranslation(String title) {
    return 'Translation of “$title” saved';
  }

  @override
  String get desktopAssistantScope => 'What the assistant sees';

  @override
  String get desktopAssistantScopeNote =>
      'Nothing else is visible to the assistant, and it has no way to reach it, even by name.';

  @override
  String get desktopAssistantShared =>
      'An assistant account shared with someone else keeps what the assistant read in its chat history, where they can see it.';

  @override
  String get desktopAssistantSomeAssistant => 'An assistant';

  @override
  String get desktopAssistantTerminal =>
      'The link scope limits what MeTube\'s tools give an assistant, but it cannot stop an assistant that runs in a terminal, such as Claude Code, from reading MeTube Ember\'s folders with your permissions on this computer. What protects you there is the permission prompts that assistant shows you.';

  @override
  String get desktopAssistantTitle => 'Link an assistant (MCP)';

  @override
  String get desktopAssistantToolCard => 'Read a clip\'s details';

  @override
  String get desktopAssistantToolChapters => 'Read a clip\'s chapters';

  @override
  String get desktopAssistantToolFind => 'Searched for clips';

  @override
  String get desktopAssistantToolLocalFetch =>
      'Asked to fetch a clip from your server';

  @override
  String get desktopAssistantToolLocalFetchCheck =>
      'Checked on fetching a clip';

  @override
  String get desktopAssistantToolLocalFile => 'Asked where a clip\'s file is';

  @override
  String get desktopAssistantToolOpen => 'Opened a clip in MeTube';

  @override
  String get desktopAssistantToolOther => 'Used a tool';

  @override
  String get desktopAssistantToolOverview => 'Library overview';

  @override
  String get desktopAssistantToolPlaylist => 'Asked to make a playlist';

  @override
  String get desktopAssistantToolReferences => 'Studied clips\' style together';

  @override
  String get desktopAssistantToolSelected => 'Read the clips you chose';

  @override
  String get desktopAssistantToolShow => 'Pointed at clips';

  @override
  String get desktopAssistantToolSpoken => 'Searched what was said';

  @override
  String get desktopAssistantToolStyleCard => 'Took a clip\'s style card';

  @override
  String get desktopAssistantToolSummary => 'Asked to save a summary';

  @override
  String get desktopAssistantPrepare =>
      'Allow preparing clips and seeing their frames';

  @override
  String get desktopAssistantPrepareOff =>
      'Off. The assistant reads only the texts already there, and sees no pictures.';

  @override
  String get desktopAssistantPrepareOn =>
      'The assistant asks to prepare a clip from your selection: Ember transcribes its speech, reads what is written on its screen, picks frames from it and measures its style: the cuts, the motion at them, the colours and the sound. The assistant then sees the frames as pictures. An assistant that works on files, such as Claude Code, can also ask for a clip to be made available offline, to work on that copy.';

  @override
  String get desktopAssistantPrepareOpen =>
      'Works only while Ember is open. A clip already prepared can be read while Ember is closed.';

  @override
  String get desktopAssistantPrepareLimit =>
      'The assistant sees frames, short bursts at the changes of scene, and numbers about the sound. It does not hear the sound itself, nor see the whole video.';

  @override
  String get desktopAssistantPrepareNoSpeech =>
      'Transcription is off. A clip with no transcript reaches the assistant with its frames and on-screen text, without its speech.';

  @override
  String get desktopAssistantPrepareAllow => 'Allow';

  @override
  String get desktopAssistantPrepareDoes => 'Does';

  @override
  String get desktopAssistantPrepareDoesText =>
      'It asks to prepare a clip from your selection. Ember fetches it from the server if it is not on this computer, transcribes its speech, reads what is written on its screen and picks its frames. An assistant that works on files on this computer can also ask Ember to make a clip available offline; the copy shows in Downloads like any other.';

  @override
  String get desktopAssistantPrepareSees => 'Sees';

  @override
  String get desktopAssistantPrepareSeesText =>
      'Frames from the clip as small pictures, with its text. They reach the company that runs the assistant.';

  @override
  String get desktopAssistantPrepareNotSees => 'Does not see';

  @override
  String get desktopAssistantPrepareNotSeesText =>
      'What is outside your selection. Nor the video itself, nor its sound.';

  @override
  String get desktopAssistantPrepareCost => 'Cost';

  @override
  String get desktopAssistantPrepareCostText =>
      'Nothing in the app. The assistant does the analysis on your plan with it, and pictures use more of its limit than text.';

  @override
  String get desktopAssistantPrepareWhen => 'When';

  @override
  String get desktopAssistantPrepareWhenText =>
      'It starts when the assistant asks, not when you click, and works only while Ember is open. Every preparation is written in “What the assistant read”.';

  @override
  String get desktopAssistantPrepareFrames => 'Frames';

  @override
  String get desktopAssistantPrepareFramesText =>
      'Kept for a while on this computer, and erased after 24 hours.';

  @override
  String get desktopAssistantPrepareKnows => 'Knows';

  @override
  String get desktopAssistantPrepareKnowsText =>
      'About the sound: how much of it is silent and how much is speech, as numbers, not sound.';

  @override
  String get desktopAssistantPrepared => 'Clips the assistant prepared';

  @override
  String get desktopAssistantPreparedErase => 'Erase temporary frames';

  @override
  String get desktopAssistantPreparedNote =>
      'Frames are temporary: erased 24 hours after preparing, and never more than 500 MB. The transcript and the on-screen text stay in your library like any other.';

  @override
  String get desktopAssistantPreparedWaiting => 'Waiting its turn';

  @override
  String desktopAssistantPreparedWorking(String step, int percent) {
    return 'Preparing now · $step · $percent%';
  }

  @override
  String get desktopAssistantPreparedStepFrames => 'taking frames';

  @override
  String get desktopAssistantPreparedStepScreen => 'reading the screen';

  @override
  String get desktopAssistantPreparedStepSpeech => 'transcribing';

  @override
  String get desktopAssistantPreparedStepStyle => 'measuring its style';

  @override
  String get desktopAssistantPreparedReady => 'Ready';

  @override
  String desktopAssistantPreparedFrameCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count frames',
      one: '1 frame',
    );
    return '$_temp0';
  }

  @override
  String desktopAssistantPreparedErasedIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'frames erased in $count hours',
      one: 'frames erased in 1 hour',
      zero: 'frames erased within the hour',
    );
    return '$_temp0';
  }

  @override
  String get desktopAssistantPreparedSoundOnly => 'sound only, no frames';

  @override
  String desktopAssistantPreparedFailed(String reason) {
    return 'Not done: $reason';
  }

  @override
  String get desktopAssistantPreparedNoSource =>
      'the clip is neither on this computer nor on the server';

  @override
  String get desktopAssistantPreparedFetch =>
      'the server did not answer while fetching the clip';

  @override
  String get desktopAssistantPreparedStopped => 'you stopped it';

  @override
  String get desktopAssistantPreparedStyleCard => 'style card';

  @override
  String get desktopAssistantPreparedClosed =>
      'Ember closed while preparing it';

  @override
  String get desktopAssistantPreparedTooMany =>
      'more than 30 requests in an hour';

  @override
  String get desktopAssistantPreparedViewCard => 'View the card';

  @override
  String get desktopAssistantPreparedStop => 'Stop';

  @override
  String get desktopAssistantPreparedRetry => 'Try again';

  @override
  String get desktopAssistantToolFrames => 'Took frames';

  @override
  String get desktopAssistantToolPrepare => 'Asked to prepare a clip';

  @override
  String get desktopAssistantToolPrepareCheck => 'Checked on preparing a clip';

  @override
  String get desktopAssistantToolTag => 'Asked to add a tag';

  @override
  String get desktopAssistantToolTranscript => 'Read part of a transcript';

  @override
  String get desktopAssistantUnlink => 'Unlink';

  @override
  String get desktopAssistantUnreadable => 'Its settings file cannot be read';

  @override
  String get desktopAssistantUseFind =>
      'Every place in the link scope where a phrase was said, with its second.';

  @override
  String get desktopAssistantUseMake =>
      'A new video in the style of the selected clips: the assistant writes the shot plan, and in Claude Code the code that makes it. MeTube does not make the video.';

  @override
  String get desktopAssistantUseSteps =>
      'A tutorial\'s steps as a checklist, with the commands and links written on its screen.';

  @override
  String get desktopAssistantUseStudy =>
      'A summary of each selected clip, questions to test yourself, and flash cards.';

  @override
  String get desktopAssistantUseStyle =>
      'How the selected clips are built: the opening, the cuts, the text on screen, the colours and the rhythm.';

  @override
  String get desktopAssistantUseTidy =>
      'Tidy the library: saved summaries, tags and playlists, each request waiting for your approval here.';

  @override
  String get desktopAssistantUses => 'What you can do with the link';

  @override
  String get desktopAssistantUsesLimits =>
      'The assistant reads the transcripts and the screen text, and sees frames as pictures. It does not hear the sound or watch the whole video. Making a video means it writes the shot plan, and in Claude Code the Remotion or ffmpeg code that runs on your computer.';

  @override
  String desktopAssistantWaiting(int count, String assistant) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count requests from $assistant await your approval',
      one: 'A request from $assistant awaits your approval',
    );
    return '$_temp0';
  }

  @override
  String desktopAssistantWaitingAny(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count requests from your assistant await your approval',
      one: 'A request from your assistant awaits your approval',
    );
    return '$_temp0';
  }

  @override
  String get desktopAssistantWaitingOpen => 'Open';

  @override
  String get desktopAssistantWhole => 'The whole library';

  @override
  String get desktopAssistants => 'Assistants on this computer';

  @override
  String get desktopBack => 'Back';

  @override
  String get desktopBackUpNow => 'Back up now';

  @override
  String get desktopBackupHint =>
      'This computer keeps its last seven backups, at least an hour apart, in its own folder.';

  @override
  String get desktopBackupsNone => 'No backup yet';

  @override
  String get desktopBrowserButton => '“To Ember” button in the browser';

  @override
  String get desktopBrowserButtonCopied =>
      'Code copied. Make a new bookmark and paste it as its address (URL).';

  @override
  String get desktopBrowserButtonCopy => 'Copy the code';

  @override
  String get desktopBrowserButtonFailed =>
      'The page could not be opened; copy the code instead.';

  @override
  String get desktopBrowserButtonHint =>
      'A button on your bookmarks bar: one click on any video\'s page opens the add dialog here with its link. Nothing is sent until you press Add.';

  @override
  String get desktopBrowserButtonName => 'To Ember';

  @override
  String get desktopBrowserButtonOpen => 'Open the setup page';

  @override
  String get desktopBrowserPageCopyInstead =>
      'If dragging does not work, make a new bookmark and paste this as its address:';

  @override
  String get desktopBrowserPageDragHint =>
      'Drag it to the bar; a click here does nothing.';

  @override
  String get desktopBrowserPageStep1 =>
      'Show the bookmarks bar if it is hidden:';

  @override
  String get desktopBrowserPageStep2 =>
      'Drag the button below onto the bar with the mouse.';

  @override
  String get desktopBrowserPageStep3 =>
      'On any video\'s page, click it: MeTube Ember opens its add dialog with the link. The first time, the browser asks whether to open the app; allow it.';

  @override
  String get desktopBrowserPageTitle =>
      'Add the “To Ember” button to your browser';

  @override
  String get desktopChangeFolder => 'Change…';

  @override
  String get desktopChannel => 'Channel';

  @override
  String get desktopChannelClips => 'In your library';

  @override
  String get desktopChannels => 'Channels';

  @override
  String get desktopChannelsInLibrary => 'Channels in your library';

  @override
  String get desktopChapters => 'Chapters';

  @override
  String get desktopCheckAll => 'Check all';

  @override
  String get desktopChooseClip => 'Select';

  @override
  String get desktopClearFilters => 'Clear filters';

  @override
  String get desktopClearFinished => 'Hide finished';

  @override
  String get desktopClearSelection => 'Clear selection';

  @override
  String get desktopCookiesPrivacy =>
      'The files go straight to your server and are never kept on this computer. They are your accounts\' sign-in material, so only ever send them to a server you own.';

  @override
  String get desktopCookiesReplaceNote =>
      'Each upload replaces the server\'s whole cookies file. To keep several platforms, choose all their files together every time, the ones you sent before too. Hold Ctrl to choose more than one.';

  @override
  String get desktopCopiedLinkAdd => 'Add…';

  @override
  String get desktopCopiedLinkTitle => 'Add this link to the server?';

  @override
  String get desktopCopyCancelled => 'Cancelled';

  @override
  String get desktopCopyFile => 'Copy file';

  @override
  String get desktopCopyFileFailed => 'The file could not be copied';

  @override
  String get desktopCopyFileLarge => 'A large file';

  @override
  String desktopCopyFileLargeMessage(String size) {
    return 'This clip is $size. It is saved to your download folder first, then copied; many chat apps refuse a file this big.';
  }

  @override
  String desktopCopyFileNoSpace(String needed, String free) {
    return 'Not enough space on the drive: the file is $needed and $free is free';
  }

  @override
  String get desktopCopyFilePreparing =>
      'Preparing the file to copy; its progress is in Downloads';

  @override
  String get desktopCopyLink => 'Copy link';

  @override
  String get desktopCopyOneClip => 'Copying takes one clip at a time';

  @override
  String get desktopCopyQueued => 'Waiting its turn';

  @override
  String get desktopCopyQuote => 'Copy with time and link';

  @override
  String get desktopDefaultQualityHint =>
      'What each add starts with; you can still change it for each link.';

  @override
  String desktopDeleteSelectedConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Delete $count clips from the server? Copies on this computer stay.',
      one: 'Delete 1 clip from the server? A copy on this computer stays.',
    );
    return '$_temp0';
  }

  @override
  String get desktopDesktopSection => 'Desktop';

  @override
  String get desktopDiscover => 'Discover MeTube Ember';

  @override
  String get desktopDiscoverAddLink => 'Paste or drop a link';

  @override
  String get desktopDiscoverAddLinkLine =>
      'Ctrl+V anywhere, or drop a link on the window, to add it.';

  @override
  String get desktopDiscoverAdding => 'Adding and sharing';

  @override
  String get desktopDiscoverAiAsk =>
      'Type a question about the clip; the answer comes from what was said, with where it was said.';

  @override
  String get desktopDiscoverAiAssistant =>
      'Ask Claude Desktop about your whole library, with no API key.';

  @override
  String get desktopDiscoverAiKey =>
      'The lines above work with a key from a provider you choose, or a model on your own computer. Two minutes to set up.';

  @override
  String get desktopDiscoverAiScreen =>
      'Links and commands written on the clip\'s screen, ready to copy.';

  @override
  String get desktopDiscoverAiSpeech =>
      'A clip with no transcript is transcribed on this computer, and nothing is sent.';

  @override
  String get desktopDiscoverAiSummary =>
      'What mattered in the clip as points, each one taking you to its moment.';

  @override
  String get desktopDiscoverAiTags =>
      'A topic tag for every clip, kept or removed with a click.';

  @override
  String get desktopDiscoverAiTranslation =>
      'Subtitles in your language over the video, for a clip that has none in it.';

  @override
  String get desktopDiscoverBrowser => 'From the browser';

  @override
  String get desktopDiscoverBrowserLine =>
      'The “To Ember” button on your bookmarks bar opens the add dialog with the page you are on.';

  @override
  String get desktopDiscoverChapters => 'Chapters';

  @override
  String get desktopDiscoverChaptersLine =>
      'A clip\'s parts, from its transcript, on its page.';

  @override
  String get desktopDiscoverChoose => 'Choose many';

  @override
  String get desktopDiscoverChooseLine =>
      'The round mark, or Ctrl or Shift with a click; then add them to a list or delete them together.';

  @override
  String get desktopDiscoverDragOut => 'Drag a clip out';

  @override
  String get desktopDiscoverDragOutLine =>
      'Onto a folder or another app, as a file.';

  @override
  String get desktopDiscoverExport => 'Export a transcript';

  @override
  String get desktopDiscoverExportLine =>
      'As text, or as SRT subtitles for another player.';

  @override
  String get desktopDiscoverHint =>
      'Everything the app can do, a line each, with its keys.';

  @override
  String get desktopDiscoverLibrary => 'The library';

  @override
  String get desktopDiscoverListening =>
      'For sound: a quiet room with the cover large, in full screen.';

  @override
  String get desktopDiscoverMini => 'Small window';

  @override
  String get desktopDiscoverMiniLine =>
      'A small card above every other window, by the clock.';

  @override
  String get desktopDiscoverPhone => 'With your phone';

  @override
  String get desktopDiscoverPhoneLine =>
      'Tags, lists and resume points, shared with MeTube Super through a folder you choose.';

  @override
  String get desktopDiscoverReading =>
      'The transcript as an article: click a sentence to hear it from there.';

  @override
  String get desktopDiscoverSaid => 'What was said';

  @override
  String get desktopDiscoverSearch => 'Search what was said';

  @override
  String get desktopDiscoverSearchLine =>
      'Find the clips where a word was spoken, not only in titles.';

  @override
  String get desktopDiscoverShortcutsLine =>
      'Every key the window answers, on one sheet.';

  @override
  String get desktopDiscoverShow => 'Show';

  @override
  String get desktopDiscoverStatsLine =>
      'The library counted: by site, channel and month.';

  @override
  String get desktopDiscoverSubtitles =>
      'The transcript over the picture, the spoken word lit up.';

  @override
  String get desktopDiscoverTheater =>
      'A larger picture that takes the side panel\'s place.';

  @override
  String get desktopDiscoverTry => 'Try it';

  @override
  String get desktopDiscoverWatching => 'Watching and listening';

  @override
  String get desktopDownloadFolder => 'Download folder';

  @override
  String get desktopDownloadFolderHint =>
      'Your own files: saved here, then the app leaves them alone.';

  @override
  String get desktopDownloadTo => 'Download…';

  @override
  String desktopDownloading(int percent) {
    return 'Downloading · $percent%';
  }

  @override
  String get desktopDownloads => 'Downloads';

  @override
  String get desktopDownloadsEmpty =>
      'Nothing is downloading. Add a link, or make a clip available offline.';

  @override
  String get desktopDragToReorder => 'Drag to reorder';

  @override
  String get desktopDropLinks => 'Drop to add';

  @override
  String get desktopEmptyLibraryMessage =>
      'Add a link, and the clip appears here once the server has it.';

  @override
  String get desktopExport => 'Export';

  @override
  String get desktopExportForPhone => 'Export for the phone';

  @override
  String get desktopExportForPhoneHint =>
      'Saves this computer\'s tags, lists and resume points, and its transcripts, as two files the phone restores. Restoring on the phone replaces its own tags and lists.';

  @override
  String get desktopExportMarkdown => 'Text (Markdown)';

  @override
  String get desktopExportPdf => 'Document (PDF)';

  @override
  String get desktopExportPhone => 'For the phone (Super\'s import)';

  @override
  String get desktopExportSrt => 'Subtitles (SRT)';

  @override
  String desktopExported(String name) {
    return 'Saved $name';
  }

  @override
  String desktopFileReadyToPaste(String name, String size) {
    return 'Ready to paste: $name · $size';
  }

  @override
  String get desktopFolderUnavailable => 'No folder available';

  @override
  String get desktopFolders => 'Folders';

  @override
  String get desktopForward => 'Forward';

  @override
  String get desktopGlobalShortcut => 'Play and pause from any app';

  @override
  String desktopGlobalShortcutHint(String keys) {
    return '$keys plays and pauses while the window is behind other apps.';
  }

  @override
  String desktopGlobalShortcutTaken(String keys) {
    return 'Another app already uses $keys.';
  }

  @override
  String get desktopHidePanel => 'Hide side panel';

  @override
  String get desktopHintShortcuts =>
      'Press ? for the keyboard shortcuts. Space plays and pauses; the arrow keys seek.';

  @override
  String get desktopHintShortcutsAction => 'Shortcuts';

  @override
  String get desktopHintTrayBody =>
      'It keeps playing from its icon by the clock. To quit, right-click the icon.';

  @override
  String get desktopHintTrayTitle => 'MeTube Ember is still running';

  @override
  String get desktopHints => 'Show tips';

  @override
  String get desktopHintsAgain => 'Show them again';

  @override
  String get desktopHintsHint =>
      'Two short tips, each shown once: the shortcuts at the first clip, the icon by the clock at the first close.';

  @override
  String get desktopImportFromPhone => 'Import from the phone…';

  @override
  String get desktopImportHint =>
      'A backup or transcripts file from MeTube Super or Lite, chosen here or dropped on the window. It is added to what is here; nothing is replaced.';

  @override
  String desktopImportedBackup(int tagged, int lists, int positions) {
    return 'Added from the phone. Tags: $tagged · lists: $lists · resume points: $positions';
  }

  @override
  String get desktopImportedNothing =>
      'Nothing new: this computer already had all of it.';

  @override
  String desktopImportedTranscripts(int count) {
    return 'Transcripts added: $count';
  }

  @override
  String desktopInLibrary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count in your library',
      one: '1 in your library',
    );
    return '$_temp0';
  }

  @override
  String get desktopKeyAddLink => 'Add the link you copied';

  @override
  String get desktopKeyFavorite => 'Add to favorites or remove';

  @override
  String get desktopKeyFullScreen =>
      'Full screen; for sound, the listening room';

  @override
  String get desktopKeyMenu => 'The clip\'s menu';

  @override
  String get desktopKeyMini => 'Small window above the others, and back';

  @override
  String get desktopKeyPlayPause => 'Play or pause';

  @override
  String get desktopKeyRepeat => 'Change repeat';

  @override
  String get desktopKeySearch => 'Search titles and what was said';

  @override
  String get desktopKeySeek => 'Back or forward 10 seconds';

  @override
  String get desktopKeyShortcuts => 'This list';

  @override
  String get desktopKeyVolume =>
      'Louder or quieter; in shorts, the previous or next one';

  @override
  String get desktopKeyZoomIn => 'Larger interface';

  @override
  String get desktopKeyZoomOut => 'Smaller interface';

  @override
  String get desktopKeyZoomReset => 'Interface at its usual size';

  @override
  String get desktopLanguageSystemHint => 'Follows the language of Windows.';

  @override
  String desktopLastArrival(String when) {
    return 'Last arrival $when';
  }

  @override
  String get desktopLess => 'Less';

  @override
  String get desktopLibraryLoading => 'Loading the library…';

  @override
  String get desktopLinkCopied => 'Link copied';

  @override
  String get desktopLinkDuplicate => 'Repeated above';

  @override
  String get desktopLinkInLibrary => 'Already in your library';

  @override
  String get desktopLinkPlaylist => 'A playlist: choose its clips';

  @override
  String get desktopLinkReady => 'Ready';

  @override
  String get desktopLinkUnsupported => 'A site this app doesn\'t know';

  @override
  String desktopLinksDropped(int limit, int count) {
    return 'Only the first $limit links are taken; $count more were left out.';
  }

  @override
  String desktopLinksFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count links',
      one: '1 link',
    );
    return '$_temp0';
  }

  @override
  String get desktopListeningClose => 'Close the listening room';

  @override
  String get desktopListeningRoom => 'Listening room';

  @override
  String get desktopLocalCopyRemoved => 'Local copy removed';

  @override
  String get desktopLogsCopied => 'Log copied, without links or addresses';

  @override
  String get desktopLogsCopy => 'Copy';

  @override
  String get desktopLogsSave => 'Save to a file';

  @override
  String get desktopMiniRestore => 'Back to the full window';

  @override
  String get desktopMiniWindow => 'Small window';

  @override
  String get desktopMore => 'More';

  @override
  String get desktopNarrowSidebar => 'Collapse sidebar';

  @override
  String get desktopNoChannelNames =>
      'Your server doesn\'t record which channel each clip came from, so this channel\'s clips can\'t be picked out. Follow it with its own folder, and whatever arrives there shows here.';

  @override
  String get desktopNoFavoritesMessage =>
      'Mark a clip as a favorite and it waits for you here.';

  @override
  String get desktopNoFavoritesTitle => 'No favorites yet';

  @override
  String get desktopNoMatchMessage => 'Clear a filter to see more.';

  @override
  String get desktopNoMatchTitle => 'Nothing matches these filters';

  @override
  String get desktopNoOfflineMessage =>
      'Choose “Make available offline” from a clip\'s menu, and it plays here without the server.';

  @override
  String get desktopNoOfflineTitle => 'Nothing kept on this computer yet';

  @override
  String get desktopNoServerMessage =>
      'Set up your MeTube server and its library appears here.';

  @override
  String get desktopNoTags =>
      'No tags yet. Tag a clip from its page and it appears here.';

  @override
  String get desktopNoTranscriptTitle => 'No transcript for this clip';

  @override
  String get desktopNotABackup =>
      'This file is not a MeTube backup or transcripts file.';

  @override
  String desktopNotWatched(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count not watched',
      one: '1 not watched',
    );
    return '$_temp0';
  }

  @override
  String get desktopNothingPlaying => 'Nothing playing';

  @override
  String get desktopNothingPlayingHint =>
      'Play a clip and its transcript, what comes next and its details appear here.';

  @override
  String get desktopNoticeSaved => 'Saved to this computer';

  @override
  String get desktopNotifyArrivalsHint =>
      'A Windows notice when new clips from the channels you follow reach the server.';

  @override
  String get desktopOfferCopiedLinks => 'Offer links I copy';

  @override
  String get desktopOfferCopiedLinksHint =>
      'When you copy a video link in another app, a notification offers to add it. Only links are looked at, and none is saved.';

  @override
  String desktopOfflineCount(int count) {
    return '$count offline';
  }

  @override
  String get desktopOfflineFolder => 'Offline folder';

  @override
  String get desktopOfflineFolderHint =>
      'Copies the app knows and plays without the server; \"Remove local copy\" deletes them.';

  @override
  String desktopOfflineProgress(int percent) {
    return 'Offline · $percent%';
  }

  @override
  String get desktopOpenChannels => 'Open channels';

  @override
  String get desktopOpenInExplorer => 'Open in Explorer';

  @override
  String get desktopOpenWith => 'Open in another player…';

  @override
  String get desktopPaletteClose => 'to close';

  @override
  String get desktopPaletteCommands => 'Commands';

  @override
  String get desktopPaletteHint =>
      'Search titles and what was said, or type > for commands';

  @override
  String desktopPaletteList(String name) {
    return 'List: $name';
  }

  @override
  String get desktopPaletteMove => 'to move';

  @override
  String get desktopPaletteOpen => 'to open';

  @override
  String get desktopPaletteRecent => 'Recently played';

  @override
  String get desktopPaletteSaid => 'Said inside clips';

  @override
  String get desktopPaletteSave => 'Save this search';

  @override
  String get desktopPaletteSaved => 'Saved searches';

  @override
  String desktopPaletteSettings(String section) {
    return 'Settings: $section';
  }

  @override
  String get desktopPaletteTitles => 'Titles';

  @override
  String get desktopPinned => 'Pinned';

  @override
  String get desktopPlayNext => 'Play next';

  @override
  String get desktopPlaysNext => 'Plays next, after this one';

  @override
  String get desktopPullAfter => 'Then download it to this computer';

  @override
  String get desktopQueueEnd => 'Nothing comes after this one';

  @override
  String desktopQuote(String text, String title, String time, String link) {
    return '“$text”\n— $title, $time\n$link';
  }

  @override
  String get desktopQuoteCopied => 'Copied with its time and link';

  @override
  String get desktopReadingBack => 'Back to the clip';

  @override
  String get desktopReadingCloseFind => 'Close the search';

  @override
  String get desktopReadingFind => 'Find in the text';

  @override
  String desktopReadingFound(int at, int count) {
    return '$at of $count';
  }

  @override
  String get desktopReadingHint =>
      'Click a sentence to hear it from there · Ctrl+F finds a word · select to copy with its time';

  @override
  String get desktopReadingNextMatch => 'Next match';

  @override
  String get desktopReadingPreviousMatch => 'Previous match';

  @override
  String get desktopReadingRoom => 'Reading room';

  @override
  String get desktopRemoveFromList => 'Remove from the list';

  @override
  String get desktopRestore => 'Restore';

  @override
  String get desktopRestoreBody =>
      'This computer\'s tags, lists and settings become what the backup holds. The server is not touched.';

  @override
  String get desktopRestoreTitle => 'Restore this backup?';

  @override
  String get desktopRestored => 'Backup restored';

  @override
  String get desktopRevealAfterDownload => 'Show in Explorer when done';

  @override
  String get desktopRevealAfterDownloadHint =>
      'When a file downloaded to this computer is done, its folder opens with the file chosen.';

  @override
  String desktopSavedIn(String folder) {
    return 'Saved in $folder';
  }

  @override
  String desktopSavedSearchDelete(String name) {
    return 'Delete the saved search “$name”? Nothing in the library changes.';
  }

  @override
  String get desktopSavedSearchName => 'Search name';

  @override
  String desktopSavingOffline(int percent) {
    return 'Saving offline · $percent%';
  }

  @override
  String desktopSavingTo(String folder) {
    return 'Saving to $folder';
  }

  @override
  String get desktopScreenAddLanguage => 'Add a language in Windows settings';

  @override
  String get desktopScreenArabicMissing =>
      'Windows\' Arabic reader is not installed, so Arabic text on screen will not be read.';

  @override
  String desktopScreenBusyPercent(int percent) {
    return 'Reading the screen · $percent%';
  }

  @override
  String get desktopScreenDelete => 'Delete the screen text';

  @override
  String get desktopScreenDeleteMessage =>
      'It is deleted from this computer. A summary made from it stays, and you can read the screen again at any time.';

  @override
  String get desktopScreenDeleteTitle => 'Delete this clip’s screen text?';

  @override
  String get desktopScreenFailedFrames =>
      'No frames could be taken from the clip.';

  @override
  String get desktopScreenFailedLanguages =>
      'No reading language is installed in Windows. Add one in Windows settings.';

  @override
  String get desktopScreenFailedReader =>
      'Windows\' text reader did not run on this computer.';

  @override
  String get desktopScreenFailedTitle => 'The screen was not read';

  @override
  String get desktopScreenGo => 'Read what is written on screen';

  @override
  String get desktopScreenHint =>
      'Reads what is written on screen in a clip: slides, commands and titles. It helps clips that explain without speaking. It is read on this computer by Windows\' own reader, and no picture is sent anywhere.';

  @override
  String get desktopScreenInstalled => 'Installed';

  @override
  String get desktopScreenLanguages => 'Reading languages installed in Windows';

  @override
  String get desktopScreenLimits =>
      'It reads writing and does not understand pictures: a drawing without words gives nothing.';

  @override
  String get desktopScreenMissing => 'Not installed';

  @override
  String get desktopScreenNoneMessage =>
      'No text was read in this clip\'s frames.';

  @override
  String get desktopScreenNoneTitle => 'No writing on screen';

  @override
  String get desktopScreenNote =>
      'A line that mixes a right-to-left script with Latin may come out in a mixed order. Commands and code are read by the English reader.';

  @override
  String get desktopScreenSaid => 'Said';

  @override
  String get desktopScreenShown => 'Screen';

  @override
  String desktopScreenSourceLine(String date) {
    return 'On-screen text · read on this computer · $date';
  }

  @override
  String get desktopScreenStarted =>
      'Reading the screen. When done, its text shows beside the transcript under “Screen”.';

  @override
  String get desktopScreenSwitch => 'Read on-screen text';

  @override
  String get desktopScreenSwitchOff =>
      'Off. Turning it on downloads nothing: the reader is part of Windows.';

  @override
  String get desktopScreenSwitchOn =>
      'Done when you ask, clip by clip, from its copy on this computer or straight from the server.';

  @override
  String get desktopScreenTitle => 'On-screen text';

  @override
  String get desktopSearch => 'Search';

  @override
  String get desktopSearchHint => 'Search titles and what was said…';

  @override
  String get desktopSearchSaved => 'Saved in the sidebar';

  @override
  String get desktopSeekBar => 'Position in the clip';

  @override
  String desktopSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
      one: '1 selected',
    );
    return '$_temp0';
  }

  @override
  String get desktopServerFolders => 'Same folders as on the server';

  @override
  String get desktopServerFoldersHint =>
      'For example, a clip in a folder called “Kids” on the server is saved in a folder of the same name here.';

  @override
  String get desktopServerPartMissing =>
      'The server isn\'t answering, so this is what it held last time.';

  @override
  String get desktopServerVersion => 'Server version';

  @override
  String get desktopSettingsFind => 'Find any setting';

  @override
  String get desktopSetupAgain => 'Set up again';

  @override
  String get desktopSetupChooseFile => 'Choose a file…';

  @override
  String get desktopSetupConnect => 'Connect';

  @override
  String get desktopSetupEnter => 'Enter the address';

  @override
  String get desktopSetupFoundNone =>
      'No MeTube server answered on these ports.';

  @override
  String get desktopSetupImport => 'Import from the phone';

  @override
  String get desktopSetupImportHint =>
      'Choose a MeTube Super backup: its server address is offered here, and its tags and lists are added.';

  @override
  String get desktopSetupLater => 'Later';

  @override
  String get desktopSetupNeedsPassword => 'Needs a password';

  @override
  String get desktopSetupNoServer => 'No server yet?';

  @override
  String get desktopSetupPorts => 'Ports';

  @override
  String get desktopSetupSearch => 'Search my network';

  @override
  String get desktopSetupSearchHint =>
      'Looks for MeTube on this computer\'s network, only when you click.';

  @override
  String desktopSetupSearching(int percent) {
    return 'Searching… $percent%';
  }

  @override
  String get desktopSetupTitle => 'Connect to your MeTube server';

  @override
  String get desktopSharedCardColours => 'Colours';

  @override
  String get desktopSharedCardEachWord => 'each word';

  @override
  String get desktopSharedCardFirstChange => 'First scene change';

  @override
  String desktopSharedCardInMost(int count, int of) {
    return 'in $count of $of';
  }

  @override
  String get desktopSharedCardLead =>
      'The clips\' numbers side by side, and what they agree on. The assistant writes the style in words from them.';

  @override
  String get desktopSharedCardLinesOnly => 'lines only';

  @override
  String get desktopSharedCardNoChange => 'none';

  @override
  String desktopSharedCardNotReady(String which) {
    return 'Not ready yet: $which. The card fills in as they finish.';
  }

  @override
  String get desktopSharedCardNote =>
      'Ember works out the shared column: the range of each number and what most clips agree on. It does not judge quality.';

  @override
  String desktopSharedCardPercent(String value) {
    return '$value%';
  }

  @override
  String desktopSharedCardRange(String least, String most) {
    return '$least–$most';
  }

  @override
  String get desktopSharedCardScene => 'Average scene';

  @override
  String get desktopSharedCardScreen => 'New writing a minute';

  @override
  String desktopSharedCardSeconds(String value) {
    return '$value s';
  }

  @override
  String get desktopSharedCardShared => 'Shared';

  @override
  String get desktopSharedCardSpeech => 'Speech';

  @override
  String get desktopSharedCardTiming => 'Word timing';

  @override
  String get desktopSharedCardTitle => 'Shared style';

  @override
  String get desktopSharedCardWords => 'Words a second';

  @override
  String get desktopShortcutsApp => 'App';

  @override
  String get desktopShortcutsClip => 'On a chosen clip';

  @override
  String get desktopShortcutsPlayback => 'Playing';

  @override
  String get desktopShortcutsTitle => 'Keyboard shortcuts';

  @override
  String get desktopShortcutsWindow => 'Window';

  @override
  String get desktopShortsHint =>
      '↑ ↓ or the wheel for the next short · double-click to favorite';

  @override
  String get desktopShowInFolder => 'Show in folder';

  @override
  String get desktopShowPanel => 'Show side panel';

  @override
  String desktopSpeechAboutHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'about $count hours',
      one: 'about an hour',
    );
    return '$_temp0';
  }

  @override
  String desktopSpeechAboutMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'about $count minutes',
      one: 'about a minute',
    );
    return '$_temp0';
  }

  @override
  String get desktopSpeechAgain => 'Download again';

  @override
  String get desktopSpeechBadFile =>
      'The downloaded file did not match its fingerprint, so it was deleted. The download may have been cut, or the file tampered with.';

  @override
  String get desktopSpeechBusy => 'Transcribing speech';

  @override
  String desktopSpeechDeleteMessage(String size) {
    return 'It is removed from this computer ($size). The transcripts it wrote stay.';
  }

  @override
  String get desktopSpeechDeleteModel => 'Delete model';

  @override
  String desktopSpeechDeleteTitle(String model) {
    return 'Delete the $model model?';
  }

  @override
  String get desktopSpeechDiskFull =>
      'There is no room on the disk for the model.';

  @override
  String get desktopSpeechDone => 'Transcribed';

  @override
  String get desktopSpeechDownload => 'Download';

  @override
  String get desktopSpeechDownloaded => 'Downloaded';

  @override
  String desktopSpeechEntryQueued(String model, int count) {
    return '$model · $count queued';
  }

  @override
  String desktopSpeechEta(String time) {
    return '$time on this computer';
  }

  @override
  String get desktopSpeechFailedAudio =>
      'Its sound could not be read from the server or the file.';

  @override
  String get desktopSpeechFailedCrashed =>
      'The engine stopped before it finished.';

  @override
  String get desktopSpeechFailedEngine =>
      'The engine\'s files are missing or do not match their fingerprints. Download the model again.';

  @override
  String get desktopSpeechFailedModel =>
      'The model is not on this computer. Download it on the Transcription page.';

  @override
  String get desktopSpeechFailedNoSource =>
      'The clip is not on this computer, and the server cannot be reached.';

  @override
  String get desktopSpeechFailedTitle => 'Transcription did not finish';

  @override
  String get desktopSpeechFetchFailed =>
      'The download stopped. Downloading again carries on from where it stopped.';

  @override
  String get desktopSpeechFetchNote =>
      'Picks up where it left off if cut, and is checked before use.';

  @override
  String desktopSpeechFetching(String model, String received, String total) {
    return 'Downloading the $model model · $received of $total';
  }

  @override
  String get desktopSpeechGo => 'Transcribe speech';

  @override
  String get desktopSpeechHeld => 'Paused while a clip plays';

  @override
  String get desktopSpeechHint =>
      'Turns what is said in a clip into timed text, for clips whose platform gives none, like most Instagram and TikTok clips. It runs on this computer; the audio never leaves it. The text reaches your phone through sync.';

  @override
  String get desktopSpeechHonest =>
      'Accuracy varies with the language and how clearly it is spoken: widely spoken languages come out well; dialects and noisy recordings are often wrong. The text suits search and summaries, and may not suit on-screen subtitles without a review.';

  @override
  String get desktopSpeechModel => 'Model';

  @override
  String get desktopSpeechModelAccurate => 'Most accurate';

  @override
  String get desktopSpeechModelAccurateHint =>
      'Closest to what was said, in any language and its dialects. Without a graphics card it takes about twice the clip\'s length.';

  @override
  String get desktopSpeechModelFast => 'Faster';

  @override
  String get desktopSpeechModelFastHint =>
      'About twice as fast. English is as good; other languages come out with more mistakes.';

  @override
  String get desktopSpeechNoTranscriptMessage => 'Its platform gave none.';

  @override
  String get desktopSpeechNoticeDone => 'Transcription finished';

  @override
  String desktopSpeechPace(String time) {
    return 'On this computer: a ten-minute clip takes $time. Measured over the last five clips.';
  }

  @override
  String get desktopSpeechPaceNone =>
      'The speed on this computer is measured after the first clip.';

  @override
  String get desktopSpeechPauseQueue => 'Pause queue';

  @override
  String get desktopSpeechPlace => 'Where models are kept';

  @override
  String get desktopSpeechQueue => 'Queue';

  @override
  String get desktopSpeechQueueEmpty => 'No clips are waiting.';

  @override
  String get desktopSpeechQueued => 'Waiting in the queue';

  @override
  String get desktopSpeechResumeQueue => 'Resume queue';

  @override
  String desktopSpeechRunning(int percent) {
    return 'Transcribing · $percent%';
  }

  @override
  String desktopSpeechRunningLeft(int percent, String time) {
    return 'Transcribing · $percent% · $time left';
  }

  @override
  String get desktopSpeechSilentMessage => 'It holds music or silence.';

  @override
  String get desktopSpeechSilentTitle => 'No speech in this clip';

  @override
  String desktopSpeechSourceLine(String model, String date) {
    return 'Machine transcription · $model model · $date';
  }

  @override
  String get desktopSpeechSwitch => 'Transcribe on this computer';

  @override
  String get desktopSpeechSwitchOff =>
      'Off. Turning it on downloads a model you choose.';

  @override
  String get desktopSpeechSwitchOn =>
      'Runs only while the app is open, and steps aside when you play a clip.';

  @override
  String get desktopSpeechTextDelete => 'Delete the transcript';

  @override
  String get desktopSpeechTextDeleteMessage =>
      'What the speech model wrote down from this clip is deleted from this computer and the sync folder. A summary made from it stays, and you can transcribe the clip again.';

  @override
  String get desktopSpeechTextDeleteTitle => 'Delete this clip’s transcript?';

  @override
  String get desktopSpeechTitle => 'Transcription';

  @override
  String get desktopSpeechWaiting => 'Waiting';

  @override
  String get desktopSpeechWhen => 'When to transcribe';

  @override
  String get desktopSpeechWhenAsked => 'When I ask for a clip';

  @override
  String get desktopSpeechWhenNew => 'Every new clip without a transcript';

  @override
  String get desktopSpeechWhenNewHint =>
      'Joins the queue by itself once downloaded';

  @override
  String get desktopStartWithWindows => 'Start with Windows';

  @override
  String get desktopStartWithWindowsHint =>
      'Opens when you sign in: in the tray when it keeps playing there, otherwise minimized.';

  @override
  String get desktopStartWithWindowsRefused =>
      'Windows did not let the app start with it.';

  @override
  String get desktopStats => 'Library statistics';

  @override
  String desktopStatsAboutAmount(String amount) {
    return 'about $amount';
  }

  @override
  String get desktopStatsAi => 'AI in your library';

  @override
  String get desktopStatsAiOff => 'AI is off';

  @override
  String get desktopStatsAiOffBody =>
      'AI work is stopped from its switch in Settings. What was made before is kept.';

  @override
  String get desktopStatsAiOptional => 'AI features, if you want them';

  @override
  String get desktopStatsAiOptionalBody =>
      'Summarize, translate and tag your clips with your own key, or link your assistant without one. Optional, and the app is complete without it.';

  @override
  String get desktopStatsByChannel => 'By channel';

  @override
  String get desktopStatsByMonth => 'By month added';

  @override
  String get desktopStatsBySite => 'By site';

  @override
  String get desktopStatsClips => 'Clips';

  @override
  String get desktopStatsHint =>
      'What the library holds, and what may deserve a look. Nothing is deleted from here.';

  @override
  String desktopStatsHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count hours',
      one: '1 hour',
      zero: 'Under an hour',
    );
    return '$_temp0';
  }

  @override
  String get desktopStatsLargest => 'The largest:';

  @override
  String desktopStatsLastAt(String at) {
    return 'last at $at';
  }

  @override
  String get desktopStatsLatest => 'The latest:';

  @override
  String get desktopStatsLength => 'Running time';

  @override
  String get desktopStatsLink => 'Statistics';

  @override
  String get desktopStatsNeverPlayed => 'Never played here';

  @override
  String get desktopStatsNewest => 'The newest:';

  @override
  String get desktopStatsNotFinished => 'Not finished';

  @override
  String desktopStatsOfClips(int total, int done) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done of $total clips',
      one: '$done of 1 clip',
    );
    return '$_temp0';
  }

  @override
  String get desktopStatsOtherChannels => 'Other channels';

  @override
  String desktopStatsRestCost(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'about $count thousand tokens for the rest',
      one: 'about a thousand tokens for the rest',
    );
    return '$_temp0';
  }

  @override
  String get desktopStatsRoom => 'Room taken';

  @override
  String get desktopStatsSummarizeRest => 'Summarize the rest';

  @override
  String get desktopStatsSummarized => 'Summarized';

  @override
  String get desktopStatsTagRest => 'Tag the rest';

  @override
  String desktopStatsTaggedLine(int tagged, int untagged) {
    return '$tagged tagged · $untagged untagged';
  }

  @override
  String get desktopStatsThisMonth => 'This month';

  @override
  String get desktopStatsTopTags => 'Top tags';

  @override
  String get desktopStatsUnnamed => 'No channel named';

  @override
  String get desktopStatsWithText => 'With a transcript';

  @override
  String get desktopStatsWithoutText => 'Without a transcript';

  @override
  String get desktopStatsWorthALook => 'Worth a look';

  @override
  String desktopStyleCardBursts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bursts',
      one: '1 burst',
    );
    return '$_temp0 at the opening and the clearest changes, six frames from one second each';
  }

  @override
  String get desktopStyleCardBurstsNote =>
      'Each burst reaches the assistant as one picture, so it sees a change that lasts a third of a second.';

  @override
  String desktopStyleCardChanges(int count, String seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count changes of scene',
      one: '1 change of scene',
      zero: 'No change of scene',
    );
    return '$_temp0 in $seconds s';
  }

  @override
  String get desktopStyleCardColoursLabel => 'Colours';

  @override
  String get desktopStyleCardGone =>
      'This card was erased with the clip\'s frames.';

  @override
  String get desktopStyleCardLead =>
      'What the assistant got about this clip\'s style, as numbers and pictures. Worked out on this computer, offline.';

  @override
  String get desktopStyleCardLineTimed => 'sentence timing only';

  @override
  String get desktopStyleCardMotionLabel => 'Motion';

  @override
  String desktopStyleCardScenes(
    String average,
    String shortest,
    String longest,
  ) {
    return 'average scene $average s · shortest $shortest s, longest $longest s';
  }

  @override
  String get desktopStyleCardScenesLabel => 'Scenes';

  @override
  String get desktopStyleCardScenesNote =>
      'A change of setting: a cut, a wipe or a fade. A small jump closer within the same shot is not counted.';

  @override
  String get desktopStyleCardScreenLabel => 'Writing on screen';

  @override
  String desktopStyleCardScreenLines(int lines, String perMinute) {
    String _temp0 = intl.Intl.pluralLogic(
      lines,
      locale: localeName,
      other: '$lines lines read',
      one: '1 line read',
    );
    return '$_temp0 · about $perMinute a minute';
  }

  @override
  String get desktopStyleCardScreenNone => 'nothing written on screen';

  @override
  String desktopStyleCardSilence(int percent) {
    return '$percent% silence';
  }

  @override
  String get desktopStyleCardSoundLabel => 'Sound';

  @override
  String get desktopStyleCardSoundNote =>
      'Numbers about the sound, not the sound itself. Silence comes from loudness and speech from the transcript\'s timing, so the two can add up to more than 100%. Music and its beat are not measured.';

  @override
  String desktopStyleCardSpeech(int percent) {
    return 'speech in $percent%';
  }

  @override
  String get desktopStyleCardSpeechLabel => 'Speech';

  @override
  String get desktopStyleCardTitle => 'Style card';

  @override
  String get desktopStyleCardWordTimed => 'each word timed';

  @override
  String desktopStyleCardWordsRate(String rate) {
    return 'About $rate words a second';
  }

  @override
  String get desktopSubtitleOptions => 'Subtitle options';

  @override
  String get desktopSync => 'Sync';

  @override
  String get desktopSyncCameBack =>
      'This computer was away for more than 90 days, so your other devices\' data was taken first.';

  @override
  String get desktopSyncChoose => 'Choose a folder';

  @override
  String desktopSyncComputer(String name) {
    return 'Computer $name';
  }

  @override
  String get desktopSyncFailed =>
      'The sync folder could not be read. Check that its drive is there.';

  @override
  String get desktopSyncFolder => 'Sync folder';

  @override
  String get desktopSyncForget => 'Forget this device';

  @override
  String desktopSyncForgetBody(String device) {
    return '$device will no longer be read. Its transcripts move to this computer\'s folder first, so none is lost. Use this for a device that was lost or sold.';
  }

  @override
  String desktopSyncFrom(String device, String ago) {
    return 'Last from $device: $ago';
  }

  @override
  String get desktopSyncGuide =>
      'At home: Syncthing on this computer and Syncthing‑Fork (from F-Droid) on the phone, sharing one folder; set Syncthing‑Fork to Wi‑Fi only to spare the phone\'s battery. Through a cloud: the cloud app\'s folder on this computer (OneDrive, Google Drive, Dropbox), and FolderSync on the phone with the same folder.';

  @override
  String get desktopSyncHint =>
      'Mirrors tags, favorites, lists, positions, saved searches and transcripts with your phone and other computers, through a folder a sync app keeps in step (Syncthing at home, or a cloud folder). Nothing goes to any service from here.';

  @override
  String desktopSyncLast(String ago) {
    return 'Last synced $ago';
  }

  @override
  String get desktopSyncNoOthers =>
      'No other device in this folder yet. Turn sync on in MeTube Super with the same folder.';

  @override
  String get desktopSyncNotBackup =>
      'Sync is not a backup: it mirrors a mistake as faithfully as anything else. Your dated backups stay apart from it.';

  @override
  String get desktopSyncOff => 'Off. Nothing leaves this computer.';

  @override
  String desktopSyncPhone(String name) {
    return 'Phone $name';
  }

  @override
  String desktopSyncThisComputer(String name) {
    return 'This computer: $name';
  }

  @override
  String get desktopSyncTurnOff => 'Turn off';

  @override
  String get desktopTheater => 'Theater';

  @override
  String get desktopToThisComputer => 'To this computer';

  @override
  String get desktopTranscriptFirst => 'Fetch its transcript first';

  @override
  String get desktopTranscriptHint => 'Follows playback · click a line to jump';

  @override
  String get desktopTranscriptsDeleteBody =>
      'They are removed from this computer, and from your other devices at their next sync. Only a file you exported can bring them back.';

  @override
  String get desktopTranscriptsExportHint =>
      'All of them in one file a phone can import.';

  @override
  String get desktopTranscriptsHelp =>
      'Ember keeps the words said in each YouTube clip you add, so a search (Ctrl+K) also finds what was said inside your clips, not only their titles. They stay on this computer.';

  @override
  String get desktopTranscriptsImportHint =>
      'A transcripts file from a phone. It adds what is missing here and deletes nothing.';

  @override
  String desktopTranscriptsManageHere(String size) {
    return '$size on this computer';
  }

  @override
  String get desktopTranscriptsManageWhereValue =>
      'On this computer, and on your other devices at their next sync.';

  @override
  String get desktopTrayOnClose =>
      'Keep playing in the tray when the window closes';

  @override
  String get desktopTrayOnCloseHint =>
      'Closing the window keeps the sound playing; quit from the icon by the clock.';

  @override
  String get desktopTrayOpen => 'Open MeTube Ember';

  @override
  String get desktopTrayQuit => 'Quit';

  @override
  String get desktopUiSize => 'Interface size';

  @override
  String desktopUiSizeHint(String bigger, String smaller, String reset) {
    return '$bigger and $smaller change it from anywhere, and $reset returns to 100%.';
  }

  @override
  String get desktopUiSizeTooLarge => 'Too large for this screen';

  @override
  String get desktopUpdateInstall => 'Install and restart';

  @override
  String get desktopUpdateRestartHint =>
      'Ember closes, installs the update and opens again. Your settings and library stay as they are.';

  @override
  String get desktopViewCompact => 'Compact';

  @override
  String get desktopViewTable => 'Table';

  @override
  String get desktopVolume => 'Volume';

  @override
  String desktopVolumeLevel(int percent) {
    return 'Volume $percent%';
  }

  @override
  String get desktopWhatsNewAllFeatures => 'Everything Ember can do';

  @override
  String get desktopWidenSidebar => 'Expand sidebar';

  @override
  String get desktopWindowClose => 'Close';

  @override
  String get desktopWindowMaximize => 'Maximize';

  @override
  String get desktopWindowMinimize => 'Minimize';

  @override
  String get desktopWindowRestore => 'Restore down';

  @override
  String get desktopZoomChange => 'Change';

  @override
  String desktopZoomLowered(String percent) {
    return 'The interface is now $percent so it fits this screen.';
  }

  @override
  String get details => 'Details';

  @override
  String get developer => 'Developer';

  @override
  String get developerName => 'Yasir Sagheer';

  @override
  String get diagnosticLogs => 'Diagnostic logs';

  @override
  String get diagnosticLogsSubtitle =>
      'View, search, and share app logs (redacted)';

  @override
  String get disclaimer => 'Disclaimer';

  @override
  String get disclaimerText =>
      'This app is a client for MeTube server. The developer is not responsible for how users utilize this tool. Please respect copyright laws and terms of service of content platforms.';

  @override
  String get dismiss => 'Dismiss';

  @override
  String get done => 'Done';

  @override
  String get download => 'Download';

  @override
  String get downloadComplete => 'Download complete';

  @override
  String get downloadCompleteTitle => 'Complete';

  @override
  String get downloadDate => 'Download date';

  @override
  String get downloadFailed => 'Download failed';

  @override
  String get downloadFailedTitle => 'Download failed';

  @override
  String get downloadNow => 'Download';

  @override
  String get downloadStarted => 'Download started…';

  @override
  String downloadStartedQuality(Object quality) {
    return 'Download started · $quality';
  }

  @override
  String get downloading => 'Downloading…';

  @override
  String get downloadingTitle => 'Downloading';

  @override
  String get editSubscription => 'Edit';

  @override
  String get emptyFilteredMessage =>
      'Clear a filter above to see your whole library.';

  @override
  String get emptyFilteredTitle => 'Nothing matches these filters';

  @override
  String get emptyLibraryMessage => 'Add a video link, or pull to refresh.';

  @override
  String get emptyOfflineMessage =>
      'Choose “Make available offline” on a clip, and it plays here without the server.';

  @override
  String get emptyOfflineTitle => 'Nothing saved on this phone yet';

  @override
  String get emptyPlaylist => 'Empty playlist';

  @override
  String get emptyPlaylistMessage => 'Add videos from the library';

  @override
  String get endpointUrl => 'Endpoint URL';

  @override
  String get enterFullscreen => 'Fullscreen';

  @override
  String get errAccessRejected =>
      'Cloudflare refused the Client ID or the Client Secret';

  @override
  String get errAuth => 'Wrong username or password';

  @override
  String get errFileGone =>
      'The file is no longer on the server. Try again to download it anew.';

  @override
  String get errNetwork => 'Cannot reach the server';

  @override
  String get errNoApi => 'The address responds but has no MeTube API';

  @override
  String get errNotMeTube => 'This address is not a MeTube server';

  @override
  String get errPlatformBlocked =>
      'The platform requires login. The server admin should refresh the cookies';

  @override
  String get errPlatformBlockedCookies =>
      'The platform requires login. Send it a cookies file from Settings → Cookies';

  @override
  String get errPollTimeout => 'The server took too long. Try again.';

  @override
  String errServer(Object message) {
    return 'Server error: $message';
  }

  @override
  String errorGeneric(Object message) {
    return 'Error: $message';
  }

  @override
  String get every30Minutes => 'Every 30 minutes';

  @override
  String everyHours(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Every $count hours',
      one: 'Every hour',
    );
    return '$_temp0';
  }

  @override
  String get exitFullscreen => 'Exit fullscreen';

  @override
  String get exportShare => 'Export & share';

  @override
  String get exportShareSubtitle => 'A dated copy to send or keep elsewhere';

  @override
  String get externalNetworkDesc =>
      'When the local URL can\'t be reached, the app connects through the first reachable URL below, from top to bottom.';

  @override
  String get externalNetworkSection => 'External network';

  @override
  String get externalPlayerShort => 'Another player';

  @override
  String get failed => 'Failed';

  @override
  String get failedToLoadPlaylist => 'Failed to load playlist';

  @override
  String get favorites => 'Favorites';

  @override
  String get file => 'File';

  @override
  String get fileName => 'File name';

  @override
  String get fileSize => 'File size';

  @override
  String get filterAll => 'All';

  @override
  String get filterAudio => 'Audio';

  @override
  String get filterOffline => 'Offline';

  @override
  String get filterServer => 'Server';

  @override
  String get filterVideo => 'Video';

  @override
  String get filtersOn => 'Filters on';

  @override
  String get folder => 'Folder';

  @override
  String get foldersDisabled =>
      'This server does not allow folders: CUSTOM_DIRS is off in its settings.';

  @override
  String get foldersHelp =>
      'A folder is made on the server, inside its downloads, and the clip is saved straight into it, where the network share and any other app see it. Leave it at \"No folder\" and nothing changes. For folders to work the server needs two things: CUSTOM_DIRS on, which is MeTube\'s default, and no outtmpl in YTDL_OPTIONS, which would save every file at the top whatever folder is chosen. To name files your way, use OUTPUT_TEMPLATE instead. The setup guide shows the lines.';

  @override
  String get foldersIgnored =>
      'This server saves every file at the top of the downloads, whatever folder is chosen: its YTDL_OPTIONS has an outtmpl. The setup guide says how to move it to OUTPUT_TEMPLATE.';

  @override
  String get follow => 'Follow';

  @override
  String get followChannel => 'Follow a channel';

  @override
  String get followingChannel => 'Following';

  @override
  String get format => 'Format';

  @override
  String framesPerSecond(int count) {
    return '$count fps';
  }

  @override
  String get hearAction => 'Translate';

  @override
  String get hearAiOffSaidOnly =>
      'All AI is stopped: your phone writes down what is said, and nothing is sent for translation.';

  @override
  String get hearBody =>
      'This clip has no text. Gemini listens to it, writes down what is said, then translates it, and the translation shows on the video.';

  @override
  String get hearBusyBody =>
      'Many people are asking Gemini at this moment, and its other models were tried too. Try again in a few minutes.';

  @override
  String get hearBusyTitle => 'Gemini is busy right now';

  @override
  String get hearByGeminiHint =>
      'Every language · the clip’s sound goes to Google';

  @override
  String get hearByPhone => 'This phone';

  @override
  String get hearByPhoneHint => 'English only · the sound stays on the phone';

  @override
  String get hearChangeKey => 'Change the key';

  @override
  String get hearCost => 'Free within your key’s daily limit';

  @override
  String get hearDailyBody =>
      'The button works again tomorrow on its own. Or add a paid key from Google for more.';

  @override
  String get hearDailyTitle => 'The free key reached today’s limit';

  @override
  String get hearDelete => 'Delete the text and translation';

  @override
  String get hearDeleteBody =>
      'The text and its translation are deleted from this phone and the sync folder, and the “Translate” button comes back.';

  @override
  String get hearDeleteTitle => 'Delete what Gemini wrote for this clip?';

  @override
  String get hearDone => 'Clip translated · the translation is on screen';

  @override
  String get hearDoneSaid => 'What is said is written down · it is on screen';

  @override
  String get hearFormat =>
      'Gemini does not read this kind of file. Transcribe it in Ember on the computer.';

  @override
  String get hearFreeKeyNote =>
      'With a free key, Google uses what it receives to improve its models.';

  @override
  String get hearGo => 'Listen and translate';

  @override
  String get hearGroup => 'Clips with no text';

  @override
  String get hearHide => 'Hide';

  @override
  String get hearInto => 'Into';

  @override
  String get hearKeyNeeded =>
      'This needs a Gemini key, which Google gives for free.';

  @override
  String get hearKeyNote =>
      'Kept in the phone’s encrypted store · separate from the summary provider';

  @override
  String get hearKeyOpen => 'Open Google AI Studio';

  @override
  String get hearKeyRejected =>
      'Google refused the key. It may have been deleted; add a new one.';

  @override
  String get hearKeySave => 'Save the key and continue';

  @override
  String get hearKeyStep1 =>
      'Open Google AI Studio and sign in with your Google account.';

  @override
  String get hearKeyStep2 => 'Tap “Create API key” and copy it.';

  @override
  String get hearKeyStep3 => 'Paste it here.';

  @override
  String get hearMenu => 'Translate this clip';

  @override
  String get hearNeedsTranscripts => 'Works while “Search inside clips” is on.';

  @override
  String get hearPhone => 'Hear on this phone';

  @override
  String get hearPhoneAudio => 'The phone could not read this clip’s sound.';

  @override
  String get hearPhoneBody =>
      'This clip has no text. Your phone hears it and writes down what was said, then it is translated and shown on the video.';

  @override
  String get hearPhoneBusy =>
      'The phone is hearing another clip now. Try again when it ends.';

  @override
  String get hearPhoneCost => 'Hearing is free, on your phone';

  @override
  String get hearPhoneEngine => 'Hearing does not run on this phone.';

  @override
  String get hearPhoneFetchFailed => 'The download did not finish. Try again.';

  @override
  String hearPhoneFetching(String percent) {
    return 'Downloading the model… $percent';
  }

  @override
  String hearPhoneHint(String size) {
    return 'English clips, whose sound never leaves the phone · downloads $size when turned on';
  }

  @override
  String get hearPhoneModelGone =>
      'The hearing model is not on the phone. Turn on “Hear on this phone” again in the AI settings.';

  @override
  String get hearPhoneNoTranslator =>
      'No provider is set up to translate, so only what was said is written.';

  @override
  String hearPhoneOffBody(String size) {
    return 'The model is deleted from the phone ($size). Turning this on again downloads it again.';
  }

  @override
  String get hearPhoneOffTitle => 'Delete the hearing model?';

  @override
  String hearPhonePulled(String download) {
    return 'The clip is downloaded from the server$download first.';
  }

  @override
  String hearPhoneReady(String size) {
    return 'Ready · $size on the phone';
  }

  @override
  String get hearPhoneSends =>
      'Your phone hears it itself, and the sound never leaves it. It understands English only.';

  @override
  String hearPhoneTime(int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      minutes,
      locale: localeName,
      other: 'About $minutes minutes on this phone.',
      one: 'About a minute on this phone.',
    );
    return '$_temp0';
  }

  @override
  String hearPhoneTranslates(String provider) {
    return 'The written lines go to $provider to be translated.';
  }

  @override
  String get hearPrivacy =>
      'With Gemini, the clip’s sound is sent to Google, and with a free key Google uses what it receives to improve its models. Nothing is sent with “Local only”, or from a private folder.';

  @override
  String get hearPrivacyPhone =>
      'Heard on this phone, the sound stays on it, and only the written lines go to the translation provider.';

  @override
  String get hearPrivateSaidOnly =>
      'This clip is in a private folder or has a private tag: your phone writes down what is said, and no line is sent to the translation provider.';

  @override
  String hearSaidOnly(String why) {
    return 'What was said is written, but not translated: $why';
  }

  @override
  String get hearSaidOnlyGo => 'Hear it, no translation';

  @override
  String hearSends(String size) {
    return 'Only the clip’s sound$size is sent to Google Gemini.';
  }

  @override
  String hearSendsPulled(String download, String size) {
    return 'The clip is pulled from the server$download, then only its sound$size is sent to Google Gemini.';
  }

  @override
  String get hearSilentBody =>
      'Music or silence, so there is nothing to translate. If it has writing on screen, its summary is made from that in Ember.';

  @override
  String get hearSilentTitle => 'No speech was heard in this clip';

  @override
  String hearSourceSaid(String model, String day) {
    return 'Heard by $model · $day';
  }

  @override
  String hearSourceTranslated(String model, String day) {
    return 'Heard and translated by $model · $day';
  }

  @override
  String get hearSwitch => 'Hear and translate';

  @override
  String get hearSwitchHint =>
      'A “Translate” button on every clip with no text';

  @override
  String hearTooLargeBody(int limit) {
    return 'The limit is about $limit minutes. Transcribe it in Ember on the computer; its text then reaches here through sync.';
  }

  @override
  String get hearTooLargeTitle => 'The clip is too long for the phone';

  @override
  String get hearUnreachableBody =>
      'There is no internet connection. Nothing was counted against today’s limit.';

  @override
  String get hearUnreachableTitle => 'Gemini could not be reached';

  @override
  String get hearWho => 'Who listens';

  @override
  String get hearWhoNone => 'Add a Gemini key';

  @override
  String get hearWhoReady => 'Gemini · ready';

  @override
  String get hearWhoShared => 'Gemini · the provider’s key';

  @override
  String get helpAboutField => 'About this field';

  @override
  String get inPlaylists => 'In playlists';

  @override
  String get invalidUrl => 'Enter a valid link';

  @override
  String get itemOptions => 'Item options';

  @override
  String get itemUnavailable => 'No longer available';

  @override
  String get jumpToNewest => 'Go to the newest';

  @override
  String knownVideos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count videos known',
      one: '1 video known',
      zero: 'Nothing known yet',
    );
    return '$_temp0';
  }

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System';

  @override
  String get languageSystemHint => 'Follows your phone\'s language';

  @override
  String lastBackup(String when) {
    return 'Last backup $when';
  }

  @override
  String lastCheckedAt(String when) {
    return 'Last checked $when';
  }

  @override
  String get latestAdditions => 'Latest additions';

  @override
  String get licensedUnder => 'Licensed under GPL-3.0';

  @override
  String get licenses => 'Open-source licenses';

  @override
  String get listSeparator => ', ';

  @override
  String get listenInBackground => 'Listen in the background';

  @override
  String get localCopyRemoved => 'Local copy removed';

  @override
  String get localNetworkDesc =>
      'The app connects to the server through this URL when it can be reached.';

  @override
  String get localNetworkSection => 'Local network';

  @override
  String get localUrlLabel => 'Local server URL';

  @override
  String get lockTouch => 'Lock touch';

  @override
  String get logsEmpty => 'The log is empty';

  @override
  String get logsSanitizedNote =>
      'Links, addresses and credentials are stripped before sharing';

  @override
  String get madeOffline => 'Saved for offline';

  @override
  String get makeOffline => 'Make available offline';

  @override
  String get manageTags => 'Manage tags';

  @override
  String get mediaAccessBlockedMessage =>
      'Android will not ask again. Turn on photos and videos for this app in the system settings, then come back.';

  @override
  String get mediaAccessGrant => 'Allow';

  @override
  String get mediaAccessMessage =>
      'Your downloads are kept in the phone\'s Download folder, and Android needs your permission before the app can list them.';

  @override
  String get mediaAccessOpenSettings => 'Open settings';

  @override
  String get mediaAccessTitle => 'Allow access to your media';

  @override
  String mediaDeleteRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count not deleted: Android asks your permission to delete these files, in its own window, and it was not given.',
      one: 'Not deleted: Android asks your permission to delete this file, in its own window, and it was not given.',
    );
    return '$_temp0';
  }

  @override
  String get metubeCredit => 'The self-hosted server this app is a client for';

  @override
  String get mobileDiscover => 'Discover MeTube Super';

  @override
  String get mobileDiscoverAiKey =>
      'The lines above work with a key from a provider you choose. Two minutes to set up.';

  @override
  String get mobileDiscoverBatchLine =>
      'Paste a playlist\'s link and pick what you want from it.';

  @override
  String get mobileDiscoverHearLine =>
      'The Translate button on a clip with no text writes what was said and translates it: on the phone itself for English, or with a Gemini key for every language.';

  @override
  String get mobileDiscoverHint => 'Everything the app can do, a line each.';

  @override
  String get mobileDiscoverNetworksLine =>
      'One address at home and another outside it; the app switches between them by itself.';

  @override
  String get mobileDiscoverOfflineLine =>
      'Keep a copy of any clip on the phone to play it with no network.';

  @override
  String get mobileDiscoverPipLine =>
      'The video stays in a small window when you leave the app.';

  @override
  String get mobileDiscoverQuickLine =>
      'The download starts as soon as you share, at your chosen quality, with no sheet of options.';

  @override
  String get mobileDiscoverReading => 'Read the transcript';

  @override
  String get mobileDiscoverReadingLine =>
      'The transcript as an article: tap a sentence to hear it from there.';

  @override
  String get mobileDiscoverReels => 'Shorts';

  @override
  String get mobileDiscoverReelsLine =>
      'Short clips full screen, one swipe up to the next.';

  @override
  String get mobileDiscoverSearchLine =>
      'Searches what was said in the clips, not their titles alone.';

  @override
  String get mobileDiscoverShare => 'Share to MeTube';

  @override
  String get mobileDiscoverShareLine =>
      'From YouTube or any app: Share, then MeTube Super, and the download starts.';

  @override
  String get mobileDiscoverSubscriptionsLine =>
      'Follow a channel or a playlist, and its new clips arrive by themselves, with a notice.';

  @override
  String get mobileDiscoverSubtitlesLine =>
      'The platform\'s subtitles over the video, in your language when it has them.';

  @override
  String get mobileDiscoverSyncLine =>
      'Tags, lists and resume points, shared with MeTube Ember through a folder you choose.';

  @override
  String get mobileDiscoverTagsLine =>
      'Sort clips with your own tags, and open the library filtered by any of them.';

  @override
  String get modeAutoNext => 'Auto';

  @override
  String get modeRepeatAll => 'Repeat all';

  @override
  String get modeRepeatOne => 'Repeat one';

  @override
  String get modeStopAtEnd => 'Stop at end';

  @override
  String moreChips(int count) {
    return 'More · $count';
  }

  @override
  String get navLibrary => 'Library';

  @override
  String get navMyDownloads => 'My downloads';

  @override
  String get navPlaylists => 'Playlists';

  @override
  String get navSettings => 'Settings';

  @override
  String get needsAttention => 'Needs your attention';

  @override
  String get networkSettings => 'Networks';

  @override
  String get networkSettingsSubtitle =>
      'Auto-switch between local and external server URLs';

  @override
  String get neverChecked => 'Not checked yet';

  @override
  String get newFolder => 'New folder…';

  @override
  String get newFolderHint => 'e.g. Ai/Lessons';

  @override
  String newFromSubscriptions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new from the channels you follow',
      one: '1 new from a channel you follow',
    );
    return '$_temp0';
  }

  @override
  String get newPlaylistAction => 'New playlist';

  @override
  String get newTagHint => 'New tag';

  @override
  String get next => 'Next';

  @override
  String get noBackupsYet => 'No backups yet';

  @override
  String get noDownloads => 'No downloads';

  @override
  String get noDownloadsMessage =>
      'Downloaded videos will appear here.\nShare a video link or use the Add URL button.';

  @override
  String get noExternalPlayer => 'No external player on this device';

  @override
  String get noFolder => 'No folder';

  @override
  String get noFolderHint => 'At the top of the downloads';

  @override
  String get noLogsFound => 'No logs found';

  @override
  String get noPlayableSource => 'This item has no playable source';

  @override
  String get noPlaylistsMessage => 'Create a playlist to organize your videos';

  @override
  String get noResults => 'No results';

  @override
  String get noResultsMessage => 'No items match your search.';

  @override
  String get noServerMessage =>
      'Enter your MeTube server address in Settings to start downloading';

  @override
  String get noServerTitle => 'No server yet';

  @override
  String get noTagsYet => 'No tags yet. Create one below.';

  @override
  String get noVideosFound => 'Your library is empty';

  @override
  String get noWarranty => 'Provided as is, without any warranty.';

  @override
  String get notAffiliated =>
      'Unofficial client, not affiliated with the MeTube project or yt-dlp, and not endorsed by them.';

  @override
  String notEnoughSpace(String needed, String free) {
    return 'Not enough room on the phone: needs $needed, $free free';
  }

  @override
  String get nothingHereYet => 'Nothing here yet';

  @override
  String get notifyArrivals => 'Tell me what arrives by itself';

  @override
  String get notifyArrivalsDesc =>
      'One notice when a followed channel\'s new videos land on the server. It appears when you open the app, return to it, or refresh the library, not while the app is in the background.';

  @override
  String get nowPlaying => 'Now playing';

  @override
  String get nowPlayingCollapse => 'Fold the player panel';

  @override
  String get nowPlayingExpand => 'Show the player panel';

  @override
  String get offlineSmartList => 'Offline';

  @override
  String get ok => 'OK';

  @override
  String get onServerPhase => 'On the server';

  @override
  String onServerProgress(Object percent) {
    return 'On the server · $percent%';
  }

  @override
  String get onlyNewVideos =>
      'Only what appears from now on is downloaded. The videos already on the channel are left where they are.';

  @override
  String get openChannel => 'Open channel';

  @override
  String get openInExternalPlayer => 'Open in another player';

  @override
  String get openOriginalLink => 'Open original link';

  @override
  String get ownFolder => 'Save in its own folder';

  @override
  String get ownFolderNote =>
      'A folder in the server\'s downloads, which the network share and other apps see too. Only what arrives from now on goes there; what is already downloaded stays where it is.';

  @override
  String get password => 'Password';

  @override
  String get pasteUrlHint => 'Paste the link here…';

  @override
  String get pause => 'Pause';

  @override
  String get pauseSubscription => 'Pause';

  @override
  String percentValue(Object percent) {
    return '$percent%';
  }

  @override
  String get phoneCopiesSection => 'To this phone';

  @override
  String get pickAnotherFile => 'From another file…';

  @override
  String get pickAnotherFileSubtitle =>
      'A backup from another phone or an older version';

  @override
  String get pictureInPicture => 'Picture in picture';

  @override
  String get pictureInPictureHelp =>
      'When you leave the app while a video plays, it stays in a corner of the screen';

  @override
  String get pinPlaylist => 'Pin to top';

  @override
  String get platform => 'Platform';

  @override
  String platformCount(Object name, int count) {
    return '$name · $count';
  }

  @override
  String get platformOther => 'Other';

  @override
  String get play => 'Play';

  @override
  String get playAll => 'Play all';

  @override
  String get playModeLabel => 'Mode';

  @override
  String get playbackSpeed => 'Playback speed';

  @override
  String get playerError => 'Couldn\'t play this file';

  @override
  String get playingFromDevice => 'Playing from your device';

  @override
  String get playlist => 'Playlist';

  @override
  String get playlistAddClips => 'Add clips';

  @override
  String playlistAddClipsTo(String name) {
    return 'Add to $name';
  }

  @override
  String playlistAddCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count clips',
      one: 'Add 1 clip',
      zero: 'Add clips',
    );
    return '$_temp0';
  }

  @override
  String get playlistAddEmptyLibrary =>
      'Clips you download appear here to choose from.';

  @override
  String get playlistCreated => 'Playlist created';

  @override
  String get playlistDeleted => 'Playlist deleted';

  @override
  String get playlistDetails => 'Playlist details';

  @override
  String get playlistEditHint =>
      'Long-press a clip to move it. Swipe it aside to remove it.';

  @override
  String get playlistName => 'Playlist name';

  @override
  String get playlistNameHint => 'My playlist';

  @override
  String playlistOf(int current, int total) {
    return '$current / $total';
  }

  @override
  String get playlists => 'Playlists';

  @override
  String get preferences => 'Preferences';

  @override
  String get previous => 'Previous';

  @override
  String processingHearFailed(String reason) {
    return 'Listening stopped · $reason';
  }

  @override
  String get processingHeard => 'Heard';

  @override
  String get processingHearing => 'Listening on this phone';

  @override
  String get processingOpen => 'Open';

  @override
  String get processingSection => 'Processing';

  @override
  String get processingSummarised => 'Summarised';

  @override
  String get processingSummarising => 'Summarising';

  @override
  String processingSummarisingPart(int step, int steps) {
    return 'Summarising · part $step of $steps';
  }

  @override
  String processingSummaryFailed(String reason) {
    return 'Summary stopped · $reason';
  }

  @override
  String get processingTagged => 'Tags suggested';

  @override
  String get processingTagging => 'Suggesting tags';

  @override
  String processingTagsFailed(String reason) {
    return 'Tags stopped · $reason';
  }

  @override
  String processingTranslateFailed(String reason) {
    return 'Translation stopped · $reason';
  }

  @override
  String get processingTranslated => 'Translated';

  @override
  String processingTranslating(String language, int done, int total) {
    return 'Translating into $language · $done of $total';
  }

  @override
  String processingTranslatingStart(String language) {
    return 'Translating into $language';
  }

  @override
  String get processingWaiting => 'Waiting its turn';

  @override
  String get pullingToDevice => 'Saving to device…';

  @override
  String pullingToDeviceProgress(Object percent) {
    return 'Saving to device · $percent%';
  }

  @override
  String get quality => 'Quality';

  @override
  String get quality1080 => 'Up to 1080p';

  @override
  String get quality360 => 'Up to 360p';

  @override
  String get quality480 => 'Up to 480p';

  @override
  String get quality720 => 'Up to 720p';

  @override
  String get qualityAudio => 'Audio';

  @override
  String get qualityBest => 'Best';

  @override
  String get qualityHelper =>
      'Used by quick download, by whole-playlist downloads, and by “Download” in the clipboard bar, and it is the preselected option in the add-link sheet. So it matters whether or not quick download is on.';

  @override
  String get qualityReading => 'Reading the file…';

  @override
  String get qualityUnavailable => 'Unavailable';

  @override
  String get qualityVideo => 'Video';

  @override
  String queueItemsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items',
      one: '1 item',
      zero: 'No items',
    );
    return '$_temp0';
  }

  @override
  String get queueLabel => 'Queue';

  @override
  String queuePosition(int position) {
    return 'Number $position in line';
  }

  @override
  String get queued => 'Queued';

  @override
  String get queuedSection => 'Waiting';

  @override
  String get quickDownload => 'Quick download';

  @override
  String get quickDownloadHelp =>
      'A shared or pasted link starts downloading immediately at the default quality, with no sheet. A numeric quality is a ceiling on every video site, and SoundCloud always downloads the sound.';

  @override
  String get quoteExtendHint => 'Touch another line to take it in';

  @override
  String get quoteMomentLink => 'Copy link to this moment';

  @override
  String get quotePlayFrom => 'Play from here';

  @override
  String get quoteTitle => 'Quote';

  @override
  String get readingAsMarkdownHint =>
      'Each paragraph with its time, linked to its moment';

  @override
  String get readingAsPdfHint => 'To print or keep';

  @override
  String get readingAsSrtHint => 'Line by line with its times, for any player';

  @override
  String get readingAsText => 'Text to read';

  @override
  String get readingAsTextHint => 'Paragraphs without times, to paste anywhere';

  @override
  String get readingHint => 'Tap a sentence to hear it from there';

  @override
  String readingMinutes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'About $count minutes to read',
      one: 'About a minute to read',
    );
    return '$_temp0';
  }

  @override
  String get readingRead => 'Read';

  @override
  String get readingShare => 'Share the text';

  @override
  String get readingTextSize => 'Text size';

  @override
  String get reelsEndBack => 'Back to library';

  @override
  String get reelsEndContinue => 'Continue the rest of the list';

  @override
  String get reelsEndReplay => 'Replay from the start';

  @override
  String get reelsEndTitle => 'End of the shorts lane';

  @override
  String get reelsSwipeHint => 'Swipe up for the next short';

  @override
  String get refresh => 'Refresh';

  @override
  String get remove => 'Remove';

  @override
  String removedFailed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Removed $count failed downloads',
      one: 'Removed 1 failed download',
      zero: 'Nothing to remove: they are no longer failed',
    );
    return '$_temp0';
  }

  @override
  String get removeFailed => 'Remove the failed';

  @override
  String get removeFailedBody =>
      'Only downloads that failed leave the server\'s list. Everything that finished, which is what your library shows, stays exactly as it is.';

  @override
  String removeFailedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Remove $count failed downloads?',
      one: 'Remove 1 failed download?',
    );
    return '$_temp0';
  }

  @override
  String get removeFromFavorites => 'Remove from favorites';

  @override
  String get removeLocalCopy => 'Remove local copy';

  @override
  String removeUnavailable(int count) {
    return 'Remove $count unavailable';
  }

  @override
  String get removedFromFavorites => 'Removed from favorites';

  @override
  String get removedFromPlaylist => 'Removed from the playlist';

  @override
  String get rename => 'Rename';

  @override
  String get renameTag => 'Rename tag';

  @override
  String get reportBug => 'Report a bug';

  @override
  String get restoreConfirm =>
      'Restore data from the backup file? This overwrites current playlists, tags and settings.';

  @override
  String get restoreData => 'Restore';

  @override
  String get restoreFailed => 'Restore failed: the backup file is not valid';

  @override
  String get restorePickBody =>
      'This phone has MeTube Lite downloads but no settings, as after a reinstall. If you kept a backup, choose it: the app writes them to Download/MeTube_Lite/backups.';

  @override
  String get restorePickChoose => 'Choose a backup';

  @override
  String get restorePickTitle => 'Bring back your settings?';

  @override
  String restoreServerLine(String server) {
    return 'Server in this backup: $server';
  }

  @override
  String get restoreSettings => 'Restore all data';

  @override
  String get restoreSuccess => 'Data restored successfully';

  @override
  String resultsFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count results',
      one: '1 result',
    );
    return '$_temp0';
  }

  @override
  String get resumeSubscription => 'Resume';

  @override
  String get retry => 'Retry';

  @override
  String get retryAll => 'Retry all';

  @override
  String get saveSettings => 'Save settings';

  @override
  String get saveToDevice => 'Save to device';

  @override
  String get savedOnDevice => 'Saved on device';

  @override
  String get screenAll => 'Everything written';

  @override
  String get screenCommands => 'Commands';

  @override
  String get screenCopyPrompt => 'Copy the prompt';

  @override
  String get screenFailedMissing =>
      'This phone has no Google Play services, which the reader comes from.';

  @override
  String get screenFailedNoSource =>
      'The clip is not on this phone, and the server cannot be reached.';

  @override
  String get screenFailedReader => 'The phone\'s text reader did not run.';

  @override
  String get screenFound => 'On screen';

  @override
  String get screenLinks => 'Links';

  @override
  String get screenNoneLatin =>
      'No text in Latin script was read in this clip\'s frames.';

  @override
  String get screenNotSaid =>
      'What was written in the clip, not what was said.';

  @override
  String get screenPhoneHint =>
      'Reads links, commands and prompts written in Latin script. It reads on the phone itself, and no picture leaves it. Other scripts are not read.';

  @override
  String get screenPhoneNote =>
      'What is read shows in the clip\'s On screen tab, and in its menu.';

  @override
  String get screenPhoneSwitch => 'Read on-screen text on this phone';

  @override
  String get screenPreparing => 'Getting the reader ready…';

  @override
  String get screenPrivateBody =>
      'Its pictures are not sent to any provider. You can read it on this phone.';

  @override
  String get screenPrivateTitle => 'A clip from a private folder';

  @override
  String get screenPrompts => 'Prompts';

  @override
  String get screenReadAgain => 'Read the screen again';

  @override
  String get screenRepos => 'Repositories';

  @override
  String screenSendBody(int count, String tokens) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Sends $count pictures from this clip to Gemini to read what is written in them. About $tokens tokens. Gemini is asked to keep nothing after it answers.',
      one:
          'Sends 1 picture from this clip to Gemini to read what is written in them. About $tokens tokens. Gemini is asked to keep nothing after it answers.',
    );
    return '$_temp0';
  }

  @override
  String get screenSendGo => 'Send';

  @override
  String get screenSendHint =>
      'It reads every script and understands the picture, but the clip’s pictures are sent to Gemini. You are asked before each clip, and a clip from a private folder is never sent.';

  @override
  String screenSendMore(String count) {
    return '+ $count';
  }

  @override
  String get screenSendNoKey =>
      'Needs a Gemini key: the one “Hear and translate” uses, on the provider page.';

  @override
  String get screenSendSwitch =>
      'Send the clip’s frames to the provider to read';

  @override
  String get screenSendTitle => 'Send the clip’s pictures to Gemini?';

  @override
  String get screenSending => 'Gemini is reading the screen…';

  @override
  String get screenSettingsGroup => 'On-screen text';

  @override
  String get screenSkills => 'Skills';

  @override
  String screenSourceBy(String name, String date) {
    return 'Read by $name · $date';
  }

  @override
  String screenSourcePhone(String date) {
    return 'Read on this phone · $date · Latin script only';
  }

  @override
  String get screenTab => 'On screen';

  @override
  String get screenWhere => 'Where should the screen be read?';

  @override
  String get screenWhereGemini => 'By Gemini';

  @override
  String get screenWhereGeminiHint =>
      'Reads every script · the clip’s pictures are sent';

  @override
  String get screenWherePhone => 'On this phone';

  @override
  String get screenWherePhoneHint =>
      'Latin script only · no picture leaves the phone';

  @override
  String get searchLogs => 'Search logs…';

  @override
  String get searchVideos => 'Search videos...';

  @override
  String get seekBackward10 => 'Back 10 seconds';

  @override
  String get seekForward10 => 'Forward 10 seconds';

  @override
  String get selectAll => 'Select all';

  @override
  String selected(int count) {
    return '$count selected';
  }

  @override
  String selectedCount(int count) {
    return '$count selected';
  }

  @override
  String get serverConfiguration => 'Server configuration';

  @override
  String serverFailuresLine(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count downloads didn\'t finish on the server',
      one: '1 download didn\'t finish on the server',
    );
    return '$_temp0';
  }

  @override
  String get serverFailuresNote =>
      'Stopped by the server with an error, whether added from this phone, a subscription or MeTube\'s own page.';

  @override
  String get serverFailuresTitle => 'Didn\'t finish on the server';

  @override
  String serverFilesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files on the server',
      one: '1 file on the server',
      zero: 'No files on the server',
    );
    return '$_temp0';
  }

  @override
  String get serverHttpWarning =>
      'An http:// address outside your home network sends the password unencrypted. From outside, use an https:// address.';

  @override
  String get serverKeepsFilesBody =>
      'The history entry is removed but the file stays on disk, so the server fills up. Set DELETE_FILE_ON_TRASHCAN=true on the MeTube container.';

  @override
  String get serverKeepsFilesTitle => 'Your server is not deleting the files';

  @override
  String serverQueueCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count in the queue',
      one: '1 in the queue',
      zero: '',
    );
    return '$_temp0';
  }

  @override
  String get serverSearchHint =>
      'Looks for MeTube on the Wi-Fi this phone is on, only when you tap.';

  @override
  String get serverStatusChecking => 'Checking connection…';

  @override
  String get serverStatusConnected => 'Connected to server';

  @override
  String get serverStatusOffline => 'Server unreachable';

  @override
  String get serverStatusUnconfigured => 'No server configured';

  @override
  String get serverUnreachableLocalHint =>
      'Videos saved on this phone still play.';

  @override
  String get serverUrl => 'Server URL (MeTube)';

  @override
  String get serverUrlHelpBody =>
      'The address of your MeTube server, e.g. http://192.168.1.10:8081. Use the LAN IP for plain HTTP at home, or an HTTPS address (e.g. a Cloudflare Tunnel) for access from outside.';

  @override
  String get serverUrlHelpTitle => 'About the server URL';

  @override
  String get serverUrlHint => 'http://192.168.1.5:8086 or https://domain.com';

  @override
  String get serverUrlRequired => 'Server URL is required';

  @override
  String serverVersionLabel(String version) {
    return 'MeTube $version';
  }

  @override
  String serverVersionOutdated(String latest) {
    return 'Update available: $latest';
  }

  @override
  String get serverVersionUnknown => 'Version unknown';

  @override
  String get settings => 'Settings';

  @override
  String get settingsBackup => 'Backup';

  @override
  String get settingsDownloads => 'Downloads';

  @override
  String get settingsGroupAi => 'AI';

  @override
  String get settingsGroupApp => 'App';

  @override
  String get settingsGroupData => 'Data';

  @override
  String get settingsGroupServer => 'Server';

  @override
  String get settingsPlayback => 'Playback';

  @override
  String get settingsSaved => 'Settings saved successfully';

  @override
  String settingsSearchCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count settings',
      one: '1 setting',
    );
    return '$_temp0';
  }

  @override
  String settingsSearchHiddenAfter(String name) {
    return 'Shows once “$name” is on';
  }

  @override
  String get settingsSearchHiddenLocal =>
      'Only for a provider on your own network';

  @override
  String get settingsSearchHiddenOnline =>
      'Only for a provider on the internet';

  @override
  String get settingsSearchHiddenProvider => 'Shows once a provider is added';

  @override
  String get settingsSearchHint => 'Search settings';

  @override
  String get settingsSearchNone => 'No setting by that word';

  @override
  String get settingsSearchSuggest => 'quality, notification, key, translate';

  @override
  String get settingsSearchTry => 'Try another word, such as:';

  @override
  String settingsSearchVia(String word) {
    return 'Matches: $word';
  }

  @override
  String get settingsTranscripts => 'Transcripts & subtitles';

  @override
  String get settingsValueArrivals => 'tells you what arrives';

  @override
  String get settingsValueAuto => 'Automatic';

  @override
  String settingsValueChannels(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count channels',
      one: '1 channel',
      zero: 'No channels yet',
    );
    return '$_temp0';
  }

  @override
  String get settingsValueCloudflare => 'Cloudflare Access';

  @override
  String get settingsValueCompatOff => 'Best compatibility: off';

  @override
  String get settingsValueCompatOn => 'Best compatibility: on';

  @override
  String get settingsValueExternalNow => 'external now';

  @override
  String get settingsValueLocalNow => 'local now';

  @override
  String get settingsValueManual => 'Manual';

  @override
  String get settingsValueNoPassword => 'no password';

  @override
  String get settingsValueNotSet => 'Not set up yet';

  @override
  String get settingsValueOff => 'Off';

  @override
  String get settingsValueOn => 'On';

  @override
  String get settingsValueQuick => 'quick';

  @override
  String get settingsValueSubtitlesShown => 'subtitles shown';

  @override
  String get settingsValueWifiOnly => 'Wi‑Fi only';

  @override
  String get settingsWordsAbout => 'about, license, developer, version';

  @override
  String get settingsWordsAddresses =>
      'external, local, fallback, backup address';

  @override
  String get settingsWordsArrivals => 'notification, alert, subscriptions, new';

  @override
  String get settingsWordsAutoSwitch => 'fallback, auto switch';

  @override
  String get settingsWordsBackup => 'backup, restore, export, import, transfer';

  @override
  String get settingsWordsBrowser => 'bookmarklet, extension, Chrome, browser';

  @override
  String get settingsWordsCap => 'budget, cost, limit, spend, usage';

  @override
  String get settingsWordsChannels => 'channels, follow, subscribe';

  @override
  String get settingsWordsClipboard => 'clipboard, copy, paste';

  @override
  String get settingsWordsCloudflare => 'token, tunnel, access key';

  @override
  String get settingsWordsCompat => 'stutter, codec, AV1, black video';

  @override
  String get settingsWordsCookies => 'login, 403, blocked, age restricted';

  @override
  String get settingsWordsDaily => 'daily limit';

  @override
  String get settingsWordsErase => 'delete, wipe, erase';

  @override
  String get settingsWordsFetchText => 'transcript, subtitles, captions';

  @override
  String get settingsWordsFolders => 'path, save location, downloads';

  @override
  String get settingsWordsFrames => 'frames, screenshots, images';

  @override
  String get settingsWordsHear => 'transcribe, speech, audio, Whisper';

  @override
  String get settingsWordsHotkey => 'hotkey, shortcut, media keys';

  @override
  String get settingsWordsKey => 'API key, token, key';

  @override
  String get settingsWordsLan => 'discover, LAN, find server';

  @override
  String get settingsWordsLanguage => 'Arabic, English, interface language';

  @override
  String get settingsWordsLocal => 'local, offline, Ollama, LM Studio';

  @override
  String get settingsWordsLogin => 'login, account, sign in, auth';

  @override
  String get settingsWordsLogs => 'logs, errors, bug, debug';

  @override
  String get settingsWordsManageText => 'delete transcripts, storage, clean';

  @override
  String get settingsWordsMcp => 'MCP, assistant, Claude, link';

  @override
  String get settingsWordsNotices => 'notification, alert, done';

  @override
  String get settingsWordsOcr => 'OCR, screen text';

  @override
  String get settingsWordsPip => 'floating window, PiP';

  @override
  String get settingsWordsPrivate => 'private, hidden, protect';

  @override
  String get settingsWordsProvider => 'AI, provider, model, API';

  @override
  String get settingsWordsQuality => 'resolution, 1080p, audio only, MP3';

  @override
  String get settingsWordsQuestions => 'questions, ask, steps, tokens, limit';

  @override
  String get settingsWordsQuick => 'one tap, instant';

  @override
  String get settingsWordsRetry => 'reconnect, failed, retry';

  @override
  String get settingsWordsSave => 'save, write';

  @override
  String get settingsWordsSearchInside => 'search, index, transcript';

  @override
  String get settingsWordsSent => 'sent, history, privacy';

  @override
  String get settingsWordsServer => 'address, link, IP, NAS, connect, port';

  @override
  String get settingsWordsShorts => 'reels, shorts';

  @override
  String get settingsWordsSpeech => 'transcribe, speech to text, Whisper';

  @override
  String get settingsWordsStartup => 'startup, boot, autostart';

  @override
  String get settingsWordsStopAi => 'disable AI, turn off AI';

  @override
  String get settingsWordsSubtitles => 'subtitles, captions, CC, font';

  @override
  String get settingsWordsSummary => 'summary, summarize, length, instructions';

  @override
  String get settingsWordsSync => 'sync, devices, folder';

  @override
  String get settingsWordsTags => 'tags, labels, categorize';

  @override
  String get settingsWordsTest => 'check, test, connection';

  @override
  String get settingsWordsTheme => 'dark mode, night, light';

  @override
  String get settingsWordsTips => 'hints, help, tips';

  @override
  String get settingsWordsTranslate => 'translate, language, terms';

  @override
  String get settingsWordsTray => 'background, minimize, tray';

  @override
  String get settingsWordsUiSize => 'zoom, scale, font size';

  @override
  String get settingsWordsUpdates => 'new version, update';

  @override
  String get settingsWordsWifi => 'mobile data, cellular, wifi';

  @override
  String get setupServer => 'Set up the server';

  @override
  String get share => 'Share';

  @override
  String get shareGoesOn =>
      'Still preparing in the background. The share menu opens when it is ready; its progress is in Downloads.';

  @override
  String get shareLargeBody =>
      'It downloads to this phone first, then the share menu opens.';

  @override
  String shareLargeTitle(String size) {
    return 'Download $size to share?';
  }

  @override
  String get shareLogs => 'Share logs';

  @override
  String get shareMessagingLimit =>
      'WhatsApp and Telegram take up to 2 GB; for larger files use Drive or Quick Share.';

  @override
  String get shareOpening => 'Opening the share menu…';

  @override
  String get shareOpeningHint =>
      'A large file takes a few seconds to hand over.';

  @override
  String get sharePreparing => 'Preparing to share';

  @override
  String shareProgressOf(String received, String total) {
    return '$received of $total';
  }

  @override
  String get shareReady => 'Ready to share';

  @override
  String get shareSelected => 'Share selected';

  @override
  String get sharedLinksAdd => 'Add them';

  @override
  String get sharedLinksBody => 'Each one goes to your server to download.';

  @override
  String sharedLinksCapped(int max) {
    return 'Only the first $max links were added.';
  }

  @override
  String sharedLinksTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count links?',
      one: 'Add 1 link?',
    );
    return '$_temp0';
  }

  @override
  String get shortsFilter => 'Shorts';

  @override
  String showChannel(String channel) {
    return 'Everything from $channel';
  }

  @override
  String get shuffle => 'Shuffle';

  @override
  String get signInRequired => 'Sign-in required';

  @override
  String get signInRequiredHint =>
      'The server rejected the saved credentials. Update the username and password in settings.';

  @override
  String get size => 'Size';

  @override
  String get smartPlaylists => 'Smart playlists';

  @override
  String get sortAndFilter => 'Sort and filter';

  @override
  String get sortAndPlatform => 'Sort and platform';

  @override
  String get sortBy => 'Sort by';

  @override
  String get sortLargest => 'Largest';

  @override
  String get sortNameAZ => 'Name A–Z';

  @override
  String get sortNameZA => 'Name Z–A';

  @override
  String get sortNewest => 'Newest';

  @override
  String get sortOldest => 'Oldest';

  @override
  String get sortSmallest => 'Smallest';

  @override
  String get sortedByLastPlayed => 'By last played';

  @override
  String get source => 'Source';

  @override
  String get sourceCode => 'Source code';

  @override
  String get starAskBody =>
      'Free and open source, with no ads and no account. A star on GitHub helps others find it.';

  @override
  String get starAskIdeas => 'Suggest an idea or report a problem';

  @override
  String get starAskLater => 'Maybe later';

  @override
  String get starAskNever => 'Don\'t show this again';

  @override
  String get starAskStar => 'Star it on GitHub';

  @override
  String starAskTitle(String app) {
    return 'Enjoying $app?';
  }

  @override
  String get startDownload => 'Start download';

  @override
  String get statsAiOffBody =>
      'AI work is stopped from its switch in Settings. What was made before is kept.';

  @override
  String get statsAiOffTitle => 'AI is off';

  @override
  String get statsAiOptionalBody =>
      'Summarize, translate and tag your clips with your own key. Optional, and the app is complete without it.';

  @override
  String get statsAiOptionalTitle => 'AI features, if you want them';

  @override
  String get statsAiTitle => 'AI in your library';

  @override
  String get statsNotFinished => 'Not finished';

  @override
  String statsOfClips(int total, int done) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: '$done of $total clips',
      one: '$done of 1 clip',
    );
    return '$_temp0';
  }

  @override
  String statsOfTotal(int done, int total) {
    return '$done of $total';
  }

  @override
  String statsStoppedAt(String time) {
    return 'Stopped at $time';
  }

  @override
  String get statsSummarized => 'Summarized';

  @override
  String statsTagged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tagged',
      zero: 'None tagged',
    );
    return '$_temp0';
  }

  @override
  String get statsThisMonth => 'This month';

  @override
  String get statsTopTags => 'Top tags';

  @override
  String statsUntagged(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count untagged',
    );
    return '$_temp0';
  }

  @override
  String get status => 'Status';

  @override
  String get streamingFromServer => 'Streaming from the server';

  @override
  String subscriptionAdded(String name) {
    return 'Now following $name';
  }

  @override
  String get subscriptionName => 'Name';

  @override
  String get subscriptionPaused => 'Paused';

  @override
  String get subscriptionQuality => 'Quality for this channel';

  @override
  String get subscriptionQualityHelp =>
      'The server keeps the quality chosen when you follow, and does not let it be changed. To change it: Check now, then unfollow and follow again.\n\n\"Best\" can mean 4K in the AV1 format. Recent phones play it smoothly; if you see stuttering, your phone does not decode AV1 in hardware: choose 1080p, or turn on \"Best playback compatibility\" before following.';

  @override
  String get subscriptionQualityNote => 'Can\'t be changed after following.';

  @override
  String get subscriptions => 'Subscriptions';

  @override
  String get subscriptionsEmpty => 'No channels followed yet';

  @override
  String get subscriptionsEmptyBody =>
      'Follow a channel and the server downloads each new video by itself, straight into your library. What is already on the channel stays where it is.';

  @override
  String get subscriptionsSubtitle => 'Channels the server follows for you';

  @override
  String get subscriptionsUnsupported =>
      'This MeTube is older than subscriptions';

  @override
  String get subscriptionsUnsupportedBody =>
      'Update the MeTube container to a release that has channel subscriptions, then come back here. Nothing else in the app is affected.';

  @override
  String get subtitles => 'Subtitles';

  @override
  String get subtitlesBackground => 'Background';

  @override
  String get subtitlesBackgroundFaint => 'Light';

  @override
  String get subtitlesBackgroundHelp =>
      'What sits behind the words. With none, each letter keeps a dark edge so it still reads over a bright picture.';

  @override
  String get subtitlesBackgroundNone => 'None';

  @override
  String get subtitlesBackgroundSolid => 'Dark';

  @override
  String get subtitlesHide => 'Hide subtitles';

  @override
  String get subtitlesInShorts => 'Subtitles in shorts';

  @override
  String get subtitlesInShortsHelp =>
      'Off unless you turn it on: many shorts already carry their words in the picture.';

  @override
  String get subtitlesLanguage => 'Subtitle language';

  @override
  String get subtitlesShow => 'Show subtitles';

  @override
  String get subtitlesShowHelp =>
      'Over the video, for clips that have a transcript. The CC button in the player does the same.';

  @override
  String get subtitlesSize => 'Text size';

  @override
  String get subtitlesSizeLarge => 'Large';

  @override
  String get subtitlesSizeMedium => 'Medium';

  @override
  String get subtitlesSizeSmall => 'Small';

  @override
  String get subtitlesStyleTip =>
      'To change the size and background while you watch, long-press CC in the player.';

  @override
  String get syncDeviceQuiet =>
      'Nothing has come from it for over two days. If it was in use, a sync app is probably paused or asleep, there or here: phones put apps they think unused to sleep.';

  @override
  String get syncPhoneCameBack =>
      'This phone was away for more than 90 days, so your other devices\' data was taken first.';

  @override
  String get syncPhoneFailed =>
      'The sync folder could not be read. Choose it again if it moved or its permission was taken back.';

  @override
  String syncPhoneForgetBody(String device) {
    return '$device will no longer be read. Its transcripts move to this phone\'s folder first, so none is lost. Use this for a device that was lost or sold.';
  }

  @override
  String get syncPhoneGuide =>
      'At home: Syncthing-Fork (from F-Droid) on this phone and Syncthing on the computer, sharing one folder; set it to Wi‑Fi only to spare the battery. Through a cloud: FolderSync with the cloud folder the computer uses.';

  @override
  String get syncPhoneHint =>
      'Mirrors tags, favorites, lists, resume positions and transcripts with MeTube Ember on your computer, through a folder a sync app keeps in step. Nothing goes to any service from here.';

  @override
  String get syncPhoneNoOthers =>
      'No other device in this folder yet. Turn sync on in MeTube Ember with the same folder.';

  @override
  String get syncPhoneOff => 'Off. Nothing leaves this phone.';

  @override
  String syncPhoneThisDevice(String name) {
    return 'This phone: $name';
  }

  @override
  String get syncTitle => 'Sync with the computer';

  @override
  String get tagActionsHint => 'Long-press a tag to rename or delete it.';

  @override
  String get tagFilterHint =>
      'Tap a tag to show its clips, again to hide them, and once more to let it go.';

  @override
  String tagLimitReached(int max) {
    return 'You can have up to $max tags. Remove one in Manage tags to add another.';
  }

  @override
  String get tags => 'Tags';

  @override
  String get tagsOpenFiltered => 'Opens the library filtered';

  @override
  String get testingConnection => 'Testing connection…';

  @override
  String get textSourceAddSpeech => 'Add an auto-transcription';

  @override
  String get textSourceAddSpeechQueued =>
      'Queued for transcription. It shows here beside the platform\'s text when done.';

  @override
  String textSourceButton(String source) {
    return 'Text source: $source';
  }

  @override
  String get textSourceFetch => 'Fetch the platform\'s text';

  @override
  String get textSourceFromEmber =>
      'Auto-transcriptions are added in MeTube Ember on the computer, and arrive here through sync.';

  @override
  String textSourceModel(String model) {
    return 'Model $model';
  }

  @override
  String get textSourcePreferAi => 'Prefer AI text when there is one';

  @override
  String get textSourcePreferAiHint =>
      'When a language has the platform\'s text and an auto-transcription, the transcription shows first. What you choose for a clip comes before this.';

  @override
  String get textSourceRefetch => 'Fetch it again from the platform';

  @override
  String textSourceTitle(String language) {
    return 'Text source · $language';
  }

  @override
  String get theme => 'Theme';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeLight => 'Light';

  @override
  String get themeSystem => 'System';

  @override
  String get titleFilter => 'Only download titles containing';

  @override
  String get titleFilterHelp =>
      'The server downloads a new video from this channel only if its title contains what you write here.\n\n• A plain word is enough: Episode\n• Any of several words: Episode|Part (the | means \"or\")\n• English is case-sensitive: episode does not match Episode. Write [Ee]pisode, or both words.\n\nA video the filter skips counts as seen for good: removing the filter later downloads what comes after, not what was skipped.';

  @override
  String get titleFilterHelper =>
      'Several words: separate them with | . Leave empty for everything.';

  @override
  String get titleFilterHint => 'e.g. Episode';

  @override
  String get titleLabel => 'Title';

  @override
  String totalDuration(Object duration) {
    return 'Total: $duration';
  }

  @override
  String get tourAiBody =>
      'Summarize a clip, ask it, translate it, and read what is written on its screen. None of it runs until you turn it on with your own key, and the app is complete without it.';

  @override
  String get tourAiTitle => 'AI features, if you want them';

  @override
  String get tourAllChanges => 'All changes';

  @override
  String get tourAskBody =>
      'Type a question; the answer comes from what was said in the clip, with where it was said.';

  @override
  String get tourAskTitle => 'Ask the clip';

  @override
  String get tourAssistantBody =>
      'Ask Claude Desktop about your whole library, with no API key.';

  @override
  String get tourAssistantTitle => 'Link your assistant';

  @override
  String tourCount(int n, int total) {
    return '$n / $total';
  }

  @override
  String get tourKeyBody =>
      'Two minutes, with a key from a provider you choose. The key stays on your device, and one switch stops it all whenever you like.';

  @override
  String get tourKeyTitle => 'If you\'d like to try it';

  @override
  String get tourNew => 'New';

  @override
  String get tourScreenBody =>
      'Links and commands written in the clip, ready to copy.';

  @override
  String get tourScreenTitle => 'On-screen text';

  @override
  String get tourSkip => 'Skip';

  @override
  String get tourSummaryBody =>
      'What mattered in the clip as points, each one taking you to its moment.';

  @override
  String get tourSummaryTitle => 'A summary in seconds';

  @override
  String get tourTagsBody =>
      'A topic tag for every clip, kept or removed with a click.';

  @override
  String get tourTagsTitle => 'Automatic tags';

  @override
  String get tourTranslateBody =>
      'A clip with no subtitles? What was said is written down and translated to your language, over the video.';

  @override
  String get tourTranslateBodyComputer =>
      'A clip with no subtitles is transcribed on this computer and translated to your language, over the video.';

  @override
  String get tourTranslateTitle => 'Translate and transcribe';

  @override
  String get tourTryNow => 'Try it now';

  @override
  String get transcript => 'Transcript';

  @override
  String get transcriptApproxTiming => 'Timing approximate';

  @override
  String get transcriptFind => 'Search the transcript';

  @override
  String get transcriptFull => 'Full transcript';

  @override
  String transcriptMatches(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count matches',
      one: '1 match',
      zero: 'No matches',
    );
    return '$_temp0';
  }

  @override
  String get transcriptNextMatch => 'Next match';

  @override
  String get transcriptPeekHint => 'Tap for the whole text';

  @override
  String get transcriptPreviousMatch => 'Previous match';

  @override
  String get transcriptRefetch => 'Fetch the transcript again';

  @override
  String get transcriptRefetchDone => 'The transcript was fetched again.';

  @override
  String get transcriptRefetchHint =>
      'You deleted this clip\'s transcript, so it is not fetched on its own.';

  @override
  String get transcriptRefetchNone =>
      'The server has no transcript for this clip.';

  @override
  String transcriptSaidMore(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Said $count more times',
      one: 'Said once more',
    );
    return '$_temp0';
  }

  @override
  String get transcriptSwitchLanguage => 'Switch the transcript language';

  @override
  String transcriptsClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clips',
      one: '1 clip',
      zero: 'No clips yet',
    );
    return '$_temp0';
  }

  @override
  String get transcriptsDeleteAll => 'Delete all';

  @override
  String get transcriptsDeleteBody =>
      'They are removed from this phone, and from your other devices at their next sync. Only a file you exported can bring them back.';

  @override
  String get transcriptsDeleteTitle => 'Delete every transcript?';

  @override
  String transcriptsDisableBody(String size) {
    return 'The saved transcripts ($size) stay on this phone unless you delete them.';
  }

  @override
  String get transcriptsDisableTitle => 'Stop searching inside clips?';

  @override
  String get transcriptsEnable => 'Turn on';

  @override
  String get transcriptsEnableBody =>
      'Before each YouTube clip you add is downloaded, the app fetches its words from your server, in the app\'s language and in English (up to 40 seconds), and keeps them on this phone only. Clips already in your library are included only if your server saved their subtitles beside them (the setup guide shows how). You can turn this off at any time.';

  @override
  String get transcriptsExport => 'Export';

  @override
  String transcriptsExported(Object path) {
    return 'Transcripts saved to: $path';
  }

  @override
  String get transcriptsHelp =>
      'The app keeps the words said in each YouTube clip you add, so a library search also finds what was said inside your clips, not only their titles.\n\nThe words are fetched from your server just before the download and kept on this phone; the full backup does not include them. To move them to another phone, use Export here and Import there. An import adds to what is already here and deletes nothing.\n\nA server set to write subtitles beside each clip (one line in its configuration; the setup guide shows it) covers everything it downloads from then on, subscriptions and other sites included: the app reads those files on its own, in the app\'s language and in English.';

  @override
  String get transcriptsImport => 'Import';

  @override
  String get transcriptsImportInvalid => 'This file holds no transcripts.';

  @override
  String transcriptsImported(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Imported $count transcripts',
      one: 'Imported 1 transcript',
    );
    return '$_temp0';
  }

  @override
  String get transcriptsKeep => 'Stop and keep';

  @override
  String get transcriptsManage => 'Manage transcripts';

  @override
  String get transcriptsManageAfter => 'After';

  @override
  String get transcriptsManageAll => 'All';

  @override
  String get transcriptsManageAssistant => 'Assistant’s translation';

  @override
  String transcriptsManageCards(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count summaries made from them.',
      one: '1 summary made from them.',
    );
    return '$_temp0';
  }

  @override
  String transcriptsManageCardsShort(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count summaries',
      one: '1 summary',
    );
    return '$_temp0';
  }

  @override
  String transcriptsManageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count transcripts',
      one: '1 transcript',
    );
    return '$_temp0';
  }

  @override
  String get transcriptsManageDeleteDots => 'Delete…';

  @override
  String transcriptsManageDeleteGo(String texts) {
    return 'Delete $texts';
  }

  @override
  String get transcriptsManageDeleteOne => 'Delete this transcript';

  @override
  String get transcriptsManageDeleteThese => 'Delete these transcripts…';

  @override
  String transcriptsManageDeleteTitle(String texts) {
    return 'Delete $texts?';
  }

  @override
  String transcriptsManageDeleted(String texts) {
    return 'Deleted $texts.';
  }

  @override
  String transcriptsManageDeletedWith(String texts, String cards) {
    return 'Deleted $texts, with $cards made from them.';
  }

  @override
  String transcriptsManageDerived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count translations made from them, marked “Source deleted”.',
      one: '1 translation made from them, marked “Source deleted”.',
    );
    return '$_temp0';
  }

  @override
  String get transcriptsManageEmptyBody =>
      'Once a clip\'s transcript is kept, its count, size and source show here.';

  @override
  String get transcriptsManageEmptyTitle => 'No transcripts yet';

  @override
  String get transcriptsManageExportFirst => 'Export them first';

  @override
  String transcriptsManageForClips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'for $count clips',
      one: 'for 1 clip',
    );
    return '$_temp0';
  }

  @override
  String transcriptsManageHere(String size) {
    return '$size on this phone';
  }

  @override
  String get transcriptsManageHint =>
      'How many transcripts each source, language and model holds, and deleting the ones you choose.';

  @override
  String get transcriptsManageLanguage => 'Language';

  @override
  String get transcriptsManageMachine => 'Delete all machine-made transcripts';

  @override
  String get transcriptsManageMachineHint => 'Platform transcripts stay.';

  @override
  String transcriptsManageMachineValue(String texts, String size) {
    return 'Machine transcription and translation: $texts · $size';
  }

  @override
  String transcriptsManageMore(int count) {
    return 'And $count more.';
  }

  @override
  String get transcriptsManageNoModel => 'Unnamed model';

  @override
  String get transcriptsManageOnePerLanguage =>
      'A clip can have more than one transcript: one for each language and source.';

  @override
  String get transcriptsManageOrphan => 'Source deleted';

  @override
  String get transcriptsManagePick =>
      'Pick a source or a model to see its transcripts and delete the ones you choose.';

  @override
  String get transcriptsManagePlatform => 'From the platform';

  @override
  String get transcriptsManagePlatformAfter =>
      'Search no longer finds what was said in these clips, and their transcripts are not fetched again on their own.';

  @override
  String transcriptsManagePlatformStays(int count) {
    return 'Every platform transcript ($count) and its summaries.';
  }

  @override
  String get transcriptsManageShowAll => 'Show all';

  @override
  String get transcriptsManageSize => 'Size';

  @override
  String get transcriptsManageSource => 'Source';

  @override
  String get transcriptsManageSpeech => 'Machine transcription';

  @override
  String get transcriptsManageStays => 'Stays';

  @override
  String get transcriptsManageTexts => 'Transcripts';

  @override
  String get transcriptsManageTranslation => 'Machine translation';

  @override
  String get transcriptsManageWhere => 'Where';

  @override
  String get transcriptsManageWhereValue =>
      'On this phone, and on your other devices at their next sync.';

  @override
  String get transcriptsManageWith => 'With them';

  @override
  String get transcriptsSaidInside => 'Said inside clips';

  @override
  String get transcriptsSearch => 'Search inside clips';

  @override
  String get transcriptsSearchHelp =>
      'Keeps the words of every YouTube clip you add, so you can search what was said.';

  @override
  String get transcriptsStopAndDelete => 'Stop and delete';

  @override
  String get translateAdd => 'Translate';

  @override
  String translateBusy(String language, String percent) {
    return 'Translating into $language: $percent%';
  }

  @override
  String translateCostValue(String tokens) {
    return 'About $tokens tokens. Translation is the dearest job: its output is as long as its input.';
  }

  @override
  String translateDoneBefore(String done, String total) {
    return '$done of $total lines were translated before; only the rest is sent.';
  }

  @override
  String get translateFactCost => 'Cost';

  @override
  String get translateFactFrom => 'From';

  @override
  String get translateFactModel => 'Model';

  @override
  String get translateFactSent => 'Sent';

  @override
  String get translateFirst => 'Language offered first';

  @override
  String get translateFirstHint =>
      'Another can be chosen with each request, from thirty languages.';

  @override
  String translateFirstValue(String language) {
    return '$language · the interface’s language';
  }

  @override
  String get translateFromPlatform => 'The platform’s text';

  @override
  String get translateFromSpeech => 'Machine transcription';

  @override
  String translateFromValue(String source, String language) {
    return '$source ($language)';
  }

  @override
  String get translateGo => 'Translate';

  @override
  String get translateGoOn => 'Continue';

  @override
  String get translateInterface => 'The interface’s language';

  @override
  String get translateLanguageTitle => 'Translate into';

  @override
  String translateLastFailed(String reason) {
    return 'The last try stopped: $reason';
  }

  @override
  String get translateMachine => 'machine';

  @override
  String get translateMachineTrack => 'Machine translation';

  @override
  String get translateNoModel =>
      'Choose a model for translation on the provider page first.';

  @override
  String get translateNoteEach =>
      'Each translation is asked for, clip by clip, with its cost before it starts.';

  @override
  String get translateNoteMarked =>
      'The translated track is marked “machine” among the languages, and never replaces the platform’s text.';

  @override
  String get translateNoteNoText =>
      'A clip with no text is not translated: it is transcribed first.';

  @override
  String get translateOffHint => 'Off: “Translate into…” does not show.';

  @override
  String get translateOffHintPhone => 'Off: “Translate” does not show.';

  @override
  String get translateOther => 'Another language…';

  @override
  String translateResume(String language, String done, String total) {
    return '$language · $done of $total lines translated · Continue';
  }

  @override
  String translateRunning(String language, String percent) {
    return '$language · $percent% translated · Stop';
  }

  @override
  String get translateSentValue =>
      'The text’s lines, numbered, without their timing. The timing never leaves your computer.';

  @override
  String translateSourceLine(String language, String model, String date) {
    return 'Machine translation from $language · $model · $date';
  }

  @override
  String translateStopped(String language, String done, String total) {
    return '$language: $done of $total lines translated';
  }

  @override
  String get translateSwitchHint =>
      '“Translate into…” shows at the end of the player’s subtitle options.';

  @override
  String get translateSwitchHintPhone =>
      '“Translate” shows beside the languages in the transcript sheet.';

  @override
  String get translateTerms => 'Terms never translated';

  @override
  String get translateTermsExample => 'RAG, kubectl, nginx';

  @override
  String get translateTermsHint =>
      'Sent with every translation and kept as written in it. Separate them with commas.';

  @override
  String translateTitle(String language) {
    return 'Translate this clip into $language';
  }

  @override
  String translateTo(String language) {
    return 'Translate into $language';
  }

  @override
  String get translateToOther => 'Translate into another language…';

  @override
  String translateTokens(String tokens) {
    return 'About $tokens tokens';
  }

  @override
  String get tryAgain => 'Try again';

  @override
  String get undo => 'Undo';

  @override
  String get unfollow => 'Unfollow';

  @override
  String unfollowConfirm(String name) {
    return 'Unfollow $name?';
  }

  @override
  String get unfollowConfirmBody =>
      'The server forgets which videos it has already seen. If you follow this channel again later, everything on it by then counts as seen, and what you missed is not filled in. Pausing keeps that memory.';

  @override
  String get unlockTouch => 'Unlock';

  @override
  String get unpinPlaylist => 'Unpin';

  @override
  String get upNext => 'Up next';

  @override
  String upNextIn(String name) {
    return 'Up next in «$name»';
  }

  @override
  String get updateAllowInstallBody =>
      'Android needs your permission before the app can install its own updates. Grant it once in system settings, then tap Install again.';

  @override
  String get updateAllowInstallTitle => 'Allow installing updates';

  @override
  String get updateAvailable => 'Update available';

  @override
  String get updateCheckFailed => 'Couldn\'t check for updates';

  @override
  String get updateChecking => 'Checking…';

  @override
  String get updateCredentials => 'Update credentials';

  @override
  String get updateDownloadFailed => 'Couldn\'t download the update';

  @override
  String get updateDownloading => 'Downloading update…';

  @override
  String get updateFailedToStart => 'Couldn\'t open the installer';

  @override
  String get updateInstall => 'Install';

  @override
  String get updateLater => 'Later';

  @override
  String get updateNever => 'Not yet';

  @override
  String get updateNoticeBody => 'Open the app to install it.';

  @override
  String get updateNow => 'Download update';

  @override
  String get updateOpenSystemSettings => 'Open settings';

  @override
  String get updateReady => 'Ready to install';

  @override
  String updateSizeMb(String size) {
    return '$size MB';
  }

  @override
  String get updateSkipVersion => 'Skip this version';

  @override
  String get updateUpToDate => 'You\'re on the latest version';

  @override
  String updateVersionAvailable(String version) {
    return 'Version $version is available';
  }

  @override
  String get updateWhatsNew => 'What\'s new';

  @override
  String get updates => 'Updates';

  @override
  String get username => 'Username';

  @override
  String get version => 'Version';

  @override
  String get videoAdded => 'Added to playlist';

  @override
  String get videoPlayer => 'Video player';

  @override
  String get viewAll => 'View all';

  @override
  String get viewAllInPlaylists => 'View all';

  @override
  String get viewCards => 'Cards';

  @override
  String get viewGrid => 'Grid';

  @override
  String get viewList => 'List';

  @override
  String get viewMode => 'View';

  @override
  String get waitingForWifi => 'Waiting for Wi-Fi';

  @override
  String get whatsNewGotIt => 'Got it';

  @override
  String get whatsNewReleasePage => 'Release page';

  @override
  String get whatsNewThisVersion => 'What\'s new in this version';

  @override
  String whatsNewTitle(String version) {
    return 'What\'s new in $version';
  }

  @override
  String get whatsNewUnavailable =>
      'What changed in this version is on the release page.';

  @override
  String get wifiOnly => 'Download over Wi-Fi only';

  @override
  String get wifiOnlyHelp =>
      'Stops pulling files to your device over mobile data. Tasks wait and resume automatically on Wi-Fi.';

  @override
  String get yourChannels => 'Your channels';

  @override
  String get yourChannelsHint => 'Followed in Settings or the player';

  @override
  String get yourLibrary => 'Your library';

  @override
  String get yourPlaylists => 'Your playlists';

  @override
  String get yourTags => 'Your tags';

  @override
  String get ytdlpCredit => 'The downloader MeTube runs';
}

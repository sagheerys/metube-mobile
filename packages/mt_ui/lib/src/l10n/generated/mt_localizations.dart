import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'mt_localizations_ar.dart';
import 'mt_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of MTLocalizations
/// returned by `MTLocalizations.of(context)`.
///
/// Applications need to include `MTLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/mt_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: MTLocalizations.localizationsDelegates,
///   supportedLocales: MTLocalizations.supportedLocales,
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
/// be consistent with the languages listed in the MTLocalizations.supportedLocales
/// property.
abstract class MTLocalizations {
  MTLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static MTLocalizations of(BuildContext context) {
    return Localizations.of<MTLocalizations>(context, MTLocalizations)!;
  }

  static const LocalizationsDelegate<MTLocalizations> delegate =
      _MTLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @aboutApp.
  ///
  /// In en, this message translates to:
  /// **'About the app'**
  String get aboutApp;

  /// No description provided for @aboutDescriptionLite.
  ///
  /// In en, this message translates to:
  /// **'A light, fast app that downloads videos from many platforms through your MeTube server, pulls them to your device and cleans the server afterwards. It has its own player and playlists.'**
  String get aboutDescriptionLite;

  /// No description provided for @aboutDescriptionSuper.
  ///
  /// In en, this message translates to:
  /// **'The server owner\'s edition: one library across server and device, streaming, tags, offline availability, batch downloads and server address switching.'**
  String get aboutDescriptionSuper;

  /// No description provided for @activeDownloads.
  ///
  /// In en, this message translates to:
  /// **'Active downloads'**
  String get activeDownloads;

  /// No description provided for @activeDownloadsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 download in progress} other{{count} downloads in progress}}'**
  String activeDownloadsCount(int count);

  /// No description provided for @activeDownloadsSheet.
  ///
  /// In en, this message translates to:
  /// **'Active downloads'**
  String get activeDownloadsSheet;

  /// No description provided for @activeNow.
  ///
  /// In en, this message translates to:
  /// **'Active now'**
  String get activeNow;

  /// No description provided for @addEndpoint.
  ///
  /// In en, this message translates to:
  /// **'Add endpoint'**
  String get addEndpoint;

  /// No description provided for @addLinkFab.
  ///
  /// In en, this message translates to:
  /// **'Add link'**
  String get addLinkFab;

  /// No description provided for @addTo.
  ///
  /// In en, this message translates to:
  /// **'Add to…'**
  String get addTo;

  /// No description provided for @addToFavorites.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites'**
  String get addToFavorites;

  /// No description provided for @addToPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Add to playlist'**
  String get addToPlaylist;

  /// No description provided for @addUrl.
  ///
  /// In en, this message translates to:
  /// **'Add URL'**
  String get addUrl;

  /// No description provided for @addedNToServer.
  ///
  /// In en, this message translates to:
  /// **'Added {count} to server'**
  String addedNToServer(int count);

  /// No description provided for @addedToFavorites.
  ///
  /// In en, this message translates to:
  /// **'Added to favorites'**
  String get addedToFavorites;

  /// No description provided for @addedToPlaylistCount.
  ///
  /// In en, this message translates to:
  /// **'{count} added to the playlist'**
  String addedToPlaylistCount(int count);

  /// No description provided for @addingToServer.
  ///
  /// In en, this message translates to:
  /// **'Sending to the server…'**
  String get addingToServer;

  /// No description provided for @aiAllStopped.
  ///
  /// In en, this message translates to:
  /// **'All stopped'**
  String get aiAllStopped;

  /// No description provided for @aiAllStoppedBody.
  ///
  /// In en, this message translates to:
  /// **'All AI is stopped: nothing is sent to a provider, a linked assistant reads nothing, and other work on this device waits; transcription and screen reading go on, as they send nothing. What was made stays.'**
  String get aiAllStoppedBody;

  /// No description provided for @aiAllStoppedBodyPhone.
  ///
  /// In en, this message translates to:
  /// **'All AI is stopped: nothing is sent to a provider; hearing on the phone goes on, as it sends nothing. What was made stays.'**
  String get aiAllStoppedBodyPhone;

  /// No description provided for @aiAnswerCopied.
  ///
  /// In en, this message translates to:
  /// **'Model\'s answer copied'**
  String get aiAnswerCopied;

  /// No description provided for @aiAutoPerDay.
  ///
  /// In en, this message translates to:
  /// **'Automatic work per day'**
  String get aiAutoPerDay;

  /// No description provided for @aiAutoPerDayField.
  ///
  /// In en, this message translates to:
  /// **'Clips a day'**
  String get aiAutoPerDayField;

  /// No description provided for @aiAutoPerDayHint.
  ///
  /// In en, this message translates to:
  /// **'Anything beyond waits for your approval. Guards against a subscription downloading hundreds of clips at once.'**
  String get aiAutoPerDayHint;

  /// No description provided for @aiAutoPerDayValue.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Up to 1 clip} other{Up to {count} clips}}'**
  String aiAutoPerDayValue(int count);

  /// No description provided for @aiBackgroundText.
  ///
  /// In en, this message translates to:
  /// **'Finishing AI work in the background…'**
  String get aiBackgroundText;

  /// No description provided for @aiBackgroundTitle.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get aiBackgroundTitle;

  /// No description provided for @aiCapField.
  ///
  /// In en, this message translates to:
  /// **'Tokens a month'**
  String get aiCapField;

  /// No description provided for @aiCapNear.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of this month\'s cap is spent. At the cap, AI work stops until you raise it.'**
  String aiCapNear(int percent);

  /// No description provided for @aiCapRaise.
  ///
  /// In en, this message translates to:
  /// **'Raise the cap'**
  String get aiCapRaise;

  /// No description provided for @aiCapReached.
  ///
  /// In en, this message translates to:
  /// **'This month spent its cap of {cap} tokens, so no AI work is sent until you raise it or a new month begins.'**
  String aiCapReached(String cap);

  /// No description provided for @aiCapRemove.
  ///
  /// In en, this message translates to:
  /// **'No cap'**
  String get aiCapRemove;

  /// No description provided for @aiCapTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly cap'**
  String get aiCapTitle;

  /// No description provided for @aiChangeProviderBody.
  ///
  /// In en, this message translates to:
  /// **'The key is bound to its provider\'s address, so it is never sent to another. You paste the new provider\'s key in the setup.'**
  String get aiChangeProviderBody;

  /// No description provided for @aiChangeProviderNote.
  ///
  /// In en, this message translates to:
  /// **'What was written before stays and is not computed again.'**
  String get aiChangeProviderNote;

  /// No description provided for @aiChangeProviderTitle.
  ///
  /// In en, this message translates to:
  /// **'Changing the provider clears the saved key'**
  String get aiChangeProviderTitle;

  /// No description provided for @aiCheckKey.
  ///
  /// In en, this message translates to:
  /// **'Key accepted'**
  String get aiCheckKey;

  /// No description provided for @aiCheckKeyFailed.
  ///
  /// In en, this message translates to:
  /// **'Key not accepted'**
  String get aiCheckKeyFailed;

  /// No description provided for @aiCheckKeyLocal.
  ///
  /// In en, this message translates to:
  /// **'No key needed'**
  String get aiCheckKeyLocal;

  /// No description provided for @aiCheckModels.
  ///
  /// In en, this message translates to:
  /// **'Model list read'**
  String get aiCheckModels;

  /// No description provided for @aiCheckModelsFailed.
  ///
  /// In en, this message translates to:
  /// **'No models listed'**
  String get aiCheckModelsFailed;

  /// No description provided for @aiCheckReach.
  ///
  /// In en, this message translates to:
  /// **'Reached {host}'**
  String aiCheckReach(String host);

  /// No description provided for @aiCheckReachFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not reach {host}'**
  String aiCheckReachFailed(String host);

  /// No description provided for @aiCheckStructured.
  ///
  /// In en, this message translates to:
  /// **'Structured output works'**
  String get aiCheckStructured;

  /// No description provided for @aiCheckStructuredFailed.
  ///
  /// In en, this message translates to:
  /// **'No answer in the required shape'**
  String get aiCheckStructuredFailed;

  /// No description provided for @aiChooseOtherModel.
  ///
  /// In en, this message translates to:
  /// **'Choose another model'**
  String get aiChooseOtherModel;

  /// No description provided for @aiContextField.
  ///
  /// In en, this message translates to:
  /// **'Tokens'**
  String get aiContextField;

  /// No description provided for @aiContextTitle.
  ///
  /// In en, this message translates to:
  /// **'Model context'**
  String get aiContextTitle;

  /// No description provided for @aiCopyAnswer.
  ///
  /// In en, this message translates to:
  /// **'Copy the model\'s answer'**
  String get aiCopyAnswer;

  /// No description provided for @aiCopyErrorDetails.
  ///
  /// In en, this message translates to:
  /// **'Copy error details'**
  String get aiCopyErrorDetails;

  /// No description provided for @aiDeleteKeyBody.
  ///
  /// In en, this message translates to:
  /// **'Summaries, tags and translations from the app’s buttons stop; what was written stays.'**
  String get aiDeleteKeyBody;

  /// No description provided for @aiDeleteKeyNote.
  ///
  /// In en, this message translates to:
  /// **'Deleting it here does not cancel it at the provider. If you think it leaked, cancel it on the provider\'s keys page.'**
  String get aiDeleteKeyNote;

  /// No description provided for @aiDeleteKeyTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the key from this device?'**
  String get aiDeleteKeyTitle;

  /// No description provided for @aiEraseButton.
  ///
  /// In en, this message translates to:
  /// **'Erase…'**
  String get aiEraseButton;

  /// No description provided for @aiErased.
  ///
  /// In en, this message translates to:
  /// **'What AI made was erased.'**
  String get aiErased;

  /// No description provided for @aiEraseEverywhere.
  ///
  /// In en, this message translates to:
  /// **'Erased from this device and from your other devices; sync does not bring it back.'**
  String get aiEraseEverywhere;

  /// No description provided for @aiEraseGo.
  ///
  /// In en, this message translates to:
  /// **'Erase all'**
  String get aiEraseGo;

  /// No description provided for @aiEraseHint.
  ///
  /// In en, this message translates to:
  /// **'Platform transcripts and the tags you added by hand are not touched.'**
  String get aiEraseHint;

  /// No description provided for @aiEraseRow.
  ///
  /// In en, this message translates to:
  /// **'Erase everything it made'**
  String get aiEraseRow;

  /// No description provided for @aiEraseStays.
  ///
  /// In en, this message translates to:
  /// **'Stays: the clips themselves, the platform transcripts, and the tags you added by hand. Making what was erased again costs again.'**
  String get aiEraseStays;

  /// No description provided for @aiEraseTitle.
  ///
  /// In en, this message translates to:
  /// **'Erase everything AI made?'**
  String get aiEraseTitle;

  /// No description provided for @aiEraseWhat.
  ///
  /// In en, this message translates to:
  /// **'Erased:'**
  String get aiEraseWhat;

  /// No description provided for @aiErrorDetailsCopied.
  ///
  /// In en, this message translates to:
  /// **'Error details copied'**
  String get aiErrorDetailsCopied;

  /// No description provided for @aiFailAiOff.
  ///
  /// In en, this message translates to:
  /// **'All AI is stopped. Turn it back on at the top of the AI settings.'**
  String get aiFailAiOff;

  /// No description provided for @aiFailCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled.'**
  String get aiFailCancelled;

  /// No description provided for @aiFailCertificate.
  ///
  /// In en, this message translates to:
  /// **'The provider\'s certificate could not be checked. Check this device\'s date and time.'**
  String get aiFailCertificate;

  /// No description provided for @aiFailCutAfterSend.
  ///
  /// In en, this message translates to:
  /// **'The answer was cut off. The provider may have counted this request.'**
  String get aiFailCutAfterSend;

  /// No description provided for @aiFailDailyCap.
  ///
  /// In en, this message translates to:
  /// **'Today\'s automatic work reached its cap. The rest waits for your approval.'**
  String get aiFailDailyCap;

  /// No description provided for @aiFailDailyQuota.
  ///
  /// In en, this message translates to:
  /// **'Today\'s free requests are used up. It resumes tomorrow.'**
  String get aiFailDailyQuota;

  /// No description provided for @aiFailInputTooLong.
  ///
  /// In en, this message translates to:
  /// **'The clip is longer than this model can take.'**
  String get aiFailInputTooLong;

  /// No description provided for @aiFailKeyRejected.
  ///
  /// In en, this message translates to:
  /// **'The provider refused the key. Check it on the provider page.'**
  String get aiFailKeyRejected;

  /// No description provided for @aiFailLocalInputCut.
  ///
  /// In en, this message translates to:
  /// **'The model read only part of the text. Set the model context to what the program uses.'**
  String get aiFailLocalInputCut;

  /// No description provided for @aiFailLocalModelMissing.
  ///
  /// In en, this message translates to:
  /// **'No model is pulled in your local program. Pull one from it, then test again.'**
  String get aiFailLocalModelMissing;

  /// No description provided for @aiFailLocalModelTooBig.
  ///
  /// In en, this message translates to:
  /// **'The model did not load in time. It may not fit this machine; choose a smaller one.'**
  String get aiFailLocalModelTooBig;

  /// No description provided for @aiFailLocalOnly.
  ///
  /// In en, this message translates to:
  /// **'\"Local only\" is on, and this address is outside your network.'**
  String get aiFailLocalOnly;

  /// No description provided for @aiFailMalformed.
  ///
  /// In en, this message translates to:
  /// **'The model\'s answer did not come in the expected shape.'**
  String get aiFailMalformed;

  /// No description provided for @aiFailModelUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The model {model} is not available. Choose another.'**
  String aiFailModelUnavailable(String model);

  /// No description provided for @aiFailMonthlyCap.
  ///
  /// In en, this message translates to:
  /// **'This month reached the cap you set, so nothing was sent. Raise it on the provider page.'**
  String get aiFailMonthlyCap;

  /// No description provided for @aiFailNotAProvider.
  ///
  /// In en, this message translates to:
  /// **'This address does not answer as an AI provider. Check it.'**
  String get aiFailNotAProvider;

  /// No description provided for @aiFailOtherHost.
  ///
  /// In en, this message translates to:
  /// **'The request was not sent: it pointed to another address than the provider’s.'**
  String get aiFailOtherHost;

  /// No description provided for @aiFailOutOfCredit.
  ///
  /// In en, this message translates to:
  /// **'Your balance at the provider ran out or reached its limit.'**
  String get aiFailOutOfCredit;

  /// No description provided for @aiFailPlainHttp.
  ///
  /// In en, this message translates to:
  /// **'An http address outside your network would send the text unencrypted. Use https.'**
  String get aiFailPlainHttp;

  /// No description provided for @aiFailPrivateClip.
  ///
  /// In en, this message translates to:
  /// **'This clip is in a private folder or has a private tag, so it is not sent to a provider on the internet.'**
  String get aiFailPrivateClip;

  /// No description provided for @aiFailProviderDown.
  ///
  /// In en, this message translates to:
  /// **'The provider is not answering right now.'**
  String get aiFailProviderDown;

  /// No description provided for @aiFailRateLimited.
  ///
  /// In en, this message translates to:
  /// **'The provider asks to slow down. It resumes in {seconds} seconds.'**
  String aiFailRateLimited(int seconds);

  /// No description provided for @aiFailRateLimitedSoon.
  ///
  /// In en, this message translates to:
  /// **'The provider asks to slow down. It resumes shortly.'**
  String get aiFailRateLimitedSoon;

  /// No description provided for @aiFailRefused.
  ///
  /// In en, this message translates to:
  /// **'The model declined this clip.'**
  String get aiFailRefused;

  /// No description provided for @aiFailServer.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server to fetch the clip.'**
  String get aiFailServer;

  /// No description provided for @aiFailThinkingSpent.
  ///
  /// In en, this message translates to:
  /// **'The model spent its whole limit thinking and wrote no answer. Choose a model that does not think first.'**
  String get aiFailThinkingSpent;

  /// No description provided for @aiFailTruncated.
  ///
  /// In en, this message translates to:
  /// **'The answer stopped before it was complete.'**
  String get aiFailTruncated;

  /// No description provided for @aiFailUnknown.
  ///
  /// In en, this message translates to:
  /// **'The provider returned an error ({code}).'**
  String aiFailUnknown(String code);

  /// No description provided for @aiFailUnreachable.
  ///
  /// In en, this message translates to:
  /// **'The provider could not be reached.'**
  String get aiFailUnreachable;

  /// No description provided for @aiFailUnreachableLocal.
  ///
  /// In en, this message translates to:
  /// **'The machine running the model is off or outside your network.'**
  String get aiFailUnreachableLocal;

  /// No description provided for @aiHeldRun.
  ///
  /// In en, this message translates to:
  /// **'Run them now'**
  String get aiHeldRun;

  /// No description provided for @aiHeldSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip them'**
  String get aiHeldSkip;

  /// No description provided for @aiHeldTitle.
  ///
  /// In en, this message translates to:
  /// **'Waiting for your approval'**
  String get aiHeldTitle;

  /// No description provided for @aiHeldValue.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 automatic job past today\'s limit.} other{{count} automatic jobs past today\'s limit.}}'**
  String aiHeldValue(int count);

  /// No description provided for @aiKeyClipboardNote.
  ///
  /// In en, this message translates to:
  /// **'Once saved, the key is cleared from the clipboard if it is still there.'**
  String get aiKeyClipboardNote;

  /// No description provided for @aiKeyPaste.
  ///
  /// In en, this message translates to:
  /// **'Paste'**
  String get aiKeyPaste;

  /// No description provided for @aiKeyPasteNothing.
  ///
  /// In en, this message translates to:
  /// **'There is no key on the clipboard.'**
  String get aiKeyPasteNothing;

  /// No description provided for @aiMadeAutoTagged.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{automatic tags on 1 clip} other{automatic tags on {count} clips}}'**
  String aiMadeAutoTagged(int count);

  /// No description provided for @aiMadeNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing made yet.'**
  String get aiMadeNothing;

  /// No description provided for @aiMadeScreenTexts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 on-screen text} other{{count} on-screen texts}}'**
  String aiMadeScreenTexts(int count);

  /// No description provided for @aiMadeSummaries.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 summary} other{{count} summaries}}'**
  String aiMadeSummaries(int count);

  /// No description provided for @aiMadeTitle.
  ///
  /// In en, this message translates to:
  /// **'What AI made'**
  String get aiMadeTitle;

  /// No description provided for @aiMadeTranscriptions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 transcription} other{{count} transcriptions}}'**
  String aiMadeTranscriptions(int count);

  /// No description provided for @aiMadeTranslations.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 machine translation} other{{count} machine translations}}'**
  String aiMadeTranslations(int count);

  /// No description provided for @aiMentionBook.
  ///
  /// In en, this message translates to:
  /// **'book'**
  String get aiMentionBook;

  /// No description provided for @aiMentionOnScreen.
  ///
  /// In en, this message translates to:
  /// **'On screen'**
  String get aiMentionOnScreen;

  /// No description provided for @aiMentionOther.
  ///
  /// In en, this message translates to:
  /// **'other'**
  String get aiMentionOther;

  /// No description provided for @aiMentionPerson.
  ///
  /// In en, this message translates to:
  /// **'person'**
  String get aiMentionPerson;

  /// No description provided for @aiMentionProgram.
  ///
  /// In en, this message translates to:
  /// **'program'**
  String get aiMentionProgram;

  /// No description provided for @aiMentionRepository.
  ///
  /// In en, this message translates to:
  /// **'repository'**
  String get aiMentionRepository;

  /// No description provided for @aiMentionService.
  ///
  /// In en, this message translates to:
  /// **'service'**
  String get aiMentionService;

  /// No description provided for @aiMentionSystem.
  ///
  /// In en, this message translates to:
  /// **'system'**
  String get aiMentionSystem;

  /// No description provided for @aiMentionTool.
  ///
  /// In en, this message translates to:
  /// **'tool'**
  String get aiMentionTool;

  /// No description provided for @aiMentionWebsite.
  ///
  /// In en, this message translates to:
  /// **'website'**
  String get aiMentionWebsite;

  /// No description provided for @aiModelNone.
  ///
  /// In en, this message translates to:
  /// **'None chosen yet'**
  String get aiModelNone;

  /// No description provided for @aiModelPickerEmpty.
  ///
  /// In en, this message translates to:
  /// **'The provider listed no models; type the name.'**
  String get aiModelPickerEmpty;

  /// No description provided for @aiModelPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a model'**
  String get aiModelPickerTitle;

  /// No description provided for @aiModelTypeOwn.
  ///
  /// In en, this message translates to:
  /// **'Type a model name'**
  String get aiModelTypeOwn;

  /// No description provided for @aiModelsReading.
  ///
  /// In en, this message translates to:
  /// **'Reading the models from the provider…'**
  String get aiModelsReading;

  /// No description provided for @aiNoticeBatchDone.
  ///
  /// In en, this message translates to:
  /// **'Batch finished: {where}'**
  String aiNoticeBatchDone(String where);

  /// No description provided for @aiNoticeBatchStopped.
  ///
  /// In en, this message translates to:
  /// **'Batch stopped: {where}'**
  String aiNoticeBatchStopped(String where);

  /// No description provided for @aiNoticeHearFailed.
  ///
  /// In en, this message translates to:
  /// **'Listening stopped: “{title}”'**
  String aiNoticeHearFailed(String title);

  /// No description provided for @aiNoticeHeard.
  ///
  /// In en, this message translates to:
  /// **'Text ready: “{title}”'**
  String aiNoticeHeard(String title);

  /// No description provided for @aiNoticeHeardBody.
  ///
  /// In en, this message translates to:
  /// **'Open it to read it.'**
  String get aiNoticeHeardBody;

  /// No description provided for @aiNoticeSummarised.
  ///
  /// In en, this message translates to:
  /// **'Summarised “{title}”'**
  String aiNoticeSummarised(String title);

  /// No description provided for @aiNoticeSummarisedBody.
  ///
  /// In en, this message translates to:
  /// **'Open it to read the summary.'**
  String get aiNoticeSummarisedBody;

  /// No description provided for @aiNoticeSummaryFailed.
  ///
  /// In en, this message translates to:
  /// **'Summary stopped: “{title}”'**
  String aiNoticeSummaryFailed(String title);

  /// No description provided for @aiNoticeTagged.
  ///
  /// In en, this message translates to:
  /// **'Tagged “{title}”'**
  String aiNoticeTagged(String title);

  /// No description provided for @aiNoticeTaggedBody.
  ///
  /// In en, this message translates to:
  /// **'Open it in the library.'**
  String get aiNoticeTaggedBody;

  /// No description provided for @aiNoticeTagsFailed.
  ///
  /// In en, this message translates to:
  /// **'Tagging stopped: “{title}”'**
  String aiNoticeTagsFailed(String title);

  /// No description provided for @aiNoticeTranslateFailed.
  ///
  /// In en, this message translates to:
  /// **'Translation stopped: “{title}”'**
  String aiNoticeTranslateFailed(String title);

  /// No description provided for @aiNoticeTranslated.
  ///
  /// In en, this message translates to:
  /// **'Translated “{title}”'**
  String aiNoticeTranslated(String title);

  /// No description provided for @aiNoticeTranslatedBody.
  ///
  /// In en, this message translates to:
  /// **'Open it to watch with {language} subtitles.'**
  String aiNoticeTranslatedBody(String language);

  /// No description provided for @aiNoticesChannel.
  ///
  /// In en, this message translates to:
  /// **'AI work'**
  String get aiNoticesChannel;

  /// No description provided for @aiNoticesHint.
  ///
  /// In en, this message translates to:
  /// **'When AI work takes a while and you are away from the app. Automatic work tells you only if it fails.'**
  String get aiNoticesHint;

  /// No description provided for @aiNoticesTitle.
  ///
  /// In en, this message translates to:
  /// **'Processing notifications'**
  String get aiNoticesTitle;

  /// No description provided for @aiPolicyDependsOnRoute.
  ///
  /// In en, this message translates to:
  /// **'What happens to it depends on the provider a request is sent on to; those that keep it are not chosen.'**
  String get aiPolicyDependsOnRoute;

  /// No description provided for @aiPolicyFreeKeyTrains.
  ///
  /// In en, this message translates to:
  /// **'With a free key, what you send trains its models and people may read it. A paid key does not.'**
  String get aiPolicyFreeKeyTrains;

  /// No description provided for @aiPolicyNoTraining30Days.
  ///
  /// In en, this message translates to:
  /// **'This provider\'s policy: no training on what is sent; kept for 30 days.'**
  String get aiPolicyNoTraining30Days;

  /// No description provided for @aiPolicyNoTrainingAbuse.
  ///
  /// In en, this message translates to:
  /// **'This provider\'s policy: no training on what is sent; kept up to 30 days to check for abuse.'**
  String get aiPolicyNoTrainingAbuse;

  /// No description provided for @aiPolicyUnchecked.
  ///
  /// In en, this message translates to:
  /// **'We have not checked this provider\'s policy. Read it on its own site before sending anything private.'**
  String get aiPolicyUnchecked;

  /// No description provided for @aiPricesHint.
  ///
  /// In en, this message translates to:
  /// **'Per million tokens, as the provider lists them. Prices change, so the app keeps none of its own.'**
  String get aiPricesHint;

  /// No description provided for @aiPricesInput.
  ///
  /// In en, this message translates to:
  /// **'Input'**
  String get aiPricesInput;

  /// No description provided for @aiPricesNone.
  ///
  /// In en, this message translates to:
  /// **'Choose a model for a job first.'**
  String get aiPricesNone;

  /// No description provided for @aiPricesOutput.
  ///
  /// In en, this message translates to:
  /// **'Output'**
  String get aiPricesOutput;

  /// No description provided for @aiPricesTitle.
  ///
  /// In en, this message translates to:
  /// **'Price table'**
  String get aiPricesTitle;

  /// No description provided for @aiPrivacyBoth.
  ///
  /// In en, this message translates to:
  /// **'{folders} and {tags}'**
  String aiPrivacyBoth(String folders, String tags);

  /// No description provided for @aiPrivacyFolders.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 folder} other{{count} folders}}'**
  String aiPrivacyFolders(int count);

  /// No description provided for @aiPrivacyHint.
  ///
  /// In en, this message translates to:
  /// **'What is sent to a provider, and what a linked assistant sees, is in your hands. Here you set aside what must not leave, see what left, and erase what was made.'**
  String get aiPrivacyHint;

  /// No description provided for @aiPrivacyHintPhone.
  ///
  /// In en, this message translates to:
  /// **'Here you set aside what must not leave, see what left your phone, and erase what was made.'**
  String get aiPrivacyHintPhone;

  /// No description provided for @aiPrivacyLinkLine.
  ///
  /// In en, this message translates to:
  /// **'What a linked assistant sees is set on the \"Link an assistant (MCP)\" page.'**
  String get aiPrivacyLinkLine;

  /// No description provided for @aiPrivacyTags.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 tag} other{{count} tags}}'**
  String aiPrivacyTags(int count);

  /// No description provided for @aiPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get aiPrivacyTitle;

  /// No description provided for @aiPrivateAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get aiPrivateAdd;

  /// No description provided for @aiPrivateCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No clip set aside yet.} =1{1 clip set aside.} other{{count} clips set aside.}}'**
  String aiPrivateCount(int count);

  /// No description provided for @aiPrivateEmptyLibrary.
  ///
  /// In en, this message translates to:
  /// **'No folders or tags in the library yet.'**
  String get aiPrivateEmptyLibrary;

  /// No description provided for @aiPrivateFolders.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get aiPrivateFolders;

  /// No description provided for @aiPrivateHint.
  ///
  /// In en, this message translates to:
  /// **'Nothing in them is sent to a provider on the internet, and a linked assistant never sees them, even when you ask for everything. A provider on your own network still works on them.'**
  String get aiPrivateHint;

  /// No description provided for @aiPrivateHintPhone.
  ///
  /// In en, this message translates to:
  /// **'Nothing in them is sent to a provider on the internet. A provider on your own network still works on them.'**
  String get aiPrivateHintPhone;

  /// No description provided for @aiPrivateNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing set aside: each clip\'s text is sent when you ask for its work.'**
  String get aiPrivateNone;

  /// No description provided for @aiPrivateNoneShort.
  ///
  /// In en, this message translates to:
  /// **'Nothing set aside'**
  String get aiPrivateNoneShort;

  /// No description provided for @aiPrivatePickSum.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No clip will be set aside} =1{1 clip will be set aside} other{{count} clips will be set aside}}'**
  String aiPrivatePickSum(int count);

  /// No description provided for @aiPrivateRemove.
  ///
  /// In en, this message translates to:
  /// **'Take {name} out of the private list'**
  String aiPrivateRemove(String name);

  /// No description provided for @aiPrivateSyncs.
  ///
  /// In en, this message translates to:
  /// **'The list travels with sync, so it holds on your other devices too.'**
  String get aiPrivateSyncs;

  /// No description provided for @aiPrivateTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get aiPrivateTags;

  /// No description provided for @aiPrivateTitle.
  ///
  /// In en, this message translates to:
  /// **'Private folders and tags'**
  String get aiPrivateTitle;

  /// No description provided for @aiProviderAdd.
  ///
  /// In en, this message translates to:
  /// **'Add a provider'**
  String get aiProviderAdd;

  /// No description provided for @aiProviderAddKey.
  ///
  /// In en, this message translates to:
  /// **'Add a key'**
  String get aiProviderAddKey;

  /// No description provided for @aiProviderCap.
  ///
  /// In en, this message translates to:
  /// **'Monthly cap'**
  String get aiProviderCap;

  /// No description provided for @aiProviderCapHint.
  ///
  /// In en, this message translates to:
  /// **'A warning at 80%; at the cap the queue stops until you raise it.'**
  String get aiProviderCapHint;

  /// No description provided for @aiProviderCapNone.
  ///
  /// In en, this message translates to:
  /// **'No cap'**
  String get aiProviderCapNone;

  /// No description provided for @aiProviderChange.
  ///
  /// In en, this message translates to:
  /// **'Change provider'**
  String get aiProviderChange;

  /// No description provided for @aiProviderCheckSummary.
  ///
  /// In en, this message translates to:
  /// **'Key accepted · structured output works · {count, plural, =1{1 model} other{{count} models}}'**
  String aiProviderCheckSummary(int count);

  /// No description provided for @aiProviderCheckSummaryLocal.
  ///
  /// In en, this message translates to:
  /// **'Structured output works · {count, plural, =1{1 model} other{{count} models}} on the program'**
  String aiProviderCheckSummaryLocal(int count);

  /// No description provided for @aiProviderContext.
  ///
  /// In en, this message translates to:
  /// **'Model context'**
  String get aiProviderContext;

  /// No description provided for @aiProviderContextHint.
  ///
  /// In en, this message translates to:
  /// **'Longer text is cut at its chapters and put back together. If you raise the context in the program, raise it here too.'**
  String get aiProviderContextHint;

  /// No description provided for @aiProviderContextValue.
  ///
  /// In en, this message translates to:
  /// **'{count} tokens'**
  String aiProviderContextValue(int count);

  /// No description provided for @aiProviderDeleteKey.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get aiProviderDeleteKey;

  /// No description provided for @aiProviderDeleteKeyLong.
  ///
  /// In en, this message translates to:
  /// **'Delete the key'**
  String get aiProviderDeleteKeyLong;

  /// No description provided for @aiProviderDisclosure.
  ///
  /// In en, this message translates to:
  /// **'Sent to the provider: the text of a clip you ask about, its title and its channel name. Never the video or the audio.'**
  String get aiProviderDisclosure;

  /// No description provided for @aiProviderDisclosureLocal.
  ///
  /// In en, this message translates to:
  /// **'The text does not leave your network. Requests travel inside it unencrypted, so anyone watching the network sees them.'**
  String get aiProviderDisclosureLocal;

  /// No description provided for @aiProviderEdit.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get aiProviderEdit;

  /// No description provided for @aiProviderHint.
  ///
  /// In en, this message translates to:
  /// **'The service that writes summaries, tags and translations when you ask from the app\'s own buttons. You pay it by use with an API key, or run a model on your network at no cost. Linking an assistant (MCP) is another route and needs no provider.'**
  String get aiProviderHint;

  /// No description provided for @aiProviderHintPhone.
  ///
  /// In en, this message translates to:
  /// **'The service that writes summaries, tags and translations when you ask from the app\'s buttons. You pay it by use with an API key, or connect to a model on your network at no cost.'**
  String get aiProviderHintPhone;

  /// No description provided for @aiProviderKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Never shown after saving. Not part of backups or sync.'**
  String get aiProviderKeyHint;

  /// No description provided for @aiProviderKeyMissing.
  ///
  /// In en, this message translates to:
  /// **'No key here: paste it again'**
  String get aiProviderKeyMissing;

  /// No description provided for @aiProviderKeyMissingHint.
  ///
  /// In en, this message translates to:
  /// **'A key is not restored from a backup or carried by sync.'**
  String get aiProviderKeyMissingHint;

  /// No description provided for @aiProviderKeyNone.
  ///
  /// In en, this message translates to:
  /// **'No key'**
  String get aiProviderKeyNone;

  /// No description provided for @aiProviderKeyNoneHint.
  ///
  /// In en, this message translates to:
  /// **'This program asks for no key. If you put a proxy with a key in front of it, add it here.'**
  String get aiProviderKeyNoneHint;

  /// No description provided for @aiProviderKeySavedComputer.
  ///
  /// In en, this message translates to:
  /// **'Saved on this computer · added {date}'**
  String aiProviderKeySavedComputer(String date);

  /// No description provided for @aiProviderKeySavedPhone.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone · added {date}'**
  String aiProviderKeySavedPhone(String date);

  /// No description provided for @aiProviderLocalOnly.
  ///
  /// In en, this message translates to:
  /// **'Local only'**
  String get aiProviderLocalOnly;

  /// No description provided for @aiProviderLocalOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Nothing is sent except to an address on your network, judged by the address actually reached. Turning it on stops this provider, which is on the internet.'**
  String get aiProviderLocalOnlyHint;

  /// No description provided for @aiProviderLocalOnlyOn.
  ///
  /// In en, this message translates to:
  /// **'On: nothing is sent outside your network.'**
  String get aiProviderLocalOnlyOn;

  /// No description provided for @aiProviderNoModel.
  ///
  /// In en, this message translates to:
  /// **'Choose a model'**
  String get aiProviderNoModel;

  /// No description provided for @aiProviderNoneBody.
  ///
  /// In en, this message translates to:
  /// **'Add a provider and the Summarize and Translate buttons and the automatic tags work. The setup takes you step by step, creating the key included.'**
  String get aiProviderNoneBody;

  /// No description provided for @aiProviderNoneBodyPhone.
  ///
  /// In en, this message translates to:
  /// **'Add a provider and the Summarize and Translate buttons work here. The setup takes you step by step.'**
  String get aiProviderNoneBodyPhone;

  /// No description provided for @aiProviderNoneKey.
  ///
  /// In en, this message translates to:
  /// **'The key does not travel from the computer: paste it here too if you want the phone to write by itself.'**
  String get aiProviderNoneKey;

  /// No description provided for @aiProviderNoneSync.
  ///
  /// In en, this message translates to:
  /// **'What the computer writes reaches this phone by sync, and is read here without a provider.'**
  String get aiProviderNoneSync;

  /// No description provided for @aiProviderNoneTitle.
  ///
  /// In en, this message translates to:
  /// **'No provider yet'**
  String get aiProviderNoneTitle;

  /// No description provided for @aiProviderNoneTitlePhone.
  ///
  /// In en, this message translates to:
  /// **'No provider on this phone'**
  String get aiProviderNoneTitlePhone;

  /// No description provided for @aiProviderPrices.
  ///
  /// In en, this message translates to:
  /// **'Price table'**
  String get aiProviderPrices;

  /// No description provided for @aiProviderReplaceKey.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get aiProviderReplaceKey;

  /// No description provided for @aiProviderReplaceKeyLong.
  ///
  /// In en, this message translates to:
  /// **'Replace the key'**
  String get aiProviderReplaceKeyLong;

  /// No description provided for @aiProviderRowKey.
  ///
  /// In en, this message translates to:
  /// **'Key'**
  String get aiProviderRowKey;

  /// No description provided for @aiProviderRowProvider.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get aiProviderRowProvider;

  /// No description provided for @aiProviderRowTest.
  ///
  /// In en, this message translates to:
  /// **'Connection test'**
  String get aiProviderRowTest;

  /// No description provided for @aiProviderSectionTasks.
  ///
  /// In en, this message translates to:
  /// **'What it writes'**
  String get aiProviderSectionTasks;

  /// No description provided for @aiProviderSectionUsage.
  ///
  /// In en, this message translates to:
  /// **'Usage and limits'**
  String get aiProviderSectionUsage;

  /// No description provided for @aiProviderSentEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing sent yet.'**
  String get aiProviderSentEmpty;

  /// No description provided for @aiProviderSentLine.
  ///
  /// In en, this message translates to:
  /// **'{task} · {count} tokens'**
  String aiProviderSentLine(String task, int count);

  /// No description provided for @aiProviderSentLog.
  ///
  /// In en, this message translates to:
  /// **'Sent log'**
  String get aiProviderSentLog;

  /// No description provided for @aiProviderSubscriptionNote.
  ///
  /// In en, this message translates to:
  /// **'Only have a Claude or ChatGPT subscription? A subscription does not include an API key. Use it through \"Link an assistant (MCP)\", with no key and no extra cost.'**
  String get aiProviderSubscriptionNote;

  /// No description provided for @aiProviderTasksNote.
  ///
  /// In en, this message translates to:
  /// **'A model for each job. Each feature is switched on from its own settings once it arrives.'**
  String get aiProviderTasksNote;

  /// No description provided for @aiProviderTestFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed {when}'**
  String aiProviderTestFailed(String when);

  /// No description provided for @aiProviderTesting.
  ///
  /// In en, this message translates to:
  /// **'Testing…'**
  String get aiProviderTesting;

  /// No description provided for @aiProviderTestLoading.
  ///
  /// In en, this message translates to:
  /// **'A local model can take a minute to load the first time.'**
  String get aiProviderTestLoading;

  /// No description provided for @aiProviderTestNever.
  ///
  /// In en, this message translates to:
  /// **'Not tested yet'**
  String get aiProviderTestNever;

  /// No description provided for @aiProviderTestNow.
  ///
  /// In en, this message translates to:
  /// **'Test now'**
  String get aiProviderTestNow;

  /// No description provided for @aiProviderTestPassed.
  ///
  /// In en, this message translates to:
  /// **'Passed {when}'**
  String aiProviderTestPassed(String when);

  /// No description provided for @aiProviderThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get aiProviderThisMonth;

  /// No description provided for @aiProviderThisMonthPhone.
  ///
  /// In en, this message translates to:
  /// **'This month on this phone'**
  String get aiProviderThisMonthPhone;

  /// No description provided for @aiProviderTitle.
  ///
  /// In en, this message translates to:
  /// **'Provider'**
  String get aiProviderTitle;

  /// No description provided for @aiProviderUsageAmount.
  ///
  /// In en, this message translates to:
  /// **'About {amount} by your price table.'**
  String aiProviderUsageAmount(String amount);

  /// No description provided for @aiProviderUsageLocal.
  ///
  /// In en, this message translates to:
  /// **'No cost, so no cap.'**
  String get aiProviderUsageLocal;

  /// No description provided for @aiProviderUsageNoPrice.
  ///
  /// In en, this message translates to:
  /// **'Add prices to see an amount.'**
  String get aiProviderUsageNoPrice;

  /// No description provided for @aiProviderUsedOfCap.
  ///
  /// In en, this message translates to:
  /// **'{used} of {cap} tokens'**
  String aiProviderUsedOfCap(String used, String cap);

  /// No description provided for @aiProviderUsedTokens.
  ///
  /// In en, this message translates to:
  /// **'{used} tokens'**
  String aiProviderUsedTokens(String used);

  /// No description provided for @aiQueueResume.
  ///
  /// In en, this message translates to:
  /// **'Resume the queue'**
  String get aiQueueResume;

  /// No description provided for @aiQueueStopped.
  ///
  /// In en, this message translates to:
  /// **'The queue stopped: {why}'**
  String aiQueueStopped(String why);

  /// No description provided for @aiSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get aiSave;

  /// No description provided for @aiSearchMentionClips.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{in 1 clip} other{in {count} clips}}'**
  String aiSearchMentionClips(int count);

  /// No description provided for @aiSearchMentions.
  ///
  /// In en, this message translates to:
  /// **'Mentioned in clips'**
  String get aiSearchMentions;

  /// No description provided for @aiSearchSummaries.
  ///
  /// In en, this message translates to:
  /// **'In summaries'**
  String get aiSearchSummaries;

  /// No description provided for @aiSentAll.
  ///
  /// In en, this message translates to:
  /// **'Full log'**
  String get aiSentAll;

  /// No description provided for @aiSentCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get aiSentCancelled;

  /// No description provided for @aiSentClip.
  ///
  /// In en, this message translates to:
  /// **'Clip'**
  String get aiSentClip;

  /// No description provided for @aiSentConnectionTest.
  ///
  /// In en, this message translates to:
  /// **'Connection test'**
  String get aiSentConnectionTest;

  /// No description provided for @aiSentDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get aiSentDone;

  /// No description provided for @aiSentFailed.
  ///
  /// In en, this message translates to:
  /// **'Sent, then failed'**
  String get aiSentFailed;

  /// No description provided for @aiSentFoot.
  ///
  /// In en, this message translates to:
  /// **'\"Sent, then failed\" did leave this device, and the provider may have charged for it.'**
  String get aiSentFoot;

  /// No description provided for @aiSentHint.
  ///
  /// In en, this message translates to:
  /// **'Every send to a provider and its outcome. No content.'**
  String get aiSentHint;

  /// No description provided for @aiSentHintPhone.
  ///
  /// In en, this message translates to:
  /// **'From this phone · no content'**
  String get aiSentHintPhone;

  /// No description provided for @aiSentHost.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get aiSentHost;

  /// No description provided for @aiSentJob.
  ///
  /// In en, this message translates to:
  /// **'Job'**
  String get aiSentJob;

  /// No description provided for @aiSentLead.
  ///
  /// In en, this message translates to:
  /// **'Everything that left this device for a provider: the time, the job, the clip, the host, the tokens and the outcome. No clip text and no reply text.'**
  String get aiSentLead;

  /// No description provided for @aiSentOutcome.
  ///
  /// In en, this message translates to:
  /// **'Outcome'**
  String get aiSentOutcome;

  /// No description provided for @aiSentTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get aiSentTime;

  /// No description provided for @aiSentTokens.
  ///
  /// In en, this message translates to:
  /// **'Tokens'**
  String get aiSentTokens;

  /// No description provided for @aiStarterAi.
  ///
  /// In en, this message translates to:
  /// **'AI'**
  String get aiStarterAi;

  /// No description provided for @aiStarterBusiness.
  ///
  /// In en, this message translates to:
  /// **'Money and business'**
  String get aiStarterBusiness;

  /// No description provided for @aiStarterCars.
  ///
  /// In en, this message translates to:
  /// **'Cars'**
  String get aiStarterCars;

  /// No description provided for @aiStarterCooking.
  ///
  /// In en, this message translates to:
  /// **'Cooking'**
  String get aiStarterCooking;

  /// No description provided for @aiStarterDocumentary.
  ///
  /// In en, this message translates to:
  /// **'Documentary'**
  String get aiStarterDocumentary;

  /// No description provided for @aiStarterEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get aiStarterEducation;

  /// No description provided for @aiStarterEntertainment.
  ///
  /// In en, this message translates to:
  /// **'Entertainment'**
  String get aiStarterEntertainment;

  /// No description provided for @aiStarterGaming.
  ///
  /// In en, this message translates to:
  /// **'Gaming'**
  String get aiStarterGaming;

  /// No description provided for @aiStarterHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get aiStarterHealth;

  /// No description provided for @aiStarterHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get aiStarterHistory;

  /// No description provided for @aiStarterKids.
  ///
  /// In en, this message translates to:
  /// **'Kids'**
  String get aiStarterKids;

  /// No description provided for @aiStarterLanguages.
  ///
  /// In en, this message translates to:
  /// **'Languages'**
  String get aiStarterLanguages;

  /// No description provided for @aiStarterMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get aiStarterMusic;

  /// No description provided for @aiStarterNews.
  ///
  /// In en, this message translates to:
  /// **'News'**
  String get aiStarterNews;

  /// No description provided for @aiStarterProgramming.
  ///
  /// In en, this message translates to:
  /// **'Programming'**
  String get aiStarterProgramming;

  /// No description provided for @aiStarterReligion.
  ///
  /// In en, this message translates to:
  /// **'Religion'**
  String get aiStarterReligion;

  /// No description provided for @aiStarterScience.
  ///
  /// In en, this message translates to:
  /// **'Science'**
  String get aiStarterScience;

  /// No description provided for @aiStarterSports.
  ///
  /// In en, this message translates to:
  /// **'Sports'**
  String get aiStarterSports;

  /// No description provided for @aiStarterTech.
  ///
  /// In en, this message translates to:
  /// **'Tech'**
  String get aiStarterTech;

  /// No description provided for @aiStarterTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get aiStarterTravel;

  /// No description provided for @aiSummarize.
  ///
  /// In en, this message translates to:
  /// **'Summarize'**
  String get aiSummarize;

  /// No description provided for @aiSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get aiSummary;

  /// No description provided for @aiSummaryAddressCopied.
  ///
  /// In en, this message translates to:
  /// **'Address copied'**
  String get aiSummaryAddressCopied;

  /// No description provided for @aiSummaryAiOff.
  ///
  /// In en, this message translates to:
  /// **'All AI is stopped. Turn it back on in Settings to summarize.'**
  String get aiSummaryAiOff;

  /// No description provided for @aiSummaryAssistantMark.
  ///
  /// In en, this message translates to:
  /// **'From the assistant'**
  String get aiSummaryAssistantMark;

  /// No description provided for @aiSummaryBusy.
  ///
  /// In en, this message translates to:
  /// **'Summarizing the clip'**
  String get aiSummaryBusy;

  /// No description provided for @aiSummaryByAssistant.
  ///
  /// In en, this message translates to:
  /// **'Saved by your assistant · {name} · {date}'**
  String aiSummaryByAssistant(String name, String date);

  /// No description provided for @aiSummaryCopied.
  ///
  /// In en, this message translates to:
  /// **'Summary copied'**
  String get aiSummaryCopied;

  /// No description provided for @aiSummaryCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get aiSummaryCopy;

  /// No description provided for @aiSummaryCopyAddress.
  ///
  /// In en, this message translates to:
  /// **'Copy the address'**
  String get aiSummaryCopyAddress;

  /// No description provided for @aiSummaryCopyInstructions.
  ///
  /// In en, this message translates to:
  /// **'Copy the instructions'**
  String get aiSummaryCopyInstructions;

  /// No description provided for @aiSummaryCost.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Summarizing it: about a thousand tokens} other{Summarizing it: about {count} thousand tokens}}'**
  String aiSummaryCost(int count);

  /// No description provided for @aiSummaryCostUnder.
  ///
  /// In en, this message translates to:
  /// **'Summarizing it: under a thousand tokens'**
  String get aiSummaryCostUnder;

  /// No description provided for @aiSummaryDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'It goes here and from your synced devices. The clip and its text stay.'**
  String get aiSummaryDeleteMessage;

  /// No description provided for @aiSummaryDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this summary?'**
  String get aiSummaryDeleteTitle;

  /// No description provided for @aiSummaryEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get aiSummaryEdit;

  /// No description provided for @aiSummaryEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit the summary'**
  String get aiSummaryEditTitle;

  /// No description provided for @aiSummaryEditedKeep.
  ///
  /// In en, this message translates to:
  /// **'Never written over without your say'**
  String get aiSummaryEditedKeep;

  /// No description provided for @aiSummaryEditedLine.
  ///
  /// In en, this message translates to:
  /// **'You edited it · {date}'**
  String aiSummaryEditedLine(String date);

  /// No description provided for @aiSummaryEditedMark.
  ///
  /// In en, this message translates to:
  /// **'Edited by hand'**
  String get aiSummaryEditedMark;

  /// No description provided for @aiSummaryExtra.
  ///
  /// In en, this message translates to:
  /// **'Your instructions'**
  String get aiSummaryExtra;

  /// No description provided for @aiSummaryExtraExample.
  ///
  /// In en, this message translates to:
  /// **'Focus on the commands and tools'**
  String get aiSummaryExtraExample;

  /// No description provided for @aiSummaryExtraHint.
  ///
  /// In en, this message translates to:
  /// **'Sent with every summary, marked as yours. Up to 400 characters.'**
  String get aiSummaryExtraHint;

  /// No description provided for @aiSummaryFailed.
  ///
  /// In en, this message translates to:
  /// **'The summary was not made'**
  String get aiSummaryFailed;

  /// No description provided for @aiSummaryFromBoth.
  ///
  /// In en, this message translates to:
  /// **'From what was said and the screen text'**
  String get aiSummaryFromBoth;

  /// No description provided for @aiSummaryFromCaptions.
  ///
  /// In en, this message translates to:
  /// **'From the platform transcript ({language})'**
  String aiSummaryFromCaptions(String language);

  /// No description provided for @aiSummaryFromScreen.
  ///
  /// In en, this message translates to:
  /// **'From the screen text'**
  String get aiSummaryFromScreen;

  /// No description provided for @aiSummaryFromSpeech.
  ///
  /// In en, this message translates to:
  /// **'From a machine transcription ({language})'**
  String aiSummaryFromSpeech(String language);

  /// No description provided for @aiSummaryFromTranslation.
  ///
  /// In en, this message translates to:
  /// **'From a machine translation ({language})'**
  String aiSummaryFromTranslation(String language);

  /// No description provided for @aiSummaryHas.
  ///
  /// In en, this message translates to:
  /// **'Has a summary'**
  String get aiSummaryHas;

  /// No description provided for @aiSummaryInstructionsCopied.
  ///
  /// In en, this message translates to:
  /// **'Instructions copied'**
  String get aiSummaryInstructionsCopied;

  /// No description provided for @aiSummaryInstructionsNote.
  ///
  /// In en, this message translates to:
  /// **'Sent word for word with the clip’s text. The model’s rules are in English whatever language the summary is written in.'**
  String get aiSummaryInstructionsNote;

  /// No description provided for @aiSummaryInstructionsTitle.
  ///
  /// In en, this message translates to:
  /// **'The instructions sent'**
  String get aiSummaryInstructionsTitle;

  /// No description provided for @aiSummaryJump.
  ///
  /// In en, this message translates to:
  /// **'Play from {time}'**
  String aiSummaryJump(String time);

  /// No description provided for @aiSummaryLength.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get aiSummaryLength;

  /// No description provided for @aiSummaryLengthAt.
  ///
  /// In en, this message translates to:
  /// **'Length: {length}'**
  String aiSummaryLengthAt(String length);

  /// No description provided for @aiSummaryLengthLong.
  ///
  /// In en, this message translates to:
  /// **'Detailed'**
  String get aiSummaryLengthLong;

  /// No description provided for @aiSummaryLengthLongHint.
  ///
  /// In en, this message translates to:
  /// **'Seven sentences and eight key points'**
  String get aiSummaryLengthLongHint;

  /// No description provided for @aiSummaryLengthMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get aiSummaryLengthMedium;

  /// No description provided for @aiSummaryLengthMediumHint.
  ///
  /// In en, this message translates to:
  /// **'Four sentences and five key points'**
  String get aiSummaryLengthMediumHint;

  /// No description provided for @aiSummaryLengthNote.
  ///
  /// In en, this message translates to:
  /// **'This summary is made again at the length you choose, and the next ones are written at it too.'**
  String get aiSummaryLengthNote;

  /// No description provided for @aiSummaryLengthShort.
  ///
  /// In en, this message translates to:
  /// **'Short'**
  String get aiSummaryLengthShort;

  /// No description provided for @aiSummaryLengthShortHint.
  ///
  /// In en, this message translates to:
  /// **'Two sentences and three key points'**
  String get aiSummaryLengthShortHint;

  /// No description provided for @aiSummaryLengthTitle.
  ///
  /// In en, this message translates to:
  /// **'Summary length'**
  String get aiSummaryLengthTitle;

  /// No description provided for @aiSummaryMade.
  ///
  /// In en, this message translates to:
  /// **'AI-generated · {model} · {date}'**
  String aiSummaryMade(String model, String date);

  /// No description provided for @aiSummaryMentions.
  ///
  /// In en, this message translates to:
  /// **'Mentioned in the clip'**
  String get aiSummaryMentions;

  /// No description provided for @aiSummaryNoModel.
  ///
  /// In en, this message translates to:
  /// **'Choose a model for summaries on the provider page first.'**
  String get aiSummaryNoModel;

  /// No description provided for @aiSummaryNoProvider.
  ///
  /// In en, this message translates to:
  /// **'Add a provider in Settings to summarize clips here.'**
  String get aiSummaryNoProvider;

  /// No description provided for @aiSummaryNoText.
  ///
  /// In en, this message translates to:
  /// **'A summary is made from the clip\'s text. Transcribe it first.'**
  String get aiSummaryNoText;

  /// No description provided for @aiSummaryNoTextAction.
  ///
  /// In en, this message translates to:
  /// **'Transcribe it'**
  String get aiSummaryNoTextAction;

  /// No description provided for @aiSummaryNoTextHere.
  ///
  /// In en, this message translates to:
  /// **'A summary is made from the clip\'s text, and this phone has none for it.'**
  String get aiSummaryNoTextHere;

  /// No description provided for @aiSummaryNone.
  ///
  /// In en, this message translates to:
  /// **'No summary for this clip'**
  String get aiSummaryNone;

  /// No description provided for @aiSummaryNoneYet.
  ///
  /// In en, this message translates to:
  /// **'No summary for this clip yet'**
  String get aiSummaryNoneYet;

  /// No description provided for @aiSummaryNoteEach.
  ///
  /// In en, this message translates to:
  /// **'Nothing is summarized from here: a summary is asked for clip by clip, where its cost shows.'**
  String get aiSummaryNoteEach;

  /// No description provided for @aiSummaryNoteKept.
  ///
  /// In en, this message translates to:
  /// **'A summary already made stays as it is until you regenerate it.'**
  String get aiSummaryNoteKept;

  /// No description provided for @aiSummaryPart.
  ///
  /// In en, this message translates to:
  /// **'Part {step} of {steps}'**
  String aiSummaryPart(int step, int steps);

  /// No description provided for @aiSummaryPoints.
  ///
  /// In en, this message translates to:
  /// **'Key points'**
  String get aiSummaryPoints;

  /// No description provided for @aiSummaryProviderPage.
  ///
  /// In en, this message translates to:
  /// **'Provider page'**
  String get aiSummaryProviderPage;

  /// No description provided for @aiSummaryRegenerate.
  ///
  /// In en, this message translates to:
  /// **'Regenerate'**
  String get aiSummaryRegenerate;

  /// No description provided for @aiSummaryReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get aiSummaryReplace;

  /// No description provided for @aiSummaryReplaceMessage.
  ///
  /// In en, this message translates to:
  /// **'A new summary is written over the one you edited.'**
  String get aiSummaryReplaceMessage;

  /// No description provided for @aiSummaryReplaceTitle.
  ///
  /// In en, this message translates to:
  /// **'Replace your edit?'**
  String get aiSummaryReplaceTitle;

  /// No description provided for @aiSummaryScreenAfter.
  ///
  /// In en, this message translates to:
  /// **'The screen was read after this summary, and it shows what was not said.'**
  String get aiSummaryScreenAfter;

  /// No description provided for @aiSummaryScreenAfterAction.
  ///
  /// In en, this message translates to:
  /// **'Summarize it with the screen text'**
  String get aiSummaryScreenAfterAction;

  /// No description provided for @aiSummaryScreenNote.
  ///
  /// In en, this message translates to:
  /// **'The screen text was read by machine and may misspell names.'**
  String get aiSummaryScreenNote;

  /// No description provided for @aiSummaryScreenSetting.
  ///
  /// In en, this message translates to:
  /// **'What is written on screen'**
  String get aiSummaryScreenSetting;

  /// No description provided for @aiSummaryScreenSettingHint.
  ///
  /// In en, this message translates to:
  /// **'When a clip’s screen has been read, it is summarized from that and from what was said together. Sent as text, never as an image.'**
  String get aiSummaryScreenSettingHint;

  /// No description provided for @aiSummaryShowInstructions.
  ///
  /// In en, this message translates to:
  /// **'Show the instructions'**
  String get aiSummaryShowInstructions;

  /// No description provided for @aiSummaryStale.
  ///
  /// In en, this message translates to:
  /// **'The clip\'s text changed after this summary.'**
  String get aiSummaryStale;

  /// No description provided for @aiSummaryStaleAction.
  ///
  /// In en, this message translates to:
  /// **'Summarize again from the current text'**
  String get aiSummaryStaleAction;

  /// No description provided for @aiSummaryTerms.
  ///
  /// In en, this message translates to:
  /// **'Names kept as written'**
  String get aiSummaryTerms;

  /// No description provided for @aiSummaryTermsExample.
  ///
  /// In en, this message translates to:
  /// **'e.g. RAG, Transformer, Claude Code'**
  String get aiSummaryTermsExample;

  /// No description provided for @aiSummaryTermsHint.
  ///
  /// In en, this message translates to:
  /// **'Tools, people and terms the summary spells exactly as you write them, even where a machine transcript misheard them.'**
  String get aiSummaryTermsHint;

  /// No description provided for @aiSummaryTranscribeFirst.
  ///
  /// In en, this message translates to:
  /// **'Transcribe the speech first, to summarize both'**
  String get aiSummaryTranscribeFirst;

  /// No description provided for @aiSummaryWithScreen.
  ///
  /// In en, this message translates to:
  /// **'{source} and the screen text'**
  String aiSummaryWithScreen(String source);

  /// No description provided for @aiTaskQuestions.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get aiTaskQuestions;

  /// No description provided for @aiTaskQuestionsCost.
  ///
  /// In en, this message translates to:
  /// **'One question: up to 20 thousand tokens, most far fewer'**
  String get aiTaskQuestionsCost;

  /// No description provided for @aiTaskSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get aiTaskSummary;

  /// No description provided for @aiTaskSummaryCost.
  ///
  /// In en, this message translates to:
  /// **'An hour-long clip: about 9 thousand tokens'**
  String get aiTaskSummaryCost;

  /// No description provided for @aiTaskTags.
  ///
  /// In en, this message translates to:
  /// **'Automatic tags'**
  String get aiTaskTags;

  /// No description provided for @aiTaskTagsCost.
  ///
  /// In en, this message translates to:
  /// **'Many light jobs: the smaller model is enough'**
  String get aiTaskTagsCost;

  /// No description provided for @aiTaskTranslation.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get aiTaskTranslation;

  /// No description provided for @aiTaskTranslationCost.
  ///
  /// In en, this message translates to:
  /// **'The dearest job: its output is as long as its input'**
  String get aiTaskTranslationCost;

  /// No description provided for @aiTemplateAnthropic.
  ///
  /// In en, this message translates to:
  /// **'Claude models'**
  String get aiTemplateAnthropic;

  /// No description provided for @aiTemplateDeepSeek.
  ///
  /// In en, this message translates to:
  /// **'Low cost, and the steadiest in our own use'**
  String get aiTemplateDeepSeek;

  /// No description provided for @aiTemplateGemini.
  ///
  /// In en, this message translates to:
  /// **'Free, but often busy; a free key makes your texts training material that people read'**
  String get aiTemplateGemini;

  /// No description provided for @aiTemplateGroq.
  ///
  /// In en, this message translates to:
  /// **'Fast, with open models'**
  String get aiTemplateGroq;

  /// No description provided for @aiTemplateLmStudio.
  ///
  /// In en, this message translates to:
  /// **'The same, with a window of its own'**
  String get aiTemplateLmStudio;

  /// No description provided for @aiTemplateOllama.
  ///
  /// In en, this message translates to:
  /// **'You install it and pull its model; the app only connects to it'**
  String get aiTemplateOllama;

  /// No description provided for @aiTemplateOpenAi.
  ///
  /// In en, this message translates to:
  /// **'GPT models'**
  String get aiTemplateOpenAi;

  /// No description provided for @aiTemplateOpenRouter.
  ///
  /// In en, this message translates to:
  /// **'One key for many providers'**
  String get aiTemplateOpenRouter;

  /// No description provided for @aiTemplateOther.
  ///
  /// In en, this message translates to:
  /// **'Another address…'**
  String get aiTemplateOther;

  /// No description provided for @aiTemplateOtherHint.
  ///
  /// In en, this message translates to:
  /// **'Any server that speaks the OpenAI shape'**
  String get aiTemplateOtherHint;

  /// No description provided for @aiUnfinishedRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get aiUnfinishedRetry;

  /// No description provided for @aiUnfinishedRow.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 job: {why}} other{{count} jobs: {why}}}'**
  String aiUnfinishedRow(int count, String why);

  /// No description provided for @aiUnfinishedSkip.
  ///
  /// In en, this message translates to:
  /// **'Let them go'**
  String get aiUnfinishedSkip;

  /// No description provided for @aiUnfinishedTitle.
  ///
  /// In en, this message translates to:
  /// **'Did not finish'**
  String get aiUnfinishedTitle;

  /// No description provided for @aiUnprotectedHolder.
  ///
  /// In en, this message translates to:
  /// **'Whoever holds your unlocked device can spend the key through the app\'s buttons, but cannot read it.'**
  String get aiUnprotectedHolder;

  /// No description provided for @aiUnprotectedNetwork.
  ///
  /// In en, this message translates to:
  /// **'A provider on your own network is reached without encryption, so anyone watching the network sees its requests.'**
  String get aiUnprotectedNetwork;

  /// No description provided for @aiUnprotectedProgram.
  ///
  /// In en, this message translates to:
  /// **'A program running under your account on this computer can read the key. A spending limit at the provider, and a key used by this app alone, limit the damage.'**
  String get aiUnprotectedProgram;

  /// No description provided for @aiUnprotectedProvider.
  ///
  /// In en, this message translates to:
  /// **'What the provider does with what it received, and what a linked assistant does with what it read.'**
  String get aiUnprotectedProvider;

  /// No description provided for @aiUnprotectedProviderPhone.
  ///
  /// In en, this message translates to:
  /// **'What the provider does with what it received.'**
  String get aiUnprotectedProviderPhone;

  /// No description provided for @aiUnprotectedTitle.
  ///
  /// In en, this message translates to:
  /// **'What the app cannot protect'**
  String get aiUnprotectedTitle;

  /// No description provided for @aiWizardAddLocal.
  ///
  /// In en, this message translates to:
  /// **'Add the provider'**
  String get aiWizardAddLocal;

  /// No description provided for @aiWizardAddressBad.
  ///
  /// In en, this message translates to:
  /// **'This is not an address a provider can use.'**
  String get aiWizardAddressBad;

  /// No description provided for @aiWizardAddressField.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get aiWizardAddressField;

  /// No description provided for @aiWizardAddressFieldPhone.
  ///
  /// In en, this message translates to:
  /// **'The program\'s address on your network'**
  String get aiWizardAddressFieldPhone;

  /// No description provided for @aiWizardAddressQuery.
  ///
  /// In en, this message translates to:
  /// **'The key goes in its own field, not in the address.'**
  String get aiWizardAddressQuery;

  /// No description provided for @aiWizardAddressTitle.
  ///
  /// In en, this message translates to:
  /// **'The address'**
  String get aiWizardAddressTitle;

  /// No description provided for @aiWizardAgree.
  ///
  /// In en, this message translates to:
  /// **'Agree and add the provider'**
  String get aiWizardAgree;

  /// No description provided for @aiWizardBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get aiWizardBack;

  /// No description provided for @aiWizardBeforePaste.
  ///
  /// In en, this message translates to:
  /// **'Before you paste it'**
  String get aiWizardBeforePaste;

  /// No description provided for @aiWizardChooseTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the provider'**
  String get aiWizardChooseTitle;

  /// No description provided for @aiWizardCloudGroup.
  ///
  /// In en, this message translates to:
  /// **'On the internet, with a key'**
  String get aiWizardCloudGroup;

  /// No description provided for @aiWizardDisclosureTitle.
  ///
  /// In en, this message translates to:
  /// **'What leaves your device'**
  String get aiWizardDisclosureTitle;

  /// No description provided for @aiWizardFeaturesOff.
  ///
  /// In en, this message translates to:
  /// **'The features stay off after this step. You switch each one on from its own settings.'**
  String get aiWizardFeaturesOff;

  /// No description provided for @aiWizardKeyCreate.
  ///
  /// In en, this message translates to:
  /// **'Create a key on the provider\'s keys page.'**
  String get aiWizardKeyCreate;

  /// No description provided for @aiWizardKeyField.
  ///
  /// In en, this message translates to:
  /// **'Paste the key'**
  String get aiWizardKeyField;

  /// No description provided for @aiWizardKeyForeign.
  ///
  /// In en, this message translates to:
  /// **'This looks like another provider\'s key.'**
  String get aiWizardKeyForeign;

  /// No description provided for @aiWizardKeyNoteComputer.
  ///
  /// In en, this message translates to:
  /// **'Kept encrypted on this computer alone, and never shown after saving. Clear the clipboard after pasting.'**
  String get aiWizardKeyNoteComputer;

  /// No description provided for @aiWizardKeyNotePhone.
  ///
  /// In en, this message translates to:
  /// **'Kept encrypted on this phone alone, and never shown after saving. The keyboard does not learn it.'**
  String get aiWizardKeyNotePhone;

  /// No description provided for @aiWizardKeyTitle.
  ///
  /// In en, this message translates to:
  /// **'The key'**
  String get aiWizardKeyTitle;

  /// No description provided for @aiWizardLocalAlwaysOn.
  ///
  /// In en, this message translates to:
  /// **'For your phone to reach it too, run it on a machine that is always on and open it to the network.'**
  String get aiWizardLocalAlwaysOn;

  /// No description provided for @aiWizardLocalGroup.
  ///
  /// In en, this message translates to:
  /// **'On my network, no key'**
  String get aiWizardLocalGroup;

  /// No description provided for @aiWizardLocalInstall.
  ///
  /// In en, this message translates to:
  /// **'The app does not install the program or pull its models. Install it and pull a model from it first.'**
  String get aiWizardLocalInstall;

  /// No description provided for @aiWizardLocalListens.
  ///
  /// In en, this message translates to:
  /// **'The program listens on its own machine only until you open it to the network in its settings.'**
  String get aiWizardLocalListens;

  /// No description provided for @aiWizardLocalOpen.
  ///
  /// In en, this message translates to:
  /// **'The program has no password: everyone on your network reaches it once it is opened to it.'**
  String get aiWizardLocalOpen;

  /// No description provided for @aiWizardLocalPhoneAddress.
  ///
  /// In en, this message translates to:
  /// **'Type the address of the machine the program runs on. localhost means the phone itself, so it does not work here.'**
  String get aiWizardLocalPhoneAddress;

  /// No description provided for @aiWizardModelsTitle.
  ///
  /// In en, this message translates to:
  /// **'A model for each job'**
  String get aiWizardModelsTitle;

  /// No description provided for @aiWizardNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get aiWizardNext;

  /// No description provided for @aiWizardNoCharge.
  ///
  /// In en, this message translates to:
  /// **'Nothing is charged now. Every job starts when you ask, and its cost is shown first.'**
  String get aiWizardNoCharge;

  /// No description provided for @aiWizardNotSentBody.
  ///
  /// In en, this message translates to:
  /// **'The video, the audio, your server\'s address, and anything in your library you did not ask about.'**
  String get aiWizardNotSentBody;

  /// No description provided for @aiWizardNotSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Not sent'**
  String get aiWizardNotSentTitle;

  /// No description provided for @aiWizardOpenKeys.
  ///
  /// In en, this message translates to:
  /// **'Open the keys page'**
  String get aiWizardOpenKeys;

  /// No description provided for @aiWizardPolicyTitle.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s policy'**
  String aiWizardPolicyTitle(String name);

  /// No description provided for @aiWizardProxyKey.
  ///
  /// In en, this message translates to:
  /// **'Key (only if you put a proxy in front of it)'**
  String get aiWizardProxyKey;

  /// No description provided for @aiWizardProxyKeyHint.
  ///
  /// In en, this message translates to:
  /// **'Leave it empty'**
  String get aiWizardProxyKeyHint;

  /// No description provided for @aiWizardRecommended.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get aiWizardRecommended;

  /// No description provided for @aiWizardRetest.
  ///
  /// In en, this message translates to:
  /// **'Test again'**
  String get aiWizardRetest;

  /// No description provided for @aiWizardSentBody.
  ///
  /// In en, this message translates to:
  /// **'The text of a clip you ask about, packed small, with its title, channel name and length.'**
  String get aiWizardSentBody;

  /// No description provided for @aiWizardSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Sent to the provider'**
  String get aiWizardSentTitle;

  /// No description provided for @aiWizardStep.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of {total}'**
  String aiWizardStep(int step, int total);

  /// No description provided for @aiWizardSubscription.
  ///
  /// In en, this message translates to:
  /// **'A Claude or ChatGPT subscription does not include an API key. A key is created and paid for on the provider’s developer pages, and billed by use.'**
  String get aiWizardSubscription;

  /// No description provided for @aiWizardSubscriptionOnly.
  ///
  /// In en, this message translates to:
  /// **'I only have a subscription'**
  String get aiWizardSubscriptionOnly;

  /// No description provided for @aiWizardTestButton.
  ///
  /// In en, this message translates to:
  /// **'Test the connection'**
  String get aiWizardTestButton;

  /// No description provided for @aiWizardTestTitle.
  ///
  /// In en, this message translates to:
  /// **'Connection test'**
  String get aiWizardTestTitle;

  /// No description provided for @aiWizardTipLimit.
  ///
  /// In en, this message translates to:
  /// **'A spending limit at the provider itself. The app\'s cap is the second line of defence, not the first.'**
  String get aiWizardTipLimit;

  /// No description provided for @aiWizardTipOwnKey.
  ///
  /// In en, this message translates to:
  /// **'A key for this app alone, not one other tools share: cancelling it stops nothing else.'**
  String get aiWizardTipOwnKey;

  /// No description provided for @aiWizardTipScope.
  ///
  /// In en, this message translates to:
  /// **'The narrowest permission the provider allows for the key.'**
  String get aiWizardTipScope;

  /// No description provided for @aiWizardTitle.
  ///
  /// In en, this message translates to:
  /// **'Add a provider'**
  String get aiWizardTitle;

  /// No description provided for @aiWizardTypeModel.
  ///
  /// In en, this message translates to:
  /// **'Model name'**
  String get aiWizardTypeModel;

  /// No description provided for @aiWizardYouSeeBody.
  ///
  /// In en, this message translates to:
  /// **'Every send is listed in the sent log: the time, the clip and the tokens, never the content.'**
  String get aiWizardYouSeeBody;

  /// No description provided for @aiWizardYouSeeTitle.
  ///
  /// In en, this message translates to:
  /// **'You see it'**
  String get aiWizardYouSeeTitle;

  /// No description provided for @allDownloadsFinished.
  ///
  /// In en, this message translates to:
  /// **'All downloads finished.'**
  String get allDownloadsFinished;

  /// No description provided for @allFolders.
  ///
  /// In en, this message translates to:
  /// **'All folders'**
  String get allFolders;

  /// No description provided for @allPlatforms.
  ///
  /// In en, this message translates to:
  /// **'All platforms'**
  String get allPlatforms;

  /// No description provided for @alreadyInPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Already added'**
  String get alreadyInPlaylist;

  /// No description provided for @alreadySubscribed.
  ///
  /// In en, this message translates to:
  /// **'This channel is already followed'**
  String get alreadySubscribed;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'MeTube Super'**
  String get appTitle;

  /// No description provided for @appearanceAndLanguage.
  ///
  /// In en, this message translates to:
  /// **'Appearance & language'**
  String get appearanceAndLanguage;

  /// No description provided for @askAbout.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{about 1 thousand tokens} other{about {count} thousand tokens}}'**
  String askAbout(int count);

  /// No description provided for @askAnother.
  ///
  /// In en, this message translates to:
  /// **'Another question about this clip'**
  String get askAnother;

  /// No description provided for @askAnotherQuestion.
  ///
  /// In en, this message translates to:
  /// **'Another question'**
  String get askAnotherQuestion;

  /// No description provided for @askAnswerCopied.
  ///
  /// In en, this message translates to:
  /// **'Answer copied'**
  String get askAnswerCopied;

  /// No description provided for @askClear.
  ///
  /// In en, this message translates to:
  /// **'Clear conversation'**
  String get askClear;

  /// No description provided for @askClipField.
  ///
  /// In en, this message translates to:
  /// **'Ask this clip'**
  String get askClipField;

  /// No description provided for @askCost.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get askCost;

  /// No description provided for @askEnterToAsk.
  ///
  /// In en, this message translates to:
  /// **'Enter asks. Nothing is sent before.'**
  String get askEnterToAsk;

  /// No description provided for @askFromModel.
  ///
  /// In en, this message translates to:
  /// **'from the model\'s knowledge, not your library'**
  String get askFromModel;

  /// No description provided for @askKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep conversations'**
  String get askKeep;

  /// No description provided for @askKeepHint.
  ///
  /// In en, this message translates to:
  /// **'Off: a conversation is gone when you close the clip or the search. On keeps it on this computer only.'**
  String get askKeepHint;

  /// No description provided for @askLibraryHere.
  ///
  /// In en, this message translates to:
  /// **'Searches your library on this computer, then sends only the matching excerpts to {where}.'**
  String askLibraryHere(String where);

  /// No description provided for @askLibraryRow.
  ///
  /// In en, this message translates to:
  /// **'Ask your library about this'**
  String get askLibraryRow;

  /// No description provided for @askLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask your library'**
  String get askLibraryTitle;

  /// No description provided for @askLibraryType.
  ///
  /// In en, this message translates to:
  /// **'Type your question after the ?'**
  String get askLibraryType;

  /// No description provided for @askLimitsLine.
  ///
  /// In en, this message translates to:
  /// **'up to {steps} and {thousands} thousand tokens a question'**
  String askLimitsLine(String steps, String thousands);

  /// No description provided for @askModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get askModel;

  /// No description provided for @askNoModel.
  ///
  /// In en, this message translates to:
  /// **'No model yet: choose one for questions.'**
  String get askNoModel;

  /// No description provided for @askNotKept.
  ///
  /// In en, this message translates to:
  /// **'The conversation is not kept: it is gone when you close the clip.'**
  String get askNotKept;

  /// No description provided for @askNotSent.
  ///
  /// In en, this message translates to:
  /// **'Not sent'**
  String get askNotSent;

  /// No description provided for @askNoteCited.
  ///
  /// In en, this message translates to:
  /// **'Answers cite your clips\' transcripts, and each citation jumps to its second. Anything uncited is marked “from the model\'s knowledge, not your library”.'**
  String get askNoteCited;

  /// No description provided for @askNoteLocal.
  ///
  /// In en, this message translates to:
  /// **'The search runs on this computer; only matching excerpts reach the provider.'**
  String get askNoteLocal;

  /// No description provided for @askNoteLocalPhone.
  ///
  /// In en, this message translates to:
  /// **'The search runs on this phone; only matching excerpts reach the provider.'**
  String get askNoteLocalPhone;

  /// No description provided for @askNotePrivate.
  ///
  /// In en, this message translates to:
  /// **'Nothing from clips in your private folders and tags is sent to a provider on the internet.'**
  String get askNotePrivate;

  /// No description provided for @askOffHint.
  ///
  /// In en, this message translates to:
  /// **'Off: no question field, and nothing is sent.'**
  String get askOffHint;

  /// No description provided for @askPrivateBefore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Nothing from 1 clip in your private folders and tags.} other{Nothing from {count} clips in your private folders and tags.}}'**
  String askPrivateBefore(int count);

  /// No description provided for @askPrivateClip.
  ///
  /// In en, this message translates to:
  /// **'This clip is in a private folder or tag, so its text is not sent to a provider on the internet. A provider on your own network can be asked about it.'**
  String get askPrivateClip;

  /// No description provided for @askPrivateNotSent.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Nothing was sent from 1 private clip.} other{Nothing was sent from {count} private clips.}}'**
  String askPrivateNotSent(int count);

  /// No description provided for @askSearchOn.
  ///
  /// In en, this message translates to:
  /// **'Search on · about {thousands} thousand tokens'**
  String askSearchOn(String thousands);

  /// No description provided for @askSends.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get askSends;

  /// No description provided for @askSendsTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get askSendsTo;

  /// No description provided for @askSendsWhat.
  ///
  /// In en, this message translates to:
  /// **'Your question, and the excerpts the search finds in your library.'**
  String get askSendsWhat;

  /// No description provided for @askSources.
  ///
  /// In en, this message translates to:
  /// **'Citations'**
  String get askSources;

  /// No description provided for @askStepRead.
  ///
  /// In en, this message translates to:
  /// **'Step {n} of {of} · reading what was said at {at}'**
  String askStepRead(String n, String of, String at);

  /// No description provided for @askStepSearch.
  ///
  /// In en, this message translates to:
  /// **'Step {n} of {of} · searching for “{query}”'**
  String askStepSearch(String n, String of, String query);

  /// No description provided for @askSteps.
  ///
  /// In en, this message translates to:
  /// **'Step limit per question'**
  String get askSteps;

  /// No description provided for @askStepsHint.
  ///
  /// In en, this message translates to:
  /// **'A step is one search of your library or one excerpt read. At the limit it answers with what it found.'**
  String get askStepsHint;

  /// No description provided for @askStepsValue.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 step} other{{count} steps}}'**
  String askStepsValue(int count);

  /// No description provided for @askStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get askStop;

  /// No description provided for @askStoppedSteps.
  ///
  /// In en, this message translates to:
  /// **'The search stopped at the limit of {steps} steps. This is what it found so far:'**
  String askStoppedSteps(String steps);

  /// No description provided for @askStoppedTokens.
  ///
  /// In en, this message translates to:
  /// **'The search stopped at the token limit. This is what it found so far:'**
  String get askStoppedTokens;

  /// No description provided for @askSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'An “Ask this clip” field appears in the reading room, and “Ask your library” in search (Ctrl+K).'**
  String get askSwitchHint;

  /// No description provided for @askSwitchHintPhone.
  ///
  /// In en, this message translates to:
  /// **'An “Ask” tab appears beside a clip’s transcript and summary, and “Ask your library about this” under the library search.'**
  String get askSwitchHintPhone;

  /// No description provided for @askTab.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get askTab;

  /// No description provided for @askThinking.
  ///
  /// In en, this message translates to:
  /// **'Looking through the clip…'**
  String get askThinking;

  /// No description provided for @askTokens.
  ///
  /// In en, this message translates to:
  /// **'Token limit per question'**
  String get askTokens;

  /// No description provided for @askTokensHint.
  ///
  /// In en, this message translates to:
  /// **'It stops there even if steps remain. What is spent counts toward the month\'s usage and cap.'**
  String get askTokensHint;

  /// No description provided for @askTokensUsed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 token} other{{count} tokens}}'**
  String askTokensUsed(int count);

  /// No description provided for @askTokensValue.
  ///
  /// In en, this message translates to:
  /// **'{thousands} thousand tokens'**
  String askTokensValue(String thousands);

  /// No description provided for @assistantTranslationSourceLine.
  ///
  /// In en, this message translates to:
  /// **'Translated by {assistant} from {language} · {date}'**
  String assistantTranslationSourceLine(
    String assistant,
    String language,
    String date,
  );

  /// No description provided for @audioChannels.
  ///
  /// In en, this message translates to:
  /// **'{count} channels'**
  String audioChannels(int count);

  /// No description provided for @audioMono.
  ///
  /// In en, this message translates to:
  /// **'Mono'**
  String get audioMono;

  /// No description provided for @audioOnly.
  ///
  /// In en, this message translates to:
  /// **'Audio only'**
  String get audioOnly;

  /// No description provided for @audioStereo.
  ///
  /// In en, this message translates to:
  /// **'Stereo'**
  String get audioStereo;

  /// No description provided for @authHelper.
  ///
  /// In en, this message translates to:
  /// **'Leave empty for open servers (no password)'**
  String get authHelper;

  /// No description provided for @authentication.
  ///
  /// In en, this message translates to:
  /// **'Authentication (optional)'**
  String get authentication;

  /// No description provided for @autoBuilt.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get autoBuilt;

  /// No description provided for @autoCheckUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check automatically'**
  String get autoCheckUpdates;

  /// No description provided for @autoCheckUpdatesHelp.
  ///
  /// In en, this message translates to:
  /// **'Looks for a new version in the background about twice a day.'**
  String get autoCheckUpdatesHelp;

  /// No description provided for @autoRestoreSuccess.
  ///
  /// In en, this message translates to:
  /// **'Data restored from the backup.'**
  String get autoRestoreSuccess;

  /// No description provided for @autoRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry when the network returns'**
  String get autoRetry;

  /// No description provided for @autoRetryHelp.
  ///
  /// In en, this message translates to:
  /// **'Anything that failed because the network dropped is retried on its own when it returns. Server refusals are not retried: repeating them unchanged just fails again.'**
  String get autoRetryHelp;

  /// No description provided for @autoSwitchDisabledHint.
  ///
  /// In en, this message translates to:
  /// **'Auto-switching is off, so the app uses the single Server URL from Settings.'**
  String get autoSwitchDisabledHint;

  /// No description provided for @autoTagsActAfter.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get autoTagsActAfter;

  /// No description provided for @autoTagsActAfterHome.
  ///
  /// In en, this message translates to:
  /// **'Every new clip is tagged on its own once it finishes downloading.'**
  String get autoTagsActAfterHome;

  /// No description provided for @autoTagsActAfterValue.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Every new clip is tagged on its own once it finishes downloading, up to 1 a day.} other{Every new clip is tagged on its own once it finishes downloading, up to {count} a day.}}'**
  String autoTagsActAfterValue(int count);

  /// No description provided for @autoTagsActCost.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get autoTagsActCost;

  /// No description provided for @autoTagsActCostValue.
  ///
  /// In en, this message translates to:
  /// **'{clips} in {requests}, about {tokens} tokens.'**
  String autoTagsActCostValue(String clips, String requests, String tokens);

  /// No description provided for @autoTagsActNotSent.
  ///
  /// In en, this message translates to:
  /// **'Not sent'**
  String get autoTagsActNotSent;

  /// No description provided for @autoTagsActNotSentValue.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 clip in your private folders and tags.} other{{count} clips in your private folders and tags.}}'**
  String autoTagsActNotSentValue(int count);

  /// No description provided for @autoTagsActSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get autoTagsActSent;

  /// No description provided for @autoTagsActSentValue.
  ///
  /// In en, this message translates to:
  /// **'Each clip’s title, channel, platform and folder, and a piece of its transcript when it has one.'**
  String get autoTagsActSentValue;

  /// No description provided for @autoTagsActTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn on automatic tags'**
  String get autoTagsActTitle;

  /// No description provided for @autoTagsActTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get autoTagsActTo;

  /// No description provided for @autoTagsActYours.
  ///
  /// In en, this message translates to:
  /// **'Your tags'**
  String get autoTagsActYours;

  /// No description provided for @autoTagsActYoursValue.
  ///
  /// In en, this message translates to:
  /// **'The ones you added by hand are never touched, and they are the first in the list.'**
  String get autoTagsActYoursValue;

  /// No description provided for @autoTagsApprove.
  ///
  /// In en, this message translates to:
  /// **'Tag them now'**
  String get autoTagsApprove;

  /// No description provided for @autoTagsBusy.
  ///
  /// In en, this message translates to:
  /// **'Tagging now: {done} of {total}'**
  String autoTagsBusy(String done, String total);

  /// No description provided for @autoTagsBusyHint.
  ///
  /// In en, this message translates to:
  /// **'What is tagged shows in the library as it goes. Pausing keeps what is done.'**
  String get autoTagsBusyHint;

  /// No description provided for @autoTagsClipCost.
  ///
  /// In en, this message translates to:
  /// **'about {tokens} tokens'**
  String autoTagsClipCost(String tokens);

  /// No description provided for @autoTagsClipNone.
  ///
  /// In en, this message translates to:
  /// **'No automatic tag for this clip: the model found none it was sure enough of.'**
  String get autoTagsClipNone;

  /// No description provided for @autoTagsClipNote.
  ///
  /// In en, this message translates to:
  /// **'Keeping it makes it your tag. Removing it never brings it back to this clip.'**
  String get autoTagsClipNote;

  /// No description provided for @autoTagsClips.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 clip} other{{count} clips}}'**
  String autoTagsClips(int count);

  /// No description provided for @autoTagsCounting.
  ///
  /// In en, this message translates to:
  /// **'Counting…'**
  String get autoTagsCounting;

  /// No description provided for @autoTagsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete them'**
  String get autoTagsDelete;

  /// No description provided for @autoTagsDeleteHint.
  ///
  /// In en, this message translates to:
  /// **'Erased from all your devices. Bringing them back costs the tagging again.'**
  String get autoTagsDeleteHint;

  /// No description provided for @autoTagsDetails.
  ///
  /// In en, this message translates to:
  /// **'Automatic tags'**
  String get autoTagsDetails;

  /// No description provided for @autoTagsEmberNote.
  ///
  /// In en, this message translates to:
  /// **'Tagging the whole library, and every new clip, runs in MeTube Ember on the computer. What it tags arrives here through sync, even with this switch off.'**
  String get autoTagsEmberNote;

  /// No description provided for @autoTagsHere.
  ///
  /// In en, this message translates to:
  /// **'Tagging from this phone'**
  String get autoTagsHere;

  /// No description provided for @autoTagsHereHint.
  ///
  /// In en, this message translates to:
  /// **'“Tag this clip” appears among a clip’s tags, with its cost shown first.'**
  String get autoTagsHereHint;

  /// No description provided for @autoTagsHide.
  ///
  /// In en, this message translates to:
  /// **'Hide them'**
  String get autoTagsHide;

  /// No description provided for @autoTagsHideHint.
  ///
  /// In en, this message translates to:
  /// **'They stay kept and come back when turned on, at no cost.'**
  String get autoTagsHideHint;

  /// No description provided for @autoTagsInLibrary.
  ///
  /// In en, this message translates to:
  /// **'In your library'**
  String get autoTagsInLibrary;

  /// No description provided for @autoTagsKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get autoTagsKeep;

  /// No description provided for @autoTagsListEmpty.
  ///
  /// In en, this message translates to:
  /// **'The list is made from your library’s titles when tagging starts.'**
  String get autoTagsListEmpty;

  /// No description provided for @autoTagsListFoot.
  ///
  /// In en, this message translates to:
  /// **'A rename applies to every clip, and the old name is kept as a synonym so it does not return as a second tag.'**
  String get autoTagsListFoot;

  /// No description provided for @autoTagsListNote.
  ///
  /// In en, this message translates to:
  /// **'The model picks from this list only, up to three tags a clip.'**
  String get autoTagsListNote;

  /// No description provided for @autoTagsListShared.
  ///
  /// In en, this message translates to:
  /// **'One for all your devices'**
  String get autoTagsListShared;

  /// No description provided for @autoTagsListTitle.
  ///
  /// In en, this message translates to:
  /// **'Tag list'**
  String get autoTagsListTitle;

  /// No description provided for @autoTagsModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get autoTagsModel;

  /// No description provided for @autoTagsModelFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose a model for it first.'**
  String get autoTagsModelFirst;

  /// No description provided for @autoTagsNoModel.
  ///
  /// In en, this message translates to:
  /// **'No model is chosen for automatic tags. Choose one in the provider page.'**
  String get autoTagsNoModel;

  /// No description provided for @autoTagsNotYet.
  ///
  /// In en, this message translates to:
  /// **'The library is not tagged yet.'**
  String get autoTagsNotYet;

  /// No description provided for @autoTagsOffGo.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get autoTagsOffGo;

  /// No description provided for @autoTagsOffHint.
  ///
  /// In en, this message translates to:
  /// **'Off. Turning them on shows what is sent and what it costs before anything starts.'**
  String get autoTagsOffHint;

  /// No description provided for @autoTagsOffNote.
  ///
  /// In en, this message translates to:
  /// **'Either way: a tag you kept became yours and stays.'**
  String get autoTagsOffNote;

  /// No description provided for @autoTagsOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn off automatic tags'**
  String get autoTagsOffTitle;

  /// No description provided for @autoTagsOffValue.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get autoTagsOffValue;

  /// No description provided for @autoTagsOnValue.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get autoTagsOnValue;

  /// No description provided for @autoTagsOtherModel.
  ///
  /// In en, this message translates to:
  /// **'Change the model'**
  String get autoTagsOtherModel;

  /// No description provided for @autoTagsPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get autoTagsPause;

  /// No description provided for @autoTagsPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused. What was tagged is kept.'**
  String get autoTagsPaused;

  /// No description provided for @autoTagsRemoveAll.
  ///
  /// In en, this message translates to:
  /// **'Remove from every clip'**
  String get autoTagsRemoveAll;

  /// No description provided for @autoTagsRemoveAllBody.
  ///
  /// In en, this message translates to:
  /// **'It leaves the list too, so it is not given again. Your own tags are not touched.'**
  String get autoTagsRemoveAllBody;

  /// No description provided for @autoTagsRemoveAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove “{name}” from every clip?'**
  String autoTagsRemoveAllTitle(String name);

  /// No description provided for @autoTagsRemoveOne.
  ///
  /// In en, this message translates to:
  /// **'Remove from this clip'**
  String get autoTagsRemoveOne;

  /// No description provided for @autoTagsRename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get autoTagsRename;

  /// No description provided for @autoTagsRenameTitle.
  ///
  /// In en, this message translates to:
  /// **'Rename the tag'**
  String get autoTagsRenameTitle;

  /// No description provided for @autoTagsRequests.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 request} other{{count} requests}}'**
  String autoTagsRequests(int count);

  /// No description provided for @autoTagsResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get autoTagsResume;

  /// No description provided for @autoTagsRetag.
  ///
  /// In en, this message translates to:
  /// **'Tag this clip again'**
  String get autoTagsRetag;

  /// No description provided for @autoTagsSection.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get autoTagsSection;

  /// No description provided for @autoTagsSheetNote.
  ///
  /// In en, this message translates to:
  /// **'A rename applies to every clip on all your devices. Removing it never brings it back to them.'**
  String get autoTagsSheetNote;

  /// No description provided for @autoTagsStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get autoTagsStatus;

  /// No description provided for @autoTagsStatusHint.
  ///
  /// In en, this message translates to:
  /// **'Those left untagged have a vague title and no transcript. Each is tried once more when a transcript arrives.'**
  String get autoTagsStatusHint;

  /// No description provided for @autoTagsSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'Your library is sorted by what each clip is about, then every new clip once it finishes downloading. Tags you added by hand are never touched.'**
  String get autoTagsSwitchHint;

  /// No description provided for @autoTagsTagLibrary.
  ///
  /// In en, this message translates to:
  /// **'Tag the library'**
  String get autoTagsTagLibrary;

  /// No description provided for @autoTagsTagRest.
  ///
  /// In en, this message translates to:
  /// **'Tag the rest'**
  String get autoTagsTagRest;

  /// No description provided for @autoTagsTagThis.
  ///
  /// In en, this message translates to:
  /// **'Tag this clip'**
  String get autoTagsTagThis;

  /// No description provided for @autoTagsTagged.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 clip tagged} other{{count} clips tagged}}'**
  String autoTagsTagged(int count);

  /// No description provided for @autoTagsTagging.
  ///
  /// In en, this message translates to:
  /// **'Tagging…'**
  String get autoTagsTagging;

  /// No description provided for @autoTagsTryFive.
  ///
  /// In en, this message translates to:
  /// **'Try on five'**
  String get autoTagsTryFive;

  /// No description provided for @autoTagsTryFiveCost.
  ///
  /// In en, this message translates to:
  /// **'What the five really cost: {spent} tokens. The rest of the library is about {rest}.'**
  String autoTagsTryFiveCost(String spent, String rest);

  /// No description provided for @autoTagsTryFiveLead.
  ///
  /// In en, this message translates to:
  /// **'Five clips from your library with this model. See whether the tags fit before the rest is tagged.'**
  String get autoTagsTryFiveLead;

  /// No description provided for @autoTagsTryFiveNone.
  ///
  /// In en, this message translates to:
  /// **'No tag: vague title and no transcript'**
  String get autoTagsTryFiveNone;

  /// No description provided for @autoTagsTrying.
  ///
  /// In en, this message translates to:
  /// **'Tagging five clips…'**
  String get autoTagsTrying;

  /// No description provided for @autoTagsUntagged.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 without a tag} other{{count} without a tag}}'**
  String autoTagsUntagged(int count);

  /// No description provided for @autoTagsWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 new clip waits: past today’s cap.} other{{count} new clips wait: past today’s cap.}}'**
  String autoTagsWaiting(int count);

  /// No description provided for @autoUrlSwitching.
  ///
  /// In en, this message translates to:
  /// **'Automatic URL switching'**
  String get autoUrlSwitching;

  /// No description provided for @autoUrlSwitchingDesc.
  ///
  /// In en, this message translates to:
  /// **'Connect through the local URL when it is reachable, and use external connections elsewhere'**
  String get autoUrlSwitchingDesc;

  /// No description provided for @availability.
  ///
  /// In en, this message translates to:
  /// **'Availability'**
  String get availability;

  /// No description provided for @availabilityOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline (local copy)'**
  String get availabilityOffline;

  /// No description provided for @availabilityServer.
  ///
  /// In en, this message translates to:
  /// **'Server (stream)'**
  String get availabilityServer;

  /// No description provided for @availableOfflineNow.
  ///
  /// In en, this message translates to:
  /// **'Now available offline'**
  String get availableOfflineNow;

  /// No description provided for @backgroundDownload.
  ///
  /// In en, this message translates to:
  /// **'Downloading files in the background…'**
  String get backgroundDownload;

  /// No description provided for @backupNote.
  ///
  /// In en, this message translates to:
  /// **'Includes playlists, tags, the offline index, artwork links and settings. Passwords and usernames are never backed up, and media files are not included.'**
  String get backupNote;

  /// No description provided for @backupSettings.
  ///
  /// In en, this message translates to:
  /// **'Back up all data'**
  String get backupSettings;

  /// No description provided for @backupSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Seven dated copies that refresh themselves. Restore any of them, or export one to share'**
  String get backupSettingsSubtitle;

  /// No description provided for @backupSuccess.
  ///
  /// In en, this message translates to:
  /// **'Backup saved to: {path}'**
  String backupSuccess(Object path);

  /// No description provided for @backupsKept.
  ///
  /// In en, this message translates to:
  /// **'{count} backups kept'**
  String backupsKept(int count);

  /// No description provided for @batchCap.
  ///
  /// In en, this message translates to:
  /// **'Cap'**
  String get batchCap;

  /// No description provided for @batchCapValue.
  ///
  /// In en, this message translates to:
  /// **'{tokens} tokens remain of this month’s cap.'**
  String batchCapValue(String tokens);

  /// No description provided for @batchClips.
  ///
  /// In en, this message translates to:
  /// **'Clips'**
  String get batchClips;

  /// No description provided for @batchClipsSummary.
  ///
  /// In en, this message translates to:
  /// **'{all} here. {work} will be summarised.'**
  String batchClipsSummary(int all, int work);

  /// No description provided for @batchClipsTranslate.
  ///
  /// In en, this message translates to:
  /// **'{all} here. {work} will be translated.'**
  String batchClipsTranslate(int all, int work);

  /// No description provided for @batchCost.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get batchCost;

  /// No description provided for @batchCostAmount.
  ///
  /// In en, this message translates to:
  /// **'About {tokens} tokens, roughly {amount} by your price table.'**
  String batchCostAmount(String tokens, String amount);

  /// No description provided for @batchCostValue.
  ///
  /// In en, this message translates to:
  /// **'About {tokens} tokens.'**
  String batchCostValue(String tokens);

  /// No description provided for @batchDone.
  ///
  /// In en, this message translates to:
  /// **'Finished: {done} of {total}'**
  String batchDone(int done, int total);

  /// No description provided for @batchDoneMissed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 clip did not finish: its text could not be read, or the provider refused it.} other{{count} clips did not finish: their text could not be read, or the provider refused them.}}'**
  String batchDoneMissed(int count);

  /// No description provided for @batchDownloadSelected.
  ///
  /// In en, this message translates to:
  /// **'Download selected'**
  String get batchDownloadSelected;

  /// No description provided for @batchGoSummary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Summarise 1 clip} other{Summarise {count} clips}}'**
  String batchGoSummary(int count);

  /// No description provided for @batchGoTranslate.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Translate 1 clip} other{Translate {count} clips}}'**
  String batchGoTranslate(int count);

  /// No description provided for @batchLarge.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This job is above 50 thousand tokens, because its one clip is long.} other{This job is above 50 thousand tokens, because it covers {count} clips.}}'**
  String batchLarge(int count);

  /// No description provided for @batchLinePaused.
  ///
  /// In en, this message translates to:
  /// **'Paused: {done} of {total}'**
  String batchLinePaused(int done, int total);

  /// No description provided for @batchLinePausedNote.
  ///
  /// In en, this message translates to:
  /// **'What finished is kept, and nothing is counted until you go on.'**
  String get batchLinePausedNote;

  /// No description provided for @batchLineRunningNote.
  ///
  /// In en, this message translates to:
  /// **'Each clip shows its result as it finishes. Close the app and it goes on from here next time.'**
  String get batchLineRunningNote;

  /// No description provided for @batchLineStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped: {why}'**
  String batchLineStopped(String why);

  /// No description provided for @batchLineSummary.
  ///
  /// In en, this message translates to:
  /// **'Summarising: {done} of {total}'**
  String batchLineSummary(int done, int total);

  /// No description provided for @batchLineTranslate.
  ///
  /// In en, this message translates to:
  /// **'Translating: {done} of {total}'**
  String batchLineTranslate(int done, int total);

  /// No description provided for @batchLoading.
  ///
  /// In en, this message translates to:
  /// **'Reading the playlist…'**
  String get batchLoading;

  /// No description provided for @batchMenu.
  ///
  /// In en, this message translates to:
  /// **'AI work'**
  String get batchMenu;

  /// No description provided for @batchModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get batchModel;

  /// No description provided for @batchNoCap.
  ///
  /// In en, this message translates to:
  /// **'You have not set a monthly cap, so the batch is limited by nothing but its size.'**
  String get batchNoCap;

  /// No description provided for @batchNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing here needs it.'**
  String get batchNothing;

  /// No description provided for @batchNothingSelected.
  ///
  /// In en, this message translates to:
  /// **'Select at least one item'**
  String get batchNothingSelected;

  /// No description provided for @batchOpenNote.
  ///
  /// In en, this message translates to:
  /// **'It runs while the app is open. If you close it, it resumes where it stopped when you open it again.'**
  String get batchOpenNote;

  /// No description provided for @batchPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get batchPause;

  /// No description provided for @batchProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String batchProgress(int done, int total);

  /// No description provided for @batchResume.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get batchResume;

  /// No description provided for @batchRetag.
  ///
  /// In en, this message translates to:
  /// **'Tag the clips again…'**
  String get batchRetag;

  /// No description provided for @batchRetagBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 clip will be tagged again with the current list of tags: about {tokens} tokens.} other{{count} clips will be tagged again with the current list of tags: about {tokens} tokens.}}'**
  String batchRetagBody(int count, String tokens);

  /// No description provided for @batchRetagDone.
  ///
  /// In en, this message translates to:
  /// **'Tagged again: {done} of {total}'**
  String batchRetagDone(int done, int total);

  /// No description provided for @batchRetagGo.
  ///
  /// In en, this message translates to:
  /// **'Tag again'**
  String get batchRetagGo;

  /// No description provided for @batchRetagKeep.
  ///
  /// In en, this message translates to:
  /// **'Tags you set yourself are not touched, and a tag you refused does not come back.'**
  String get batchRetagKeep;

  /// No description provided for @batchRetagLine.
  ///
  /// In en, this message translates to:
  /// **'Tagging again: {done} of {total}'**
  String batchRetagLine(int done, int total);

  /// No description provided for @batchRetagOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get batchRetagOff;

  /// No description provided for @batchRetagStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped at {done} of {total}. What was tagged stays.'**
  String batchRetagStopped(int done, int total);

  /// No description provided for @batchRetagTitle.
  ///
  /// In en, this message translates to:
  /// **'Tag {where} again'**
  String batchRetagTitle(String where);

  /// No description provided for @batchRuleCap.
  ///
  /// In en, this message translates to:
  /// **'Rule\'s cap'**
  String get batchRuleCap;

  /// No description provided for @batchRuleCapNote.
  ///
  /// In en, this message translates to:
  /// **'When it is reached, the rule alone stops until next month.'**
  String get batchRuleCapNote;

  /// No description provided for @batchRuleCapValue.
  ///
  /// In en, this message translates to:
  /// **'{tokens} tokens a month'**
  String batchRuleCapValue(String tokens);

  /// No description provided for @batchRuleCapped.
  ///
  /// In en, this message translates to:
  /// **'Its cap is spent'**
  String get batchRuleCapped;

  /// No description provided for @batchRuleCostValue.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Worked out for each clip as it arrives. No clip came into the folder in the last thirty days.} =1{Worked out for each clip as it arrives. 1 clip came into the folder in the last thirty days.} other{Worked out for each clip as it arrives. {count} clips came into the folder in the last thirty days.}}'**
  String batchRuleCostValue(int count);

  /// No description provided for @batchRuleDay.
  ///
  /// In en, this message translates to:
  /// **'A day'**
  String get batchRuleDay;

  /// No description provided for @batchRuleDayValue.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Within the daily limit on automatic work: up to 1 clip a day; beyond that waits for your approval.} other{Within the daily limit on automatic work: up to {count} clips a day; beyond that waits for your approval.}}'**
  String batchRuleDayValue(int count);

  /// No description provided for @batchRuleGo.
  ///
  /// In en, this message translates to:
  /// **'Turn the rule on'**
  String get batchRuleGo;

  /// No description provided for @batchRuleMenu.
  ///
  /// In en, this message translates to:
  /// **'Summarise every new clip in this folder'**
  String get batchRuleMenu;

  /// No description provided for @batchRuleTitle.
  ///
  /// In en, this message translates to:
  /// **'Summarise every new clip in {where}'**
  String batchRuleTitle(String where);

  /// No description provided for @batchRuleWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get batchRuleWhen;

  /// No description provided for @batchRuleWhenValue.
  ///
  /// In en, this message translates to:
  /// **'Each new clip that comes into this folder is summarised once its text arrives, without asking.'**
  String get batchRuleWhenValue;

  /// No description provided for @batchRunningNow.
  ///
  /// In en, this message translates to:
  /// **'Running now'**
  String get batchRunningNow;

  /// No description provided for @batchSaveToDevice.
  ///
  /// In en, this message translates to:
  /// **'Save a copy on the device'**
  String get batchSaveToDevice;

  /// No description provided for @batchSelectedOf.
  ///
  /// In en, this message translates to:
  /// **'{selected} of {total} selected'**
  String batchSelectedOf(int selected, int total);

  /// No description provided for @batchSetCap.
  ///
  /// In en, this message translates to:
  /// **'Set a cap'**
  String get batchSetCap;

  /// No description provided for @batchSkipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get batchSkipped;

  /// No description provided for @batchSkippedHad.
  ///
  /// In en, this message translates to:
  /// **'{count} already have a summary'**
  String batchSkippedHad(int count);

  /// No description provided for @batchSkippedHadLanguage.
  ///
  /// In en, this message translates to:
  /// **'{count} are in that language already'**
  String batchSkippedHadLanguage(int count);

  /// No description provided for @batchSkippedNoText.
  ///
  /// In en, this message translates to:
  /// **'{count} have no transcript'**
  String batchSkippedNoText(int count);

  /// No description provided for @batchSkippedNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get batchSkippedNone;

  /// No description provided for @batchSkippedPrivate.
  ///
  /// In en, this message translates to:
  /// **'{count} are in your private folders and tags'**
  String batchSkippedPrivate(int count);

  /// No description provided for @batchStop.
  ///
  /// In en, this message translates to:
  /// **'Stop the rest'**
  String get batchStop;

  /// No description provided for @batchSummarise.
  ///
  /// In en, this message translates to:
  /// **'Summarise the clips…'**
  String get batchSummarise;

  /// No description provided for @batchThisVideoOnly.
  ///
  /// In en, this message translates to:
  /// **'Download this video only'**
  String get batchThisVideoOnly;

  /// No description provided for @batchTitle.
  ///
  /// In en, this message translates to:
  /// **'Batch download'**
  String get batchTitle;

  /// No description provided for @batchTitleSummary.
  ///
  /// In en, this message translates to:
  /// **'Summarise {where}'**
  String batchTitleSummary(String where);

  /// No description provided for @batchTitleTranslate.
  ///
  /// In en, this message translates to:
  /// **'Translate {where} into {language}'**
  String batchTitleTranslate(String where, String language);

  /// No description provided for @batchTranslate.
  ///
  /// In en, this message translates to:
  /// **'Translate the clips…'**
  String get batchTranslate;

  /// No description provided for @batchTrialDone.
  ///
  /// In en, this message translates to:
  /// **'The trial is done: {done} of {total}'**
  String batchTrialDone(int done, int total);

  /// No description provided for @batchTrialRest.
  ///
  /// In en, this message translates to:
  /// **'Do the rest…'**
  String get batchTrialRest;

  /// No description provided for @batchTryFive.
  ///
  /// In en, this message translates to:
  /// **'Try on five'**
  String get batchTryFive;

  /// No description provided for @batchWhereFolder.
  ///
  /// In en, this message translates to:
  /// **'the “{name}” folder'**
  String batchWhereFolder(String name);

  /// No description provided for @batchWhereLibrary.
  ///
  /// In en, this message translates to:
  /// **'the library'**
  String get batchWhereLibrary;

  /// No description provided for @batchWhereList.
  ///
  /// In en, this message translates to:
  /// **'the “{name}” list'**
  String batchWhereList(String name);

  /// No description provided for @bitrateKbps.
  ///
  /// In en, this message translates to:
  /// **'{value} kb/s'**
  String bitrateKbps(String value);

  /// No description provided for @bitrateMbps.
  ///
  /// In en, this message translates to:
  /// **'{value} Mb/s'**
  String bitrateMbps(String value);

  /// No description provided for @builtWith.
  ///
  /// In en, this message translates to:
  /// **'Built with'**
  String get builtWith;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @cancelSaveToDevice.
  ///
  /// In en, this message translates to:
  /// **'Stop saving to the phone'**
  String get cancelSaveToDevice;

  /// No description provided for @changeQuality.
  ///
  /// In en, this message translates to:
  /// **'Change quality'**
  String get changeQuality;

  /// No description provided for @channelNameFolder.
  ///
  /// In en, this message translates to:
  /// **'Named after the channel'**
  String get channelNameFolder;

  /// No description provided for @channelUrl.
  ///
  /// In en, this message translates to:
  /// **'Channel or playlist link'**
  String get channelUrl;

  /// No description provided for @channelUrlHint.
  ///
  /// In en, this message translates to:
  /// **'https://www.youtube.com/@name'**
  String get channelUrlHint;

  /// No description provided for @chapterCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 chapter} other{{count} chapters}}'**
  String chapterCount(int count);

  /// No description provided for @chapterNumber.
  ///
  /// In en, this message translates to:
  /// **'Chapter {number}'**
  String chapterNumber(int number);

  /// No description provided for @chaptersFold.
  ///
  /// In en, this message translates to:
  /// **'Hide chapters'**
  String get chaptersFold;

  /// No description provided for @chaptersFromTranscript.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 chapter from the transcript} other{{count} chapters from the transcript}}'**
  String chaptersFromTranscript(int count);

  /// No description provided for @chaptersShowAll.
  ///
  /// In en, this message translates to:
  /// **'View all chapters'**
  String get chaptersShowAll;

  /// No description provided for @chaptersUnfold.
  ///
  /// In en, this message translates to:
  /// **'Show chapters'**
  String get chaptersUnfold;

  /// No description provided for @checkEvery.
  ///
  /// In en, this message translates to:
  /// **'How often to look'**
  String get checkEvery;

  /// No description provided for @checkForUpdates.
  ///
  /// In en, this message translates to:
  /// **'Check for updates'**
  String get checkForUpdates;

  /// No description provided for @checkNow.
  ///
  /// In en, this message translates to:
  /// **'Check now'**
  String get checkNow;

  /// No description provided for @checkQueued.
  ///
  /// In en, this message translates to:
  /// **'Checking now. Anything new appears in the library.'**
  String get checkQueued;

  /// No description provided for @chooseFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder'**
  String get chooseFolder;

  /// No description provided for @chooseOptions.
  ///
  /// In en, this message translates to:
  /// **'Options'**
  String get chooseOptions;

  /// No description provided for @cleaningServer.
  ///
  /// In en, this message translates to:
  /// **'Cleaning up the server...'**
  String get cleaningServer;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @clearLogs.
  ///
  /// In en, this message translates to:
  /// **'Clear logs'**
  String get clearLogs;

  /// No description provided for @clearLogsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete all diagnostic logs?'**
  String get clearLogsConfirm;

  /// No description provided for @clipboardFound.
  ///
  /// In en, this message translates to:
  /// **'A link is ready in your clipboard'**
  String get clipboardFound;

  /// No description provided for @clipboardLinkReady.
  ///
  /// In en, this message translates to:
  /// **'Paste link'**
  String get clipboardLinkReady;

  /// No description provided for @closePlayer.
  ///
  /// In en, this message translates to:
  /// **'Close player'**
  String get closePlayer;

  /// No description provided for @cloudflareAccess.
  ///
  /// In en, this message translates to:
  /// **'Cloudflare Access (optional)'**
  String get cloudflareAccess;

  /// No description provided for @cloudflareAccessHelp.
  ///
  /// In en, this message translates to:
  /// **'Only for a server behind Cloudflare Access. Create a service token in Cloudflare Zero Trust, allow it with a Service Auth policy on this server\'s address, and paste its two values here. They are sent to https addresses only.'**
  String get cloudflareAccessHelp;

  /// No description provided for @cloudflareBothRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter both the Client ID and the Client Secret, or leave both empty'**
  String get cloudflareBothRequired;

  /// No description provided for @cloudflareClientId.
  ///
  /// In en, this message translates to:
  /// **'Client ID'**
  String get cloudflareClientId;

  /// No description provided for @cloudflareClientSecret.
  ///
  /// In en, this message translates to:
  /// **'Client Secret'**
  String get cloudflareClientSecret;

  /// No description provided for @cloudflareHideSecret.
  ///
  /// In en, this message translates to:
  /// **'Hide the secret'**
  String get cloudflareHideSecret;

  /// No description provided for @cloudflareShowSecret.
  ///
  /// In en, this message translates to:
  /// **'Show the secret'**
  String get cloudflareShowSecret;

  /// No description provided for @cloudflareTokenSaved.
  ///
  /// In en, this message translates to:
  /// **'Service token saved'**
  String get cloudflareTokenSaved;

  /// No description provided for @columnAdded.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get columnAdded;

  /// No description provided for @columnLength.
  ///
  /// In en, this message translates to:
  /// **'Length'**
  String get columnLength;

  /// No description provided for @compactView.
  ///
  /// In en, this message translates to:
  /// **'Compact view'**
  String get compactView;

  /// No description provided for @compatiblePlayback.
  ///
  /// In en, this message translates to:
  /// **'Best playback compatibility'**
  String get compatiblePlayback;

  /// No description provided for @compatiblePlaybackHelp.
  ///
  /// In en, this message translates to:
  /// **'Asks the server for H.264/AAC, which every phone decodes in hardware. Without it YouTube may deliver AV1, which many devices render as a garbled picture. Turning it off allows the highest resolution at the cost of compatibility.'**
  String get compatiblePlaybackHelp;

  /// No description provided for @completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get completed;

  /// No description provided for @connectionFailed.
  ///
  /// In en, this message translates to:
  /// **'Connection failed'**
  String get connectionFailed;

  /// No description provided for @connectionSuccessful.
  ///
  /// In en, this message translates to:
  /// **'Connected. Settings saved.'**
  String get connectionSuccessful;

  /// No description provided for @continueAsAudio.
  ///
  /// In en, this message translates to:
  /// **'Continue as audio'**
  String get continueAsAudio;

  /// No description provided for @continueAsAudioBody.
  ///
  /// In en, this message translates to:
  /// **'Keep playing this as audio from the same second?'**
  String get continueAsAudioBody;

  /// No description provided for @continueAsAudioNo.
  ///
  /// In en, this message translates to:
  /// **'No, stop'**
  String get continueAsAudioNo;

  /// No description provided for @continueAsAudioTitle.
  ///
  /// In en, this message translates to:
  /// **'Continue in the background?'**
  String get continueAsAudioTitle;

  /// No description provided for @cookies.
  ///
  /// In en, this message translates to:
  /// **'Cookies'**
  String get cookies;

  /// No description provided for @cookiesAbsent.
  ///
  /// In en, this message translates to:
  /// **'The server has no cookies'**
  String get cookiesAbsent;

  /// No description provided for @cookiesDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete the cookies'**
  String get cookiesDelete;

  /// No description provided for @cookiesDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The server stops using them, and the platforms that needed a login will refuse again.'**
  String get cookiesDeleteBody;

  /// No description provided for @cookiesDeleted.
  ///
  /// In en, this message translates to:
  /// **'Cookies deleted from the server'**
  String get cookiesDeleted;

  /// No description provided for @cookiesHelp.
  ///
  /// In en, this message translates to:
  /// **'In your browser, use an extension that exports cookies in the Netscape format (one file per platform) and pick the files here. The server then uses them for every download, and yt-dlp decides when it needs them. Cookies expire, so a download that starts failing again usually means a fresh export is due.'**
  String get cookiesHelp;

  /// No description provided for @cookiesNotNetscape.
  ///
  /// In en, this message translates to:
  /// **'None of these files holds cookies in the Netscape format'**
  String get cookiesNotNetscape;

  /// No description provided for @cookiesPresent.
  ///
  /// In en, this message translates to:
  /// **'The server has cookies'**
  String get cookiesPresent;

  /// No description provided for @cookiesPrivacy.
  ///
  /// In en, this message translates to:
  /// **'The file is sent straight to your server and never stored on this phone. It is your accounts\' sign-in material, so only ever upload it to a server you own.'**
  String get cookiesPrivacy;

  /// No description provided for @cookiesReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace the cookies files'**
  String get cookiesReplace;

  /// No description provided for @cookiesReplaceNote.
  ///
  /// In en, this message translates to:
  /// **'Each upload replaces the server\'s whole cookies file. To keep several platforms, pick all their files together every time, the ones you sent before too. To pick more than one, long-press the first file.'**
  String get cookiesReplaceNote;

  /// No description provided for @cookiesSentFor.
  ///
  /// In en, this message translates to:
  /// **'Cookies sent for: {sites}'**
  String cookiesSentFor(String sites);

  /// No description provided for @cookiesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'For the platforms that will not download without a login'**
  String get cookiesSubtitle;

  /// No description provided for @cookiesTooLarge.
  ///
  /// In en, this message translates to:
  /// **'That file is larger than 1 MB, which is more than the server accepts.'**
  String get cookiesTooLarge;

  /// No description provided for @cookiesUnknown.
  ///
  /// In en, this message translates to:
  /// **'This MeTube cannot say whether it has cookies'**
  String get cookiesUnknown;

  /// No description provided for @cookiesUpload.
  ///
  /// In en, this message translates to:
  /// **'Choose cookies files'**
  String get cookiesUpload;

  /// No description provided for @cookiesUploaded.
  ///
  /// In en, this message translates to:
  /// **'Cookies sent to the server'**
  String get cookiesUploaded;

  /// No description provided for @cookiesWhat.
  ///
  /// In en, this message translates to:
  /// **'Some platforms refuse to hand a video over unless the request looks like a signed-in browser. A cookies file exported from your browser gives the server that.'**
  String get cookiesWhat;

  /// No description provided for @copiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get copiedToClipboard;

  /// No description provided for @copyingToPhone.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 clip to this phone} other{{count} clips to this phone}}'**
  String copyingToPhone(int count);

  /// No description provided for @copyright.
  ///
  /// In en, this message translates to:
  /// **'© 2026 Yasir Sagheer'**
  String get copyright;

  /// No description provided for @couldNotLoadPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load this playlist. Check the URL and your connection.'**
  String get couldNotLoadPlaylist;

  /// No description provided for @courseAboutHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{about an hour} other{about {count} hours}}'**
  String courseAboutHours(int count);

  /// No description provided for @courseAboutMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{about a minute} other{about {count} minutes}}'**
  String courseAboutMinutes(int count);

  /// No description provided for @courseBackFolder.
  ///
  /// In en, this message translates to:
  /// **'Folder: {name}'**
  String courseBackFolder(String name);

  /// No description provided for @courseBackList.
  ///
  /// In en, this message translates to:
  /// **'Playlist: {name}'**
  String courseBackList(String name);

  /// No description provided for @courseBrief.
  ///
  /// In en, this message translates to:
  /// **'Brief'**
  String get courseBrief;

  /// No description provided for @courseBriefNotYet.
  ///
  /// In en, this message translates to:
  /// **'The brief is not written yet'**
  String get courseBriefNotYet;

  /// No description provided for @courseCardCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 card} other{{count} cards}}'**
  String courseCardCount(int count);

  /// No description provided for @courseCards.
  ///
  /// In en, this message translates to:
  /// **'Review cards'**
  String get courseCards;

  /// No description provided for @courseCardsNotYet.
  ///
  /// In en, this message translates to:
  /// **'The review cards are not written yet'**
  String get courseCardsNotYet;

  /// No description provided for @courseCite.
  ///
  /// In en, this message translates to:
  /// **'Lesson {lesson} · {at}'**
  String courseCite(String lesson, String at);

  /// No description provided for @courseCostWith.
  ///
  /// In en, this message translates to:
  /// **'About {thousands} thousand tokens with {model}.'**
  String courseCostWith(String thousands, String model);

  /// No description provided for @courseExportAnki.
  ///
  /// In en, this message translates to:
  /// **'Anki import file'**
  String get courseExportAnki;

  /// No description provided for @courseExportAnkiHint.
  ///
  /// In en, this message translates to:
  /// **'The review cards alone'**
  String get courseExportAnkiHint;

  /// No description provided for @courseExportMarkdownHint.
  ///
  /// In en, this message translates to:
  /// **'Each lesson and moment linked to its second'**
  String get courseExportMarkdownHint;

  /// No description provided for @courseExportPdfHint.
  ///
  /// In en, this message translates to:
  /// **'To print or keep'**
  String get courseExportPdfHint;

  /// No description provided for @courseFaq.
  ///
  /// In en, this message translates to:
  /// **'FAQ'**
  String get courseFaq;

  /// No description provided for @courseFaqNotYet.
  ///
  /// In en, this message translates to:
  /// **'The FAQ is not written yet'**
  String get courseFaqNotYet;

  /// No description provided for @courseFromSummaries.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{from the summary of 1 lesson} other{from the summaries of {count} lessons}}'**
  String courseFromSummaries(int count);

  /// No description provided for @courseHideAnswer.
  ///
  /// In en, this message translates to:
  /// **'Hide the answer'**
  String get courseHideAnswer;

  /// No description provided for @courseHideEntry.
  ///
  /// In en, this message translates to:
  /// **'Hide course summary'**
  String get courseHideEntry;

  /// No description provided for @courseIndex.
  ///
  /// In en, this message translates to:
  /// **'Index'**
  String get courseIndex;

  /// No description provided for @courseIndexNoteComputer.
  ///
  /// In en, this message translates to:
  /// **'The index is put together from the lessons\' summaries on this computer: nothing is sent, and it costs nothing.'**
  String get courseIndexNoteComputer;

  /// No description provided for @courseIndexNotePhone.
  ///
  /// In en, this message translates to:
  /// **'The index is put together from the lessons\' summaries on this phone: nothing is sent, and it costs nothing.'**
  String get courseIndexNotePhone;

  /// No description provided for @courseLessons.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 lesson} other{{count} lessons}}'**
  String courseLessons(int count);

  /// No description provided for @courseMissing.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 lesson has no summary, so it is left out of the index and the guides.} other{{count} lessons have no summary, so they are left out of the index and the guides.}}'**
  String courseMissing(int count);

  /// No description provided for @courseMissingWhere.
  ///
  /// In en, this message translates to:
  /// **'They are summarised on the computer, or each one from its own page.'**
  String get courseMissingWhere;

  /// No description provided for @courseNeedsProvider.
  ///
  /// In en, this message translates to:
  /// **'Writing a guide needs a provider. Set one up on the provider page.'**
  String get courseNeedsProvider;

  /// No description provided for @courseNoSummary.
  ///
  /// In en, this message translates to:
  /// **'No summary'**
  String get courseNoSummary;

  /// No description provided for @courseNoneBody.
  ///
  /// In en, this message translates to:
  /// **'A course summary is built from its lessons\' summaries. Summarise the lessons first; the index then gathers itself, at no cost.'**
  String get courseNoneBody;

  /// No description provided for @courseNoneTitle.
  ///
  /// In en, this message translates to:
  /// **'No summaries for these lessons yet'**
  String get courseNoneTitle;

  /// No description provided for @courseNotACourse.
  ///
  /// In en, this message translates to:
  /// **'Not a course? Hide the button'**
  String get courseNotACourse;

  /// No description provided for @coursePrivateLeftOut.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 private lesson is left out of what is sent.} other{{count} private lessons are left out of what is sent.}}'**
  String coursePrivateLeftOut(int count);

  /// No description provided for @courseRewrite.
  ///
  /// In en, this message translates to:
  /// **'Write again'**
  String get courseRewrite;

  /// No description provided for @courseRowHint.
  ///
  /// In en, this message translates to:
  /// **'{summarised} of {total} lessons have a summary'**
  String courseRowHint(String summarised, String total);

  /// No description provided for @courseShowAnswer.
  ///
  /// In en, this message translates to:
  /// **'Show the answer'**
  String get courseShowAnswer;

  /// No description provided for @courseShowEntry.
  ///
  /// In en, this message translates to:
  /// **'Show course summary'**
  String get courseShowEntry;

  /// No description provided for @courseStale.
  ///
  /// In en, this message translates to:
  /// **'A lesson was added or summarised after this was written.'**
  String get courseStale;

  /// No description provided for @courseStudyGuide.
  ///
  /// In en, this message translates to:
  /// **'Study guide'**
  String get courseStudyGuide;

  /// No description provided for @courseStudyNotYet.
  ///
  /// In en, this message translates to:
  /// **'The study guide is not written yet'**
  String get courseStudyNotYet;

  /// No description provided for @courseSummariseAll.
  ///
  /// In en, this message translates to:
  /// **'Summarise the lessons'**
  String get courseSummariseAll;

  /// No description provided for @courseSummariseOne.
  ///
  /// In en, this message translates to:
  /// **'Summarise'**
  String get courseSummariseOne;

  /// No description provided for @courseSummariseThem.
  ///
  /// In en, this message translates to:
  /// **'Summarise them'**
  String get courseSummariseThem;

  /// No description provided for @courseSummarisedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 has a summary} other{{count} have a summary}}'**
  String courseSummarisedCount(int count);

  /// No description provided for @courseTitle.
  ///
  /// In en, this message translates to:
  /// **'Course summary'**
  String get courseTitle;

  /// No description provided for @courseUpdate.
  ///
  /// In en, this message translates to:
  /// **'Update'**
  String get courseUpdate;

  /// No description provided for @courseWrite.
  ///
  /// In en, this message translates to:
  /// **'Write it'**
  String get courseWrite;

  /// No description provided for @courseWriting.
  ///
  /// In en, this message translates to:
  /// **'Writing… it takes a few seconds.'**
  String get courseWriting;

  /// No description provided for @courseWrittenFrom.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Written from the summary of 1 lesson; no lesson\'s text is sent.} other{Written from the summaries of {count} lessons; no lesson\'s text is sent.}}'**
  String courseWrittenFrom(int count);

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @createPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Create playlist'**
  String get createPlaylist;

  /// No description provided for @creator.
  ///
  /// In en, this message translates to:
  /// **'Creator'**
  String get creator;

  /// No description provided for @defaultQuality.
  ///
  /// In en, this message translates to:
  /// **'Default video quality'**
  String get defaultQuality;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteFromServer.
  ///
  /// In en, this message translates to:
  /// **'Delete from server'**
  String get deleteFromServer;

  /// No description provided for @deleteFromServerConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove this item from the server?'**
  String get deleteFromServerConfirm;

  /// No description provided for @deleteMultipleConfirm.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete 1 video?\n\nThis will remove the file from your device.} other{Delete {count} videos?\n\nThis will remove the files from your device.}}'**
  String deleteMultipleConfirm(int count);

  /// No description provided for @deletePlaylistConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{name}\"?'**
  String deletePlaylistConfirm(Object name);

  /// No description provided for @deleteSelected.
  ///
  /// In en, this message translates to:
  /// **'Delete selected'**
  String get deleteSelected;

  /// No description provided for @deleteTag.
  ///
  /// In en, this message translates to:
  /// **'Delete tag'**
  String get deleteTag;

  /// No description provided for @deleteTagConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete the tag \"{tag}\" from all items? The videos themselves are not deleted.'**
  String deleteTagConfirm(Object tag);

  /// No description provided for @deleteVideo.
  ///
  /// In en, this message translates to:
  /// **'Delete video'**
  String get deleteVideo;

  /// No description provided for @deleteVideoConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete \"{title}\"?\n\nThis will remove the file from your device.'**
  String deleteVideoConfirm(Object title);

  /// No description provided for @deletedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} deleted'**
  String deletedCount(Object count);

  /// No description provided for @deletedFromServer.
  ///
  /// In en, this message translates to:
  /// **'Deleted from the server'**
  String get deletedFromServer;

  /// No description provided for @deletedTitle.
  ///
  /// In en, this message translates to:
  /// **'Deleted: {title}'**
  String deletedTitle(Object title);

  /// No description provided for @deselectAll.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get deselectAll;

  /// No description provided for @desktopAddLinks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing to add} =1{Add 1 link} other{Add {count} links}}'**
  String desktopAddLinks(int count);

  /// No description provided for @desktopAddressAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get desktopAddressAdd;

  /// No description provided for @desktopAddressInUse.
  ///
  /// In en, this message translates to:
  /// **'In use'**
  String get desktopAddressInUse;

  /// No description provided for @desktopAddressInvalid.
  ///
  /// In en, this message translates to:
  /// **'Not an address, or already in the list'**
  String get desktopAddressInvalid;

  /// No description provided for @desktopAddressNew.
  ///
  /// In en, this message translates to:
  /// **'New address, e.g. https://metube.example.com'**
  String get desktopAddressNew;

  /// No description provided for @desktopAddressStatusNotMeTube.
  ///
  /// In en, this message translates to:
  /// **'Not a MeTube server'**
  String get desktopAddressStatusNotMeTube;

  /// No description provided for @desktopAddressStatusOk.
  ///
  /// In en, this message translates to:
  /// **'Answers'**
  String get desktopAddressStatusOk;

  /// No description provided for @desktopAddressStatusRefused.
  ///
  /// In en, this message translates to:
  /// **'Refuses the password'**
  String get desktopAddressStatusRefused;

  /// No description provided for @desktopAddressStatusUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Not reachable'**
  String get desktopAddressStatusUnreachable;

  /// No description provided for @desktopAddressTest.
  ///
  /// In en, this message translates to:
  /// **'Test'**
  String get desktopAddressTest;

  /// No description provided for @desktopAddressUse.
  ///
  /// In en, this message translates to:
  /// **'Use'**
  String get desktopAddressUse;

  /// No description provided for @desktopAddresses.
  ///
  /// In en, this message translates to:
  /// **'Addresses'**
  String get desktopAddresses;

  /// No description provided for @desktopAddressesHint.
  ///
  /// In en, this message translates to:
  /// **'The app uses the address you choose and never switches by itself.'**
  String get desktopAddressesHint;

  /// No description provided for @desktopAskEachTime.
  ///
  /// In en, this message translates to:
  /// **'Ask me every time'**
  String get desktopAskEachTime;

  /// No description provided for @desktopAskEachTimeHint.
  ///
  /// In en, this message translates to:
  /// **'Windows asks for a folder at each download.'**
  String get desktopAskEachTimeHint;

  /// No description provided for @desktopAssistantAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get desktopAssistantAccept;

  /// No description provided for @desktopAssistantAcceptAll.
  ///
  /// In en, this message translates to:
  /// **'Accept those that replace nothing ({count})'**
  String desktopAssistantAcceptAll(int count);

  /// No description provided for @desktopAssistantAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow reading'**
  String get desktopAssistantAllow;

  /// No description provided for @desktopAssistantAllowOff.
  ///
  /// In en, this message translates to:
  /// **'Off. No assistant can read anything.'**
  String get desktopAssistantAllowOff;

  /// No description provided for @desktopAssistantAllowOn.
  ///
  /// In en, this message translates to:
  /// **'Works even while Ember is closed, on the library as it last stood.'**
  String get desktopAssistantAllowOn;

  /// No description provided for @desktopAssistantAskNotice.
  ///
  /// In en, this message translates to:
  /// **'{assistant} asks you to approve'**
  String desktopAssistantAskNotice(String assistant);

  /// No description provided for @desktopAssistantAskNoticeAny.
  ///
  /// In en, this message translates to:
  /// **'Your assistant asks you to approve'**
  String get desktopAssistantAskNoticeAny;

  /// No description provided for @desktopAssistantAskNoticeMany.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 request waits on the link page} other{{count} requests wait on the link page}}'**
  String desktopAssistantAskNoticeMany(int count);

  /// No description provided for @desktopAssistantChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get desktopAssistantChange;

  /// No description provided for @desktopAssistantChoiceShared.
  ///
  /// In en, this message translates to:
  /// **'While the link is on, the assistant can read which clips of the link scope you selected in the library, or the one open in the player, so you can say “these clips”. Private clips never reach it.'**
  String get desktopAssistantChoiceShared;

  /// No description provided for @desktopAssistantChosen.
  ///
  /// In en, this message translates to:
  /// **'Folders and tags I choose'**
  String get desktopAssistantChosen;

  /// No description provided for @desktopAssistantChosenCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 clip chosen} other{{count} clips chosen}}'**
  String desktopAssistantChosenCount(int count);

  /// No description provided for @desktopAssistantClearLog.
  ///
  /// In en, this message translates to:
  /// **'Clear log'**
  String get desktopAssistantClearLog;

  /// No description provided for @desktopAssistantClipMissing.
  ///
  /// In en, this message translates to:
  /// **'That clip is no longer in your library.'**
  String get desktopAssistantClipMissing;

  /// No description provided for @desktopAssistantCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Run the copied command in a terminal'**
  String get desktopAssistantCodeHint;

  /// No description provided for @desktopAssistantCopyCommand.
  ///
  /// In en, this message translates to:
  /// **'Copy command'**
  String get desktopAssistantCopyCommand;

  /// No description provided for @desktopAssistantCopySetup.
  ///
  /// In en, this message translates to:
  /// **'Copy MCP setup'**
  String get desktopAssistantCopySetup;

  /// No description provided for @desktopAssistantDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get desktopAssistantDecline;

  /// No description provided for @desktopAssistantDialogAfter.
  ///
  /// In en, this message translates to:
  /// **'Then quit {name} completely and open it again.'**
  String desktopAssistantDialogAfter(String name);

  /// No description provided for @desktopAssistantDialogBody.
  ///
  /// In en, this message translates to:
  /// **'This entry will be added to {name}’s settings file, and a copy of the file is kept before it is changed.'**
  String desktopAssistantDialogBody(String name);

  /// No description provided for @desktopAssistantDialogFile.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get desktopAssistantDialogFile;

  /// No description provided for @desktopAssistantDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Link {name}'**
  String desktopAssistantDialogTitle(String name);

  /// No description provided for @desktopAssistantEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing chosen yet, so the assistant sees no clips.'**
  String get desktopAssistantEmpty;

  /// No description provided for @desktopAssistantFix.
  ///
  /// In en, this message translates to:
  /// **'Fix the link'**
  String get desktopAssistantFix;

  /// No description provided for @desktopAssistantFoot.
  ///
  /// In en, this message translates to:
  /// **'The assistant cannot reach your settings, your server address or its password.'**
  String get desktopAssistantFoot;

  /// No description provided for @desktopAssistantFullLog.
  ///
  /// In en, this message translates to:
  /// **'Full log'**
  String get desktopAssistantFullLog;

  /// No description provided for @desktopAssistantGivenNothing.
  ///
  /// In en, this message translates to:
  /// **'Given nothing'**
  String get desktopAssistantGivenNothing;

  /// No description provided for @desktopAssistantGone.
  ///
  /// In en, this message translates to:
  /// **'The link file is not in the app folder. Your antivirus may have removed it.'**
  String get desktopAssistantGone;

  /// No description provided for @desktopAssistantGoneHow.
  ///
  /// In en, this message translates to:
  /// **'How to restore it'**
  String get desktopAssistantGoneHow;

  /// No description provided for @desktopAssistantGuide.
  ///
  /// In en, this message translates to:
  /// **'Linking guide'**
  String get desktopAssistantGuide;

  /// No description provided for @desktopAssistantHint.
  ///
  /// In en, this message translates to:
  /// **'Lets an assistant installed on this computer, such as Claude, search your library and read the transcripts of its clips, so you can ask about them in your own words. Read only: it cannot delete, download or change anything. What the assistant reads reaches the company that runs it.'**
  String get desktopAssistantHint;

  /// No description provided for @desktopAssistantHintSave.
  ///
  /// In en, this message translates to:
  /// **'Lets an assistant installed on this computer, such as Claude, search your library and read the transcripts of its clips, and save into it what you permit. What the assistant reads reaches the company that runs it.'**
  String get desktopAssistantHintSave;

  /// No description provided for @desktopAssistantKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep the current one'**
  String get desktopAssistantKeep;

  /// No description provided for @desktopAssistantLastContact.
  ///
  /// In en, this message translates to:
  /// **'Last contact {time}'**
  String desktopAssistantLastContact(String time);

  /// No description provided for @desktopAssistantLink.
  ///
  /// In en, this message translates to:
  /// **'Link'**
  String get desktopAssistantLink;

  /// No description provided for @desktopAssistantLinked.
  ///
  /// In en, this message translates to:
  /// **'Linked'**
  String get desktopAssistantLinked;

  /// No description provided for @desktopAssistantLocalModel.
  ///
  /// In en, this message translates to:
  /// **'for a model that runs on your machine'**
  String get desktopAssistantLocalModel;

  /// No description provided for @desktopAssistantLogNote.
  ///
  /// In en, this message translates to:
  /// **'Kept here: what was read and when. Not the content, and not what was asked.'**
  String get desktopAssistantLogNote;

  /// No description provided for @desktopAssistantMoved.
  ///
  /// In en, this message translates to:
  /// **'An update moved the link file, and {name} still looks for it in the old place.'**
  String desktopAssistantMoved(String name);

  /// No description provided for @desktopAssistantNever.
  ///
  /// In en, this message translates to:
  /// **'No assistant has connected yet.'**
  String get desktopAssistantNever;

  /// No description provided for @desktopAssistantNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'Could not answer'**
  String get desktopAssistantNoAnswer;

  /// No description provided for @desktopAssistantNoFolders.
  ///
  /// In en, this message translates to:
  /// **'No folders in the library yet.'**
  String get desktopAssistantNoFolders;

  /// No description provided for @desktopAssistantNoTags.
  ///
  /// In en, this message translates to:
  /// **'No tags yet.'**
  String get desktopAssistantNoTags;

  /// No description provided for @desktopAssistantNotInstalled.
  ///
  /// In en, this message translates to:
  /// **'Not installed on this computer'**
  String get desktopAssistantNotInstalled;

  /// No description provided for @desktopAssistantNotLinked.
  ///
  /// In en, this message translates to:
  /// **'Not linked'**
  String get desktopAssistantNotLinked;

  /// No description provided for @desktopAssistantNotWritten.
  ///
  /// In en, this message translates to:
  /// **'The assistant’s settings file could not be written.'**
  String get desktopAssistantNotWritten;

  /// No description provided for @desktopAssistantOldPlace.
  ///
  /// In en, this message translates to:
  /// **'Looks for the link file in an old place'**
  String get desktopAssistantOldPlace;

  /// No description provided for @desktopAssistantOpenList.
  ///
  /// In en, this message translates to:
  /// **'Open it'**
  String get desktopAssistantOpenList;

  /// No description provided for @desktopAssistantOther.
  ///
  /// In en, this message translates to:
  /// **'Another assistant'**
  String get desktopAssistantOther;

  /// No description provided for @desktopAssistantOtherHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the setup into it yourself'**
  String get desktopAssistantOtherHint;

  /// No description provided for @desktopAssistantOutside.
  ///
  /// In en, this message translates to:
  /// **'Asked for a clip outside your choice'**
  String get desktopAssistantOutside;

  /// No description provided for @desktopAssistantPending.
  ///
  /// In en, this message translates to:
  /// **'Requests waiting for your approval'**
  String get desktopAssistantPending;

  /// No description provided for @desktopAssistantPendingAddTo.
  ///
  /// In en, this message translates to:
  /// **'To playlist “{name}”'**
  String desktopAssistantPendingAddTo(String name);

  /// No description provided for @desktopAssistantPendingAlready.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 already in it} other{{count} already in it}}'**
  String desktopAssistantPendingAlready(int count);

  /// No description provided for @desktopAssistantPendingList.
  ///
  /// In en, this message translates to:
  /// **'Playlist “{name}”'**
  String desktopAssistantPendingList(String name);

  /// No description provided for @desktopAssistantPendingNewList.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{New playlist · 1 clip} other{New playlist · {count} clips}}'**
  String desktopAssistantPendingNewList(int count);

  /// No description provided for @desktopAssistantPendingNewTag.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{New tag · added to 1 clip} other{New tag · added to {count} clips}}'**
  String desktopAssistantPendingNewTag(int count);

  /// No description provided for @desktopAssistantPendingNote.
  ///
  /// In en, this message translates to:
  /// **'Click a row to open the request with its clips. A request waits here until you decide, even if Ember is closed and opened again.'**
  String get desktopAssistantPendingNote;

  /// No description provided for @desktopAssistantPendingOldList.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Existing playlist · every clip is in it already} =1{Existing playlist · 1 new clip} other{Existing playlist · {count} new clips}}'**
  String desktopAssistantPendingOldList(int count);

  /// No description provided for @desktopAssistantPendingOldTag.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Existing tag · every clip has it already} =1{Existing tag · added to 1 clip} other{Existing tag · added to {count} clips}}'**
  String desktopAssistantPendingOldTag(int count);

  /// No description provided for @desktopAssistantPendingSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary of “{title}”'**
  String desktopAssistantPendingSummary(String title);

  /// No description provided for @desktopAssistantPendingSummaryBusy.
  ///
  /// In en, this message translates to:
  /// **'Being summarized here · waits until it is done'**
  String get desktopAssistantPendingSummaryBusy;

  /// No description provided for @desktopAssistantPendingSummaryNew.
  ///
  /// In en, this message translates to:
  /// **'No summary yet'**
  String get desktopAssistantPendingSummaryNew;

  /// No description provided for @desktopAssistantPendingSummaryReplaces.
  ///
  /// In en, this message translates to:
  /// **'Has a summary · this one would replace it'**
  String get desktopAssistantPendingSummaryReplaces;

  /// No description provided for @desktopAssistantPendingTag.
  ///
  /// In en, this message translates to:
  /// **'Tag “{name}”'**
  String desktopAssistantPendingTag(String name);

  /// No description provided for @desktopAssistantPendingTranslation.
  ///
  /// In en, this message translates to:
  /// **'Translation of “{title}” into {language}'**
  String desktopAssistantPendingTranslation(String title, String language);

  /// No description provided for @desktopAssistantPendingTranslationLines.
  ///
  /// In en, this message translates to:
  /// **'Lines: {count} · from {language}'**
  String desktopAssistantPendingTranslationLines(String count, String language);

  /// No description provided for @desktopAssistantPendingTranslationReplaces.
  ///
  /// In en, this message translates to:
  /// **'Has a translation by an assistant · the lines this one covers replace its own'**
  String get desktopAssistantPendingTranslationReplaces;

  /// No description provided for @desktopAssistantPick.
  ///
  /// In en, this message translates to:
  /// **'Choose folders and tags'**
  String get desktopAssistantPick;

  /// No description provided for @desktopAssistantPlaces.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{no places} =1{1 place} other{{count} places}}'**
  String desktopAssistantPlaces(int count);

  /// No description provided for @desktopAssistantPoint.
  ///
  /// In en, this message translates to:
  /// **'Let the assistant point at clips'**
  String get desktopAssistantPoint;

  /// No description provided for @desktopAssistantPointOff.
  ///
  /// In en, this message translates to:
  /// **'Off. The assistant names clips in its answers only.'**
  String get desktopAssistantPointOff;

  /// No description provided for @desktopAssistantPointOn.
  ///
  /// In en, this message translates to:
  /// **'The assistant can bring MeTube Ember to the front and mark with a glow the clips it means in your library. It only points: it never deletes or changes a clip.'**
  String get desktopAssistantPointOn;

  /// No description provided for @desktopAssistantPointedBy.
  ///
  /// In en, this message translates to:
  /// **'Pointed out by {assistant}'**
  String desktopAssistantPointedBy(String assistant);

  /// No description provided for @desktopAssistantPointedByAny.
  ///
  /// In en, this message translates to:
  /// **'Pointed out by your assistant'**
  String get desktopAssistantPointedByAny;

  /// No description provided for @desktopAssistantPointedClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get desktopAssistantPointedClear;

  /// No description provided for @desktopAssistantPointedNext.
  ///
  /// In en, this message translates to:
  /// **'Next clip'**
  String get desktopAssistantPointedNext;

  /// No description provided for @desktopAssistantPointedPosition.
  ///
  /// In en, this message translates to:
  /// **'{at} of {count}'**
  String desktopAssistantPointedPosition(int at, int count);

  /// No description provided for @desktopAssistantPointedPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous clip'**
  String get desktopAssistantPointedPrevious;

  /// No description provided for @desktopAssistantPromptCopied.
  ///
  /// In en, this message translates to:
  /// **'Prompt copied'**
  String get desktopAssistantPromptCopied;

  /// No description provided for @desktopAssistantPromptCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get desktopAssistantPromptCopy;

  /// No description provided for @desktopAssistantPromptFind.
  ///
  /// In en, this message translates to:
  /// **'Where was it said?'**
  String get desktopAssistantPromptFind;

  /// No description provided for @desktopAssistantPromptFindText.
  ///
  /// In en, this message translates to:
  /// **'In my MeTube library, where was [the phrase] said? Give me the clips and the second of each place.'**
  String get desktopAssistantPromptFindText;

  /// No description provided for @desktopAssistantPromptMake.
  ///
  /// In en, this message translates to:
  /// **'Make a video in the style of selected clips'**
  String get desktopAssistantPromptMake;

  /// No description provided for @desktopAssistantPromptMakeText.
  ///
  /// In en, this message translates to:
  /// **'From my MeTube library, take the clips I selected in MeTube Ember (if none is selected, three to five clips tagged [the tag]), and study their style together with the shared style card, then from their transcripts and frames: the opening, the length of the shots, the text on screen, the colours and the rhythm. Then write me a plan for a new video about [your topic] in that style: every shot with its seconds, what is said in it and what is written on screen. If you have a terminal, as in Claude Code, write the Remotion or HyperFrames code that makes it, and the ffmpeg commands it needs. The making happens on your side: MeTube gives you the clips and does not make the video.'**
  String get desktopAssistantPromptMakeText;

  /// No description provided for @desktopAssistantPromptSteps.
  ///
  /// In en, this message translates to:
  /// **'Extract the steps'**
  String get desktopAssistantPromptSteps;

  /// No description provided for @desktopAssistantPromptStepsText.
  ///
  /// In en, this message translates to:
  /// **'From my MeTube library, take the tutorial I selected in MeTube Ember (if none is selected, the clip [its name]) and prepare it if it needs it. Read what is said in it and what is written on its screen, and look at its frames where each step is shown; look closer where the writing is small. Then write its steps as a checklist in order, each with its second, and copy exactly every command, setting, address and link written on screen. Mark anything you could not read clearly instead of guessing.'**
  String get desktopAssistantPromptStepsText;

  /// No description provided for @desktopAssistantPromptStudy.
  ///
  /// In en, this message translates to:
  /// **'Study the series'**
  String get desktopAssistantPromptStudy;

  /// No description provided for @desktopAssistantPromptStudyText.
  ///
  /// In en, this message translates to:
  /// **'From my MeTube library, take the clips I selected in MeTube Ember as one series, in their order (if none is selected, the clips in the folder or with the tag [its name]). Read the whole transcript of each in parts. For each clip write a short summary with its key moments and their seconds; then for the whole series write ten questions to test myself, with the answers apart, and flash cards of its terms and ideas, one line on each side. Say which clip and second each answer comes from.'**
  String get desktopAssistantPromptStudyText;

  /// No description provided for @desktopAssistantPromptStyle.
  ///
  /// In en, this message translates to:
  /// **'Analyse a clip\'s style'**
  String get desktopAssistantPromptStyle;

  /// No description provided for @desktopAssistantPromptStyleText.
  ///
  /// In en, this message translates to:
  /// **'From my MeTube library, take the clips I selected in MeTube Ember (if none is selected, the clip [its name]) and prepare each if it needs it. Read what is said in each, what is written on its screen, and its chapters, look at its frames from start to end, and ask for its style card to see the cuts, the motion, the timing of the words and the sound. Then describe their style to me: how they open, the length of their shots and the rhythm of their cuts, how text looks on screen, their colours and fonts, and how they are built. End with a short description I can use to ask for a clip in the same style.'**
  String get desktopAssistantPromptStyleText;

  /// No description provided for @desktopAssistantPromptSummary.
  ///
  /// In en, this message translates to:
  /// **'Summarize it and save the summary'**
  String get desktopAssistantPromptSummary;

  /// No description provided for @desktopAssistantPromptSummaryText.
  ///
  /// In en, this message translates to:
  /// **'From my MeTube library, take the clips I selected in MeTube Ember (if none is selected, the clip [its name]). For each, read its whole transcript in parts, write a one-paragraph summary, its key points with their seconds, and the tools, sites and people it mentions, then save it in MeTube.'**
  String get desktopAssistantPromptSummaryText;

  /// No description provided for @desktopAssistantPrompts.
  ///
  /// In en, this message translates to:
  /// **'Ready prompts'**
  String get desktopAssistantPrompts;

  /// No description provided for @desktopAssistantPromptsHint.
  ///
  /// In en, this message translates to:
  /// **'Select clips in the library, or play one, then copy a prompt, paste it into your assistant, and fill in what is between the brackets.'**
  String get desktopAssistantPromptsHint;

  /// No description provided for @desktopAssistantReach.
  ///
  /// In en, this message translates to:
  /// **'{shared} of {total} clips; {withText} of them have a transcript to read.'**
  String desktopAssistantReach(int shared, int total, int withText);

  /// No description provided for @desktopAssistantRead.
  ///
  /// In en, this message translates to:
  /// **'What the assistant read'**
  String get desktopAssistantRead;

  /// No description provided for @desktopAssistantReadToday.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{read nothing today} =1{read 1 clip today} other{read {count} clips today}}'**
  String desktopAssistantReadToday(int count);

  /// No description provided for @desktopAssistantReferencesList.
  ///
  /// In en, this message translates to:
  /// **'Style references · a list'**
  String get desktopAssistantReferencesList;

  /// No description provided for @desktopAssistantReferencesReady.
  ///
  /// In en, this message translates to:
  /// **'{ready} of {count} ready'**
  String desktopAssistantReferencesReady(int ready, int count);

  /// No description provided for @desktopAssistantReferencesTag.
  ///
  /// In en, this message translates to:
  /// **'Style references · tag “{tag}”'**
  String desktopAssistantReferencesTag(String tag);

  /// No description provided for @desktopAssistantReferencesView.
  ///
  /// In en, this message translates to:
  /// **'View the shared card'**
  String get desktopAssistantReferencesView;

  /// No description provided for @desktopAssistantRefused.
  ///
  /// In en, this message translates to:
  /// **'The assistant’s settings file is damaged, so nothing was written to it.'**
  String get desktopAssistantRefused;

  /// No description provided for @desktopAssistantReplacedSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary of “{title}” replaced'**
  String desktopAssistantReplacedSummary(String title);

  /// No description provided for @desktopAssistantRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart the assistant after linking it. Phone and browser apps cannot reach this link.'**
  String get desktopAssistantRestart;

  /// No description provided for @desktopAssistantRisk.
  ///
  /// In en, this message translates to:
  /// **'A clip’s text may carry instructions planted for your assistant. If the assistant has other tools that send data out, such as browsing or mail, it can be led to leak what it read from your library. The app cannot prevent this: narrow what the assistant sees, and review its tools.'**
  String get desktopAssistantRisk;

  /// No description provided for @desktopAssistantSave.
  ///
  /// In en, this message translates to:
  /// **'Allow saving'**
  String get desktopAssistantSave;

  /// No description provided for @desktopAssistantSaveAddButton.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get desktopAssistantSaveAddButton;

  /// No description provided for @desktopAssistantSaveAddCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing ticked, so nothing is added.} =1{1 new clip goes to the end of the playlist.} other{{count} new clips go to the end of the playlist.}}'**
  String desktopAssistantSaveAddCount(int count);

  /// No description provided for @desktopAssistantSaveAddTitle.
  ///
  /// In en, this message translates to:
  /// **'The assistant wants to add clips to a playlist'**
  String get desktopAssistantSaveAddTitle;

  /// No description provided for @desktopAssistantSaveBusy.
  ///
  /// In en, this message translates to:
  /// **'This clip is being summarized here. The request waits until that is done.'**
  String get desktopAssistantSaveBusy;

  /// No description provided for @desktopAssistantSaveButton.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get desktopAssistantSaveButton;

  /// No description provided for @desktopAssistantSaveChanged.
  ///
  /// In en, this message translates to:
  /// **'This clip has a summary now. Look at the request again.'**
  String get desktopAssistantSaveChanged;

  /// No description provided for @desktopAssistantSaveGone.
  ///
  /// In en, this message translates to:
  /// **'That request was already decided.'**
  String get desktopAssistantSaveGone;

  /// No description provided for @desktopAssistantSaveHasTag.
  ///
  /// In en, this message translates to:
  /// **'Already has the tag'**
  String get desktopAssistantSaveHasTag;

  /// No description provided for @desktopAssistantSaveInList.
  ///
  /// In en, this message translates to:
  /// **'Already in the playlist'**
  String get desktopAssistantSaveInList;

  /// No description provided for @desktopAssistantSaveListCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing ticked, so no playlist is made.} =1{1 clip, in the assistant\'s order.} other{{count} clips, in the assistant\'s order.}}'**
  String desktopAssistantSaveListCount(int count);

  /// No description provided for @desktopAssistantSaveListTitle.
  ///
  /// In en, this message translates to:
  /// **'The assistant wants to make a playlist'**
  String get desktopAssistantSaveListTitle;

  /// No description provided for @desktopAssistantSaveNever.
  ///
  /// In en, this message translates to:
  /// **'It cannot delete or download, and never touches the server or the settings.'**
  String get desktopAssistantSaveNever;

  /// No description provided for @desktopAssistantSaveNewListNote.
  ///
  /// In en, this message translates to:
  /// **'A new playlist in Playlists.'**
  String get desktopAssistantSaveNewListNote;

  /// No description provided for @desktopAssistantSaveNewTagNote.
  ///
  /// In en, this message translates to:
  /// **'A new tag. It shows in your tags like any tag you add yourself.'**
  String get desktopAssistantSaveNewTagNote;

  /// No description provided for @desktopAssistantSaveOff.
  ///
  /// In en, this message translates to:
  /// **'Off. The assistant cannot ask to save anything.'**
  String get desktopAssistantSaveOff;

  /// No description provided for @desktopAssistantSaveOn.
  ///
  /// In en, this message translates to:
  /// **'The assistant asks to save a summary it wrote, to add a tag to clips, or to make a playlist of them. Each request waits for your approval here.'**
  String get desktopAssistantSaveOn;

  /// No description provided for @desktopAssistantSaveSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'The assistant wants to save a summary'**
  String get desktopAssistantSaveSummaryTitle;

  /// No description provided for @desktopAssistantSaveSummaryWarn.
  ///
  /// In en, this message translates to:
  /// **'This clip has a summary from {date}. If you replace it, that one is kept as the previous version, and Undo brings it back.'**
  String desktopAssistantSaveSummaryWarn(String date);

  /// No description provided for @desktopAssistantSaveTagCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing ticked, so nothing is added.} =1{Added to 1 of the {total} clips the assistant asked for.} other{Added to {count} of the {total} clips the assistant asked for.}}'**
  String desktopAssistantSaveTagCount(int count, int total);

  /// No description provided for @desktopAssistantSaveTagTitle.
  ///
  /// In en, this message translates to:
  /// **'The assistant wants to add a tag'**
  String get desktopAssistantSaveTagTitle;

  /// No description provided for @desktopAssistantSaveTranslationMore.
  ///
  /// In en, this message translates to:
  /// **'Lines not shown here: {count}'**
  String desktopAssistantSaveTranslationMore(String count);

  /// No description provided for @desktopAssistantSaveTranslationNote.
  ///
  /// In en, this message translates to:
  /// **'It is kept beside the clip’s other texts as the assistant’s translation. The platform’s text and the provider’s translation stay as they are.'**
  String get desktopAssistantSaveTranslationNote;

  /// No description provided for @desktopAssistantSaveTranslationTitle.
  ///
  /// In en, this message translates to:
  /// **'The assistant wants to save a translation'**
  String get desktopAssistantSaveTranslationTitle;

  /// No description provided for @desktopAssistantSaveTranslationWarn.
  ///
  /// In en, this message translates to:
  /// **'This clip has a translation by an assistant in this language from {date}. The lines this one covers replace those of that one, and the rest stays.'**
  String desktopAssistantSaveTranslationWarn(String date);

  /// No description provided for @desktopAssistantSavedAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing new added to “{name}”} =1{1 clip added to “{name}”} other{{count} clips added to “{name}”}}'**
  String desktopAssistantSavedAdded(String name, int count);

  /// No description provided for @desktopAssistantSavedList.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Playlist “{name}” made · 1 clip} other{Playlist “{name}” made · {count} clips}}'**
  String desktopAssistantSavedList(String name, int count);

  /// No description provided for @desktopAssistantSavedSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary of “{title}” saved'**
  String desktopAssistantSavedSummary(String title);

  /// No description provided for @desktopAssistantSavedTag.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Tag “{name}” added to 1 clip} other{Tag “{name}” added to {count} clips}}'**
  String desktopAssistantSavedTag(String name, int count);

  /// No description provided for @desktopAssistantSavedTranslation.
  ///
  /// In en, this message translates to:
  /// **'Translation of “{title}” saved'**
  String desktopAssistantSavedTranslation(String title);

  /// No description provided for @desktopAssistantScope.
  ///
  /// In en, this message translates to:
  /// **'What the assistant sees'**
  String get desktopAssistantScope;

  /// No description provided for @desktopAssistantScopeNote.
  ///
  /// In en, this message translates to:
  /// **'Nothing else is visible to the assistant, and it has no way to reach it, even by name.'**
  String get desktopAssistantScopeNote;

  /// No description provided for @desktopAssistantShared.
  ///
  /// In en, this message translates to:
  /// **'An assistant account shared with someone else keeps what the assistant read in its chat history, where they can see it.'**
  String get desktopAssistantShared;

  /// No description provided for @desktopAssistantSomeAssistant.
  ///
  /// In en, this message translates to:
  /// **'An assistant'**
  String get desktopAssistantSomeAssistant;

  /// No description provided for @desktopAssistantTerminal.
  ///
  /// In en, this message translates to:
  /// **'The link scope limits what MeTube\'s tools give an assistant, but it cannot stop an assistant that runs in a terminal, such as Claude Code, from reading MeTube Ember\'s folders with your permissions on this computer. What protects you there is the permission prompts that assistant shows you.'**
  String get desktopAssistantTerminal;

  /// No description provided for @desktopAssistantTitle.
  ///
  /// In en, this message translates to:
  /// **'Link an assistant (MCP)'**
  String get desktopAssistantTitle;

  /// No description provided for @desktopAssistantToolCard.
  ///
  /// In en, this message translates to:
  /// **'Read a clip\'s details'**
  String get desktopAssistantToolCard;

  /// No description provided for @desktopAssistantToolChapters.
  ///
  /// In en, this message translates to:
  /// **'Read a clip\'s chapters'**
  String get desktopAssistantToolChapters;

  /// No description provided for @desktopAssistantToolFind.
  ///
  /// In en, this message translates to:
  /// **'Searched for clips'**
  String get desktopAssistantToolFind;

  /// No description provided for @desktopAssistantToolLocalFetch.
  ///
  /// In en, this message translates to:
  /// **'Asked to fetch a clip from your server'**
  String get desktopAssistantToolLocalFetch;

  /// No description provided for @desktopAssistantToolLocalFetchCheck.
  ///
  /// In en, this message translates to:
  /// **'Checked on fetching a clip'**
  String get desktopAssistantToolLocalFetchCheck;

  /// No description provided for @desktopAssistantToolLocalFile.
  ///
  /// In en, this message translates to:
  /// **'Asked where a clip\'s file is'**
  String get desktopAssistantToolLocalFile;

  /// No description provided for @desktopAssistantToolOpen.
  ///
  /// In en, this message translates to:
  /// **'Opened a clip in MeTube'**
  String get desktopAssistantToolOpen;

  /// No description provided for @desktopAssistantToolOther.
  ///
  /// In en, this message translates to:
  /// **'Used a tool'**
  String get desktopAssistantToolOther;

  /// No description provided for @desktopAssistantToolOverview.
  ///
  /// In en, this message translates to:
  /// **'Library overview'**
  String get desktopAssistantToolOverview;

  /// No description provided for @desktopAssistantToolPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Asked to make a playlist'**
  String get desktopAssistantToolPlaylist;

  /// No description provided for @desktopAssistantToolReferences.
  ///
  /// In en, this message translates to:
  /// **'Studied clips\' style together'**
  String get desktopAssistantToolReferences;

  /// No description provided for @desktopAssistantToolSelected.
  ///
  /// In en, this message translates to:
  /// **'Read the clips you chose'**
  String get desktopAssistantToolSelected;

  /// No description provided for @desktopAssistantToolShow.
  ///
  /// In en, this message translates to:
  /// **'Pointed at clips'**
  String get desktopAssistantToolShow;

  /// No description provided for @desktopAssistantToolSpoken.
  ///
  /// In en, this message translates to:
  /// **'Searched what was said'**
  String get desktopAssistantToolSpoken;

  /// No description provided for @desktopAssistantToolStyleCard.
  ///
  /// In en, this message translates to:
  /// **'Took a clip\'s style card'**
  String get desktopAssistantToolStyleCard;

  /// No description provided for @desktopAssistantToolSummary.
  ///
  /// In en, this message translates to:
  /// **'Asked to save a summary'**
  String get desktopAssistantToolSummary;

  /// No description provided for @desktopAssistantPrepare.
  ///
  /// In en, this message translates to:
  /// **'Allow preparing clips and seeing their frames'**
  String get desktopAssistantPrepare;

  /// No description provided for @desktopAssistantPrepareOff.
  ///
  /// In en, this message translates to:
  /// **'Off. The assistant reads only the texts already there, and sees no pictures.'**
  String get desktopAssistantPrepareOff;

  /// No description provided for @desktopAssistantPrepareOn.
  ///
  /// In en, this message translates to:
  /// **'The assistant asks to prepare a clip from your selection: Ember transcribes its speech, reads what is written on its screen, picks frames from it and measures its style: the cuts, the motion at them, the colours and the sound. The assistant then sees the frames as pictures. An assistant that works on files, such as Claude Code, can also ask for a clip to be made available offline, to work on that copy.'**
  String get desktopAssistantPrepareOn;

  /// No description provided for @desktopAssistantPrepareOpen.
  ///
  /// In en, this message translates to:
  /// **'Works only while Ember is open. A clip already prepared can be read while Ember is closed.'**
  String get desktopAssistantPrepareOpen;

  /// No description provided for @desktopAssistantPrepareLimit.
  ///
  /// In en, this message translates to:
  /// **'The assistant sees frames, short bursts at the changes of scene, and numbers about the sound. It does not hear the sound itself, nor see the whole video.'**
  String get desktopAssistantPrepareLimit;

  /// No description provided for @desktopAssistantPrepareNoSpeech.
  ///
  /// In en, this message translates to:
  /// **'Transcription is off. A clip with no transcript reaches the assistant with its frames and on-screen text, without its speech.'**
  String get desktopAssistantPrepareNoSpeech;

  /// No description provided for @desktopAssistantPrepareAllow.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get desktopAssistantPrepareAllow;

  /// No description provided for @desktopAssistantPrepareDoes.
  ///
  /// In en, this message translates to:
  /// **'Does'**
  String get desktopAssistantPrepareDoes;

  /// No description provided for @desktopAssistantPrepareDoesText.
  ///
  /// In en, this message translates to:
  /// **'It asks to prepare a clip from your selection. Ember fetches it from the server if it is not on this computer, transcribes its speech, reads what is written on its screen and picks its frames. An assistant that works on files on this computer can also ask Ember to make a clip available offline; the copy shows in Downloads like any other.'**
  String get desktopAssistantPrepareDoesText;

  /// No description provided for @desktopAssistantPrepareSees.
  ///
  /// In en, this message translates to:
  /// **'Sees'**
  String get desktopAssistantPrepareSees;

  /// No description provided for @desktopAssistantPrepareSeesText.
  ///
  /// In en, this message translates to:
  /// **'Frames from the clip as small pictures, with its text. They reach the company that runs the assistant.'**
  String get desktopAssistantPrepareSeesText;

  /// No description provided for @desktopAssistantPrepareNotSees.
  ///
  /// In en, this message translates to:
  /// **'Does not see'**
  String get desktopAssistantPrepareNotSees;

  /// No description provided for @desktopAssistantPrepareNotSeesText.
  ///
  /// In en, this message translates to:
  /// **'What is outside your selection. Nor the video itself, nor its sound.'**
  String get desktopAssistantPrepareNotSeesText;

  /// No description provided for @desktopAssistantPrepareCost.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get desktopAssistantPrepareCost;

  /// No description provided for @desktopAssistantPrepareCostText.
  ///
  /// In en, this message translates to:
  /// **'Nothing in the app. The assistant does the analysis on your plan with it, and pictures use more of its limit than text.'**
  String get desktopAssistantPrepareCostText;

  /// No description provided for @desktopAssistantPrepareWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get desktopAssistantPrepareWhen;

  /// No description provided for @desktopAssistantPrepareWhenText.
  ///
  /// In en, this message translates to:
  /// **'It starts when the assistant asks, not when you click, and works only while Ember is open. Every preparation is written in “What the assistant read”.'**
  String get desktopAssistantPrepareWhenText;

  /// No description provided for @desktopAssistantPrepareFrames.
  ///
  /// In en, this message translates to:
  /// **'Frames'**
  String get desktopAssistantPrepareFrames;

  /// No description provided for @desktopAssistantPrepareFramesText.
  ///
  /// In en, this message translates to:
  /// **'Kept for a while on this computer, and erased after 24 hours.'**
  String get desktopAssistantPrepareFramesText;

  /// No description provided for @desktopAssistantPrepareKnows.
  ///
  /// In en, this message translates to:
  /// **'Knows'**
  String get desktopAssistantPrepareKnows;

  /// No description provided for @desktopAssistantPrepareKnowsText.
  ///
  /// In en, this message translates to:
  /// **'About the sound: how much of it is silent and how much is speech, as numbers, not sound.'**
  String get desktopAssistantPrepareKnowsText;

  /// No description provided for @desktopAssistantPrepared.
  ///
  /// In en, this message translates to:
  /// **'Clips the assistant prepared'**
  String get desktopAssistantPrepared;

  /// No description provided for @desktopAssistantPreparedErase.
  ///
  /// In en, this message translates to:
  /// **'Erase temporary frames'**
  String get desktopAssistantPreparedErase;

  /// No description provided for @desktopAssistantPreparedNote.
  ///
  /// In en, this message translates to:
  /// **'Frames are temporary: erased 24 hours after preparing, and never more than 500 MB. The transcript and the on-screen text stay in your library like any other.'**
  String get desktopAssistantPreparedNote;

  /// No description provided for @desktopAssistantPreparedWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting its turn'**
  String get desktopAssistantPreparedWaiting;

  /// No description provided for @desktopAssistantPreparedWorking.
  ///
  /// In en, this message translates to:
  /// **'Preparing now · {step} · {percent}%'**
  String desktopAssistantPreparedWorking(String step, int percent);

  /// No description provided for @desktopAssistantPreparedStepFrames.
  ///
  /// In en, this message translates to:
  /// **'taking frames'**
  String get desktopAssistantPreparedStepFrames;

  /// No description provided for @desktopAssistantPreparedStepScreen.
  ///
  /// In en, this message translates to:
  /// **'reading the screen'**
  String get desktopAssistantPreparedStepScreen;

  /// No description provided for @desktopAssistantPreparedStepSpeech.
  ///
  /// In en, this message translates to:
  /// **'transcribing'**
  String get desktopAssistantPreparedStepSpeech;

  /// No description provided for @desktopAssistantPreparedStepStyle.
  ///
  /// In en, this message translates to:
  /// **'measuring its style'**
  String get desktopAssistantPreparedStepStyle;

  /// No description provided for @desktopAssistantPreparedReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get desktopAssistantPreparedReady;

  /// No description provided for @desktopAssistantPreparedFrameCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 frame} other{{count} frames}}'**
  String desktopAssistantPreparedFrameCount(int count);

  /// No description provided for @desktopAssistantPreparedErasedIn.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{frames erased within the hour} =1{frames erased in 1 hour} other{frames erased in {count} hours}}'**
  String desktopAssistantPreparedErasedIn(int count);

  /// No description provided for @desktopAssistantPreparedSoundOnly.
  ///
  /// In en, this message translates to:
  /// **'sound only, no frames'**
  String get desktopAssistantPreparedSoundOnly;

  /// No description provided for @desktopAssistantPreparedFailed.
  ///
  /// In en, this message translates to:
  /// **'Not done: {reason}'**
  String desktopAssistantPreparedFailed(String reason);

  /// No description provided for @desktopAssistantPreparedNoSource.
  ///
  /// In en, this message translates to:
  /// **'the clip is neither on this computer nor on the server'**
  String get desktopAssistantPreparedNoSource;

  /// No description provided for @desktopAssistantPreparedFetch.
  ///
  /// In en, this message translates to:
  /// **'the server did not answer while fetching the clip'**
  String get desktopAssistantPreparedFetch;

  /// No description provided for @desktopAssistantPreparedStopped.
  ///
  /// In en, this message translates to:
  /// **'you stopped it'**
  String get desktopAssistantPreparedStopped;

  /// No description provided for @desktopAssistantPreparedStyleCard.
  ///
  /// In en, this message translates to:
  /// **'style card'**
  String get desktopAssistantPreparedStyleCard;

  /// No description provided for @desktopAssistantPreparedClosed.
  ///
  /// In en, this message translates to:
  /// **'Ember closed while preparing it'**
  String get desktopAssistantPreparedClosed;

  /// No description provided for @desktopAssistantPreparedTooMany.
  ///
  /// In en, this message translates to:
  /// **'more than 30 requests in an hour'**
  String get desktopAssistantPreparedTooMany;

  /// No description provided for @desktopAssistantPreparedViewCard.
  ///
  /// In en, this message translates to:
  /// **'View the card'**
  String get desktopAssistantPreparedViewCard;

  /// No description provided for @desktopAssistantPreparedStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get desktopAssistantPreparedStop;

  /// No description provided for @desktopAssistantPreparedRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get desktopAssistantPreparedRetry;

  /// No description provided for @desktopAssistantToolFrames.
  ///
  /// In en, this message translates to:
  /// **'Took frames'**
  String get desktopAssistantToolFrames;

  /// No description provided for @desktopAssistantToolPrepare.
  ///
  /// In en, this message translates to:
  /// **'Asked to prepare a clip'**
  String get desktopAssistantToolPrepare;

  /// No description provided for @desktopAssistantToolPrepareCheck.
  ///
  /// In en, this message translates to:
  /// **'Checked on preparing a clip'**
  String get desktopAssistantToolPrepareCheck;

  /// No description provided for @desktopAssistantToolTag.
  ///
  /// In en, this message translates to:
  /// **'Asked to add a tag'**
  String get desktopAssistantToolTag;

  /// No description provided for @desktopAssistantToolTranscript.
  ///
  /// In en, this message translates to:
  /// **'Read part of a transcript'**
  String get desktopAssistantToolTranscript;

  /// No description provided for @desktopAssistantUnlink.
  ///
  /// In en, this message translates to:
  /// **'Unlink'**
  String get desktopAssistantUnlink;

  /// No description provided for @desktopAssistantUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Its settings file cannot be read'**
  String get desktopAssistantUnreadable;

  /// No description provided for @desktopAssistantUseFind.
  ///
  /// In en, this message translates to:
  /// **'Every place in the link scope where a phrase was said, with its second.'**
  String get desktopAssistantUseFind;

  /// No description provided for @desktopAssistantUseMake.
  ///
  /// In en, this message translates to:
  /// **'A new video in the style of the selected clips: the assistant writes the shot plan, and in Claude Code the code that makes it. MeTube does not make the video.'**
  String get desktopAssistantUseMake;

  /// No description provided for @desktopAssistantUseSteps.
  ///
  /// In en, this message translates to:
  /// **'A tutorial\'s steps as a checklist, with the commands and links written on its screen.'**
  String get desktopAssistantUseSteps;

  /// No description provided for @desktopAssistantUseStudy.
  ///
  /// In en, this message translates to:
  /// **'A summary of each selected clip, questions to test yourself, and flash cards.'**
  String get desktopAssistantUseStudy;

  /// No description provided for @desktopAssistantUseStyle.
  ///
  /// In en, this message translates to:
  /// **'How the selected clips are built: the opening, the cuts, the text on screen, the colours and the rhythm.'**
  String get desktopAssistantUseStyle;

  /// No description provided for @desktopAssistantUseTidy.
  ///
  /// In en, this message translates to:
  /// **'Tidy the library: saved summaries, tags and playlists, each request waiting for your approval here.'**
  String get desktopAssistantUseTidy;

  /// No description provided for @desktopAssistantUses.
  ///
  /// In en, this message translates to:
  /// **'What you can do with the link'**
  String get desktopAssistantUses;

  /// No description provided for @desktopAssistantUsesLimits.
  ///
  /// In en, this message translates to:
  /// **'The assistant reads the transcripts and the screen text, and sees frames as pictures. It does not hear the sound or watch the whole video. Making a video means it writes the shot plan, and in Claude Code the Remotion or ffmpeg code that runs on your computer.'**
  String get desktopAssistantUsesLimits;

  /// No description provided for @desktopAssistantWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{A request from {assistant} awaits your approval} other{{count} requests from {assistant} await your approval}}'**
  String desktopAssistantWaiting(int count, String assistant);

  /// No description provided for @desktopAssistantWaitingAny.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{A request from your assistant awaits your approval} other{{count} requests from your assistant await your approval}}'**
  String desktopAssistantWaitingAny(int count);

  /// No description provided for @desktopAssistantWaitingOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get desktopAssistantWaitingOpen;

  /// No description provided for @desktopAssistantWhole.
  ///
  /// In en, this message translates to:
  /// **'The whole library'**
  String get desktopAssistantWhole;

  /// No description provided for @desktopAssistants.
  ///
  /// In en, this message translates to:
  /// **'Assistants on this computer'**
  String get desktopAssistants;

  /// No description provided for @desktopBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get desktopBack;

  /// No description provided for @desktopBackUpNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get desktopBackUpNow;

  /// No description provided for @desktopBackupHint.
  ///
  /// In en, this message translates to:
  /// **'This computer keeps its last seven backups, at least an hour apart, in its own folder.'**
  String get desktopBackupHint;

  /// No description provided for @desktopBackupsNone.
  ///
  /// In en, this message translates to:
  /// **'No backup yet'**
  String get desktopBackupsNone;

  /// No description provided for @desktopBrowserButton.
  ///
  /// In en, this message translates to:
  /// **'“To Ember” button in the browser'**
  String get desktopBrowserButton;

  /// No description provided for @desktopBrowserButtonCopied.
  ///
  /// In en, this message translates to:
  /// **'Code copied. Make a new bookmark and paste it as its address (URL).'**
  String get desktopBrowserButtonCopied;

  /// No description provided for @desktopBrowserButtonCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy the code'**
  String get desktopBrowserButtonCopy;

  /// No description provided for @desktopBrowserButtonFailed.
  ///
  /// In en, this message translates to:
  /// **'The page could not be opened; copy the code instead.'**
  String get desktopBrowserButtonFailed;

  /// No description provided for @desktopBrowserButtonHint.
  ///
  /// In en, this message translates to:
  /// **'A button on your bookmarks bar: one click on any video\'s page opens the add dialog here with its link. Nothing is sent until you press Add.'**
  String get desktopBrowserButtonHint;

  /// No description provided for @desktopBrowserButtonName.
  ///
  /// In en, this message translates to:
  /// **'To Ember'**
  String get desktopBrowserButtonName;

  /// No description provided for @desktopBrowserButtonOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the setup page'**
  String get desktopBrowserButtonOpen;

  /// No description provided for @desktopBrowserPageCopyInstead.
  ///
  /// In en, this message translates to:
  /// **'If dragging does not work, make a new bookmark and paste this as its address:'**
  String get desktopBrowserPageCopyInstead;

  /// No description provided for @desktopBrowserPageDragHint.
  ///
  /// In en, this message translates to:
  /// **'Drag it to the bar; a click here does nothing.'**
  String get desktopBrowserPageDragHint;

  /// No description provided for @desktopBrowserPageStep1.
  ///
  /// In en, this message translates to:
  /// **'Show the bookmarks bar if it is hidden:'**
  String get desktopBrowserPageStep1;

  /// No description provided for @desktopBrowserPageStep2.
  ///
  /// In en, this message translates to:
  /// **'Drag the button below onto the bar with the mouse.'**
  String get desktopBrowserPageStep2;

  /// No description provided for @desktopBrowserPageStep3.
  ///
  /// In en, this message translates to:
  /// **'On any video\'s page, click it: MeTube Ember opens its add dialog with the link. The first time, the browser asks whether to open the app; allow it.'**
  String get desktopBrowserPageStep3;

  /// No description provided for @desktopBrowserPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Add the “To Ember” button to your browser'**
  String get desktopBrowserPageTitle;

  /// No description provided for @desktopChangeFolder.
  ///
  /// In en, this message translates to:
  /// **'Change…'**
  String get desktopChangeFolder;

  /// No description provided for @desktopChannel.
  ///
  /// In en, this message translates to:
  /// **'Channel'**
  String get desktopChannel;

  /// No description provided for @desktopChannelClips.
  ///
  /// In en, this message translates to:
  /// **'In your library'**
  String get desktopChannelClips;

  /// No description provided for @desktopChannels.
  ///
  /// In en, this message translates to:
  /// **'Channels'**
  String get desktopChannels;

  /// No description provided for @desktopChannelsInLibrary.
  ///
  /// In en, this message translates to:
  /// **'Channels in your library'**
  String get desktopChannelsInLibrary;

  /// No description provided for @desktopChapters.
  ///
  /// In en, this message translates to:
  /// **'Chapters'**
  String get desktopChapters;

  /// No description provided for @desktopCheckAll.
  ///
  /// In en, this message translates to:
  /// **'Check all'**
  String get desktopCheckAll;

  /// No description provided for @desktopChooseClip.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get desktopChooseClip;

  /// No description provided for @desktopClearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get desktopClearFilters;

  /// No description provided for @desktopClearFinished.
  ///
  /// In en, this message translates to:
  /// **'Hide finished'**
  String get desktopClearFinished;

  /// No description provided for @desktopClearSelection.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get desktopClearSelection;

  /// No description provided for @desktopCookiesPrivacy.
  ///
  /// In en, this message translates to:
  /// **'The files go straight to your server and are never kept on this computer. They are your accounts\' sign-in material, so only ever send them to a server you own.'**
  String get desktopCookiesPrivacy;

  /// No description provided for @desktopCookiesReplaceNote.
  ///
  /// In en, this message translates to:
  /// **'Each upload replaces the server\'s whole cookies file. To keep several platforms, choose all their files together every time, the ones you sent before too. Hold Ctrl to choose more than one.'**
  String get desktopCookiesReplaceNote;

  /// No description provided for @desktopCopiedLinkAdd.
  ///
  /// In en, this message translates to:
  /// **'Add…'**
  String get desktopCopiedLinkAdd;

  /// No description provided for @desktopCopiedLinkTitle.
  ///
  /// In en, this message translates to:
  /// **'Add this link to the server?'**
  String get desktopCopiedLinkTitle;

  /// No description provided for @desktopCopyCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get desktopCopyCancelled;

  /// No description provided for @desktopCopyFile.
  ///
  /// In en, this message translates to:
  /// **'Copy file'**
  String get desktopCopyFile;

  /// No description provided for @desktopCopyFileFailed.
  ///
  /// In en, this message translates to:
  /// **'The file could not be copied'**
  String get desktopCopyFileFailed;

  /// No description provided for @desktopCopyFileLarge.
  ///
  /// In en, this message translates to:
  /// **'A large file'**
  String get desktopCopyFileLarge;

  /// No description provided for @desktopCopyFileLargeMessage.
  ///
  /// In en, this message translates to:
  /// **'This clip is {size}. It is saved to your download folder first, then copied; many chat apps refuse a file this big.'**
  String desktopCopyFileLargeMessage(String size);

  /// No description provided for @desktopCopyFileNoSpace.
  ///
  /// In en, this message translates to:
  /// **'Not enough space on the drive: the file is {needed} and {free} is free'**
  String desktopCopyFileNoSpace(String needed, String free);

  /// No description provided for @desktopCopyFilePreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing the file to copy; its progress is in Downloads'**
  String get desktopCopyFilePreparing;

  /// No description provided for @desktopCopyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get desktopCopyLink;

  /// No description provided for @desktopCopyOneClip.
  ///
  /// In en, this message translates to:
  /// **'Copying takes one clip at a time'**
  String get desktopCopyOneClip;

  /// No description provided for @desktopCopyQueued.
  ///
  /// In en, this message translates to:
  /// **'Waiting its turn'**
  String get desktopCopyQueued;

  /// No description provided for @desktopCopyQuote.
  ///
  /// In en, this message translates to:
  /// **'Copy with time and link'**
  String get desktopCopyQuote;

  /// No description provided for @desktopDefaultQualityHint.
  ///
  /// In en, this message translates to:
  /// **'What each add starts with; you can still change it for each link.'**
  String get desktopDefaultQualityHint;

  /// No description provided for @desktopDeleteSelectedConfirm.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete 1 clip from the server? A copy on this computer stays.} other{Delete {count} clips from the server? Copies on this computer stay.}}'**
  String desktopDeleteSelectedConfirm(int count);

  /// No description provided for @desktopDesktopSection.
  ///
  /// In en, this message translates to:
  /// **'Desktop'**
  String get desktopDesktopSection;

  /// No description provided for @desktopDiscover.
  ///
  /// In en, this message translates to:
  /// **'Discover MeTube Ember'**
  String get desktopDiscover;

  /// No description provided for @desktopDiscoverAddLink.
  ///
  /// In en, this message translates to:
  /// **'Paste or drop a link'**
  String get desktopDiscoverAddLink;

  /// No description provided for @desktopDiscoverAddLinkLine.
  ///
  /// In en, this message translates to:
  /// **'Ctrl+V anywhere, or drop a link on the window, to add it.'**
  String get desktopDiscoverAddLinkLine;

  /// No description provided for @desktopDiscoverAdding.
  ///
  /// In en, this message translates to:
  /// **'Adding and sharing'**
  String get desktopDiscoverAdding;

  /// No description provided for @desktopDiscoverAiAsk.
  ///
  /// In en, this message translates to:
  /// **'Type a question about the clip; the answer comes from what was said, with where it was said.'**
  String get desktopDiscoverAiAsk;

  /// No description provided for @desktopDiscoverAiAssistant.
  ///
  /// In en, this message translates to:
  /// **'Ask Claude Desktop about your whole library, with no API key.'**
  String get desktopDiscoverAiAssistant;

  /// No description provided for @desktopDiscoverAiKey.
  ///
  /// In en, this message translates to:
  /// **'The lines above work with a key from a provider you choose, or a model on your own computer. Two minutes to set up.'**
  String get desktopDiscoverAiKey;

  /// No description provided for @desktopDiscoverAiScreen.
  ///
  /// In en, this message translates to:
  /// **'Links and commands written on the clip\'s screen, ready to copy.'**
  String get desktopDiscoverAiScreen;

  /// No description provided for @desktopDiscoverAiSpeech.
  ///
  /// In en, this message translates to:
  /// **'A clip with no transcript is transcribed on this computer, and nothing is sent.'**
  String get desktopDiscoverAiSpeech;

  /// No description provided for @desktopDiscoverAiSummary.
  ///
  /// In en, this message translates to:
  /// **'What mattered in the clip as points, each one taking you to its moment.'**
  String get desktopDiscoverAiSummary;

  /// No description provided for @desktopDiscoverAiTags.
  ///
  /// In en, this message translates to:
  /// **'A topic tag for every clip, kept or removed with a click.'**
  String get desktopDiscoverAiTags;

  /// No description provided for @desktopDiscoverAiTranslation.
  ///
  /// In en, this message translates to:
  /// **'Subtitles in your language over the video, for a clip that has none in it.'**
  String get desktopDiscoverAiTranslation;

  /// No description provided for @desktopDiscoverBrowser.
  ///
  /// In en, this message translates to:
  /// **'From the browser'**
  String get desktopDiscoverBrowser;

  /// No description provided for @desktopDiscoverBrowserLine.
  ///
  /// In en, this message translates to:
  /// **'The “To Ember” button on your bookmarks bar opens the add dialog with the page you are on.'**
  String get desktopDiscoverBrowserLine;

  /// No description provided for @desktopDiscoverChapters.
  ///
  /// In en, this message translates to:
  /// **'Chapters'**
  String get desktopDiscoverChapters;

  /// No description provided for @desktopDiscoverChaptersLine.
  ///
  /// In en, this message translates to:
  /// **'A clip\'s parts, from its transcript, on its page.'**
  String get desktopDiscoverChaptersLine;

  /// No description provided for @desktopDiscoverChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose many'**
  String get desktopDiscoverChoose;

  /// No description provided for @desktopDiscoverChooseLine.
  ///
  /// In en, this message translates to:
  /// **'The round mark, or Ctrl or Shift with a click; then add them to a list or delete them together.'**
  String get desktopDiscoverChooseLine;

  /// No description provided for @desktopDiscoverDragOut.
  ///
  /// In en, this message translates to:
  /// **'Drag a clip out'**
  String get desktopDiscoverDragOut;

  /// No description provided for @desktopDiscoverDragOutLine.
  ///
  /// In en, this message translates to:
  /// **'Onto a folder or another app, as a file.'**
  String get desktopDiscoverDragOutLine;

  /// No description provided for @desktopDiscoverExport.
  ///
  /// In en, this message translates to:
  /// **'Export a transcript'**
  String get desktopDiscoverExport;

  /// No description provided for @desktopDiscoverExportLine.
  ///
  /// In en, this message translates to:
  /// **'As text, or as SRT subtitles for another player.'**
  String get desktopDiscoverExportLine;

  /// No description provided for @desktopDiscoverHint.
  ///
  /// In en, this message translates to:
  /// **'Everything the app can do, a line each, with its keys.'**
  String get desktopDiscoverHint;

  /// No description provided for @desktopDiscoverLibrary.
  ///
  /// In en, this message translates to:
  /// **'The library'**
  String get desktopDiscoverLibrary;

  /// No description provided for @desktopDiscoverListening.
  ///
  /// In en, this message translates to:
  /// **'For sound: a quiet room with the cover large, in full screen.'**
  String get desktopDiscoverListening;

  /// No description provided for @desktopDiscoverMini.
  ///
  /// In en, this message translates to:
  /// **'Small window'**
  String get desktopDiscoverMini;

  /// No description provided for @desktopDiscoverMiniLine.
  ///
  /// In en, this message translates to:
  /// **'A small card above every other window, by the clock.'**
  String get desktopDiscoverMiniLine;

  /// No description provided for @desktopDiscoverPhone.
  ///
  /// In en, this message translates to:
  /// **'With your phone'**
  String get desktopDiscoverPhone;

  /// No description provided for @desktopDiscoverPhoneLine.
  ///
  /// In en, this message translates to:
  /// **'Tags, lists and resume points, shared with MeTube Super through a folder you choose.'**
  String get desktopDiscoverPhoneLine;

  /// No description provided for @desktopDiscoverReading.
  ///
  /// In en, this message translates to:
  /// **'The transcript as an article: click a sentence to hear it from there.'**
  String get desktopDiscoverReading;

  /// No description provided for @desktopDiscoverSaid.
  ///
  /// In en, this message translates to:
  /// **'What was said'**
  String get desktopDiscoverSaid;

  /// No description provided for @desktopDiscoverSearch.
  ///
  /// In en, this message translates to:
  /// **'Search what was said'**
  String get desktopDiscoverSearch;

  /// No description provided for @desktopDiscoverSearchLine.
  ///
  /// In en, this message translates to:
  /// **'Find the clips where a word was spoken, not only in titles.'**
  String get desktopDiscoverSearchLine;

  /// No description provided for @desktopDiscoverShortcutsLine.
  ///
  /// In en, this message translates to:
  /// **'Every key the window answers, on one sheet.'**
  String get desktopDiscoverShortcutsLine;

  /// No description provided for @desktopDiscoverShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get desktopDiscoverShow;

  /// No description provided for @desktopDiscoverStatsLine.
  ///
  /// In en, this message translates to:
  /// **'The library counted: by site, channel and month.'**
  String get desktopDiscoverStatsLine;

  /// No description provided for @desktopDiscoverSubtitles.
  ///
  /// In en, this message translates to:
  /// **'The transcript over the picture, the spoken word lit up.'**
  String get desktopDiscoverSubtitles;

  /// No description provided for @desktopDiscoverTheater.
  ///
  /// In en, this message translates to:
  /// **'A larger picture that takes the side panel\'s place.'**
  String get desktopDiscoverTheater;

  /// No description provided for @desktopDiscoverTry.
  ///
  /// In en, this message translates to:
  /// **'Try it'**
  String get desktopDiscoverTry;

  /// No description provided for @desktopDiscoverWatching.
  ///
  /// In en, this message translates to:
  /// **'Watching and listening'**
  String get desktopDiscoverWatching;

  /// No description provided for @desktopDownloadFolder.
  ///
  /// In en, this message translates to:
  /// **'Download folder'**
  String get desktopDownloadFolder;

  /// No description provided for @desktopDownloadFolderHint.
  ///
  /// In en, this message translates to:
  /// **'Your own files: saved here, then the app leaves them alone.'**
  String get desktopDownloadFolderHint;

  /// No description provided for @desktopDownloadTo.
  ///
  /// In en, this message translates to:
  /// **'Download…'**
  String get desktopDownloadTo;

  /// No description provided for @desktopDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading · {percent}%'**
  String desktopDownloading(int percent);

  /// No description provided for @desktopDownloads.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get desktopDownloads;

  /// No description provided for @desktopDownloadsEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is downloading. Add a link, or make a clip available offline.'**
  String get desktopDownloadsEmpty;

  /// No description provided for @desktopDragToReorder.
  ///
  /// In en, this message translates to:
  /// **'Drag to reorder'**
  String get desktopDragToReorder;

  /// No description provided for @desktopDropLinks.
  ///
  /// In en, this message translates to:
  /// **'Drop to add'**
  String get desktopDropLinks;

  /// No description provided for @desktopEmptyLibraryMessage.
  ///
  /// In en, this message translates to:
  /// **'Add a link, and the clip appears here once the server has it.'**
  String get desktopEmptyLibraryMessage;

  /// No description provided for @desktopExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get desktopExport;

  /// No description provided for @desktopExportForPhone.
  ///
  /// In en, this message translates to:
  /// **'Export for the phone'**
  String get desktopExportForPhone;

  /// No description provided for @desktopExportForPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'Saves this computer\'s tags, lists and resume points, and its transcripts, as two files the phone restores. Restoring on the phone replaces its own tags and lists.'**
  String get desktopExportForPhoneHint;

  /// No description provided for @desktopExportMarkdown.
  ///
  /// In en, this message translates to:
  /// **'Text (Markdown)'**
  String get desktopExportMarkdown;

  /// No description provided for @desktopExportPdf.
  ///
  /// In en, this message translates to:
  /// **'Document (PDF)'**
  String get desktopExportPdf;

  /// No description provided for @desktopExportPhone.
  ///
  /// In en, this message translates to:
  /// **'For the phone (Super\'s import)'**
  String get desktopExportPhone;

  /// No description provided for @desktopExportSrt.
  ///
  /// In en, this message translates to:
  /// **'Subtitles (SRT)'**
  String get desktopExportSrt;

  /// No description provided for @desktopExported.
  ///
  /// In en, this message translates to:
  /// **'Saved {name}'**
  String desktopExported(String name);

  /// No description provided for @desktopFileReadyToPaste.
  ///
  /// In en, this message translates to:
  /// **'Ready to paste: {name} · {size}'**
  String desktopFileReadyToPaste(String name, String size);

  /// No description provided for @desktopFolderUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No folder available'**
  String get desktopFolderUnavailable;

  /// No description provided for @desktopFolders.
  ///
  /// In en, this message translates to:
  /// **'Folders'**
  String get desktopFolders;

  /// No description provided for @desktopForward.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get desktopForward;

  /// No description provided for @desktopGlobalShortcut.
  ///
  /// In en, this message translates to:
  /// **'Play and pause from any app'**
  String get desktopGlobalShortcut;

  /// No description provided for @desktopGlobalShortcutHint.
  ///
  /// In en, this message translates to:
  /// **'{keys} plays and pauses while the window is behind other apps.'**
  String desktopGlobalShortcutHint(String keys);

  /// No description provided for @desktopGlobalShortcutTaken.
  ///
  /// In en, this message translates to:
  /// **'Another app already uses {keys}.'**
  String desktopGlobalShortcutTaken(String keys);

  /// No description provided for @desktopHidePanel.
  ///
  /// In en, this message translates to:
  /// **'Hide side panel'**
  String get desktopHidePanel;

  /// No description provided for @desktopHintShortcuts.
  ///
  /// In en, this message translates to:
  /// **'Press ? for the keyboard shortcuts. Space plays and pauses; the arrow keys seek.'**
  String get desktopHintShortcuts;

  /// No description provided for @desktopHintShortcutsAction.
  ///
  /// In en, this message translates to:
  /// **'Shortcuts'**
  String get desktopHintShortcutsAction;

  /// No description provided for @desktopHintTrayBody.
  ///
  /// In en, this message translates to:
  /// **'It keeps playing from its icon by the clock. To quit, right-click the icon.'**
  String get desktopHintTrayBody;

  /// No description provided for @desktopHintTrayTitle.
  ///
  /// In en, this message translates to:
  /// **'MeTube Ember is still running'**
  String get desktopHintTrayTitle;

  /// No description provided for @desktopHints.
  ///
  /// In en, this message translates to:
  /// **'Show tips'**
  String get desktopHints;

  /// No description provided for @desktopHintsAgain.
  ///
  /// In en, this message translates to:
  /// **'Show them again'**
  String get desktopHintsAgain;

  /// No description provided for @desktopHintsHint.
  ///
  /// In en, this message translates to:
  /// **'Two short tips, each shown once: the shortcuts at the first clip, the icon by the clock at the first close.'**
  String get desktopHintsHint;

  /// No description provided for @desktopImportFromPhone.
  ///
  /// In en, this message translates to:
  /// **'Import from the phone…'**
  String get desktopImportFromPhone;

  /// No description provided for @desktopImportHint.
  ///
  /// In en, this message translates to:
  /// **'A backup or transcripts file from MeTube Super or Lite, chosen here or dropped on the window. It is added to what is here; nothing is replaced.'**
  String get desktopImportHint;

  /// No description provided for @desktopImportedBackup.
  ///
  /// In en, this message translates to:
  /// **'Added from the phone. Tags: {tagged} · lists: {lists} · resume points: {positions}'**
  String desktopImportedBackup(int tagged, int lists, int positions);

  /// No description provided for @desktopImportedNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing new: this computer already had all of it.'**
  String get desktopImportedNothing;

  /// No description provided for @desktopImportedTranscripts.
  ///
  /// In en, this message translates to:
  /// **'Transcripts added: {count}'**
  String desktopImportedTranscripts(int count);

  /// No description provided for @desktopInLibrary.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 in your library} other{{count} in your library}}'**
  String desktopInLibrary(int count);

  /// No description provided for @desktopKeyAddLink.
  ///
  /// In en, this message translates to:
  /// **'Add the link you copied'**
  String get desktopKeyAddLink;

  /// No description provided for @desktopKeyFavorite.
  ///
  /// In en, this message translates to:
  /// **'Add to favorites or remove'**
  String get desktopKeyFavorite;

  /// No description provided for @desktopKeyFullScreen.
  ///
  /// In en, this message translates to:
  /// **'Full screen; for sound, the listening room'**
  String get desktopKeyFullScreen;

  /// No description provided for @desktopKeyMenu.
  ///
  /// In en, this message translates to:
  /// **'The clip\'s menu'**
  String get desktopKeyMenu;

  /// No description provided for @desktopKeyMini.
  ///
  /// In en, this message translates to:
  /// **'Small window above the others, and back'**
  String get desktopKeyMini;

  /// No description provided for @desktopKeyPlayPause.
  ///
  /// In en, this message translates to:
  /// **'Play or pause'**
  String get desktopKeyPlayPause;

  /// No description provided for @desktopKeyRepeat.
  ///
  /// In en, this message translates to:
  /// **'Change repeat'**
  String get desktopKeyRepeat;

  /// No description provided for @desktopKeySearch.
  ///
  /// In en, this message translates to:
  /// **'Search titles and what was said'**
  String get desktopKeySearch;

  /// No description provided for @desktopKeySeek.
  ///
  /// In en, this message translates to:
  /// **'Back or forward 10 seconds'**
  String get desktopKeySeek;

  /// No description provided for @desktopKeyShortcuts.
  ///
  /// In en, this message translates to:
  /// **'This list'**
  String get desktopKeyShortcuts;

  /// No description provided for @desktopKeyVolume.
  ///
  /// In en, this message translates to:
  /// **'Louder or quieter; in shorts, the previous or next one'**
  String get desktopKeyVolume;

  /// No description provided for @desktopKeyZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Larger interface'**
  String get desktopKeyZoomIn;

  /// No description provided for @desktopKeyZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Smaller interface'**
  String get desktopKeyZoomOut;

  /// No description provided for @desktopKeyZoomReset.
  ///
  /// In en, this message translates to:
  /// **'Interface at its usual size'**
  String get desktopKeyZoomReset;

  /// No description provided for @desktopLanguageSystemHint.
  ///
  /// In en, this message translates to:
  /// **'Follows the language of Windows.'**
  String get desktopLanguageSystemHint;

  /// No description provided for @desktopLastArrival.
  ///
  /// In en, this message translates to:
  /// **'Last arrival {when}'**
  String desktopLastArrival(String when);

  /// No description provided for @desktopLess.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get desktopLess;

  /// No description provided for @desktopLibraryLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading the library…'**
  String get desktopLibraryLoading;

  /// No description provided for @desktopLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get desktopLinkCopied;

  /// No description provided for @desktopLinkDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Repeated above'**
  String get desktopLinkDuplicate;

  /// No description provided for @desktopLinkInLibrary.
  ///
  /// In en, this message translates to:
  /// **'Already in your library'**
  String get desktopLinkInLibrary;

  /// No description provided for @desktopLinkPlaylist.
  ///
  /// In en, this message translates to:
  /// **'A playlist: choose its clips'**
  String get desktopLinkPlaylist;

  /// No description provided for @desktopLinkReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get desktopLinkReady;

  /// No description provided for @desktopLinkUnsupported.
  ///
  /// In en, this message translates to:
  /// **'A site this app doesn\'t know'**
  String get desktopLinkUnsupported;

  /// No description provided for @desktopLinksDropped.
  ///
  /// In en, this message translates to:
  /// **'Only the first {limit} links are taken; {count} more were left out.'**
  String desktopLinksDropped(int limit, int count);

  /// No description provided for @desktopLinksFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 link} other{{count} links}}'**
  String desktopLinksFound(int count);

  /// No description provided for @desktopListeningClose.
  ///
  /// In en, this message translates to:
  /// **'Close the listening room'**
  String get desktopListeningClose;

  /// No description provided for @desktopListeningRoom.
  ///
  /// In en, this message translates to:
  /// **'Listening room'**
  String get desktopListeningRoom;

  /// No description provided for @desktopLocalCopyRemoved.
  ///
  /// In en, this message translates to:
  /// **'Local copy removed'**
  String get desktopLocalCopyRemoved;

  /// No description provided for @desktopLogsCopied.
  ///
  /// In en, this message translates to:
  /// **'Log copied, without links or addresses'**
  String get desktopLogsCopied;

  /// No description provided for @desktopLogsCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get desktopLogsCopy;

  /// No description provided for @desktopLogsSave.
  ///
  /// In en, this message translates to:
  /// **'Save to a file'**
  String get desktopLogsSave;

  /// No description provided for @desktopMiniRestore.
  ///
  /// In en, this message translates to:
  /// **'Back to the full window'**
  String get desktopMiniRestore;

  /// No description provided for @desktopMiniWindow.
  ///
  /// In en, this message translates to:
  /// **'Small window'**
  String get desktopMiniWindow;

  /// No description provided for @desktopMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get desktopMore;

  /// No description provided for @desktopNarrowSidebar.
  ///
  /// In en, this message translates to:
  /// **'Collapse sidebar'**
  String get desktopNarrowSidebar;

  /// No description provided for @desktopNoChannelNames.
  ///
  /// In en, this message translates to:
  /// **'Your server doesn\'t record which channel each clip came from, so this channel\'s clips can\'t be picked out. Follow it with its own folder, and whatever arrives there shows here.'**
  String get desktopNoChannelNames;

  /// No description provided for @desktopNoFavoritesMessage.
  ///
  /// In en, this message translates to:
  /// **'Mark a clip as a favorite and it waits for you here.'**
  String get desktopNoFavoritesMessage;

  /// No description provided for @desktopNoFavoritesTitle.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet'**
  String get desktopNoFavoritesTitle;

  /// No description provided for @desktopNoMatchMessage.
  ///
  /// In en, this message translates to:
  /// **'Clear a filter to see more.'**
  String get desktopNoMatchMessage;

  /// No description provided for @desktopNoMatchTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches these filters'**
  String get desktopNoMatchTitle;

  /// No description provided for @desktopNoOfflineMessage.
  ///
  /// In en, this message translates to:
  /// **'Choose “Make available offline” from a clip\'s menu, and it plays here without the server.'**
  String get desktopNoOfflineMessage;

  /// No description provided for @desktopNoOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing kept on this computer yet'**
  String get desktopNoOfflineTitle;

  /// No description provided for @desktopNoServerMessage.
  ///
  /// In en, this message translates to:
  /// **'Set up your MeTube server and its library appears here.'**
  String get desktopNoServerMessage;

  /// No description provided for @desktopNoTags.
  ///
  /// In en, this message translates to:
  /// **'No tags yet. Tag a clip from its page and it appears here.'**
  String get desktopNoTags;

  /// No description provided for @desktopNoTranscriptTitle.
  ///
  /// In en, this message translates to:
  /// **'No transcript for this clip'**
  String get desktopNoTranscriptTitle;

  /// No description provided for @desktopNotABackup.
  ///
  /// In en, this message translates to:
  /// **'This file is not a MeTube backup or transcripts file.'**
  String get desktopNotABackup;

  /// No description provided for @desktopNotWatched.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 not watched} other{{count} not watched}}'**
  String desktopNotWatched(int count);

  /// No description provided for @desktopNothingPlaying.
  ///
  /// In en, this message translates to:
  /// **'Nothing playing'**
  String get desktopNothingPlaying;

  /// No description provided for @desktopNothingPlayingHint.
  ///
  /// In en, this message translates to:
  /// **'Play a clip and its transcript, what comes next and its details appear here.'**
  String get desktopNothingPlayingHint;

  /// No description provided for @desktopNoticeSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved to this computer'**
  String get desktopNoticeSaved;

  /// No description provided for @desktopNotifyArrivalsHint.
  ///
  /// In en, this message translates to:
  /// **'A Windows notice when new clips from the channels you follow reach the server.'**
  String get desktopNotifyArrivalsHint;

  /// No description provided for @desktopOfferCopiedLinks.
  ///
  /// In en, this message translates to:
  /// **'Offer links I copy'**
  String get desktopOfferCopiedLinks;

  /// No description provided for @desktopOfferCopiedLinksHint.
  ///
  /// In en, this message translates to:
  /// **'When you copy a video link in another app, a notification offers to add it. Only links are looked at, and none is saved.'**
  String get desktopOfferCopiedLinksHint;

  /// No description provided for @desktopOfflineCount.
  ///
  /// In en, this message translates to:
  /// **'{count} offline'**
  String desktopOfflineCount(int count);

  /// No description provided for @desktopOfflineFolder.
  ///
  /// In en, this message translates to:
  /// **'Offline folder'**
  String get desktopOfflineFolder;

  /// No description provided for @desktopOfflineFolderHint.
  ///
  /// In en, this message translates to:
  /// **'Copies the app knows and plays without the server; \"Remove local copy\" deletes them.'**
  String get desktopOfflineFolderHint;

  /// No description provided for @desktopOfflineProgress.
  ///
  /// In en, this message translates to:
  /// **'Offline · {percent}%'**
  String desktopOfflineProgress(int percent);

  /// No description provided for @desktopOpenChannels.
  ///
  /// In en, this message translates to:
  /// **'Open channels'**
  String get desktopOpenChannels;

  /// No description provided for @desktopOpenInExplorer.
  ///
  /// In en, this message translates to:
  /// **'Open in Explorer'**
  String get desktopOpenInExplorer;

  /// No description provided for @desktopOpenWith.
  ///
  /// In en, this message translates to:
  /// **'Open in another player…'**
  String get desktopOpenWith;

  /// No description provided for @desktopPaletteClose.
  ///
  /// In en, this message translates to:
  /// **'to close'**
  String get desktopPaletteClose;

  /// No description provided for @desktopPaletteCommands.
  ///
  /// In en, this message translates to:
  /// **'Commands'**
  String get desktopPaletteCommands;

  /// No description provided for @desktopPaletteHint.
  ///
  /// In en, this message translates to:
  /// **'Search titles and what was said, or type > for commands'**
  String get desktopPaletteHint;

  /// No description provided for @desktopPaletteList.
  ///
  /// In en, this message translates to:
  /// **'List: {name}'**
  String desktopPaletteList(String name);

  /// No description provided for @desktopPaletteMove.
  ///
  /// In en, this message translates to:
  /// **'to move'**
  String get desktopPaletteMove;

  /// No description provided for @desktopPaletteOpen.
  ///
  /// In en, this message translates to:
  /// **'to open'**
  String get desktopPaletteOpen;

  /// No description provided for @desktopPaletteRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently played'**
  String get desktopPaletteRecent;

  /// No description provided for @desktopPaletteSaid.
  ///
  /// In en, this message translates to:
  /// **'Said inside clips'**
  String get desktopPaletteSaid;

  /// No description provided for @desktopPaletteSave.
  ///
  /// In en, this message translates to:
  /// **'Save this search'**
  String get desktopPaletteSave;

  /// No description provided for @desktopPaletteSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved searches'**
  String get desktopPaletteSaved;

  /// No description provided for @desktopPaletteSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings: {section}'**
  String desktopPaletteSettings(String section);

  /// No description provided for @desktopPaletteTitles.
  ///
  /// In en, this message translates to:
  /// **'Titles'**
  String get desktopPaletteTitles;

  /// No description provided for @desktopPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get desktopPinned;

  /// No description provided for @desktopPlayNext.
  ///
  /// In en, this message translates to:
  /// **'Play next'**
  String get desktopPlayNext;

  /// No description provided for @desktopPlaysNext.
  ///
  /// In en, this message translates to:
  /// **'Plays next, after this one'**
  String get desktopPlaysNext;

  /// No description provided for @desktopPullAfter.
  ///
  /// In en, this message translates to:
  /// **'Then download it to this computer'**
  String get desktopPullAfter;

  /// No description provided for @desktopQueueEnd.
  ///
  /// In en, this message translates to:
  /// **'Nothing comes after this one'**
  String get desktopQueueEnd;

  /// No description provided for @desktopQuote.
  ///
  /// In en, this message translates to:
  /// **'“{text}”\n— {title}, {time}\n{link}'**
  String desktopQuote(String text, String title, String time, String link);

  /// No description provided for @desktopQuoteCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied with its time and link'**
  String get desktopQuoteCopied;

  /// No description provided for @desktopReadingBack.
  ///
  /// In en, this message translates to:
  /// **'Back to the clip'**
  String get desktopReadingBack;

  /// No description provided for @desktopReadingCloseFind.
  ///
  /// In en, this message translates to:
  /// **'Close the search'**
  String get desktopReadingCloseFind;

  /// No description provided for @desktopReadingFind.
  ///
  /// In en, this message translates to:
  /// **'Find in the text'**
  String get desktopReadingFind;

  /// No description provided for @desktopReadingFound.
  ///
  /// In en, this message translates to:
  /// **'{at} of {count}'**
  String desktopReadingFound(int at, int count);

  /// No description provided for @desktopReadingHint.
  ///
  /// In en, this message translates to:
  /// **'Click a sentence to hear it from there · Ctrl+F finds a word · select to copy with its time'**
  String get desktopReadingHint;

  /// No description provided for @desktopReadingNextMatch.
  ///
  /// In en, this message translates to:
  /// **'Next match'**
  String get desktopReadingNextMatch;

  /// No description provided for @desktopReadingPreviousMatch.
  ///
  /// In en, this message translates to:
  /// **'Previous match'**
  String get desktopReadingPreviousMatch;

  /// No description provided for @desktopReadingRoom.
  ///
  /// In en, this message translates to:
  /// **'Reading room'**
  String get desktopReadingRoom;

  /// No description provided for @desktopRemoveFromList.
  ///
  /// In en, this message translates to:
  /// **'Remove from the list'**
  String get desktopRemoveFromList;

  /// No description provided for @desktopRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get desktopRestore;

  /// No description provided for @desktopRestoreBody.
  ///
  /// In en, this message translates to:
  /// **'This computer\'s tags, lists and settings become what the backup holds. The server is not touched.'**
  String get desktopRestoreBody;

  /// No description provided for @desktopRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore this backup?'**
  String get desktopRestoreTitle;

  /// No description provided for @desktopRestored.
  ///
  /// In en, this message translates to:
  /// **'Backup restored'**
  String get desktopRestored;

  /// No description provided for @desktopRevealAfterDownload.
  ///
  /// In en, this message translates to:
  /// **'Show in Explorer when done'**
  String get desktopRevealAfterDownload;

  /// No description provided for @desktopRevealAfterDownloadHint.
  ///
  /// In en, this message translates to:
  /// **'When a file downloaded to this computer is done, its folder opens with the file chosen.'**
  String get desktopRevealAfterDownloadHint;

  /// No description provided for @desktopSavedIn.
  ///
  /// In en, this message translates to:
  /// **'Saved in {folder}'**
  String desktopSavedIn(String folder);

  /// No description provided for @desktopSavedSearchDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete the saved search “{name}”? Nothing in the library changes.'**
  String desktopSavedSearchDelete(String name);

  /// No description provided for @desktopSavedSearchName.
  ///
  /// In en, this message translates to:
  /// **'Search name'**
  String get desktopSavedSearchName;

  /// No description provided for @desktopSavingOffline.
  ///
  /// In en, this message translates to:
  /// **'Saving offline · {percent}%'**
  String desktopSavingOffline(int percent);

  /// No description provided for @desktopSavingTo.
  ///
  /// In en, this message translates to:
  /// **'Saving to {folder}'**
  String desktopSavingTo(String folder);

  /// No description provided for @desktopScreenAddLanguage.
  ///
  /// In en, this message translates to:
  /// **'Add a language in Windows settings'**
  String get desktopScreenAddLanguage;

  /// No description provided for @desktopScreenArabicMissing.
  ///
  /// In en, this message translates to:
  /// **'Windows\' Arabic reader is not installed, so Arabic text on screen will not be read.'**
  String get desktopScreenArabicMissing;

  /// No description provided for @desktopScreenBusyPercent.
  ///
  /// In en, this message translates to:
  /// **'Reading the screen · {percent}%'**
  String desktopScreenBusyPercent(int percent);

  /// No description provided for @desktopScreenDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete the screen text'**
  String get desktopScreenDelete;

  /// No description provided for @desktopScreenDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'It is deleted from this computer. A summary made from it stays, and you can read the screen again at any time.'**
  String get desktopScreenDeleteMessage;

  /// No description provided for @desktopScreenDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this clip’s screen text?'**
  String get desktopScreenDeleteTitle;

  /// No description provided for @desktopScreenFailedFrames.
  ///
  /// In en, this message translates to:
  /// **'No frames could be taken from the clip.'**
  String get desktopScreenFailedFrames;

  /// No description provided for @desktopScreenFailedLanguages.
  ///
  /// In en, this message translates to:
  /// **'No reading language is installed in Windows. Add one in Windows settings.'**
  String get desktopScreenFailedLanguages;

  /// No description provided for @desktopScreenFailedReader.
  ///
  /// In en, this message translates to:
  /// **'Windows\' text reader did not run on this computer.'**
  String get desktopScreenFailedReader;

  /// No description provided for @desktopScreenFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'The screen was not read'**
  String get desktopScreenFailedTitle;

  /// No description provided for @desktopScreenGo.
  ///
  /// In en, this message translates to:
  /// **'Read what is written on screen'**
  String get desktopScreenGo;

  /// No description provided for @desktopScreenHint.
  ///
  /// In en, this message translates to:
  /// **'Reads what is written on screen in a clip: slides, commands and titles. It helps clips that explain without speaking. It is read on this computer by Windows\' own reader, and no picture is sent anywhere.'**
  String get desktopScreenHint;

  /// No description provided for @desktopScreenInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed'**
  String get desktopScreenInstalled;

  /// No description provided for @desktopScreenLanguages.
  ///
  /// In en, this message translates to:
  /// **'Reading languages installed in Windows'**
  String get desktopScreenLanguages;

  /// No description provided for @desktopScreenLimits.
  ///
  /// In en, this message translates to:
  /// **'It reads writing and does not understand pictures: a drawing without words gives nothing.'**
  String get desktopScreenLimits;

  /// No description provided for @desktopScreenMissing.
  ///
  /// In en, this message translates to:
  /// **'Not installed'**
  String get desktopScreenMissing;

  /// No description provided for @desktopScreenNoneMessage.
  ///
  /// In en, this message translates to:
  /// **'No text was read in this clip\'s frames.'**
  String get desktopScreenNoneMessage;

  /// No description provided for @desktopScreenNoneTitle.
  ///
  /// In en, this message translates to:
  /// **'No writing on screen'**
  String get desktopScreenNoneTitle;

  /// No description provided for @desktopScreenNote.
  ///
  /// In en, this message translates to:
  /// **'A line that mixes a right-to-left script with Latin may come out in a mixed order. Commands and code are read by the English reader.'**
  String get desktopScreenNote;

  /// No description provided for @desktopScreenSaid.
  ///
  /// In en, this message translates to:
  /// **'Said'**
  String get desktopScreenSaid;

  /// No description provided for @desktopScreenShown.
  ///
  /// In en, this message translates to:
  /// **'Screen'**
  String get desktopScreenShown;

  /// No description provided for @desktopScreenSourceLine.
  ///
  /// In en, this message translates to:
  /// **'On-screen text · read on this computer · {date}'**
  String desktopScreenSourceLine(String date);

  /// No description provided for @desktopScreenStarted.
  ///
  /// In en, this message translates to:
  /// **'Reading the screen. When done, its text shows beside the transcript under “Screen”.'**
  String get desktopScreenStarted;

  /// No description provided for @desktopScreenSwitch.
  ///
  /// In en, this message translates to:
  /// **'Read on-screen text'**
  String get desktopScreenSwitch;

  /// No description provided for @desktopScreenSwitchOff.
  ///
  /// In en, this message translates to:
  /// **'Off. Turning it on downloads nothing: the reader is part of Windows.'**
  String get desktopScreenSwitchOff;

  /// No description provided for @desktopScreenSwitchOn.
  ///
  /// In en, this message translates to:
  /// **'Done when you ask, clip by clip, from its copy on this computer or straight from the server.'**
  String get desktopScreenSwitchOn;

  /// No description provided for @desktopScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'On-screen text'**
  String get desktopScreenTitle;

  /// No description provided for @desktopSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get desktopSearch;

  /// No description provided for @desktopSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search titles and what was said…'**
  String get desktopSearchHint;

  /// No description provided for @desktopSearchSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved in the sidebar'**
  String get desktopSearchSaved;

  /// No description provided for @desktopSeekBar.
  ///
  /// In en, this message translates to:
  /// **'Position in the clip'**
  String get desktopSeekBar;

  /// No description provided for @desktopSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 selected} other{{count} selected}}'**
  String desktopSelectedCount(int count);

  /// No description provided for @desktopServerFolders.
  ///
  /// In en, this message translates to:
  /// **'Same folders as on the server'**
  String get desktopServerFolders;

  /// No description provided for @desktopServerFoldersHint.
  ///
  /// In en, this message translates to:
  /// **'For example, a clip in a folder called “Kids” on the server is saved in a folder of the same name here.'**
  String get desktopServerFoldersHint;

  /// No description provided for @desktopServerPartMissing.
  ///
  /// In en, this message translates to:
  /// **'The server isn\'t answering, so this is what it held last time.'**
  String get desktopServerPartMissing;

  /// No description provided for @desktopServerVersion.
  ///
  /// In en, this message translates to:
  /// **'Server version'**
  String get desktopServerVersion;

  /// No description provided for @desktopSettingsFind.
  ///
  /// In en, this message translates to:
  /// **'Find any setting'**
  String get desktopSettingsFind;

  /// No description provided for @desktopSetupAgain.
  ///
  /// In en, this message translates to:
  /// **'Set up again'**
  String get desktopSetupAgain;

  /// No description provided for @desktopSetupChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose a file…'**
  String get desktopSetupChooseFile;

  /// No description provided for @desktopSetupConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get desktopSetupConnect;

  /// No description provided for @desktopSetupEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter the address'**
  String get desktopSetupEnter;

  /// No description provided for @desktopSetupFoundNone.
  ///
  /// In en, this message translates to:
  /// **'No MeTube server answered on these ports.'**
  String get desktopSetupFoundNone;

  /// No description provided for @desktopSetupImport.
  ///
  /// In en, this message translates to:
  /// **'Import from the phone'**
  String get desktopSetupImport;

  /// No description provided for @desktopSetupImportHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a MeTube Super backup: its server address is offered here, and its tags and lists are added.'**
  String get desktopSetupImportHint;

  /// No description provided for @desktopSetupLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get desktopSetupLater;

  /// No description provided for @desktopSetupNeedsPassword.
  ///
  /// In en, this message translates to:
  /// **'Needs a password'**
  String get desktopSetupNeedsPassword;

  /// No description provided for @desktopSetupNoServer.
  ///
  /// In en, this message translates to:
  /// **'No server yet?'**
  String get desktopSetupNoServer;

  /// No description provided for @desktopSetupPorts.
  ///
  /// In en, this message translates to:
  /// **'Ports'**
  String get desktopSetupPorts;

  /// No description provided for @desktopSetupSearch.
  ///
  /// In en, this message translates to:
  /// **'Search my network'**
  String get desktopSetupSearch;

  /// No description provided for @desktopSetupSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Looks for MeTube on this computer\'s network, only when you click.'**
  String get desktopSetupSearchHint;

  /// No description provided for @desktopSetupSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching… {percent}%'**
  String desktopSetupSearching(int percent);

  /// No description provided for @desktopSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect to your MeTube server'**
  String get desktopSetupTitle;

  /// No description provided for @desktopSharedCardColours.
  ///
  /// In en, this message translates to:
  /// **'Colours'**
  String get desktopSharedCardColours;

  /// No description provided for @desktopSharedCardEachWord.
  ///
  /// In en, this message translates to:
  /// **'each word'**
  String get desktopSharedCardEachWord;

  /// No description provided for @desktopSharedCardFirstChange.
  ///
  /// In en, this message translates to:
  /// **'First scene change'**
  String get desktopSharedCardFirstChange;

  /// No description provided for @desktopSharedCardInMost.
  ///
  /// In en, this message translates to:
  /// **'in {count} of {of}'**
  String desktopSharedCardInMost(int count, int of);

  /// No description provided for @desktopSharedCardLead.
  ///
  /// In en, this message translates to:
  /// **'The clips\' numbers side by side, and what they agree on. The assistant writes the style in words from them.'**
  String get desktopSharedCardLead;

  /// No description provided for @desktopSharedCardLinesOnly.
  ///
  /// In en, this message translates to:
  /// **'lines only'**
  String get desktopSharedCardLinesOnly;

  /// No description provided for @desktopSharedCardNoChange.
  ///
  /// In en, this message translates to:
  /// **'none'**
  String get desktopSharedCardNoChange;

  /// No description provided for @desktopSharedCardNotReady.
  ///
  /// In en, this message translates to:
  /// **'Not ready yet: {which}. The card fills in as they finish.'**
  String desktopSharedCardNotReady(String which);

  /// No description provided for @desktopSharedCardNote.
  ///
  /// In en, this message translates to:
  /// **'Ember works out the shared column: the range of each number and what most clips agree on. It does not judge quality.'**
  String get desktopSharedCardNote;

  /// No description provided for @desktopSharedCardPercent.
  ///
  /// In en, this message translates to:
  /// **'{value}%'**
  String desktopSharedCardPercent(String value);

  /// No description provided for @desktopSharedCardRange.
  ///
  /// In en, this message translates to:
  /// **'{least}–{most}'**
  String desktopSharedCardRange(String least, String most);

  /// No description provided for @desktopSharedCardScene.
  ///
  /// In en, this message translates to:
  /// **'Average scene'**
  String get desktopSharedCardScene;

  /// No description provided for @desktopSharedCardScreen.
  ///
  /// In en, this message translates to:
  /// **'New writing a minute'**
  String get desktopSharedCardScreen;

  /// No description provided for @desktopSharedCardSeconds.
  ///
  /// In en, this message translates to:
  /// **'{value} s'**
  String desktopSharedCardSeconds(String value);

  /// No description provided for @desktopSharedCardShared.
  ///
  /// In en, this message translates to:
  /// **'Shared'**
  String get desktopSharedCardShared;

  /// No description provided for @desktopSharedCardSpeech.
  ///
  /// In en, this message translates to:
  /// **'Speech'**
  String get desktopSharedCardSpeech;

  /// No description provided for @desktopSharedCardTiming.
  ///
  /// In en, this message translates to:
  /// **'Word timing'**
  String get desktopSharedCardTiming;

  /// No description provided for @desktopSharedCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Shared style'**
  String get desktopSharedCardTitle;

  /// No description provided for @desktopSharedCardWords.
  ///
  /// In en, this message translates to:
  /// **'Words a second'**
  String get desktopSharedCardWords;

  /// No description provided for @desktopShortcutsApp.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get desktopShortcutsApp;

  /// No description provided for @desktopShortcutsClip.
  ///
  /// In en, this message translates to:
  /// **'On a chosen clip'**
  String get desktopShortcutsClip;

  /// No description provided for @desktopShortcutsPlayback.
  ///
  /// In en, this message translates to:
  /// **'Playing'**
  String get desktopShortcutsPlayback;

  /// No description provided for @desktopShortcutsTitle.
  ///
  /// In en, this message translates to:
  /// **'Keyboard shortcuts'**
  String get desktopShortcutsTitle;

  /// No description provided for @desktopShortcutsWindow.
  ///
  /// In en, this message translates to:
  /// **'Window'**
  String get desktopShortcutsWindow;

  /// No description provided for @desktopShortsHint.
  ///
  /// In en, this message translates to:
  /// **'↑ ↓ or the wheel for the next short · double-click to favorite'**
  String get desktopShortsHint;

  /// No description provided for @desktopShowInFolder.
  ///
  /// In en, this message translates to:
  /// **'Show in folder'**
  String get desktopShowInFolder;

  /// No description provided for @desktopShowPanel.
  ///
  /// In en, this message translates to:
  /// **'Show side panel'**
  String get desktopShowPanel;

  /// No description provided for @desktopSpeechAboutHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{about an hour} other{about {count} hours}}'**
  String desktopSpeechAboutHours(int count);

  /// No description provided for @desktopSpeechAboutMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{about a minute} other{about {count} minutes}}'**
  String desktopSpeechAboutMinutes(int count);

  /// No description provided for @desktopSpeechAgain.
  ///
  /// In en, this message translates to:
  /// **'Download again'**
  String get desktopSpeechAgain;

  /// No description provided for @desktopSpeechBadFile.
  ///
  /// In en, this message translates to:
  /// **'The downloaded file did not match its fingerprint, so it was deleted. The download may have been cut, or the file tampered with.'**
  String get desktopSpeechBadFile;

  /// No description provided for @desktopSpeechBusy.
  ///
  /// In en, this message translates to:
  /// **'Transcribing speech'**
  String get desktopSpeechBusy;

  /// No description provided for @desktopSpeechDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'It is removed from this computer ({size}). The transcripts it wrote stay.'**
  String desktopSpeechDeleteMessage(String size);

  /// No description provided for @desktopSpeechDeleteModel.
  ///
  /// In en, this message translates to:
  /// **'Delete model'**
  String get desktopSpeechDeleteModel;

  /// No description provided for @desktopSpeechDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the {model} model?'**
  String desktopSpeechDeleteTitle(String model);

  /// No description provided for @desktopSpeechDiskFull.
  ///
  /// In en, this message translates to:
  /// **'There is no room on the disk for the model.'**
  String get desktopSpeechDiskFull;

  /// No description provided for @desktopSpeechDone.
  ///
  /// In en, this message translates to:
  /// **'Transcribed'**
  String get desktopSpeechDone;

  /// No description provided for @desktopSpeechDownload.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get desktopSpeechDownload;

  /// No description provided for @desktopSpeechDownloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get desktopSpeechDownloaded;

  /// No description provided for @desktopSpeechEntryQueued.
  ///
  /// In en, this message translates to:
  /// **'{model} · {count} queued'**
  String desktopSpeechEntryQueued(String model, int count);

  /// No description provided for @desktopSpeechEta.
  ///
  /// In en, this message translates to:
  /// **'{time} on this computer'**
  String desktopSpeechEta(String time);

  /// No description provided for @desktopSpeechFailedAudio.
  ///
  /// In en, this message translates to:
  /// **'Its sound could not be read from the server or the file.'**
  String get desktopSpeechFailedAudio;

  /// No description provided for @desktopSpeechFailedCrashed.
  ///
  /// In en, this message translates to:
  /// **'The engine stopped before it finished.'**
  String get desktopSpeechFailedCrashed;

  /// No description provided for @desktopSpeechFailedEngine.
  ///
  /// In en, this message translates to:
  /// **'The engine\'s files are missing or do not match their fingerprints. Download the model again.'**
  String get desktopSpeechFailedEngine;

  /// No description provided for @desktopSpeechFailedModel.
  ///
  /// In en, this message translates to:
  /// **'The model is not on this computer. Download it on the Transcription page.'**
  String get desktopSpeechFailedModel;

  /// No description provided for @desktopSpeechFailedNoSource.
  ///
  /// In en, this message translates to:
  /// **'The clip is not on this computer, and the server cannot be reached.'**
  String get desktopSpeechFailedNoSource;

  /// No description provided for @desktopSpeechFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Transcription did not finish'**
  String get desktopSpeechFailedTitle;

  /// No description provided for @desktopSpeechFetchFailed.
  ///
  /// In en, this message translates to:
  /// **'The download stopped. Downloading again carries on from where it stopped.'**
  String get desktopSpeechFetchFailed;

  /// No description provided for @desktopSpeechFetchNote.
  ///
  /// In en, this message translates to:
  /// **'Picks up where it left off if cut, and is checked before use.'**
  String get desktopSpeechFetchNote;

  /// No description provided for @desktopSpeechFetching.
  ///
  /// In en, this message translates to:
  /// **'Downloading the {model} model · {received} of {total}'**
  String desktopSpeechFetching(String model, String received, String total);

  /// No description provided for @desktopSpeechGo.
  ///
  /// In en, this message translates to:
  /// **'Transcribe speech'**
  String get desktopSpeechGo;

  /// No description provided for @desktopSpeechHeld.
  ///
  /// In en, this message translates to:
  /// **'Paused while a clip plays'**
  String get desktopSpeechHeld;

  /// No description provided for @desktopSpeechHint.
  ///
  /// In en, this message translates to:
  /// **'Turns what is said in a clip into timed text, for clips whose platform gives none, like most Instagram and TikTok clips. It runs on this computer; the audio never leaves it. The text reaches your phone through sync.'**
  String get desktopSpeechHint;

  /// No description provided for @desktopSpeechHonest.
  ///
  /// In en, this message translates to:
  /// **'Accuracy varies with the language and how clearly it is spoken: widely spoken languages come out well; dialects and noisy recordings are often wrong. The text suits search and summaries, and may not suit on-screen subtitles without a review.'**
  String get desktopSpeechHonest;

  /// No description provided for @desktopSpeechModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get desktopSpeechModel;

  /// No description provided for @desktopSpeechModelAccurate.
  ///
  /// In en, this message translates to:
  /// **'Most accurate'**
  String get desktopSpeechModelAccurate;

  /// No description provided for @desktopSpeechModelAccurateHint.
  ///
  /// In en, this message translates to:
  /// **'Closest to what was said, in any language and its dialects. Without a graphics card it takes about twice the clip\'s length.'**
  String get desktopSpeechModelAccurateHint;

  /// No description provided for @desktopSpeechModelFast.
  ///
  /// In en, this message translates to:
  /// **'Faster'**
  String get desktopSpeechModelFast;

  /// No description provided for @desktopSpeechModelFastHint.
  ///
  /// In en, this message translates to:
  /// **'About twice as fast. English is as good; other languages come out with more mistakes.'**
  String get desktopSpeechModelFastHint;

  /// No description provided for @desktopSpeechNoTranscriptMessage.
  ///
  /// In en, this message translates to:
  /// **'Its platform gave none.'**
  String get desktopSpeechNoTranscriptMessage;

  /// No description provided for @desktopSpeechNoticeDone.
  ///
  /// In en, this message translates to:
  /// **'Transcription finished'**
  String get desktopSpeechNoticeDone;

  /// No description provided for @desktopSpeechPace.
  ///
  /// In en, this message translates to:
  /// **'On this computer: a ten-minute clip takes {time}. Measured over the last five clips.'**
  String desktopSpeechPace(String time);

  /// No description provided for @desktopSpeechPaceNone.
  ///
  /// In en, this message translates to:
  /// **'The speed on this computer is measured after the first clip.'**
  String get desktopSpeechPaceNone;

  /// No description provided for @desktopSpeechPauseQueue.
  ///
  /// In en, this message translates to:
  /// **'Pause queue'**
  String get desktopSpeechPauseQueue;

  /// No description provided for @desktopSpeechPlace.
  ///
  /// In en, this message translates to:
  /// **'Where models are kept'**
  String get desktopSpeechPlace;

  /// No description provided for @desktopSpeechQueue.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get desktopSpeechQueue;

  /// No description provided for @desktopSpeechQueueEmpty.
  ///
  /// In en, this message translates to:
  /// **'No clips are waiting.'**
  String get desktopSpeechQueueEmpty;

  /// No description provided for @desktopSpeechQueued.
  ///
  /// In en, this message translates to:
  /// **'Waiting in the queue'**
  String get desktopSpeechQueued;

  /// No description provided for @desktopSpeechResumeQueue.
  ///
  /// In en, this message translates to:
  /// **'Resume queue'**
  String get desktopSpeechResumeQueue;

  /// No description provided for @desktopSpeechRunning.
  ///
  /// In en, this message translates to:
  /// **'Transcribing · {percent}%'**
  String desktopSpeechRunning(int percent);

  /// No description provided for @desktopSpeechRunningLeft.
  ///
  /// In en, this message translates to:
  /// **'Transcribing · {percent}% · {time} left'**
  String desktopSpeechRunningLeft(int percent, String time);

  /// No description provided for @desktopSpeechSilentMessage.
  ///
  /// In en, this message translates to:
  /// **'It holds music or silence.'**
  String get desktopSpeechSilentMessage;

  /// No description provided for @desktopSpeechSilentTitle.
  ///
  /// In en, this message translates to:
  /// **'No speech in this clip'**
  String get desktopSpeechSilentTitle;

  /// No description provided for @desktopSpeechSourceLine.
  ///
  /// In en, this message translates to:
  /// **'Machine transcription · {model} model · {date}'**
  String desktopSpeechSourceLine(String model, String date);

  /// No description provided for @desktopSpeechSwitch.
  ///
  /// In en, this message translates to:
  /// **'Transcribe on this computer'**
  String get desktopSpeechSwitch;

  /// No description provided for @desktopSpeechSwitchOff.
  ///
  /// In en, this message translates to:
  /// **'Off. Turning it on downloads a model you choose.'**
  String get desktopSpeechSwitchOff;

  /// No description provided for @desktopSpeechSwitchOn.
  ///
  /// In en, this message translates to:
  /// **'Runs only while the app is open, and steps aside when you play a clip.'**
  String get desktopSpeechSwitchOn;

  /// No description provided for @desktopSpeechTextDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete the transcript'**
  String get desktopSpeechTextDelete;

  /// No description provided for @desktopSpeechTextDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'What the speech model wrote down from this clip is deleted from this computer and the sync folder. A summary made from it stays, and you can transcribe the clip again.'**
  String get desktopSpeechTextDeleteMessage;

  /// No description provided for @desktopSpeechTextDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this clip’s transcript?'**
  String get desktopSpeechTextDeleteTitle;

  /// No description provided for @desktopSpeechTitle.
  ///
  /// In en, this message translates to:
  /// **'Transcription'**
  String get desktopSpeechTitle;

  /// No description provided for @desktopSpeechWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get desktopSpeechWaiting;

  /// No description provided for @desktopSpeechWhen.
  ///
  /// In en, this message translates to:
  /// **'When to transcribe'**
  String get desktopSpeechWhen;

  /// No description provided for @desktopSpeechWhenAsked.
  ///
  /// In en, this message translates to:
  /// **'When I ask for a clip'**
  String get desktopSpeechWhenAsked;

  /// No description provided for @desktopSpeechWhenNew.
  ///
  /// In en, this message translates to:
  /// **'Every new clip without a transcript'**
  String get desktopSpeechWhenNew;

  /// No description provided for @desktopSpeechWhenNewHint.
  ///
  /// In en, this message translates to:
  /// **'Joins the queue by itself once downloaded'**
  String get desktopSpeechWhenNewHint;

  /// No description provided for @desktopStartWithWindows.
  ///
  /// In en, this message translates to:
  /// **'Start with Windows'**
  String get desktopStartWithWindows;

  /// No description provided for @desktopStartWithWindowsHint.
  ///
  /// In en, this message translates to:
  /// **'Opens when you sign in: in the tray when it keeps playing there, otherwise minimized.'**
  String get desktopStartWithWindowsHint;

  /// No description provided for @desktopStartWithWindowsRefused.
  ///
  /// In en, this message translates to:
  /// **'Windows did not let the app start with it.'**
  String get desktopStartWithWindowsRefused;

  /// No description provided for @desktopStats.
  ///
  /// In en, this message translates to:
  /// **'Library statistics'**
  String get desktopStats;

  /// No description provided for @desktopStatsAboutAmount.
  ///
  /// In en, this message translates to:
  /// **'about {amount}'**
  String desktopStatsAboutAmount(String amount);

  /// No description provided for @desktopStatsAi.
  ///
  /// In en, this message translates to:
  /// **'AI in your library'**
  String get desktopStatsAi;

  /// No description provided for @desktopStatsAiOff.
  ///
  /// In en, this message translates to:
  /// **'AI is off'**
  String get desktopStatsAiOff;

  /// No description provided for @desktopStatsAiOffBody.
  ///
  /// In en, this message translates to:
  /// **'AI work is stopped from its switch in Settings. What was made before is kept.'**
  String get desktopStatsAiOffBody;

  /// No description provided for @desktopStatsAiOptional.
  ///
  /// In en, this message translates to:
  /// **'AI features, if you want them'**
  String get desktopStatsAiOptional;

  /// No description provided for @desktopStatsAiOptionalBody.
  ///
  /// In en, this message translates to:
  /// **'Summarize, translate and tag your clips with your own key, or link your assistant without one. Optional, and the app is complete without it.'**
  String get desktopStatsAiOptionalBody;

  /// No description provided for @desktopStatsByChannel.
  ///
  /// In en, this message translates to:
  /// **'By channel'**
  String get desktopStatsByChannel;

  /// No description provided for @desktopStatsByMonth.
  ///
  /// In en, this message translates to:
  /// **'By month added'**
  String get desktopStatsByMonth;

  /// No description provided for @desktopStatsBySite.
  ///
  /// In en, this message translates to:
  /// **'By site'**
  String get desktopStatsBySite;

  /// No description provided for @desktopStatsClips.
  ///
  /// In en, this message translates to:
  /// **'Clips'**
  String get desktopStatsClips;

  /// No description provided for @desktopStatsHint.
  ///
  /// In en, this message translates to:
  /// **'What the library holds, and what may deserve a look. Nothing is deleted from here.'**
  String get desktopStatsHint;

  /// No description provided for @desktopStatsHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Under an hour} =1{1 hour} other{{count} hours}}'**
  String desktopStatsHours(int count);

  /// No description provided for @desktopStatsLargest.
  ///
  /// In en, this message translates to:
  /// **'The largest:'**
  String get desktopStatsLargest;

  /// No description provided for @desktopStatsLastAt.
  ///
  /// In en, this message translates to:
  /// **'last at {at}'**
  String desktopStatsLastAt(String at);

  /// No description provided for @desktopStatsLatest.
  ///
  /// In en, this message translates to:
  /// **'The latest:'**
  String get desktopStatsLatest;

  /// No description provided for @desktopStatsLength.
  ///
  /// In en, this message translates to:
  /// **'Running time'**
  String get desktopStatsLength;

  /// No description provided for @desktopStatsLink.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get desktopStatsLink;

  /// No description provided for @desktopStatsNeverPlayed.
  ///
  /// In en, this message translates to:
  /// **'Never played here'**
  String get desktopStatsNeverPlayed;

  /// No description provided for @desktopStatsNewest.
  ///
  /// In en, this message translates to:
  /// **'The newest:'**
  String get desktopStatsNewest;

  /// No description provided for @desktopStatsNotFinished.
  ///
  /// In en, this message translates to:
  /// **'Not finished'**
  String get desktopStatsNotFinished;

  /// No description provided for @desktopStatsOfClips.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{{done} of 1 clip} other{{done} of {total} clips}}'**
  String desktopStatsOfClips(int total, int done);

  /// No description provided for @desktopStatsOtherChannels.
  ///
  /// In en, this message translates to:
  /// **'Other channels'**
  String get desktopStatsOtherChannels;

  /// No description provided for @desktopStatsRestCost.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{about a thousand tokens for the rest} other{about {count} thousand tokens for the rest}}'**
  String desktopStatsRestCost(int count);

  /// No description provided for @desktopStatsRoom.
  ///
  /// In en, this message translates to:
  /// **'Room taken'**
  String get desktopStatsRoom;

  /// No description provided for @desktopStatsSummarizeRest.
  ///
  /// In en, this message translates to:
  /// **'Summarize the rest'**
  String get desktopStatsSummarizeRest;

  /// No description provided for @desktopStatsSummarized.
  ///
  /// In en, this message translates to:
  /// **'Summarized'**
  String get desktopStatsSummarized;

  /// No description provided for @desktopStatsTagRest.
  ///
  /// In en, this message translates to:
  /// **'Tag the rest'**
  String get desktopStatsTagRest;

  /// No description provided for @desktopStatsTaggedLine.
  ///
  /// In en, this message translates to:
  /// **'{tagged} tagged · {untagged} untagged'**
  String desktopStatsTaggedLine(int tagged, int untagged);

  /// No description provided for @desktopStatsThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get desktopStatsThisMonth;

  /// No description provided for @desktopStatsTopTags.
  ///
  /// In en, this message translates to:
  /// **'Top tags'**
  String get desktopStatsTopTags;

  /// No description provided for @desktopStatsUnnamed.
  ///
  /// In en, this message translates to:
  /// **'No channel named'**
  String get desktopStatsUnnamed;

  /// No description provided for @desktopStatsWithText.
  ///
  /// In en, this message translates to:
  /// **'With a transcript'**
  String get desktopStatsWithText;

  /// No description provided for @desktopStatsWithoutText.
  ///
  /// In en, this message translates to:
  /// **'Without a transcript'**
  String get desktopStatsWithoutText;

  /// No description provided for @desktopStatsWorthALook.
  ///
  /// In en, this message translates to:
  /// **'Worth a look'**
  String get desktopStatsWorthALook;

  /// No description provided for @desktopStyleCardBursts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 burst} other{{count} bursts}} at the opening and the clearest changes, six frames from one second each'**
  String desktopStyleCardBursts(int count);

  /// No description provided for @desktopStyleCardBurstsNote.
  ///
  /// In en, this message translates to:
  /// **'Each burst reaches the assistant as one picture, so it sees a change that lasts a third of a second.'**
  String get desktopStyleCardBurstsNote;

  /// No description provided for @desktopStyleCardChanges.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No change of scene} =1{1 change of scene} other{{count} changes of scene}} in {seconds} s'**
  String desktopStyleCardChanges(int count, String seconds);

  /// No description provided for @desktopStyleCardColoursLabel.
  ///
  /// In en, this message translates to:
  /// **'Colours'**
  String get desktopStyleCardColoursLabel;

  /// No description provided for @desktopStyleCardGone.
  ///
  /// In en, this message translates to:
  /// **'This card was erased with the clip\'s frames.'**
  String get desktopStyleCardGone;

  /// No description provided for @desktopStyleCardLead.
  ///
  /// In en, this message translates to:
  /// **'What the assistant got about this clip\'s style, as numbers and pictures. Worked out on this computer, offline.'**
  String get desktopStyleCardLead;

  /// No description provided for @desktopStyleCardLineTimed.
  ///
  /// In en, this message translates to:
  /// **'sentence timing only'**
  String get desktopStyleCardLineTimed;

  /// No description provided for @desktopStyleCardMotionLabel.
  ///
  /// In en, this message translates to:
  /// **'Motion'**
  String get desktopStyleCardMotionLabel;

  /// No description provided for @desktopStyleCardScenes.
  ///
  /// In en, this message translates to:
  /// **'average scene {average} s · shortest {shortest} s, longest {longest} s'**
  String desktopStyleCardScenes(
    String average,
    String shortest,
    String longest,
  );

  /// No description provided for @desktopStyleCardScenesLabel.
  ///
  /// In en, this message translates to:
  /// **'Scenes'**
  String get desktopStyleCardScenesLabel;

  /// No description provided for @desktopStyleCardScenesNote.
  ///
  /// In en, this message translates to:
  /// **'A change of setting: a cut, a wipe or a fade. A small jump closer within the same shot is not counted.'**
  String get desktopStyleCardScenesNote;

  /// No description provided for @desktopStyleCardScreenLabel.
  ///
  /// In en, this message translates to:
  /// **'Writing on screen'**
  String get desktopStyleCardScreenLabel;

  /// No description provided for @desktopStyleCardScreenLines.
  ///
  /// In en, this message translates to:
  /// **'{lines, plural, =1{1 line read} other{{lines} lines read}} · about {perMinute} a minute'**
  String desktopStyleCardScreenLines(int lines, String perMinute);

  /// No description provided for @desktopStyleCardScreenNone.
  ///
  /// In en, this message translates to:
  /// **'nothing written on screen'**
  String get desktopStyleCardScreenNone;

  /// No description provided for @desktopStyleCardSilence.
  ///
  /// In en, this message translates to:
  /// **'{percent}% silence'**
  String desktopStyleCardSilence(int percent);

  /// No description provided for @desktopStyleCardSoundLabel.
  ///
  /// In en, this message translates to:
  /// **'Sound'**
  String get desktopStyleCardSoundLabel;

  /// No description provided for @desktopStyleCardSoundNote.
  ///
  /// In en, this message translates to:
  /// **'Numbers about the sound, not the sound itself. Silence comes from loudness and speech from the transcript\'s timing, so the two can add up to more than 100%. Music and its beat are not measured.'**
  String get desktopStyleCardSoundNote;

  /// No description provided for @desktopStyleCardSpeech.
  ///
  /// In en, this message translates to:
  /// **'speech in {percent}%'**
  String desktopStyleCardSpeech(int percent);

  /// No description provided for @desktopStyleCardSpeechLabel.
  ///
  /// In en, this message translates to:
  /// **'Speech'**
  String get desktopStyleCardSpeechLabel;

  /// No description provided for @desktopStyleCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Style card'**
  String get desktopStyleCardTitle;

  /// No description provided for @desktopStyleCardWordTimed.
  ///
  /// In en, this message translates to:
  /// **'each word timed'**
  String get desktopStyleCardWordTimed;

  /// No description provided for @desktopStyleCardWordsRate.
  ///
  /// In en, this message translates to:
  /// **'About {rate} words a second'**
  String desktopStyleCardWordsRate(String rate);

  /// No description provided for @desktopSubtitleOptions.
  ///
  /// In en, this message translates to:
  /// **'Subtitle options'**
  String get desktopSubtitleOptions;

  /// No description provided for @desktopSync.
  ///
  /// In en, this message translates to:
  /// **'Sync'**
  String get desktopSync;

  /// No description provided for @desktopSyncCameBack.
  ///
  /// In en, this message translates to:
  /// **'This computer was away for more than 90 days, so your other devices\' data was taken first.'**
  String get desktopSyncCameBack;

  /// No description provided for @desktopSyncChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder'**
  String get desktopSyncChoose;

  /// No description provided for @desktopSyncComputer.
  ///
  /// In en, this message translates to:
  /// **'Computer {name}'**
  String desktopSyncComputer(String name);

  /// No description provided for @desktopSyncFailed.
  ///
  /// In en, this message translates to:
  /// **'The sync folder could not be read. Check that its drive is there.'**
  String get desktopSyncFailed;

  /// No description provided for @desktopSyncFolder.
  ///
  /// In en, this message translates to:
  /// **'Sync folder'**
  String get desktopSyncFolder;

  /// No description provided for @desktopSyncForget.
  ///
  /// In en, this message translates to:
  /// **'Forget this device'**
  String get desktopSyncForget;

  /// No description provided for @desktopSyncForgetBody.
  ///
  /// In en, this message translates to:
  /// **'{device} will no longer be read. Its transcripts move to this computer\'s folder first, so none is lost. Use this for a device that was lost or sold.'**
  String desktopSyncForgetBody(String device);

  /// No description provided for @desktopSyncFrom.
  ///
  /// In en, this message translates to:
  /// **'Last from {device}: {ago}'**
  String desktopSyncFrom(String device, String ago);

  /// No description provided for @desktopSyncGuide.
  ///
  /// In en, this message translates to:
  /// **'At home: Syncthing on this computer and Syncthing‑Fork (from F-Droid) on the phone, sharing one folder; set Syncthing‑Fork to Wi‑Fi only to spare the phone\'s battery. Through a cloud: the cloud app\'s folder on this computer (OneDrive, Google Drive, Dropbox), and FolderSync on the phone with the same folder.'**
  String get desktopSyncGuide;

  /// No description provided for @desktopSyncHint.
  ///
  /// In en, this message translates to:
  /// **'Mirrors tags, favorites, lists, positions, saved searches and transcripts with your phone and other computers, through a folder a sync app keeps in step (Syncthing at home, or a cloud folder). Nothing goes to any service from here.'**
  String get desktopSyncHint;

  /// No description provided for @desktopSyncLast.
  ///
  /// In en, this message translates to:
  /// **'Last synced {ago}'**
  String desktopSyncLast(String ago);

  /// No description provided for @desktopSyncNoOthers.
  ///
  /// In en, this message translates to:
  /// **'No other device in this folder yet. Turn sync on in MeTube Super with the same folder.'**
  String get desktopSyncNoOthers;

  /// No description provided for @desktopSyncNotBackup.
  ///
  /// In en, this message translates to:
  /// **'Sync is not a backup: it mirrors a mistake as faithfully as anything else. Your dated backups stay apart from it.'**
  String get desktopSyncNotBackup;

  /// No description provided for @desktopSyncOff.
  ///
  /// In en, this message translates to:
  /// **'Off. Nothing leaves this computer.'**
  String get desktopSyncOff;

  /// No description provided for @desktopSyncPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone {name}'**
  String desktopSyncPhone(String name);

  /// No description provided for @desktopSyncThisComputer.
  ///
  /// In en, this message translates to:
  /// **'This computer: {name}'**
  String desktopSyncThisComputer(String name);

  /// No description provided for @desktopSyncTurnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get desktopSyncTurnOff;

  /// No description provided for @desktopTheater.
  ///
  /// In en, this message translates to:
  /// **'Theater'**
  String get desktopTheater;

  /// No description provided for @desktopToThisComputer.
  ///
  /// In en, this message translates to:
  /// **'To this computer'**
  String get desktopToThisComputer;

  /// No description provided for @desktopTranscriptFirst.
  ///
  /// In en, this message translates to:
  /// **'Fetch its transcript first'**
  String get desktopTranscriptFirst;

  /// No description provided for @desktopTranscriptHint.
  ///
  /// In en, this message translates to:
  /// **'Follows playback · click a line to jump'**
  String get desktopTranscriptHint;

  /// No description provided for @desktopTranscriptsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'They are removed from this computer, and from your other devices at their next sync. Only a file you exported can bring them back.'**
  String get desktopTranscriptsDeleteBody;

  /// No description provided for @desktopTranscriptsExportHint.
  ///
  /// In en, this message translates to:
  /// **'All of them in one file a phone can import.'**
  String get desktopTranscriptsExportHint;

  /// No description provided for @desktopTranscriptsHelp.
  ///
  /// In en, this message translates to:
  /// **'Ember keeps the words said in each YouTube clip you add, so a search (Ctrl+K) also finds what was said inside your clips, not only their titles. They stay on this computer.'**
  String get desktopTranscriptsHelp;

  /// No description provided for @desktopTranscriptsImportHint.
  ///
  /// In en, this message translates to:
  /// **'A transcripts file from a phone. It adds what is missing here and deletes nothing.'**
  String get desktopTranscriptsImportHint;

  /// No description provided for @desktopTranscriptsManageHere.
  ///
  /// In en, this message translates to:
  /// **'{size} on this computer'**
  String desktopTranscriptsManageHere(String size);

  /// No description provided for @desktopTranscriptsManageWhereValue.
  ///
  /// In en, this message translates to:
  /// **'On this computer, and on your other devices at their next sync.'**
  String get desktopTranscriptsManageWhereValue;

  /// No description provided for @desktopTrayOnClose.
  ///
  /// In en, this message translates to:
  /// **'Keep playing in the tray when the window closes'**
  String get desktopTrayOnClose;

  /// No description provided for @desktopTrayOnCloseHint.
  ///
  /// In en, this message translates to:
  /// **'Closing the window keeps the sound playing; quit from the icon by the clock.'**
  String get desktopTrayOnCloseHint;

  /// No description provided for @desktopTrayOpen.
  ///
  /// In en, this message translates to:
  /// **'Open MeTube Ember'**
  String get desktopTrayOpen;

  /// No description provided for @desktopTrayQuit.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get desktopTrayQuit;

  /// No description provided for @desktopUiSize.
  ///
  /// In en, this message translates to:
  /// **'Interface size'**
  String get desktopUiSize;

  /// No description provided for @desktopUiSizeHint.
  ///
  /// In en, this message translates to:
  /// **'{bigger} and {smaller} change it from anywhere, and {reset} returns to 100%.'**
  String desktopUiSizeHint(String bigger, String smaller, String reset);

  /// No description provided for @desktopUiSizeTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Too large for this screen'**
  String get desktopUiSizeTooLarge;

  /// No description provided for @desktopUpdateInstall.
  ///
  /// In en, this message translates to:
  /// **'Install and restart'**
  String get desktopUpdateInstall;

  /// No description provided for @desktopUpdateRestartHint.
  ///
  /// In en, this message translates to:
  /// **'Ember closes, installs the update and opens again. Your settings and library stay as they are.'**
  String get desktopUpdateRestartHint;

  /// No description provided for @desktopViewCompact.
  ///
  /// In en, this message translates to:
  /// **'Compact'**
  String get desktopViewCompact;

  /// No description provided for @desktopViewTable.
  ///
  /// In en, this message translates to:
  /// **'Table'**
  String get desktopViewTable;

  /// No description provided for @desktopVolume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get desktopVolume;

  /// No description provided for @desktopVolumeLevel.
  ///
  /// In en, this message translates to:
  /// **'Volume {percent}%'**
  String desktopVolumeLevel(int percent);

  /// No description provided for @desktopWhatsNewAllFeatures.
  ///
  /// In en, this message translates to:
  /// **'Everything Ember can do'**
  String get desktopWhatsNewAllFeatures;

  /// No description provided for @desktopWidenSidebar.
  ///
  /// In en, this message translates to:
  /// **'Expand sidebar'**
  String get desktopWidenSidebar;

  /// No description provided for @desktopWindowClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get desktopWindowClose;

  /// No description provided for @desktopWindowMaximize.
  ///
  /// In en, this message translates to:
  /// **'Maximize'**
  String get desktopWindowMaximize;

  /// No description provided for @desktopWindowMinimize.
  ///
  /// In en, this message translates to:
  /// **'Minimize'**
  String get desktopWindowMinimize;

  /// No description provided for @desktopWindowRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore down'**
  String get desktopWindowRestore;

  /// No description provided for @desktopZoomChange.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get desktopZoomChange;

  /// No description provided for @desktopZoomLowered.
  ///
  /// In en, this message translates to:
  /// **'The interface is now {percent} so it fits this screen.'**
  String desktopZoomLowered(String percent);

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @developer.
  ///
  /// In en, this message translates to:
  /// **'Developer'**
  String get developer;

  /// No description provided for @developerName.
  ///
  /// In en, this message translates to:
  /// **'Yasir Sagheer'**
  String get developerName;

  /// No description provided for @diagnosticLogs.
  ///
  /// In en, this message translates to:
  /// **'Diagnostic logs'**
  String get diagnosticLogs;

  /// No description provided for @diagnosticLogsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'View, search, and share app logs (redacted)'**
  String get diagnosticLogsSubtitle;

  /// No description provided for @disclaimer.
  ///
  /// In en, this message translates to:
  /// **'Disclaimer'**
  String get disclaimer;

  /// No description provided for @disclaimerText.
  ///
  /// In en, this message translates to:
  /// **'This app is a client for MeTube server. The developer is not responsible for how users utilize this tool. Please respect copyright laws and terms of service of content platforms.'**
  String get disclaimerText;

  /// No description provided for @dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @downloadComplete.
  ///
  /// In en, this message translates to:
  /// **'Download complete'**
  String get downloadComplete;

  /// No description provided for @downloadCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get downloadCompleteTitle;

  /// No description provided for @downloadDate.
  ///
  /// In en, this message translates to:
  /// **'Download date'**
  String get downloadDate;

  /// No description provided for @downloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed'**
  String get downloadFailed;

  /// No description provided for @downloadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Download failed'**
  String get downloadFailedTitle;

  /// No description provided for @downloadNow.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get downloadNow;

  /// No description provided for @downloadStarted.
  ///
  /// In en, this message translates to:
  /// **'Download started…'**
  String get downloadStarted;

  /// No description provided for @downloadStartedQuality.
  ///
  /// In en, this message translates to:
  /// **'Download started · {quality}'**
  String downloadStartedQuality(Object quality);

  /// No description provided for @downloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading…'**
  String get downloading;

  /// No description provided for @downloadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Downloading'**
  String get downloadingTitle;

  /// No description provided for @editSubscription.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editSubscription;

  /// No description provided for @emptyFilteredMessage.
  ///
  /// In en, this message translates to:
  /// **'Clear a filter above to see your whole library.'**
  String get emptyFilteredMessage;

  /// No description provided for @emptyFilteredTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing matches these filters'**
  String get emptyFilteredTitle;

  /// No description provided for @emptyLibraryMessage.
  ///
  /// In en, this message translates to:
  /// **'Add a video link, or pull to refresh.'**
  String get emptyLibraryMessage;

  /// No description provided for @emptyOfflineMessage.
  ///
  /// In en, this message translates to:
  /// **'Choose “Make available offline” on a clip, and it plays here without the server.'**
  String get emptyOfflineMessage;

  /// No description provided for @emptyOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing saved on this phone yet'**
  String get emptyOfflineTitle;

  /// No description provided for @emptyPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Empty playlist'**
  String get emptyPlaylist;

  /// No description provided for @emptyPlaylistMessage.
  ///
  /// In en, this message translates to:
  /// **'Add videos from the library'**
  String get emptyPlaylistMessage;

  /// No description provided for @endpointUrl.
  ///
  /// In en, this message translates to:
  /// **'Endpoint URL'**
  String get endpointUrl;

  /// No description provided for @enterFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Fullscreen'**
  String get enterFullscreen;

  /// No description provided for @errAccessRejected.
  ///
  /// In en, this message translates to:
  /// **'Cloudflare refused the Client ID or the Client Secret'**
  String get errAccessRejected;

  /// No description provided for @errAuth.
  ///
  /// In en, this message translates to:
  /// **'Wrong username or password'**
  String get errAuth;

  /// No description provided for @errFileGone.
  ///
  /// In en, this message translates to:
  /// **'The file is no longer on the server. Try again to download it anew.'**
  String get errFileGone;

  /// No description provided for @errNetwork.
  ///
  /// In en, this message translates to:
  /// **'Cannot reach the server'**
  String get errNetwork;

  /// No description provided for @errNoApi.
  ///
  /// In en, this message translates to:
  /// **'The address responds but has no MeTube API'**
  String get errNoApi;

  /// No description provided for @errNotMeTube.
  ///
  /// In en, this message translates to:
  /// **'This address is not a MeTube server'**
  String get errNotMeTube;

  /// No description provided for @errPlatformBlocked.
  ///
  /// In en, this message translates to:
  /// **'The platform requires login. The server admin should refresh the cookies'**
  String get errPlatformBlocked;

  /// No description provided for @errPlatformBlockedCookies.
  ///
  /// In en, this message translates to:
  /// **'The platform requires login. Send it a cookies file from Settings → Cookies'**
  String get errPlatformBlockedCookies;

  /// No description provided for @errPollTimeout.
  ///
  /// In en, this message translates to:
  /// **'The server took too long. Try again.'**
  String get errPollTimeout;

  /// No description provided for @errServer.
  ///
  /// In en, this message translates to:
  /// **'Server error: {message}'**
  String errServer(Object message);

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Error: {message}'**
  String errorGeneric(Object message);

  /// No description provided for @every30Minutes.
  ///
  /// In en, this message translates to:
  /// **'Every 30 minutes'**
  String get every30Minutes;

  /// No description provided for @everyHours.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Every hour} other{Every {count} hours}}'**
  String everyHours(int count);

  /// No description provided for @exitFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Exit fullscreen'**
  String get exitFullscreen;

  /// No description provided for @exportShare.
  ///
  /// In en, this message translates to:
  /// **'Export & share'**
  String get exportShare;

  /// No description provided for @exportShareSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A dated copy to send or keep elsewhere'**
  String get exportShareSubtitle;

  /// No description provided for @externalNetworkDesc.
  ///
  /// In en, this message translates to:
  /// **'When the local URL can\'t be reached, the app connects through the first reachable URL below, from top to bottom.'**
  String get externalNetworkDesc;

  /// No description provided for @externalNetworkSection.
  ///
  /// In en, this message translates to:
  /// **'External network'**
  String get externalNetworkSection;

  /// No description provided for @externalPlayerShort.
  ///
  /// In en, this message translates to:
  /// **'Another player'**
  String get externalPlayerShort;

  /// No description provided for @failed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get failed;

  /// No description provided for @failedToLoadPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Failed to load playlist'**
  String get failedToLoadPlaylist;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @file.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get file;

  /// No description provided for @fileName.
  ///
  /// In en, this message translates to:
  /// **'File name'**
  String get fileName;

  /// No description provided for @fileSize.
  ///
  /// In en, this message translates to:
  /// **'File size'**
  String get fileSize;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filterAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get filterAudio;

  /// No description provided for @filterOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get filterOffline;

  /// No description provided for @filterServer.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get filterServer;

  /// No description provided for @filterVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get filterVideo;

  /// No description provided for @filtersOn.
  ///
  /// In en, this message translates to:
  /// **'Filters on'**
  String get filtersOn;

  /// No description provided for @folder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get folder;

  /// No description provided for @foldersDisabled.
  ///
  /// In en, this message translates to:
  /// **'This server does not allow folders: CUSTOM_DIRS is off in its settings.'**
  String get foldersDisabled;

  /// No description provided for @foldersHelp.
  ///
  /// In en, this message translates to:
  /// **'A folder is made on the server, inside its downloads, and the clip is saved straight into it, where the network share and any other app see it. Leave it at \"No folder\" and nothing changes. For folders to work the server needs two things: CUSTOM_DIRS on, which is MeTube\'s default, and no outtmpl in YTDL_OPTIONS, which would save every file at the top whatever folder is chosen. To name files your way, use OUTPUT_TEMPLATE instead. The setup guide shows the lines.'**
  String get foldersHelp;

  /// No description provided for @foldersIgnored.
  ///
  /// In en, this message translates to:
  /// **'This server saves every file at the top of the downloads, whatever folder is chosen: its YTDL_OPTIONS has an outtmpl. The setup guide says how to move it to OUTPUT_TEMPLATE.'**
  String get foldersIgnored;

  /// No description provided for @follow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get follow;

  /// No description provided for @followChannel.
  ///
  /// In en, this message translates to:
  /// **'Follow a channel'**
  String get followChannel;

  /// No description provided for @followingChannel.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get followingChannel;

  /// No description provided for @format.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get format;

  /// No description provided for @framesPerSecond.
  ///
  /// In en, this message translates to:
  /// **'{count} fps'**
  String framesPerSecond(int count);

  /// No description provided for @hearAction.
  ///
  /// In en, this message translates to:
  /// **'Translate'**
  String get hearAction;

  /// No description provided for @hearAiOffSaidOnly.
  ///
  /// In en, this message translates to:
  /// **'All AI is stopped: your phone writes down what is said, and nothing is sent for translation.'**
  String get hearAiOffSaidOnly;

  /// No description provided for @hearBody.
  ///
  /// In en, this message translates to:
  /// **'This clip has no text. Gemini listens to it, writes down what is said, then translates it, and the translation shows on the video.'**
  String get hearBody;

  /// No description provided for @hearBusyBody.
  ///
  /// In en, this message translates to:
  /// **'Many people are asking Gemini at this moment, and its other models were tried too. Try again in a few minutes.'**
  String get hearBusyBody;

  /// No description provided for @hearBusyTitle.
  ///
  /// In en, this message translates to:
  /// **'Gemini is busy right now'**
  String get hearBusyTitle;

  /// No description provided for @hearByGeminiHint.
  ///
  /// In en, this message translates to:
  /// **'Every language · the clip’s sound goes to Google'**
  String get hearByGeminiHint;

  /// No description provided for @hearByPhone.
  ///
  /// In en, this message translates to:
  /// **'This phone'**
  String get hearByPhone;

  /// No description provided for @hearByPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'English only · the sound stays on the phone'**
  String get hearByPhoneHint;

  /// No description provided for @hearChangeKey.
  ///
  /// In en, this message translates to:
  /// **'Change the key'**
  String get hearChangeKey;

  /// No description provided for @hearCost.
  ///
  /// In en, this message translates to:
  /// **'Free within your key’s daily limit'**
  String get hearCost;

  /// No description provided for @hearDailyBody.
  ///
  /// In en, this message translates to:
  /// **'The button works again tomorrow on its own. Or add a paid key from Google for more.'**
  String get hearDailyBody;

  /// No description provided for @hearDailyTitle.
  ///
  /// In en, this message translates to:
  /// **'The free key reached today’s limit'**
  String get hearDailyTitle;

  /// No description provided for @hearDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete the text and translation'**
  String get hearDelete;

  /// No description provided for @hearDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The text and its translation are deleted from this phone and the sync folder, and the “Translate” button comes back.'**
  String get hearDeleteBody;

  /// No description provided for @hearDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete what Gemini wrote for this clip?'**
  String get hearDeleteTitle;

  /// No description provided for @hearDone.
  ///
  /// In en, this message translates to:
  /// **'Clip translated · the translation is on screen'**
  String get hearDone;

  /// No description provided for @hearDoneSaid.
  ///
  /// In en, this message translates to:
  /// **'What is said is written down · it is on screen'**
  String get hearDoneSaid;

  /// No description provided for @hearFormat.
  ///
  /// In en, this message translates to:
  /// **'Gemini does not read this kind of file. Transcribe it in Ember on the computer.'**
  String get hearFormat;

  /// No description provided for @hearFreeKeyNote.
  ///
  /// In en, this message translates to:
  /// **'With a free key, Google uses what it receives to improve its models.'**
  String get hearFreeKeyNote;

  /// No description provided for @hearGo.
  ///
  /// In en, this message translates to:
  /// **'Listen and translate'**
  String get hearGo;

  /// No description provided for @hearGroup.
  ///
  /// In en, this message translates to:
  /// **'Clips with no text'**
  String get hearGroup;

  /// No description provided for @hearHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get hearHide;

  /// No description provided for @hearInto.
  ///
  /// In en, this message translates to:
  /// **'Into'**
  String get hearInto;

  /// No description provided for @hearKeyNeeded.
  ///
  /// In en, this message translates to:
  /// **'This needs a Gemini key, which Google gives for free.'**
  String get hearKeyNeeded;

  /// No description provided for @hearKeyNote.
  ///
  /// In en, this message translates to:
  /// **'Kept in the phone’s encrypted store · separate from the summary provider'**
  String get hearKeyNote;

  /// No description provided for @hearKeyOpen.
  ///
  /// In en, this message translates to:
  /// **'Open Google AI Studio'**
  String get hearKeyOpen;

  /// No description provided for @hearKeyRejected.
  ///
  /// In en, this message translates to:
  /// **'Google refused the key. It may have been deleted; add a new one.'**
  String get hearKeyRejected;

  /// No description provided for @hearKeySave.
  ///
  /// In en, this message translates to:
  /// **'Save the key and continue'**
  String get hearKeySave;

  /// No description provided for @hearKeyStep1.
  ///
  /// In en, this message translates to:
  /// **'Open Google AI Studio and sign in with your Google account.'**
  String get hearKeyStep1;

  /// No description provided for @hearKeyStep2.
  ///
  /// In en, this message translates to:
  /// **'Tap “Create API key” and copy it.'**
  String get hearKeyStep2;

  /// No description provided for @hearKeyStep3.
  ///
  /// In en, this message translates to:
  /// **'Paste it here.'**
  String get hearKeyStep3;

  /// No description provided for @hearMenu.
  ///
  /// In en, this message translates to:
  /// **'Translate this clip'**
  String get hearMenu;

  /// No description provided for @hearNeedsTranscripts.
  ///
  /// In en, this message translates to:
  /// **'Works while “Search inside clips” is on.'**
  String get hearNeedsTranscripts;

  /// No description provided for @hearPhone.
  ///
  /// In en, this message translates to:
  /// **'Hear on this phone'**
  String get hearPhone;

  /// No description provided for @hearPhoneAudio.
  ///
  /// In en, this message translates to:
  /// **'The phone could not read this clip’s sound.'**
  String get hearPhoneAudio;

  /// No description provided for @hearPhoneBody.
  ///
  /// In en, this message translates to:
  /// **'This clip has no text. Your phone hears it and writes down what was said, then it is translated and shown on the video.'**
  String get hearPhoneBody;

  /// No description provided for @hearPhoneBusy.
  ///
  /// In en, this message translates to:
  /// **'The phone is hearing another clip now. Try again when it ends.'**
  String get hearPhoneBusy;

  /// No description provided for @hearPhoneCost.
  ///
  /// In en, this message translates to:
  /// **'Hearing is free, on your phone'**
  String get hearPhoneCost;

  /// No description provided for @hearPhoneEngine.
  ///
  /// In en, this message translates to:
  /// **'Hearing does not run on this phone.'**
  String get hearPhoneEngine;

  /// No description provided for @hearPhoneFetchFailed.
  ///
  /// In en, this message translates to:
  /// **'The download did not finish. Try again.'**
  String get hearPhoneFetchFailed;

  /// No description provided for @hearPhoneFetching.
  ///
  /// In en, this message translates to:
  /// **'Downloading the model… {percent}'**
  String hearPhoneFetching(String percent);

  /// No description provided for @hearPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'English clips, whose sound never leaves the phone · downloads {size} when turned on'**
  String hearPhoneHint(String size);

  /// No description provided for @hearPhoneModelGone.
  ///
  /// In en, this message translates to:
  /// **'The hearing model is not on the phone. Turn on “Hear on this phone” again in the AI settings.'**
  String get hearPhoneModelGone;

  /// No description provided for @hearPhoneNoTranslator.
  ///
  /// In en, this message translates to:
  /// **'No provider is set up to translate, so only what was said is written.'**
  String get hearPhoneNoTranslator;

  /// No description provided for @hearPhoneOffBody.
  ///
  /// In en, this message translates to:
  /// **'The model is deleted from the phone ({size}). Turning this on again downloads it again.'**
  String hearPhoneOffBody(String size);

  /// No description provided for @hearPhoneOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete the hearing model?'**
  String get hearPhoneOffTitle;

  /// No description provided for @hearPhonePulled.
  ///
  /// In en, this message translates to:
  /// **'The clip is downloaded from the server{download} first.'**
  String hearPhonePulled(String download);

  /// No description provided for @hearPhoneReady.
  ///
  /// In en, this message translates to:
  /// **'Ready · {size} on the phone'**
  String hearPhoneReady(String size);

  /// No description provided for @hearPhoneSends.
  ///
  /// In en, this message translates to:
  /// **'Your phone hears it itself, and the sound never leaves it. It understands English only.'**
  String get hearPhoneSends;

  /// No description provided for @hearPhoneTime.
  ///
  /// In en, this message translates to:
  /// **'{minutes, plural, =1{About a minute on this phone.} other{About {minutes} minutes on this phone.}}'**
  String hearPhoneTime(int minutes);

  /// No description provided for @hearPhoneTranslates.
  ///
  /// In en, this message translates to:
  /// **'The written lines go to {provider} to be translated.'**
  String hearPhoneTranslates(String provider);

  /// No description provided for @hearPrivacy.
  ///
  /// In en, this message translates to:
  /// **'With Gemini, the clip’s sound is sent to Google, and with a free key Google uses what it receives to improve its models. Nothing is sent with “Local only”, or from a private folder.'**
  String get hearPrivacy;

  /// No description provided for @hearPrivacyPhone.
  ///
  /// In en, this message translates to:
  /// **'Heard on this phone, the sound stays on it, and only the written lines go to the translation provider.'**
  String get hearPrivacyPhone;

  /// No description provided for @hearPrivateSaidOnly.
  ///
  /// In en, this message translates to:
  /// **'This clip is in a private folder or has a private tag: your phone writes down what is said, and no line is sent to the translation provider.'**
  String get hearPrivateSaidOnly;

  /// No description provided for @hearSaidOnly.
  ///
  /// In en, this message translates to:
  /// **'What was said is written, but not translated: {why}'**
  String hearSaidOnly(String why);

  /// No description provided for @hearSaidOnlyGo.
  ///
  /// In en, this message translates to:
  /// **'Hear it, no translation'**
  String get hearSaidOnlyGo;

  /// No description provided for @hearSends.
  ///
  /// In en, this message translates to:
  /// **'Only the clip’s sound{size} is sent to Google Gemini.'**
  String hearSends(String size);

  /// No description provided for @hearSendsPulled.
  ///
  /// In en, this message translates to:
  /// **'The clip is pulled from the server{download}, then only its sound{size} is sent to Google Gemini.'**
  String hearSendsPulled(String download, String size);

  /// No description provided for @hearSilentBody.
  ///
  /// In en, this message translates to:
  /// **'Music or silence, so there is nothing to translate. If it has writing on screen, its summary is made from that in Ember.'**
  String get hearSilentBody;

  /// No description provided for @hearSilentTitle.
  ///
  /// In en, this message translates to:
  /// **'No speech was heard in this clip'**
  String get hearSilentTitle;

  /// No description provided for @hearSourceSaid.
  ///
  /// In en, this message translates to:
  /// **'Heard by {model} · {day}'**
  String hearSourceSaid(String model, String day);

  /// No description provided for @hearSourceTranslated.
  ///
  /// In en, this message translates to:
  /// **'Heard and translated by {model} · {day}'**
  String hearSourceTranslated(String model, String day);

  /// No description provided for @hearSwitch.
  ///
  /// In en, this message translates to:
  /// **'Hear and translate'**
  String get hearSwitch;

  /// No description provided for @hearSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'A “Translate” button on every clip with no text'**
  String get hearSwitchHint;

  /// No description provided for @hearTooLargeBody.
  ///
  /// In en, this message translates to:
  /// **'The limit is about {limit} minutes. Transcribe it in Ember on the computer; its text then reaches here through sync.'**
  String hearTooLargeBody(int limit);

  /// No description provided for @hearTooLargeTitle.
  ///
  /// In en, this message translates to:
  /// **'The clip is too long for the phone'**
  String get hearTooLargeTitle;

  /// No description provided for @hearUnreachableBody.
  ///
  /// In en, this message translates to:
  /// **'There is no internet connection. Nothing was counted against today’s limit.'**
  String get hearUnreachableBody;

  /// No description provided for @hearUnreachableTitle.
  ///
  /// In en, this message translates to:
  /// **'Gemini could not be reached'**
  String get hearUnreachableTitle;

  /// No description provided for @hearWho.
  ///
  /// In en, this message translates to:
  /// **'Who listens'**
  String get hearWho;

  /// No description provided for @hearWhoNone.
  ///
  /// In en, this message translates to:
  /// **'Add a Gemini key'**
  String get hearWhoNone;

  /// No description provided for @hearWhoReady.
  ///
  /// In en, this message translates to:
  /// **'Gemini · ready'**
  String get hearWhoReady;

  /// No description provided for @hearWhoShared.
  ///
  /// In en, this message translates to:
  /// **'Gemini · the provider’s key'**
  String get hearWhoShared;

  /// No description provided for @helpAboutField.
  ///
  /// In en, this message translates to:
  /// **'About this field'**
  String get helpAboutField;

  /// No description provided for @inPlaylists.
  ///
  /// In en, this message translates to:
  /// **'In playlists'**
  String get inPlaylists;

  /// No description provided for @invalidUrl.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid link'**
  String get invalidUrl;

  /// No description provided for @itemOptions.
  ///
  /// In en, this message translates to:
  /// **'Item options'**
  String get itemOptions;

  /// No description provided for @itemUnavailable.
  ///
  /// In en, this message translates to:
  /// **'No longer available'**
  String get itemUnavailable;

  /// No description provided for @jumpToNewest.
  ///
  /// In en, this message translates to:
  /// **'Go to the newest'**
  String get jumpToNewest;

  /// No description provided for @knownVideos.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing known yet} =1{1 video known} other{{count} videos known}}'**
  String knownVideos(int count);

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get languageSystem;

  /// No description provided for @languageSystemHint.
  ///
  /// In en, this message translates to:
  /// **'Follows your phone\'s language'**
  String get languageSystemHint;

  /// No description provided for @lastBackup.
  ///
  /// In en, this message translates to:
  /// **'Last backup {when}'**
  String lastBackup(String when);

  /// No description provided for @lastCheckedAt.
  ///
  /// In en, this message translates to:
  /// **'Last checked {when}'**
  String lastCheckedAt(String when);

  /// No description provided for @latestAdditions.
  ///
  /// In en, this message translates to:
  /// **'Latest additions'**
  String get latestAdditions;

  /// No description provided for @licensedUnder.
  ///
  /// In en, this message translates to:
  /// **'Licensed under GPL-3.0'**
  String get licensedUnder;

  /// No description provided for @licenses.
  ///
  /// In en, this message translates to:
  /// **'Open-source licenses'**
  String get licenses;

  /// No description provided for @listSeparator.
  ///
  /// In en, this message translates to:
  /// **', '**
  String get listSeparator;

  /// No description provided for @listenInBackground.
  ///
  /// In en, this message translates to:
  /// **'Listen in the background'**
  String get listenInBackground;

  /// No description provided for @localCopyRemoved.
  ///
  /// In en, this message translates to:
  /// **'Local copy removed'**
  String get localCopyRemoved;

  /// No description provided for @localNetworkDesc.
  ///
  /// In en, this message translates to:
  /// **'The app connects to the server through this URL when it can be reached.'**
  String get localNetworkDesc;

  /// No description provided for @localNetworkSection.
  ///
  /// In en, this message translates to:
  /// **'Local network'**
  String get localNetworkSection;

  /// No description provided for @localUrlLabel.
  ///
  /// In en, this message translates to:
  /// **'Local server URL'**
  String get localUrlLabel;

  /// No description provided for @lockTouch.
  ///
  /// In en, this message translates to:
  /// **'Lock touch'**
  String get lockTouch;

  /// No description provided for @logsEmpty.
  ///
  /// In en, this message translates to:
  /// **'The log is empty'**
  String get logsEmpty;

  /// No description provided for @logsSanitizedNote.
  ///
  /// In en, this message translates to:
  /// **'Links, addresses and credentials are stripped before sharing'**
  String get logsSanitizedNote;

  /// No description provided for @madeOffline.
  ///
  /// In en, this message translates to:
  /// **'Saved for offline'**
  String get madeOffline;

  /// No description provided for @makeOffline.
  ///
  /// In en, this message translates to:
  /// **'Make available offline'**
  String get makeOffline;

  /// No description provided for @manageTags.
  ///
  /// In en, this message translates to:
  /// **'Manage tags'**
  String get manageTags;

  /// No description provided for @mediaAccessBlockedMessage.
  ///
  /// In en, this message translates to:
  /// **'Android will not ask again. Turn on photos and videos for this app in the system settings, then come back.'**
  String get mediaAccessBlockedMessage;

  /// No description provided for @mediaAccessGrant.
  ///
  /// In en, this message translates to:
  /// **'Allow'**
  String get mediaAccessGrant;

  /// No description provided for @mediaAccessMessage.
  ///
  /// In en, this message translates to:
  /// **'Your downloads are kept in the phone\'s Download folder, and Android needs your permission before the app can list them.'**
  String get mediaAccessMessage;

  /// No description provided for @mediaAccessOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get mediaAccessOpenSettings;

  /// No description provided for @mediaAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow access to your media'**
  String get mediaAccessTitle;

  /// No description provided for @mediaDeleteRefused.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Not deleted: Android asks your permission to delete this file, in its own window, and it was not given.} other{{count} not deleted: Android asks your permission to delete these files, in its own window, and it was not given.}}'**
  String mediaDeleteRefused(int count);

  /// No description provided for @metubeCredit.
  ///
  /// In en, this message translates to:
  /// **'The self-hosted server this app is a client for'**
  String get metubeCredit;

  /// No description provided for @mobileDiscover.
  ///
  /// In en, this message translates to:
  /// **'Discover MeTube Super'**
  String get mobileDiscover;

  /// No description provided for @mobileDiscoverAiKey.
  ///
  /// In en, this message translates to:
  /// **'The lines above work with a key from a provider you choose. Two minutes to set up.'**
  String get mobileDiscoverAiKey;

  /// No description provided for @mobileDiscoverBatchLine.
  ///
  /// In en, this message translates to:
  /// **'Paste a playlist\'s link and pick what you want from it.'**
  String get mobileDiscoverBatchLine;

  /// No description provided for @mobileDiscoverHearLine.
  ///
  /// In en, this message translates to:
  /// **'The Translate button on a clip with no text writes what was said and translates it: on the phone itself for English, or with a Gemini key for every language.'**
  String get mobileDiscoverHearLine;

  /// No description provided for @mobileDiscoverHint.
  ///
  /// In en, this message translates to:
  /// **'Everything the app can do, a line each.'**
  String get mobileDiscoverHint;

  /// No description provided for @mobileDiscoverNetworksLine.
  ///
  /// In en, this message translates to:
  /// **'One address at home and another outside it; the app switches between them by itself.'**
  String get mobileDiscoverNetworksLine;

  /// No description provided for @mobileDiscoverOfflineLine.
  ///
  /// In en, this message translates to:
  /// **'Keep a copy of any clip on the phone to play it with no network.'**
  String get mobileDiscoverOfflineLine;

  /// No description provided for @mobileDiscoverPipLine.
  ///
  /// In en, this message translates to:
  /// **'The video stays in a small window when you leave the app.'**
  String get mobileDiscoverPipLine;

  /// No description provided for @mobileDiscoverQuickLine.
  ///
  /// In en, this message translates to:
  /// **'The download starts as soon as you share, at your chosen quality, with no sheet of options.'**
  String get mobileDiscoverQuickLine;

  /// No description provided for @mobileDiscoverReading.
  ///
  /// In en, this message translates to:
  /// **'Read the transcript'**
  String get mobileDiscoverReading;

  /// No description provided for @mobileDiscoverReadingLine.
  ///
  /// In en, this message translates to:
  /// **'The transcript as an article: tap a sentence to hear it from there.'**
  String get mobileDiscoverReadingLine;

  /// No description provided for @mobileDiscoverReels.
  ///
  /// In en, this message translates to:
  /// **'Shorts'**
  String get mobileDiscoverReels;

  /// No description provided for @mobileDiscoverReelsLine.
  ///
  /// In en, this message translates to:
  /// **'Short clips full screen, one swipe up to the next.'**
  String get mobileDiscoverReelsLine;

  /// No description provided for @mobileDiscoverSearchLine.
  ///
  /// In en, this message translates to:
  /// **'Searches what was said in the clips, not their titles alone.'**
  String get mobileDiscoverSearchLine;

  /// No description provided for @mobileDiscoverShare.
  ///
  /// In en, this message translates to:
  /// **'Share to MeTube'**
  String get mobileDiscoverShare;

  /// No description provided for @mobileDiscoverShareLine.
  ///
  /// In en, this message translates to:
  /// **'From YouTube or any app: Share, then MeTube Super, and the download starts.'**
  String get mobileDiscoverShareLine;

  /// No description provided for @mobileDiscoverSubscriptionsLine.
  ///
  /// In en, this message translates to:
  /// **'Follow a channel or a playlist, and its new clips arrive by themselves, with a notice.'**
  String get mobileDiscoverSubscriptionsLine;

  /// No description provided for @mobileDiscoverSubtitlesLine.
  ///
  /// In en, this message translates to:
  /// **'The platform\'s subtitles over the video, in your language when it has them.'**
  String get mobileDiscoverSubtitlesLine;

  /// No description provided for @mobileDiscoverSyncLine.
  ///
  /// In en, this message translates to:
  /// **'Tags, lists and resume points, shared with MeTube Ember through a folder you choose.'**
  String get mobileDiscoverSyncLine;

  /// No description provided for @mobileDiscoverTagsLine.
  ///
  /// In en, this message translates to:
  /// **'Sort clips with your own tags, and open the library filtered by any of them.'**
  String get mobileDiscoverTagsLine;

  /// No description provided for @modeAutoNext.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get modeAutoNext;

  /// No description provided for @modeRepeatAll.
  ///
  /// In en, this message translates to:
  /// **'Repeat all'**
  String get modeRepeatAll;

  /// No description provided for @modeRepeatOne.
  ///
  /// In en, this message translates to:
  /// **'Repeat one'**
  String get modeRepeatOne;

  /// No description provided for @modeStopAtEnd.
  ///
  /// In en, this message translates to:
  /// **'Stop at end'**
  String get modeStopAtEnd;

  /// No description provided for @moreChips.
  ///
  /// In en, this message translates to:
  /// **'More · {count}'**
  String moreChips(int count);

  /// No description provided for @navLibrary.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get navLibrary;

  /// No description provided for @navMyDownloads.
  ///
  /// In en, this message translates to:
  /// **'My downloads'**
  String get navMyDownloads;

  /// No description provided for @navPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get navPlaylists;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @needsAttention.
  ///
  /// In en, this message translates to:
  /// **'Needs your attention'**
  String get needsAttention;

  /// No description provided for @networkSettings.
  ///
  /// In en, this message translates to:
  /// **'Networks'**
  String get networkSettings;

  /// No description provided for @networkSettingsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Auto-switch between local and external server URLs'**
  String get networkSettingsSubtitle;

  /// No description provided for @neverChecked.
  ///
  /// In en, this message translates to:
  /// **'Not checked yet'**
  String get neverChecked;

  /// No description provided for @newFolder.
  ///
  /// In en, this message translates to:
  /// **'New folder…'**
  String get newFolder;

  /// No description provided for @newFolderHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Ai/Lessons'**
  String get newFolderHint;

  /// No description provided for @newFromSubscriptions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 new from a channel you follow} other{{count} new from the channels you follow}}'**
  String newFromSubscriptions(int count);

  /// No description provided for @newPlaylistAction.
  ///
  /// In en, this message translates to:
  /// **'New playlist'**
  String get newPlaylistAction;

  /// No description provided for @newTagHint.
  ///
  /// In en, this message translates to:
  /// **'New tag'**
  String get newTagHint;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @noBackupsYet.
  ///
  /// In en, this message translates to:
  /// **'No backups yet'**
  String get noBackupsYet;

  /// No description provided for @noDownloads.
  ///
  /// In en, this message translates to:
  /// **'No downloads'**
  String get noDownloads;

  /// No description provided for @noDownloadsMessage.
  ///
  /// In en, this message translates to:
  /// **'Downloaded videos will appear here.\nShare a video link or use the Add URL button.'**
  String get noDownloadsMessage;

  /// No description provided for @noExternalPlayer.
  ///
  /// In en, this message translates to:
  /// **'No external player on this device'**
  String get noExternalPlayer;

  /// No description provided for @noFolder.
  ///
  /// In en, this message translates to:
  /// **'No folder'**
  String get noFolder;

  /// No description provided for @noFolderHint.
  ///
  /// In en, this message translates to:
  /// **'At the top of the downloads'**
  String get noFolderHint;

  /// No description provided for @noLogsFound.
  ///
  /// In en, this message translates to:
  /// **'No logs found'**
  String get noLogsFound;

  /// No description provided for @noPlayableSource.
  ///
  /// In en, this message translates to:
  /// **'This item has no playable source'**
  String get noPlayableSource;

  /// No description provided for @noPlaylistsMessage.
  ///
  /// In en, this message translates to:
  /// **'Create a playlist to organize your videos'**
  String get noPlaylistsMessage;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get noResults;

  /// No description provided for @noResultsMessage.
  ///
  /// In en, this message translates to:
  /// **'No items match your search.'**
  String get noResultsMessage;

  /// No description provided for @noServerMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter your MeTube server address in Settings to start downloading'**
  String get noServerMessage;

  /// No description provided for @noServerTitle.
  ///
  /// In en, this message translates to:
  /// **'No server yet'**
  String get noServerTitle;

  /// No description provided for @noTagsYet.
  ///
  /// In en, this message translates to:
  /// **'No tags yet. Create one below.'**
  String get noTagsYet;

  /// No description provided for @noVideosFound.
  ///
  /// In en, this message translates to:
  /// **'Your library is empty'**
  String get noVideosFound;

  /// No description provided for @noWarranty.
  ///
  /// In en, this message translates to:
  /// **'Provided as is, without any warranty.'**
  String get noWarranty;

  /// No description provided for @notAffiliated.
  ///
  /// In en, this message translates to:
  /// **'Unofficial client, not affiliated with the MeTube project or yt-dlp, and not endorsed by them.'**
  String get notAffiliated;

  /// No description provided for @notEnoughSpace.
  ///
  /// In en, this message translates to:
  /// **'Not enough room on the phone: needs {needed}, {free} free'**
  String notEnoughSpace(String needed, String free);

  /// No description provided for @nothingHereYet.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get nothingHereYet;

  /// No description provided for @notifyArrivals.
  ///
  /// In en, this message translates to:
  /// **'Tell me what arrives by itself'**
  String get notifyArrivals;

  /// No description provided for @notifyArrivalsDesc.
  ///
  /// In en, this message translates to:
  /// **'One notice when a followed channel\'s new videos land on the server. It appears when you open the app, return to it, or refresh the library, not while the app is in the background.'**
  String get notifyArrivalsDesc;

  /// No description provided for @nowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Now playing'**
  String get nowPlaying;

  /// No description provided for @nowPlayingCollapse.
  ///
  /// In en, this message translates to:
  /// **'Fold the player panel'**
  String get nowPlayingCollapse;

  /// No description provided for @nowPlayingExpand.
  ///
  /// In en, this message translates to:
  /// **'Show the player panel'**
  String get nowPlayingExpand;

  /// No description provided for @offlineSmartList.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get offlineSmartList;

  /// No description provided for @ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get ok;

  /// No description provided for @onServerPhase.
  ///
  /// In en, this message translates to:
  /// **'On the server'**
  String get onServerPhase;

  /// No description provided for @onServerProgress.
  ///
  /// In en, this message translates to:
  /// **'On the server · {percent}%'**
  String onServerProgress(Object percent);

  /// No description provided for @onlyNewVideos.
  ///
  /// In en, this message translates to:
  /// **'Only what appears from now on is downloaded. The videos already on the channel are left where they are.'**
  String get onlyNewVideos;

  /// No description provided for @openChannel.
  ///
  /// In en, this message translates to:
  /// **'Open channel'**
  String get openChannel;

  /// No description provided for @openInExternalPlayer.
  ///
  /// In en, this message translates to:
  /// **'Open in another player'**
  String get openInExternalPlayer;

  /// No description provided for @openOriginalLink.
  ///
  /// In en, this message translates to:
  /// **'Open original link'**
  String get openOriginalLink;

  /// No description provided for @ownFolder.
  ///
  /// In en, this message translates to:
  /// **'Save in its own folder'**
  String get ownFolder;

  /// No description provided for @ownFolderNote.
  ///
  /// In en, this message translates to:
  /// **'A folder in the server\'s downloads, which the network share and other apps see too. Only what arrives from now on goes there; what is already downloaded stays where it is.'**
  String get ownFolderNote;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get password;

  /// No description provided for @pasteUrlHint.
  ///
  /// In en, this message translates to:
  /// **'Paste the link here…'**
  String get pasteUrlHint;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @pauseSubscription.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pauseSubscription;

  /// No description provided for @percentValue.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String percentValue(Object percent);

  /// No description provided for @phoneCopiesSection.
  ///
  /// In en, this message translates to:
  /// **'To this phone'**
  String get phoneCopiesSection;

  /// No description provided for @pickAnotherFile.
  ///
  /// In en, this message translates to:
  /// **'From another file…'**
  String get pickAnotherFile;

  /// No description provided for @pickAnotherFileSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A backup from another phone or an older version'**
  String get pickAnotherFileSubtitle;

  /// No description provided for @pictureInPicture.
  ///
  /// In en, this message translates to:
  /// **'Picture in picture'**
  String get pictureInPicture;

  /// No description provided for @pictureInPictureHelp.
  ///
  /// In en, this message translates to:
  /// **'When you leave the app while a video plays, it stays in a corner of the screen'**
  String get pictureInPictureHelp;

  /// No description provided for @pinPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Pin to top'**
  String get pinPlaylist;

  /// No description provided for @platform.
  ///
  /// In en, this message translates to:
  /// **'Platform'**
  String get platform;

  /// No description provided for @platformCount.
  ///
  /// In en, this message translates to:
  /// **'{name} · {count}'**
  String platformCount(Object name, int count);

  /// No description provided for @platformOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get platformOther;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @playAll.
  ///
  /// In en, this message translates to:
  /// **'Play all'**
  String get playAll;

  /// No description provided for @playModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Mode'**
  String get playModeLabel;

  /// No description provided for @playbackSpeed.
  ///
  /// In en, this message translates to:
  /// **'Playback speed'**
  String get playbackSpeed;

  /// No description provided for @playerError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t play this file'**
  String get playerError;

  /// No description provided for @playingFromDevice.
  ///
  /// In en, this message translates to:
  /// **'Playing from your device'**
  String get playingFromDevice;

  /// No description provided for @playlist.
  ///
  /// In en, this message translates to:
  /// **'Playlist'**
  String get playlist;

  /// No description provided for @playlistAddClips.
  ///
  /// In en, this message translates to:
  /// **'Add clips'**
  String get playlistAddClips;

  /// No description provided for @playlistAddClipsTo.
  ///
  /// In en, this message translates to:
  /// **'Add to {name}'**
  String playlistAddClipsTo(String name);

  /// No description provided for @playlistAddCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Add clips} =1{Add 1 clip} other{Add {count} clips}}'**
  String playlistAddCount(int count);

  /// No description provided for @playlistAddEmptyLibrary.
  ///
  /// In en, this message translates to:
  /// **'Clips you download appear here to choose from.'**
  String get playlistAddEmptyLibrary;

  /// No description provided for @playlistCreated.
  ///
  /// In en, this message translates to:
  /// **'Playlist created'**
  String get playlistCreated;

  /// No description provided for @playlistDeleted.
  ///
  /// In en, this message translates to:
  /// **'Playlist deleted'**
  String get playlistDeleted;

  /// No description provided for @playlistDetails.
  ///
  /// In en, this message translates to:
  /// **'Playlist details'**
  String get playlistDetails;

  /// No description provided for @playlistEditHint.
  ///
  /// In en, this message translates to:
  /// **'Long-press a clip to move it. Swipe it aside to remove it.'**
  String get playlistEditHint;

  /// No description provided for @playlistName.
  ///
  /// In en, this message translates to:
  /// **'Playlist name'**
  String get playlistName;

  /// No description provided for @playlistNameHint.
  ///
  /// In en, this message translates to:
  /// **'My playlist'**
  String get playlistNameHint;

  /// No description provided for @playlistOf.
  ///
  /// In en, this message translates to:
  /// **'{current} / {total}'**
  String playlistOf(int current, int total);

  /// No description provided for @playlists.
  ///
  /// In en, this message translates to:
  /// **'Playlists'**
  String get playlists;

  /// No description provided for @preferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get preferences;

  /// No description provided for @previous.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get previous;

  /// No description provided for @processingHearFailed.
  ///
  /// In en, this message translates to:
  /// **'Listening stopped · {reason}'**
  String processingHearFailed(String reason);

  /// No description provided for @processingHeard.
  ///
  /// In en, this message translates to:
  /// **'Heard'**
  String get processingHeard;

  /// No description provided for @processingHearing.
  ///
  /// In en, this message translates to:
  /// **'Listening on this phone'**
  String get processingHearing;

  /// No description provided for @processingOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get processingOpen;

  /// No description provided for @processingSection.
  ///
  /// In en, this message translates to:
  /// **'Processing'**
  String get processingSection;

  /// No description provided for @processingSummarised.
  ///
  /// In en, this message translates to:
  /// **'Summarised'**
  String get processingSummarised;

  /// No description provided for @processingSummarising.
  ///
  /// In en, this message translates to:
  /// **'Summarising'**
  String get processingSummarising;

  /// No description provided for @processingSummarisingPart.
  ///
  /// In en, this message translates to:
  /// **'Summarising · part {step} of {steps}'**
  String processingSummarisingPart(int step, int steps);

  /// No description provided for @processingSummaryFailed.
  ///
  /// In en, this message translates to:
  /// **'Summary stopped · {reason}'**
  String processingSummaryFailed(String reason);

  /// No description provided for @processingTagged.
  ///
  /// In en, this message translates to:
  /// **'Tags suggested'**
  String get processingTagged;

  /// No description provided for @processingTagging.
  ///
  /// In en, this message translates to:
  /// **'Suggesting tags'**
  String get processingTagging;

  /// No description provided for @processingTagsFailed.
  ///
  /// In en, this message translates to:
  /// **'Tags stopped · {reason}'**
  String processingTagsFailed(String reason);

  /// No description provided for @processingTranslateFailed.
  ///
  /// In en, this message translates to:
  /// **'Translation stopped · {reason}'**
  String processingTranslateFailed(String reason);

  /// No description provided for @processingTranslated.
  ///
  /// In en, this message translates to:
  /// **'Translated'**
  String get processingTranslated;

  /// No description provided for @processingTranslating.
  ///
  /// In en, this message translates to:
  /// **'Translating into {language} · {done} of {total}'**
  String processingTranslating(String language, int done, int total);

  /// No description provided for @processingTranslatingStart.
  ///
  /// In en, this message translates to:
  /// **'Translating into {language}'**
  String processingTranslatingStart(String language);

  /// No description provided for @processingWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting its turn'**
  String get processingWaiting;

  /// No description provided for @pullingToDevice.
  ///
  /// In en, this message translates to:
  /// **'Saving to device…'**
  String get pullingToDevice;

  /// No description provided for @pullingToDeviceProgress.
  ///
  /// In en, this message translates to:
  /// **'Saving to device · {percent}%'**
  String pullingToDeviceProgress(Object percent);

  /// No description provided for @quality.
  ///
  /// In en, this message translates to:
  /// **'Quality'**
  String get quality;

  /// No description provided for @quality1080.
  ///
  /// In en, this message translates to:
  /// **'Up to 1080p'**
  String get quality1080;

  /// No description provided for @quality360.
  ///
  /// In en, this message translates to:
  /// **'Up to 360p'**
  String get quality360;

  /// No description provided for @quality480.
  ///
  /// In en, this message translates to:
  /// **'Up to 480p'**
  String get quality480;

  /// No description provided for @quality720.
  ///
  /// In en, this message translates to:
  /// **'Up to 720p'**
  String get quality720;

  /// No description provided for @qualityAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get qualityAudio;

  /// No description provided for @qualityBest.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get qualityBest;

  /// No description provided for @qualityHelper.
  ///
  /// In en, this message translates to:
  /// **'Used by quick download, by whole-playlist downloads, and by “Download” in the clipboard bar, and it is the preselected option in the add-link sheet. So it matters whether or not quick download is on.'**
  String get qualityHelper;

  /// No description provided for @qualityReading.
  ///
  /// In en, this message translates to:
  /// **'Reading the file…'**
  String get qualityReading;

  /// No description provided for @qualityUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get qualityUnavailable;

  /// No description provided for @qualityVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get qualityVideo;

  /// No description provided for @queueItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No items} =1{1 item} other{{count} items}}'**
  String queueItemsCount(int count);

  /// No description provided for @queueLabel.
  ///
  /// In en, this message translates to:
  /// **'Queue'**
  String get queueLabel;

  /// No description provided for @queuePosition.
  ///
  /// In en, this message translates to:
  /// **'Number {position} in line'**
  String queuePosition(int position);

  /// No description provided for @queued.
  ///
  /// In en, this message translates to:
  /// **'Queued'**
  String get queued;

  /// No description provided for @queuedSection.
  ///
  /// In en, this message translates to:
  /// **'Waiting'**
  String get queuedSection;

  /// No description provided for @quickDownload.
  ///
  /// In en, this message translates to:
  /// **'Quick download'**
  String get quickDownload;

  /// No description provided for @quickDownloadHelp.
  ///
  /// In en, this message translates to:
  /// **'A shared or pasted link starts downloading immediately at the default quality, with no sheet. A numeric quality is a ceiling on every video site, and SoundCloud always downloads the sound.'**
  String get quickDownloadHelp;

  /// No description provided for @quoteExtendHint.
  ///
  /// In en, this message translates to:
  /// **'Touch another line to take it in'**
  String get quoteExtendHint;

  /// No description provided for @quoteMomentLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link to this moment'**
  String get quoteMomentLink;

  /// No description provided for @quotePlayFrom.
  ///
  /// In en, this message translates to:
  /// **'Play from here'**
  String get quotePlayFrom;

  /// No description provided for @quoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Quote'**
  String get quoteTitle;

  /// No description provided for @readingAsMarkdownHint.
  ///
  /// In en, this message translates to:
  /// **'Each paragraph with its time, linked to its moment'**
  String get readingAsMarkdownHint;

  /// No description provided for @readingAsPdfHint.
  ///
  /// In en, this message translates to:
  /// **'To print or keep'**
  String get readingAsPdfHint;

  /// No description provided for @readingAsSrtHint.
  ///
  /// In en, this message translates to:
  /// **'Line by line with its times, for any player'**
  String get readingAsSrtHint;

  /// No description provided for @readingAsText.
  ///
  /// In en, this message translates to:
  /// **'Text to read'**
  String get readingAsText;

  /// No description provided for @readingAsTextHint.
  ///
  /// In en, this message translates to:
  /// **'Paragraphs without times, to paste anywhere'**
  String get readingAsTextHint;

  /// No description provided for @readingHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a sentence to hear it from there'**
  String get readingHint;

  /// No description provided for @readingMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{About a minute to read} other{About {count} minutes to read}}'**
  String readingMinutes(int count);

  /// No description provided for @readingRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get readingRead;

  /// No description provided for @readingShare.
  ///
  /// In en, this message translates to:
  /// **'Share the text'**
  String get readingShare;

  /// No description provided for @readingTextSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get readingTextSize;

  /// No description provided for @reelsEndBack.
  ///
  /// In en, this message translates to:
  /// **'Back to library'**
  String get reelsEndBack;

  /// No description provided for @reelsEndContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue the rest of the list'**
  String get reelsEndContinue;

  /// No description provided for @reelsEndReplay.
  ///
  /// In en, this message translates to:
  /// **'Replay from the start'**
  String get reelsEndReplay;

  /// No description provided for @reelsEndTitle.
  ///
  /// In en, this message translates to:
  /// **'End of the shorts lane'**
  String get reelsEndTitle;

  /// No description provided for @reelsSwipeHint.
  ///
  /// In en, this message translates to:
  /// **'Swipe up for the next short'**
  String get reelsSwipeHint;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @removedFailed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Nothing to remove: they are no longer failed} =1{Removed 1 failed download} other{Removed {count} failed downloads}}'**
  String removedFailed(int count);

  /// No description provided for @removeFailed.
  ///
  /// In en, this message translates to:
  /// **'Remove the failed'**
  String get removeFailed;

  /// No description provided for @removeFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Only downloads that failed leave the server\'s list. Everything that finished, which is what your library shows, stays exactly as it is.'**
  String get removeFailedBody;

  /// No description provided for @removeFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Remove 1 failed download?} other{Remove {count} failed downloads?}}'**
  String removeFailedTitle(int count);

  /// No description provided for @removeFromFavorites.
  ///
  /// In en, this message translates to:
  /// **'Remove from favorites'**
  String get removeFromFavorites;

  /// No description provided for @removeLocalCopy.
  ///
  /// In en, this message translates to:
  /// **'Remove local copy'**
  String get removeLocalCopy;

  /// No description provided for @removeUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Remove {count} unavailable'**
  String removeUnavailable(int count);

  /// No description provided for @removedFromFavorites.
  ///
  /// In en, this message translates to:
  /// **'Removed from favorites'**
  String get removedFromFavorites;

  /// No description provided for @removedFromPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Removed from the playlist'**
  String get removedFromPlaylist;

  /// No description provided for @rename.
  ///
  /// In en, this message translates to:
  /// **'Rename'**
  String get rename;

  /// No description provided for @renameTag.
  ///
  /// In en, this message translates to:
  /// **'Rename tag'**
  String get renameTag;

  /// No description provided for @reportBug.
  ///
  /// In en, this message translates to:
  /// **'Report a bug'**
  String get reportBug;

  /// No description provided for @restoreConfirm.
  ///
  /// In en, this message translates to:
  /// **'Restore data from the backup file? This overwrites current playlists, tags and settings.'**
  String get restoreConfirm;

  /// No description provided for @restoreData.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restoreData;

  /// No description provided for @restoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Restore failed: the backup file is not valid'**
  String get restoreFailed;

  /// No description provided for @restorePickBody.
  ///
  /// In en, this message translates to:
  /// **'This phone has MeTube Lite downloads but no settings, as after a reinstall. If you kept a backup, choose it: the app writes them to Download/MeTube_Lite/backups.'**
  String get restorePickBody;

  /// No description provided for @restorePickChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose a backup'**
  String get restorePickChoose;

  /// No description provided for @restorePickTitle.
  ///
  /// In en, this message translates to:
  /// **'Bring back your settings?'**
  String get restorePickTitle;

  /// No description provided for @restoreServerLine.
  ///
  /// In en, this message translates to:
  /// **'Server in this backup: {server}'**
  String restoreServerLine(String server);

  /// No description provided for @restoreSettings.
  ///
  /// In en, this message translates to:
  /// **'Restore all data'**
  String get restoreSettings;

  /// No description provided for @restoreSuccess.
  ///
  /// In en, this message translates to:
  /// **'Data restored successfully'**
  String get restoreSuccess;

  /// No description provided for @resultsFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 result} other{{count} results}}'**
  String resultsFound(int count);

  /// No description provided for @resumeSubscription.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resumeSubscription;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @retryAll.
  ///
  /// In en, this message translates to:
  /// **'Retry all'**
  String get retryAll;

  /// No description provided for @saveSettings.
  ///
  /// In en, this message translates to:
  /// **'Save settings'**
  String get saveSettings;

  /// No description provided for @saveToDevice.
  ///
  /// In en, this message translates to:
  /// **'Save to device'**
  String get saveToDevice;

  /// No description provided for @savedOnDevice.
  ///
  /// In en, this message translates to:
  /// **'Saved on device'**
  String get savedOnDevice;

  /// No description provided for @screenAll.
  ///
  /// In en, this message translates to:
  /// **'Everything written'**
  String get screenAll;

  /// No description provided for @screenCommands.
  ///
  /// In en, this message translates to:
  /// **'Commands'**
  String get screenCommands;

  /// No description provided for @screenCopyPrompt.
  ///
  /// In en, this message translates to:
  /// **'Copy the prompt'**
  String get screenCopyPrompt;

  /// No description provided for @screenFailedMissing.
  ///
  /// In en, this message translates to:
  /// **'This phone has no Google Play services, which the reader comes from.'**
  String get screenFailedMissing;

  /// No description provided for @screenFailedNoSource.
  ///
  /// In en, this message translates to:
  /// **'The clip is not on this phone, and the server cannot be reached.'**
  String get screenFailedNoSource;

  /// No description provided for @screenFailedReader.
  ///
  /// In en, this message translates to:
  /// **'The phone\'s text reader did not run.'**
  String get screenFailedReader;

  /// No description provided for @screenFound.
  ///
  /// In en, this message translates to:
  /// **'On screen'**
  String get screenFound;

  /// No description provided for @screenLinks.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get screenLinks;

  /// No description provided for @screenNoneLatin.
  ///
  /// In en, this message translates to:
  /// **'No text in Latin script was read in this clip\'s frames.'**
  String get screenNoneLatin;

  /// No description provided for @screenNotSaid.
  ///
  /// In en, this message translates to:
  /// **'What was written in the clip, not what was said.'**
  String get screenNotSaid;

  /// No description provided for @screenPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'Reads links, commands and prompts written in Latin script. It reads on the phone itself, and no picture leaves it. Other scripts are not read.'**
  String get screenPhoneHint;

  /// No description provided for @screenPhoneNote.
  ///
  /// In en, this message translates to:
  /// **'What is read shows in the clip\'s On screen tab, and in its menu.'**
  String get screenPhoneNote;

  /// No description provided for @screenPhoneSwitch.
  ///
  /// In en, this message translates to:
  /// **'Read on-screen text on this phone'**
  String get screenPhoneSwitch;

  /// No description provided for @screenPreparing.
  ///
  /// In en, this message translates to:
  /// **'Getting the reader ready…'**
  String get screenPreparing;

  /// No description provided for @screenPrivateBody.
  ///
  /// In en, this message translates to:
  /// **'Its pictures are not sent to any provider. You can read it on this phone.'**
  String get screenPrivateBody;

  /// No description provided for @screenPrivateTitle.
  ///
  /// In en, this message translates to:
  /// **'A clip from a private folder'**
  String get screenPrivateTitle;

  /// No description provided for @screenPrompts.
  ///
  /// In en, this message translates to:
  /// **'Prompts'**
  String get screenPrompts;

  /// No description provided for @screenReadAgain.
  ///
  /// In en, this message translates to:
  /// **'Read the screen again'**
  String get screenReadAgain;

  /// No description provided for @screenRepos.
  ///
  /// In en, this message translates to:
  /// **'Repositories'**
  String get screenRepos;

  /// No description provided for @screenSendBody.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Sends 1 picture from this clip to Gemini to read what is written in them. About {tokens} tokens. Gemini is asked to keep nothing after it answers.} other{Sends {count} pictures from this clip to Gemini to read what is written in them. About {tokens} tokens. Gemini is asked to keep nothing after it answers.}}'**
  String screenSendBody(int count, String tokens);

  /// No description provided for @screenSendGo.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get screenSendGo;

  /// No description provided for @screenSendHint.
  ///
  /// In en, this message translates to:
  /// **'It reads every script and understands the picture, but the clip’s pictures are sent to Gemini. You are asked before each clip, and a clip from a private folder is never sent.'**
  String get screenSendHint;

  /// No description provided for @screenSendMore.
  ///
  /// In en, this message translates to:
  /// **'+ {count}'**
  String screenSendMore(String count);

  /// No description provided for @screenSendNoKey.
  ///
  /// In en, this message translates to:
  /// **'Needs a Gemini key: the one “Hear and translate” uses, on the provider page.'**
  String get screenSendNoKey;

  /// No description provided for @screenSendSwitch.
  ///
  /// In en, this message translates to:
  /// **'Send the clip’s frames to the provider to read'**
  String get screenSendSwitch;

  /// No description provided for @screenSendTitle.
  ///
  /// In en, this message translates to:
  /// **'Send the clip’s pictures to Gemini?'**
  String get screenSendTitle;

  /// No description provided for @screenSending.
  ///
  /// In en, this message translates to:
  /// **'Gemini is reading the screen…'**
  String get screenSending;

  /// No description provided for @screenSettingsGroup.
  ///
  /// In en, this message translates to:
  /// **'On-screen text'**
  String get screenSettingsGroup;

  /// No description provided for @screenSkills.
  ///
  /// In en, this message translates to:
  /// **'Skills'**
  String get screenSkills;

  /// No description provided for @screenSourceBy.
  ///
  /// In en, this message translates to:
  /// **'Read by {name} · {date}'**
  String screenSourceBy(String name, String date);

  /// No description provided for @screenSourcePhone.
  ///
  /// In en, this message translates to:
  /// **'Read on this phone · {date} · Latin script only'**
  String screenSourcePhone(String date);

  /// No description provided for @screenTab.
  ///
  /// In en, this message translates to:
  /// **'On screen'**
  String get screenTab;

  /// No description provided for @screenWhere.
  ///
  /// In en, this message translates to:
  /// **'Where should the screen be read?'**
  String get screenWhere;

  /// No description provided for @screenWhereGemini.
  ///
  /// In en, this message translates to:
  /// **'By Gemini'**
  String get screenWhereGemini;

  /// No description provided for @screenWhereGeminiHint.
  ///
  /// In en, this message translates to:
  /// **'Reads every script · the clip’s pictures are sent'**
  String get screenWhereGeminiHint;

  /// No description provided for @screenWherePhone.
  ///
  /// In en, this message translates to:
  /// **'On this phone'**
  String get screenWherePhone;

  /// No description provided for @screenWherePhoneHint.
  ///
  /// In en, this message translates to:
  /// **'Latin script only · no picture leaves the phone'**
  String get screenWherePhoneHint;

  /// No description provided for @searchLogs.
  ///
  /// In en, this message translates to:
  /// **'Search logs…'**
  String get searchLogs;

  /// No description provided for @searchVideos.
  ///
  /// In en, this message translates to:
  /// **'Search videos...'**
  String get searchVideos;

  /// No description provided for @seekBackward10.
  ///
  /// In en, this message translates to:
  /// **'Back 10 seconds'**
  String get seekBackward10;

  /// No description provided for @seekForward10.
  ///
  /// In en, this message translates to:
  /// **'Forward 10 seconds'**
  String get seekForward10;

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// No description provided for @selected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String selected(int count);

  /// No description provided for @selectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String selectedCount(int count);

  /// No description provided for @serverConfiguration.
  ///
  /// In en, this message translates to:
  /// **'Server configuration'**
  String get serverConfiguration;

  /// No description provided for @serverFailuresLine.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 download didn\'t finish on the server} other{{count} downloads didn\'t finish on the server}}'**
  String serverFailuresLine(int count);

  /// No description provided for @serverFailuresNote.
  ///
  /// In en, this message translates to:
  /// **'Stopped by the server with an error, whether added from this phone, a subscription or MeTube\'s own page.'**
  String get serverFailuresNote;

  /// No description provided for @serverFailuresTitle.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t finish on the server'**
  String get serverFailuresTitle;

  /// No description provided for @serverFilesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No files on the server} =1{1 file on the server} other{{count} files on the server}}'**
  String serverFilesCount(int count);

  /// No description provided for @serverHttpWarning.
  ///
  /// In en, this message translates to:
  /// **'An http:// address outside your home network sends the password unencrypted. From outside, use an https:// address.'**
  String get serverHttpWarning;

  /// No description provided for @serverKeepsFilesBody.
  ///
  /// In en, this message translates to:
  /// **'The history entry is removed but the file stays on disk, so the server fills up. Set DELETE_FILE_ON_TRASHCAN=true on the MeTube container.'**
  String get serverKeepsFilesBody;

  /// No description provided for @serverKeepsFilesTitle.
  ///
  /// In en, this message translates to:
  /// **'Your server is not deleting the files'**
  String get serverKeepsFilesTitle;

  /// No description provided for @serverQueueCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{} =1{1 in the queue} other{{count} in the queue}}'**
  String serverQueueCount(int count);

  /// No description provided for @serverSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Looks for MeTube on the Wi-Fi this phone is on, only when you tap.'**
  String get serverSearchHint;

  /// No description provided for @serverStatusChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking connection…'**
  String get serverStatusChecking;

  /// No description provided for @serverStatusConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected to server'**
  String get serverStatusConnected;

  /// No description provided for @serverStatusOffline.
  ///
  /// In en, this message translates to:
  /// **'Server unreachable'**
  String get serverStatusOffline;

  /// No description provided for @serverStatusUnconfigured.
  ///
  /// In en, this message translates to:
  /// **'No server configured'**
  String get serverStatusUnconfigured;

  /// No description provided for @serverUnreachableLocalHint.
  ///
  /// In en, this message translates to:
  /// **'Videos saved on this phone still play.'**
  String get serverUnreachableLocalHint;

  /// No description provided for @serverUrl.
  ///
  /// In en, this message translates to:
  /// **'Server URL (MeTube)'**
  String get serverUrl;

  /// No description provided for @serverUrlHelpBody.
  ///
  /// In en, this message translates to:
  /// **'The address of your MeTube server, e.g. http://192.168.1.10:8081. Use the LAN IP for plain HTTP at home, or an HTTPS address (e.g. a Cloudflare Tunnel) for access from outside.'**
  String get serverUrlHelpBody;

  /// No description provided for @serverUrlHelpTitle.
  ///
  /// In en, this message translates to:
  /// **'About the server URL'**
  String get serverUrlHelpTitle;

  /// No description provided for @serverUrlHint.
  ///
  /// In en, this message translates to:
  /// **'http://192.168.1.5:8086 or https://domain.com'**
  String get serverUrlHint;

  /// No description provided for @serverUrlRequired.
  ///
  /// In en, this message translates to:
  /// **'Server URL is required'**
  String get serverUrlRequired;

  /// No description provided for @serverVersionLabel.
  ///
  /// In en, this message translates to:
  /// **'MeTube {version}'**
  String serverVersionLabel(String version);

  /// No description provided for @serverVersionOutdated.
  ///
  /// In en, this message translates to:
  /// **'Update available: {latest}'**
  String serverVersionOutdated(String latest);

  /// No description provided for @serverVersionUnknown.
  ///
  /// In en, this message translates to:
  /// **'Version unknown'**
  String get serverVersionUnknown;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @settingsBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get settingsBackup;

  /// No description provided for @settingsDownloads.
  ///
  /// In en, this message translates to:
  /// **'Downloads'**
  String get settingsDownloads;

  /// No description provided for @settingsGroupAi.
  ///
  /// In en, this message translates to:
  /// **'AI'**
  String get settingsGroupAi;

  /// No description provided for @settingsGroupApp.
  ///
  /// In en, this message translates to:
  /// **'App'**
  String get settingsGroupApp;

  /// No description provided for @settingsGroupData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get settingsGroupData;

  /// No description provided for @settingsGroupServer.
  ///
  /// In en, this message translates to:
  /// **'Server'**
  String get settingsGroupServer;

  /// No description provided for @settingsPlayback.
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get settingsPlayback;

  /// No description provided for @settingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Settings saved successfully'**
  String get settingsSaved;

  /// No description provided for @settingsSearchCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 setting} other{{count} settings}}'**
  String settingsSearchCount(int count);

  /// No description provided for @settingsSearchHiddenAfter.
  ///
  /// In en, this message translates to:
  /// **'Shows once “{name}” is on'**
  String settingsSearchHiddenAfter(String name);

  /// No description provided for @settingsSearchHiddenLocal.
  ///
  /// In en, this message translates to:
  /// **'Only for a provider on your own network'**
  String get settingsSearchHiddenLocal;

  /// No description provided for @settingsSearchHiddenOnline.
  ///
  /// In en, this message translates to:
  /// **'Only for a provider on the internet'**
  String get settingsSearchHiddenOnline;

  /// No description provided for @settingsSearchHiddenProvider.
  ///
  /// In en, this message translates to:
  /// **'Shows once a provider is added'**
  String get settingsSearchHiddenProvider;

  /// No description provided for @settingsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search settings'**
  String get settingsSearchHint;

  /// No description provided for @settingsSearchNone.
  ///
  /// In en, this message translates to:
  /// **'No setting by that word'**
  String get settingsSearchNone;

  /// No description provided for @settingsSearchSuggest.
  ///
  /// In en, this message translates to:
  /// **'quality, notification, key, translate'**
  String get settingsSearchSuggest;

  /// No description provided for @settingsSearchTry.
  ///
  /// In en, this message translates to:
  /// **'Try another word, such as:'**
  String get settingsSearchTry;

  /// No description provided for @settingsSearchVia.
  ///
  /// In en, this message translates to:
  /// **'Matches: {word}'**
  String settingsSearchVia(String word);

  /// No description provided for @settingsTranscripts.
  ///
  /// In en, this message translates to:
  /// **'Transcripts & subtitles'**
  String get settingsTranscripts;

  /// No description provided for @settingsValueArrivals.
  ///
  /// In en, this message translates to:
  /// **'tells you what arrives'**
  String get settingsValueArrivals;

  /// No description provided for @settingsValueAuto.
  ///
  /// In en, this message translates to:
  /// **'Automatic'**
  String get settingsValueAuto;

  /// No description provided for @settingsValueChannels.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No channels yet} =1{1 channel} other{{count} channels}}'**
  String settingsValueChannels(int count);

  /// No description provided for @settingsValueCloudflare.
  ///
  /// In en, this message translates to:
  /// **'Cloudflare Access'**
  String get settingsValueCloudflare;

  /// No description provided for @settingsValueCompatOff.
  ///
  /// In en, this message translates to:
  /// **'Best compatibility: off'**
  String get settingsValueCompatOff;

  /// No description provided for @settingsValueCompatOn.
  ///
  /// In en, this message translates to:
  /// **'Best compatibility: on'**
  String get settingsValueCompatOn;

  /// No description provided for @settingsValueExternalNow.
  ///
  /// In en, this message translates to:
  /// **'external now'**
  String get settingsValueExternalNow;

  /// No description provided for @settingsValueLocalNow.
  ///
  /// In en, this message translates to:
  /// **'local now'**
  String get settingsValueLocalNow;

  /// No description provided for @settingsValueManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get settingsValueManual;

  /// No description provided for @settingsValueNoPassword.
  ///
  /// In en, this message translates to:
  /// **'no password'**
  String get settingsValueNoPassword;

  /// No description provided for @settingsValueNotSet.
  ///
  /// In en, this message translates to:
  /// **'Not set up yet'**
  String get settingsValueNotSet;

  /// No description provided for @settingsValueOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsValueOff;

  /// No description provided for @settingsValueOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get settingsValueOn;

  /// No description provided for @settingsValueQuick.
  ///
  /// In en, this message translates to:
  /// **'quick'**
  String get settingsValueQuick;

  /// No description provided for @settingsValueSubtitlesShown.
  ///
  /// In en, this message translates to:
  /// **'subtitles shown'**
  String get settingsValueSubtitlesShown;

  /// No description provided for @settingsValueWifiOnly.
  ///
  /// In en, this message translates to:
  /// **'Wi‑Fi only'**
  String get settingsValueWifiOnly;

  /// No description provided for @settingsWordsAbout.
  ///
  /// In en, this message translates to:
  /// **'about, license, developer, version'**
  String get settingsWordsAbout;

  /// No description provided for @settingsWordsAddresses.
  ///
  /// In en, this message translates to:
  /// **'external, local, fallback, backup address'**
  String get settingsWordsAddresses;

  /// No description provided for @settingsWordsArrivals.
  ///
  /// In en, this message translates to:
  /// **'notification, alert, subscriptions, new'**
  String get settingsWordsArrivals;

  /// No description provided for @settingsWordsAutoSwitch.
  ///
  /// In en, this message translates to:
  /// **'fallback, auto switch'**
  String get settingsWordsAutoSwitch;

  /// No description provided for @settingsWordsBackup.
  ///
  /// In en, this message translates to:
  /// **'backup, restore, export, import, transfer'**
  String get settingsWordsBackup;

  /// No description provided for @settingsWordsBrowser.
  ///
  /// In en, this message translates to:
  /// **'bookmarklet, extension, Chrome, browser'**
  String get settingsWordsBrowser;

  /// No description provided for @settingsWordsCap.
  ///
  /// In en, this message translates to:
  /// **'budget, cost, limit, spend, usage'**
  String get settingsWordsCap;

  /// No description provided for @settingsWordsChannels.
  ///
  /// In en, this message translates to:
  /// **'channels, follow, subscribe'**
  String get settingsWordsChannels;

  /// No description provided for @settingsWordsClipboard.
  ///
  /// In en, this message translates to:
  /// **'clipboard, copy, paste'**
  String get settingsWordsClipboard;

  /// No description provided for @settingsWordsCloudflare.
  ///
  /// In en, this message translates to:
  /// **'token, tunnel, access key'**
  String get settingsWordsCloudflare;

  /// No description provided for @settingsWordsCompat.
  ///
  /// In en, this message translates to:
  /// **'stutter, codec, AV1, black video'**
  String get settingsWordsCompat;

  /// No description provided for @settingsWordsCookies.
  ///
  /// In en, this message translates to:
  /// **'login, 403, blocked, age restricted'**
  String get settingsWordsCookies;

  /// No description provided for @settingsWordsDaily.
  ///
  /// In en, this message translates to:
  /// **'daily limit'**
  String get settingsWordsDaily;

  /// No description provided for @settingsWordsErase.
  ///
  /// In en, this message translates to:
  /// **'delete, wipe, erase'**
  String get settingsWordsErase;

  /// No description provided for @settingsWordsFetchText.
  ///
  /// In en, this message translates to:
  /// **'transcript, subtitles, captions'**
  String get settingsWordsFetchText;

  /// No description provided for @settingsWordsFolders.
  ///
  /// In en, this message translates to:
  /// **'path, save location, downloads'**
  String get settingsWordsFolders;

  /// No description provided for @settingsWordsFrames.
  ///
  /// In en, this message translates to:
  /// **'frames, screenshots, images'**
  String get settingsWordsFrames;

  /// No description provided for @settingsWordsHear.
  ///
  /// In en, this message translates to:
  /// **'transcribe, speech, audio, Whisper'**
  String get settingsWordsHear;

  /// No description provided for @settingsWordsHotkey.
  ///
  /// In en, this message translates to:
  /// **'hotkey, shortcut, media keys'**
  String get settingsWordsHotkey;

  /// No description provided for @settingsWordsKey.
  ///
  /// In en, this message translates to:
  /// **'API key, token, key'**
  String get settingsWordsKey;

  /// No description provided for @settingsWordsLan.
  ///
  /// In en, this message translates to:
  /// **'discover, LAN, find server'**
  String get settingsWordsLan;

  /// No description provided for @settingsWordsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Arabic, English, interface language'**
  String get settingsWordsLanguage;

  /// No description provided for @settingsWordsLocal.
  ///
  /// In en, this message translates to:
  /// **'local, offline, Ollama, LM Studio'**
  String get settingsWordsLocal;

  /// No description provided for @settingsWordsLogin.
  ///
  /// In en, this message translates to:
  /// **'login, account, sign in, auth'**
  String get settingsWordsLogin;

  /// No description provided for @settingsWordsLogs.
  ///
  /// In en, this message translates to:
  /// **'logs, errors, bug, debug'**
  String get settingsWordsLogs;

  /// No description provided for @settingsWordsManageText.
  ///
  /// In en, this message translates to:
  /// **'delete transcripts, storage, clean'**
  String get settingsWordsManageText;

  /// No description provided for @settingsWordsMcp.
  ///
  /// In en, this message translates to:
  /// **'MCP, assistant, Claude, link'**
  String get settingsWordsMcp;

  /// No description provided for @settingsWordsNotices.
  ///
  /// In en, this message translates to:
  /// **'notification, alert, done'**
  String get settingsWordsNotices;

  /// No description provided for @settingsWordsOcr.
  ///
  /// In en, this message translates to:
  /// **'OCR, screen text'**
  String get settingsWordsOcr;

  /// No description provided for @settingsWordsPip.
  ///
  /// In en, this message translates to:
  /// **'floating window, PiP'**
  String get settingsWordsPip;

  /// No description provided for @settingsWordsPrivate.
  ///
  /// In en, this message translates to:
  /// **'private, hidden, protect'**
  String get settingsWordsPrivate;

  /// No description provided for @settingsWordsProvider.
  ///
  /// In en, this message translates to:
  /// **'AI, provider, model, API'**
  String get settingsWordsProvider;

  /// No description provided for @settingsWordsQuality.
  ///
  /// In en, this message translates to:
  /// **'resolution, 1080p, audio only, MP3'**
  String get settingsWordsQuality;

  /// No description provided for @settingsWordsQuestions.
  ///
  /// In en, this message translates to:
  /// **'questions, ask, steps, tokens, limit'**
  String get settingsWordsQuestions;

  /// No description provided for @settingsWordsQuick.
  ///
  /// In en, this message translates to:
  /// **'one tap, instant'**
  String get settingsWordsQuick;

  /// No description provided for @settingsWordsRetry.
  ///
  /// In en, this message translates to:
  /// **'reconnect, failed, retry'**
  String get settingsWordsRetry;

  /// No description provided for @settingsWordsSave.
  ///
  /// In en, this message translates to:
  /// **'save, write'**
  String get settingsWordsSave;

  /// No description provided for @settingsWordsSearchInside.
  ///
  /// In en, this message translates to:
  /// **'search, index, transcript'**
  String get settingsWordsSearchInside;

  /// No description provided for @settingsWordsSent.
  ///
  /// In en, this message translates to:
  /// **'sent, history, privacy'**
  String get settingsWordsSent;

  /// No description provided for @settingsWordsServer.
  ///
  /// In en, this message translates to:
  /// **'address, link, IP, NAS, connect, port'**
  String get settingsWordsServer;

  /// No description provided for @settingsWordsShorts.
  ///
  /// In en, this message translates to:
  /// **'reels, shorts'**
  String get settingsWordsShorts;

  /// No description provided for @settingsWordsSpeech.
  ///
  /// In en, this message translates to:
  /// **'transcribe, speech to text, Whisper'**
  String get settingsWordsSpeech;

  /// No description provided for @settingsWordsStartup.
  ///
  /// In en, this message translates to:
  /// **'startup, boot, autostart'**
  String get settingsWordsStartup;

  /// No description provided for @settingsWordsStopAi.
  ///
  /// In en, this message translates to:
  /// **'disable AI, turn off AI'**
  String get settingsWordsStopAi;

  /// No description provided for @settingsWordsSubtitles.
  ///
  /// In en, this message translates to:
  /// **'subtitles, captions, CC, font'**
  String get settingsWordsSubtitles;

  /// No description provided for @settingsWordsSummary.
  ///
  /// In en, this message translates to:
  /// **'summary, summarize, length, instructions'**
  String get settingsWordsSummary;

  /// No description provided for @settingsWordsSync.
  ///
  /// In en, this message translates to:
  /// **'sync, devices, folder'**
  String get settingsWordsSync;

  /// No description provided for @settingsWordsTags.
  ///
  /// In en, this message translates to:
  /// **'tags, labels, categorize'**
  String get settingsWordsTags;

  /// No description provided for @settingsWordsTest.
  ///
  /// In en, this message translates to:
  /// **'check, test, connection'**
  String get settingsWordsTest;

  /// No description provided for @settingsWordsTheme.
  ///
  /// In en, this message translates to:
  /// **'dark mode, night, light'**
  String get settingsWordsTheme;

  /// No description provided for @settingsWordsTips.
  ///
  /// In en, this message translates to:
  /// **'hints, help, tips'**
  String get settingsWordsTips;

  /// No description provided for @settingsWordsTranslate.
  ///
  /// In en, this message translates to:
  /// **'translate, language, terms'**
  String get settingsWordsTranslate;

  /// No description provided for @settingsWordsTray.
  ///
  /// In en, this message translates to:
  /// **'background, minimize, tray'**
  String get settingsWordsTray;

  /// No description provided for @settingsWordsUiSize.
  ///
  /// In en, this message translates to:
  /// **'zoom, scale, font size'**
  String get settingsWordsUiSize;

  /// No description provided for @settingsWordsUpdates.
  ///
  /// In en, this message translates to:
  /// **'new version, update'**
  String get settingsWordsUpdates;

  /// No description provided for @settingsWordsWifi.
  ///
  /// In en, this message translates to:
  /// **'mobile data, cellular, wifi'**
  String get settingsWordsWifi;

  /// No description provided for @setupServer.
  ///
  /// In en, this message translates to:
  /// **'Set up the server'**
  String get setupServer;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @shareGoesOn.
  ///
  /// In en, this message translates to:
  /// **'Still preparing in the background. The share menu opens when it is ready; its progress is in Downloads.'**
  String get shareGoesOn;

  /// No description provided for @shareLargeBody.
  ///
  /// In en, this message translates to:
  /// **'It downloads to this phone first, then the share menu opens.'**
  String get shareLargeBody;

  /// No description provided for @shareLargeTitle.
  ///
  /// In en, this message translates to:
  /// **'Download {size} to share?'**
  String shareLargeTitle(String size);

  /// No description provided for @shareLogs.
  ///
  /// In en, this message translates to:
  /// **'Share logs'**
  String get shareLogs;

  /// No description provided for @shareMessagingLimit.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp and Telegram take up to 2 GB; for larger files use Drive or Quick Share.'**
  String get shareMessagingLimit;

  /// No description provided for @shareOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening the share menu…'**
  String get shareOpening;

  /// No description provided for @shareOpeningHint.
  ///
  /// In en, this message translates to:
  /// **'A large file takes a few seconds to hand over.'**
  String get shareOpeningHint;

  /// No description provided for @sharePreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing to share'**
  String get sharePreparing;

  /// No description provided for @shareProgressOf.
  ///
  /// In en, this message translates to:
  /// **'{received} of {total}'**
  String shareProgressOf(String received, String total);

  /// No description provided for @shareReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to share'**
  String get shareReady;

  /// No description provided for @shareSelected.
  ///
  /// In en, this message translates to:
  /// **'Share selected'**
  String get shareSelected;

  /// No description provided for @sharedLinksAdd.
  ///
  /// In en, this message translates to:
  /// **'Add them'**
  String get sharedLinksAdd;

  /// No description provided for @sharedLinksBody.
  ///
  /// In en, this message translates to:
  /// **'Each one goes to your server to download.'**
  String get sharedLinksBody;

  /// No description provided for @sharedLinksCapped.
  ///
  /// In en, this message translates to:
  /// **'Only the first {max} links were added.'**
  String sharedLinksCapped(int max);

  /// No description provided for @sharedLinksTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Add 1 link?} other{Add {count} links?}}'**
  String sharedLinksTitle(int count);

  /// No description provided for @shortsFilter.
  ///
  /// In en, this message translates to:
  /// **'Shorts'**
  String get shortsFilter;

  /// No description provided for @showChannel.
  ///
  /// In en, this message translates to:
  /// **'Everything from {channel}'**
  String showChannel(String channel);

  /// No description provided for @shuffle.
  ///
  /// In en, this message translates to:
  /// **'Shuffle'**
  String get shuffle;

  /// No description provided for @signInRequired.
  ///
  /// In en, this message translates to:
  /// **'Sign-in required'**
  String get signInRequired;

  /// No description provided for @signInRequiredHint.
  ///
  /// In en, this message translates to:
  /// **'The server rejected the saved credentials. Update the username and password in settings.'**
  String get signInRequiredHint;

  /// No description provided for @size.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get size;

  /// No description provided for @smartPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Smart playlists'**
  String get smartPlaylists;

  /// No description provided for @sortAndFilter.
  ///
  /// In en, this message translates to:
  /// **'Sort and filter'**
  String get sortAndFilter;

  /// No description provided for @sortAndPlatform.
  ///
  /// In en, this message translates to:
  /// **'Sort and platform'**
  String get sortAndPlatform;

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortBy;

  /// No description provided for @sortLargest.
  ///
  /// In en, this message translates to:
  /// **'Largest'**
  String get sortLargest;

  /// No description provided for @sortNameAZ.
  ///
  /// In en, this message translates to:
  /// **'Name A–Z'**
  String get sortNameAZ;

  /// No description provided for @sortNameZA.
  ///
  /// In en, this message translates to:
  /// **'Name Z–A'**
  String get sortNameZA;

  /// No description provided for @sortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get sortNewest;

  /// No description provided for @sortOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest'**
  String get sortOldest;

  /// No description provided for @sortSmallest.
  ///
  /// In en, this message translates to:
  /// **'Smallest'**
  String get sortSmallest;

  /// No description provided for @sortedByLastPlayed.
  ///
  /// In en, this message translates to:
  /// **'By last played'**
  String get sortedByLastPlayed;

  /// No description provided for @source.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get source;

  /// No description provided for @sourceCode.
  ///
  /// In en, this message translates to:
  /// **'Source code'**
  String get sourceCode;

  /// No description provided for @starAskBody.
  ///
  /// In en, this message translates to:
  /// **'Free and open source, with no ads and no account. A star on GitHub helps others find it.'**
  String get starAskBody;

  /// No description provided for @starAskIdeas.
  ///
  /// In en, this message translates to:
  /// **'Suggest an idea or report a problem'**
  String get starAskIdeas;

  /// No description provided for @starAskLater.
  ///
  /// In en, this message translates to:
  /// **'Maybe later'**
  String get starAskLater;

  /// No description provided for @starAskNever.
  ///
  /// In en, this message translates to:
  /// **'Don\'t show this again'**
  String get starAskNever;

  /// No description provided for @starAskStar.
  ///
  /// In en, this message translates to:
  /// **'Star it on GitHub'**
  String get starAskStar;

  /// No description provided for @starAskTitle.
  ///
  /// In en, this message translates to:
  /// **'Enjoying {app}?'**
  String starAskTitle(String app);

  /// No description provided for @startDownload.
  ///
  /// In en, this message translates to:
  /// **'Start download'**
  String get startDownload;

  /// No description provided for @statsAiOffBody.
  ///
  /// In en, this message translates to:
  /// **'AI work is stopped from its switch in Settings. What was made before is kept.'**
  String get statsAiOffBody;

  /// No description provided for @statsAiOffTitle.
  ///
  /// In en, this message translates to:
  /// **'AI is off'**
  String get statsAiOffTitle;

  /// No description provided for @statsAiOptionalBody.
  ///
  /// In en, this message translates to:
  /// **'Summarize, translate and tag your clips with your own key. Optional, and the app is complete without it.'**
  String get statsAiOptionalBody;

  /// No description provided for @statsAiOptionalTitle.
  ///
  /// In en, this message translates to:
  /// **'AI features, if you want them'**
  String get statsAiOptionalTitle;

  /// No description provided for @statsAiTitle.
  ///
  /// In en, this message translates to:
  /// **'AI in your library'**
  String get statsAiTitle;

  /// No description provided for @statsNotFinished.
  ///
  /// In en, this message translates to:
  /// **'Not finished'**
  String get statsNotFinished;

  /// No description provided for @statsOfClips.
  ///
  /// In en, this message translates to:
  /// **'{total, plural, =1{{done} of 1 clip} other{{done} of {total} clips}}'**
  String statsOfClips(int total, int done);

  /// No description provided for @statsOfTotal.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total}'**
  String statsOfTotal(int done, int total);

  /// No description provided for @statsStoppedAt.
  ///
  /// In en, this message translates to:
  /// **'Stopped at {time}'**
  String statsStoppedAt(String time);

  /// No description provided for @statsSummarized.
  ///
  /// In en, this message translates to:
  /// **'Summarized'**
  String get statsSummarized;

  /// No description provided for @statsTagged.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None tagged} other{{count} tagged}}'**
  String statsTagged(int count);

  /// No description provided for @statsThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get statsThisMonth;

  /// No description provided for @statsTopTags.
  ///
  /// In en, this message translates to:
  /// **'Top tags'**
  String get statsTopTags;

  /// No description provided for @statsUntagged.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, other{{count} untagged}}'**
  String statsUntagged(int count);

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @streamingFromServer.
  ///
  /// In en, this message translates to:
  /// **'Streaming from the server'**
  String get streamingFromServer;

  /// No description provided for @subscriptionAdded.
  ///
  /// In en, this message translates to:
  /// **'Now following {name}'**
  String subscriptionAdded(String name);

  /// No description provided for @subscriptionName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get subscriptionName;

  /// No description provided for @subscriptionPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get subscriptionPaused;

  /// No description provided for @subscriptionQuality.
  ///
  /// In en, this message translates to:
  /// **'Quality for this channel'**
  String get subscriptionQuality;

  /// No description provided for @subscriptionQualityHelp.
  ///
  /// In en, this message translates to:
  /// **'The server keeps the quality chosen when you follow, and does not let it be changed. To change it: Check now, then unfollow and follow again.\n\n\"Best\" can mean 4K in the AV1 format. Recent phones play it smoothly; if you see stuttering, your phone does not decode AV1 in hardware: choose 1080p, or turn on \"Best playback compatibility\" before following.'**
  String get subscriptionQualityHelp;

  /// No description provided for @subscriptionQualityNote.
  ///
  /// In en, this message translates to:
  /// **'Can\'t be changed after following.'**
  String get subscriptionQualityNote;

  /// No description provided for @subscriptions.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions'**
  String get subscriptions;

  /// No description provided for @subscriptionsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No channels followed yet'**
  String get subscriptionsEmpty;

  /// No description provided for @subscriptionsEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Follow a channel and the server downloads each new video by itself, straight into your library. What is already on the channel stays where it is.'**
  String get subscriptionsEmptyBody;

  /// No description provided for @subscriptionsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Channels the server follows for you'**
  String get subscriptionsSubtitle;

  /// No description provided for @subscriptionsUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This MeTube is older than subscriptions'**
  String get subscriptionsUnsupported;

  /// No description provided for @subscriptionsUnsupportedBody.
  ///
  /// In en, this message translates to:
  /// **'Update the MeTube container to a release that has channel subscriptions, then come back here. Nothing else in the app is affected.'**
  String get subscriptionsUnsupportedBody;

  /// No description provided for @subtitles.
  ///
  /// In en, this message translates to:
  /// **'Subtitles'**
  String get subtitles;

  /// No description provided for @subtitlesBackground.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get subtitlesBackground;

  /// No description provided for @subtitlesBackgroundFaint.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get subtitlesBackgroundFaint;

  /// No description provided for @subtitlesBackgroundHelp.
  ///
  /// In en, this message translates to:
  /// **'What sits behind the words. With none, each letter keeps a dark edge so it still reads over a bright picture.'**
  String get subtitlesBackgroundHelp;

  /// No description provided for @subtitlesBackgroundNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get subtitlesBackgroundNone;

  /// No description provided for @subtitlesBackgroundSolid.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get subtitlesBackgroundSolid;

  /// No description provided for @subtitlesHide.
  ///
  /// In en, this message translates to:
  /// **'Hide subtitles'**
  String get subtitlesHide;

  /// No description provided for @subtitlesInShorts.
  ///
  /// In en, this message translates to:
  /// **'Subtitles in shorts'**
  String get subtitlesInShorts;

  /// No description provided for @subtitlesInShortsHelp.
  ///
  /// In en, this message translates to:
  /// **'Off unless you turn it on: many shorts already carry their words in the picture.'**
  String get subtitlesInShortsHelp;

  /// No description provided for @subtitlesLanguage.
  ///
  /// In en, this message translates to:
  /// **'Subtitle language'**
  String get subtitlesLanguage;

  /// No description provided for @subtitlesShow.
  ///
  /// In en, this message translates to:
  /// **'Show subtitles'**
  String get subtitlesShow;

  /// No description provided for @subtitlesShowHelp.
  ///
  /// In en, this message translates to:
  /// **'Over the video, for clips that have a transcript. The CC button in the player does the same.'**
  String get subtitlesShowHelp;

  /// No description provided for @subtitlesSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get subtitlesSize;

  /// No description provided for @subtitlesSizeLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get subtitlesSizeLarge;

  /// No description provided for @subtitlesSizeMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get subtitlesSizeMedium;

  /// No description provided for @subtitlesSizeSmall.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get subtitlesSizeSmall;

  /// No description provided for @subtitlesStyleTip.
  ///
  /// In en, this message translates to:
  /// **'To change the size and background while you watch, long-press CC in the player.'**
  String get subtitlesStyleTip;

  /// No description provided for @syncDeviceQuiet.
  ///
  /// In en, this message translates to:
  /// **'Nothing has come from it for over two days. If it was in use, a sync app is probably paused or asleep, there or here: phones put apps they think unused to sleep.'**
  String get syncDeviceQuiet;

  /// No description provided for @syncPhoneCameBack.
  ///
  /// In en, this message translates to:
  /// **'This phone was away for more than 90 days, so your other devices\' data was taken first.'**
  String get syncPhoneCameBack;

  /// No description provided for @syncPhoneFailed.
  ///
  /// In en, this message translates to:
  /// **'The sync folder could not be read. Choose it again if it moved or its permission was taken back.'**
  String get syncPhoneFailed;

  /// No description provided for @syncPhoneForgetBody.
  ///
  /// In en, this message translates to:
  /// **'{device} will no longer be read. Its transcripts move to this phone\'s folder first, so none is lost. Use this for a device that was lost or sold.'**
  String syncPhoneForgetBody(String device);

  /// No description provided for @syncPhoneGuide.
  ///
  /// In en, this message translates to:
  /// **'At home: Syncthing-Fork (from F-Droid) on this phone and Syncthing on the computer, sharing one folder; set it to Wi‑Fi only to spare the battery. Through a cloud: FolderSync with the cloud folder the computer uses.'**
  String get syncPhoneGuide;

  /// No description provided for @syncPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'Mirrors tags, favorites, lists, resume positions and transcripts with MeTube Ember on your computer, through a folder a sync app keeps in step. Nothing goes to any service from here.'**
  String get syncPhoneHint;

  /// No description provided for @syncPhoneNoOthers.
  ///
  /// In en, this message translates to:
  /// **'No other device in this folder yet. Turn sync on in MeTube Ember with the same folder.'**
  String get syncPhoneNoOthers;

  /// No description provided for @syncPhoneOff.
  ///
  /// In en, this message translates to:
  /// **'Off. Nothing leaves this phone.'**
  String get syncPhoneOff;

  /// No description provided for @syncPhoneThisDevice.
  ///
  /// In en, this message translates to:
  /// **'This phone: {name}'**
  String syncPhoneThisDevice(String name);

  /// No description provided for @syncTitle.
  ///
  /// In en, this message translates to:
  /// **'Sync with the computer'**
  String get syncTitle;

  /// No description provided for @tagActionsHint.
  ///
  /// In en, this message translates to:
  /// **'Long-press a tag to rename or delete it.'**
  String get tagActionsHint;

  /// No description provided for @tagFilterHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a tag to show its clips, again to hide them, and once more to let it go.'**
  String get tagFilterHint;

  /// No description provided for @tagLimitReached.
  ///
  /// In en, this message translates to:
  /// **'You can have up to {max} tags. Remove one in Manage tags to add another.'**
  String tagLimitReached(int max);

  /// No description provided for @tags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get tags;

  /// No description provided for @tagsOpenFiltered.
  ///
  /// In en, this message translates to:
  /// **'Opens the library filtered'**
  String get tagsOpenFiltered;

  /// No description provided for @testingConnection.
  ///
  /// In en, this message translates to:
  /// **'Testing connection…'**
  String get testingConnection;

  /// No description provided for @textSourceAddSpeech.
  ///
  /// In en, this message translates to:
  /// **'Add an auto-transcription'**
  String get textSourceAddSpeech;

  /// No description provided for @textSourceAddSpeechQueued.
  ///
  /// In en, this message translates to:
  /// **'Queued for transcription. It shows here beside the platform\'s text when done.'**
  String get textSourceAddSpeechQueued;

  /// No description provided for @textSourceButton.
  ///
  /// In en, this message translates to:
  /// **'Text source: {source}'**
  String textSourceButton(String source);

  /// No description provided for @textSourceFetch.
  ///
  /// In en, this message translates to:
  /// **'Fetch the platform\'s text'**
  String get textSourceFetch;

  /// No description provided for @textSourceFromEmber.
  ///
  /// In en, this message translates to:
  /// **'Auto-transcriptions are added in MeTube Ember on the computer, and arrive here through sync.'**
  String get textSourceFromEmber;

  /// No description provided for @textSourceModel.
  ///
  /// In en, this message translates to:
  /// **'Model {model}'**
  String textSourceModel(String model);

  /// No description provided for @textSourcePreferAi.
  ///
  /// In en, this message translates to:
  /// **'Prefer AI text when there is one'**
  String get textSourcePreferAi;

  /// No description provided for @textSourcePreferAiHint.
  ///
  /// In en, this message translates to:
  /// **'When a language has the platform\'s text and an auto-transcription, the transcription shows first. What you choose for a clip comes before this.'**
  String get textSourcePreferAiHint;

  /// No description provided for @textSourceRefetch.
  ///
  /// In en, this message translates to:
  /// **'Fetch it again from the platform'**
  String get textSourceRefetch;

  /// No description provided for @textSourceTitle.
  ///
  /// In en, this message translates to:
  /// **'Text source · {language}'**
  String textSourceTitle(String language);

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @titleFilter.
  ///
  /// In en, this message translates to:
  /// **'Only download titles containing'**
  String get titleFilter;

  /// No description provided for @titleFilterHelp.
  ///
  /// In en, this message translates to:
  /// **'The server downloads a new video from this channel only if its title contains what you write here.\n\n• A plain word is enough: Episode\n• Any of several words: Episode|Part (the | means \"or\")\n• English is case-sensitive: episode does not match Episode. Write [Ee]pisode, or both words.\n\nA video the filter skips counts as seen for good: removing the filter later downloads what comes after, not what was skipped.'**
  String get titleFilterHelp;

  /// No description provided for @titleFilterHelper.
  ///
  /// In en, this message translates to:
  /// **'Several words: separate them with | . Leave empty for everything.'**
  String get titleFilterHelper;

  /// No description provided for @titleFilterHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. Episode'**
  String get titleFilterHint;

  /// No description provided for @titleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get titleLabel;

  /// No description provided for @totalDuration.
  ///
  /// In en, this message translates to:
  /// **'Total: {duration}'**
  String totalDuration(Object duration);

  /// No description provided for @tourAiBody.
  ///
  /// In en, this message translates to:
  /// **'Summarize a clip, ask it, translate it, and read what is written on its screen. None of it runs until you turn it on with your own key, and the app is complete without it.'**
  String get tourAiBody;

  /// No description provided for @tourAiTitle.
  ///
  /// In en, this message translates to:
  /// **'AI features, if you want them'**
  String get tourAiTitle;

  /// No description provided for @tourAllChanges.
  ///
  /// In en, this message translates to:
  /// **'All changes'**
  String get tourAllChanges;

  /// No description provided for @tourAskBody.
  ///
  /// In en, this message translates to:
  /// **'Type a question; the answer comes from what was said in the clip, with where it was said.'**
  String get tourAskBody;

  /// No description provided for @tourAskTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask the clip'**
  String get tourAskTitle;

  /// No description provided for @tourAssistantBody.
  ///
  /// In en, this message translates to:
  /// **'Ask Claude Desktop about your whole library, with no API key.'**
  String get tourAssistantBody;

  /// No description provided for @tourAssistantTitle.
  ///
  /// In en, this message translates to:
  /// **'Link your assistant'**
  String get tourAssistantTitle;

  /// No description provided for @tourCount.
  ///
  /// In en, this message translates to:
  /// **'{n} / {total}'**
  String tourCount(int n, int total);

  /// No description provided for @tourKeyBody.
  ///
  /// In en, this message translates to:
  /// **'Two minutes, with a key from a provider you choose. The key stays on your device, and one switch stops it all whenever you like.'**
  String get tourKeyBody;

  /// No description provided for @tourKeyTitle.
  ///
  /// In en, this message translates to:
  /// **'If you\'d like to try it'**
  String get tourKeyTitle;

  /// No description provided for @tourNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get tourNew;

  /// No description provided for @tourScreenBody.
  ///
  /// In en, this message translates to:
  /// **'Links and commands written in the clip, ready to copy.'**
  String get tourScreenBody;

  /// No description provided for @tourScreenTitle.
  ///
  /// In en, this message translates to:
  /// **'On-screen text'**
  String get tourScreenTitle;

  /// No description provided for @tourSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get tourSkip;

  /// No description provided for @tourSummaryBody.
  ///
  /// In en, this message translates to:
  /// **'What mattered in the clip as points, each one taking you to its moment.'**
  String get tourSummaryBody;

  /// No description provided for @tourSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'A summary in seconds'**
  String get tourSummaryTitle;

  /// No description provided for @tourTagsBody.
  ///
  /// In en, this message translates to:
  /// **'A topic tag for every clip, kept or removed with a click.'**
  String get tourTagsBody;

  /// No description provided for @tourTagsTitle.
  ///
  /// In en, this message translates to:
  /// **'Automatic tags'**
  String get tourTagsTitle;

  /// No description provided for @tourTranslateBody.
  ///
  /// In en, this message translates to:
  /// **'A clip with no subtitles? What was said is written down and translated to your language, over the video.'**
  String get tourTranslateBody;

  /// No description provided for @tourTranslateBodyComputer.
  ///
  /// In en, this message translates to:
  /// **'A clip with no subtitles is transcribed on this computer and translated to your language, over the video.'**
  String get tourTranslateBodyComputer;

  /// No description provided for @tourTranslateTitle.
  ///
  /// In en, this message translates to:
  /// **'Translate and transcribe'**
  String get tourTranslateTitle;

  /// No description provided for @tourTryNow.
  ///
  /// In en, this message translates to:
  /// **'Try it now'**
  String get tourTryNow;

  /// No description provided for @transcript.
  ///
  /// In en, this message translates to:
  /// **'Transcript'**
  String get transcript;

  /// No description provided for @transcriptApproxTiming.
  ///
  /// In en, this message translates to:
  /// **'Timing approximate'**
  String get transcriptApproxTiming;

  /// No description provided for @transcriptFind.
  ///
  /// In en, this message translates to:
  /// **'Search the transcript'**
  String get transcriptFind;

  /// No description provided for @transcriptFull.
  ///
  /// In en, this message translates to:
  /// **'Full transcript'**
  String get transcriptFull;

  /// No description provided for @transcriptMatches.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No matches} =1{1 match} other{{count} matches}}'**
  String transcriptMatches(int count);

  /// No description provided for @transcriptNextMatch.
  ///
  /// In en, this message translates to:
  /// **'Next match'**
  String get transcriptNextMatch;

  /// No description provided for @transcriptPeekHint.
  ///
  /// In en, this message translates to:
  /// **'Tap for the whole text'**
  String get transcriptPeekHint;

  /// No description provided for @transcriptPreviousMatch.
  ///
  /// In en, this message translates to:
  /// **'Previous match'**
  String get transcriptPreviousMatch;

  /// No description provided for @transcriptRefetch.
  ///
  /// In en, this message translates to:
  /// **'Fetch the transcript again'**
  String get transcriptRefetch;

  /// No description provided for @transcriptRefetchDone.
  ///
  /// In en, this message translates to:
  /// **'The transcript was fetched again.'**
  String get transcriptRefetchDone;

  /// No description provided for @transcriptRefetchHint.
  ///
  /// In en, this message translates to:
  /// **'You deleted this clip\'s transcript, so it is not fetched on its own.'**
  String get transcriptRefetchHint;

  /// No description provided for @transcriptRefetchNone.
  ///
  /// In en, this message translates to:
  /// **'The server has no transcript for this clip.'**
  String get transcriptRefetchNone;

  /// No description provided for @transcriptSaidMore.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Said once more} other{Said {count} more times}}'**
  String transcriptSaidMore(int count);

  /// No description provided for @transcriptSwitchLanguage.
  ///
  /// In en, this message translates to:
  /// **'Switch the transcript language'**
  String get transcriptSwitchLanguage;

  /// No description provided for @transcriptsClips.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No clips yet} =1{1 clip} other{{count} clips}}'**
  String transcriptsClips(int count);

  /// No description provided for @transcriptsDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all'**
  String get transcriptsDeleteAll;

  /// No description provided for @transcriptsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'They are removed from this phone, and from your other devices at their next sync. Only a file you exported can bring them back.'**
  String get transcriptsDeleteBody;

  /// No description provided for @transcriptsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete every transcript?'**
  String get transcriptsDeleteTitle;

  /// No description provided for @transcriptsDisableBody.
  ///
  /// In en, this message translates to:
  /// **'The saved transcripts ({size}) stay on this phone unless you delete them.'**
  String transcriptsDisableBody(String size);

  /// No description provided for @transcriptsDisableTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop searching inside clips?'**
  String get transcriptsDisableTitle;

  /// No description provided for @transcriptsEnable.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get transcriptsEnable;

  /// No description provided for @transcriptsEnableBody.
  ///
  /// In en, this message translates to:
  /// **'Before each YouTube clip you add is downloaded, the app fetches its words from your server, in the app\'s language and in English (up to 40 seconds), and keeps them on this phone only. Clips already in your library are included only if your server saved their subtitles beside them (the setup guide shows how). You can turn this off at any time.'**
  String get transcriptsEnableBody;

  /// No description provided for @transcriptsExport.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get transcriptsExport;

  /// No description provided for @transcriptsExported.
  ///
  /// In en, this message translates to:
  /// **'Transcripts saved to: {path}'**
  String transcriptsExported(Object path);

  /// No description provided for @transcriptsHelp.
  ///
  /// In en, this message translates to:
  /// **'The app keeps the words said in each YouTube clip you add, so a library search also finds what was said inside your clips, not only their titles.\n\nThe words are fetched from your server just before the download and kept on this phone; the full backup does not include them. To move them to another phone, use Export here and Import there. An import adds to what is already here and deletes nothing.\n\nA server set to write subtitles beside each clip (one line in its configuration; the setup guide shows it) covers everything it downloads from then on, subscriptions and other sites included: the app reads those files on its own, in the app\'s language and in English.'**
  String get transcriptsHelp;

  /// No description provided for @transcriptsImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get transcriptsImport;

  /// No description provided for @transcriptsImportInvalid.
  ///
  /// In en, this message translates to:
  /// **'This file holds no transcripts.'**
  String get transcriptsImportInvalid;

  /// No description provided for @transcriptsImported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Imported 1 transcript} other{Imported {count} transcripts}}'**
  String transcriptsImported(int count);

  /// No description provided for @transcriptsKeep.
  ///
  /// In en, this message translates to:
  /// **'Stop and keep'**
  String get transcriptsKeep;

  /// No description provided for @transcriptsManage.
  ///
  /// In en, this message translates to:
  /// **'Manage transcripts'**
  String get transcriptsManage;

  /// No description provided for @transcriptsManageAfter.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get transcriptsManageAfter;

  /// No description provided for @transcriptsManageAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get transcriptsManageAll;

  /// No description provided for @transcriptsManageAssistant.
  ///
  /// In en, this message translates to:
  /// **'Assistant’s translation'**
  String get transcriptsManageAssistant;

  /// No description provided for @transcriptsManageCards.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 summary made from them.} other{{count} summaries made from them.}}'**
  String transcriptsManageCards(int count);

  /// No description provided for @transcriptsManageCardsShort.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 summary} other{{count} summaries}}'**
  String transcriptsManageCardsShort(int count);

  /// No description provided for @transcriptsManageCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 transcript} other{{count} transcripts}}'**
  String transcriptsManageCount(int count);

  /// No description provided for @transcriptsManageDeleteDots.
  ///
  /// In en, this message translates to:
  /// **'Delete…'**
  String get transcriptsManageDeleteDots;

  /// No description provided for @transcriptsManageDeleteGo.
  ///
  /// In en, this message translates to:
  /// **'Delete {texts}'**
  String transcriptsManageDeleteGo(String texts);

  /// No description provided for @transcriptsManageDeleteOne.
  ///
  /// In en, this message translates to:
  /// **'Delete this transcript'**
  String get transcriptsManageDeleteOne;

  /// No description provided for @transcriptsManageDeleteThese.
  ///
  /// In en, this message translates to:
  /// **'Delete these transcripts…'**
  String get transcriptsManageDeleteThese;

  /// No description provided for @transcriptsManageDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {texts}?'**
  String transcriptsManageDeleteTitle(String texts);

  /// No description provided for @transcriptsManageDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {texts}.'**
  String transcriptsManageDeleted(String texts);

  /// No description provided for @transcriptsManageDeletedWith.
  ///
  /// In en, this message translates to:
  /// **'Deleted {texts}, with {cards} made from them.'**
  String transcriptsManageDeletedWith(String texts, String cards);

  /// No description provided for @transcriptsManageDerived.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 translation made from them, marked “Source deleted”.} other{{count} translations made from them, marked “Source deleted”.}}'**
  String transcriptsManageDerived(int count);

  /// No description provided for @transcriptsManageEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Once a clip\'s transcript is kept, its count, size and source show here.'**
  String get transcriptsManageEmptyBody;

  /// No description provided for @transcriptsManageEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No transcripts yet'**
  String get transcriptsManageEmptyTitle;

  /// No description provided for @transcriptsManageExportFirst.
  ///
  /// In en, this message translates to:
  /// **'Export them first'**
  String get transcriptsManageExportFirst;

  /// No description provided for @transcriptsManageForClips.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{for 1 clip} other{for {count} clips}}'**
  String transcriptsManageForClips(int count);

  /// No description provided for @transcriptsManageHere.
  ///
  /// In en, this message translates to:
  /// **'{size} on this phone'**
  String transcriptsManageHere(String size);

  /// No description provided for @transcriptsManageHint.
  ///
  /// In en, this message translates to:
  /// **'How many transcripts each source, language and model holds, and deleting the ones you choose.'**
  String get transcriptsManageHint;

  /// No description provided for @transcriptsManageLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get transcriptsManageLanguage;

  /// No description provided for @transcriptsManageMachine.
  ///
  /// In en, this message translates to:
  /// **'Delete all machine-made transcripts'**
  String get transcriptsManageMachine;

  /// No description provided for @transcriptsManageMachineHint.
  ///
  /// In en, this message translates to:
  /// **'Platform transcripts stay.'**
  String get transcriptsManageMachineHint;

  /// No description provided for @transcriptsManageMachineValue.
  ///
  /// In en, this message translates to:
  /// **'Machine transcription and translation: {texts} · {size}'**
  String transcriptsManageMachineValue(String texts, String size);

  /// No description provided for @transcriptsManageMore.
  ///
  /// In en, this message translates to:
  /// **'And {count} more.'**
  String transcriptsManageMore(int count);

  /// No description provided for @transcriptsManageNoModel.
  ///
  /// In en, this message translates to:
  /// **'Unnamed model'**
  String get transcriptsManageNoModel;

  /// No description provided for @transcriptsManageOnePerLanguage.
  ///
  /// In en, this message translates to:
  /// **'A clip can have more than one transcript: one for each language and source.'**
  String get transcriptsManageOnePerLanguage;

  /// No description provided for @transcriptsManageOrphan.
  ///
  /// In en, this message translates to:
  /// **'Source deleted'**
  String get transcriptsManageOrphan;

  /// No description provided for @transcriptsManagePick.
  ///
  /// In en, this message translates to:
  /// **'Pick a source or a model to see its transcripts and delete the ones you choose.'**
  String get transcriptsManagePick;

  /// No description provided for @transcriptsManagePlatform.
  ///
  /// In en, this message translates to:
  /// **'From the platform'**
  String get transcriptsManagePlatform;

  /// No description provided for @transcriptsManagePlatformAfter.
  ///
  /// In en, this message translates to:
  /// **'Search no longer finds what was said in these clips, and their transcripts are not fetched again on their own.'**
  String get transcriptsManagePlatformAfter;

  /// No description provided for @transcriptsManagePlatformStays.
  ///
  /// In en, this message translates to:
  /// **'Every platform transcript ({count}) and its summaries.'**
  String transcriptsManagePlatformStays(int count);

  /// No description provided for @transcriptsManageShowAll.
  ///
  /// In en, this message translates to:
  /// **'Show all'**
  String get transcriptsManageShowAll;

  /// No description provided for @transcriptsManageSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get transcriptsManageSize;

  /// No description provided for @transcriptsManageSource.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get transcriptsManageSource;

  /// No description provided for @transcriptsManageSpeech.
  ///
  /// In en, this message translates to:
  /// **'Machine transcription'**
  String get transcriptsManageSpeech;

  /// No description provided for @transcriptsManageStays.
  ///
  /// In en, this message translates to:
  /// **'Stays'**
  String get transcriptsManageStays;

  /// No description provided for @transcriptsManageTexts.
  ///
  /// In en, this message translates to:
  /// **'Transcripts'**
  String get transcriptsManageTexts;

  /// No description provided for @transcriptsManageTranslation.
  ///
  /// In en, this message translates to:
  /// **'Machine translation'**
  String get transcriptsManageTranslation;

  /// No description provided for @transcriptsManageWhere.
  ///
  /// In en, this message translates to:
  /// **'Where'**
  String get transcriptsManageWhere;

  /// No description provided for @transcriptsManageWhereValue.
  ///
  /// In en, this message translates to:
  /// **'On this phone, and on your other devices at their next sync.'**
  String get transcriptsManageWhereValue;

  /// No description provided for @transcriptsManageWith.
  ///
  /// In en, this message translates to:
  /// **'With them'**
  String get transcriptsManageWith;

  /// No description provided for @transcriptsSaidInside.
  ///
  /// In en, this message translates to:
  /// **'Said inside clips'**
  String get transcriptsSaidInside;

  /// No description provided for @transcriptsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search inside clips'**
  String get transcriptsSearch;

  /// No description provided for @transcriptsSearchHelp.
  ///
  /// In en, this message translates to:
  /// **'Keeps the words of every YouTube clip you add, so you can search what was said.'**
  String get transcriptsSearchHelp;

  /// No description provided for @transcriptsStopAndDelete.
  ///
  /// In en, this message translates to:
  /// **'Stop and delete'**
  String get transcriptsStopAndDelete;

  /// No description provided for @translateAdd.
  ///
  /// In en, this message translates to:
  /// **'Translate'**
  String get translateAdd;

  /// No description provided for @translateBusy.
  ///
  /// In en, this message translates to:
  /// **'Translating into {language}: {percent}%'**
  String translateBusy(String language, String percent);

  /// No description provided for @translateCostValue.
  ///
  /// In en, this message translates to:
  /// **'About {tokens} tokens. Translation is the dearest job: its output is as long as its input.'**
  String translateCostValue(String tokens);

  /// No description provided for @translateDoneBefore.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} lines were translated before; only the rest is sent.'**
  String translateDoneBefore(String done, String total);

  /// No description provided for @translateFactCost.
  ///
  /// In en, this message translates to:
  /// **'Cost'**
  String get translateFactCost;

  /// No description provided for @translateFactFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get translateFactFrom;

  /// No description provided for @translateFactModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get translateFactModel;

  /// No description provided for @translateFactSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get translateFactSent;

  /// No description provided for @translateFirst.
  ///
  /// In en, this message translates to:
  /// **'Language offered first'**
  String get translateFirst;

  /// No description provided for @translateFirstHint.
  ///
  /// In en, this message translates to:
  /// **'Another can be chosen with each request, from thirty languages.'**
  String get translateFirstHint;

  /// No description provided for @translateFirstValue.
  ///
  /// In en, this message translates to:
  /// **'{language} · the interface’s language'**
  String translateFirstValue(String language);

  /// No description provided for @translateFromPlatform.
  ///
  /// In en, this message translates to:
  /// **'The platform’s text'**
  String get translateFromPlatform;

  /// No description provided for @translateFromSpeech.
  ///
  /// In en, this message translates to:
  /// **'Machine transcription'**
  String get translateFromSpeech;

  /// No description provided for @translateFromValue.
  ///
  /// In en, this message translates to:
  /// **'{source} ({language})'**
  String translateFromValue(String source, String language);

  /// No description provided for @translateGo.
  ///
  /// In en, this message translates to:
  /// **'Translate'**
  String get translateGo;

  /// No description provided for @translateGoOn.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get translateGoOn;

  /// No description provided for @translateInterface.
  ///
  /// In en, this message translates to:
  /// **'The interface’s language'**
  String get translateInterface;

  /// No description provided for @translateLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'Translate into'**
  String get translateLanguageTitle;

  /// No description provided for @translateLastFailed.
  ///
  /// In en, this message translates to:
  /// **'The last try stopped: {reason}'**
  String translateLastFailed(String reason);

  /// No description provided for @translateMachine.
  ///
  /// In en, this message translates to:
  /// **'machine'**
  String get translateMachine;

  /// No description provided for @translateMachineTrack.
  ///
  /// In en, this message translates to:
  /// **'Machine translation'**
  String get translateMachineTrack;

  /// No description provided for @translateNoModel.
  ///
  /// In en, this message translates to:
  /// **'Choose a model for translation on the provider page first.'**
  String get translateNoModel;

  /// No description provided for @translateNoteEach.
  ///
  /// In en, this message translates to:
  /// **'Each translation is asked for, clip by clip, with its cost before it starts.'**
  String get translateNoteEach;

  /// No description provided for @translateNoteMarked.
  ///
  /// In en, this message translates to:
  /// **'The translated track is marked “machine” among the languages, and never replaces the platform’s text.'**
  String get translateNoteMarked;

  /// No description provided for @translateNoteNoText.
  ///
  /// In en, this message translates to:
  /// **'A clip with no text is not translated: it is transcribed first.'**
  String get translateNoteNoText;

  /// No description provided for @translateOffHint.
  ///
  /// In en, this message translates to:
  /// **'Off: “Translate into…” does not show.'**
  String get translateOffHint;

  /// No description provided for @translateOffHintPhone.
  ///
  /// In en, this message translates to:
  /// **'Off: “Translate” does not show.'**
  String get translateOffHintPhone;

  /// No description provided for @translateOther.
  ///
  /// In en, this message translates to:
  /// **'Another language…'**
  String get translateOther;

  /// No description provided for @translateResume.
  ///
  /// In en, this message translates to:
  /// **'{language} · {done} of {total} lines translated · Continue'**
  String translateResume(String language, String done, String total);

  /// No description provided for @translateRunning.
  ///
  /// In en, this message translates to:
  /// **'{language} · {percent}% translated · Stop'**
  String translateRunning(String language, String percent);

  /// No description provided for @translateSentValue.
  ///
  /// In en, this message translates to:
  /// **'The text’s lines, numbered, without their timing. The timing never leaves your computer.'**
  String get translateSentValue;

  /// No description provided for @translateSourceLine.
  ///
  /// In en, this message translates to:
  /// **'Machine translation from {language} · {model} · {date}'**
  String translateSourceLine(String language, String model, String date);

  /// No description provided for @translateStopped.
  ///
  /// In en, this message translates to:
  /// **'{language}: {done} of {total} lines translated'**
  String translateStopped(String language, String done, String total);

  /// No description provided for @translateSwitchHint.
  ///
  /// In en, this message translates to:
  /// **'“Translate into…” shows at the end of the player’s subtitle options.'**
  String get translateSwitchHint;

  /// No description provided for @translateSwitchHintPhone.
  ///
  /// In en, this message translates to:
  /// **'“Translate” shows beside the languages in the transcript sheet.'**
  String get translateSwitchHintPhone;

  /// No description provided for @translateTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms never translated'**
  String get translateTerms;

  /// No description provided for @translateTermsExample.
  ///
  /// In en, this message translates to:
  /// **'RAG, kubectl, nginx'**
  String get translateTermsExample;

  /// No description provided for @translateTermsHint.
  ///
  /// In en, this message translates to:
  /// **'Sent with every translation and kept as written in it. Separate them with commas.'**
  String get translateTermsHint;

  /// No description provided for @translateTitle.
  ///
  /// In en, this message translates to:
  /// **'Translate this clip into {language}'**
  String translateTitle(String language);

  /// No description provided for @translateTo.
  ///
  /// In en, this message translates to:
  /// **'Translate into {language}'**
  String translateTo(String language);

  /// No description provided for @translateToOther.
  ///
  /// In en, this message translates to:
  /// **'Translate into another language…'**
  String get translateToOther;

  /// No description provided for @translateTokens.
  ///
  /// In en, this message translates to:
  /// **'About {tokens} tokens'**
  String translateTokens(String tokens);

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @unfollow.
  ///
  /// In en, this message translates to:
  /// **'Unfollow'**
  String get unfollow;

  /// No description provided for @unfollowConfirm.
  ///
  /// In en, this message translates to:
  /// **'Unfollow {name}?'**
  String unfollowConfirm(String name);

  /// No description provided for @unfollowConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'The server forgets which videos it has already seen. If you follow this channel again later, everything on it by then counts as seen, and what you missed is not filled in. Pausing keeps that memory.'**
  String get unfollowConfirmBody;

  /// No description provided for @unlockTouch.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get unlockTouch;

  /// No description provided for @unpinPlaylist.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get unpinPlaylist;

  /// No description provided for @upNext.
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get upNext;

  /// No description provided for @upNextIn.
  ///
  /// In en, this message translates to:
  /// **'Up next in «{name}»'**
  String upNextIn(String name);

  /// No description provided for @updateAllowInstallBody.
  ///
  /// In en, this message translates to:
  /// **'Android needs your permission before the app can install its own updates. Grant it once in system settings, then tap Install again.'**
  String get updateAllowInstallBody;

  /// No description provided for @updateAllowInstallTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow installing updates'**
  String get updateAllowInstallTitle;

  /// No description provided for @updateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Update available'**
  String get updateAvailable;

  /// No description provided for @updateCheckFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check for updates'**
  String get updateCheckFailed;

  /// No description provided for @updateChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get updateChecking;

  /// No description provided for @updateCredentials.
  ///
  /// In en, this message translates to:
  /// **'Update credentials'**
  String get updateCredentials;

  /// No description provided for @updateDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t download the update'**
  String get updateDownloadFailed;

  /// No description provided for @updateDownloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading update…'**
  String get updateDownloading;

  /// No description provided for @updateFailedToStart.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t open the installer'**
  String get updateFailedToStart;

  /// No description provided for @updateInstall.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get updateInstall;

  /// No description provided for @updateLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get updateLater;

  /// No description provided for @updateNever.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get updateNever;

  /// No description provided for @updateNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'Open the app to install it.'**
  String get updateNoticeBody;

  /// No description provided for @updateNow.
  ///
  /// In en, this message translates to:
  /// **'Download update'**
  String get updateNow;

  /// No description provided for @updateOpenSystemSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get updateOpenSystemSettings;

  /// No description provided for @updateReady.
  ///
  /// In en, this message translates to:
  /// **'Ready to install'**
  String get updateReady;

  /// No description provided for @updateSizeMb.
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String updateSizeMb(String size);

  /// No description provided for @updateSkipVersion.
  ///
  /// In en, this message translates to:
  /// **'Skip this version'**
  String get updateSkipVersion;

  /// No description provided for @updateUpToDate.
  ///
  /// In en, this message translates to:
  /// **'You\'re on the latest version'**
  String get updateUpToDate;

  /// No description provided for @updateVersionAvailable.
  ///
  /// In en, this message translates to:
  /// **'Version {version} is available'**
  String updateVersionAvailable(String version);

  /// No description provided for @updateWhatsNew.
  ///
  /// In en, this message translates to:
  /// **'What\'s new'**
  String get updateWhatsNew;

  /// No description provided for @updates.
  ///
  /// In en, this message translates to:
  /// **'Updates'**
  String get updates;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get version;

  /// No description provided for @videoAdded.
  ///
  /// In en, this message translates to:
  /// **'Added to playlist'**
  String get videoAdded;

  /// No description provided for @videoPlayer.
  ///
  /// In en, this message translates to:
  /// **'Video player'**
  String get videoPlayer;

  /// No description provided for @viewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAll;

  /// No description provided for @viewAllInPlaylists.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get viewAllInPlaylists;

  /// No description provided for @viewCards.
  ///
  /// In en, this message translates to:
  /// **'Cards'**
  String get viewCards;

  /// No description provided for @viewGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get viewGrid;

  /// No description provided for @viewList.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get viewList;

  /// No description provided for @viewMode.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get viewMode;

  /// No description provided for @waitingForWifi.
  ///
  /// In en, this message translates to:
  /// **'Waiting for Wi-Fi'**
  String get waitingForWifi;

  /// No description provided for @whatsNewGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get whatsNewGotIt;

  /// No description provided for @whatsNewReleasePage.
  ///
  /// In en, this message translates to:
  /// **'Release page'**
  String get whatsNewReleasePage;

  /// No description provided for @whatsNewThisVersion.
  ///
  /// In en, this message translates to:
  /// **'What\'s new in this version'**
  String get whatsNewThisVersion;

  /// No description provided for @whatsNewTitle.
  ///
  /// In en, this message translates to:
  /// **'What\'s new in {version}'**
  String whatsNewTitle(String version);

  /// No description provided for @whatsNewUnavailable.
  ///
  /// In en, this message translates to:
  /// **'What changed in this version is on the release page.'**
  String get whatsNewUnavailable;

  /// No description provided for @wifiOnly.
  ///
  /// In en, this message translates to:
  /// **'Download over Wi-Fi only'**
  String get wifiOnly;

  /// No description provided for @wifiOnlyHelp.
  ///
  /// In en, this message translates to:
  /// **'Stops pulling files to your device over mobile data. Tasks wait and resume automatically on Wi-Fi.'**
  String get wifiOnlyHelp;

  /// No description provided for @yourChannels.
  ///
  /// In en, this message translates to:
  /// **'Your channels'**
  String get yourChannels;

  /// No description provided for @yourChannelsHint.
  ///
  /// In en, this message translates to:
  /// **'Followed in Settings or the player'**
  String get yourChannelsHint;

  /// No description provided for @yourLibrary.
  ///
  /// In en, this message translates to:
  /// **'Your library'**
  String get yourLibrary;

  /// No description provided for @yourPlaylists.
  ///
  /// In en, this message translates to:
  /// **'Your playlists'**
  String get yourPlaylists;

  /// No description provided for @yourTags.
  ///
  /// In en, this message translates to:
  /// **'Your tags'**
  String get yourTags;

  /// No description provided for @ytdlpCredit.
  ///
  /// In en, this message translates to:
  /// **'The downloader MeTube runs'**
  String get ytdlpCredit;
}

class _MTLocalizationsDelegate extends LocalizationsDelegate<MTLocalizations> {
  const _MTLocalizationsDelegate();

  @override
  Future<MTLocalizations> load(Locale locale) {
    return SynchronousFuture<MTLocalizations>(lookupMTLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_MTLocalizationsDelegate old) => false;
}

MTLocalizations lookupMTLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return MTLocalizationsAr();
    case 'en':
      return MTLocalizationsEn();
  }

  throw FlutterError(
    'MTLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

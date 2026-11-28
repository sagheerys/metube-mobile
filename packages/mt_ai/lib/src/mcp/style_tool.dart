part of 'tool_catalog.dart';

/// The tool that gives a clip's style card, listed right after the frames:
/// it reads what preparing with study_style left.
final _styleTool = ToolSpec(
  Tools.styleCard,
  'See a clip\'s style',
  'The style card of one prepared clip, for making a video in its manner: '
      'where its scenes change and how long they last, how fast it is '
      'spoken and whether each word is timed, how often writing appears '
      'on screen, its main colours, and how much of it is silent; with up '
      'to six bursts of six frames from one second each, at the opening '
      'and the clearest changes, to see the motion. Worked out by MeTube '
      'Ember on the user\'s computer, offline. Call metube_prepare_clip '
      'with study_style true first.$_trailer',
  JsonSchema.object(
    properties: {
      'clip': _clip,
      'from_burst': JsonSchema.integer(
        minimum: 0,
        maximum: StyleLimits.bursts - 1,
        defaultValue: 0,
        description:
            'The first burst to send, from 0. Only when an answer said '
            'there are more.',
      ),
    },
    required: ['clip'],
    additionalProperties: false,
  ),
);

/// Reaching a model: the provider address, its key, the network client
/// bound to that one host, and the two request shapes.
///
/// Apart from `companion.dart`: the companion executable has no network,
/// and a guard test fails if anything here becomes reachable from it.
library;

export 'src/provider/ai_endpoint.dart';
export 'src/provider/ai_failure.dart';
export 'src/provider/ai_http.dart'
    show AiCancel, AiHttp, AiHttpRequest, AiHttpResponse, AiTransport;
export 'src/provider/ai_output.dart';
export 'src/provider/ai_provider.dart';
export 'src/provider/ai_reply.dart';
export 'src/provider/ai_secret.dart';
export 'src/provider/home_network.dart';

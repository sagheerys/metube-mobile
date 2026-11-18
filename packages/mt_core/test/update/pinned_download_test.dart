import 'dart:io';
import 'dart:typed_data';

import 'package:mt_core/mt_core.dart';
import 'package:pointycastle/digests/sha256.dart';
import 'package:test/test.dart';

String hexOf(List<int> bytes) {
  final out = SHA256Digest().process(Uint8List.fromList(bytes));
  return [for (final b in out) b.toRadixString(16).padLeft(2, '0')].join();
}

void main() {
  late HttpServer server;
  late Directory tmp;
  late String savePath;
  late Uint8List body;
  late List<String?> ranges;

  /// Answers one request; replaced by tests that need another host.
  late Future<void> Function(HttpRequest) handler;

  Future<void> serveWithRanges(HttpRequest r) async {
    final range = r.headers.value(HttpHeaders.rangeHeader);
    ranges.add(range);
    final from = range == null
        ? 0
        : int.parse(RegExp(r'bytes=(\d+)-').firstMatch(range)!.group(1)!);
    r.response.statusCode = from > 0 ? 206 : 200;
    r.response.add(body.sublist(from));
  }

  setUp(() async {
    tmp = Directory.systemTemp.createTempSync('mt_pinned_');
    savePath = '${tmp.path}${Platform.pathSeparator}model.bin';
    body = Uint8List.fromList(List.generate(50000, (i) => i * 7 % 251));
    ranges = [];
    handler = serveWithRanges;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      await handler(request);
      await request.response.close();
    });
  });

  tearDown(() async {
    await server.close(force: true);
    if (tmp.existsSync()) tmp.deleteSync(recursive: true);
  });

  PinnedFile pinned({String path = '/model.bin', String? sha}) => PinnedFile(
    url: 'http://127.0.0.1:${server.port}$path',
    size: body.length,
    sha256: sha ?? hexOf(body),
  );
  File part() => File('$savePath.part');

  test('it downloads, verifies and moves the file into place', () async {
    final seen = <int>[];
    final file = await PinnedDownloader().download(
      pinned(),
      savePath,
      onProgress: (got, total) => seen.add(got),
    );
    expect(file.readAsBytesSync(), body);
    expect(part().existsSync(), isFalse);
    expect(seen.last, body.length);
    expect(ranges, [null]);
  });

  test('a partial file left by a dropped connection is carried on', () async {
    part().writeAsBytesSync(body.sublist(0, 20000));
    final file = await PinnedDownloader().download(pinned(), savePath);
    expect(file.readAsBytesSync(), body);
    expect(ranges, ['bytes=20000-']);
  });

  test('a host that ignores the range sends it all, and that works', () async {
    part().writeAsBytesSync(body.sublist(0, 20000));
    handler = (r) async => r.response.add(body);
    final file = await PinnedDownloader().download(pinned(), savePath);
    expect(file.readAsBytesSync(), body);
  });

  test('the range survives a redirect to the file store', () async {
    part().writeAsBytesSync(body.sublist(0, 30000));
    handler = (r) async {
      if (r.uri.path == '/model.bin') {
        r.response.statusCode = 302;
        r.response.headers.set(HttpHeaders.locationHeader, '/store/blob');
        return;
      }
      await serveWithRanges(r);
    };
    final file = await PinnedDownloader().download(pinned(), savePath);
    expect(file.readAsBytesSync(), body);
    expect(ranges, ['bytes=30000-']);
  });

  test('a wrong fingerprint deletes the bytes and says so', () async {
    await expectLater(
      PinnedDownloader().download(pinned(sha: 'ab' * 32), savePath),
      throwsA(
        isA<PinnedDownloadException>().having(
          (e) => e.failure,
          'failure',
          PinnedDownloadFailure.mismatch,
        ),
      ),
    );
    expect(part().existsSync(), isFalse);
    expect(File(savePath).existsSync(), isFalse);
  });

  test('a stream that ends early keeps what came, to resume', () async {
    handler = (r) async => r.response.add(body.sublist(0, 12000));
    await expectLater(
      PinnedDownloader().download(pinned(), savePath),
      throwsA(
        isA<PinnedDownloadException>().having(
          (e) => e.failure,
          'failure',
          PinnedDownloadFailure.network,
        ),
      ),
    );
    expect(part().lengthSync(), 12000);
    handler = serveWithRanges;
    final file = await PinnedDownloader().download(pinned(), savePath);
    expect(file.readAsBytesSync(), body);
  });

  test('an error page is refused and nothing is kept', () async {
    handler = (r) async {
      r.response.statusCode = 404;
      r.response.write('not here');
    };
    await expectLater(
      PinnedDownloader().download(pinned(), savePath),
      throwsA(
        isA<PinnedDownloadException>().having(
          (e) => e.failure,
          'failure',
          PinnedDownloadFailure.refused,
        ),
      ),
    );
    expect(File(savePath).existsSync(), isFalse);
  });

  test('stopping it deletes what arrived', () async {
    final cancel = DownloadCancelToken()..cancel();
    await expectLater(
      PinnedDownloader().download(pinned(), savePath, cancel: cancel),
      throwsA(isA<PinnedDownloadCancelled>()),
    );
    expect(part().existsSync(), isFalse);
  });

  test('a file already in place and intact is not fetched again', () async {
    File(savePath).writeAsBytesSync(body);
    await PinnedDownloader().download(pinned(), savePath);
    expect(ranges, isEmpty);
  });

  test('a file in place but altered is fetched again', () async {
    File(savePath).writeAsBytesSync(Uint8List(body.length));
    final file = await PinnedDownloader().download(pinned(), savePath);
    expect(file.readAsBytesSync(), body);
    expect(ranges, [null]);
  });
}

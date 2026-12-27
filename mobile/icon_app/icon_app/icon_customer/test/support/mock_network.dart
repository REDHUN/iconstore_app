import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:icon_customer/core/network_client.dart';

class MockAdapter implements HttpClientAdapter {
  MockAdapter(this.respond);

  final Future<ResponseBody> Function(RequestOptions) respond;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => respond(options);

  @override
  void close({bool force = false}) {}
}

Future<T> runWithClient<T>(
  Future<T> Function() run,
  MockAdapter Function() create,
) async {
  final original = networkClient.httpClientAdapter;
  networkClient.httpClientAdapter = create();
  try {
    return await run();
  } finally {
    networkClient.httpClientAdapter = original;
  }
}

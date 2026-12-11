import 'dart:async';

import 'package:api_flutter/core/network/network_service.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  late StreamController<List<ConnectivityResult>> connectivity;
  late NetworkService service;
  late int probeCalls;
  late bool probeResult;

  setUp(() {
    connectivity = StreamController<List<ConnectivityResult>>.broadcast();
    probeCalls = 0;
    probeResult = false;
    service = NetworkService(
      connectivityStream: connectivity.stream,
      probe: () async {
        probeCalls += 1;
        return probeResult;
      },
      pollInterval: const Duration(hours: 1),
    );
    Get.put<NetworkService>(service);
  });

  tearDown(() async {
    Get.reset();
    await connectivity.close();
  });

  test('follows the probe result after the first check', () async {
    await service.recheck();

    expect(service.isOnline.value, isFalse);
    expect(probeCalls, isPositive);
  });

  test('flips online when connectivity changes and the probe passes', () async {
    await service.recheck();
    expect(service.isOnline.value, isFalse);

    probeResult = true;
    connectivity.add(const <ConnectivityResult>[ConnectivityResult.wifi]);
    await Future<void>.delayed(const Duration(milliseconds: 20));

    expect(service.isOnline.value, isTrue);
  });

  test('flips offline again when the probe fails on a later check', () async {
    probeResult = true;
    await service.recheck();
    expect(service.isOnline.value, isTrue);

    probeResult = false;
    await service.recheck();

    expect(service.isOnline.value, isFalse);
  });

  test('never runs two probes at once', () async {
    final completers = <Completer<bool>>[];
    final blocking = NetworkService(
      connectivityStream: const Stream.empty(),
      probe: () {
        final completer = Completer<bool>();
        completers.add(completer);
        return completer.future;
      },
      pollInterval: const Duration(hours: 1),
    );
    Get.put<NetworkService>(blocking);

    final first = blocking.recheck();
    final second = blocking.recheck();

    expect(second, same(first));
    expect(completers, hasLength(1));
    completers.single.complete(true);
    expect(await first, isTrue);

    Get.reset();
  });
}

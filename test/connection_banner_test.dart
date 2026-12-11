import 'package:api_flutter/core/network/network_service.dart';
import 'package:api_flutter/presentation/widgets/connection_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const String _offlineText = 'لا يوجد اتصال، التغييرات تُحفظ على الجهاز';
const String _backOnlineText = 'تمت استعادة الاتصال، جارٍ المزامنة…';

NetworkService _bannerNetwork(bool online) {
  final network = NetworkService(
    connectivityStream: const Stream.empty(),
    probe: () async => online,
  );
  network.isOnline.value = online;
  return network;
}

Future<void> _pumpBanner(WidgetTester tester, NetworkService network) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: GlobalConnectionBanner(
          network: network,
          child: const Scaffold(body: Center(child: Text('المحتوى'))),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('hides the banner while everything is online', (tester) async {
    await _pumpBanner(tester, _bannerNetwork(true));

    expect(find.text(_offlineText), findsNothing);
    expect(find.text(_backOnlineText), findsNothing);
    expect(find.text('المحتوى'), findsOneWidget);
  });

  testWidgets('shows the offline banner while the probe fails', (tester) async {
    await _pumpBanner(tester, _bannerNetwork(false));

    expect(find.text(_offlineText), findsOneWidget);
    expect(find.text('المحتوى'), findsOneWidget);
  });

  testWidgets('shows the green notice briefly after coming back online', (
    tester,
  ) async {
    final network = _bannerNetwork(false);
    await _pumpBanner(tester, network);
    expect(find.text(_offlineText), findsOneWidget);

    network.isOnline.value = true;
    await tester.pump();

    expect(find.text(_backOnlineText), findsOneWidget);
    expect(find.text(_offlineText), findsNothing);

    await tester.pump(const Duration(seconds: 4));

    expect(find.text(_backOnlineText), findsNothing);
  });

  testWidgets('shows the offline banner again after dropping back', (
    tester,
  ) async {
    final network = _bannerNetwork(true);
    await _pumpBanner(tester, network);

    network.isOnline.value = false;
    await tester.pump();

    expect(find.text(_offlineText), findsOneWidget);
  });
}

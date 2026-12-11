import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:get/get.dart';

import '../constants/api_constants.dart';

/// Watches connectivity and verifies real internet access.
///
/// connectivity_plus only reports the state of the device's network
/// interface, which says nothing about whether the API host is reachable.
/// [recheck] therefore also sends an HTTP HEAD request to the API host and
/// treats any response below 500 as proof of a working connection.
class NetworkService extends GetxService {
  /// Creates the service.
  ///
  /// [connectivityStream] and [probe] are injectable so tests can feed fake
  /// connectivity changes and probe results; production keeps the defaults.
  NetworkService({
    Stream<List<ConnectivityResult>>? connectivityStream,
    Future<bool> Function()? probe,
    this.pollInterval = const Duration(seconds: 30),
    this.probeTimeout = const Duration(seconds: 5),
  }) : _connectivitySource = connectivityStream,
       _probeFn = probe;

  /// How often the reachability probe runs even without connectivity events.
  final Duration pollInterval;

  /// Timeout applied to the reachability probe.
  final Duration probeTimeout;

  /// True when the latest probe reached the API host.
  final RxBool isOnline = true.obs;

  final Stream<List<ConnectivityResult>>? _connectivitySource;
  final Future<bool> Function()? _probeFn;

  StreamSubscription<List<ConnectivityResult>>? _subscription;
  Timer? _pollTimer;
  Future<bool>? _checkInFlight;

  @override
  void onInit() {
    super.onInit();
    final stream = _connectivitySource ?? Connectivity().onConnectivityChanged;
    _subscription = stream.listen((_) => recheck());
    _pollTimer = Timer.periodic(pollInterval, (_) => recheck());
    unawaited(recheck());
  }

  @override
  void onClose() {
    _subscription?.cancel();
    _pollTimer?.cancel();
    super.onClose();
  }

  /// Runs a reachability probe and updates [isOnline].
  ///
  /// Checks never run concurrently: while one is in flight the others return
  /// the same future instead of starting a second probe.
  Future<bool> recheck() {
    final inFlight = _checkInFlight;
    if (inFlight != null) {
      return inFlight;
    }
    final check = _performCheck().whenComplete(() => _checkInFlight = null);
    _checkInFlight = check;
    return check;
  }

  Future<bool> _performCheck() async {
    final probe = _probeFn ?? _probeApiHost;
    final online = await probe();
    isOnline.value = online;
    return online;
  }

  /// Sends an HTTP HEAD request to the API host. Any response below 500
  /// proves the host is reachable; network errors and 5xx do not.
  Future<bool> _probeApiHost() async {
    final dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        connectTimeout: probeTimeout,
        receiveTimeout: probeTimeout,
        sendTimeout: probeTimeout,
        // 4xx responses still prove the server answered, so they count as
        // being online.
        validateStatus: (int? code) => code != null && code < 500,
      ),
    );
    try {
      await dio.request<dynamic>(
        '/',
        options: Options(method: 'HEAD'),
      );
      return true;
    } on DioException {
      return false;
    }
  }
}

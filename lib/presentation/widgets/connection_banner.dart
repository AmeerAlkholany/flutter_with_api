import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/network/network_service.dart';

/// شريط الاتصال العالمي: أحمر أثناء الانقطاع، وأخضر لثوانٍ قليلة بعد عودة
/// الاتصال، ويختفي تماماً ما دام كل شيء على ما يرام.
///
/// يُحقن عبر `GetMaterialApp(builder:)` ليظهر فوق كل الشاشات، ويستمع إلى
/// [NetworkService.isOnline] دون أن يحمل أي منطق أعمال.
class GlobalConnectionBanner extends StatefulWidget {
  const GlobalConnectionBanner({required this.child, super.key, this.network});

  /// محتوى التطبيق الذي يُعرض تحت الشريط.
  final Widget child;

  /// الخدمة المراقبة؛ يعتمد افتراضياً على Get.find، وتُمرَّر يدوياً في
  /// الاختبارات.
  final NetworkService? network;

  @override
  State<GlobalConnectionBanner> createState() => _GlobalConnectionBannerState();
}

class _GlobalConnectionBannerState extends State<GlobalConnectionBanner> {
  /// مدة ظهور شريط "تمت استعادة الاتصال" الأخضر قبل اختفائه.
  static const Duration _onlineNoticeDuration = Duration(seconds: 3);

  Worker? _statusWorker;
  Timer? _hideTimer;
  bool _showOnlineNotice = false;

  NetworkService get _network => widget.network ?? Get.find<NetworkService>();

  @override
  void initState() {
    super.initState();
    _statusWorker = ever<bool>(_network.isOnline, _handleOnlineChanged);
  }

  @override
  void dispose() {
    _statusWorker?.dispose();
    _hideTimer?.cancel();
    super.dispose();
  }

  void _handleOnlineChanged(bool online) {
    if (!mounted) {
      return;
    }
    _hideTimer?.cancel();
    if (online) {
      setState(() => _showOnlineNotice = true);
      _hideTimer = Timer(_onlineNoticeDuration, () {
        if (mounted) {
          setState(() => _showOnlineNotice = false);
        }
      });
    } else {
      setState(() => _showOnlineNotice = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Obx(() {
      final online = _network.isOnline.value;
      final visible = !online || _showOnlineNotice;

      return Stack(
        children: <Widget>[
          widget.child,
          if (visible)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Material(
                color: online
                    ? const Color(0xFF15803D)
                    : theme.colorScheme.error,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(
                          online ? Icons.cloud_done_outlined : Icons.cloud_off,
                          color: Colors.white,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            online
                                ? 'تمت استعادة الاتصال، جارٍ المزامنة…'
                                : 'لا يوجد اتصال، التغييرات تُحفظ على الجهاز',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }
}

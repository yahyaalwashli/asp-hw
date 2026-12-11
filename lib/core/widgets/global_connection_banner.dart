import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../network/network_service.dart';

class GlobalConnectionBanner extends StatelessWidget {
  final Widget child;

  const GlobalConnectionBanner({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final network = Get.find<NetworkService>();

    return Column(
      children: [
        Obx(() {
          final online = network.isOnline.value;
          final syncing = network.isSyncingGlobal.value;
          final checking = network.isChecking.value;

          if (online && !syncing) {
            return const SizedBox.shrink();
          }

          final Color bgColor;
          final IconData icon;
          final String text;

          if (!online) {
            bgColor = Colors.red.shade700;
            icon = Icons.wifi_off_rounded;
            text = 'وضع غير متصل (Offline-First) — يتم الحفظ محلياً';
          } else {
            bgColor = Colors.blue.shade700;
            icon = Icons.sync_rounded;
            text = 'جاري مزامنة البيانات مع الخادم...';
          }

          return Material(
            color: bgColor,
            child: SafeArea(
              bottom: false,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                child: Row(
                  children: [
                    Icon(icon, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        text,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (!online)
                      InkWell(
                        onTap: checking ? null : () => network.checkNow(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          child: checking
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'فحص',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    decoration: TextDecoration.underline,
                                    decorationColor: Colors.white,
                                  ),
                                ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        }),
        Expanded(child: child),
      ],
    );
  }
}

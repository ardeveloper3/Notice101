import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class NoticesScreen extends StatelessWidget {
  const NoticesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('notices'.tr()),
        actions: [
          IconButton(
            onPressed: () {
              if (context.locale.languageCode == 'en') {
                context.setLocale(const Locale('bn'));
              } else {
                context.setLocale(const Locale('en'));
              }
            },
            icon: const Icon(Icons.language),
            tooltip: 'Toggle Language',
          ),
        ],
      ),
      body: Center(child: Text('no_notices_yet'.tr())),
    );
  }
}

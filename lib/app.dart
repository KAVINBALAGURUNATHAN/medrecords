import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/share_in/presentation/incoming_share_handler.dart';
import 'features/timeline/presentation/timeline_screen.dart';

class MedRecordsApp extends StatelessWidget {
  const MedRecordsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Medical Records',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      // Files shared from other apps open the import flow on this navigator.
      home: const IncomingShareHandler(child: TimelineScreen()),
    );
  }
}

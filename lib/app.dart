import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'features/timeline/presentation/timeline_screen.dart';

class MedRecordsApp extends StatelessWidget {
  const MedRecordsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Medical Records',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const TimelineScreen(),
    );
  }
}

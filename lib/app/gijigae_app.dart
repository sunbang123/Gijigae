import 'package:flutter/material.dart';

import 'router.dart';
import 'theme.dart';

class GijigaeApp extends StatelessWidget {
  const GijigaeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: '기지개',
      debugShowCheckedModeBanner: false,
      theme: GijigaeTheme.light,
      routerConfig: appRouter,
    );
  }
}

import 'package:flutter/material.dart';

class AppShadows {
  static const BoxShadow none = BoxShadow(
    color: Colors.transparent,
    offset: Offset(0, 0),
    blurRadius: 0,
    spreadRadius: 0,
  );

  static final BoxShadow level1 = BoxShadow(
    color: Colors.black.withValues(alpha: 0.05),
    offset: const Offset(0, 1),
    blurRadius: 2,
    spreadRadius: 0,
  );

  static final List<BoxShadow> level2 = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.1),
      offset: const Offset(0, 1),
      blurRadius: 3,
      spreadRadius: 0,
    ),
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.1),
      offset: const Offset(0, 1),
      blurRadius: 2,
      spreadRadius: -1,
    ),
  ];

  static final List<BoxShadow> level3 = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.1),
      offset: const Offset(0, 4),
      blurRadius: 6,
      spreadRadius: -1,
    ),
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.1),
      offset: const Offset(0, 2),
      blurRadius: 4,
      spreadRadius: -2,
    ),
  ];

  static final List<BoxShadow> level4 = [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.1),
      offset: const Offset(0, 10),
      blurRadius: 15,
      spreadRadius: -3,
    ),
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.1),
      offset: const Offset(0, 4),
      blurRadius: 6,
      spreadRadius: -4,
    ),
  ];
}

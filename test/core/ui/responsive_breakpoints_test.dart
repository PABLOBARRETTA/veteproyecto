import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:veteproyecto/core/ui/responsive_breakpoints.dart';

void main() {
  group('Breakpoints', () {
    test('should have correct constant values', () {
      expect(Breakpoints.mobile, 768);
      expect(Breakpoints.tablet, 1024);
    });
  });

  group('Breakpoints extension on BuildContext', () {
    testWidgets('isMobile should return true for width < 768', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(767, 1000)),
            child: Builder(
              builder: (context) {
                expect(context.isMobile, true);
                expect(context.isTablet, false);
                expect(context.isDesktop, false);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
    });

    testWidgets('isTablet should return true for width 768-1023',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(800, 1000)),
            child: Builder(
              builder: (context) {
                expect(context.isMobile, false);
                expect(context.isTablet, true);
                expect(context.isDesktop, false);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
    });

    testWidgets('isDesktop should return true for width >= 1024',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(1920, 1080)),
            child: Builder(
              builder: (context) {
                expect(context.isMobile, false);
                expect(context.isTablet, false);
                expect(context.isDesktop, true);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
    });

    testWidgets('edge case: exactly 768px should be tablet', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(768, 1000)),
            child: Builder(
              builder: (context) {
                expect(context.isMobile, false);
                expect(context.isTablet, true);
                expect(context.isDesktop, false);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
    });

    testWidgets('edge case: exactly 1024px should be desktop', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(1024, 1000)),
            child: Builder(
              builder: (context) {
                expect(context.isMobile, false);
                expect(context.isTablet, false);
                expect(context.isDesktop, true);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
    });
  });
}

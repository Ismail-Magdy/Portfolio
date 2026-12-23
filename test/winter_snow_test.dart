import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ismailmagdy/portfolio/presentation/components/winter_snow/snow_surface_registry.dart';
import 'package:ismailmagdy/portfolio/presentation/components/winter_snow/winter_snow_overlay.dart';
import 'package:ismailmagdy/portfolio/presentation/components/winter_snow/snow_physics_controller.dart';
import 'package:ismailmagdy/portfolio/presentation/components/winter_snow/winter_season_helper.dart';

void main() {
  group('WinterSeasonHelper.isWinter', () {
    bool w(int m, int d) => WinterSeasonHelper.isWinter(
      DateTime(2026, m, d),
      forceEnableForDebug: false,
    );

    test('boundaries', () {
      expect(w(12, 20), isFalse);
      expect(w(12, 21), isTrue);
      expect(w(12, 31), isTrue);
      expect(w(1, 1), isTrue);
      expect(w(2, 28), isTrue);
      expect(w(3, 20), isTrue);
      expect(w(3, 21), isFalse);
      expect(w(7, 15), isFalse);
    });

    test('debug force', () {
      expect(
        WinterSeasonHelper.isWinter(
          DateTime(2026, 7, 1),
          forceEnableForDebug: true,
        ),
        isTrue,
      );
    });
  });

  testWidgets('overlay accumulates, passes taps through, makes snowballs', (
    tester,
  ) async {
    WinterSeasonHelper.forceEnableForDebug = true;
    addTearDown(() => WinterSeasonHelper.forceEnableForDebug = false);
    final c = SnowPhysicsController.instance;
    var taps = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Stack(
          children: [
            Positioned(
              left: 100,
              top: 300,
              child: SnowSurface(
                id: "box",
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => taps++,
                  child: const SizedBox(width: 200, height: 60),
                ),
              ),
            ),
            const Positioned.fill(child: WinterSnowOverlay()),
          ],
        ),
      ),
    );

    c.setEnabled(true);
    for (var i = 0; i < 1200; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final box = c.visiblePiles.firstWhere((v) => v.rect.left == 100);
    expect(box.pile.isEmpty, isFalse);
    expect(tester.takeException(), isNull);

    // A tap in the middle of the box (no snow there) reaches the page.
    await tester.tapAt(const Offset(200, 340));
    expect(taps, 1);

    // Press on the floor snow, drag and throw: a ball is made and flies.
    final floorX = c.size.width / 2;
    final h = c.visiblePiles.last.pile.heightAt(floorX);
    expect(h, greaterThan(2.5));
    final g = await tester.startGesture(Offset(floorX, c.size.height - h / 2));
    await tester.pump(const Duration(milliseconds: 16));
    expect(c.balls, hasLength(1));
    for (var i = 1; i <= 6; i++) {
      await g.moveBy(
        const Offset(-30, -40),
        timeStamp: Duration(milliseconds: 16 * i),
      );
      await tester.pump(const Duration(milliseconds: 16));
    }
    await g.up(timeStamp: const Duration(milliseconds: 16 * 7));
    await tester.pump(const Duration(milliseconds: 16));
    expect(c.balls.single.isHeld, isFalse);
    expect(c.balls.single.vel.dy, lessThan(0));

    for (var i = 0; i < 400; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(tester.takeException(), isNull);

    c.clearSnow();
    expect(c.balls, isEmpty);
    c.setEnabled(false);
    await tester.pump();
  });

  group('SnowPile', () {
    test('deposit respects tapered cap, absorb conserves', () {
      final pile = SnowPile(200, 10);
      for (var i = 0; i < 500; i++) {
        pile.deposit(100, 3);
      }
      for (var i = 0; i < pile.cols; i++) {
        expect(pile.heights[i], lessThanOrEqualTo(pile.capAt(i) + 1e-4));
      }
      expect(pile.heightAt(100), closeTo(10, 0.5));
      expect(pile.heightAt(0.5), lessThan(3));

      final before = pile.heights.fold<double>(0, (a, b) => a + b);
      final taken = pile.absorb(100, 15, 200);
      final after = pile.heights.fold<double>(0, (a, b) => a + b);
      expect(taken, closeTo(200, 1e-3));
      expect((before - after) * SnowPile.colW, closeTo(taken, 0.5));
    });

    test('resize keeps the shape', () {
      final pile = SnowPile(100, 10)..deposit(50, 4);
      final peak = pile.heightAt(50);
      pile.resize(200);
      expect(pile.cols, 40);
      expect(pile.heightAt(100), closeTo(peak, 1.5));
    });
  });
}

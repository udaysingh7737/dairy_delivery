@TestOn('browser')
/// Layout smoke test for the restyled Dashboard, Demand and Offers pages. These import web-only
/// code (CSV download), so run it with: flutter test --platform chrome test/admin_screens_test.dart
library;

import 'package:admin_panel/app/di.dart';
import 'package:admin_panel/core/data/admin_repository.dart';
import 'package:admin_panel/features/dashboard/dashboard_page.dart';
import 'package:admin_panel/features/demand/demand_page.dart';
import 'package:admin_panel/features/offers/offers_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared/shared.dart';

/// Fixed data standing in for Supabase, so the three restyled admin pages can be laid out
/// at several widths. Any RenderFlex overflow fails the test.
class _FakeRepo extends Fake implements AdminRepository {
  @override
  Stream<List<Order>> ordersOn(String date) => Stream.value([
    for (var i = 0; i < 12; i++)
      Order(
        id: '${date}_$i',
        date: date,
        uid: 'u$i',
        customerName: 'C$i',
        routeId: i < 8 ? 'a' : 'b',
        status: i < 4 ? OrderStatus.delivered : (i == 4 ? OrderStatus.notDelivered : (i == 5 ? OrderStatus.needsReview : OrderStatus.scheduled)),
        items: [
          const OrderItem(productId: 'cow', name: 'Cow Milk', unit: '500 ml', qty: 2, unitPaise: 3000),
          if (i.isEven) const OrderItem(productId: 'curd', name: 'Curd', unit: '400 g', qty: 1, unitPaise: 4000),
        ],
        totalPaise: 6000,
      ),
  ]);

  @override
  Stream<List<DeliveryRoute>> routes() => Stream.value(const [DeliveryRoute(id: 'a', name: 'Route A'), DeliveryRoute(id: 'b', name: 'Route B')]);

  @override
  Stream<Demand?> demand(String date) => Stream.value(null);

  @override
  Stream<OpsSettings> settings() => Stream.value(const OpsSettings());

  @override
  Stream<List<Offer>> offers() => Stream.value(const [
    Offer(id: 'o1', type: 'recharge_bonus', title: '₹100 bonus on ₹2,000', params: {'minRechargePaise': 200000, 'bonusPaise': 10000}, startDate: '2020-01-01', endDate: '2099-12-31', perCustomerLimit: 1),
    Offer(id: 'o2', type: 'intro_price', title: 'First 7 days at ₹1', params: {'days': 7, 'unitPricePaise': 100}, newCustomersOnly: true, startDate: '2020-01-01', endDate: '2099-12-31'),
  ]);

  @override
  Stream<List<OfferRedemption>> redemptions() => Stream.value(const [
    OfferRedemption(id: 'o1_u1', offerId: 'o1', uid: 'u1', count: 1, totalDiscountPaise: 10000),
    OfferRedemption(id: 'o2_u1', offerId: 'o2', uid: 'u1', count: 3, totalDiscountPaise: 20000),
  ]);
}

void main() {
  setUp(() {
    if (getIt.isRegistered<AdminRepository>()) getIt.unregister<AdminRepository>();
    getIt.registerSingleton<AdminRepository>(_FakeRepo());
  });

  for (final (name, page) in [('dashboard', const DashboardPage()), ('demand', const DemandPage()), ('offers', const OffersPage())]) {
    for (final width in [1440.0, 1000.0, 700.0]) {
      testWidgets('$name lays out at $width px', (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        // Tests draw in the Ahem font (every letter a full-width square, about 1.6x wider than Poppins),
        // so shrink the text to get roughly the real line wrapping.
        tester.platformDispatcher.textScaleFactorTestValue = 0.62;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(MaterialApp(theme: AppTheme.light(), home: Scaffold(body: page)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);
      });
    }
  }
}

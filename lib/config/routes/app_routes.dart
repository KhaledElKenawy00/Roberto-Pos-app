import 'package:go_router/go_router.dart';
import '../../features/billing/presentation/pages/home_page.dart';
import '../../features/product/presentation/pages/product_list_page.dart';
import '../../features/product/presentation/pages/add_product_page.dart';
import '../../features/product/presentation/pages/edit_product_page.dart';
import '../../features/inventory/presentation/pages/inventory_list_page.dart';
import '../../features/inventory/presentation/pages/add_inventory_item_page.dart';
import '../../features/inventory/presentation/pages/transaction_logs_page.dart';
import '../../features/inventory/presentation/pages/stock_remainder_page.dart';
import '../../features/inventory/presentation/pages/sales_summary_page.dart';
import '../../features/shop/presentation/pages/shop_details_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/billing/presentation/pages/scanner_page.dart';
import '../../features/billing/presentation/pages/checkout_page.dart';
import '../../features/product/domain/entities/product.dart';

final router = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const HomePage(),
      routes: [
        GoRoute(
          path: 'scanner',
          builder: (context, state) => const ScannerPage(),
        ),
        GoRoute(
          path: 'checkout',
          builder: (context, state) => const CheckoutPage(),
        ),
      ],
    ),
    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsPage(),
    ),
    GoRoute(
      path: '/products',
      builder: (context, state) => const ProductListPage(),
      routes: [
        GoRoute(
          path: 'add',
          builder: (context, state) => const AddProductPage(),
        ),
        GoRoute(
          path: 'edit/:id',
          builder: (context, state) {
            final product = state.extra as Product?;
            if (product == null) {
              // If we land here without extra (e.g. deep link), go back to products for now.
              return const ProductListPage();
            }
            return EditProductPage(product: product);
          },
        ),
      ],
    ),
    GoRoute(
      path: '/shop',
      builder: (context, state) => const ShopDetailsPage(),
    ),
    GoRoute(
      path: '/inventory',
      builder: (context, state) => const InventoryListPage(),
      routes: [
        GoRoute(
          path: 'add',
          builder: (context, state) => const AddInventoryItemPage(),
        ),
      ],
    ),
    GoRoute(
      path: '/transactions',
      builder: (context, state) => const TransactionLogsPage(),
    ),
    GoRoute(
      path: '/stock-remaining',
      builder: (context, state) => const StockRemainderPage(),
    ),
    GoRoute(
      path: '/sales-summary',
      builder: (context, state) => const SalesSummaryPage(),
    ),
  ],
);

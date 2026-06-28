import 'package:go_router/go_router.dart';

import '../features/bills/add_bill_screen.dart';
import '../features/bills/bill_screen.dart';
import '../features/budgets/add_budget_screen.dart';
import '../features/budgets/budget_screen.dart';
import '../features/categories/add_category_screen.dart';
import '../features/categories/category_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/export/export_screen.dart';
import '../features/main/main_shell_screen.dart';
import '../features/reports/report_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/splash/splash_screen.dart';
import '../features/transactions/add_transaction_screen.dart';
import '../features/transactions/transaction_detail_screen.dart';
import '../features/transactions/transaction_list_screen.dart';
import '../features/wallets/add_wallet_screen.dart';
import '../features/wallets/wallet_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const SplashScreen()),

    ShellRoute(
      builder: (context, state, child) {
        return MainShellScreen(currentLocation: state.uri.path, child: child);
      },
      routes: [
        GoRoute(
          path: '/dashboard',
          builder: (context, state) => const DashboardScreen(),
        ),
        GoRoute(
          path: '/transactions',
          builder: (context, state) => const TransactionListScreen(),
        ),
        GoRoute(
          path: '/budgets',
          builder: (context, state) => const BudgetScreen(),
        ),
        GoRoute(
          path: '/reports',
          builder: (context, state) => const ReportScreen(),
        ),
      ],
    ),

    GoRoute(
      path: '/settings',
      builder: (context, state) => const SettingsScreen(),
    ),

    GoRoute(path: '/export', builder: (context, state) => const ExportScreen()),

    GoRoute(
      path: '/transactions/add',
      builder: (context, state) => const AddTransactionScreen(),
    ),
    GoRoute(
      path: '/transactions/:id/edit',
      builder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '');

        if (id == null) {
          return const TransactionListScreen();
        }

        return AddTransactionScreen(transactionId: id);
      },
    ),
    GoRoute(
      path: '/transactions/:id',
      builder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '');

        if (id == null) {
          return const TransactionListScreen();
        }

        return TransactionDetailScreen(transactionId: id);
      },
    ),

    GoRoute(
      path: '/budgets/add',
      builder: (context, state) => const AddBudgetScreen(),
    ),

    GoRoute(
      path: '/wallets',
      builder: (context, state) => const WalletScreen(),
    ),
    GoRoute(
      path: '/wallets/add',
      builder: (context, state) => const AddWalletScreen(),
    ),
    GoRoute(
      path: '/wallets/:id/edit',
      builder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '');

        if (id == null) {
          return const WalletScreen();
        }

        return AddWalletScreen(walletId: id);
      },
    ),

    GoRoute(
      path: '/categories',
      builder: (context, state) => const CategoryScreen(),
    ),
    GoRoute(
      path: '/categories/add',
      builder: (context, state) => const AddCategoryScreen(),
    ),
    GoRoute(
      path: '/categories/:id/edit',
      builder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '');

        if (id == null) {
          return const CategoryScreen();
        }

        return AddCategoryScreen(categoryId: id);
      },
    ),

    GoRoute(path: '/bills', builder: (context, state) => const BillScreen()),
    GoRoute(
      path: '/bills/add',
      builder: (context, state) => const AddBillScreen(),
    ),
  ],
);

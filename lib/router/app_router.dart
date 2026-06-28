import 'package:go_router/go_router.dart';

import '../features/budgets/budget_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/reports/report_screen.dart';
import '../features/splash/splash_screen.dart';
import '../features/transactions/add_transaction_screen.dart';
import '../features/transactions/transaction_detail_screen.dart';
import '../features/transactions/transaction_list_screen.dart';

final GoRouter appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (context, state) => const SplashScreen()),
    GoRoute(
      path: '/dashboard',
      builder: (context, state) => const DashboardScreen(),
    ),
    GoRoute(
      path: '/transactions',
      builder: (context, state) => const TransactionListScreen(),
    ),
    GoRoute(
      path: '/transactions/add',
      builder: (context, state) => const AddTransactionScreen(),
    ),
    GoRoute(
      path: '/transactions/:id',
      builder: (context, state) {
        final id = int.parse(state.pathParameters['id']!);

        return TransactionDetailScreen(transactionId: id);
      },
    ),
    GoRoute(
      path: '/transactions/:id/edit',
      builder: (context, state) {
        final id = int.parse(state.pathParameters['id']!);

        return AddTransactionScreen(transactionId: id);
      },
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
);

import '../../profile/presentation/profile_screen.dart';
import 'package:flutter/material.dart';
import '../../../app/app_dependencies.dart';
import '../domain/account_repository.dart';
import 'account_view_model.dart';
import '../../admin/presentation/admin_dashboard.dart';
import 'provider_dashboard.dart';
import 'offer_editor.dart';
import '../../auth/presentation/login_screen.dart';
import '../../home/presentation/customer_home.dart';

class RoleHome extends StatefulWidget {
  const RoleHome({super.key, required this.repository});
  final AccountRepository repository;
  @override
  State<RoleHome> createState() => _RoleHomeState();
}

class _RoleHomeState extends State<RoleHome> {
  late final model = AccountViewModel(widget.repository)..addListener(changed);
  late Future<AccountOverview> data = model.load();
  void changed() {
    if (mounted) setState(() {});
  }

  void reload() {
    setState(() => data = model.load());
  }

  @override
  void dispose() {
    model.dispose();
    super.dispose();
  }

  Future<void> action(Future<bool?> Function() command) async {
    final success = await command();
    if (!mounted) return;
    if (success == true) {
      reload();
    } else if (model.error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(model.error!)));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('لوحة التحكم'),
      actions: [
        if (AppScope.of(context).profile != null)
          IconButton(
            tooltip: 'الملف الشخصي',
            icon: const Icon(Icons.person_outline),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      ProfileScreen(repository: AppScope.of(context).profile!),
                ),
              );
              if (mounted) reload();
            },
          ),
        IconButton(onPressed: reload, icon: const Icon(Icons.refresh)),
        IconButton(
          onPressed: () async {
            await model.logout();
            if (context.mounted) {
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            }
          },
          icon: const Icon(Icons.logout),
        ),
      ],
    ),
    body: FutureBuilder<AccountOverview>(
      future: data,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: TextButton(
              onPressed: reload,
              child: Text('${snapshot.error}\nإعادة المحاولة'),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final overview = snapshot.requireData;
        if (!overview.account.isActive) {
          return const Center(
            child: Text('حسابك قيد المراجعة. حدّث الصفحة بعد موافقة الإدارة.'),
          );
        }
        if (overview.account.isCustomer) {
          return Center(
            child: FilledButton(
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      CustomerHome(repository: AppScope.of(context).customer),
                ),
              ),
              child: const Text('تصفح الوجبات'),
            ),
          );
        }
        final admin = overview.account.isAdmin;
        if (!admin) {
          return ProviderDashboard(
            overview: overview,
            busy: model.busy,
            onRefresh: () async {
              reload();
              await data;
            },
            onEdit: (offer) async {
              final saved = await Navigator.of(context).push<bool>(
                MaterialPageRoute(
                  builder: (_) => OfferEditor(
                    repository: widget.repository,
                    existing: offer,
                  ),
                ),
              );
              if (saved == true && mounted) reload();
            },
            onToggle: (offer, published) =>
                action(() => model.setPublished(offer, published)),
            onTransition: (order, value) =>
                action(() => model.transition(order, value)),
          );
        }
        return AdminDashboard(repository: AppScope.of(context).admin);
      },
    ),
  );
}

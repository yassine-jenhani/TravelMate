import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_colors.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/staff_service.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/staff_widgets.dart';

class ManageTravelersScreen extends StatefulWidget {
  const ManageTravelersScreen({super.key});

  @override
  State<ManageTravelersScreen> createState() => _ManageTravelersScreenState();
}

class _ManageTravelersScreenState extends State<ManageTravelersScreen> {
  final _service = StaffService();
  late Stream<List<UserModel>> _travelers = _service.watchTravelers();

  void _openDetails(UserModel traveler) {
    Navigator.pushNamed(
      context,
      AppRoutes.adminTravelerDetails,
      arguments: traveler.uid,
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // Defensive check; the route guard will also block unauthorized access.
    if (!auth.role.canManageTravelers) {
      return Scaffold(
        appBar: AppBar(title: const Text('Travelers')),
        body: const Center(child: Text('Access denied')),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Travelers')),
      drawer: const AppDrawer(),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          StreamBuilder<List<UserModel>>(
            stream: _travelers,
            builder: (context, snap) {
              if (snap.hasError) {
                return MessageState(
                  icon: Icons.cloud_off_rounded,
                  message: 'Could not load the travelers.',
                  actionLabel: 'Retry',
                  onAction: () =>
                      setState(() => _travelers = _service.watchTravelers()),
                );
              }
              if (!snap.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              final travelers = snap.data!;
              if (travelers.isEmpty) {
                return const MessageState(
                  icon: Icons.luggage_outlined,
                  message: 'No travelers found yet.',
                );
              }
              return StaffTable(people: travelers, onOpen: _openDetails);
            },
          ),
        ],
      ),
    );
  }
}
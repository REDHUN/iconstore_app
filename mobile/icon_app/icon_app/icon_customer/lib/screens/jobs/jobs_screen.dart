import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../common/widgets/common.dart';
import '../../common/widgets/shimmer.dart';
import '../../state/auth_state.dart';
import '../pickup/pickup_screen.dart';
import '../staff_repair/staff_repair_screen.dart';
import 'jobs_view_model.dart';
import 'widgets/job_card.dart';

class JobsScreen extends StatelessWidget {
  const JobsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => JobsViewModel()..load(),
      child: const _JobsView(),
    );
  }
}

class _JobsView extends StatelessWidget {
  const _JobsView();

  Widget _list(
    BuildContext context,
    JobsViewModel vm,
    List<dynamic> jobs, {
    required bool pickup,
  }) {
    if (jobs.isEmpty) {
      return RefreshIndicator(
        onRefresh: vm.load,
        child: ListView(
          children: const [
            SizedBox(height: 120),
            Center(child: Text('No jobs here')),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: vm.load,
      child: ListView.separated(
        padding: const EdgeInsets.all(12),
        itemCount: jobs.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) {
          final j = Map<String, dynamic>.from(jobs[i] as Map);
          return JobCard(
            job: j,
            isPickup: pickup,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => pickup
                      ? PickupScreen(id: j['id'] as int)
                      : RepairJobScreen(id: j['id'] as int),
                ),
              );
              vm.load();
            },
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.select<AuthState, Map<String, dynamic>?>(
      (a) => a.user,
    );
    final firstName = (user?['name'] ?? '').toString().split(' ').first;
    final isManager = user?['is_manager'] == true;
    final vm = context.read<JobsViewModel>();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('Hi, $firstName'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh jobs',
              onPressed: vm.load,
            ),
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'logout') context.read<AuthState>().logout();
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  enabled: false,
                  child: Text(
                    vm.serverBaseUrl,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
                const PopupMenuItem(value: 'logout', child: Text('Log out')),
              ],
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Pickups'),
              Tab(text: 'Repairs'),
            ],
          ),
        ),
        body: Consumer<JobsViewModel>(
          builder: (context, state, _) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                child: Row(
                  children: [
                    SegmentedButton<String>(
                      segments: [
                        const ButtonSegment(
                          value: 'mine',
                          label: Text('My jobs'),
                        ),
                        const ButtonSegment(
                          value: 'unassigned',
                          label: Text('Unassigned'),
                        ),
                        if (isManager)
                          const ButtonSegment(value: 'all', label: Text('All')),
                      ],
                      selected: {state.scope},
                      onSelectionChanged: (v) => state.setScope(v.first),
                    ),
                    const Spacer(),
                    FilterChip(
                      label: const Text('Today'),
                      selected: state.todayOnly,
                      onSelected: state.setTodayOnly,
                    ),
                  ],
                ),
              ),
              Expanded(
                child:
                    state.loading &&
                        state.pickups.isEmpty &&
                        state.repairs.isEmpty
                    ? const ShimmerList(count: 6)
                    : state.error != null &&
                          state.pickups.isEmpty &&
                          state.repairs.isEmpty
                    ? ErrorView(state.error!, onRetry: state.load)
                    : TabBarView(
                        children: [
                          _list(context, state, state.pickups, pickup: true),
                          _list(context, state, state.repairs, pickup: false),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

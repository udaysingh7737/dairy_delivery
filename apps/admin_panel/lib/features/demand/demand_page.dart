import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../app/di.dart';
import '../../core/data/admin_repository.dart';
import '../../core/page.dart';
import '../../core/stream_cubit.dart';
import 'demand_card.dart';

/// Tomorrow's production sheet, live until the cutoff and a locked snapshot after.
class DemandPage extends StatelessWidget {
  const DemandPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = getIt<AdminRepository>();
    return BlocProvider(
      create: (_) => StreamCubit<DemandView>(() => demandViewStream(repo)),
      child: LoadableBuilder<DemandView>(
        builder: (context, view) => AdminPage(
          title: 'Tomorrow\'s demand',
          subtitle: formatIsoDate(view.summary.date, pattern: 'EEEE, d MMMM'),
          child: SingleChildScrollView(
            child: Align(
              alignment: Alignment.topLeft,
              child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: DemandCard(view: view, showTitle: false)),
            ),
          ),
        ),
      ),
    );
  }
}

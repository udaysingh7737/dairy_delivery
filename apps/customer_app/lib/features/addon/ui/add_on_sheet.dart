import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../../app/di.dart';
import '../../../core/ist_clock.dart';
import '../../../core/widgets.dart';
import '../cubit/add_on_cubit.dart';

/// Opens the add-on sheet. Pass [initialQty] (the amount already on tomorrow's
/// order) to open it in EDIT mode: the stepper starts there and a "Remove"
/// button appears. Without it, this is a fresh one-time add from the catalogue.
Future<void> showAddOnSheet(BuildContext context, Product product, {int? initialQty}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => BlocProvider(create: (_) => AddOnCubit(getIt(), getIt(), product, initialQty: initialQty), child: const _AddOnSheet()),
);

class _AddOnSheet extends StatelessWidget {
  const _AddOnSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cubit = context.read<AddOnCubit>();
    final product = cubit.product;
    return BlocConsumer<AddOnCubit, AddOnState>(
      listenWhen: (a, b) => (b.error != null && a.error != b.error) || (b.done != AddOnDone.none && a.done == AddOnDone.none),
      listener: (context, state) {
        if (state.done == AddOnDone.removed) {
          Navigator.of(context).pop();
          showSnack('Removed ${product.name} from your order for ${formatIsoDate(state.doneFor!)}.');
        } else if (state.done == AddOnDone.saved) {
          Navigator.of(context).pop();
          showSnack('${cubit.isEdit ? 'Updated' : 'Added'} ${state.qty} × ${product.name} for ${formatIsoDate(state.doneFor!)}.');
        } else if (state.error != null) {
          showSnack(state.error!);
        }
      },
      builder: (context, state) {
        if (state.loading) return const SizedBox(height: 160, child: LoadingView());
        final tomorrow = formatIsoDate(const IstClock().tomorrow());
        return Padding(
          padding: EdgeInsets.fromLTRB(24, 4, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  ProductThumb(product.name, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(cubit.isEdit ? 'Edit tomorrow\'s order' : 'Add to tomorrow', style: theme.textTheme.titleLarge),
                        Text('$tomorrow · ${product.name}', style: theme.textTheme.bodySmall?.copyWith(color: AppTheme.mutedText)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${product.unit} · ${formatPaise(product.pricePaise)} each. One time only; paid on delivery.',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              if (state.pastCutoff)
                Card(
                  margin: EdgeInsets.zero,
                  color: theme.colorScheme.surfaceContainerHighest,
                  child: ListTile(
                    leading: const Icon(Icons.lock),
                    title: const Text('Add-ons for tomorrow are closed'),
                    subtitle: Text(
                      "It's past ${formatHHmm(state.cutoff)} — tomorrow's order is locked and already sent to the dairy. "
                      'You can add items for the next day after midnight.',
                    ),
                  ),
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton.outlined(
                      onPressed: state.qty > 1 ? () => cubit.setQty(state.qty - 1) : null,
                      icon: const Icon(Icons.remove),
                    ),
                    SizedBox(
                      width: 56,
                      child: Text('${state.qty}', textAlign: TextAlign.center, style: theme.textTheme.headlineSmall),
                    ),
                    IconButton.outlined(onPressed: state.qty < 10 ? () => cubit.setQty(state.qty + 1) : null, icon: const Icon(Icons.add)),
                  ],
                ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: state.pastCutoff || state.busy ? null : cubit.submit,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(AppTheme.buttonHeight)),
                child: state.busy
                    ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(
                        state.pastCutoff
                            ? 'Closed after ${formatHHmm(state.cutoff)}'
                            : cubit.isEdit
                            ? 'Save ${formatPaise(product.pricePaise * state.qty)}'
                            : 'Add for ${formatPaise(product.pricePaise * state.qty)}',
                      ),
              ),
              if (cubit.isEdit && !state.pastCutoff) ...[
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: state.busy ? null : cubit.remove,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remove from tomorrow\'s order'),
                  style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error, minimumSize: const Size.fromHeight(44)),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

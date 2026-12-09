import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared/shared.dart';

import '../../app/di.dart';
import '../../core/actions.dart';
import '../../core/data/admin_repository.dart';
import '../../core/money_input.dart';
import '../../core/page.dart';
import '../../core/stream_cubit.dart';
import '../../core/widgets.dart';

/// Catalogue management. Products are never deleted: old orders and
/// subscriptions point at them. Switching one off hides it from new
/// subscriptions only.
class ProductsPage extends StatelessWidget {
  const ProductsPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => StreamCubit<List<Product>>(getIt<AdminRepository>().products),
    child: AdminPage(
      title: 'Products',
      actions: [FilledButton.icon(onPressed: () => _edit(context), icon: const Icon(Icons.add), label: const Text('Add product'))],
      child: LoadableBuilder<List<Product>>(
        builder: (context, products) => products.isEmpty ? const Center(child: Text('No products yet.')) : _Table(products: products),
      ),
    ),
  );
}

Future<void> _edit(BuildContext context, [Product? product]) => showDialog<void>(
  context: context,
  builder: (_) => _ProductDialog(product: product),
);

class _Table extends StatelessWidget {
  const _Table({required this.products});

  final List<Product> products;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Card(
      margin: EdgeInsets.zero,
      child: SizedBox(
        width: double.infinity,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('Name')),
            DataColumn(label: Text('Unit')),
            DataColumn(label: Text('Price'), numeric: true),
            DataColumn(label: Text('Returnable bottle')),
            DataColumn(label: Text('Active')),
            DataColumn(label: Text('')),
          ],
          rows: [
            for (final p in products)
              DataRow(
                cells: [
                  DataCell(Text(p.name, style: TextStyle(color: p.active ? null : Theme.of(context).colorScheme.outline))),
                  DataCell(Text(p.unit)),
                  DataCell(Text(formatPaise(p.pricePaise))),
                  DataCell(Text(p.returnableBottle ? 'Yes' : '—')),
                  DataCell(
                    BusySwitch(
                      value: p.active,
                      onChanged: (v) => runAction(
                        () => getIt<FunctionsClient>().adminUpsertProduct(
                          id: p.id,
                          name: p.name,
                          unit: p.unit,
                          pricePaise: p.pricePaise,
                          active: v,
                          returnableBottle: p.returnableBottle,
                          sortOrder: p.sortOrder,
                        ),
                        success: v ? '${p.name} is on sale again' : '${p.name} switched off for new subscriptions',
                      ),
                    ),
                  ),
                  DataCell(TextButton(onPressed: () => _edit(context, p), child: const Text('Edit'))),
                ],
              ),
          ],
        ),
      ),
    ),
  );
}

class _ProductDialog extends StatefulWidget {
  const _ProductDialog({this.product});

  final Product? product;

  @override
  State<_ProductDialog> createState() => _ProductDialogState();
}

class _ProductDialogState extends State<_ProductDialog> {
  late final _name = TextEditingController(text: widget.product?.name);
  late final _unit = TextEditingController(text: widget.product?.unit);
  late final _price = TextEditingController(text: widget.product == null ? '' : paiseToRupeesInput(widget.product!.pricePaise));
  late final _sort = TextEditingController(text: '${widget.product?.sortOrder ?? 0}');
  late bool _returnable = widget.product?.returnableBottle ?? false;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _unit.dispose();
    _price.dispose();
    _sort.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final paise = parseRupeesToPaise(_price.text);
    final sort = int.tryParse(_sort.text.trim());
    if (_name.text.trim().isEmpty || _unit.text.trim().isEmpty) return setState(() => _error = 'Name and unit are required.');
    if (paise == null || paise <= 0) return setState(() => _error = 'Enter the price in rupees, e.g. 60 or 60.50.');
    if (sort == null) return setState(() => _error = 'Sort order must be a whole number.');
    setState(() {
      _saving = true;
      _error = null;
    });
    final p = widget.product;
    final ok = await runAction(
      () => getIt<FunctionsClient>().adminUpsertProduct(
        id: p?.id,
        name: _name.text.trim(),
        unit: _unit.text.trim(),
        pricePaise: paise,
        active: p?.active ?? true,
        returnableBottle: _returnable,
        sortOrder: sort,
      ),
      success: p == null ? 'Product added' : 'Product saved',
    );
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.product == null ? 'Add product' : 'Edit ${widget.product!.name}'),
    content: SizedBox(
      width: 420,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _unit,
            decoration: const InputDecoration(labelText: 'Unit', hintText: 'e.g. 500 ml'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _price,
            decoration: const InputDecoration(labelText: 'Price per unit (₹)', prefixText: '₹ '),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _sort,
            decoration: const InputDecoration(labelText: 'Sort order'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Returnable bottle'),
            value: _returnable,
            onChanged: (v) => setState(() => _returnable = v),
          ),
          if (_error != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(onPressed: _saving ? null : () => Navigator.pop(context), child: const Text('Cancel')),
      BusyButton(busy: _saving, onPressed: _save, child: const Text('Save')),
    ],
  );
}

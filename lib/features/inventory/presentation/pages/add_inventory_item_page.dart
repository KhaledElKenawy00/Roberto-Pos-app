import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/service_locator.dart' as di;
import '../../domain/entities/inventory_item.dart';
import '../../domain/usecases/inventory_usecases.dart';

class AddInventoryItemPage extends StatefulWidget {
  const AddInventoryItemPage({super.key});

  @override
  State<AddInventoryItemPage> createState() => _AddInventoryItemPageState();
}

class _AddInventoryItemPageState extends State<AddInventoryItemPage> {
  final _formKey = GlobalKey<FormState>();
  String _category = 'alcohol';
  String _name = '';
  double _quantity = 0.0;
  String _unit = 'L';
  double _price = 0.0;

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    _formKey.currentState!.save();

    final item = InventoryItem(
      id: const Uuid().v4(),
      name: _name,
      category: _category,
      quantity: _quantity,
      unit: _unit,
      pricePerUnit: _price,
    );

    final res = await di.sl<AddInventoryItemUseCase>()(item);
    res.match((l) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to add item: ${l.message}')),
      );
    }, (r) {
      context.pop();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Inventory Item'),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.chevron_left,
              size: 28, color: Theme.of(context).primaryColor),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                const Text('Category',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  items: const [
                    DropdownMenuItem(value: 'alcohol', child: Text('كحول')),
                    DropdownMenuItem(value: 'bottle', child: Text('زجاجة')),
                    DropdownMenuItem(value: 'packaging', child: Text('تغليف')),
                    DropdownMenuItem(value: 'oil', child: Text('زيت')),
                  ],
                  onChanged: (v) => setState(() => _category = v ?? 'alcohol'),
                ),
                const SizedBox(height: 16),
                const Text('Name',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  decoration:
                      const InputDecoration(hintText: 'مثال: إيثانول 95%'),
                  validator: AppValidators.required('Please enter a name'),
                  onSaved: (v) => _name = v!.trim(),
                ),
                const SizedBox(height: 16),
                const Text('Quantity',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(hintText: '0.0'),
                        validator: AppValidators.price,
                        onSaved: (v) => _quantity = double.parse(v!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: 120,
                      child: DropdownButtonFormField<String>(
                        initialValue: _unit,
                        items: const [
                          DropdownMenuItem(value: 'L', child: Text('لتر')),
                          DropdownMenuItem(value: 'pcs', child: Text('قطعة'))
                        ],
                        onChanged: (v) => setState(() => _unit = v ?? 'L'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('Price per unit',
                    style: TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(prefixText: 'ج.م '),
                  validator: AppValidators.price,
                  onSaved: (v) => _price = double.parse(v!),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor),
                    onPressed: _submit,
                    child: const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Text('إضافة صنف', style: TextStyle(fontSize: 16)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

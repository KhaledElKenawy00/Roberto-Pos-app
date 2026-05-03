import 'package:billing_app/core/widgets/input_label.dart';
import 'package:billing_app/core/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../bloc/product_bloc.dart';
import '../../domain/entities/product.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../../core/service_locator.dart' as di;
import '../../../../core/data/hive_database.dart';
import '../../../../core/utils/money_formatter.dart';
import '../../../inventory/domain/entities/inventory_item.dart';
import '../../../inventory/domain/usecases/inventory_usecases.dart';

class AddProductPage extends StatefulWidget {
  const AddProductPage({super.key});

  @override
  State<AddProductPage> createState() => _AddProductPageState();
}

class _AddProductPageState extends State<AddProductPage> {
  final _formKey = GlobalKey<FormState>();
  String _name = '';
  String _barcode = '';

  // Inventory data
  List<InventoryItem> _inventory = [];
  bool _loadingInventory = true;

  String? _alcoholId;
  double _alcoholPercent = 100.0; // percent of bottle volume

  String? _bottleId;
  double _bottleVolumeMl = 50.0; // default bottle 50 ml

  String? _packagingId;
  int _packagingCount = 1;

  String? _oilId;
  double _oilAmountMl = 0.0;

  double _expenses = 0.0; // نسريات
  double _profitPercent = 0.0;

  double _startingPrice = 0.0; // final price editable by user
  late TextEditingController _startingPriceController;
  bool _startingPriceEdited = false;

  void _scanBarcode() async {
    final result = await context.push<String>('/scanner');
    if (result != null && result.isNotEmpty) {
      setState(() {
        _barcode = result;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _loadInventory();
    _startingPriceController =
        TextEditingController(text: _finalPrice.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _startingPriceController.dispose();
    super.dispose();
  }

  Future<void> _loadInventory() async {
    setState(() => _loadingInventory = true);
    final res = await di.sl<GetInventoryItemsUseCase>()(NoParams());
    res.match((l) {
      setState(() {
        _inventory = [];
        _loadingInventory = false;
      });
    }, (r) {
      setState(() {
        _inventory = r;
        _loadingInventory = false;
        _updateStartingPriceController();
      });
    });
  }

  void _syncComputedPrice() {
    if (!_startingPriceEdited) {
      _startingPriceController.text = _finalPrice.toStringAsFixed(2);
    }
  }

  InventoryItem? _findItemById(String? id) {
    if (id == null) return null;
    try {
      return _inventory.firstWhere((e) => e.id == id);
    } catch (e) {
      return null;
    }
  }

  double _computeAlcoholCostPerBottle() {
    final alcohol = _findItemById(_alcoholId);
    if (alcohol == null) return 0.0;
    final litersPerBottle = _bottleVolumeMl / 1000.0;
    return alcohol.pricePerUnit * litersPerBottle * (_alcoholPercent / 100.0);
  }

  double _computeOilCostPerBottle() {
    final oil = _findItemById(_oilId);
    if (oil == null) return 0.0;
    final liters = _oilAmountMl / 1000.0;
    return oil.pricePerUnit * liters;
  }

  double _computeBottleCost() {
    final bottle = _findItemById(_bottleId);
    if (bottle == null) return 0.0;
    return bottle.pricePerUnit; // per piece
  }

  double _computePackagingCost() {
    final pack = _findItemById(_packagingId);
    if (pack == null) return 0.0;
    return pack.pricePerUnit * _packagingCount;
  }

  double get _totalBeforeProfit {
    return _computeAlcoholCostPerBottle() +
        _computeOilCostPerBottle() +
        _computeBottleCost() +
        _computePackagingCost() +
        _expenses;
  }

  double get _profitAmount => _totalBeforeProfit * (_profitPercent / 100.0);

  double get _finalPrice => _totalBeforeProfit + _profitAmount;

  void _submit() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      final productState = context.read<ProductBloc>().state;
      final existingProduct =
          productState.products.where((p) => p.barcode == _barcode).firstOrNull;

      if (existingProduct != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Product with barcode "$_barcode" already exists!'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final priceToUse = _startingPrice > 0 ? _startingPrice : _finalPrice;

      final product = Product(
        id: const Uuid().v4(),
        name: _name,
        barcode: _barcode,
        price: priceToUse,
      );

      // Save recipe into settingsBox under 'product_recipes'
      try {
        final box = HiveDatabase.settingsBox;
        final existing = box.get('product_recipes') as Map<dynamic, dynamic>?;
        final map = existing != null
            ? Map<String, dynamic>.from(existing)
            : <String, dynamic>{};
        map[product.id] = {
          'alcoholId': _alcoholId,
          'alcoholPercent': _alcoholPercent,
          'bottleId': _bottleId,
          'bottleVolumeMl': _bottleVolumeMl,
          'packagingId': _packagingId,
          'packagingCount': _packagingCount,
          'oilId': _oilId,
          'oilAmountMl': _oilAmountMl,
          'expenses': _expenses,
          'profitPercent': _profitPercent,
          'finalPrice': _finalPrice,
        };
        box.put('product_recipes', map);
      } catch (_) {}

      context.read<ProductBloc>().add(AddProduct(product));
      context.pop();
    }
  }

  void _updateStartingPriceController() {
    _syncComputedPrice();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.chevron_left,
                size: 28, color: Theme.of(context).primaryColor),
            onPressed: () => context.pop(),
          ),
          title: const Text('إضافة صنف',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          centerTitle: true,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const InputLabel(text: 'الباركود'),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          key: ValueKey(_barcode),
                          initialValue: _barcode,
                          decoration: const InputDecoration(
                            hintText: 'امسح أو أدخل الباركود',
                          ),
                          validator:
                              AppValidators.required('من فضلك أدخل الباركود'),
                          onSaved: (value) => _barcode = value!,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: IconButton(
                          icon: const Icon(Icons.qr_code_scanner,
                              color: AppTheme.primaryColor),
                          onPressed: _scanBarcode,
                          padding: const EdgeInsets.all(14),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text('اضغط على الأيقونة لفتح الكاميرا',
                      style: TextStyle(fontSize: 12, color: Color(0xFF4C669A))),
                  const SizedBox(height: 16),
                  const InputLabel(text: 'اسم الصنف'),
                  TextFormField(
                    decoration: const InputDecoration(
                      hintText: 'مثال: عطر مميز',
                    ),
                    textCapitalization: TextCapitalization.words,
                    validator: AppValidators.required('من فضلك أدخل الاسم'),
                    onSaved: (value) => _name = value!,
                  ),

                  const SizedBox(height: 20),
                  const InputLabel(text: 'المكونات (اختر من المخزن)'),
                  const SizedBox(height: 12),
                  // Alcohol
                  _loadingInventory
                      ? const CircularProgressIndicator()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('الكحول (اختر من المخزن)'),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              initialValue: _alcoholId,
                              items: _inventory
                                  .where((i) => i.category == 'alcohol')
                                  .map((i) => DropdownMenuItem(
                                        value: i.id,
                                        child: Text(
                                            '${i.name} (${MoneyFormatter.egp(i.pricePerUnit)})'),
                                      ))
                                  .toList(),
                              onChanged: (v) => setState(() => _alcoholId = v),
                              decoration: const InputDecoration(
                                  hintText: 'اختر الكحول'),
                            ),
                            const SizedBox(height: 8),
                            // bottle volume is taken from selected bottle in the Bottle section
                            // only ask for alcohol percent here
                            TextFormField(
                              initialValue: _alcoholPercent.toString(),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                  labelText: 'نسبة الكحول المستخدمة'),
                              validator: AppValidators.price,
                              onChanged: (v) {
                                final val = double.tryParse(v) ?? 0.0;
                                setState(() => _alcoholPercent = val);
                                _updateStartingPriceController();
                              },
                              onSaved: (v) =>
                                  _alcoholPercent = double.parse(v!),
                            ),
                            const SizedBox(height: 12),
                            const Divider(),
                          ],
                        ),

                  // Oil
                  _loadingInventory
                      ? const SizedBox.shrink()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('الزيت (اختياري)'),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              initialValue: _oilId,
                              items: _inventory
                                  .where((i) => i.category == 'oil')
                                  .map(
                                    (i) => DropdownMenuItem<String>(
                                      value: i.id,
                                      child: Text(
                                        '${i.name} (${MoneyFormatter.egp(i.pricePerUnit)})',
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) => setState(() => _oilId = v),
                              decoration: const InputDecoration(
                                hintText: 'اختر الزيت',
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              initialValue: _oilAmountMl.toString(),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                  labelText: 'كمية الزيت (مل)'),
                              validator: (v) {
                                if (v == null || v.isEmpty) return null;
                                return AppValidators.price(v);
                              },
                              onChanged: (v) {
                                final val = double.tryParse(v) ?? 0.0;
                                setState(() => _oilAmountMl = val);
                                _updateStartingPriceController();
                              },
                              onSaved: (v) => _oilAmountMl = double.parse(v!),
                            ),
                            const SizedBox(height: 12),
                            const Divider(),
                          ],
                        ),

                  // Bottle
                  _loadingInventory
                      ? const SizedBox.shrink()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('الزجاجة (اختر)'),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              initialValue: _bottleId,
                              items: _inventory
                                  .where((i) => i.category == 'bottle')
                                  .map(
                                    (i) => DropdownMenuItem<String>(
                                      value: i.id,
                                      child: Text(
                                        '${i.name} (${MoneyFormatter.egp(i.pricePerUnit)})',
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) => setState(() {
                                _bottleId = v;
                                final bottle = _findItemById(v);
                                final cap = bottle?.capacityMl;
                                if (bottle != null && cap != null && cap > 0) {
                                  _bottleVolumeMl = cap;
                                }
                                _updateStartingPriceController();
                              }),
                              decoration: const InputDecoration(
                                hintText: 'اختر الزجاجة',
                              ),
                            ),
                            // when bottle selected, set bottle volume from inventory if available
                            const SizedBox(height: 8),
                            Builder(builder: (context) {
                              final bottle = _findItemById(_bottleId);
                              final cap = bottle?.capacityMl;
                              if (bottle != null && cap != null && cap > 0) {
                                // ensure internal bottle volume is synced
                                WidgetsBinding.instance
                                    .addPostFrameCallback((_) {
                                  if (_bottleVolumeMl != cap) {
                                    setState(() => _bottleVolumeMl = cap);
                                    _updateStartingPriceController();
                                  }
                                });
                                return Text(
                                    'سعة الزجاجة: ${cap.toStringAsFixed(0)} مل');
                              }
                              return const SizedBox.shrink();
                            }),
                            const SizedBox(height: 12),
                            const Divider(),
                          ],
                        ),

                  // Packaging
                  _loadingInventory
                      ? const SizedBox.shrink()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('التغليف'),
                            const SizedBox(height: 8),
                            DropdownButtonFormField<String>(
                              initialValue: _packagingId,
                              items: _inventory
                                  .where((i) => i.category == 'packaging')
                                  .map(
                                    (i) => DropdownMenuItem<String>(
                                      value: i.id,
                                      child: Text(
                                        '${i.name} (${MoneyFormatter.egp(i.pricePerUnit)})',
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) =>
                                  setState(() => _packagingId = v),
                              decoration: const InputDecoration(
                                hintText: 'اختر التغليف',
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextFormField(
                              initialValue: _packagingCount.toString(),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: false),
                              decoration: const InputDecoration(
                                labelText: 'عدد التغليف',
                              ),
                              validator: AppValidators.required(
                                'من فضلك أدخل عدد التغليف',
                              ),
                              onChanged: (v) {
                                final val = int.tryParse(v) ?? 1;
                                setState(() => _packagingCount = val);
                                _updateStartingPriceController();
                              },
                              onSaved: (v) => _packagingCount = int.parse(v!),
                            ),
                            const SizedBox(height: 12),
                            const Divider(),
                          ],
                        ),

                  const SizedBox(height: 12),
                  const InputLabel(text: 'نسريات'),
                  TextFormField(
                    initialValue: _expenses.toString(),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(prefixText: 'ج.م '),
                    validator: (v) => AppValidators.price(v),
                    onChanged: (v) {
                      final val = double.tryParse(v) ?? 0.0;
                      setState(() => _expenses = val);
                      _updateStartingPriceController();
                    },
                    onSaved: (v) => _expenses = double.parse(v!),
                  ),

                  const SizedBox(height: 12),
                  const InputLabel(text: 'نسبة الربح %'),
                  TextFormField(
                    initialValue: _profitPercent.toString(),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(suffixText: '%'),
                    validator: (v) => AppValidators.price(v),
                    onChanged: (v) {
                      final val = double.tryParse(v) ?? 0.0;
                      setState(() => _profitPercent = val);
                      _updateStartingPriceController();
                    },
                    onSaved: (v) => _profitPercent = double.parse(v!),
                  ),

                  const SizedBox(height: 18),
                  const InputLabel(text: 'التكاليف المحسوبة'),
                  const SizedBox(height: 8),
                  Text(
                      'تكلفة الكحول: ${MoneyFormatter.egp(_computeAlcoholCostPerBottle())}'),
                  Text(
                      'تكلفة الزيت: ${MoneyFormatter.egp(_computeOilCostPerBottle())}'),
                  Text(
                      'تكلفة الزجاجة: ${MoneyFormatter.egp(_computeBottleCost())}'),
                  Text(
                      'تكلفة التغليف: ${MoneyFormatter.egp(_computePackagingCost())}'),
                  const SizedBox(height: 8),
                  Text('نسريات: ${MoneyFormatter.egp(_expenses)}'),
                  const SizedBox(height: 8),
                  Text(
                      'الإجمالي قبل الربح: ${MoneyFormatter.egp(_totalBeforeProfit)}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text('قيمة الربح: ${MoneyFormatter.egp(_profitAmount)}'),
                  const SizedBox(height: 8),
                  Text('السعر النهائي: ${MoneyFormatter.egp(_finalPrice)}',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),

                  const SizedBox(height: 12),
                  const InputLabel(text: 'سعر البيع المبدئي (قابل للتعديل)'),
                  TextFormField(
                    controller: _startingPriceController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(prefixText: 'ج.م '),
                    validator: AppValidators.price,
                    onChanged: (v) {
                      _startingPriceEdited = true;
                      _startingPrice = double.tryParse(v) ?? 0.0;
                    },
                    onSaved: (v) => _startingPrice = double.parse(v!),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: PrimaryButton(
          onPressed: _submit,
          icon: Icons.add_circle,
          label: 'إضافة صنف',
        ));
  }
}

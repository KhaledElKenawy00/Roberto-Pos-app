import 'package:billing_app/core/widgets/primary_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../shop/presentation/bloc/shop_bloc.dart';
import '../../../../core/utils/money_formatter.dart';
import '../bloc/billing_bloc.dart';

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _customerNameController = TextEditingController();
  final TextEditingController _customerAddressController =
      TextEditingController();
  final TextEditingController _customerPhone1Controller =
      TextEditingController();
  final TextEditingController _customerPhone2Controller =
      TextEditingController();
  final TextEditingController _shippingCostController =
      TextEditingController(text: '0');

  String _deliveryMethod = 'pickup';

  @override
  void dispose() {
    _customerNameController.dispose();
    _customerAddressController.dispose();
    _customerPhone1Controller.dispose();
    _customerPhone2Controller.dispose();
    _shippingCostController.dispose();
    super.dispose();
  }

  void _resetCart() {
    context.read<BillingBloc>().add(ClearCartEvent());
    context.go('/');
  }

  bool _needsShippingInfo() => _deliveryMethod == 'shipping';

  double _shippingCost() =>
      double.tryParse(_shippingCostController.text.trim()) ?? 0.0;

  void _showPreview({
    required String shopName,
    required String address1,
    required String address2,
    required String phone,
    required BillingState billingState,
  }) {
    final shippingCost = _shippingCost();
    final grandTotal = billingState.totalAmount + shippingCost;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('مراجعة الفاتورة'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: Column(
                      children: [
                        Image.asset(
                          'assets/Hunter_Z.png',
                          height: 72,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          shopName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (address1.isNotEmpty)
                          Text(address1, textAlign: TextAlign.center),
                        if (address2.isNotEmpty)
                          Text(address2, textAlign: TextAlign.center),
                        Text(phone, textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                      'طريقة الاستلام: ${_deliveryMethod == 'pickup' ? 'استلام من المحل' : 'شحن'}'),
                  if (_needsShippingInfo()) ...[
                    const SizedBox(height: 8),
                    Text('اسم العميل: ${_customerNameController.text.trim()}'),
                    Text('العنوان: ${_customerAddressController.text.trim()}'),
                    Text(
                        'رقم الهاتف 1: ${_customerPhone1Controller.text.trim()}'),
                    Text(
                        'رقم الهاتف 2: ${_customerPhone2Controller.text.trim()}'),
                  ],
                  const Divider(height: 24),
                  ...billingState.cartItems.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                              child: Text(
                                  '${item.quantity} × ${item.product.name}')),
                          Text(MoneyFormatter.egp(item.total)),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 24),
                  _summaryRow('إجمالي الطلب',
                      MoneyFormatter.egp(billingState.totalAmount)),
                  _summaryRow('مصاريف الشحن', MoneyFormatter.egp(shippingCost)),
                  _summaryRow(
                      'الإجمالي النهائي', MoneyFormatter.egp(grandTotal),
                      isBold: true),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              onPressed: billingState.isPrinting
                  ? null
                  : () {
                      Navigator.of(dialogContext).pop();
                      if (context.mounted) {
                        context.read<BillingBloc>().add(
                              PrintReceiptEvent(
                                shopName: shopName,
                                address1: address1,
                                address2: address2,
                                phone: phone,
                                logoAssetPath: 'assets/Hunter_Z.png',
                                deliveryMethod: _deliveryMethod,
                                shippingCost: shippingCost,
                                customerName:
                                    _customerNameController.text.trim(),
                                customerAddress:
                                    _customerAddressController.text.trim(),
                                customerPhone1:
                                    _customerPhone1Controller.text.trim(),
                                customerPhone2:
                                    _customerPhone2Controller.text.trim(),
                                footer: 'شكراً لتسوقك معنا',
                              ),
                            );
                      }
                    },
              child: const Text('طباعة'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    const borderColor = Color(0xFFE5E5EA);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, dynamic result) {
        if (didPop) return;
        _resetCart();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('إتمام الطلب',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          centerTitle: true,
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.chevron_left,
                size: 28, color: Theme.of(context).primaryColor),
            onPressed: _resetCart,
          ),
        ),
        body: BlocConsumer<BillingBloc, BillingState>(
          listener: (context, state) {
            if (state.printSuccess) {
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text('تمت الطباعة بنجاح'),
                backgroundColor: Colors.green,
              ));
            }
            if (state.error != null) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                content: Text(state.error!),
                backgroundColor: Colors.red,
              ));
            }
          },
          builder: (context, billingState) {
            return BlocBuilder<ShopBloc, ShopState>(
              builder: (context, shopState) {
                String shopName = 'Shop';
                String address1 = '';
                String address2 = '';
                String phone = '';

                if (shopState is ShopLoaded) {
                  shopName = shopState.shop.name;
                  address1 = shopState.shop.addressLine1;
                  address2 = shopState.shop.addressLine2;
                  phone = shopState.shop.phoneNumber;
                }

                final shippingCost = _shippingCost();
                final grandTotal = billingState.totalAmount + shippingCost;

                return Form(
                  key: _formKey,
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 16),
                          child: Column(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: borderColor),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.05),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    )
                                  ],
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: Table(
                                    border: const TableBorder(
                                      horizontalInside:
                                          BorderSide(color: borderColor),
                                      bottom: BorderSide(color: borderColor),
                                    ),
                                    children: [
                                      TableRow(
                                        decoration: const BoxDecoration(
                                          color: Color(0xFFF8FAFC),
                                          border: Border(
                                              bottom: BorderSide(
                                                  color: borderColor)),
                                        ),
                                        children: [
                                          _buildHeaderCell(
                                              'اسم الصنف', TextAlign.left),
                                          _buildHeaderCell(
                                              'السعر', TextAlign.right),
                                          _buildHeaderCell(
                                              'الإجمالي', TextAlign.right),
                                        ],
                                      ),
                                      ...billingState.cartItems.map((item) {
                                        return TableRow(
                                          children: [
                                            _buildDataCell(
                                                '${item.quantity} x ${item.product.name}',
                                                TextAlign.left),
                                            _buildDataCell(
                                                MoneyFormatter.egp(
                                                    item.product.price),
                                                TextAlign.right,
                                                isSubtitle: true),
                                            _buildDataCell(
                                                MoneyFormatter.egp(item.total),
                                                TextAlign.right,
                                                isBold: true),
                                          ],
                                        );
                                      }),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: borderColor),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('طريقة الاستلام',
                                        style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 12),
                                    ToggleButtons(
                                      isSelected: [
                                        _deliveryMethod == 'pickup',
                                        _deliveryMethod == 'shipping',
                                      ],
                                      onPressed: (index) {
                                        setState(() {
                                          _deliveryMethod = index == 0
                                              ? 'pickup'
                                              : 'shipping';
                                        });
                                      },
                                      borderRadius: BorderRadius.circular(12),
                                      constraints:
                                          const BoxConstraints(minHeight: 44),
                                      children: const [
                                        Padding(
                                          padding: EdgeInsets.symmetric(
                                              horizontal: 16),
                                          child: Text('استلام من المحل'),
                                        ),
                                        Padding(
                                          padding: EdgeInsets.symmetric(
                                              horizontal: 16),
                                          child: Text('شحن'),
                                        ),
                                      ],
                                    ),
                                    if (_needsShippingInfo()) ...[
                                      const SizedBox(height: 12),
                                      TextFormField(
                                        controller: _customerNameController,
                                        decoration: const InputDecoration(
                                            labelText: 'اسم العميل'),
                                        validator: (value) {
                                          if (!_needsShippingInfo()) {
                                            return null;
                                          }
                                          if (value == null ||
                                              value.trim().isEmpty) {
                                            return 'من فضلك أدخل اسم العميل';
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 12),
                                      TextFormField(
                                        controller: _customerAddressController,
                                        decoration: const InputDecoration(
                                            labelText: 'العنوان'),
                                        maxLines: 2,
                                        validator: (value) {
                                          if (!_needsShippingInfo()) {
                                            return null;
                                          }
                                          if (value == null ||
                                              value.trim().isEmpty) {
                                            return 'من فضلك أدخل العنوان';
                                          }
                                          return null;
                                        },
                                      ),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: TextFormField(
                                              controller:
                                                  _customerPhone1Controller,
                                              decoration: const InputDecoration(
                                                  labelText: 'رقم الهاتف 1'),
                                              keyboardType: TextInputType.phone,
                                              validator: (value) {
                                                if (!_needsShippingInfo()) {
                                                  return null;
                                                }
                                                if (value == null ||
                                                    value.trim().isEmpty) {
                                                  return 'من فضلك أدخل رقم الهاتف الأول';
                                                }
                                                return null;
                                              },
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: TextFormField(
                                              controller:
                                                  _customerPhone2Controller,
                                              decoration: const InputDecoration(
                                                  labelText: 'رقم الهاتف 2'),
                                              keyboardType: TextInputType.phone,
                                              validator: (value) {
                                                if (!_needsShippingInfo()) {
                                                  return null;
                                                }
                                                if (value == null ||
                                                    value.trim().isEmpty) {
                                                  return 'من فضلك أدخل رقم الهاتف الثاني';
                                                }
                                                return null;
                                              },
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      TextFormField(
                                        controller: _shippingCostController,
                                        decoration: const InputDecoration(
                                          labelText: 'مصاريف الشحن',
                                          prefixText: 'ج.م ',
                                        ),
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        validator: (value) {
                                          if (!_needsShippingInfo()) {
                                            return null;
                                          }
                                          if (value == null ||
                                              value.trim().isEmpty) {
                                            return 'من فضلك أدخل مصاريف الشحن';
                                          }
                                          final parsed = double.tryParse(value);
                                          if (parsed == null || parsed < 0) {
                                            return 'مصاريف شحن غير صحيحة';
                                          }
                                          return null;
                                        },
                                        onChanged: (_) => setState(() {}),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: borderColor),
                                ),
                                child: Column(
                                  children: [
                                    _summaryRow(
                                        'إجمالي الطلب',
                                        MoneyFormatter.egp(
                                            billingState.totalAmount)),
                                    const SizedBox(height: 8),
                                    _summaryRow('مصاريف الشحن',
                                        MoneyFormatter.egp(shippingCost)),
                                    const Divider(height: 24),
                                    _summaryRow('الإجمالي النهائي',
                                        MoneyFormatter.egp(grandTotal),
                                        isBold: true),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.95),
                          borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(24)),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, -4),
                            ),
                          ],
                        ),
                        child: SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'الإجمالي',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.grey,
                                        letterSpacing: 1.2,
                                      ),
                                    ),
                                    Text(
                                      MoneyFormatter.egp(grandTotal),
                                      style: const TextStyle(
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: -0.5,
                                        color: Color(0xFF0F172A),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                PrimaryButton(
                                  onPressed: billingState.isPrinting
                                      ? null
                                      : () {
                                          if (billingState.cartItems.isEmpty) {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(const SnackBar(
                                              content: Text('السلة فارغة'),
                                              backgroundColor: Colors.red,
                                            ));
                                            return;
                                          }

                                          if (!_formKey.currentState!
                                              .validate()) {
                                            return;
                                          }

                                          _showPreview(
                                            shopName: shopName,
                                            address1: address1,
                                            address2: address2,
                                            phone: phone,
                                            billingState: billingState,
                                          );
                                        },
                                  label: 'مراجعة الفاتورة قبل الطباعة',
                                  icon: Icons.visibility,
                                  isLoading: billingState.isPrinting,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeaderCell(String text, TextAlign align) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Text(
        text.toUpperCase(),
        textAlign: align,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 1,
          color: Colors.grey,
        ),
      ),
    );
  }

  Widget _buildDataCell(String text, TextAlign align,
      {bool isBold = false, bool isSubtitle = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          fontSize: isSubtitle ? 12 : 14,
          fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
          color: isSubtitle ? Colors.grey[500] : Colors.black87,
        ),
      ),
    );
  }

  Widget _summaryRow(String title, String value, {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
            color: isBold ? Colors.black87 : Colors.grey[700],
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isBold ? 18 : 14,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }
}

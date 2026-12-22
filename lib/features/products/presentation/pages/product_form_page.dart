import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/formatters/money_formatter.dart';
import '../../../../core/network/remote_portal_store.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/validation/validators.dart';
import '../../../../core/widgets/vegham_widgets.dart';
import '../../../shop/presentation/cubit/shop_status_cubit.dart';
import '../../domain/product_entities.dart';

class ProductFormPage extends StatefulWidget {
  const ProductFormPage({
    super.key,
    required this.shopId,
    this.existingProduct,
  });

  final String shopId;
  final Product? existingProduct;

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  static const _categories = [
    'Vegetables',
    'Fruits',
    'Dairy & Bakery',
    'Oils & Staples',
    'Beverages',
    'Snacks',
    'Personal Care',
    'Other',
  ];

  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _sellingCtrl;
  late final TextEditingController _offerCtrl;
  late final TextEditingController _qtyCtrl;
  late final TextEditingController _descCtrl;

  late String _category;
  late ProductUnit _unit;
  late bool _isAvailable;
  String? _imagePath;
  bool _isSaving = false;
  bool _categoriesLoaded = false;
  List<String> _categoriesList = const [];

  bool get _isEdit => widget.existingProduct != null;

  @override
  void initState() {
    super.initState();
    final p = widget.existingProduct;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _sellingCtrl = TextEditingController(
      text: p != null
          ? (p.sellingPricePaise / 100).toStringAsFixed(2)
          : '',
    );
    _offerCtrl = TextEditingController(
      text: p?.offerPricePaise != null
          ? (p!.offerPricePaise! / 100).toStringAsFixed(2)
          : '',
    );
    _qtyCtrl = TextEditingController(
      text: p != null ? p.quantity.toString() : '',
    );
    _descCtrl = TextEditingController(text: p?.description ?? '');
    _category = p?.category ?? '';
    _unit = p?.unit ?? ProductUnit.kg;
    _isAvailable = p?.isAvailable ?? true;
    _imagePath = p?.imagePath;
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    String? parentId;
    final shopState = context.read<ShopStatusCubit>().state;
    if (shopState is ShopStatusLoaded) {
      parentId = shopState.shop?.categoryId;
    }
    try {
      final cats =
          await getIt<ProductRepository>().getProductCategories(parentId: parentId);
      if (!mounted) return;
      _categoriesLoaded = true;
      _categoriesList = cats;
      if (_categoriesList.isNotEmpty &&
          (_category.isEmpty || !_categoriesList.contains(_category))) {
        _category = _categoriesList.first;
      }
      (context as Element).markNeedsBuild();
    } catch (_) {
      if (!mounted) return;
      _categoriesLoaded = true;
      _categoriesList = _categories;
      if (_category.isEmpty) _category = _categoriesList.first;
      (context as Element).markNeedsBuild();
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _sellingCtrl.dispose();
    _offerCtrl.dispose();
    _qtyCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 1400,
      imageQuality: 85,
    );
    if (file != null && mounted) {
      _imagePath = file.path;
      (context as Element).markNeedsBuild();
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    _isSaving = true;
    (context as Element).markNeedsBuild();

    try {
      final sellingPaise =
          MoneyFormatter.parseRupeesToPaise(_sellingCtrl.text)!;
      final offerPaise = _offerCtrl.text.trim().isEmpty
          ? null
          : MoneyFormatter.parseRupeesToPaise(_offerCtrl.text);
      final qty = double.parse(_qtyCtrl.text.trim());

      final repo = getIt<ProductRepository>();
      if (_isEdit) {
        final updated = widget.existingProduct!.copyWith(
          name: _nameCtrl.text.trim(),
          category: _category,
          sellingPricePaise: sellingPaise,
          offerPricePaise: offerPaise,
          clearOfferPrice: offerPaise == null,
          unit: _unit,
          quantity: qty,
          description: _descCtrl.text.trim(),
          isAvailable: _isAvailable,
          imagePath: _imagePath,
        );
        await repo.updateProduct(updated);
      } else {
        final created = Product(
          id: 'prod-${const Uuid().v4().substring(0, 8)}',
          shopId: widget.shopId,
          name: _nameCtrl.text.trim(),
          category: _category,
          sellingPricePaise: sellingPaise,
          offerPricePaise: offerPaise,
          unit: _unit,
          quantity: qty,
          description: _descCtrl.text.trim(),
          isAvailable: _isAvailable,
          imagePath: _imagePath,
          updatedAt: DateTime.now(),
        );
        await repo.createProduct(created);
      }

      if (mounted) context.pop(true);
    } catch (e) {
      if (!mounted) return;
      _isSaving = false;
      (context as Element).markNeedsBuild();
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.veghamColors;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Product' : 'Add Product'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Product Image',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  if (_imagePath != null) ...[
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: _imagePath!.startsWith('http')
                                          ? Image.network(
                                              _imagePath!,
                                              headers: getIt.isRegistered<
                                                          RemotePortalStore>() &&
                                                      getIt<RemotePortalStore>()
                                                              .accessToken !=
                                                          null
                                                  ? {
                                                      'Authorization':
                                                          'Bearer ${getIt<RemotePortalStore>().accessToken}',
                                                    }
                                                  : null,
                                              height: 150,
                                              width: double.infinity,
                                              fit: BoxFit.cover,
                                            )
                                          : Image.file(
                                              File(_imagePath!),
                                              height: 150,
                                              width: double.infinity,
                                              fit: BoxFit.cover,
                                            ),
                                    ),
                                    const SizedBox(height: 10),
                                  ],
                                  Wrap(
                                    spacing: 10,
                                    children: [
                                      OutlinedButton.icon(
                                        onPressed: () =>
                                            _pickImage(ImageSource.camera),
                                        icon: const Icon(
                                            Icons.camera_alt_outlined),
                                        label: const Text('Camera'),
                                      ),
                                      OutlinedButton.icon(
                                        onPressed: () =>
                                            _pickImage(ImageSource.gallery),
                                        icon: const Icon(
                                            Icons.photo_library_outlined),
                                        label: const Text('Gallery'),
                                      ),
                                      if (_imagePath != null)
                                        TextButton(
                                          onPressed: () {
                                            _imagePath = null;
                                            (context as Element)
                                                .markNeedsBuild();
                                          },
                                          child: const Text('Remove'),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _nameCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Product name',
                            ),
                            validator: (v) =>
                                AppValidators.requiredField(v, 'Product name'),
                          ),
                          const SizedBox(height: 14),
                          if (_categoriesLoaded && _categoriesList.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                'No subcategories available under this shop category.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: colors.error,
                                ),
                              ),
                            )
                          else
                            DropdownButtonFormField<String>(
                              initialValue: _categoriesList.contains(_category)
                                  ? _category
                                  : (_categoriesList.isNotEmpty
                                      ? _categoriesList.first
                                      : null),
                              decoration: const InputDecoration(
                                labelText: 'Subcategory',
                              ),
                              items: _categoriesList
                                  .map((c) => DropdownMenuItem(
                                      value: c, child: Text(c)))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) _category = v;
                              },
                              validator: (v) =>
                                  AppValidators.requiredField(v, 'Subcategory'),
                            ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _sellingCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  decoration: const InputDecoration(
                                    labelText: 'Selling price (₹)',
                                  ),
                                  validator: AppValidators.sellingPrice,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _offerCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  decoration: const InputDecoration(
                                    labelText: 'Offer price (₹)',
                                  ),
                                  validator: (v) => AppValidators.offerPrice(
                                      v, _sellingCtrl.text),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<ProductUnit>(
                                  initialValue: _unit,
                                  decoration:
                                      const InputDecoration(labelText: 'Unit'),
                                  items: ProductUnit.values
                                      .map((u) => DropdownMenuItem(
                                            value: u,
                                            child: Text(u.label),
                                          ))
                                      .toList(),
                                  onChanged: (v) {
                                    if (v != null) _unit = v;
                                  },
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TextFormField(
                                  controller: _qtyCtrl,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                          decimal: true),
                                  decoration: const InputDecoration(
                                    labelText: 'Available quantity',
                                  ),
                                  validator: (v) => AppValidators.quantity(
                                    v,
                                    unit: _unit.label,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _descCtrl,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Product description',
                            ),
                            validator: (v) =>
                                AppValidators.requiredField(v, 'Description'),
                          ),
                          const SizedBox(height: 12),
                          SwitchListTile(
                            value: _isAvailable,
                            onChanged: (v) {
                              _isAvailable = v;
                              (context as Element).markNeedsBuild();
                            },
                            title: const Text('Available for sale'),
                            subtitle: Text(
                              'Quantity 0 automatically marks item out of stock.',
                              style:
                                  TextStyle(fontSize: 12, color: colors.muted),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  child: AsyncSubmitButton(
                    label: _isEdit ? 'Save Changes' : 'Add Product',
                    isLoading: _isSaving,
                    onPressed: _save,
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

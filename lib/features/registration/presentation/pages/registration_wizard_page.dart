import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/validation/validators.dart';
import '../../../../core/widgets/vegham_widgets.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../../shop/domain/shop_entities.dart';
import '../cubit/registration_cubit.dart';
import '../widgets/shop_location_map.dart';

class RegistrationWizardPage extends StatelessWidget {
  const RegistrationWizardPage({super.key});

  static const route = '/register';

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          RegistrationCubit(getIt<ShopRepository>())..loadShopCategories(),
      child: const _RegistrationWizardView(),
    );
  }
}

class _RegistrationWizardView extends StatefulWidget {
  const _RegistrationWizardView();

  @override
  State<_RegistrationWizardView> createState() =>
      _RegistrationWizardViewState();
}

class _RegistrationWizardViewState extends State<_RegistrationWizardView> {
  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();

  final _ownerNameCtrl = TextEditingController();
  final _mobileCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  final _shopNameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  @override
  void dispose() {
    _ownerNameCtrl.dispose();
    _mobileCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    _shopNameCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<bool> _confirmExit(BuildContext context, bool isDirty) async {
    if (!isDirty) return true;
    return showConfirmActionSheet(
      context,
      title: 'Discard registration?',
      message: 'Your unsaved registration details will be lost.',
      confirmLabel: 'Discard',
    );
  }

  void _nextStep(RegistrationState state) {
    final cubit = context.read<RegistrationCubit>();
    if (state.step == 0) {
      if (!(_step1Key.currentState?.validate() ?? false)) return;
      cubit.updateOwner(
        ownerName: _ownerNameCtrl.text,
        mobile: _mobileCtrl.text,
        email: _emailCtrl.text,
        password: _passwordCtrl.text,
      );
      cubit.setStep(1);
    } else if (state.step == 1) {
      if (!(_step2Key.currentState?.validate() ?? false)) return;
      cubit.updateShop(
        shopName: _shopNameCtrl.text,
        address: _addressCtrl.text,
      );
      cubit.setStep(2);
    }
  }

  Future<void> _submit() async {
    final cubit = context.read<RegistrationCubit>();
    final user = await cubit.submit();
    if (!mounted) return;
    if (user != null) {
      context.read<AuthCubit>().setAuthenticatedUser(user);
      await showModalBottomSheet<void>(
        context: context,
        isDismissible: false,
        enableDrag: false,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.check_circle_outline,
                  size: 48,
                  color: ctx.veghamColors.success,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Registration Submitted!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                Text(
                  'Your shop is now pending admin approval.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: ctx.veghamColors.muted,
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('View Status'),
                ),
              ],
            ),
          ),
        ),
      );
      if (mounted) context.goNamed('portal');
    } else {
      final err = cubit.state.errorMessage;
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RegistrationCubit, RegistrationState>(
      builder: (context, state) {
        return PopScope(
          canPop: !state.isDirty,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            final shouldPop = await _confirmExit(context, state.isDirty);
            if (shouldPop && context.mounted) {
              context.pop();
            }
          },
          child: Scaffold(
            appBar: AppBar(
              title: const Text('Register Shop'),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () async {
                  if (state.step > 0) {
                    context.read<RegistrationCubit>().setStep(state.step - 1);
                  } else {
                    final ok = await _confirmExit(context, state.isDirty);
                    if (ok && context.mounted) context.pop();
                  }
                },
              ),
            ),
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    children: [
                      _StepHeader(currentStep: state.step),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: switch (state.step) {
                            0 => _Step1OwnerForm(
                                formKey: _step1Key,
                                ownerNameCtrl: _ownerNameCtrl,
                                mobileCtrl: _mobileCtrl,
                                emailCtrl: _emailCtrl,
                                passwordCtrl: _passwordCtrl,
                                confirmCtrl: _confirmCtrl,
                              ),
                            1 => _Step2ShopForm(
                                formKey: _step2Key,
                                shopNameCtrl: _shopNameCtrl,
                                addressCtrl: _addressCtrl,
                                category: state.category,
                                categories: state.shopCategories,
                                zone: state.zone,
                                zones: state.zones,
                              ),
                            _ => _Step3MediaGpsReview(state: state),
                          },
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                        child: state.step < 2
                            ? FilledButton(
                                onPressed: () => _nextStep(state),
                                child: const Text('Continue'),
                              )
                            : AsyncSubmitButton(
                                label: 'Submit for Approval',
                                isLoading: state.isSubmitting,
                                onPressed: _submit,
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.currentStep});
  final int currentStep;

  @override
  Widget build(BuildContext context) {
    final colors = context.veghamColors;
    const labels = ['Owner', 'Shop & Zone', 'Photo & GPS'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
      child: Row(
        children: List.generate(3, (i) {
          final active = i <= currentStep;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: i < 2 ? 8 : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: active ? AppColors.primary : colors.outline,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${i + 1}. ${labels[i]}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          i == currentStep ? FontWeight.w700 : FontWeight.w500,
                      color: active
                          ? Theme.of(context).colorScheme.onSurface
                          : colors.muted,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _Step1OwnerForm extends StatelessWidget {
  const _Step1OwnerForm({
    required this.formKey,
    required this.ownerNameCtrl,
    required this.mobileCtrl,
    required this.emailCtrl,
    required this.passwordCtrl,
    required this.confirmCtrl,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController ownerNameCtrl;
  final TextEditingController mobileCtrl;
  final TextEditingController emailCtrl;
  final TextEditingController passwordCtrl;
  final TextEditingController confirmCtrl;

  @override
  Widget build(BuildContext context) {
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: ownerNameCtrl,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Owner name'),
            validator: (v) => AppValidators.requiredField(v, 'Owner name'),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: mobileCtrl,
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            decoration: const InputDecoration(labelText: 'Mobile number'),
            validator: AppValidators.mobile,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: emailCtrl,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Email address'),
            validator: AppValidators.email,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: passwordCtrl,
            obscureText: true,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Password'),
            validator: AppValidators.password,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: confirmCtrl,
            obscureText: true,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(labelText: 'Confirm password'),
            validator: (v) =>
                AppValidators.confirmPassword(v, passwordCtrl.text),
          ),
        ],
      ),
    );
  }
}

class _Step2ShopForm extends StatelessWidget {
  const _Step2ShopForm({
    required this.formKey,
    required this.shopNameCtrl,
    required this.addressCtrl,
    required this.category,
    required this.categories,
    required this.zone,
    required this.zones,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController shopNameCtrl;
  final TextEditingController addressCtrl;
  final String category;
  final List<String> categories;
  final DeliveryZone zone;
  final List<ZoneOption> zones;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RegistrationCubit>();
    return Form(
      key: formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            controller: shopNameCtrl,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(labelText: 'Shop name'),
            validator: (v) => AppValidators.requiredField(v, 'Shop name'),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: categories.contains(category)
                ? category
                : (categories.isNotEmpty ? categories.first : null),
            decoration: const InputDecoration(labelText: 'Shop category'),
            items: categories
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) {
              if (v != null) cubit.updateShop(category: v);
            },
            validator: (v) => AppValidators.requiredField(v, 'Shop category'),
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: addressCtrl,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Shop address'),
            validator: (v) => AppValidators.requiredField(v, 'Shop address'),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<DeliveryZone>(
            initialValue: zone,
            decoration: const InputDecoration(labelText: 'Delivery zone'),
            items: (zones.isNotEmpty
                    ? zones.where((z) => z.number >= 1 && z.number <= 6)
                    : DeliveryZone.values
                        .map((z) => ZoneOption(number: z.number, name: z.label)))
                .map((z) => DropdownMenuItem(
                      value: DeliveryZone.fromNumber(z.number),
                      child: Text(z.displayLabel),
                    ))
                .toList(),
            onChanged: (v) {
              if (v != null) cubit.updateShop(zone: v);
            },
          ),
        ],
      ),
    );
  }
}

class _Step3MediaGpsReview extends StatelessWidget {
  const _Step3MediaGpsReview({required this.state});
  final RegistrationState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<RegistrationCubit>();
    final colors = context.veghamColors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Shop Photograph',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                if (state.photoPath != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.file(
                      File(state.photoPath!),
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => cubit.pickPhoto(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt_outlined),
                      label: const Text('Camera'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => cubit.pickPhoto(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: const Text('Gallery'),
                    ),
                    if (state.photoPath != null)
                      TextButton(
                        onPressed: cubit.removePhoto,
                        child: const Text('Remove'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'GPS Location',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                if (state.latitude != null && state.longitude != null)
                  Text(
                    'Lat: ${state.latitude!.toStringAsFixed(5)}, '
                    'Lng: ${state.longitude!.toStringAsFixed(5)}'
                    '${state.gpsAccuracyMeters != null ? ' (±${state.gpsAccuracyMeters!.toStringAsFixed(1)}m)' : ''}',
                    style: TextStyle(fontSize: 13, color: colors.success),
                  )
                else
                  Text(
                    'Tap below to capture your shop foreground GPS coordinates.',
                    style: TextStyle(fontSize: 13, color: colors.muted),
                  ),
                if (state.gpsError != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    state.gpsError!,
                    style: TextStyle(fontSize: 13, color: colors.error),
                  ),
                ],
                const SizedBox(height: 12),
                ShopMapPreview(
                  latitude: state.latitude ?? 11.1450,
                  longitude: state.longitude ?? 75.9640,
                  onLocationChanged: cubit.setLocation,
                  onExpand: () async {
                    final picked = await Navigator.of(context).push<LatLng>(
                      MaterialPageRoute(
                        builder: (_) => FullScreenMapPickerPage(
                          initialLatitude: state.latitude ?? 11.1450,
                          initialLongitude: state.longitude ?? 75.9640,
                        ),
                      ),
                    );
                    if (picked != null) {
                      cubit.setLocation(picked.latitude, picked.longitude);
                    }
                  },
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: state.isCapturingGps ? null : cubit.captureGps,
                  icon: state.isCapturingGps
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location_outlined),
                  label: Text(
                    state.isCapturingGps ? 'Capturing...' : 'Capture GPS',
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

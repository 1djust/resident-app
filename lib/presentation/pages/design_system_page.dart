import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import '../../core/theme/app_spacing.dart';
import '../../widgets/buttons/app_button.dart';
import '../../widgets/inputs/app_text_field.dart';
import '../../widgets/cards/app_card.dart';
import '../../widgets/data_display/app_badge.dart';

class DesignSystemPage extends StatelessWidget {
  const DesignSystemPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('JustIn Design System')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          _buildSection('Colors', _buildColors()),
          _buildSection('Typography', _buildTypography()),
          _buildSection('Buttons', _buildButtons()),
          _buildSection('Inputs', _buildInputs()),
          _buildSection('Cards', _buildCards()),
          _buildSection('Badges', _buildBadges()),
        ],
      ),
    );
  }

  Widget _buildSection(String title, Widget content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.headlineMedium),
          const SizedBox(height: AppSpacing.md),
          content,
          const Divider(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _buildColors() {
    return Column(
      children: [
        _buildColorRow('Primary', [
          AppColors.primary100,
          AppColors.primary500,
          AppColors.primary900,
        ]),
        const SizedBox(height: AppSpacing.sm),
        _buildColorRow('Secondary', [
          AppColors.secondary100,
          AppColors.secondary500,
          AppColors.secondary900,
        ]),
        const SizedBox(height: AppSpacing.sm),
        _buildColorRow('Semantic', [
          AppColors.success,
          AppColors.warning,
          AppColors.error,
          AppColors.info,
        ]),
      ],
    );
  }

  Widget _buildColorRow(String label, List<Color> colors) {
    return Row(
      children: [
        SizedBox(
          width: 80,
          child: Text(label, style: AppTypography.bodyMedium),
        ),
        ...colors.map(
          (c) => Container(
            width: 40,
            height: 40,
            margin: const EdgeInsets.only(right: AppSpacing.xs),
            decoration: BoxDecoration(
              color: c,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: AppColors.outline),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTypography() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Display Large', style: AppTypography.displayLarge),
        Text('Headline Medium', style: AppTypography.headlineMedium),
        Text('Title Medium', style: AppTypography.titleMedium),
        Text('Body Medium', style: AppTypography.bodyMedium),
        Text('Label Small', style: AppTypography.labelSmall),
      ],
    );
  }

  Widget _buildButtons() {
    return Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.md,
      children: [
        const AppButton(text: 'Primary', variant: AppButtonVariant.primary),
        const AppButton(text: 'Secondary', variant: AppButtonVariant.secondary),
        const AppButton(text: 'Outline', variant: AppButtonVariant.outline),
        const AppButton(text: 'Ghost', variant: AppButtonVariant.ghost),
        const AppButton(text: 'Tonal', variant: AppButtonVariant.tonal),
        const AppButton(
          text: 'Loading',
          variant: AppButtonVariant.primary,
          isLoading: true,
        ),
      ],
    );
  }

  Widget _buildInputs() {
    return Column(
      children: [
        const AppTextField(label: 'Username', hint: 'Enter your username'),
        const SizedBox(height: AppSpacing.md),
        const AppTextField(
          label: 'Password',
          hint: 'Enter your password',
          obscureText: true,
          suffixIcon: Icon(Icons.visibility),
        ),
        const SizedBox(height: AppSpacing.md),
        const AppTextField(
          label: 'Error State',
          hint: 'Enter something',
          errorText: 'This field is required',
        ),
      ],
    );
  }

  Widget _buildCards() {
    return Column(
      children: [
        AppCard(
          variant: AppCardVariant.elevated,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Elevated Card', style: AppTypography.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'This is an elevated card with shadow. It stands out from the background.',
                style: AppTypography.bodyMedium,
              ),
            ],
          ),
        ),
        AppCard(
          variant: AppCardVariant.outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Outlined Card', style: AppTypography.titleMedium),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'This is an outlined card with a border.',
                style: AppTypography.bodyMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBadges() {
    return Wrap(
      spacing: AppSpacing.sm,
      children: const [
        AppBadge(text: 'Success', variant: AppBadgeVariant.success),
        AppBadge(text: 'Warning', variant: AppBadgeVariant.warning),
        AppBadge(text: 'Error', variant: AppBadgeVariant.error),
        AppBadge(text: 'Info', variant: AppBadgeVariant.info),
        AppBadge(text: 'Neutral', variant: AppBadgeVariant.neutral),
      ],
    );
  }
}

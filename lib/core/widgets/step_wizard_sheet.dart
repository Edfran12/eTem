import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Tokens visuais sensíveis ao tema (claro/escuro) compartilhados pelos
/// fluxos de cadastro e personalização em etapas do eTem.
@immutable
class WizardThemeTokens {
  const WizardThemeTokens({
    required this.isDark,
    required this.sheetBg,
    required this.headerBg,
    required this.cardBg,
    required this.subtleBg,
    required this.border,
    required this.title,
    required this.body,
    required this.muted,
    required this.brandGreen,
    required this.softGreenBg,
    required this.chipSelectedBg,
  });

  factory WizardThemeTokens.of(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) {
      return const WizardThemeTokens(
        isDark: true,
        sheetBg: Color(0xFF051F20),
        headerBg: Color(0xFF082426),
        cardBg: Color(0xFF0C2E31),
        subtleBg: Color(0xFF072325),
        border: Color(0xFF1A4548),
        title: Color(0xFFF1F8F7),
        body: Color(0xFFD8E9E7),
        muted: Color(0xFF9AB5B5),
        brandGreen: Color(0xFF00E699),
        softGreenBg: Color(0xFF0E3936),
        chipSelectedBg: Color(0xFF124640),
      );
    }
    return const WizardThemeTokens(
      isDark: false,
      sheetBg: Color(0xFFF6F9F8),
      headerBg: Colors.white,
      cardBg: Colors.white,
      subtleBg: Color(0xFFF8FAFC),
      border: Color(0xFFE2E8F0),
      title: AppColors.darkTeal,
      body: AppColors.textDark,
      muted: Color(0xFF64748B),
      brandGreen: AppColors.primaryGreen,
      softGreenBg: Color(0xFFE6F7F0),
      chipSelectedBg: Color(0xFFE6F7F0),
    );
  }

  final bool isDark;
  final Color sheetBg;
  final Color headerBg;
  final Color cardBg;
  final Color subtleBg;
  final Color border;
  final Color title;
  final Color body;
  final Color muted;
  final Color brandGreen;
  final Color softGreenBg;
  final Color chipSelectedBg;
}

/// Metadados de cada etapa do fluxo guiado.
class WizardStepMeta {
  const WizardStepMeta({
    required this.title,
    required this.shortLabel,
    required this.subtitle,
    required this.icon,
    this.isOptional = false,
  });

  final String title;
  final String shortLabel;
  final String subtitle;
  final IconData icon;
  final bool isOptional;
}

/// Modal bottom sheet moderno com barra de progresso animada, stepper clicável,
/// rolagem limpa e rodapé fixo de navegação por etapas.
class StepWizardSheet extends StatelessWidget {
  const StepWizardSheet({
    required this.title,
    required this.headerIcon,
    required this.steps,
    required this.currentStep,
    required this.onSelectStep,
    required this.onCancel,
    required this.onPrevious,
    required this.onNext,
    required this.onSubmit,
    required this.stepBody,
    this.saveLabel = 'Salvar alterações',
    this.nextLabel = 'Próxima etapa',
    this.isSaving = false,
    this.topBanner,
    this.scrollController,
    super.key,
  });

  final String title;
  final IconData headerIcon;
  final List<WizardStepMeta> steps;
  final int currentStep;
  final ValueChanged<int> onSelectStep;
  final VoidCallback onCancel;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onSubmit;
  final Widget stepBody;
  final String saveLabel;
  final String nextLabel;
  final bool isSaving;
  final Widget? topBanner;
  final ScrollController? scrollController;

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final total = steps.length;
    final activeStep = steps[currentStep.clamp(0, total - 1)];
    final isFirst = currentStep == 0;
    final isLast = currentStep >= total - 1;
    final progress = total == 0 ? 1.0 : (currentStep + 1) / total;

    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.93,
        ),
        decoration: BoxDecoration(
          color: tokens.sheetBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Cabeçalho moderno com barra de progresso e indicador de etapas
            Container(
              padding: const EdgeInsets.fromLTRB(18, 10, 12, 12),
              decoration: BoxDecoration(
                color: tokens.headerBg,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                border: Border(bottom: BorderSide(color: tokens.border)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 42,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: tokens.muted.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: tokens.softGreenBg,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          headerIcon,
                          color: tokens.brandGreen,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: tokens.title,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tokens.softGreenBg,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'Etapa ${currentStep + 1} de $total',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: tokens.brandGreen,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    activeStep.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: tokens.muted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Fechar',
                        onPressed: isSaving ? null : onCancel,
                        icon: Icon(Icons.close_rounded, color: tokens.title),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Barra de progresso suave
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: progress),
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, _) => LinearProgressIndicator(
                        value: value,
                        minHeight: 5,
                        backgroundColor: tokens.border,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          tokens.brandGreen,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Pills horizontais clicáveis de navegação direta entre etapas
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: List.generate(total, (index) {
                        final meta = steps[index];
                        final isSelected = index == currentStep;
                        final isDone = index < currentStep;
                        return Padding(
                          padding: EdgeInsets.only(
                            right: index == total - 1 ? 0 : 8,
                          ),
                          child: InkWell(
                            onTap: isSaving ? null : () => onSelectStep(index),
                            borderRadius: BorderRadius.circular(999),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primaryGreen
                                    : (isDone
                                          ? tokens.softGreenBg
                                          : tokens.subtleBg),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primaryGreen
                                      : (isDone
                                            ? tokens.brandGreen.withValues(
                                                alpha: 0.45,
                                              )
                                            : tokens.border),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 18,
                                    height: 18,
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? Colors.white.withValues(alpha: 0.22)
                                          : (isDone
                                                ? tokens.brandGreen
                                                : tokens.border),
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: isDone && !isSelected
                                        ? Icon(
                                            Icons.check_rounded,
                                            size: 12,
                                            color: tokens.isDark
                                                ? const Color(0xFF042220)
                                                : Colors.white,
                                          )
                                        : Text(
                                            '${index + 1}',
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w800,
                                              color: isSelected
                                                  ? Colors.white
                                                  : tokens.title,
                                            ),
                                          ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    meta.shortLabel,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: isSelected
                                          ? Colors.white
                                          : (isDone
                                                ? tokens.brandGreen
                                                : tokens.title),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ],
              ),
            ),

            // Corpo rolável da etapa ativa
            Flexible(
              child: SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (topBanner != null) ...[
                      topBanner!,
                      const SizedBox(height: 14),
                    ],
                    // Faixa introdutória da etapa
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.cardBg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: tokens.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: tokens.softGreenBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              activeStep.icon,
                              color: tokens.brandGreen,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        activeStep.title,
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w800,
                                          color: tokens.title,
                                        ),
                                      ),
                                    ),
                                    if (activeStep.isOptional)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: tokens.subtleBg,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                          border: Border.all(
                                            color: tokens.border,
                                          ),
                                        ),
                                        child: Text(
                                          'Opcional',
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700,
                                            color: tokens.muted,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  activeStep.subtitle,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tokens.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) =>
                          FadeTransition(opacity: animation, child: child),
                      child: KeyedSubtree(
                        key: ValueKey<int>(currentStep),
                        child: stepBody,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Rodapé fixo com ações Voltar/Cancelar e Avançar/Salvar
            Container(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + bottomSafe),
              decoration: BoxDecoration(
                color: tokens.headerBg,
                border: Border(top: BorderSide(color: tokens.border)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: isSaving
                          ? null
                          : (isFirst ? onCancel : onPrevious),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tokens.title,
                        side: BorderSide(color: tokens.border),
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: Icon(
                        isFirst ? Icons.close_rounded : Icons.arrow_back_rounded,
                        size: 18,
                      ),
                      label: Text(
                        isFirst ? 'Cancelar' : 'Voltar',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: isSaving
                          ? null
                          : (isLast ? onSubmit : onNext),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryGreen,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: Icon(
                        isLast
                            ? Icons.check_rounded
                            : Icons.arrow_forward_rounded,
                        size: 19,
                      ),
                      label: Text(
                        isLast ? saveLabel : nextLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Card padronizado usado dentro das etapas.
class WizardSectionCard extends StatelessWidget {
  const WizardSectionCard({
    required this.title,
    required this.child,
    this.subtitle,
    this.trailing,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final tokens = WizardThemeTokens.of(context);
    return Material(
      color: tokens.cardBg,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: tokens.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: tokens.brandGreen,
                    ),
                  ),
                ),
                ?trailing,
              ],
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle!,
                style: TextStyle(fontSize: 12, color: tokens.muted),
              ),
            ],
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

/// Decoração consistente de campos para formulários modernos em etapas.
InputDecoration wizardInputDecoration(
  BuildContext context, {
  required String label,
  String? hint,
  String? helperText,
  Widget? prefixIcon,
  Widget? suffixIcon,
}) {
  final tokens = WizardThemeTokens.of(context);
  return InputDecoration(
    labelText: label,
    hintText: hint,
    helperText: helperText,
    helperMaxLines: 2,
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: tokens.subtleBg,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: tokens.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: tokens.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: AppColors.primaryGreen, width: 1.6),
    ),
  );
}

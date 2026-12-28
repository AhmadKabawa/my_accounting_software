import 'dart:async';

import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/nav_keys.dart';
import 'package:accounting_software/app/core/localization/keys/template_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_breadcrumb/app_breadcrumb.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_skeleton/app_skeleton.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_stepper/app_stepper.dart';
import 'package:accounting_software/app/core/presentation/widgets/form_layout/form_section.dart';
import 'package:accounting_software/app/core/presentation/widgets/wizard_scaffold/wizard_scaffold.dart';
import 'package:accounting_software/app/features/finance/presentation/routing/finance_routes.dart';
import 'package:accounting_software/app/features/finance/shared/presentation/finance_access_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../domain/opening_models.dart';
import '../domain/opening_repository.dart';
import 'localization/opening_keys.dart';
import 'opening_access.dart';
import 'opening_cubit.dart';
import 'opening_fields.dart';
import 'opening_matrix.dart';
import 'opening_review.dart';

class OpeningPage extends StatefulWidget {
  const OpeningPage({super.key, required this.repository, this.writer});
  final OpeningRepository repository;
  final OpeningWriter? writer;

  @override
  State<OpeningPage> createState() => _OpeningPageState();
}

class _OpeningPageState extends State<OpeningPage> {
  OpeningCubit? _flow;

  @override
  void initState() {
    super.initState();
    _sync(context.read<AccessCubit>());
  }

  void _sync(AccessCubit access) {
    final status = access.state.status;
    if (status == AccessStatus.loading || status == AccessStatus.failure) {
      _flow?.suspend();
      return;
    }
    final scope = OpeningScope.from(access);
    final current = _flow;
    if (current != null && scope == current.scope) {
      current.resume();
      return;
    }
    if (current != null) unawaited(current.close());
    _flow = scope == null
        ? null
        : (OpeningCubit(widget.repository, scope, writer: widget.writer)
            ..start());
  }

  @override
  void dispose() {
    final flow = _flow;
    if (flow != null) unawaited(flow.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocConsumer<AccessCubit, AccessState>(
    listener: (context, _) => _sync(context.read<AccessCubit>()),
    builder: (context, access) {
      final flow = _flow;
      if (!access.isReady || flow == null) {
        return FinanceAccessPage(
          titleKey: OpeningKeys.title,
          access: context.read<AccessCubit>(),
        );
      }
      return BlocProvider.value(
        key: ObjectKey(flow),
        value: flow,
        child: const _OpeningWizard(),
      );
    },
  );
}

class _OpeningWizard extends StatelessWidget {
  const _OpeningWizard();

  Future<void> _finish(BuildContext context, OpeningCubit flow) async {
    if (flow.dirty) {
      final discard = await showConfirmDialog(
        context,
        titleKey: OpeningKeys.title,
        messageKey: TemplateKeys.unsavedChanges,
        severity: ConfirmDialogSeverity.warning,
      );
      if (!discard || !context.mounted) return;
      flow.clear(all: true);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (context.mounted) context.go(FinanceRoutes.overview.path);
    });
  }

  @override
  Widget build(BuildContext context) {
    final flow = context.watch<OpeningCubit>();
    return WizardScaffold(
      titleKey: OpeningKeys.title,
      steps: [
        for (final step in OpeningStep.values)
          AppStep(
            label: OpeningKeys.step(step),
            hasError: flow.errors(step).isNotEmpty,
          ),
      ],
      currentIndex: flow.step.index,
      onStepChanged: (index) => flow.goTo(OpeningStep.values[index]),
      validateStep: (_) async => flow.validateAdvance(),
      onFinish: () => _finish(context, flow),
      canAdvance: flow.step != OpeningStep.readiness || !flow.unresolved,
      stepBuilder: (context, _) => FormSection(
        children: [
          AppBreadcrumb(
            items: [
              AppBreadcrumbItem(
                label: NavKeys.finance,
                onTap: flow.busy
                    ? null
                    : () => context.go(FinanceRoutes.overview.path),
              ),
              const AppBreadcrumbItem(label: OpeningKeys.title),
            ],
          ),
          _OpeningStepBody(key: ValueKey(flow.step), flow: flow),
        ],
      ),
      backLabelKey: OpeningKeys.back,
      nextLabelKey: OpeningKeys.next,
      finishLabelKey: OpeningKeys.finish,
      dirty: flow.dirty,
      saving: flow.busy,
      onDiscard: () => flow.clear(all: true),
    );
  }
}

class _OpeningStepBody extends StatelessWidget {
  const _OpeningStepBody({super.key, required this.flow});
  final OpeningCubit flow;

  @override
  Widget build(BuildContext context) {
    final step = flow.step;
    if (!flow.allows(step)) {
      return const InlineBanner(messageKey: OpeningKeys.noPermission);
    }
    if (step == OpeningStep.readiness) {
      return OpeningReadinessView(flow: flow);
    }
    final failure = flow.failure(step);
    final data = flow.lookups;
    if (failure != null) {
      return FormSection(
        children: [
          InlineBanner(
            messageKey: failure.messageKey,
            variant: InlineBannerVariant.error,
          ),
          AppButton(CommonKeys.retry, onPressed: () => flow.load(step)),
        ],
      );
    }
    if (data == null) return const AppSkeleton.block();
    final preview = flow.preview;
    return FormSection(
      title: OpeningKeys.step(step),
      children: [
        OpeningOperationStatus(flow: flow),
        if (!flow.postingAvailable)
          const InlineBanner(
            messageKey: OpeningKeys.blocked,
            variant: InlineBannerVariant.warning,
          ),
        OpeningFields(cubit: flow, data: data),
        if (step == OpeningStep.stock)
          OpeningStockFields(flow: flow, data: data),
        if (flow.draft.dirty)
          AppButton(
            OpeningKeys.clear,
            onPressed: flow.busy ? null : () => flow.clear(),
          ),
        AppButton(
          OpeningKeys.preview,
          onPressed: flow.busy ? null : flow.makePreview,
        ),
        if (preview != null) OpeningPreview(flow: flow, command: preview),
      ],
    );
  }
}

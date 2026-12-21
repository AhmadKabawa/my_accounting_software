import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_message/message_view_widgets.dart';
import 'package:dartz/dartz.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_confirm_dialog/confirm_dialog.dart';

/// Common confirmation flows for CRUD records; feature Cubits provide actions.
abstract final class CrudConfirmations {
  static Future<bool> delete(
    BuildContext context, {
    required AppKey titleKey,
    required AppKey messageKey,
    Map<String, String>? messageArgs,
    required String targetName,
    required Future<Either<Failure, Unit>> Function() onDelete,
  }) => showConfirmDialog(
    context,
    titleKey: titleKey,
    titleArgs: {'name': targetName},
    messageKey: messageKey,
    messageArgs: messageArgs,
    targetName: targetName,
    severity: ConfirmDialogSeverity.critical,
    onConfirm: () async =>
        (await onDelete()).fold((failure) => failure.messageKey, (_) => null),
  );

  static void _showStatusUndo(
    BuildContext context, {
    required String targetName,
    Object? dedupeKey,
    required Future<Either<Failure, Unit>> Function() undo,
  }) {
    MessageViewWidgets.showMessage(
      context,
      messageKey: CommonKeys.statusUpdated,
      messageArgs: {'name': targetName},
      type: MessageType.success,
      actionKey: CommonKeys.undo,
      dedupeKey: dedupeKey ?? 'status:$targetName',
      onAction: () async {
        final result = await undo();
        if (!context.mounted) return;
        result.fold(
          (failure) => MessageViewWidgets.showMessage(
            context,
            messageKey: failure.messageKey,
            type: MessageType.error,
          ),
          (_) => MessageViewWidgets.showMessage(
            context,
            messageKey: CommonKeys.statusUndo,
            messageArgs: {'name': targetName},
            type: MessageType.success,
          ),
        );
      },
    );
  }

  /// Activating is immediate; deactivating is confirmed because it changes
  /// availability for users of the record.
  static Future<void> status(
    BuildContext context, {
    required bool isActive,
    bool confirmActivation = false,
    required String targetName,
    Object? dedupeKey,
    required AppKey titleKey,
    required AppKey messageKey,
    Map<String, String>? messageArgs,
    required Future<Either<Failure, Unit>> Function() onActivate,
    required Future<Either<Failure, Unit>> Function() onDeactivate,
  }) async {
    if (!isActive && !confirmActivation) {
      final result = await onActivate();
      if (!context.mounted) return;
      result.fold(
        (failure) => MessageViewWidgets.showMessage(
          context,
          messageKey: failure.messageKey,
          type: MessageType.error,
        ),
        (_) => _showStatusUndo(
          context,
          targetName: targetName,
          dedupeKey: dedupeKey,
          undo: onDeactivate,
        ),
      );
      return;
    }
    await showConfirmDialog(
      context,
      titleKey: titleKey,
      messageKey: messageKey,
      messageArgs: messageArgs,
      targetName: targetName,
      severity: ConfirmDialogSeverity.warning,
      onConfirm: () async {
        final result = await (isActive ? onDeactivate() : onActivate());
        return result.fold((failure) => failure.messageKey, (_) {
          _showStatusUndo(
            context,
            targetName: targetName,
            dedupeKey: dedupeKey,
            undo: isActive ? onActivate : onDeactivate,
          );
          return null;
        });
      },
    );
  }
}

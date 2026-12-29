import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/access/cubit/access_cubit.dart';
import 'package:accounting_software/app/core/presentation/widgets/one_time_secret/one_time_secret.dart';

import 'admin_keys.dart';
import 'routing/admin_routes.dart';

Future<void> revealAdminPassword(
  BuildContext context,
  AccessCubit access,
  String actorId,
  String password, {
  bool flagFailed = false,
}) => showOneTimeSecret(
  context,
  value: password,
  title: AdminKeys.secret,
  instructions: AdminKeys.secretHint,
  copy: AdminKeys.copy,
  copied: AdminKeys.copied,
  done: AdminKeys.done,
  warning: flagFailed ? AdminKeys.flagFailed : null,
  authorized: () =>
      access.can(AdminRoutes.permission) &&
      access.state.snapshot?.userId == actorId,
  authorizationChanges: access.stream.map<void>((_) {}),
);

import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/core/localization/translations/app_key.dart';
import 'package:accounting_software/app/core/localization/keys/common_keys.dart';
import 'package:accounting_software/app/core/localization/keys/message_keys.dart';
import 'package:accounting_software/app/core/presentation/design_system/tokens/app_motion.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/extension/ui_extension.dart';
import 'package:accounting_software/app/core/presentation/design_system/responsive/engine/screen_engine.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_badge/app_badge_style.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_button/app_icon_button.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_icon/app_icon.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_inline_banner/inline_banner.dart';
import 'package:accounting_software/app/core/presentation/widgets/app_text/app_text.dart';

enum MessageType { error, success, warning, info, loading }

/// نظام الرسائل الموحد (Toast / Dialog / Loading، وبانر داخل الشاشة).
///
/// - النص: مفتاح ترجمة `messageKey` (المفضل) أو `message` نص جاهز للتوافق.
///   الترجمة تتم وقت العرض فتحترم اللغة الحالية.
/// - **ممنوع تمرير نص الخادم أو نص استثناء إلى `message:`/`title:`** (R2 وقرار-76):
///   قد يحمل تفاصيل SQL أو أسماء جداول. المسار الآمن هو `Failure.messageKey`
///   (مفتاح مترجم من رمز الخطأ) أو [failureBanner]. التفاصيل التقنية تُسجَّل
///   في `ExceptionMapper` عبر `Logger`، ولا تُعرض.
/// - الألوان: خلفية هادئة ونص ملوّن من توكنات الحبات (`AppSaasColors`)، نفس
///   مصدر `AppBadge`. الخطأ لا يأخذ لون النجاح أبداً، والأيقونة تُعرض فعلاً.
/// - Toast: نص مختصر (3 أسطر)، أيقونة دلالية، زر إغلاق، وإجراء اختياري
///   ([showMessage] `actionKey` + `onAction`)، بعرض محدود على التابلت والديسكتوب،
///   وبحد أقصى ثلاث رسائل ظاهرة. الرسائل المتطابقة في النوع والنص والوسائط
///   و`dedupeKey` لا تُعرض مرتين.
/// - loading: Dialog حاجب مخصص للعمليات التي لا يصح معها التفاعل. حيث يمكن
///   مؤشر مضمّن (زر `isLoading`، `refreshing` في القوائم، هياكل Skeleton) يُفضَّل
///   ولا يُستعمل هذا الحاجب (قرار UI-04 في docs/design/UI_DECISIONS_LOG.md).
/// - الأخطاء التي على المستخدم قراءتها كاملة (رفض قاعدة، تحقق) تُعرض داخل
///   النموذج بـ [failureBanner] لا بـ Toast زائل.
class MessageViewWidgets {
  MessageViewWidgets._();

  /// اسم مسار نوافذ الرسائل (Dialog/Loading) على الـ root navigator؛ به
  /// يعرف [hideMessage] أن أعلى مسار هو رسالة وليس صفحة أو نافذة أخرى.
  static const _routeName = 'message_view_widgets.dialog';
  static const _routeSettings = RouteSettings(name: _routeName);

  /// عرض رسالة عامة.
  ///
  /// مرّر [messageKey] أو [message] (أحدهما على الأقل؛ يُفضَّل المفتاح).
  /// [title] / [titleKey] للعنوان في الـ Dialog فقط.
  /// [isDialog] لإظهار Dialog بدل Toast (لا ينطبق على loading).
  static void showMessage(
    BuildContext context, {
    AppKey? messageKey,
    String? message,
    AppKey? titleKey,
    String? title,
    MessageType type = MessageType.info,
    bool isDialog = false,
    AppKey? actionKey,
    VoidCallback? onAction,
    Map<String, String>? messageArgs,
    Object? dedupeKey,
  }) {
    assert(
      messageKey != null || message != null,
      'MessageViewWidgets.showMessage needs messageKey or message',
    );

    final text = _text(messageKey, message, AppTextType.bodyLarge);

    if (type == MessageType.loading) {
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        routeSettings: _routeSettings,
        builder: (dialogContext) => PopScope(
          canPop: false,
          child: Center(
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: dialogContext.ui.radius.xl,
              ),
              child: Padding(
                padding: dialogContext.ui.padding.all(AppSpacing.xl),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      color: dialogContext.ui.theme.colors.primary,
                    ),
                    if (messageKey != null ||
                        (message != null && message.isNotEmpty)) ...[
                      dialogContext.ui.spacing.gap(AppSpacing.md),
                      text,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      return;
    }

    final style = _MessageStyle.of(context, type);

    if (isDialog) {
      showDialog<void>(
        context: context,
        routeSettings: _routeSettings,
        builder: (dialogContext) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: dialogContext.ui.radius.xl,
          ),
          title: Row(
            children: [
              AppIcon(
                style.icon,
                size: AppIconSize.lg,
                color: style.foreground,
              ),
              if (titleKey != null || title != null) ...[
                dialogContext.ui.spacing.gap(AppSpacing.sm),
                Expanded(
                  child: _text(titleKey, title, AppTextType.titleMedium),
                ),
              ],
            ],
          ),
          content: text,
          actions: [
            AppButton(
              CommonKeys.ok,
              variant: type == MessageType.error
                  ? AppButtonVariant.danger
                  : AppButtonVariant.primary,
              onPressed: () => Navigator.of(dialogContext).pop(),
            ),
          ],
        ),
      );
      return;
    }

    _showToast(
      context,
      style: style,
      type: type,
      messageKey: messageKey,
      message: message,
      actionKey: actionKey,
      onAction: onAction,
      messageArgs: messageArgs,
      dedupeKey: dedupeKey,
    );
  }

  /// One overlay host per root Overlay. Duplicate identity includes the
  /// translated message, its arguments and an optional record-specific key.
  static final Expando<AppToastHost> _toastHosts = Expando('toastHosts');

  static void _showToast(
    BuildContext context, {
    required _MessageStyle style,
    required MessageType type,
    required AppKey? messageKey,
    required String? message,
    required AppKey? actionKey,
    required VoidCallback? onAction,
    required Map<String, String>? messageArgs,
    required Object? dedupeKey,
  }) {
    final text = messageKey != null
        ? messageKey.tr(context: context, namedArgs: messageArgs)
        : (message ?? '');
    final argsIdentity = messageArgs == null
        ? ''
        : (messageArgs.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))
              .map((entry) => '${entry.key}=${entry.value}')
              .join('&');
    final identity = '${type.name}|$text|$argsIdentity|${dedupeKey ?? ''}';
    final overlay = Overlay.of(context, rootOverlay: true);
    final host = _toastHosts[overlay] ??= AppToastHost._(overlay);
    host.show(
      _ToastMessage(
        identity: identity,
        text: text,
        type: type,
        style: style,
        actionKey: actionKey,
        onAction: onAction,
      ),
    );
  }

  /// يُخفي أعلى رسالة Dialog/Loading مفتوحة فقط.
  ///
  /// - لا يُغلق صفحة ولا نافذة ليست من هذا النظام: يفحص اسم أعلى مسار قبل
  ///   أن يُغلقه، فلا أثر له إن لم توجد رسالة (استدعاء مزدوج آمن).
  /// - يعمل على الـ root navigator كما يفعل `showDialog`، فيصل إلى النافذة
  ///   حتى من سياق داخل ShellRoute (navigator متداخل).
  /// - لا يمسّ Toast: يُغلق بزر الإغلاق أو بمهلته.
  static void hideMessage(BuildContext context) {
    final navigator = Navigator.maybeOf(context, rootNavigator: true);
    if (navigator == null) return;

    // `popUntil` يستدعي الـ predicate على أعلى مسار ولا يُغلق شيئاً إذا أعاد
    // true: نقرأ به اسم أعلى مسار دون أن نفترض أنه رسالة.
    var topIsMessage = false;
    navigator.popUntil((route) {
      topIsMessage = route.settings.name == _routeName;
      return true;
    });
    if (topIsMessage) navigator.pop();
  }

  /// بانر خطأ داخل النموذج لـ [failure] (C38)، ويفصل نوعين:
  ///
  /// - **تحقق/رفض قاعدة** (`ValidationFailure`، ومنه رموز `ERPnn`): عنوانه
  ///   [MessageKeys.validationTitle]، فالمستخدم يستطيع تصحيحه.
  /// - **عطل نظام** (شبكة، خادم، غير متوقع، تخزين): عنوانه
  ///   [MessageKeys.systemTitle]، والنص عام ومترجم.
  /// - غير ذلك (جلسة، صلاحية، غير موجود): بلا عنوان، النص وحده.
  ///
  /// النص دائماً `failure.messageKey` (مفتاح مترجم)، فلا يصل إلى الشاشة نص
  /// الخادم ولا SQL ولا أسماء جداول ولا رسالة استثناء.
  static InlineBanner failureBanner(
    Failure failure, {
    Key? key,
    VoidCallback? onDismiss,
  }) => InlineBanner(
    key: key,
    variant: InlineBannerVariant.error,
    titleKey: switch (failure) {
      ValidationFailure() => MessageKeys.validationTitle,
      NetworkFailure() ||
      ServerFailure() ||
      UnexpectedFailure() ||
      CacheFailure() => MessageKeys.systemTitle,
      _ => null,
    },
    messageKey: failure.messageKey,
    onDismiss: onDismiss,
  );

  static void hideKeyboard() {
    FocusManager.instance.primaryFocus?.unfocus();
  }

  static Widget _text(
    AppKey? key,
    String? raw,
    AppTextType type, {
    Color? color,
  }) => key != null
      ? AppText(key, type: type, color: color)
      : AppText.raw(raw ?? '', type: type, color: color);
}

class _ToastMessage {
  _ToastMessage({
    required this.identity,
    required this.text,
    required this.type,
    required this.style,
    required this.actionKey,
    required this.onAction,
  });

  final String identity;
  final String text;
  final MessageType type;
  final _MessageStyle style;
  final AppKey? actionKey;
  final VoidCallback? onAction;
  bool isDismissing = false;
  Timer? timer;
  Timer? dismissTimer;
}

class AppToastHost extends ChangeNotifier {
  AppToastHost._(this.overlay);

  static const _maxVisibleMessages = 3;

  final OverlayState overlay;
  final List<_ToastMessage> messages = [];
  final Queue<_ToastMessage> _pendingMessages = Queue<_ToastMessage>();
  OverlayEntry? _entry;
  bool _inserted = false;

  void show(_ToastMessage message) {
    if (messages.any((item) => item.identity == message.identity) ||
        _pendingMessages.any((item) => item.identity == message.identity)) {
      return;
    }
    if (messages.length == _maxVisibleMessages) {
      _pendingMessages.addLast(message);
      _startDismiss(messages.first);
      return;
    }
    _add(message);
    _entry ??= OverlayEntry(builder: (_) => _ToastOverlay(controller: this));
    if (!_inserted) {
      overlay.insert(_entry!);
      _inserted = true;
    }
    notifyListeners();
  }

  void _add(_ToastMessage message) {
    messages.add(message);
    if (message.type != MessageType.error) {
      message.timer = Timer(
        const Duration(seconds: 3),
        () => remove(message.identity),
      );
    }
  }

  void remove(String identity) {
    final index = messages.indexWhere((item) => item.identity == identity);
    if (index < 0 || messages[index].isDismissing) return;
    final message = messages[index];
    _startDismiss(message);
  }

  void _startDismiss(_ToastMessage message, {bool notify = true}) {
    if (message.isDismissing) return;
    message.isDismissing = true;
    message.timer?.cancel();
    message.dismissTimer = Timer(
      AppMotion.duration(overlay.context, AppMotionDuration.fast),
      () => _finishDismiss(message.identity),
    );
    if (notify) notifyListeners();
  }

  void _finishDismiss(String identity) {
    final index = messages.indexWhere((item) => item.identity == identity);
    if (index < 0) return;
    final removed = messages.removeAt(index);
    removed.timer?.cancel();
    removed.dismissTimer?.cancel();
    while (_pendingMessages.isNotEmpty &&
        messages.length < _maxVisibleMessages) {
      _add(_pendingMessages.removeFirst());
    }
    if (_pendingMessages.isNotEmpty && messages.length == _maxVisibleMessages) {
      _startDismiss(messages.first, notify: false);
    }
    if (messages.isEmpty && _pendingMessages.isEmpty) {
      _entry?.remove();
      _entry = null;
      _inserted = false;
    }
    notifyListeners();
  }

  void clear() {
    for (final message in messages) {
      message.timer?.cancel();
      message.dismissTimer?.cancel();
    }
    messages.clear();
    _pendingMessages.clear();
    _entry?.remove();
    _entry = null;
    _inserted = false;
  }
}

class _ToastOverlay extends StatelessWidget {
  const _ToastOverlay({required this.controller});

  final AppToastHost controller;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: SafeArea(
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          if (controller.messages.isEmpty) return const SizedBox.shrink();
          final mobile = ScreenEngine.isMobile(context);
          final stack = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final message in controller.messages)
                Padding(
                  key: ValueKey(message.identity),
                  padding: EdgeInsets.only(bottom: context.ui.spacing.sm),
                  child: _ToastCard(
                    message: message,
                    onClose: () => controller.remove(message.identity),
                  ),
                ),
            ],
          );
          return Align(
            alignment: mobile
                ? Alignment.topCenter
                : AlignmentDirectional.topEnd,
            child: Padding(
              padding: context.ui.padding.all(AppSpacing.md),
              child: mobile
                  ? SizedBox(width: double.infinity, child: stack)
                  : SizedBox(
                      width: context.ui.size.width(AppComponentSize.toastWidth),
                      child: stack,
                    ),
            ),
          );
        },
      ),
    ),
  );
}

class _ToastCard extends StatefulWidget {
  const _ToastCard({required this.message, required this.onClose});

  final _ToastMessage message;
  final VoidCallback onClose;

  @override
  State<_ToastCard> createState() => _ToastCardState();
}

class _ToastCardState extends State<_ToastCard> {
  bool _shown = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _shown = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final message = widget.message;
    final visible = _shown && !message.isDismissing;
    final duration = AppMotion.duration(context, AppMotionDuration.fast);
    final curve = visible ? AppMotion.enter : AppMotion.exit;
    return AnimatedOpacity(
      duration: duration,
      curve: curve,
      opacity: visible ? 1 : 0,
      child: AnimatedSlide(
        duration: duration,
        curve: curve,
        offset: visible ? Offset.zero : const Offset(0, -0.08),
        child: _buildCard(context, message),
      ),
    );
  }

  Widget _buildCard(BuildContext context, _ToastMessage message) {
    final style = message.style;
    final hasAction = message.actionKey != null && message.onAction != null;
    return Material(
      color: style.background,
      shape: RoundedRectangleBorder(
        borderRadius: AppSurfaceShape.tableBand.circular(context),
        side: BorderSide(
          color: style.foreground,
          width: AppBorderWidth.thin.of(context),
        ),
      ),
      child: Padding(
        padding: context.ui.padding.all(AppSpacing.md),
        child: Semantics(
          liveRegion: true,
          container: true,
          child: Row(
            children: [
              ExcludeSemantics(
                child: AppIcon(
                  style.icon,
                  size: AppIconSize.md,
                  color: style.foreground,
                ),
              ),
              context.ui.spacing.gap(AppSpacing.sm),
              Expanded(
                child: AppText.raw(
                  message.text,
                  type: AppTextType.bodyMedium,
                  color: style.foreground,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (hasAction)
                AppButton(
                  message.actionKey!,
                  variant: AppButtonVariant.text,
                  size: AppButtonSize.small,
                  onPressed: () {
                    widget.onClose();
                    message.onAction!();
                  },
                ),
              AppIconButton(
                AppIcons.close,
                tooltipKey: MessageKeys.close,
                size: AppButtonSize.small,
                color: style.foreground,
                onPressed: widget.onClose,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// ألوان وأيقونة كل نوع رسالة (غير loading). [background] هادئة و[foreground]
/// للنص والأيقونة والحد؛ كلاهما من توكنات الحبات (فاتح وداكن).
class _MessageStyle {
  const _MessageStyle(this.background, this.foreground, this.icon);

  final Color background;
  final Color foreground;
  final AppIconData icon;

  factory _MessageStyle.of(BuildContext context, MessageType type) {
    final (tone, icon) = switch (type) {
      MessageType.error => (AppBadgeTone.error, AppIcons.error),
      MessageType.success => (AppBadgeTone.success, AppIcons.success),
      MessageType.warning => (AppBadgeTone.warning, AppIcons.warning),
      MessageType.info ||
      MessageType.loading => (AppBadgeTone.info, AppIcons.info),
    };
    final (foreground, background) = AppBadgeStyle.toneColors(context, tone);
    return _MessageStyle(background, foreground, icon);
  }
}

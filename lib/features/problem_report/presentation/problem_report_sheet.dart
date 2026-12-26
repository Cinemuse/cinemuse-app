import 'dart:async';

import 'package:cinemuse_app/core/error/app_failure.dart';
import 'package:cinemuse_app/core/presentation/theme/app_theme.dart';
import 'package:cinemuse_app/core/utils/app_logger.dart';
import 'package:cinemuse_app/features/problem_report/application/problem_report_sender.dart';
import 'package:cinemuse_app/features/problem_report/domain/problem_report.dart';
import 'package:cinemuse_app/features/problem_report/domain/report_screenshot.dart';
import 'package:cinemuse_app/l10n/app_localizations.dart';
import 'package:cinemuse_app/shared/widgets/app_bottom_sheet.dart';
import 'package:cinemuse_app/shared/widgets/app_snackbar.dart';
import 'package:cinemuse_app/shared/widgets/dpad_text_box.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// "Report a problem": a few words and a screenshot, sent with the version,
/// the device and the app's log. From the player it also shows the [title]
/// and the [error], and the words are optional.
class ProblemReportSheet extends ConsumerStatefulWidget {
  final String? title;
  final String? error;

  const ProblemReportSheet({super.key, this.title, this.error});

  /// Shows the sheet, then a thank-you when the report was sent.
  static Future<void> show(
    BuildContext context, {
    String? title,
    String? error,
  }) async {
    final isSent = await AppBottomSheet.show<bool>(
      context: context,
      constraints: const BoxConstraints(maxWidth: 520),
      child: ProblemReportSheet(title: title, error: error),
    );
    if (isSent != true || !context.mounted) return;
    AppSnackBar.show(
      context,
      message: AppLocalizations.of(context)!.reportSent,
    );
  }

  @override
  ConsumerState<ProblemReportSheet> createState() => _ProblemReportSheetState();
}

class _ProblemReportSheetState extends ConsumerState<ProblemReportSheet> {
  static const _logTag = 'ProblemReportSheet';

  final _messageController = TextEditingController();
  ReportScreenshot? _screenshot;
  bool _isSending = false;

  /// Why the last press did nothing, shown above the buttons.
  String? _problem;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _addScreenshot() async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final picked = await ref
          .read(problemReportSenderProvider)
          .pickScreenshot();
      if (!mounted || picked == null) return;
      setState(() {
        _screenshot = picked;
        _problem = null;
      });
    } on Object catch (e, s) {
      AppLogger.warn(_logTag, 'Picture not added', error: e, stackTrace: s);
      if (!mounted) return;
      setState(
        () => _problem = e is ValidationFailure
            ? l10n.reportScreenshotRefused
            : l10n.reportScreenshotFailed,
      );
    }
  }

  Future<void> _send() async {
    if (_isSending) return;
    final l10n = AppLocalizations.of(context)!;
    final message = _messageController.text;
    if (widget.error == null && message.trim().isEmpty) {
      setState(() => _problem = l10n.reportMessageMissing);
      return;
    }
    setState(() {
      _isSending = true;
      _problem = null;
    });
    try {
      await ref
          .read(problemReportSenderProvider)
          .send(
            message: message,
            title: widget.title,
            error: widget.error,
            screenshot: _screenshot,
          );
      if (mounted) Navigator.of(context).pop(true);
    } on Object catch (e, s) {
      AppLogger.warn(_logTag, 'Report not sent', error: e, stackTrace: s);
      if (!mounted) return;
      setState(() {
        _isSending = false;
        _problem = l10n.reportNotSent;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final error = widget.error;
    final screenshot = _screenshot;
    final problem = _problem;

    return AppBottomSheet(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          24,
          8,
          24,
          // The on-screen keyboard mustn't cover the box being typed in.
          MediaQuery.viewInsetsOf(context).bottom + 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.reportProblem, style: DesktopTypography.subtitle),
            const SizedBox(height: 16),
            if (error != null) ...[
              _PlayerProblem(title: widget.title, error: error),
              const SizedBox(height: 16),
            ],
            _MessageBox(
              controller: _messageController,
              hint: error == null
                  ? l10n.reportMessageHint
                  : l10n.reportMessageOptionalHint,
              isEnabled: !_isSending,
            ),
            const SizedBox(height: 16),
            if (screenshot == null)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: OutlinedButton.icon(
                  onPressed: _isSending
                      ? null
                      : () => unawaited(_addScreenshot()),
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(l10n.reportAddScreenshot),
                ),
              )
            else
              _AddedScreenshot(
                bytes: screenshot.bytes,
                onRemove: _isSending
                    ? null
                    : () => setState(() => _screenshot = null),
              ),
            const SizedBox(height: 16),
            Text(
              l10n.reportWhatIsSent,
              style: const TextStyle(color: AppTheme.textMuted, fontSize: 12),
            ),
            if (problem != null) ...[
              const SizedBox(height: 16),
              Text(problem, style: const TextStyle(color: AppTheme.error)),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l10n.commonCancel),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSending ? null : () => unawaited(_send()),
                    child: _isSending
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(l10n.reportSend),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// What the player's error screen said, already part of the report.
class _PlayerProblem extends StatelessWidget {
  final String? title;
  final String error;

  const _PlayerProblem({required this.title, required this.error});

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: AppTheme.radius12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(
              title,
              style: const TextStyle(
                color: AppTheme.textWhite,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
          ],
          Text(
            error,
            style: const TextStyle(color: AppTheme.textMuted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _MessageBox extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final bool isEnabled;

  const _MessageBox({
    required this.controller,
    required this.hint,
    required this.isEnabled,
  });

  @override
  Widget build(BuildContext context) {
    const border = OutlineInputBorder(
      borderRadius: AppTheme.radius12,
      borderSide: BorderSide(color: AppTheme.borderSubtle),
    );
    return DpadTextBox(
      isMultiline: true,
      borderRadius: AppTheme.radius12,
      builder: (context, textNode, stopTyping) => TextField(
        controller: controller,
        focusNode: textNode,
        readOnly: !isEnabled,
        minLines: 3,
        maxLines: 6,
        keyboardType: TextInputType.multiline,
        textCapitalization: TextCapitalization.sentences,
        inputFormatters: [
          LengthLimitingTextInputFormatter(ProblemReport.maxMessageLength),
        ],
        style: const TextStyle(color: AppTheme.textWhite, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(color: AppTheme.textMuted),
          filled: true,
          fillColor: AppTheme.surface,
          contentPadding: const EdgeInsets.all(14),
          border: border,
          enabledBorder: border,
          focusedBorder: const OutlineInputBorder(
            borderRadius: AppTheme.radius12,
            borderSide: BorderSide(color: AppTheme.accent),
          ),
        ),
      ),
    );
  }
}

class _AddedScreenshot extends StatelessWidget {
  final Uint8List bytes;
  final VoidCallback? onRemove;

  const _AddedScreenshot({required this.bytes, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Row(
      children: [
        ClipRRect(
          borderRadius: AppTheme.radiusMd,
          child: Image.memory(
            bytes,
            width: 56,
            height: 56,
            fit: BoxFit.cover,
            cacheWidth: 168,
            // Damaged past its first bytes: it can still be sent.
            errorBuilder: (_, _, _) => const SizedBox.square(
              dimension: 56,
              child: Icon(Icons.image_outlined, color: AppTheme.textMuted),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(l10n.reportScreenshotAdded)),
        IconButton(
          onPressed: onRemove,
          tooltip: l10n.reportRemoveScreenshot,
          icon: const Icon(Icons.close),
        ),
      ],
    );
  }
}

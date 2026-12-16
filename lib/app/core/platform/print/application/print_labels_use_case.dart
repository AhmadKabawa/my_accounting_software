import '../device/printer_profile.dart';
import '../encoding/label_encoder.dart';
import '../label/label_batch.dart';
import '../print_payload.dart';
import '../print_result.dart';
import '../transport/print_transport.dart';

/// Coordinates validation, encoding and dispatch without platform knowledge.
final class PrintLabelsUseCase {
  PrintLabelsUseCase({
    required List<LabelEncoder> encoders,
    required List<PrintTransport> transports,
  }) : encoders = List.unmodifiable(encoders),
       transports = List.unmodifiable(transports);

  final List<LabelEncoder> encoders;
  final List<PrintTransport> transports;

  Future<PrintLabelsOutcome> call({
    required LabelBatch batch,
    required PrinterProfile profile,
  }) async {
    final issue = batch.validate();
    if (issue != LabelBatchIssue.none) return PrintLabelsInvalid(issue);

    final encoder = encoders.where((e) => e.language == profile.language)
        .firstOrNull;
    if (encoder == null) {
      return const PrintLabelsUnsupported(PrintUnsupportedReason.noEncoder);
    }
    if (profile.media.kind == MediaKind.gap &&
        encoder.language == PrinterLanguage.escPos) {
      return const PrintLabelsUnsupported(
        PrintUnsupportedReason.gapMediaNotImplemented,
      );
    }
    if (!encoder.supports(profile)) {
      return const PrintLabelsUnsupported(
        PrintUnsupportedReason.gapMediaNotImplemented,
      );
    }
    final transport = transports.where((t) => t.kind == profile.transport &&
        t.isAvailable).firstOrNull;
    if (transport == null) {
      return const PrintLabelsUnsupported(PrintUnsupportedReason.noTransport);
    }

    try {
      final payload = await encoder.encode(batch, profile);
      final result = await transport.send(payload);
      if (result is PrintDispatched) return const PrintLabelsDispatched();
      if (result is PrintFailed) {
        return PrintLabelsFailed(result.error, PrintFailureKind.unknown);
      }
      return const PrintLabelsUnsupported(PrintUnsupportedReason.noTransport);
    } catch (error) {
      return PrintLabelsFailed(error, PrintFailureKind.unknown);
    }
  }
}

/// Reasons a profile cannot be dispatched by the available pipeline.
enum PrintUnsupportedReason { gapMediaNotImplemented, noEncoder, noTransport }

/// Normalized transport failure categories for feature-level translation.
enum PrintFailureKind { portBusy, disconnected, paperOut, timeout, unknown }

/// Result of a label-print request.
sealed class PrintLabelsOutcome {
  const PrintLabelsOutcome();
}

final class PrintLabelsDispatched extends PrintLabelsOutcome {
  const PrintLabelsDispatched();
}

final class PrintLabelsUnsupported extends PrintLabelsOutcome {
  const PrintLabelsUnsupported(this.reason);
  final PrintUnsupportedReason reason;
}

final class PrintLabelsFailed extends PrintLabelsOutcome {
  const PrintLabelsFailed(this.error, this.kind);
  final Object error;
  final PrintFailureKind kind;
}

final class PrintLabelsInvalid extends PrintLabelsOutcome {
  const PrintLabelsInvalid(this.issue);
  final LabelBatchIssue issue;
}

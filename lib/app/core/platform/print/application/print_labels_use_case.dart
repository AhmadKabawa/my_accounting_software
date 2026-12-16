import 'dart:async';

import '../device/media_spec.dart';
import '../device/printer_profile.dart';
import '../encoding/label_encoder.dart';
import '../label/label_batch.dart';
import '../print_result.dart';
import '../transport/print_transport.dart';
import '../transport/print_transport_failure.dart';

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

    LabelEncoder? encoder;
    for (final candidate in encoders) {
      if (candidate.language == profile.language) {
        encoder = candidate;
        break;
      }
    }
    if (encoder == null) {
      return const PrintLabelsUnsupported(PrintUnsupportedReason.noEncoder);
    }
    if (!encoder.supports(profile)) {
      final reason = profile.media.kind == MediaKind.gap
          ? PrintUnsupportedReason.gapMediaNotImplemented
          : PrintUnsupportedReason.noEncoder;
      return PrintLabelsUnsupported(reason);
    }

    PrintTransport? transport;
    for (final candidate in transports) {
      if (candidate.kind == profile.transport && candidate.isAvailable) {
        transport = candidate;
        break;
      }
    }
    if (transport == null) {
      return const PrintLabelsUnsupported(PrintUnsupportedReason.noTransport);
    }

    try {
      final payload = await encoder.encode(batch, profile);
      final result = await transport.send(payload);
      if (result is PrintDispatched) return const PrintLabelsDispatched();
      if (result is PrintFailed) {
        final error = result.error;
        final kind = error is PrintTransportException
            ? error.kind
            : error is TimeoutException
                ? PrintFailureKind.timeout
                : PrintFailureKind.unknown;
        return PrintLabelsFailed(error, kind);
      }
      return const PrintLabelsUnsupported(PrintUnsupportedReason.noTransport);
    } catch (error) {
      final kind = error is PrintTransportException
          ? error.kind
          : error is TimeoutException
              ? PrintFailureKind.timeout
              : PrintFailureKind.unknown;
      return PrintLabelsFailed(error, kind);
    }
  }
}

/// Reasons a profile cannot be dispatched by the available pipeline.
enum PrintUnsupportedReason { gapMediaNotImplemented, noEncoder, noTransport }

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

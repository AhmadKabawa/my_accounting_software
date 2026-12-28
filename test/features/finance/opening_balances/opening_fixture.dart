import 'package:accounting_software/app/core/error/failures/failure.dart';
import 'package:accounting_software/app/features/finance/opening_balances/domain/opening_command.dart';
import 'package:accounting_software/app/features/finance/opening_balances/domain/opening_models.dart';
import 'package:accounting_software/app/features/finance/opening_balances/domain/opening_repository.dart';
import 'package:accounting_software/app/features/finance/opening_balances/presentation/opening_access.dart';
import 'package:dartz/dartz.dart';

const testedScope = OpeningScope(
  user: 'accountant',
  branch: 1,
  canOperate: true,
  steps: {
    OpeningStep.stock,
    OpeningStep.cash,
    OpeningStep.customers,
    OpeningStep.suppliers,
    OpeningStep.readiness,
  },
  warehouses: {(1, 1)},
  settings: true,
);
const dollar = OpeningCurrency(7, 'USD', 2);
const variant = OpeningVariant(31, 'Blue / M', 2, 'Blue', 5, 'M');
const readinessFixture = OpeningReadiness(
  requireCostOnSale: false,
  variantsTotal: 19,
  variantsWithoutCost: 4,
  variantsWithStockWithoutCost: 2,
  financialAccountsWithoutOpening: 3,
  openingStockMovements: 5,
);

class OpeningFixture implements OpeningRepository {
  final lookupRequests = <(OpeningStep, int?, OpeningRead)>[];
  final evidenceRequests = <OpeningCommand>[];
  int readinessReads = 0;
  OpeningEvidence result = OpeningEvidence.inconclusive;
  Future<Either<Failure, List<OpeningVariant>>> Function(OpeningRead)?
  variantReply;
  Future<Either<Failure, OpeningLookups>> Function(OpeningRead)? lookupReply;

  @override
  Future<Either<Failure, OpeningLookups>> lookups(
    OpeningStep step,
    int? branch,
    OpeningRead read,
  ) async {
    lookupRequests.add((step, branch, read));
    final reply = lookupReply;
    if (reply != null) return reply(read);
    final targets = switch (step) {
      OpeningStep.stock => const [
        OpeningOption(1, 'Test warehouse', branchId: 1),
        OpeningOption(5, 'Second warehouse', branchId: 1),
      ],
      OpeningStep.cash => const [
        OpeningOption(2, 'Test bank', branchId: 1, currencyId: 7),
      ],
      OpeningStep.customers => const [OpeningOption(3, 'Test customer')],
      OpeningStep.suppliers => const [OpeningOption(4, 'Test supplier')],
      _ => const <OpeningOption>[],
    };
    return Right(
      OpeningLookups(
        targets,
        const [dollar],
        products: const [OpeningOption(8, 'Test product')],
      ),
    );
  }

  @override
  Future<Either<Failure, List<OpeningVariant>>> variants(
    int product,
    OpeningRead read,
  ) async => variantReply == null
      ? const Right([
          variant,
          OpeningVariant(32, 'Red / XL', 3, 'Red', 6, 'XL'),
        ])
      : variantReply!(read);

  @override
  Future<Either<Failure, OpeningReadiness>> readiness(OpeningRead read) async {
    readinessReads++;
    return const Right(readinessFixture);
  }

  @override
  Future<OpeningEvidence> evidence(
    OpeningCommand command,
    OpeningRead read,
  ) async {
    evidenceRequests.add(command);
    return result;
  }
}

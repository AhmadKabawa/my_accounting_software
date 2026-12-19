# Diagnosing and preventing the sizes widget-test hang

## Symptom

The sizes widget tests could finish their assertions but hang while awaiting
`ProductPreviewSnapshotStore.close()` from inside a Flutter `testWidgets`
body. The affected cleanup was part of the final resource-disposal chain
(`SizesSectionCubit`, `ProductPreviewSnapshotStore`, and
`ProductPreviewHub`). The hang was particularly visible in the responsive
sizes test matrix and eventually surfaced as a test timeout / cancelled CI
shard.

## Confirmed cause

A temporary, isolated diagnostic test exercised the cleanup paths A–J and
printed a stage marker immediately before and after each awaited operation.
The results were:

- Awaiting `snapshots.close()` from a `testWidgets` body timed out, both
  with and without first closing the Cubit.
- The equivalent cleanup completed when executed inside
  `tester.runAsync(() async { ... })`.
- The same cleanup completed in an ordinary `test()` (without the widget
  test's `FakeAsync` clock).
- Cubit loading/closing by itself completed.
- The test app/theme setup and the sizes picker/card widget probes completed.

This isolates the blocking boundary to awaiting
`ProductPreviewSnapshotStore.close()` while still inside the widget test's
`FakeAsync` zone. The close operation's asynchronous stream/resource
shutdown does not complete under that controlled clock unless the cleanup
runs in the real asynchronous zone provided by `tester.runAsync`.

**Precision note:** the probes identified the public method whose Future
stalls, not the exact internal await (for example, a particular subscription
cancellation versus controller shutdown). Do not attribute the issue to one
internal statement without a separate instrumented proof.

## Prevention rule

When a widget test must await disposal of this snapshot store, perform the
disposal chain in `tester.runAsync`:

```dart
await tester.runAsync(() async {
  await cubit.close();
  await snapshots.close();
  await hub.close();
});
```

Keep the chain in a `finally` block where appropriate so resources are
released even when an assertion fails. Do not replace the await with an
unawaited close, arbitrary delay, timeout wrapper, skipped test, or removed
test case.

For non-widget `test()` cases, normal asynchronous cleanup remains valid;
existing `pumpEventQueue()` calls in those ordinary tests are not the
problem identified here.

## Verification

The diagnostic probes were temporary and were removed after the investigation.
The final Flutter CI run on commit
`a648ffb9746cb1e3065339b8ff83df42e724f92b` completed successfully:

- test shard 0: 3m 30s
- test shard 1: 4m 00s
- test shard 2: 2m 34s
- format/analyze and the final CI gate: successful

The responsive matrix and the sizes suggestion-comparison test completed.
This is evidence that the reported hang is fixed for the covered test paths;
it is not a guarantee that unrelated tests or future changes can never hang.

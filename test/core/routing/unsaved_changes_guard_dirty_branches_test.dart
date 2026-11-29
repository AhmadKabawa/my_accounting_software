import 'package:flutter_test/flutter_test.dart';
import 'package:accounting_software/app/core/routing/unsaved_changes_guard.dart';

void main() {
  void register(UnsavedChangesGuard guard, Object key, int branch, bool dirty) {
    guard.updateForm(
      key: key,
      branchIndex: branch,
      dirty: dirty,
      confirm: () async => true,
      discard: () {},
    );
  }

  test('dirtyBranches lists the branches that hold a dirty form', () {
    final guard = UnsavedChangesGuard();
    expect(guard.dirtyBranches, isEmpty);

    register(guard, 'a', 2, true);
    register(guard, 'b', 2, true);
    register(guard, 'c', 0, true);
    expect(guard.dirtyBranches, {0, 2});

    register(guard, 'a', 2, false);
    expect(guard.dirtyBranches, {0, 2}); // 'b' still holds branch 2

    guard.unregister('b');
    expect(guard.dirtyBranches, {0});
  });

  test('listeners hear every change of the dirty set', () {
    final guard = UnsavedChangesGuard();
    var heard = 0;
    guard.addListener(() => heard++);
    register(guard, 'a', 1, true);
    register(guard, 'a', 1, false);
    expect(heard, 2);
  });
}

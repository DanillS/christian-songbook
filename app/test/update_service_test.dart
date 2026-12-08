import 'package:flutter_test/flutter_test.dart';
import 'package:songbook/core/services/update_service.dart';

void main() {
  test('compares release tags with the installed version', () {
    expect(compareVersions('0.7.0', '0.6.0'), greaterThan(0));
    expect(compareVersions('v0.6.1', '0.6.0'), greaterThan(0));
    expect(compareVersions('0.6.0', '0.6.0'), 0);
    expect(compareVersions('0.6', '0.6.0'), 0);
    expect(compareVersions('0.5.9', '0.6.0'), lessThan(0));
    expect(compareVersions('1.0.0+12', '1.0.0+9'), 0);
  });

  test('release is flagged as an update only when it is newer', () {
    const release = ReleaseInfo(
      version: '0.7.0',
      url: 'https://example.com',
      name: 'v0.7.0',
      notes: '',
    );
    final update = UpdateCheck(
      currentVersion: '0.6.0',
      checkedAt: DateTime(2026),
      release: release,
    );
    expect(update.hasUpdate, isTrue);

    final same = UpdateCheck(
      currentVersion: '0.7.0',
      checkedAt: DateTime(2026),
      release: release,
    );
    expect(same.hasUpdate, isFalse);
  });
}

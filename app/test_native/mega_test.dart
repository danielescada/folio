// Load the packaged Go shared object without any network or user account.
import 'package:flutter_test/flutter_test.dart';
import 'package:writer/sync/cloud.dart';

void main() {
  test(
    'Packaged MEGA bridge resets its session and rejects unauthenticated sync',
    () async {
      expect((await megaCall({'Op': 'forget'}))['Error'], '');
      await expectLater(
        MegaCloud({}).list(),
        throwsA(isA<CloudFailure>().having((e) => e.code, 'code', 'auth')),
      );
      await expectLater(
        megaCall({'Op': 'read', 'ID': 'unknown'}),
        throwsA(isA<CloudFailure>().having((e) => e.code, 'code', 'invalid')),
      );
    },
  );
}

import 'package:flutter_test/flutter_test.dart';
import 'package:sajda/services/push_message_policy.dart';

void main() {
  test('public console notifications require login and opt-in', () {
    expect(acceptsPush(currentUid: 'a', enabled: true, data: {}), isTrue);
    expect(acceptsPush(currentUid: null, enabled: true, data: {}), isFalse);
    expect(acceptsPush(currentUid: 'a', enabled: false, data: {}), isFalse);
  });
  test('private messages cannot cross accounts', () {
    expect(
      acceptsPush(currentUid: 'a', enabled: true, data: {'uid': 'a'}),
      isTrue,
    );
    expect(
      acceptsPush(currentUid: 'a', enabled: true, data: {'uid': 'b'}),
      isFalse,
    );
    expect(
      acceptsPush(currentUid: 'a', enabled: true, data: {'uid': ''}),
      isFalse,
    );
  });
}

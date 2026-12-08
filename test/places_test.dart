import 'package:adhdhin/data/places.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Places.load completes', () async {
    final sw = Stopwatch()..start();
    final places = await Places.load().timeout(const Duration(seconds: 20));
    // ignore: avoid_print
    print('LOADED in ${sw.elapsedMilliseconds} ms, cities=${places.cities.length}');
  });
}

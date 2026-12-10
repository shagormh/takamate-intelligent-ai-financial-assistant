import 'package:flutter_test/flutter_test.dart';
import 'package:takamate/ai/ml_intent_classifier.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ML classifier predicts intents from trained model', () async {
    await MlIntentClassifier.instance.load();

    expect(
      MlIntentClassifier.instance.predict('kon khate beshi khoroch hoyeche?'),
      'category',
    );
    expect(
      MlIntentClassifier.instance.predict('ei mashe mot koto khoroch?'),
      'month_total',
    );
    expect(
      MlIntentClassifier.instance.predict('gotokal koto khoroch korechi?'),
      'yesterday',
    );
    expect(MlIntentClassifier.instance.predict('xyz qqq zzz'), isNull);
  });
}

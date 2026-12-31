import 'package:flutter_test/flutter_test.dart';
import 'package:two_w/core/common/view_models/base_view_model.dart';
import 'package:two_w/core/network/network_error.dart';

class _ViewModel extends BaseViewModel {
  void start() => setLoading(true);
  void stop() => setLoading(false);
  void fail(NetworkError error) =>
      emit(RessourceViewModelEventType.error, error);
  void succeed() => emit(RessourceViewModelEventType.success);
}

void main() {
  test('prévient la vue à chaque changement de chargement, une seule fois', () {
    final viewModel = _ViewModel();
    var notified = 0;
    viewModel.addListener(() => notified++);

    viewModel.start();
    viewModel.start();
    expect(viewModel.isLoading, isTrue);
    viewModel.stop();

    expect(viewModel.isLoading, isFalse);
    expect(notified, 2);
  });

  test('transmet les événements à la vue', () {
    final viewModel = _ViewModel();
    final events = <(RessourceViewModelEventType, NetworkError?)>[];
    viewModel.onEvent = (type, error) => events.add((type, error));
    const error = NetworkError(id: 'pin_incorrect', message: 'PIN incorrect');

    viewModel.fail(error);
    viewModel.succeed();

    expect(events, [
      (RessourceViewModelEventType.error, error),
      (RessourceViewModelEventType.success, null),
    ]);
  });

  test(
    'ne plante pas quand une réponse arrive après la fermeture de l\'écran',
    () {
      final viewModel = _ViewModel()..dispose();

      expect(viewModel.start, returnsNormally);
    },
  );
}

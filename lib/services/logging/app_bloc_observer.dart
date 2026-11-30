import 'package:flutter_bloc/flutter_bloc.dart';

import 'app_logger.dart';

/// Global [BlocObserver] that records Bloc events, state transitions, and errors
/// to [AppLogger] without logging sensitive user payload data.
class AppBlocObserver extends BlocObserver {
  @override
  void onEvent(Bloc<dynamic, dynamic> bloc, Object? event) {
    super.onEvent(bloc, event);
    AppLogger.debug('Bloc', '${bloc.runtimeType} <- ${event.runtimeType}');
  }

  @override
  void onTransition(
    Bloc<dynamic, dynamic> bloc,
    Transition<dynamic, dynamic> transition,
  ) {
    super.onTransition(bloc, transition);
    if (transition.currentState.runtimeType != transition.nextState.runtimeType) {
      AppLogger.debug(
        'Bloc',
        '${bloc.runtimeType}: ${transition.currentState.runtimeType} -> ${transition.nextState.runtimeType}',
      );
    }
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    super.onError(bloc, error, stackTrace);
    AppLogger.error('Bloc', 'Unhandled error in ${bloc.runtimeType}', error, stackTrace);
  }
}

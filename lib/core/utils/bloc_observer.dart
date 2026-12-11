import 'dart:developer';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:developer' as developer;
import 'package:colorize/colorize.dart';

/// Custom [BlocObserver] that observes all bloc and cubit state changes.
class AppBlocObserver extends BlocObserver {
  @override
  void onChange(BlocBase bloc, Change change) {
    super.onChange(bloc, change);
    if (bloc is Cubit) {
      final current =
          Colorize('${bloc.runtimeType} Current: ${change.currentState}')
              .apply(Styles.LIGHT_RED).apply(Styles.ITALIC);
      final next = Colorize('${bloc.runtimeType} Next: ${change.nextState}')
          .apply(Styles.MAGENTA).apply(Styles.ITALIC);
      log('$current \n$next \n ---------------');
    }
  }

  @override
  void onTransition(Bloc bloc, Transition transition) {
    super.onTransition(bloc, transition);
    developer.log(transition.toString());
  }
}

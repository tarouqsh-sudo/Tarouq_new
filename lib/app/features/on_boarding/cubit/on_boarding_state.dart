part of 'on_boarding_cubit.dart';

abstract class OnBoardingState {
  const OnBoardingState();
}

final class OnBoardingInitial extends OnBoardingState {}

class ChangePageState extends OnBoardingState {
  int page = 0;
  ChangePageState(this.page);
}

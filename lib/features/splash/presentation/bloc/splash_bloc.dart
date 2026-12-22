import 'package:flutter_bloc/flutter_bloc.dart';


part 'splash_event.dart';
part 'splash_state.dart';

class SplashBloc extends Bloc<SplashEvent, SplashState> {


  SplashBloc() : super(SplashInitial()) {
    on<FetchSplashEvent>((event, emit) async {
      emit(SplashLoading());
      try {
        

        emit(SplashLoaded());
      } catch (e) {
        emit(SplashError(e.toString()));
      }
    });
  }
}

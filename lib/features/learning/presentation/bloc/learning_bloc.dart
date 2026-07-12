import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../../../learning/models/topic.dart';
import '../../domain/repositories/learning_repository.dart';

part 'learning_event.dart';
part 'learning_state.dart';

class LearningBloc extends Bloc<LearningEvent, LearningState> {
  final LearningRepository repository;

  LearningBloc({required this.repository}) : super(LearningInitial()) {
    on<LoadMathTopics>(_onLoadMath);
    on<LoadEnglishTopics>(_onLoadEnglish);
  }

  Future<void> _onLoadMath(
      LoadMathTopics event, Emitter<LearningState> emit) async {
    emit(LearningLoading());
    final result = await repository.getMathTopics();
    result.fold(
      (failure) => emit(LearningError(failure.message)),
      (topics) => emit(LearningLoaded(topics, isMath: true)),
    );
  }

  Future<void> _onLoadEnglish(
      LoadEnglishTopics event, Emitter<LearningState> emit) async {
    emit(LearningLoading());
    final result = await repository.getEnglishTopics();
    result.fold(
      (failure) => emit(LearningError(failure.message)),
      (topics) => emit(LearningLoaded(topics, isMath: false)),
    );
  }
}

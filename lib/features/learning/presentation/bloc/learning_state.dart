part of 'learning_bloc.dart';

abstract class LearningState extends Equatable {
  const LearningState();
  @override
  List<Object> get props => [];
}

class LearningInitial extends LearningState {}

class LearningLoading extends LearningState {}

class LearningLoaded extends LearningState {
  final List<LearningTopic> topics;
  final bool isMath;
  const LearningLoaded(this.topics, {required this.isMath});
  @override
  List<Object> get props => [topics, isMath];
}

class LearningError extends LearningState {
  final String message;
  const LearningError(this.message);
  @override
  List<Object> get props => [message];
}

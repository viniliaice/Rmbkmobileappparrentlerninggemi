import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failures.dart';
import '../../../../learning/models/topic.dart';

abstract class LearningRepository {
  Future<Either<Failure, List<LearningTopic>>> getMathTopics();
  Future<Either<Failure, List<LearningTopic>>> getEnglishTopics();
}

import 'package:fpdart/fpdart.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/network_info.dart';
import '../../../../learning/models/topic.dart';
import '../../domain/repositories/learning_repository.dart';
import '../datasources/learning_local_datasource.dart';

class LearningRepositoryImpl implements LearningRepository {
  final LearningLocalDataSource localDataSource;
  final NetworkInfo networkInfo;

  LearningRepositoryImpl({
    required this.localDataSource,
    required this.networkInfo,
  });

  @override
  Future<Either<Failure, List<LearningTopic>>> getMathTopics() async {
    try {
      final topics = await localDataSource.getMathTopics();
      return Right(topics);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, List<LearningTopic>>> getEnglishTopics() async {
    try {
      final topics = await localDataSource.getEnglishTopics();
      return Right(topics);
    } catch (e) {
      return Left(CacheFailure(e.toString()));
    }
  }
}

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:fitness_app/data/core/failures.dart';
import 'package:fitness_app/data/core/network_info.dart';
import 'package:fitness_app/data/user/user.dart';
import 'package:fitness_app/data/user/user_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

class _FakeNetworkInfo implements NetworkInfo {
  const _FakeNetworkInfo({required this.connected});

  final bool connected;

  @override
  Future<bool> get isConnected async => connected;
}

final _user = User(
  id: 'u1',
  name: 'Sam',
  email: 'sam@example.com',
  age: 30,
  gender: Gender.female,
  weight: 60.5,
  height: 170,
  activityLevel: ActivityLevel.active,
  fitnessGoal: FitnessGoal.loseWeight,
  goalReason: 'Food cravings',
  createdAt: DateTime(2026),
);

void main() {
  late FakeFirebaseFirestore firestore;
  late UserRepository repository;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repository = UserRepository(
      firestore: firestore,
      networkInfo: const _FakeNetworkInfo(connected: true),
    );
  });

  test('createUser writes the document shape that getUser reads', () async {
    await repository.createUser(_user);

    final data = (await firestore.collection('users').doc('u1').get()).data();
    expect(data, {
      'id': 'u1',
      'name': 'Sam',
      'email': 'sam@example.com',
      'age': 30,
      'gender': 'Female',
      'weight': 60.5,
      'height': 170.0,
      'activityLevel': 'Active Lifestyle',
      'fitnessGoal': 'Lose Weight',
      'goalReason': 'Food cravings',
      'createdAt': '2026-01-01T00:00:00.000',
      'updatedAt': null,
    });
    expect(await repository.getUser('u1'), Right<Failure, User>(_user));
  });

  test('updateUser saves the changes and stamps updatedAt', () async {
    await repository.createUser(_user);

    final result = await repository.updateUser(_user.copyWith(name: 'Alex'));

    expect(result.isRight(), isTrue);
    final saved = (await repository.getUser('u1')).toNullable()!;
    expect(saved.name, 'Alex');
    expect(saved.createdAt, _user.createdAt);
    expect(saved.updatedAt, isNotNull);
  });

  test('updateUser writes nothing when offline', () async {
    final offline = UserRepository(
      firestore: firestore,
      networkInfo: const _FakeNetworkInfo(connected: false),
    );

    final result = await offline.updateUser(_user);

    expect(result, const Left<Failure, User>(NetworkFailure()));
    expect((await firestore.collection('users').get()).docs, isEmpty);
  });

  test('getUser fails when the profile is missing', () async {
    expect((await repository.getUser('nobody')).isLeft(), isTrue);
  });

  test('deleteUser removes the profile', () async {
    await repository.createUser(_user);
    await repository.deleteUser('u1');
    expect((await firestore.collection('users').get()).docs, isEmpty);
  });
}

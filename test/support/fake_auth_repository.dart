import 'package:dartz/dartz.dart';
import 'package:two_w/core/network/network_error.dart';
import 'package:two_w/features/auth/models/login_result.dart';
import 'package:two_w/features/auth/models/user_profile.dart';
import 'package:two_w/features/auth/repositories/auth_repository.dart';

const UserProfile testProfile = UserProfile(
  uid: 'u1',
  name: 'Kofi Mensah',
  phone: '+22890123456',
  userCode: '2W-US001',
  balance: 0,
);

/// Dépôt de test : on règle les réponses, il garde les appels reçus.
class FakeAuthRepository implements AuthRepository {
  bool signedIn = false;
  bool accountOnDevice = false;
  Either<NetworkError, LoginResult> loginResponse = const Right(
    LoginResult(profile: testProfile, mustChangePin: false),
  );
  Either<NetworkError, UserProfile> registerResponse = const Right(testProfile);
  Either<NetworkError, Unit> changePinResponse = const Right(unit);
  Either<NetworkError, UserProfile> profileResponse = const Right(testProfile);

  Either<NetworkError, bool> phoneExistsResponse = const Right(true);

  final List<String> phoneChecks = [];
  final List<Map<String, String>> loginCalls = [];
  final List<Map<String, String>> registerCalls = [];
  final List<Map<String, String>> changePinCalls = [];
  int signOutCalls = 0;

  @override
  bool get isSignedIn => signedIn;

  @override
  bool get hasAccountOnDevice => accountOnDevice;

  @override
  Future<Either<NetworkError, bool>> phoneHasAccount(String phone) async {
    phoneChecks.add(phone);
    return phoneExistsResponse;
  }

  @override
  Future<Either<NetworkError, UserProfile>> register({
    required String name,
    required String phone,
    required String pin,
  }) async {
    registerCalls.add({'name': name, 'phone': phone, 'pin': pin});
    return registerResponse;
  }

  @override
  Future<Either<NetworkError, LoginResult>> login({
    required String phone,
    required String pin,
  }) async {
    loginCalls.add({'phone': phone, 'pin': pin});
    return loginResponse;
  }

  @override
  Future<Either<NetworkError, Unit>> changePin({
    required String currentPin,
    required String newPin,
  }) async {
    changePinCalls.add({'currentPin': currentPin, 'newPin': newPin});
    return changePinResponse;
  }

  @override
  Future<Either<NetworkError, UserProfile>> loadProfile() async =>
      profileResponse;

  @override
  Future<void> signOut() async => signOutCalls++;
}

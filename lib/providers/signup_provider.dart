import 'package:flutter_riverpod/flutter_riverpod.dart';

class SignupState {
  final String userType;
  final String name;
  final String userId;
  final String password;
  final String connectedWardId;

  SignupState({
    this.userType = 'user',
    this.name = '',
    this.userId = '',
    this.password = '',
    this.connectedWardId = '',
  });

  SignupState copyWith({
    String? userType,
    String? name,
    String? userId,
    String? password,
    String? connectedWardId,
  }) {
    return SignupState(
      userType: userType ?? this.userType,
      name: name ?? this.name,
      userId: userId ?? this.userId,
      password: password ?? this.password,
      connectedWardId: connectedWardId ?? this.connectedWardId,
    );
  }
}

class SignupNotifier extends StateNotifier<SignupState> {
  SignupNotifier() : super(SignupState());

  void setUserType(String userType) {
    state = state.copyWith(userType: userType);
  }

  void setName(String name) {
    state = state.copyWith(name: name);
  }

  void setUserId(String userId) {
    state = state.copyWith(userId: userId);
  }

  void setPassword(String password) {
    state = state.copyWith(password: password);
  }

  void setConnectedWardId(String connectedWardId) {
    state = state.copyWith(connectedWardId: connectedWardId);
  }

  void reset() {
    state = SignupState();
  }
}

final signupProvider = StateNotifierProvider<SignupNotifier, SignupState>((ref) {
  return SignupNotifier();
});
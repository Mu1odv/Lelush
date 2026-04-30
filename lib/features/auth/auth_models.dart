import 'package:flutter/material.dart';

enum RegisterType { client, professional }

class RegisterSubmissionException implements Exception {
  RegisterSubmissionException({
    required this.message,
    this.fieldErrors = const <String, String>{},
  });

  final String message;
  final Map<String, String> fieldErrors;
}

class AuthException implements Exception {
  AuthException(this.message);

  final String message;
}

class UserAccount {
  const UserAccount({
    required this.id,
    required this.role,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.password,
    required this.city,
    this.speciality,
    this.experienceYears,
    this.serviceArea,
    this.about,
    this.avatarBase64,
    this.googleAccount,
  });

  final String id;
  final RegisterType role;
  final String firstName;
  final String lastName;
  final String phone;
  final String password;
  final String city;
  final String? speciality;
  final int? experienceYears;
  final String? serviceArea;
  final String? about;
  final String? avatarBase64;
  final String? googleAccount;

  UserAccount copyWith({
    String? firstName,
    String? lastName,
    String? phone,
    String? password,
    String? city,
    String? speciality,
    int? experienceYears,
    String? serviceArea,
    String? about,
    String? avatarBase64,
    String? googleAccount,
  }) {
    return UserAccount(
      id: id,
      role: role,
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      phone: phone ?? this.phone,
      password: password ?? this.password,
      city: city ?? this.city,
      speciality: speciality ?? this.speciality,
      experienceYears: experienceYears ?? this.experienceYears,
      serviceArea: serviceArea ?? this.serviceArea,
      about: about ?? this.about,
      avatarBase64: avatarBase64 ?? this.avatarBase64,
      googleAccount: googleAccount ?? this.googleAccount,
    );
  }

  factory UserAccount.fromJson(Map<String, dynamic> json) {
    final String role = (json['role'] as String?) ?? 'client';
    return UserAccount(
      id: (json['id'] as String?) ?? '',
      role: role == 'professional'
          ? RegisterType.professional
          : RegisterType.client,
      firstName: (json['firstName'] as String?) ?? '',
      lastName: (json['lastName'] as String?) ?? '',
      phone: (json['phone'] as String?) ?? '',
      password: (json['password'] as String?) ?? '',
      city: (json['city'] as String?) ?? '',
      speciality: json['speciality'] as String?,
      experienceYears: json['experienceYears'] is int
          ? json['experienceYears'] as int
          : int.tryParse('${json['experienceYears'] ?? ''}'),
      serviceArea: json['serviceArea'] as String?,
      about: json['about'] as String?,
      avatarBase64: json['avatarBase64'] as String?,
      googleAccount: json['googleAccount'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'role': role == RegisterType.professional ? 'professional' : 'client',
      'firstName': firstName,
      'lastName': lastName,
      'phone': phone,
      'password': password,
      'city': city,
      'speciality': speciality,
      'experienceYears': experienceYears,
      'serviceArea': serviceArea,
      'about': about,
      'avatarBase64': avatarBase64,
      'googleAccount': googleAccount,
    };
  }
}

class SessionStore {
  static final ValueNotifier<UserAccount?> currentUser =
      ValueNotifier<UserAccount?>(null);

  static void setUser(UserAccount user) {
    currentUser.value = user;
  }

  static void clear() {
    currentUser.value = null;
  }
}

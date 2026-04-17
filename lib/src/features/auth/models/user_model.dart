import 'package:equatable/equatable.dart';

enum UserRole { rider, host, admin }

enum AccountStatus { active, pending, banned, suspended }

class UserModel extends Equatable {
  final String id;
  final String name;
  final String email;
  final String? phone;
  final String? avatarUrl;
  final UserRole role;
  final AccountStatus status;
  final bool isHostApproved;
  final bool isEmailVerified;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final HostProfile? hostProfile;
  final RiderProfile? riderProfile;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    this.avatarUrl,
    required this.role,
    required this.status,
    required this.isHostApproved,
    required this.isEmailVerified,
    required this.createdAt,
    this.updatedAt,
    this.hostProfile,
    this.riderProfile,
  });

  // ─── Convenience Getters ──────────────────────────────────────────────────
  bool get isAdmin => role == UserRole.admin;
  bool get isHost => role == UserRole.host;
  bool get isRider => role == UserRole.rider;
  bool get canActAsHost =>
      role == UserRole.host &&
      isHostApproved &&
      status == AccountStatus.active;

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    String? avatarUrl,
    UserRole? role,
    AccountStatus? status,
    bool? isHostApproved,
    bool? isEmailVerified,
    DateTime? createdAt,
    DateTime? updatedAt,
    HostProfile? hostProfile,
    RiderProfile? riderProfile,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      role: role ?? this.role,
      status: status ?? this.status,
      isHostApproved: isHostApproved ?? this.isHostApproved,
      isEmailVerified: isEmailVerified ?? this.isEmailVerified,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      hostProfile: hostProfile ?? this.hostProfile,
      riderProfile: riderProfile ?? this.riderProfile,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'].toString(),
      name: json['name'] ?? json['full_name'] ?? '',
      email: json['email'] ?? '',
      phone: json['phone'] ?? json['phone_number'],
      avatarUrl: json['avatar_url'],
      role: _parseRole(json['role']),
      status: _parseStatus(json['status']),
      isHostApproved:
          json['is_host_approved'] == true || json['is_host_approved'] == 1,
      isEmailVerified:
          json['is_email_verified'] == true || json['is_email_verified'] == 1,
      createdAt:
          DateTime.tryParse(json['created_at'] ?? '') ?? DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'])
          : null,
      hostProfile: json['host_profile'] != null
          ? HostProfile.fromJson(json['host_profile'])
          : null,
      riderProfile: json['rider_profile'] != null
          ? RiderProfile.fromJson(json['rider_profile'])
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'avatar_url': avatarUrl,
        'role': role.name,
        'status': status.name,
        'is_host_approved': isHostApproved,
        'is_email_verified': isEmailVerified,
        'created_at': createdAt.toIso8601String(),
        'updated_at': updatedAt?.toIso8601String(),
      };

  static UserRole _parseRole(String? role) {
    switch (role?.toLowerCase()) {
      case 'host':
        return UserRole.host;
      case 'admin':
        return UserRole.admin;
      default:
        return UserRole.rider;
    }
  }

  static AccountStatus _parseStatus(String? status) {
    switch (status?.toLowerCase()) {
      case 'pending':
        return AccountStatus.pending;
      case 'banned':
        return AccountStatus.banned;
      case 'suspended':
        return AccountStatus.suspended;
      default:
        return AccountStatus.active;
    }
  }

  @override
  List<Object?> get props => [id, email, role, status];
}

// ─── Host Profile ─────────────────────────────────────────────────────────────

class HostProfile extends Equatable {
  final String bio;
  final double rating;
  final int totalReviews;
  final int totalStations;
  final double totalEarnings;
  final String? bankAccountLast4;

  const HostProfile({
    required this.bio,
    required this.rating,
    required this.totalReviews,
    required this.totalStations,
    required this.totalEarnings,
    this.bankAccountLast4,
  });

  factory HostProfile.fromJson(Map<String, dynamic> json) => HostProfile(
        bio: json['bio'] ?? '',
        rating: (json['rating'] ?? 0.0).toDouble(),
        totalReviews: json['total_reviews'] ?? 0,
        totalStations: json['total_stations'] ?? 0,
        totalEarnings: (json['total_earnings'] ?? 0.0).toDouble(),
        bankAccountLast4: json['bank_account_last4'],
      );

  @override
  List<Object?> get props => [bio, rating, totalStations];
}

// ─── Rider Profile ────────────────────────────────────────────────────────────

class RiderProfile extends Equatable {
  final String? vehicleModel;
  final String? vehicleNumber;
  final String? connectorType;
  final double totalCharged;
  final int totalBookings;

  const RiderProfile({
    this.vehicleModel,
    this.vehicleNumber,
    this.connectorType,
    required this.totalCharged,
    required this.totalBookings,
  });

  factory RiderProfile.fromJson(Map<String, dynamic> json) => RiderProfile(
        vehicleModel: json['vehicle_model'],
        vehicleNumber: json['vehicle_number'],
        connectorType: json['connector_type'],
        totalCharged: (json['total_charged'] ?? 0.0).toDouble(),
        totalBookings: json['total_bookings'] ?? 0,
      );

  @override
  List<Object?> get props => [vehicleNumber, totalBookings];
}
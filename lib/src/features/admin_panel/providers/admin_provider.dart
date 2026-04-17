import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api_client/api_client.dart';

class AdminState {
  final int totalUsers;
  final int totalStations;
  final int totalBookings;
  final double totalRevenue;
  final List<Map<String, dynamic>> users;
  final List<Map<String, dynamic>> stations;
  final List<dynamic> disputes;
  final List<Map<String, dynamic>> pendingHosts;
  final bool isLoading;

  const AdminState({
    this.totalUsers = 0,
    this.totalStations = 0,
    this.totalBookings = 0,
    this.totalRevenue = 0,
    this.users = const [],
    this.stations = const [],
    this.disputes = const [],
    this.pendingHosts = const [],
    this.isLoading = false,
  });

  AdminState copyWith({
    int? totalUsers,
    int? totalStations,
    int? totalBookings,
    double? totalRevenue,
    List<Map<String, dynamic>>? users,
    List<Map<String, dynamic>>? stations,
    List<dynamic>? disputes,
    List<Map<String, dynamic>>? pendingHosts,
    bool? isLoading,
  }) =>
      AdminState(
        totalUsers: totalUsers ?? this.totalUsers,
        totalStations: totalStations ?? this.totalStations,
        totalBookings: totalBookings ?? this.totalBookings,
        totalRevenue: totalRevenue ?? this.totalRevenue,
        users: users ?? this.users,
        stations: stations ?? this.stations,
        disputes: disputes ?? this.disputes,
        pendingHosts: pendingHosts ?? this.pendingHosts,
        isLoading: isLoading ?? this.isLoading,
      );
}

final adminProvider = StateNotifierProvider<AdminNotifier, AdminState>((ref) {
  final api = ref.watch(apiClientProvider);
  return AdminNotifier(api);
});

class AdminNotifier extends StateNotifier<AdminState> {
  final ApiClient _api;

  AdminNotifier(this._api) : super(const AdminState());

  Future<void> loadAll() async {
    state = state.copyWith(isLoading: true);
    try {
      final responses = await Future.wait([
        _api.getAdminMetrics(),
        _api.getAllUsers(),
        _api.getAllStationsAdmin(),
        _api.getDisputes(),
      ]);

      final metrics = responses[0].data['data'] ?? {};
      final usersData = responses[1].data['data'] ?? [];
      final stationsData = responses[2].data['data'] ?? [];
      final disputesData = responses[3].data['data'] ?? [];

      final allUsers = List<Map<String, dynamic>>.from(usersData);
      final pendingHosts = allUsers
          .where((u) => u['role'] == 'host' && u['is_host_approved'] == false)
          .toList();

      state = state.copyWith(
        totalUsers: metrics['total_users'] ?? allUsers.length,
        totalStations: metrics['total_stations'] ?? stationsData.length,
        totalBookings: metrics['total_bookings'] ?? 0,
        totalRevenue: (metrics['total_revenue'] ?? 0.0).toDouble(),
        users: allUsers,
        stations: List<Map<String, dynamic>>.from(stationsData),
        disputes: disputesData,
        pendingHosts: pendingHosts,
        isLoading: false,
      );
    } catch (_) {
      // Demo data
      state = state.copyWith(
        totalUsers: 1247,
        totalStations: 386,
        totalBookings: 5832,
        totalRevenue: 284560.0,
        users: _demoUsers,
        stations: _demoStations,
        disputes: [],
        pendingHosts: [_demoUsers[1]],
        isLoading: false,
      );
    }
  }

  Future<void> approveHost(String userId) async {
    try {
      await _api.approveHost(userId);
      final updated = state.pendingHosts.where((u) => u['id'] != userId).toList();
      state = state.copyWith(pendingHosts: updated);
    } catch (_) {
      final updated = state.pendingHosts.where((u) => u['id'] != userId).toList();
      state = state.copyWith(pendingHosts: updated);
    }
  }

  Future<void> banUser(String userId, String reason) async {
    try {
      await _api.banUser(userId, reason);
    } catch (_) {}
    final updated = state.users.map((u) {
      if (u['id'] == userId) return {...u, 'status': 'banned'};
      return u;
    }).toList();
    state = state.copyWith(users: updated);
  }

  Future<void> unbanUser(String userId) async {
    try {
      await _api.unbanUser(userId);
    } catch (_) {}
    final updated = state.users.map((u) {
      if (u['id'] == userId) return {...u, 'status': 'active'};
      return u;
    }).toList();
    state = state.copyWith(users: updated);
  }

  static final _demoUsers = [
    {'id': 'u1', 'name': 'Arjun Reddy', 'email': 'arjun@demo.com', 'role': 'rider', 'status': 'active', 'is_host_approved': false},
    {'id': 'u2', 'name': 'Priya Sharma', 'email': 'priya@demo.com', 'role': 'host', 'status': 'active', 'is_host_approved': false},
    {'id': 'u3', 'name': 'Rahul Mehta', 'email': 'rahul@demo.com', 'role': 'host', 'status': 'active', 'is_host_approved': true},
    {'id': 'u4', 'name': 'Kavya Nair', 'email': 'kavya@demo.com', 'role': 'rider', 'status': 'banned', 'is_host_approved': false},
  ];

  static final _demoStations = [
    {'id': 's1', 'title': 'Home Charger - Bandra', 'address': 'Bandra West, Mumbai', 'status': 'available'},
    {'id': 's2', 'title': 'Fast CCS - Koramangala', 'address': 'Koramangala, Bangalore', 'status': 'occupied'},
    {'id': 's3', 'title': 'Green Charger - Jubilee Hills', 'address': 'Jubilee Hills, Hyderabad', 'status': 'available'},
  ];
}

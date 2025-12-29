/// User Settings model for preferences and configuration
class UserSettings {
  final bool halalMode;
  final bool veganMode;
  final String region;
  final int dailyCalorieGoal;
  final int dailyProteinGoal;
  final int dailyWaterGoal;
  final String userName;
  final DateTime? lastSync;

  UserSettings({
    this.halalMode = false,
    this.veganMode = false,
    this.region = 'USA',
    this.dailyCalorieGoal = 2000,
    this.dailyProteinGoal = 150,
    this.dailyWaterGoal = 8,
    this.userName = '',
    this.lastSync,
  });

  factory UserSettings.fromJson(Map<String, dynamic> json) {
    return UserSettings(
      halalMode: json['halal_mode'] as bool? ?? false,
      veganMode: json['vegan_mode'] as bool? ?? false,
      region: json['region'] as String? ?? 'USA',
      dailyCalorieGoal: json['daily_calorie_goal'] as int? ?? 2000,
      dailyProteinGoal: json['daily_protein_goal'] as int? ?? 150,
      dailyWaterGoal: json['daily_water_goal'] as int? ?? 8,
      userName: json['user_name'] as String? ?? '',
      lastSync: json['last_sync'] != null
          ? DateTime.parse(json['last_sync'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'halal_mode': halalMode,
      'vegan_mode': veganMode,
      'region': region,
      'daily_calorie_goal': dailyCalorieGoal,
      'daily_protein_goal': dailyProteinGoal,
      'daily_water_goal': dailyWaterGoal,
      'user_name': userName,
      'last_sync': lastSync?.toIso8601String(),
    };
  }

  UserSettings copyWith({
    bool? halalMode,
    bool? veganMode,
    String? region,
    int? dailyCalorieGoal,
    int? dailyProteinGoal,
    int? dailyWaterGoal,
    String? userName,
    DateTime? lastSync,
  }) {
    return UserSettings(
      halalMode: halalMode ?? this.halalMode,
      veganMode: veganMode ?? this.veganMode,
      region: region ?? this.region,
      dailyCalorieGoal: dailyCalorieGoal ?? this.dailyCalorieGoal,
      dailyProteinGoal: dailyProteinGoal ?? this.dailyProteinGoal,
      dailyWaterGoal: dailyWaterGoal ?? this.dailyWaterGoal,
      userName: userName ?? this.userName,
      lastSync: lastSync ?? this.lastSync,
    );
  }

  /// Get list of supported regions
  static const List<String> supportedRegions = ['USA', 'UK', 'EU', 'India'];
}

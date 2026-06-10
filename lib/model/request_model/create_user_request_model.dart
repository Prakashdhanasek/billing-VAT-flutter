class CreateStaffOrManagerRequestModel {
  final String fullName;
  final String phone;
  final String email;
  final String password;
  final String confirmPassword;
  final String role;
  final int branchId;

  CreateStaffOrManagerRequestModel({
    required this.fullName,
    required this.phone,
    required this.email,
    required this.password,
    required this.confirmPassword,
    required this.role,
    required this.branchId,
  });

  Map<String, dynamic> toJson() {
    return {
      'fullName': fullName,
      'phone': phone,
      'email': email,
      'password': password,
      'confirmPassword': confirmPassword,
      'role': role,
      'branchId': branchId,
    };
  }

  factory CreateStaffOrManagerRequestModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return CreateStaffOrManagerRequestModel(
      fullName: json['fullName'] ?? '',
      phone: json['phone'] ?? '',
      email: json['email'] ?? '',
      password: json['password'] ?? '',
      confirmPassword: json['confirmPassword'] ?? '',
      role: json['role'] ?? '',
      branchId: json['branchId'] ?? 0,
    );
  }
}

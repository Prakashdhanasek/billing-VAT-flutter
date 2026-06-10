class WhatsAppShareResponseModel {
  String? whatsAppUrl;
  String? phone;
  String? message;
  String? pdfUrl;

  WhatsAppShareResponseModel({
    this.whatsAppUrl,
    this.phone,
    this.message,
    this.pdfUrl,
  });

  factory WhatsAppShareResponseModel.fromJson(Map<String, dynamic> json) {
    return WhatsAppShareResponseModel(
      whatsAppUrl: json['whatsAppUrl'] as String?,
      phone: json['phone'] as String?,
      message: json['message'] as String?,
      pdfUrl: json['pdfUrl'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'whatsAppUrl': whatsAppUrl,
      'phone': phone,
      'message': message,
      'pdfUrl': pdfUrl,
    };
  }
}

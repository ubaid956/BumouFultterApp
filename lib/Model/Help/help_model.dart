import 'package:app/Model/user.dart';

class HelpModel {
  late String id;
  late DateTime createdAt;
  late DateTime updatedAt;
  String? notificationId;
  late String status;
  String? message;
  num? locationLat;
  num? locationLng;
  String? address;
  bool? isDeleted;
  bool isRead = false;
  late String requestedById;
  late User requestedBy;
  String? helperId;
  User? helper;
  late List<HelpMessage> messages;

  HelpModel({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    this.notificationId,
    required this.requestedById,
    this.helperId,
    required this.status,
    this.message,
    this.locationLat,
    this.locationLng,
    this.address,
    this.isDeleted,
    this.isRead = false,
    required this.requestedBy,
    this.helper,
    this.messages = const [],
  });

  HelpModel.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    createdAt = DateTime.parse(json['createdAt']).toLocal();
    updatedAt = DateTime.parse(json['updatedAt']).toLocal();
    notificationId = json['notificationId'];
    requestedById = json['requestedById'];
    helperId = json['helperId'];
    status = json['status'];
    message = json['message'];
    locationLat = json['locationLat'];
    locationLng = json['locationLng'];
    address = json['address'];
    isDeleted = json['isDeleted'];
    isRead = json['isRead'] ?? false;
    requestedBy = User.fromJson(json['requestedBy']);
    helper = json['helper'] != null ? User.fromJson(json['helper']) : null;
    messages = [];
    if (json['messages'] != null) {
      json['messages'].forEach((v) {
        messages.add(HelpMessage.fromJson(v));
      });
    }
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['createdAt'] = createdAt.toIso8601String();
    data['updatedAt'] = updatedAt.toIso8601String();
    data['notificationId'] = notificationId;
    data['requestedById'] = requestedById;
    data['helperId'] = helperId;
    data['status'] = status;
    data['message'] = message;
    data['locationLat'] = locationLat;
    data['locationLng'] = locationLng;
    data['address'] = address;
    data['isDeleted'] = isDeleted;
    data['isRead'] = isRead;
    data['requestedBy'] = requestedBy.toJson();
    if (helper != null) {
      data['helper'] = helper!.toJson();
    }
    data['messages'] = messages.map((v) => v.toJson()).toList();
    return data;
  }

  HelpModel copyWith({
    String? id,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? notificationId,
    String? requestedById,
    String? helperId,
    String? status,
    String? message,
    num? locationLat,
    num? locationLng,
    String? address,
    bool? isDeleted,
    bool? isRead,
    User? requestedBy,
    User? helper,
    List<HelpMessage>? messages,
  }) {
    return HelpModel(
      id: id ?? this.id,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      notificationId: notificationId ?? this.notificationId,
      requestedById: requestedById ?? this.requestedById,
      helperId: helperId ?? this.helperId,
      status: status ?? this.status,
      message: message ?? this.message,
      locationLat: locationLat ?? this.locationLat,
      locationLng: locationLng ?? this.locationLng,
      address: address ?? this.address,
      isDeleted: isDeleted ?? this.isDeleted,
      isRead: isRead ?? this.isRead,
      requestedBy: requestedBy ?? this.requestedBy,
      helper: helper ?? this.helper,
      messages: messages ?? this.messages,
    );
  }
}

class HelpMessage {
  late String id;
  late DateTime createdAt;
  late DateTime updatedAt;
  late String helpId;
  String? senderId;
  late User sender;
  String? message;
  String? status;
  String? type;
  String? file;
  num? locationLat;
  num? locationLng;

  HelpMessage({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.helpId,
    this.senderId,
    this.message,
    this.status,
    this.type,
    this.file,
    this.locationLat,
    this.locationLng,
    required this.sender,
  });

  HelpMessage.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    createdAt = DateTime.parse(json['createdAt']).toLocal();
    updatedAt = DateTime.parse(json['updatedAt']).toLocal();
    helpId = json['helpId'];
    senderId = json['senderId'];
    message = json['message'];
    status = json['status'];
    type = json['type'];
    file = json['file'];
    locationLat = json['locationLat'];
    locationLng = json['locationLng'];
    sender = User.fromJson(json['sender']);
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    data['createdAt'] = createdAt.toIso8601String();
    data['updatedAt'] = updatedAt.toIso8601String();
    data['helpId'] = helpId;
    data['senderId'] = senderId;
    data['message'] = message;
    data['status'] = status;
    data['type'] = type;
    data['file'] = file;
    data['locationLat'] = locationLat;
    data['locationLng'] = locationLng;
    data['sender'] = sender.toJson();
    return data;
  }
}

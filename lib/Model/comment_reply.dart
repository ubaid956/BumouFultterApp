import 'package:app/Model/user.dart';

class CommentReply {
  String? id;
  DateTime? createdAt;
  DateTime? updatedAt;
  String? text;
  String? userId;
  String? postId;
  String? parentCommentId;
  bool isReply = true;
  User? user;

  CommentReply({
    this.id,
    this.createdAt,
    this.updatedAt,
    this.text,
    this.userId,
    this.postId,
    this.parentCommentId,
    this.user,
  });

  CommentReply.fromJson(Map<String, dynamic> json) {
    id = json['id'];
    createdAt = json['createdAt'] != null
        ? DateTime.parse(json['createdAt']).toLocal()
        : null;
    updatedAt = json['updatedAt'] != null
        ? DateTime.parse(json['updatedAt']).toLocal()
        : null;
    text = json['text'];
    userId = json['userId'];
    postId = json['postId'];
    parentCommentId = json['parentCommentId'];
    user = json['user'] != null ? User.fromJson(json['user']) : null;
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['id'] = id;
    if (createdAt != null) {
      data['createdAt'] = createdAt!.toIso8601String();
    }
    if (updatedAt != null) {
      data['updatedAt'] = updatedAt!.toIso8601String();
    }
    data['text'] = text;
    data['userId'] = userId;
    data['postId'] = postId;
    data['parentCommentId'] = parentCommentId;
    data['isReply'] = true;
    if (user != null) {
      data['user'] = user!.toJson();
    }
    return data;
  }
}

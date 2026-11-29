import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

/// Service for sending notifications to admins about payment activities.
class AdminNotificationService {
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  AdminNotificationService({
    FirebaseFirestore? db,
    FirebaseAuth? auth,
  })  : _db = db ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  /// Notify admins that a user has initiated payment for a transaction.
  /// Creates a notification document that admins can listen to.
  Future<void> notifyPaymentInitiated({
    required String transactionId,
    required String userId,
    required double amount,
    required String metalType,
    required double quantityTola,
    String? paymentId,
    String? qrContent,
  }) async {
    final user = _auth.currentUser;
    final userName = user?.displayName ?? 'User';
    
    final notificationData = {
      'type': 'payment_initiated',
      'transactionId': transactionId,
      'userId': userId,
      'userName': userName,
      'amount': amount,
      'metalType': metalType,
      'quantityTola': quantityTola,
      'paymentId': paymentId,
      'qrContent': qrContent,
      'timestamp': FieldValue.serverTimestamp(),
      'read': false,
      'readBy': <String>[],
    };

    // Add to a notifications collection that admins can query
    await _db.collection('admin_notifications').add(notificationData);
    
    // Also update the transaction with a flag that payment was initiated
    await _db.collection('transactions').doc(transactionId).update({
      'paymentInitiatedAt': FieldValue.serverTimestamp(),
      'paymentInitiatedBy': userId,
    });
  }

  /// Notify admins that user confirms payment was made (user-side confirmation).
  Future<void> notifyUserConfirmedPayment({
    required String transactionId,
    required String userId,
    String? note,
  }) async {
    final user = _auth.currentUser;
    final userName = user?.displayName ?? 'User';
    
    final notificationData = {
      'type': 'user_confirmed_payment',
      'transactionId': transactionId,
      'userId': userId,
      'userName': userName,
      'note': note ?? 'User confirms payment has been made',
      'timestamp': FieldValue.serverTimestamp(),
      'read': false,
      'readBy': <String>[],
    };

    await _db.collection('admin_notifications').add(notificationData);
    
    // Update transaction with user confirmation
    await _db.collection('transactions').doc(transactionId).update({
      'userConfirmedPayment': true,
      'userConfirmedAt': FieldValue.serverTimestamp(),
      'userConfirmationNote': note,
    });
  }

  /// Notify admins that payment was received (from webhook/backend).
  Future<void> notifyPaymentReceived({
    required String transactionId,
    required String paymentId,
  }) async {
    final notificationData = {
      'type': 'payment_received',
      'transactionId': transactionId,
      'paymentId': paymentId,
      'timestamp': FieldValue.serverTimestamp(),
      'read': false,
      'readBy': <String>[],
    };

    await _db.collection('admin_notifications').add(notificationData);
  }

  /// Mark notification as read by an admin.
  Future<void> markAsRead(String notificationId, String adminId) async {
    await _db.collection('admin_notifications').doc(notificationId).update({
      'read': true,
      'readBy': FieldValue.arrayUnion([adminId]),
    });
  }

  /// Get unread notifications count for admin badge.
  Stream<int> getUnreadCount() {
    return _db
        .collection('admin_notifications')
        .where('read', isEqualTo: false)
        .snapshots()
        .map((snap) => snap.docs.length);
  }

  /// Stream of recent notifications for admin panel.
  Stream<QuerySnapshot> getRecentNotifications({int limit = 50}) {
    return _db
        .collection('admin_notifications')
        .orderBy('timestamp', descending: true)
        .limit(limit)
        .snapshots();
  }
}

/// Model for admin notifications.
class AdminNotification {
  final String id;
  final String type;
  final String transactionId;
  final String userId;
  final String userName;
  final double? amount;
  final String? metalType;
  final double? quantityTola;
  final String? paymentId;
  final String? qrContent;
  final String? note;
  final DateTime timestamp;
  final bool read;
  final List<String> readBy;

  AdminNotification({
    required this.id,
    required this.type,
    required this.transactionId,
    required this.userId,
    required this.userName,
    this.amount,
    this.metalType,
    this.quantityTola,
    this.paymentId,
    this.qrContent,
    this.note,
    required this.timestamp,
    required this.read,
    required this.readBy,
  });

  factory AdminNotification.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return AdminNotification(
      id: doc.id,
      type: data['type'] ?? '',
      transactionId: data['transactionId'] ?? '',
      userId: data['userId'] ?? '',
      userName: data['userName'] ?? '',
      amount: (data['amount'] as num?)?.toDouble(),
      metalType: data['metalType'],
      quantityTola: (data['quantityTola'] as num?)?.toDouble(),
      paymentId: data['paymentId'],
      qrContent: data['qrContent'],
      note: data['note'],
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      read: data['read'] ?? false,
      readBy: List<String>.from(data['readBy'] ?? []),
    );
  }

  String get title {
    switch (type) {
      case 'payment_initiated':
        return 'Payment Initiated';
      case 'user_confirmed_payment':
        return 'User Confirmed Payment';
      case 'payment_received':
        return 'Payment Received';
      default:
        return 'Notification';
    }
  }

  String get subtitle {
    switch (type) {
      case 'payment_initiated':
        return '$userName initiated payment of Rs ${amount?.toStringAsFixed(2) ?? '0'} for ${quantityTola?.toStringAsFixed(2) ?? ''} tola ${metalType?.toUpperCase() ?? ''}';
      case 'user_confirmed_payment':
        return '$userName confirms payment: ${note ?? 'Payment made'}';
      case 'payment_received':
        return 'Payment received for transaction $transactionId';
      default:
        return '';
    }
  }

  IconData get icon {
    switch (type) {
      case 'payment_initiated':
        return Icons.payment_rounded;
      case 'user_confirmed_payment':
        return Icons.check_circle_rounded;
      case 'payment_received':
        return Icons.attach_money_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  Color get color {
    switch (type) {
      case 'payment_initiated':
        return Colors.orange;
      case 'user_confirmed_payment':
        return Colors.blue;
      case 'payment_received':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }
}
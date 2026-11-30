import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:suvha_investment/models/transaction_model.dart';
import 'package:suvha_investment/providers/user_provider.dart';

/// Admin Transaction Management Screen with 3 tabs:
/// - Pending: Awaiting admin action
/// - Approved: Approved transactions
/// - Rejected: Rejected transactions
class AdminTransactionsScreen extends StatefulWidget {
  const AdminTransactionsScreen({super.key});

  @override
  State<AdminTransactionsScreen> createState() => _AdminTransactionsScreenState();
}

class _AdminTransactionsScreenState extends State<AdminTransactionsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction Management'),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Pending', icon: Icon(Icons.hourglass_top)),
            Tab(text: 'Approved', icon: Icon(Icons.check_circle)),
            Tab(text: 'Rejected', icon: Icon(Icons.cancel)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _TransactionListTab(status: TransactionStatus.pending),
          _TransactionListTab(status: TransactionStatus.approved),
          _TransactionListTab(status: TransactionStatus.rejected),
        ],
      ),
    );
  }
}

/// Reusable tab for each transaction status
class _TransactionListTab extends StatelessWidget {
  final TransactionStatus status;

  const _TransactionListTab({required this.status});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    // Build query based on status
    Query query = FirebaseFirestore.instance
        .collection('transactions')
        .where('status', isEqualTo: status.name);

    // For pending, order by timestamp descending (newest first)
    // For others, order by approvedAt/rejectedAt descending
    if (status == TransactionStatus.pending) {
      query = query.orderBy('timestamp', descending: true);
    } else {
      query = query.orderBy('approvedAt', descending: true);
    }

    return StreamBuilder<QuerySnapshot>(
      stream: query.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Text('Error: ${snapshot.error}',
                style: TextStyle(fontSize: screenWidth * 0.04, color: Colors.red)),
          );
        }

        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return _buildEmptyState(screenWidth);
        }

        return ListView.builder(
          padding: EdgeInsets.all(screenWidth * 0.04),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final transaction = TransactionModel.fromMap(
              doc.data() as Map<String, dynamic>,
              doc.id,
            );
            return _AdminTransactionCard(transaction: transaction);
          },
        );
      },
    );
  }

  Widget _buildEmptyState(double screenWidth) {
    IconData icon;
    String title;
    String subtitle;

    switch (status) {
      case TransactionStatus.pending:
        icon = Icons.hourglass_empty;
        title = 'No Pending Transactions';
        subtitle = 'All transactions have been reviewed';
        break;
      case TransactionStatus.approved:
        icon = Icons.check_circle_outline;
        title = 'No Approved Transactions';
        subtitle = 'Approved transactions will appear here';
        break;
      case TransactionStatus.rejected:
        icon = Icons.cancel_outlined;
        title = 'No Rejected Transactions';
        subtitle = 'Rejected transactions will appear here';
        break;
      case TransactionStatus.completed:
        icon = Icons.done_all;
        title = 'No Completed Transactions';
        subtitle = 'Completed transactions will appear here';
        break;
    }

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: screenWidth * 0.16, color: Colors.grey[400]),
          SizedBox(height: screenWidth * 0.04),
          Text(title,
              style: TextStyle(
                  fontSize: screenWidth * 0.045,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[600])),
          SizedBox(height: screenWidth * 0.02),
          Text(subtitle,
              style: TextStyle(
                  color: Colors.grey[500], fontSize: screenWidth * 0.035)),
        ],
      ),
    );
  }
}

/// Individual transaction card for admin view
class _AdminTransactionCard extends StatefulWidget {
  final TransactionModel transaction;

  const _AdminTransactionCard({required this.transaction});

  @override
  State<_AdminTransactionCard> createState() => _AdminTransactionCardState();
}

class _AdminTransactionCardState extends State<_AdminTransactionCard> {
  bool _isProcessing = false;
  final _reasonController = TextEditingController();

  // Admin WhatsApp number for payment verification
  static const String _adminWhatsAppNumber = '+9779851239186';

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _approve() async {
    if (!mounted) return;
    setState(() => _isProcessing = true);
    try {
      final userProvider = context.read<UserProvider>();
      final adminId = userProvider.userModel?.uid ?? 'admin';
      
      // Update transaction status to approved
      await FirebaseFirestore.instance
          .collection('transactions')
          .doc(widget.transaction.id)
          .update({
        'status': 'approved',
        'approvedBy': adminId,
        'approvedAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaction approved successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showRejectDialog() {
    final screenWidth = MediaQuery.of(context).size.width;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Reject Transaction',
            style: TextStyle(fontSize: screenWidth * 0.045)),
        content: TextField(
          controller: _reasonController,
          decoration: InputDecoration(
            labelText: 'Reason for rejection',
            hintText: 'e.g., Insufficient funds, Payment not received',
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: TextStyle(fontSize: screenWidth * 0.035)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              if (_reasonController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please provide a rejection reason')),
                );
                return;
              }
              Navigator.pop(context);
              await _reject();
            },
            child: Text('Reject', style: TextStyle(fontSize: screenWidth * 0.035)),
          ),
        ],
      ),
    );
  }

  Future<void> _reject() async {
    if (!mounted) return;
    setState(() => _isProcessing = true);
    try {
      final userProvider = context.read<UserProvider>();
      final adminId = userProvider.userModel?.uid ?? 'admin';
      
      await FirebaseFirestore.instance
          .collection('transactions')
          .doc(widget.transaction.id)
          .update({
        'status': 'rejected',
        'approvedBy': adminId,
        'approvedAt': FieldValue.serverTimestamp(),
        'rejectionReason': _reasonController.text,
      });
      
      _reasonController.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Transaction rejected')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  /// Open WhatsApp with pre-filled message for admin to verify payment
  Future<void> _openAdminWhatsApp() async {
    final tx = widget.transaction;
    final isBuy = tx.type == TransactionType.buy;
    
    final message = '''Payment Verification Request

Transaction: #${tx.id.substring(0, 8).toUpperCase()}
Type: ${isBuy ? 'BUY' : 'SELL'} ${tx.metalType.toUpperCase()}
Quantity: ${tx.quantityTola.toStringAsFixed(2)} Tola
Rate: Rs. ${tx.ratePerTola.toStringAsFixed(2)}/Tola
Total Amount: Rs. ${tx.totalAmount.toStringAsFixed(2)}
Date: ${DateFormat('MMM d, y h:mm a').format(tx.timestamp)}

Please send payment screenshot for verification.''';

    final encodedMessage = Uri.encodeComponent(message);
    final url = Uri.parse('https://wa.me/$_adminWhatsAppNumber?text=$encodedMessage');
    
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
      
      // Mark as WhatsApp notified
      if (mounted) {
        await FirebaseFirestore.instance
            .collection('transactions')
            .doc(tx.id)
            .update({
          'whatsappNotified': true,
          'whatsappNotifiedAt': FieldValue.serverTimestamp(),
        });
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open WhatsApp')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isBuy = widget.transaction.type == TransactionType.buy;
    final color = isBuy ? Colors.green : Colors.red;

    // Determine status-specific info
    final status = widget.transaction.status;
    final isPending = status == TransactionStatus.pending;
    final isApproved = status == TransactionStatus.approved;
    final isRejected = status == TransactionStatus.rejected;

    Color statusColor;
    String statusText;
    IconData statusIcon;

    switch (status) {
      case TransactionStatus.pending:
        statusColor = Colors.orange;
        statusText = 'PENDING';
        statusIcon = Icons.hourglass_top;
        break;
      case TransactionStatus.approved:
        statusColor = Colors.green;
        statusText = 'APPROVED';
        statusIcon = Icons.check_circle;
        break;
      case TransactionStatus.rejected:
        statusColor = Colors.red;
        statusText = 'REJECTED';
        statusIcon = Icons.cancel;
        break;
      case TransactionStatus.completed:
        statusColor = Colors.blue;
        statusText = 'COMPLETED';
        statusIcon = Icons.done_all;
        break;
    }

    return Card(
      margin: EdgeInsets.only(bottom: screenHeight * 0.02),
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(screenWidth * 0.04),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: Type, Metal, Date, Status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      isBuy ? Icons.arrow_downward : Icons.arrow_upward,
                      color: color,
                      size: screenWidth * 0.07,
                    ),
                    SizedBox(width: screenWidth * 0.03),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${isBuy ? 'BUY' : 'SELL'} - ${widget.transaction.metalType.toUpperCase()}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: screenWidth * 0.04,
                            color: color,
                          ),
                        ),
                        Text(
                          DateFormat('MMM d, y h:mm a')
                              .format(widget.transaction.timestamp),
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: screenWidth * 0.03,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: screenWidth * 0.03,
                    vertical: screenWidth * 0.015,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(screenWidth * 0.05),
                    border: Border.all(color: statusColor),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: screenWidth * 0.04, color: statusColor),
                      SizedBox(width: screenWidth * 0.015),
                      Text(
                        statusText,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: screenWidth * 0.03,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Divider(height: screenHeight * 0.03),
            
            // Transaction Details
            _buildDetailRow('Transaction ID',
                '#${widget.transaction.id.toUpperCase().substring(0, 8)}', screenWidth),
            _buildDetailRow('User ID', widget.transaction.userId, screenWidth),
            _buildDetailRow(
              'Quantity',
              '${widget.transaction.quantityTola.toStringAsFixed(2)} Tola',
              screenWidth,
            ),
            _buildDetailRow(
              'Rate/Tola',
              'Rs. ${widget.transaction.ratePerTola.toStringAsFixed(2)}',
              screenWidth,
            ),
            SizedBox(height: screenHeight * 0.01),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Total Amount',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: screenWidth * 0.035)),
                Text(
                  'Rs. ${widget.transaction.totalAmount.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: screenWidth * 0.045,
                    color: color,
                  ),
                ),
              ],
            ),

            // Payment Status Section (for BUY transactions)
            if (isBuy && _hasPaymentInfo()) ...[
              SizedBox(height: screenHeight * 0.015),
              Divider(height: screenHeight * 0.02),
              Row(
                children: [
                  Icon(Icons.payment_rounded,
                      size: screenWidth * 0.05, color: Colors.blue),
                  SizedBox(width: screenWidth * 0.02),
                  Text('Payment Details',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: screenWidth * 0.038,
                          color: Colors.blue)),
                ],
              ),
              SizedBox(height: screenHeight * 0.01),
              if (widget.transaction.paymentInitiatedAt != null)
                _buildDetailRow(
                  'Payment Initiated',
                  DateFormat('MMM d, y h:mm a')
                      .format(widget.transaction.paymentInitiatedAt!),
                  screenWidth,
                ),
              if (widget.transaction.paymentStatus != null)
                _buildDetailRow(
                  'Payment Status',
                  widget.transaction.paymentStatus!.toUpperCase(),
                  screenWidth,
                ),
              if (widget.transaction.userConfirmedPayment)
                _buildDetailRow(
                  'User Confirmed',
                  'Yes - ${widget.transaction.userConfirmedAt != null ? DateFormat('MMM d, h:mm a').format(widget.transaction.userConfirmedAt!) : 'Confirmed'}',
                  screenWidth,
                ),
              if (widget.transaction.userConfirmationNote != null &&
                  widget.transaction.userConfirmationNote!.isNotEmpty)
                _buildDetailRow(
                  'User Note',
                  widget.transaction.userConfirmationNote!,
                  screenWidth,
                ),

              // WhatsApp Verification Status
              SizedBox(height: screenHeight * 0.015),
              _buildWhatsAppVerificationRow(screenWidth),
            ],

            // Rejection Reason (for rejected transactions)
            if (isRejected && widget.transaction.rejectionReason != null) ...[
              SizedBox(height: screenHeight * 0.015),
              Divider(height: screenHeight * 0.02),
              Row(
                children: [
                  Icon(Icons.cancel_outlined,
                      size: screenWidth * 0.05, color: Colors.red),
                  SizedBox(width: screenWidth * 0.02),
                  Text('Rejection Reason',
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: screenWidth * 0.038,
                          color: Colors.red)),
                ],
              ),
              SizedBox(height: screenHeight * 0.01),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(screenWidth * 0.03),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(screenWidth * 0.03),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
                ),
                child: Text(
                  widget.transaction.rejectionReason!,
                  style: TextStyle(
                    fontSize: screenWidth * 0.035,
                    color: Colors.red[700],
                  ),
                ),
              ),
            ],

            // Approval Info (for approved transactions)
            if (isApproved && widget.transaction.approvedAt != null) ...[
              SizedBox(height: screenHeight * 0.015),
              Divider(height: screenHeight * 0.02),
              _buildDetailRow(
                'Approved At',
                DateFormat('MMM d, y h:mm a')
                    .format(widget.transaction.approvedAt!),
                screenWidth,
              ),
              if (widget.transaction.approvedBy != null)
                _buildDetailRow(
                  'Approved By',
                  widget.transaction.approvedBy!,
                  screenWidth,
                ),
            ],

            SizedBox(height: screenHeight * 0.02),

            // Action Buttons (only for pending transactions)
            if (isPending && !_isProcessing)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                        side: const BorderSide(color: Colors.red),
                        padding: EdgeInsets.symmetric(
                          vertical: screenHeight * 0.015,
                        ),
                      ),
                      onPressed: _showRejectDialog,
                      child: Text('REJECT',
                          style: TextStyle(fontSize: screenWidth * 0.035)),
                    ),
                  ),
                  SizedBox(width: screenWidth * 0.03),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: EdgeInsets.symmetric(
                          vertical: screenHeight * 0.015,
                        ),
                      ),
                      onPressed: _approve,
                      child: Text('APPROVE',
                          style: TextStyle(fontSize: screenWidth * 0.035)),
                    ),
                  ),
                ],
              )
            else if (_isProcessing)
              const Center(child: CircularProgressIndicator()),
          ],
        ),
      ),
    );
  }

  bool _hasPaymentInfo() {
    return widget.transaction.paymentStatus != null ||
        widget.transaction.userConfirmedPayment ||
        widget.transaction.paymentInitiatedAt != null;
  }

  Widget _buildWhatsAppVerificationRow(double screenWidth) {
    final isNotified = widget.transaction.whatsappNotified;
    
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(screenWidth * 0.035),
      decoration: BoxDecoration(
        color: isNotified 
            ? Colors.green.withValues(alpha: 0.1)
            : Colors.blue.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(screenWidth * 0.03),
        border: Border.all(
          color: isNotified 
              ? Colors.green.withValues(alpha: 0.3)
              : Colors.blue.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isNotified ? Icons.check_circle : Icons.chat_bubble_outline,
            size: screenWidth * 0.055,
            color: isNotified ? Colors.green : Colors.blue,
          ),
          SizedBox(width: screenWidth * 0.03),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isNotified 
                      ? 'WhatsApp Notification Sent'
                      : 'Request Payment Screenshot via WhatsApp',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: screenWidth * 0.035,
                    color: isNotified ? Colors.green[700] : Colors.blue[700],
                  ),
                ),
                SizedBox(height: screenWidth * 0.005),
                Text(
                  isNotified
                      ? 'User was asked to send screenshot via WhatsApp'
                      : 'Tap to open WhatsApp with pre-filled verification message',
                  style: TextStyle(
                    fontSize: screenWidth * 0.03,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          if (!isNotified)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(
                  horizontal: screenWidth * 0.03,
                  vertical: screenWidth * 0.015,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(screenWidth * 0.02),
                ),
              ),
              icon: const Icon(Icons.chat, size: 20),
              label: const Text('Open WhatsApp'),
              onPressed: _openAdminWhatsApp,
            ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, double screenWidth) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: screenWidth * 0.01),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey[700],
              fontSize: screenWidth * 0.035,
            ),
          ),
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: screenWidth * 0.035,
              ),
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// User-side: WhatsApp payment verification widget
class WhatsAppPaymentVerificationWidget extends StatelessWidget {
  final String transactionId;
  final double amount;
  final String metalType;
  final double quantityTola;
  final DateTime timestamp;
  final VoidCallback? onNotified;

  // Admin WhatsApp number
  static const String _adminWhatsAppNumber = '+9779851239186';

  const WhatsAppPaymentVerificationWidget({
    super.key,
    required this.transactionId,
    required this.amount,
    required this.metalType,
    required this.quantityTola,
    required this.timestamp,
    this.onNotified,
  });

  Future<void> _openWhatsApp(BuildContext context) async {
    final message = '''Payment Made - Suvha Investment

Transaction ID: #${transactionId.substring(0, 8).toUpperCase()}
Metal: ${metalType.toUpperCase()}
Quantity: ${quantityTola.toStringAsFixed(2)} Tola
Amount Paid: Rs. ${amount.toStringAsFixed(2)}
Date: ${DateFormat('MMM d, y h:mm a').format(timestamp)}

I have completed the payment. Please verify and approve my order.''';

    final encodedMessage = Uri.encodeComponent(message);
    final url = Uri.parse('https://wa.me/$_adminWhatsAppNumber?text=$encodedMessage');
    
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
        
        // Mark transaction as WhatsApp notified
        await FirebaseFirestore.instance
            .collection('transactions')
            .doc(transactionId)
            .update({
          'whatsappNotified': true,
          'whatsappNotifiedAt': FieldValue.serverTimestamp(),
        });
        
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('WhatsApp opened. Please send the payment screenshot to admin.'),
              behavior: SnackBarBehavior.floating,
              duration: Duration(seconds: 4),
            ),
          );
          onNotified?.call();
        }
      } else {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open WhatsApp. Is it installed?')),
          );
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final scheme = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(screenWidth * 0.04),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.green.withValues(alpha: 0.1),
            Colors.green.withValues(alpha: 0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(screenWidth * 0.04),
        border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(screenWidth * 0.025),
                decoration: BoxDecoration(
                  color: Colors.green.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(screenWidth * 0.03),
                ),
                child: Icon(
                  Icons.chat,
                  color: Colors.green[700],
                  size: screenWidth * 0.06,
                ),
              ),
              SizedBox(width: screenWidth * 0.03),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Send Payment Proof via WhatsApp',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: screenWidth * 0.04,
                        color: Colors.green[800],
                      ),
                    ),
                    Text(
                      'Admin will verify your payment after receiving screenshot',
                      style: TextStyle(
                        fontSize: screenWidth * 0.03,
                        color: Colors.green[700],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: screenWidth * 0.03),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(screenWidth * 0.03),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(screenWidth * 0.03),
              border: Border.all(color: Colors.green.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'What to send:',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: screenWidth * 0.032,
                    color: scheme.onSurface,
                  ),
                ),
                SizedBox(height: screenWidth * 0.02),
                _buildInstructionRow('1.', 'Screenshot of successful payment from your banking app'),
                _buildInstructionRow('2.', 'Transaction ID: #${transactionId.substring(0, 8).toUpperCase()}'),
                _buildInstructionRow('3.', 'Amount: Rs. ${amount.toStringAsFixed(2)}'),
              ],
            ),
          ),
          SizedBox(height: screenWidth * 0.03),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(screenWidth * 0.03),
                ),
                elevation: 2,
              ),
              icon: const Icon(Icons.chat, size: 24),
              label: Text(
                'Open WhatsApp & Send Screenshot',
                style: TextStyle(
                  fontSize: screenWidth * 0.04,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: () => _openWhatsApp(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionRow(String number, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            number,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 13,
              color: Colors.green[700],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[800],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:suvha_investment/widgets/in_app_notification.dart';

class ChatbotScreen extends StatefulWidget {
  const ChatbotScreen({super.key});

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> with TickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  
  final List<ChatMessage> _messages = [];
  bool _isTyping = false;
  bool _showSuggestions = true;
  
  late AnimationController _typingAnimationController;
  late Animation<double> _typingDotsAnimation;

  static const List<String> _suggestedQueries = [
    'What are the trading hours?',
    'How do I buy gold?',
    'What are the fees?',
    'How to complete KYC?',
    'Current gold price?',
    'Is my gold safe?',
    'Can I get physical delivery?',
    'How to sell silver?',
  ];

  static const Map<String, String> _knowledgeBase = {
    'hours': 'Our trading hours are **11:00 AM to 5:00 PM Nepal Time**, **Sunday through Friday**. We are closed on Saturdays and major public holidays. The market prices update in real-time during trading hours.',
    'gold': 'We offer **24K (99.9%) pure physical Gold**. Every gram you buy is 1:1 backed by physical gold stored in our secure, insured vaults. You can trade digitally and request physical delivery once you reach standard weights (1g, 5g, 10g, 1 tola, etc.).',
    'silver': 'We offer **.999 Fine Silver** (99.9% pure). Like gold, every gram is 1:1 backed by physical silver in our vaults. Silver is a great way to diversify your precious metals portfolio at a lower entry price.',
    'fee': 'Suvha Investment charges a **1% service fee** on every buy and sell transaction. This covers: secure vaulting, insurance, platform maintenance, and operational costs. There are no hidden fees or commissions.',
    'kyc': 'To start trading, you **must complete KYC verification** in the Profile tab. You\'ll need to upload:\n• Front & back of your Citizenship ID\n• A selfie holding your ID\nOur compliance team reviews within **24-48 business hours**. You\'ll get a notification once approved.',
    'safety': 'Your assets are **100% safe** with us:\n• **1:1 Physical Backing** - Every digital gram = physical gram in vault\n• **Bank-grade Security** - Multi-layer vault security with 24/7 monitoring\n• **Full Insurance** - All holdings insured against theft, loss, damage\n• **Audit Trail** - Regular third-party audits of reserves',
    'delivery': 'Once your holdings reach **standard weights**, you can request **physical delivery**:\n• Gold: 1g, 5g, 10g, 1 tola, 5 tola, 10 tola\n• Silver: 10g, 50g, 100g, 500g, 1kg\nDelivery is insured and requires KYC verification. Shipping charges apply.',
    'price': 'You can see **live rates** for Gold and Silver on the **Trade tab**. Rates update in real-time during trading hours (11 AM - 5 PM, Sun-Fri) based on international market prices plus local premiums.',
    'sell': 'Selling is just as easy as buying:\n1. Go to **Trade tab**\n2. Select **Sell**\n3. Enter quantity\n4. Confirm\n\nProceeds (minus 1% fee) are credited to your wallet instantly during trading hours. You can then withdraw to your bank.',
  };

  @override
  void initState() {
    super.initState();
    
    _typingAnimationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat();
    
    _typingDotsAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _typingAnimationController, curve: Curves.easeInOut),
    );
    
    _addWelcomeMessage();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    _typingAnimationController.dispose();
    super.dispose();
  }

  void _addWelcomeMessage() {
    _messages.add(ChatMessage(
      role: 'assistant',
      content: 'Hello! I\'m the **Suvha Investment Assistant**. I can help you with:\n\n• 📅 **Trading hours** & schedule\n• 💰 **Gold & Silver** products & prices\n• 💸 **Transaction fees** (1%)\n• ✅ **KYC verification** process\n• 🔒 **Asset safety** & vaulting\n• 📦 **Physical delivery** options\n• 📈 **Live rates** & trading\n\nWhat would you like to know?',
      timestamp: DateTime.now(),
    ));
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _sendMessage() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    
    HapticFeedback.lightImpact();
    
    final userMessage = ChatMessage(
      role: 'user',
      content: text,
      timestamp: DateTime.now(),
    );
    
    setState(() {
      _messages.add(userMessage);
      _showSuggestions = false;
      _controller.clear();
      _isTyping = true;
    });
    
    _scrollToBottom();
    
    // Process AI response
    _processAIResponse(text);
  }

  Future<void> _processAIResponse(String userText) async {
    await Future.delayed(const Duration(milliseconds: 800));
    
    if (!mounted) return;
    
    final response = _generateAIResponse(userText);
    
    setState(() {
      _isTyping = false;
      _messages.add(ChatMessage(
        role: 'assistant',
        content: response,
        timestamp: DateTime.now(),
      ));
    });
    
    _scrollToBottom();
  }

  String _generateAIResponse(String text) {
    final lowerText = text.toLowerCase();
    
    // Check for multiple keywords and build comprehensive response
    final matchedKeys = <String>[];
    for (final key in _knowledgeBase.keys) {
      if (_matchesKeyword(lowerText, key)) {
        matchedKeys.add(key);
      }
    }
    
    if (matchedKeys.isEmpty) {
      return _getFallbackResponse();
    }
    
    // Return combined response for all matched topics
    return matchedKeys.map((k) => _knowledgeBase[k]!).join('\n\n---\n\n');
  }

  bool _matchesKeyword(String text, String keyword) {
    final keywordMap = {
      'hours': ['hour', 'time', 'when', 'open', 'close', 'schedule', 'trading hour'],
      'gold': ['gold', '24k', '24 karat', 'buy gold', 'purchase gold'],
      'silver': ['silver', 'buy silver', 'purchase silver'],
      'fee': ['fee', 'charge', 'cost', 'commission', 'tax', '1%', 'percent'],
      'kyc': ['kyc', 'verify', 'verification', 'approve', 'document', 'citizenship', 'selfie', 'identity'],
      'safety': ['safe', 'safety', 'vault', 'secure', 'security', 'insure', 'insurance', 'trust'],
      'delivery': ['deliver', 'delivery', 'physical', 'ship', 'shipping', 'home delivery', 'pickup'],
      'price': ['price', 'rate', 'cost', 'how much', 'current price', 'live rate', 'market price'],
      'sell': ['sell', 'selling', 'cash out', 'withdraw', 'liquidate'],
    };
    
    return keywordMap[keyword]?.any((kw) => text.contains(kw)) ?? false;
  }

  String _getFallbackResponse() {
    return 'I\'m not sure about that. I can help you with:\n\n• 📅 **Trading hours** (11 AM - 5 PM, Sun-Fri)\n• 💰 **Gold/Silver** products & live prices\n• 💸 **Fees** (1% on all transactions)\n• ✅ **KYC** verification steps\n• 🔒 **Safety** - vaulting, insurance, audits\n• 📦 **Physical delivery** options\n• 📈 **Live rates** on Trade tab\n\nTry asking: "What are the fees?" or "How do I buy gold?"';
  }

  void _onSuggestionTap(String query) {
    _controller.text = query;
    _sendMessage();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
    final keyboardOpen = MediaQuery.of(context).viewInsets.bottom > 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Assistant'),
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 1,
        surfaceTintColor: colorScheme.surface,
        backgroundColor: colorScheme.surface,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_sweep_rounded),
            onPressed: _clearChat,
            tooltip: 'Clear chat',
          ),
          IconButton(
            icon: const Icon(Icons.help_outline_rounded),
            onPressed: _showHelpSheet,
            tooltip: 'What can I ask?',
          ),
        ],
      ),
      body: Column(
        children: [
          // Suggestions chips
          if (_showSuggestions && !keyboardOpen && !isLandscape)
            _buildSuggestionsBar(),
          
          // Messages list
          Expanded(
            child: _messages.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
                    controller: _scrollController,
                    padding: EdgeInsets.fromLTRB(
                      screenWidth * 0.04,
                      screenWidth * 0.03,
                      screenWidth * 0.04,
                      screenWidth * 0.03,
                    ),
                    itemCount: _messages.length + (_isTyping ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (_isTyping && index == _messages.length) {
                        return _buildTypingIndicator();
                      }
                      return _buildMessageBubble(_messages[index]);
                    },
                  ),
          ),
          
          // Input area
          _buildInputArea(),
        ],
      ),
    );
  }

  Widget _buildSuggestionsBar() {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _suggestedQueries.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final query = _suggestedQueries[index];
          return ActionChip(
            label: Text(
              query,
              style: const TextStyle(fontSize: 13),
            ),
            onPressed: () => _onSuggestionTap(query),
            avatar: const Icon(Icons.generating_tokens_rounded, size: 16),
            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
            labelStyle: TextStyle(
              color: Theme.of(context).colorScheme.onPrimaryContainer,
            ),
            side: BorderSide.none,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.smart_toy_rounded,
                size: 64,
                color: Theme.of(context).colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Ask me anything!',
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'I\'m here to help with your gold and silver investments. Try one of the suggestions below or type your own question.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            _buildSuggestionsBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    final isUser = message.role == 'user';
    final screenWidth = MediaQuery.of(context).size.width;
    
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      margin: EdgeInsets.only(
        bottom: screenWidth * 0.03,
        left: isUser ? screenWidth * 0.1 : 0,
        right: isUser ? 0 : screenWidth * 0.1,
      ),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isUser) _buildAvatar(false),
          if (!isUser) const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: BoxConstraints(maxWidth: screenWidth * 0.75),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isUser 
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(screenWidth * 0.045),
                      topRight: Radius.circular(screenWidth * 0.045),
                      bottomLeft: Radius.circular(isUser ? screenWidth * 0.045 : 4),
                      bottomRight: Radius.circular(isUser ? 4 : screenWidth * 0.045),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: SelectableText(
                    message.content,
                    style: TextStyle(
                      color: isUser 
                          ? Theme.of(context).colorScheme.onPrimary
                          : Theme.of(context).colorScheme.onSurface,
                      fontSize: screenWidth * 0.038,
                      height: 1.5,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: EdgeInsets.only(
                    left: isUser ? 0 : 8,
                    right: isUser ? 8 : 0,
                  ),
                  child: Text(
                    _formatTime(message.timestamp),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (isUser) const SizedBox(width: 8),
          if (isUser) _buildAvatar(true),
        ],
      ),
    );
  }

  Widget _buildAvatar(bool isUser) {
    return CircleAvatar(
      radius: 16,
      backgroundColor: isUser
          ? Theme.of(context).colorScheme.primary
          : Theme.of(context).colorScheme.secondaryContainer,
      child: Icon(
        isUser ? Icons.person_rounded : Icons.smart_toy_rounded,
        size: 16,
        color: isUser
            ? Theme.of(context).colorScheme.onPrimary
            : Theme.of(context).colorScheme.onSecondaryContainer,
      ),
    );
  }

  Widget _buildTypingIndicator() {
    final screenWidth = MediaQuery.of(context).size.width;
    
    return Container(
      margin: EdgeInsets.only(
        bottom: screenWidth * 0.03,
        left: screenWidth * 0.1,
        right: 0,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _buildAvatar(false),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(screenWidth * 0.045),
                topRight: Radius.circular(screenWidth * 0.045),
                bottomRight: Radius.circular(screenWidth * 0.045),
                bottomLeft: Radius.circular(4),
              ),
            ),
            child: AnimatedBuilder(
              animation: _typingDotsAnimation,
              builder: (context, child) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(3, (index) {
                    final delay = index * 0.15;
                    final animValue = (_typingDotsAnimation.value - delay) % 1.0;
                    final scale = (animValue * 2).clamp(0.0, 1.0);
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      child: Transform.scale(
                        scale: 0.5 + (scale * 0.5),
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.6 + (scale * 0.4)),
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea() {
    final colorScheme = Theme.of(context).colorScheme;
    final screenWidth = MediaQuery.of(context).size.width;
    
    return Container(
      padding: EdgeInsets.fromLTRB(
        screenWidth * 0.04,
        screenWidth * 0.02,
        screenWidth * 0.04,
        screenWidth * 0.04,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Voice input button
            IconButton(
              icon: Icon(
                Icons.mic_rounded,
                color: colorScheme.primary,
                size: 24,
              ),
              onPressed: _onVoiceInput,
              tooltip: 'Voice input',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            ),
            const SizedBox(width: 4),
            // Text field
            Expanded(
              child: Container(
                constraints: const BoxConstraints(maxHeight: 120),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: TextField(
                  controller: _controller,
                  focusNode: _focusNode,
                  maxLines: null,
                  textCapitalization: TextCapitalization.sentences,
                  style: TextStyle(
                    fontSize: screenWidth * 0.038,
                    color: colorScheme.onSurface,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Type your question...',
                    hintStyle: TextStyle(
                      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
                      fontSize: screenWidth * 0.038,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    suffixIcon: _controller.text.isNotEmpty
                        ? IconButton(
                            icon: Icon(
                              Icons.clear_rounded,
                              color: colorScheme.onSurfaceVariant,
                              size: 20,
                            ),
                            onPressed: () {
                              _controller.clear();
                              setState(() {});
                            },
                          )
                        : null,
                  ),
                  onSubmitted: (_) => _sendMessage(),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Send button
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              child: IconButton.filled(
                icon: const Icon(Icons.send_rounded, size: 22),
                onPressed: _controller.text.trim().isNotEmpty ? _sendMessage : null,
                tooltip: 'Send',
                style: IconButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  foregroundColor: colorScheme.onPrimary,
                  shape: const CircleBorder(),
                  padding: const EdgeInsets.all(14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onVoiceInput() {
    HapticFeedback.lightImpact();
    AppToast.info(context, 'Voice input coming soon!', duration: const Duration(seconds: 2));
  }

  void _clearChat() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear Chat History?'),
        content: const Text('This will remove all messages. This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              setState(() {
                _messages.clear();
                _showSuggestions = true;
                _addWelcomeMessage();
              });
              Navigator.pop(context);
              AppToast.success(context, 'Chat cleared');
            },
            child: const Text('Clear'),
          ),
        ],
      ),
    );
  }

  void _showHelpSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (context, scrollController) => Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(context).dividerColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(
                    Icons.smart_toy_rounded,
                    color: Theme.of(context).colorScheme.primary,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'What can I ask?',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: _buildHelpCategories(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildHelpCategories() {
    final categories = [
      {
        'icon': Icons.access_time_rounded,
        'title': 'Trading Hours',
        'examples': ['What are the trading hours?', 'When does market open?', 'Is market open today?'],
      },
      {
        'icon': Icons.monetization_on_rounded,
        'title': 'Gold & Silver',
        'examples': ['What gold products do you offer?', 'Tell me about silver', 'Current gold price?'],
      },
      {
        'icon': Icons.percent_rounded,
        'title': 'Fees & Charges',
        'examples': ['What are the transaction fees?', 'Any hidden charges?', 'How much is the commission?'],
      },
      {
        'icon': Icons.verified_user_rounded,
        'title': 'KYC Verification',
        'examples': ['How to complete KYC?', 'What documents needed?', 'How long for approval?'],
      },
      {
        'icon': Icons.security_rounded,
        'title': 'Safety & Vaulting',
        'examples': ['Is my gold safe?', 'How is it stored?', 'Is it insured?'],
      },
      {
        'icon': Icons.local_shipping_rounded,
        'title': 'Physical Delivery',
        'examples': ['Can I get physical gold?', 'Delivery options?', 'Minimum for delivery?'],
      },
      {
        'icon': Icons.sell_rounded,
        'title': 'Selling & Withdrawal',
        'examples': ['How to sell my gold?', 'Withdraw to bank?', 'How long for payout?'],
      },
    ];

    return categories.map((cat) => Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  cat['icon'] as IconData,
                  color: Theme.of(context).colorScheme.onPrimaryContainer,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Text(
                cat['title'] as String,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...(cat['examples'] as List<String>).map((ex) => Padding(
            padding: const EdgeInsets.only(left: 44, bottom: 6),
            child: InkWell(
              onTap: () {
                Navigator.pop(context);
                _onSuggestionTap(ex);
              },
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.chat_bubble_outline_rounded,
                      size: 16,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        ex,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )),
        ],
      ),
    )).toList();
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${time.day}/${time.month}/${time.year}';
  }
}

class ChatMessage {
  final String role; // 'user' or 'assistant'
  final String content;
  final DateTime timestamp;

  ChatMessage({
    required this.role,
    required this.content,
    required this.timestamp,
  });
}
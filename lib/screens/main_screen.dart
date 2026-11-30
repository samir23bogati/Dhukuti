import 'package:suvha_investment/auth/auth_state.dart';
import 'package:suvha_investment/providers/market_provider.dart';
import 'package:suvha_investment/providers/user_provider.dart';
import 'package:suvha_investment/screens/admin/admin_dashboard.dart';
import 'package:suvha_investment/screens/chatbot/chatbot_screen.dart';
import 'package:suvha_investment/screens/history/transaction_history_screen.dart';
import 'package:suvha_investment/screens/home/home_tab.dart';
import 'package:suvha_investment/screens/portfolio/portfolio_tab.dart';
import 'package:suvha_investment/screens/profile/profile_tab.dart';
import 'package:suvha_investment/screens/trade/trade_tab.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter/services.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  int _currentIndex = 0;
  bool _showBottomNav = true;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Use post-frame callback to access MediaQuery/Theme safely
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _configureSystemUI();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    _configureSystemUI();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _configureSystemUI();
  }

  void _configureSystemUI() {
    // Handle system navigation (3-button vs gestures) and edge-to-edge
    final hasNavigationBar = MediaQuery.of(context).viewPadding.bottom > 0;
    
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
      overlays: [SystemUiOverlay.top],
    );
    
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Theme.of(context).brightness == Brightness.dark 
            ? Brightness.light 
            : Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Theme.of(context).brightness == Brightness.dark
            ? Brightness.light 
            : Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
    );
  }

  void _onTabChanged(int index) {
    if (!mounted) return;
    
    // Haptic feedback for better UX
    HapticFeedback.selectionClick();
    
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = context.watch<UserProvider>();
    final isAdmin = userProvider.isAdmin;

    final List<Widget> pages = [
      isAdmin ? const AdminDashboard() : const HomeTab(),
      const PortfolioTab(),
      const TradeTab(),
      const ProfileTab(),
    ];

    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final hasGestureNavigation = bottomPadding == 0;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Theme.of(context).brightness == Brightness.dark 
            ? Brightness.light 
            : Brightness.dark,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Theme.of(context).brightness == Brightness.dark
            ? Brightness.light 
            : Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
      ),
      child: Scaffold(
        key: _scaffoldKey,
        extendBody: true, // Allow body to extend under bottom nav
        extendBodyBehindAppBar: false,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: AppBar(
            title: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                _getAppBarTitle(isAdmin),
                key: ValueKey(_currentIndex),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 20,
                ),
              ),
            ),
            centerTitle: true,
            elevation: 0,
            scrolledUnderElevation: 1,
            surfaceTintColor: Theme.of(context).colorScheme.surface,
            backgroundColor: Theme.of(context).colorScheme.surface,
            leading: _currentIndex == 0 ? _buildDrawerButton() : null,
            actions: _buildAppBarActions(),
          ),
        ),
        drawer: _buildResponsiveDrawer(context, userProvider),
        body: SafeArea(
          top: true,
          bottom: false, // We handle bottom ourselves with extendBody
          child: IndexedStack(
            index: _currentIndex,
            children: pages,
          ),
        ),
        bottomNavigationBar: _showBottomNav 
            ? _buildModernBottomNav(hasGestureNavigation)
            : null,
      ),
    );
  }

  String _getAppBarTitle(bool isAdmin) {
    switch (_currentIndex) {
      case 0:
        return isAdmin ? "Admin Dashboard" : "Dashboard";
      case 1:
        return "Portfolio";
      case 2:
        return "Trade";
      case 3:
        return "Profile";
      default:
        return "Suvha Investment";
    }
  }

  Widget _buildDrawerButton() {
    return IconButton(
      icon: const Icon(Icons.menu_rounded),
      onPressed: () => _scaffoldKey.currentState?.openDrawer(),
      tooltip: 'Menu',
    );
  }

  List<Widget> _buildAppBarActions() {
    if (_currentIndex == 2) { // Trade tab
      return [
        IconButton(
          icon: const Icon(Icons.help_outline_rounded),
          onPressed: () => _showTradeHelp(context),
          tooltip: 'Trade Help',
        ),
        const SizedBox(width: 8),
      ];
    } else if (_currentIndex == 1) { // Portfolio tab
      return [
        IconButton(
          icon: const Icon(Icons.refresh_rounded),
          onPressed: () => context.read<MarketProvider>().fetchPrice(),
          tooltip: 'Refresh Prices',
        ),
        const SizedBox(width: 8),
      ];
    }
    return [];
  }

  void _showTradeHelp(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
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
              Text(
                'Trading Guide',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  children: [
                    _buildHelpItem(
                      context,
                      Icons.access_time_rounded,
                      'Trading Hours',
                      '11:00 AM - 5:00 PM Nepal Time\nSunday to Friday (Closed Saturday)',
                    ),
                    _buildHelpItem(
                      context,
                      Icons.percent_rounded,
                      'Transaction Fee',
                      '1% service charge on every buy/sell transaction.\nCovers vaulting, insurance & platform maintenance.',
                    ),
                    _buildHelpItem(
                      context,
                      Icons.verified_rounded,
                      'KYC Required',
                      'Complete verification in Profile tab\nbefore you can start trading.',
                    ),
                    _buildHelpItem(
                      context,
                      Icons.security_rounded,
                      'Asset Safety',
                      '1:1 backed by physical reserves\nin insured, secure vaults.',
                    ),
                    _buildHelpItem(
                      context,
                      Icons.local_shipping_rounded,
                      'Physical Delivery',
                      'Request delivery once holdings\nreach standard weights.',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHelpItem(BuildContext context, IconData icon, String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: Theme.of(context).colorScheme.onPrimaryContainer,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResponsiveDrawer(BuildContext context, UserProvider userProvider) {
    final isLandscape = MediaQuery.of(context).orientation == Orientation.landscape;
    final drawerWidth = isLandscape 
        ? MediaQuery.of(context).size.width * 0.4
        : MediaQuery.of(context).size.width * 0.75;

    return SizedBox(
      width: drawerWidth,
      child: Drawer(
        child: SafeArea(
          child: Column(
            children: [
              UserAccountsDrawerHeader(
                accountName: Text(
                  userProvider.userModel?.name ?? "User",
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
                accountEmail: Text(
                  userProvider.userModel?.email?.isNotEmpty == true
                      ? userProvider.userModel!.email!
                      : (userProvider.userModel?.phone ?? ""),
                  style: const TextStyle(fontSize: 13),
                ),
                currentAccountPicture: CircleAvatar(
                  backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                  child: Text(
                    userProvider.userModel?.name?.isNotEmpty == true
                        ? userProvider.userModel!.name![0].toUpperCase()
                        : 'U',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Theme.of(context).colorScheme.primary,
                      Theme.of(context).colorScheme.primary.withValues(alpha: 0.8),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  children: [
                    _buildDrawerItem(
                      context,
                      icon: Icons.dashboard_rounded,
                      label: 'Dashboard',
                      index: 0,
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.account_balance_wallet_rounded,
                      label: 'Portfolio',
                      index: 1,
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.trending_up_rounded,
                      label: 'Trade',
                      index: 2,
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.person_rounded,
                      label: 'Profile',
                      index: 3,
                    ),
                    const Divider(),
                    _buildDrawerItem(
                      context,
                      icon: Icons.history_rounded,
                      label: 'Transaction History',
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const TransactionHistoryScreen(),
                          ),
                        );
                      },
                    ),
                    _buildDrawerItem(
                      context,
                      icon: Icons.smart_toy_rounded,
                      label: 'AI Assistant',
                      iconColor: Theme.of(context).colorScheme.secondary,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const ChatbotScreen(),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const Divider(),
              Padding(
                padding: const EdgeInsets.all(16),
                child: _buildDrawerItem(
                  context,
                  icon: Icons.logout_rounded,
                  label: 'Logout',
                  iconColor: Colors.red,
                  textColor: Colors.red,
                  onTap: () async {
                    Navigator.pop(context);
                    await context.read<AuthState>().signOut();
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDrawerItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    int? index,
    Color? iconColor,
    Color? textColor,
    VoidCallback? onTap,
  }) {
    final isSelected = index != null && _currentIndex == index;
    
    return ListTile(
      leading: Icon(
        icon,
        color: iconColor ?? (isSelected 
            ? Theme.of(context).colorScheme.primary 
            : Theme.of(context).colorScheme.onSurfaceVariant),
        size: 24,
      ),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
          color: textColor ?? (isSelected 
              ? Theme.of(context).colorScheme.primary 
              : Theme.of(context).colorScheme.onSurface),
        ),
      ),
      selected: isSelected,
      selectedTileColor: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      onTap: onTap ?? () {
        if (index != null) {
          Navigator.pop(context);
          _onTabChanged(index);
        }
      },
    );
  }

  Widget _buildModernBottomNav(bool hasGestureNavigation) {
    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        bottom: true,
        minimum: EdgeInsets.only(
          bottom: hasGestureNavigation ? 8 : 0,
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: _onTabChanged,
          type: BottomNavigationBarType.fixed,
          elevation: 0,
          backgroundColor: Colors.transparent,
          selectedItemColor: Theme.of(context).colorScheme.primary,
          unselectedItemColor: Theme.of(context).colorScheme.onSurfaceVariant,
          selectedLabelStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
          showSelectedLabels: true,
          showUnselectedLabels: true,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard_outlined, size: 24),
              activeIcon: Icon(Icons.dashboard_rounded, size: 24),
              label: 'Dashboard',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.account_balance_wallet_outlined, size: 24),
              activeIcon: Icon(Icons.account_balance_wallet_rounded, size: 24),
              label: 'Portfolio',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.trending_up_outlined, size: 24),
              activeIcon: Icon(Icons.trending_up_rounded, size: 24),
              label: 'Trade',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline_rounded, size: 24),
              activeIcon: Icon(Icons.person_rounded, size: 24),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:automate/core/constants/app_constants.dart';
import 'package:automate/core/themes/app_theme.dart';
import 'package:automate/features/authentication/viewmodel/auth_view_model.dart';
import 'package:automate/features/vehicle_rental/model/recently_viewed_model.dart';
import 'package:automate/features/vehicle_rental/repository/recently_viewed_repository.dart';
import 'package:automate/features/vehicle_rental/view/search_vehicles_screen.dart';
import 'package:automate/features/service_marketplace/view/workshop_browse_screen.dart';
import 'package:automate/features/rental_booking/view/renter_bookings_screen.dart';
import 'package:automate/features/profile/view/profile_screen.dart';

/// Customer Dashboard — the dedicated home screen for customers after login.
class CustomerDashboardScreen extends StatefulWidget {
  const CustomerDashboardScreen({super.key});

  @override
  State<CustomerDashboardScreen> createState() =>
      _CustomerDashboardScreenState();
}

class _CustomerDashboardScreenState extends State<CustomerDashboardScreen> {
  int _selectedIndex = 0;
  final PageController _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onNavTap(int index) {
    setState(() {
      _selectedIndex = index;
      _pageController.jumpToPage(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.scaffoldBackground,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onNavTap,
        backgroundColor: AppTheme.surface,
        selectedItemColor: AppTheme.primaryBlue,
        unselectedItemColor: AppTheme.textSecondary,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.search),
            activeIcon: Icon(Icons.search),
            label: 'Search',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.build_outlined),
            activeIcon: Icon(Icons.build),
            label: 'Workshops',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.book_online_outlined),
            activeIcon: Icon(Icons.book_online),
            label: 'Bookings',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        onPageChanged: (index) {
          setState(() => _selectedIndex = index);
        },
        children: [
          _CustomerHomeTab(onNavigateTab: (index) => _onNavTap(index)),
          const SearchVehiclesScreen(showBack: false),
          const WorkshopBrowseScreen(),
          const RenterBookingsScreen(),
          const ProfileScreen(),
        ],
      ),
    );
  }
}

class _CustomerHomeTab extends StatefulWidget {
  final ValueChanged<int> onNavigateTab;

  const _CustomerHomeTab({required this.onNavigateTab});

  @override
  State<_CustomerHomeTab> createState() => _CustomerHomeTabState();
}

class _CustomerHomeTabState extends State<_CustomerHomeTab> {
  bool _isLoading = true;
  String _displayName = 'there';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final authViewModel = context.read<AuthViewModel>();
    await authViewModel.loadCurrentUserProfile();
    if (!mounted) return;
    final profile = authViewModel.currentUserProfile;
    setState(() {
      _displayName =
          (profile != null && profile.name.isNotEmpty) ? profile.name : 'there';
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SafeArea(
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Welcome back, $_displayName',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Find your ride & trusted workshops',
                      style: TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () =>
                      Navigator.pushNamed(context, AppConstants.chat),
                  icon: const Icon(
                    Icons.auto_awesome,
                    color: Color(0xFF2B5DFF),
                    size: 28,
                  ),
                  tooltip: 'AI Assistant',
                ),
              ],
            ),
            const SizedBox(height: 24),

            // AI Match Banner
            GestureDetector(
              onTap: () => Navigator.pushNamed(context, AppConstants.chat),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2B5DFF), Color(0xFF1D3ED8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.auto_awesome, color: Colors.white, size: 36),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'AI Smart Match',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Let our AI assistant find the perfect car for your trip.',
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 28),

            // Recently Viewed Section
            const _RecentlyViewedSection(),

            // Quick Actions Title
            const Text(
              'Quick Actions',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16),

            // Grid of Actions
            GridView.count(
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 1.3,
              children: [
                _ActionCard(
                  icon: Icons.directions_car,
                  color: Colors.blue,
                  title: 'Rent a Vehicle',
                  subtitle: 'Browse 500+ cars',
                  onTap: () => widget.onNavigateTab(1), // Search tab
                ),
                _ActionCard(
                  icon: Icons.build,
                  color: Colors.green,
                  title: 'Book Service',
                  subtitle: 'Trusted workshops',
                  onTap: () => widget.onNavigateTab(2), // Workshops tab
                ),
                _ActionCard(
                  icon: Icons.bookmark_border,
                  color: Colors.orange,
                  title: 'My Bookings',
                  subtitle: 'View active rentals',
                  onTap: () => widget.onNavigateTab(3), // Bookings tab
                ),
                _ActionCard(
                  icon: Icons.person,
                  color: Colors.purple,
                  title: 'My Profile',
                  subtitle: 'Manage account',
                  onTap: () => widget.onNavigateTab(4), // Profile tab
                ),
              ],
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E1E),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF333333)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentlyViewedSection extends StatefulWidget {
  const _RecentlyViewedSection();

  @override
  State<_RecentlyViewedSection> createState() => _RecentlyViewedSectionState();
}

class _RecentlyViewedSectionState extends State<_RecentlyViewedSection> {
  List<RecentlyViewedVehicle> _recent = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRecent();
  }

  Future<void> _loadRecent() async {
    final list = await RecentlyViewedRepository.instance.getRecentlyViewed();
    if (!mounted) return;
    setState(() {
      _recent = list;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || _recent.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Recently Viewed',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 150,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _recent.length,
            itemBuilder: (context, index) {
              final item = _recent[index];
              return Container(
                width: 150,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E1E),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF333333)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                      child: Container(
                        height: 80,
                        width: double.infinity,
                        color: Colors.black26,
                        child: item.imageUrl.isNotEmpty
                            ? Image.network(
                                item.imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(Icons.directions_car, color: Colors.grey, size: 32),
                              )
                            : const Icon(Icons.directions_car, color: Colors.grey, size: 32),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              item.title,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Rs. ${item.pricePerDay.toStringAsFixed(0)} / day',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFF2B5DFF),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}

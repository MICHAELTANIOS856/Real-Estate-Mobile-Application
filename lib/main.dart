import 'widgets/app_header.dart';
import 'widgets/property_card.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'config/app_flags.dart';
import 'firebase_options.dart';
import 'services/sample_listings.dart';
import 'models/property.dart';
import 'screens/add_property_page.dart';
import 'screens/auth_page.dart';
import 'screens/account_gate.dart';
import 'screens/property_details_page.dart';
import 'services/properties_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  if (kAlwaysStartSignedOut) {
    try {
      // Never reuse a remembered session: the user must log in every launch.
      await FirebaseAuth.instance.signOut();
    } catch (_) {}
  }

  runApp(const RealEstateApp());
}

class RealEstateApp extends StatelessWidget {
  const RealEstateApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'عقارك',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF6F4EF),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF174C3C)),
      ),
      builder: (context, child) {
        return Directionality(textDirection: TextDirection.rtl, child: child!);
      },
      home: const AccountGate(),
    );
  }
}

List<Property> filterAvailableProperties(
  List<Property> properties, {
  required ListingMode selectedMode,
  required String selectedGovernorate,
  required String searchText,
}) {
  return properties.where((property) {
    final matchesMode = property.mode == selectedMode;

    final matchesGovernorate =
        selectedGovernorate == 'الكل' ||
        property.governorate == selectedGovernorate;

    final normalizedSearch = searchText.trim().toLowerCase();
    final matchesSearch =
        normalizedSearch.isEmpty ||
        property.title.toLowerCase().contains(normalizedSearch) ||
        property.location.toLowerCase().contains(normalizedSearch) ||
        property.governorate.toLowerCase().contains(normalizedSearch) ||
        property.type.toLowerCase().contains(normalizedSearch);

    return matchesMode && matchesGovernorate && matchesSearch;
  }).toList();
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  ListingMode selectedMode = ListingMode.rent;
  String selectedGovernorate = 'الكل';
  String searchText = '';

  final Set<String> favoriteIds = {};
  late final Stream<List<Property>> _propertiesStream =
      PropertiesService.watchAvailableProperties();

  final List<String> governorates = const [
    'الكل',
    ...AddPropertyPage.governorates,
  ];

  List<Property> filterProperties(List<Property> properties) =>
      filterAvailableProperties(
        properties,
        selectedMode: selectedMode,
        selectedGovernorate: selectedGovernorate,
        searchText: searchText,
      );

  void toggleFavorite(String propertyId) {
    setState(() {
      if (favoriteIds.contains(propertyId)) {
        favoriteIds.remove(propertyId);
      } else {
        favoriteIds.add(propertyId);
      }
    });
  }

  void openPropertyDetails(Property property) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PropertyDetailsPage(property: property),
      ),
    );
  }

  Future<void> openAccount() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const AuthPage()),
      );
      if (mounted) setState(() {});
      return;
    }

    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircleAvatar(
                  radius: 30,
                  backgroundColor: Color(0xFF174C3C),
                  child: Icon(
                    Icons.person_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  user.displayName?.isNotEmpty == true
                      ? user.displayName!
                      : 'حسابي',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF20302A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  user.email ?? '',
                  style: const TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 16),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await FirebaseAuth.instance.signOut();
                      if (!context.mounted) return;
                      Navigator.pop(context);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(color: Colors.redAccent),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text(
                      'تسجيل الخروج',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<List<Property>>(
          stream: _propertiesStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'تعذر تحميل العقارات. تأكد من الاتصال وإعدادات Firebase.',
                  ),
                ),
              );
            }
            if (snapshot.connectionState == ConnectionState.waiting &&
                !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final visibleProperties = filterProperties([
              ...(snapshot.data ?? const <Property>[]),
              if (kShowSampleListings) ...SampleListings.all,
            ]);

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                    child: _buildHeader(),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
                    child: _buildHeroBanner(),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                    child: _buildSearchField(),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
                    child: _buildModeSelector(),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                    child: _buildSectionHeader(visibleProperties.length),
                  ),
                ),
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 42,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      scrollDirection: Axis.horizontal,
                      itemCount: governorates.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final governorate = governorates[index];
                        final isSelected = governorate == selectedGovernorate;

                        return ChoiceChip(
                          label: Text(governorate),
                          selected: isSelected,
                          showCheckmark: false,
                          selectedColor: const Color(0xFF174C3C),
                          backgroundColor: Colors.white,
                          labelStyle: TextStyle(
                            color: isSelected ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.w600,
                          ),
                          side: BorderSide(
                            color: isSelected
                                ? const Color(0xFF174C3C)
                                : const Color(0xFFE7E4DC),
                          ),
                          onSelected: (_) {
                            setState(() {
                              selectedGovernorate = governorate;
                            });
                          },
                        );
                      },
                    ),
                  ),
                ),
                if (visibleProperties.isEmpty)
                  const SliverToBoxAdapter(
                    child: AvailablePropertiesEmptyState(),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 90),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final property = visibleProperties[index];

                        return Padding(
                          padding: const EdgeInsets.only(bottom: 18),
                          child: PropertyCard(
                            property: property,
                            isFavorite: favoriteIds.contains(property.id),
                            onToggleFavorite: () =>
                                toggleFavorite(property.id),
                            onTap: () => openPropertyDetails(property),
                          ),
                        );
                      }, childCount: visibleProperties.length),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final isSignedIn = FirebaseAuth.instance.currentUser != null;

    return AppHeader(
      title: 'عقارك',
      subtitle: 'بيتك القادم يبدأ من هنا',
      actions: [
        IconButton(
          tooltip: isSignedIn ? 'حسابي' : 'تسجيل الدخول',
          onPressed: openAccount,
          icon: Icon(
            isSignedIn
                ? Icons.account_circle_rounded
                : Icons.account_circle_outlined,
            color: const Color(0xFF174C3C),
            size: 27,
          ),
        ),
        IconButton(
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('الإشعارات ستتوفر قريبًا')),
            );
          },
          icon: const Icon(
            Icons.notifications_none_rounded,
            color: Color(0xFF174C3C),
            size: 27,
          ),
        ),
      ],
    );
  }

  Widget _buildHeroBanner() {
    return Container(
      height: 200,
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFF174C3C),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Stack(
        children: [
          Positioned(
            left: -35,
            top: -55,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
          ),
          Positioned(
            left: 65,
            bottom: -95,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xFFF0A45D).withValues(alpha: 0.18),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'ابحث بسهولة',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(height: 13),
                const Text(
                  'المكان المناسب\nلحياتك الجديدة',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    height: 1.35,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'اكتشف عقارات في محافظات مصر',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const Positioned(
            left: 22,
            bottom: 20,
            child: Icon(
              Icons.apartment_rounded,
              color: Color(0xFFF0A45D),
              size: 75,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return TextField(
      textDirection: TextDirection.rtl,
      onChanged: (value) {
        setState(() {
          searchText = value;
        });
      },
      decoration: InputDecoration(
        hintText: 'ابحث عن منطقة أو نوع العقار',
        hintStyle: const TextStyle(color: Colors.black45, fontSize: 14),
        prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF268064)),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 17),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: const BorderSide(color: Color(0xFFECE9E1)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(17),
          borderSide: const BorderSide(color: Color(0xFF268064), width: 1.5),
        ),
      ),
    );
  }

  Widget _buildModeSelector() {
    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: const Color(0xFFEAE8E1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _buildModeButton(
            label: 'للإيجار',
            mode: ListingMode.rent,
            icon: Icons.key_outlined,
          ),
          _buildModeButton(
            label: 'للبيع',
            mode: ListingMode.sale,
            icon: Icons.sell_outlined,
          ),
        ],
      ),
    );
  }

  Widget _buildModeButton({
    required String label,
    required ListingMode mode,
    required IconData icon,
  }) {
    final isSelected = selectedMode == mode;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedMode = mode;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF174C3C) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 19,
                color: isSelected ? Colors.white : Colors.black54,
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.black54,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(int resultCount) {
    return Row(
      children: [
        const Expanded(
          child: Text(
            'عقارات تناسبك',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: Color(0xFF20302A),
            ),
          ),
        ),
        Text(
          '$resultCount عقار',
          style: const TextStyle(fontSize: 13, color: Colors.black54),
        ),
      ],
    );
  }
}

/// Shared empty result for unmatched text, governorate or rent/sale filters.
class AvailablePropertiesEmptyState extends StatelessWidget {
  const AvailablePropertiesEmptyState({super.key});

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(20, 22, 20, 32),
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0xFF174C3C), width: 1.5),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.search_off_rounded,
          size: 48,
          color: Color(0xFF174C3C),
        ),
        const SizedBox(height: 16),
        Semantics(
          header: true,
          liveRegion: true,
          child: const Text(
            'لا يوجد عقارات متاحة',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: Color(0xFF174C3C),
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'جرّب تغيير البحث أو المنطقة أو نوع العرض',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 15, color: Color(0xFF20302A)),
        ),
      ],
    ),
  );
}

// ============================================================
// : screens/settings_screen.dart
// :   
// : Screen Layer     
//
//      
//   1.     (/)  LocaleProvider.
//   2.     (//) /    ThemeProvider.
//   3.     (   NotificationSettingsDialog).
//   4.      .
//
//    :
//    CustomScrollView   (Cards)       .
// ============================================================
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/theme_provider.dart';
import '../providers/locale_provider.dart';
import '../l10n/app_localizations.dart';
import '../widgets/notification_settings_dialog.dart';
import 'privacy_policy_screen.dart';
import '../widgets/custom_back_button.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    final localeProvider = Provider.of<LocaleProvider>(context);
    final l10n = AppLocalizations.of(context)!;
    const kPrimaryColor = Color(0xFF1E6F5C);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F0F0F) : const Color(0xFFF4F6F8),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 120.0,
            floating: false,
            pinned: true,
            leading: const CustomBackButton(color: Colors.white),
            backgroundColor: kPrimaryColor,
            elevation: 0,
            iconTheme: const IconThemeData(color: Colors.white),
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.only(left: 20, right: 20, bottom: 16),
              centerTitle: true,
              title: Text(
                l10n.settings,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontFamily: 'Tajawal',
                ),
              ),
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFF1E6F5C), Color(0xFF29A073)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle(l10n.language),
                  _buildSettingsCard(
                    isDark,
                    [
                      _buildSettingsTile(
                        icon: Icons.language_rounded,
                        title: l10n.language,
                        subtitle: localeProvider.locale.languageCode == 'ar' ? "العربية" : "English",
                        onTap: () => _showLanguageSheet(context, localeProvider, l10n),
                        isDark: isDark,
                      ),
                    ],
                  ),
                  const SizedBox(height: 25),

                  _buildSectionTitle(l10n.appearance),
                  _buildSettingsCard(
                    isDark,
                    [
                      // ===== اختيار الثيم (3 خيارات) =====
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: kPrimaryColor.withOpacity(0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    themeProvider.themeMode == ThemeMode.dark
                                        ? Icons.dark_mode_rounded
                                        : themeProvider.themeMode == ThemeMode.light
                                            ? Icons.light_mode_rounded
                                            : Icons.brightness_auto_rounded,
                                    color: kPrimaryColor,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(l10n.darkMode,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 15,
                                            fontFamily: 'Tajawal')),
                                    Text(
                                      themeProvider.themeMode == ThemeMode.system
                                          ? 'تلقائي حسب الجهاز'
                                          : themeProvider.themeMode == ThemeMode.dark
                                              ? l10n.enabled
                                              : l10n.disabled,
                                      style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[500],
                                          fontFamily: 'Tajawal'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            // أزرار الاختيار الثلاثة
                            Row(
                              children: [
                                _buildThemeButton(
                                  context: context,
                                  label: 'تلقائي',
                                  icon: Icons.brightness_auto_rounded,
                                  selected: themeProvider.themeMode == ThemeMode.system,
                                  onTap: () => themeProvider.setThemeMode(ThemeMode.system),
                                  kPrimaryColor: kPrimaryColor,
                                  isDark: isDark,
                                ),
                                const SizedBox(width: 8),
                                _buildThemeButton(
                                  context: context,
                                  label: 'اتح',
                                  icon: Icons.light_mode_rounded,
                                  selected: themeProvider.themeMode == ThemeMode.light,
                                  onTap: () => themeProvider.setThemeMode(ThemeMode.light),
                                  kPrimaryColor: kPrimaryColor,
                                  isDark: isDark,
                                ),
                                const SizedBox(width: 8),
                                _buildThemeButton(
                                  context: context,
                                  label: 'داكن',
                                  icon: Icons.dark_mode_rounded,
                                  selected: themeProvider.themeMode == ThemeMode.dark,
                                  onTap: () => themeProvider.setThemeMode(ThemeMode.dark),
                                  kPrimaryColor: kPrimaryColor,
                                  isDark: isDark,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      _buildDivider(isDark),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('حجم الخط', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, fontFamily: 'Tajawal')),
                            const SizedBox(height: 15),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: kPrimaryColor.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'معاينة: هذا النص يتغير بتغيير الحجم ',
                                style: TextStyle(fontFamily: 'Tajawal'),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            const SizedBox(height: 15),
                            Row(
                              children: [
                                const Icon(Icons.text_fields, size: 16, color: Colors.grey),
                                Expanded(
                                  child: SliderTheme(
                                    data: SliderTheme.of(context).copyWith(
                                      activeTrackColor: kPrimaryColor,
                                      inactiveTrackColor: kPrimaryColor.withOpacity(0.2),
                                      thumbColor: kPrimaryColor,
                                      overlayColor: kPrimaryColor.withOpacity(0.1),
                                      trackHeight: 4,
                                    ),
                                    child: Slider(
                                      value: themeProvider.fontScale,
                                      min: 0.8,
                                      max: 1.4,
                                      divisions: 6,
                                      onChanged: (v) => themeProvider.setFontScale(v),
                                    ),
                                  ),
                                ),
                                const Icon(Icons.text_fields, size: 24, color: Colors.grey),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 25),

                  _buildSectionTitle(l10n.notifications),
                  _buildSettingsCard(
                    isDark,
                    [
                      _buildSettingsTile(
                        icon: Icons.notifications_active_rounded,
                        title: 'إعدادات الإشعارات والتذكير',
                        subtitle: 'التحكم ي مواعيد تنبيهاتك الصحية',
                        onTap: () => NotificationSettingsDialog.show(context),
                        isDark: isDark,
                      ),
                    ],
                  ),
                  const SizedBox(height: 25),

                  _buildSectionTitle(l10n.aboutApp),
                  _buildSettingsCard(
                    isDark,
                    [
                      _buildSettingsTile(
                        icon: Icons.info_outline_rounded,
                        title: l10n.appVersion,
                        subtitle: "1.0.0+1",
                        showArrow: false,
                        isDark: isDark,
                      ),
                      _buildDivider(isDark),
                      _buildSettingsTile(
                        icon: Icons.shield_outlined,
                        title: l10n.privacyPolicy,
                        subtitle: 'شروط الاستخدام وسياسة حماية البيانات',
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen())),
                        isDark: isDark,
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 10, right: 10),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.grey,
          letterSpacing: 0.5,
          fontFamily: 'Tajawal',
        ),
      ),
    );
  }

  Widget _buildSettingsCard(bool isDark, List<Widget> children) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildDivider(bool isDark) {
    return Divider(
      height: 1,
      thickness: 1,
      indent: 60,
      endIndent: 20,
      color: isDark ? Colors.white10 : Colors.grey[100],
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    String? subtitle,
    VoidCallback? onTap,
    bool showArrow = true,
    required bool isDark,
  }) {
    const kPrimaryColor = Color(0xFF1E6F5C);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: kPrimaryColor.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: kPrimaryColor, size: 22),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, fontFamily: 'Tajawal')),
      subtitle: subtitle != null ? Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey[500], fontFamily: 'Tajawal')) : null,
      trailing: showArrow ? Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey[400]) : null,
      onTap: onTap,
    );
  }

  Widget _buildSwitchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
    required bool isDark,
  }) {
    const kPrimaryColor = Color(0xFF1E6F5C);
    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      secondary: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: kPrimaryColor.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: kPrimaryColor, size: 22),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, fontFamily: 'Tajawal')),
      subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: Colors.grey[500], fontFamily: 'Tajawal')),
      value: value,
      activeColor: kPrimaryColor,
      onChanged: onChanged,
    );
  }

  void _showLanguageSheet(BuildContext context, LocaleProvider localeProvider, AppLocalizations l10n) {
    const kPrimaryColor = Color(0xFF1E6F5C);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(25),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E1E) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 5, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 20),
              Text(l10n.language, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, fontFamily: 'Tajawal')),
              const SizedBox(height: 25),
              _buildLangOption(
                context,
                title: l10n.arabic,
                isSelected: localeProvider.locale.languageCode == 'ar',
                onTap: () {
                  localeProvider.setLocale(const Locale('ar'));
                  Navigator.pop(context);
                },
                kPrimaryColor: kPrimaryColor,
              ),
              const SizedBox(height: 15),
              _buildLangOption(
                context,
                title: l10n.english,
                isSelected: localeProvider.locale.languageCode == 'en',
                onTap: () {
                  localeProvider.setLocale(const Locale('en'));
                  Navigator.pop(context);
                },
                kPrimaryColor: kPrimaryColor,
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLangOption(BuildContext context, {required String title, required bool isSelected, required VoidCallback onTap, required Color kPrimaryColor}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        decoration: BoxDecoration(
          color: isSelected ? kPrimaryColor.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: isSelected ? kPrimaryColor : Colors.grey.withOpacity(0.3), width: 1.5),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: TextStyle(fontSize: 16, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, color: isSelected ? kPrimaryColor : null, fontFamily: 'Tajawal')),
            if (isSelected) Icon(Icons.check_circle_rounded, color: kPrimaryColor),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeButton({
    required BuildContext context,
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
    required Color kPrimaryColor,
    required bool isDark,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? kPrimaryColor
                : (isDark ? const Color(0xFF2A2A2A) : Colors.grey[100]),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? kPrimaryColor : Colors.transparent,
              width: 1.5,
            ),
            boxShadow: selected
                ? [BoxShadow(color: kPrimaryColor.withOpacity(0.35), blurRadius: 8, offset: const Offset(0, 3))]
                : [],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: selected ? Colors.white : Colors.grey, size: 20),
              const SizedBox(height: 5),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Tajawal',
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                  color: selected ? Colors.white : Colors.grey,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

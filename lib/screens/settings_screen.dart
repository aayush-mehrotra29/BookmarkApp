import 'package:bookmark/main.dart';
import 'package:bookmark/services/authentication_service.dart';
import 'package:bookmark/services/calendar_service.dart';
import 'package:bookmark/theme/color_scheme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _selectedSection = 0;

  static const _sections = [
    _SectionDef(
      icon: HugeIcons.strokeRoundedUser,
      label: 'My account',
      category: 'Account',
    ),
    _SectionDef(
      icon: HugeIcons.strokeRoundedPaintBoard,
      label: 'Appearance',
      category: 'Account',
    ),
    _SectionDef(
      icon: HugeIcons.strokeRoundedCalendar01,
      label: 'Calendar',
      category: 'Integrations',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? darkBorder : lightBorder;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Row(
        children: [
          // ─── Left sidebar ───
          Container(
            width: 240,
            decoration: BoxDecoration(
              border: Border(
                right: BorderSide(color: borderColor, width: 1),
              ),
            ),
            child: _buildSidebar(theme, colorScheme, isDark),
          ),
          // ─── Right content ───
          Expanded(
            child: _buildContent(theme, colorScheme, isDark),
          ),
        ],
      ),
    );
  }

  // ─── Sidebar ───

  Widget _buildSidebar(
    ThemeData theme,
    ColorScheme colorScheme,
    bool isDark,
  ) {
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName ?? 'Guest';
    final email = user?.email ?? '';

    String? currentCategory;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // User info header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (email.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    email,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurface.withAlpha(102),
                      fontSize: 12,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Nav items
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _sections.length,
              itemBuilder: (context, index) {
                final section = _sections[index];
                final isSelected = _selectedSection == index;

                // Category header
                Widget? categoryHeader;
                if (section.category != currentCategory) {
                  currentCategory = section.category;
                  categoryHeader = Padding(
                    padding: EdgeInsets.only(
                      left: 8,
                      top: index == 0 ? 0 : 20,
                      bottom: 6,
                    ),
                    child: Text(
                      section.category,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurface.withAlpha(102),
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (categoryHeader != null) categoryHeader,
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () => setState(() => _selectedSection = index),
                        borderRadius: BorderRadius.circular(6),
                        hoverColor: colorScheme.onSurface.withAlpha(13),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? (isDark ? darkSurface : lightSurface)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            children: [
                              HugeIcon(
                                icon: section.icon,
                                color: isSelected
                                    ? colorScheme.onSurface
                                    : colorScheme.onSurface.withAlpha(130),
                                size: 18,
                              ),
                              const SizedBox(width: 10),
                              Text(
                                section.label,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: isSelected
                                      ? FontWeight.w500
                                      : FontWeight.w400,
                                  color: isSelected
                                      ? colorScheme.onSurface
                                      : colorScheme.onSurface.withAlpha(180),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          // Sign out at bottom
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => AuthenticationService().signOut(context),
                borderRadius: BorderRadius.circular(6),
                hoverColor: colorScheme.onSurface.withAlpha(13),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedLogout01,
                        color: colorScheme.onSurface.withAlpha(120),
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Sign out',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurface.withAlpha(120),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Content ───

  Widget _buildContent(
    ThemeData theme,
    ColorScheme colorScheme,
    bool isDark,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 56, vertical: 40),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: switch (_selectedSection) {
          0 => _AccountSection(isDark: isDark),
          1 => _AppearanceSection(isDark: isDark),
          2 => _CalendarSection(isDark: isDark),
          _ => const SizedBox(),
        },
      ),
    );
  }
}

class _SectionDef {
  final dynamic icon;
  final String label;
  final String category;

  const _SectionDef({
    required this.icon,
    required this.label,
    required this.category,
  });
}

// ─── Account Section ───

class _AccountSection extends StatelessWidget {
  final bool isDark;
  const _AccountSection({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final user = FirebaseAuth.instance.currentUser;
    final uid = user?.uid;

    return uid == null
        ? const Center(child: CircularProgressIndicator())
        : FutureBuilder<DocumentSnapshot>(
            future: FirebaseFirestore.instance
                .collection('users')
                .doc(uid)
                .get(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final data = snapshot.data!.data() as Map<String, dynamic>?;
              final email = data?['email'] ?? user?.email ?? 'No email';
              final name = user?.displayName ?? 'No username set';

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionTitle('My account', theme),
                  const SizedBox(height: 32),
                  _settingsRow(
                    context,
                    label: 'Display name',
                    description: 'Your name as shown across the app.',
                    trailing: Text(
                      name,
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                  _divider(isDark),
                  _settingsRow(
                    context,
                    label: 'Email',
                    description: 'The email linked to your account.',
                    trailing: Text(
                      email,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurface.withAlpha(180),
                      ),
                    ),
                  ),
                  _divider(isDark),
                  _settingsRow(
                    context,
                    label: 'Password',
                    description: 'Reset your account password via email.',
                    trailing: InkWell(
                      onTap: () {
                        if (user != null && !user.isAnonymous && email.isNotEmpty) {
                          AuthenticationService()
                              .sendPasswordResetEmail(email, context);
                        }
                      },
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: isDark ? darkBorder : lightBorder,
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Reset password',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                  _divider(isDark),
                  _settingsRow(
                    context,
                    label: 'Delete account',
                    description:
                        'Permanently delete your account and all data.',
                    trailing: InkWell(
                      onTap: () => _showDeleteConfirmation(context),
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: colorScheme.error.withAlpha(80),
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Delete account',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.error,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final colorScheme = theme.colorScheme;
        return AlertDialog(
          title: Text(
            'Delete account?',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          content: Text(
            'This will permanently delete your account and all associated data. This action cannot be undone.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurface.withAlpha(153),
              height: 1.5,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                'Cancel',
                style: theme.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                AuthenticationService().deleteAccount();
              },
              child: Text(
                'Delete',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.error,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// ─── Appearance Section ───

class _AppearanceSection extends StatelessWidget {
  final bool isDark;
  const _AppearanceSection({required this.isDark});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final themeProvider = ThemeProviderInherited.maybeOf(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Appearance', theme),
        const SizedBox(height: 32),
        _settingsRow(
          context,
          label: 'Theme',
          description: 'Choose between light and dark mode.',
          trailing: Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: isDark ? darkSurface : lightSurface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isDark ? darkBorder : lightBorder,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _themeChip(
                  label: 'Light',
                  icon: HugeIcons.strokeRoundedSun03,
                  isSelected: !isDark,
                  onTap: () => themeProvider?.setThemeMode(ThemeMode.light),
                  theme: theme,
                  colorScheme: colorScheme,
                ),
                _themeChip(
                  label: 'Dark',
                  icon: HugeIcons.strokeRoundedMoon02,
                  isSelected: isDark,
                  onTap: () => themeProvider?.setThemeMode(ThemeMode.dark),
                  theme: theme,
                  colorScheme: colorScheme,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _themeChip({
    required String label,
    required dynamic icon,
    required bool isSelected,
    required VoidCallback onTap,
    required ThemeData theme,
    required ColorScheme colorScheme,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? darkSurfaceElevated : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withAlpha(isDark ? 40 : 12),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  )
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            HugeIcon(
              icon: icon,
              size: 16,
              color: isSelected
                  ? colorScheme.onSurface
                  : colorScheme.onSurface.withAlpha(120),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
                color: isSelected
                    ? colorScheme.onSurface
                    : colorScheme.onSurface.withAlpha(120),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Calendar Section ───

class _CalendarSection extends StatefulWidget {
  final bool isDark;
  const _CalendarSection({required this.isDark});

  @override
  State<_CalendarSection> createState() => _CalendarSectionState();
}

class _CalendarSectionState extends State<_CalendarSection> {
  final CalendarService _service = CalendarService();
  final TextEditingController _urlController = TextEditingController();
  bool _isLoading = false;
  bool _isSaved = false;
  String? _statusMessage;
  bool _isError = false;

  @override
  void initState() {
    super.initState();
    _loadUrl();
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _loadUrl() async {
    final url = await _service.getSavedUrl();
    if (url != null && url.isNotEmpty && mounted) {
      setState(() {
        _urlController.text = url;
        _isSaved = true;
      });
    }
  }

  Future<void> _saveUrl() async {
    final url = _urlController.text.trim();
    if (url.isEmpty) return;

    setState(() {
      _isLoading = true;
      _statusMessage = null;
    });

    try {
      await _service.fetchEvents(url);
      await _service.saveUrl(url);
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isSaved = true;
          _statusMessage = 'Calendar connected successfully.';
          _isError = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _statusMessage = e.toString();
          _isError = true;
        });
      }
    }
  }

  Future<void> _removeUrl() async {
    await _service.clearUrl();
    if (mounted) {
      setState(() {
        _urlController.clear();
        _isSaved = false;
        _statusMessage = 'Calendar disconnected.';
        _isError = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = widget.isDark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Calendar', theme),
        const SizedBox(height: 32),
        // Calendar feed URL
        _settingsRow(
          context,
          label: 'Calendar feed',
          description:
              'Connect your Schoology calendar by pasting a webcal:// or https:// iCal URL. This syncs your assignments and due dates.',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isSaved)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HugeIcon(
                      icon: HugeIcons.strokeRoundedCheckmarkCircle02,
                      color: const Color(0xFF4CAF50),
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Connected',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF4CAF50),
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                      ),
                    ),
                  ],
                )
              else
                Text(
                  'Not connected',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurface.withAlpha(102),
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ),
        // URL input
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isDark ? darkBorder : lightBorder,
            ),
            color: isDark ? darkSurface : lightSurface,
          ),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: HugeIcon(
                  icon: HugeIcons.strokeRoundedLink01,
                  color: colorScheme.onSurface.withAlpha(80),
                  size: 16,
                ),
              ),
              Expanded(
                child: TextField(
                  controller: _urlController,
                  enabled: !_isLoading,
                  style: theme.textTheme.bodySmall,
                  decoration: InputDecoration(
                    hintText: 'Paste calendar URL...',
                    hintStyle: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurface.withAlpha(80),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                    border: InputBorder.none,
                  ),
                  onSubmitted: (_) => _saveUrl(),
                ),
              ),
              if (_isSaved)
                InkWell(
                  onTap: _isLoading ? null : _removeUrl,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    child: Text(
                      'Disconnect',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.error,
                        fontWeight: FontWeight.w500,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              InkWell(
                onTap: _isLoading ? null : _saveUrl,
                borderRadius: const BorderRadius.only(
                  topRight: Radius.circular(7),
                  bottomRight: Radius.circular(7),
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      left: BorderSide(
                        color: isDark ? darkBorder : lightBorder,
                      ),
                    ),
                  ),
                  child: _isLoading
                      ? SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colorScheme.primary,
                          ),
                        )
                      : Text(
                          _isSaved ? 'Update' : 'Connect',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
        if (_statusMessage != null) ...[
          const SizedBox(height: 8),
          Text(
            _statusMessage!,
            style: theme.textTheme.bodySmall?.copyWith(
              color: _isError ? colorScheme.error : const Color(0xFF4CAF50),
              fontSize: 12,
            ),
          ),
        ],
      ],
    );
  }
}

// ─── Shared helpers ───

Widget _sectionTitle(String title, ThemeData theme) {
  return Text(
    title,
    style: theme.textTheme.headlineMedium?.copyWith(
      fontWeight: FontWeight.w600,
      letterSpacing: -0.5,
    ),
  );
}

Widget _settingsRow(
  BuildContext context, {
  required String label,
  required String description,
  required Widget trailing,
}) {
  final theme = Theme.of(context);
  final colorScheme = theme.colorScheme;

  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurface.withAlpha(102),
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 24),
        trailing,
      ],
    ),
  );
}

Widget _divider(bool isDark) {
  return Divider(
    height: 1,
    color: isDark ? darkBorder : lightBorder,
  );
}

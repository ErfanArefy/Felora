import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' as flutter_widgets;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'services/market_service.dart';
import 'widgets/price_chart.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FeloraApp());
}

class FeloraApp extends StatefulWidget {
  const FeloraApp({super.key});

  @override
  State<FeloraApp> createState() => _FeloraAppState();
}

class _FeloraAppState extends State<FeloraApp> {
  bool isDark = true;
  bool isEnglish = false;
  bool preferencesLoaded = false;

  @override
  void initState() {
    super.initState();
    loadPreferences();
  }

  Future<void> loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      isDark = prefs.getBool('isDark') ?? true;
      isEnglish = prefs.getBool('isEnglish') ?? false;
    });
  }

  Future<void> updateTheme(bool value) async {
    setState(() => isDark = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDark', value);
  }

  Future<void> updateLanguage(bool value) async {
    setState(() => isEnglish = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isEnglish', value);
  }

  @override
  Widget build(BuildContext context) {
    final darkTheme = ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: const Color(0xFF0B0E17),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFFFC857),
        brightness: Brightness.dark,
      ),
      useMaterial3: true,
      fontFamily: 'Roboto',
    );

    final lightTheme = ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF4F6FA),
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFB8860B),
        brightness: Brightness.light,
      ),
      useMaterial3: true,
      fontFamily: 'Roboto',
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Felora',
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      home: preferencesLoaded
          ? HomePage(
        isDark: isDark,
        isEnglish: isEnglish,
        onThemeChanged: updateTheme,
        onLanguageChanged: updateLanguage,
      )
          : FeloraStartupScreen(
        isEnglish: isEnglish,
        onFinished: () {
          if (mounted) setState(() => preferencesLoaded = true);
        },
      ),
    );
  }
}

class FeloraStartupScreen extends StatefulWidget {
  final bool isEnglish;
  final VoidCallback onFinished;

  const FeloraStartupScreen({
    super.key,
    required this.isEnglish,
    required this.onFinished,
  });

  @override
  State<FeloraStartupScreen> createState() => _FeloraStartupScreenState();
}

class _FeloraStartupScreenState extends State<FeloraStartupScreen> {
  Timer? typingTimer;
  String displayedText = '';
  bool finishedTyping = false;

  String get slogan => widget.isEnglish
      ? 'Stay Ahead of Every Market Move with Felora'
      : 'با فلورا، هر لحظه در جریان قیمت‌ها باش';

  @override
  void initState() {
    super.initState();
    startTyping();
  }

  @override
  void didUpdateWidget(covariant FeloraStartupScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isEnglish != widget.isEnglish) {
      startTyping();
    }
  }

  void startTyping() {
    typingTimer?.cancel();
    displayedText = '';
    finishedTyping = false;
    var index = 0;
    typingTimer = Timer.periodic(const Duration(milliseconds: 65), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (index < slogan.length) {
        setState(() {
          displayedText = slogan.substring(0, index + 1);
        });
        index++;
      } else {
        timer.cancel();
        setState(() => finishedTyping = true);
        Future.delayed(const Duration(milliseconds: 900), () {
          if (mounted) widget.onFinished();
        });
      }
    });
  }

  @override
  void dispose() {
    typingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF010E1E),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 26),
              child: Column(
                children: [
                  Expanded(
                    flex: 5,
                    child: Center(
                      child: Image.asset(
                        'assets/app_icon.png',
                        width: constraints.maxWidth * 0.58,
                        height: constraints.maxWidth * 0.58,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                        const Icon(
                          Icons.show_chart_rounded,
                          size: 120,
                          color: Color(0xFFFFC857),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Felora',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 30,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 18),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          child: Text(
                            displayedText,
                            key: ValueKey(
                                '${widget.isEnglish}_$displayedText'),
                            textAlign: TextAlign.center,
                            textDirection: widget.isEnglish
                                ? flutter_widgets.TextDirection.ltr
                                : flutter_widgets.TextDirection.rtl,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              height: 1.8,
                            ),
                          ),
                        ),
                        const SizedBox(height: 28),
                        AnimatedOpacity(
                          opacity: finishedTyping ? 0 : 1,
                          duration: const Duration(milliseconds: 250),
                          child: const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Color(0xFFFFC857),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class MarketAsset {
  final String id;
  final String nameFa;
  final String nameEn;
  final String subtitleFa;
  final String subtitleEn;
  final String symbol;
  final IconData icon;
  final Color color;
  final Color secondaryColor;

  const MarketAsset({
    required this.id,
    required this.nameFa,
    required this.nameEn,
    required this.subtitleFa,
    required this.subtitleEn,
    required this.symbol,
    required this.icon,
    required this.color,
    required this.secondaryColor,
  });

  String name(bool en) => en ? nameEn : nameFa;
  String subtitle(bool en) => en ? subtitleEn : subtitleFa;
}

const List<MarketAsset> marketAssets = [
  MarketAsset(
    id: 'gold-18k',
    nameFa: 'طلای ۱۸ عیار',
    nameEn: '18K Gold',
    subtitleFa: 'بازار طلا',
    subtitleEn: 'Gold Market',
    symbol: 'GOLD',
    icon: Icons.workspace_premium_rounded,
    color: Color(0xFFFFC857),
    secondaryColor: Color(0xFF9C6918),
  ),
  MarketAsset(
    id: 'usd',
    nameFa: 'دلار آمریکا',
    nameEn: 'US Dollar',
    subtitleFa: 'بازار ارز',
    subtitleEn: 'Currency Market',
    symbol: 'USD',
    icon: Icons.attach_money_rounded,
    color: Color(0xFF35D69A),
    secondaryColor: Color(0xFF087A58),
  ),
  MarketAsset(
    id: 'btc',
    nameFa: 'بیت‌کوین',
    nameEn: 'Bitcoin',
    subtitleFa: 'بازار رمزارز',
    subtitleEn: 'Cryptocurrency',
    symbol: 'BTC',
    icon: Icons.currency_bitcoin_rounded,
    color: Color(0xFFFFA43A),
    secondaryColor: Color(0xFFB85C12),
  ),
  MarketAsset(
    id: 'usdt',
    nameFa: 'تتر',
    nameEn: 'Tether',
    subtitleFa: 'استیبل‌کوین',
    subtitleEn: 'Stablecoin',
    symbol: 'USDT',
    icon: Icons.currency_exchange_rounded,
    color: Color(0xFF31C9A0),
    secondaryColor: Color(0xFF087E69),
  ),
];

class HomePage extends StatefulWidget {
  final bool isDark;
  final bool isEnglish;
  final ValueChanged<bool> onThemeChanged;
  final ValueChanged<bool> onLanguageChanged;

  const HomePage({
    super.key,
    required this.isDark,
    required this.isEnglish,
    required this.onThemeChanged,
    required this.onLanguageChanged,
  });

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selectedIndex = 0;
  int requestId = 0;
  Map<String, dynamic>? currentItem;
  bool isLoading = true;
  bool hasError = false;
  bool isRequesting = false;
  Timer? refreshTimer;

  MarketAsset get selectedAsset => marketAssets[selectedIndex];
  bool get en => widget.isEnglish;
  String tr(String fa, String english) => en ? english : fa;

  @override
  void initState() {
    super.initState();
    loadPrice(showLoading: true);
    refreshTimer = Timer.periodic(
      const Duration(minutes: 10),
          (_) => loadPrice(),
    );
  }

  @override
  void dispose() {
    refreshTimer?.cancel();
    requestId++;
    super.dispose();
  }

  Future<void> loadPrice({bool showLoading = false}) async {
    if (isRequesting) return;
    final id = ++requestId;
    final assetId = selectedAsset.id;

    setState(() {
      isRequesting = true;
      if (showLoading || currentItem == null) {
        isLoading = true;
      }
    });

    try {
      if (currentItem == null) {
        final cached = await MarketService.getCachedPrice(assetId);
        if (!mounted || id != requestId || selectedAsset.id != assetId) {
          return;
        }
        if (cached != null) {
          setState(() {
            currentItem = cached;
            hasError = false;
            isLoading = false;
          });
        }
      }

      final result = await MarketService.getLatestPrice(assetId);
      if (!mounted || id != requestId || selectedAsset.id != assetId) {
        return;
      }

      unawaited(MarketService.saveCachedPrice(assetId, result));
      setState(() {
        currentItem = result;
        hasError = false;
        isLoading = false;
      });
    } catch (error, stackTrace) {
      debugPrint('FELORA_NETWORK_ERROR: $error');
      debugPrint('FELORA_STACK_TRACE: $stackTrace');

      if (!mounted || id != requestId || selectedAsset.id != assetId) {
        return;
      }

      if (currentItem == null) {
        final cached = await MarketService.getCachedPrice(assetId);
        if (!mounted || id != requestId || selectedAsset.id != assetId) {
          return;
        }
        if (cached != null) {
          setState(() => currentItem = cached);
        }
      } else {
        currentItem = {...currentItem!, 'stale': true};
      }

      setState(() {
        hasError = true;
        isLoading = false;
      });
    } finally {
      if (mounted && id == requestId) {
        setState(() => isRequesting = false);
      }
    }
  }

  void changeAsset(int index) {
    if (index == selectedIndex) return;
    requestId++;
    setState(() {
      selectedIndex = index;
      currentItem = null;
      isLoading = true;
      hasError = false;
      isRequesting = false;
    });
    loadPrice(showLoading: true);
  }

  void showSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, sheetSetState) {
            final dark = widget.isDark;
            final english = widget.isEnglish;
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 30),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 5,
                        decoration: BoxDecoration(
                          color: Theme.of(context).dividerColor,
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 25),
                    Text(
                      tr('تنظیمات برنامه', 'App Settings'),
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 25),
                    Text(
                      tr('ظاهر برنامه', 'Appearance'),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _settingOption(
                            context,
                            title: tr('روشن', 'Light'),
                            icon: Icons.light_mode_rounded,
                            selected: !dark,
                            onTap: () {
                              widget.onThemeChanged(false);
                              sheetSetState(() {});
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _settingOption(
                            context,
                            title: tr('تاریک', 'Dark'),
                            icon: Icons.dark_mode_rounded,
                            selected: dark,
                            onTap: () {
                              widget.onThemeChanged(true);
                              sheetSetState(() {});
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 25),
                    Text(
                      tr('زبان برنامه', 'App Language'),
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _settingOption(
                            context,
                            title: 'فارسی',
                            icon: Icons.language_rounded,
                            selected: !english,
                            onTap: () {
                              widget.onLanguageChanged(false);
                              sheetSetState(() {});
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _settingOption(
                            context,
                            title: 'English',
                            icon: Icons.language_rounded,
                            selected: english,
                            onTap: () {
                              widget.onLanguageChanged(true);
                              sheetSetState(() {});
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: Text(
                        'Felora  •  Version 1.0.0',
                        style: TextStyle(
                          color: Theme.of(context).hintColor,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _settingOption(
      BuildContext context, {
        required String title,
        required IconData icon,
        required bool selected,
        required VoidCallback onTap,
      }) {
    final color = selected
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).hintColor;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.12)
              : Theme.of(context).scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? color : Theme.of(context).dividerColor,
          ),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 25),
            const SizedBox(height: 8),
            Text(
              title,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void showAbout() {
    final color = selectedAsset.color;
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.85,
            ),
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 30),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 42,
                      height: 5,
                      decoration: BoxDecoration(
                        color: Theme.of(context).dividerColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(height: 25),
                    Icon(Icons.show_chart_rounded, size: 55, color: color),
                    const SizedBox(height: 15),
                    const Text(
                      'Felora',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      tr(
                        'برنامه‌ای برای مشاهده قیمت طلا، ارز و رمزارزها',
                        'An app for gold, currency and cryptocurrency prices',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Theme.of(context).hintColor),
                    ),
                    const SizedBox(height: 25),
                    _aboutItem(
                      context,
                      Icons.person_outline_rounded,
                      tr('سازنده', 'Developer'),
                      tr('عرفان عارفی', 'Erfan Arefi'),
                      color,
                    ),
                    const SizedBox(height: 12),
                    _aboutItem(
                      context,
                      Icons.email_outlined,
                      tr('راه ارتباطی', 'Contact'),
                      'earefy@gmail.com',
                      color,
                    ),
                    const SizedBox(height: 22),
                    Text(
                      tr(
                        'اطلاعات قیمت از سرویس نرخ‌آرا دریافت می‌شود.',
                        'Price information is provided by NerkhAra.',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Theme.of(context).hintColor,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _aboutItem(
      BuildContext context,
      IconData icon,
      String title,
      String value,
      Color color,
      ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: Theme.of(context).hintColor,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 5),
                SelectableText(
                  value,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          if (value.contains('@'))
            IconButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: value));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(tr('ایمیل کپی شد', 'Email copied')),
                  ),
                );
              },
              icon: Icon(Icons.copy_rounded, color: color),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final asset = selectedAsset;
    return Directionality(
      textDirection: en
          ? flutter_widgets.TextDirection.ltr
          : flutter_widgets.TextDirection.rtl,
      child: Scaffold(
        body: AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                asset.secondaryColor.withValues(alpha: 0.18),
                Theme.of(context).scaffoldBackgroundColor,
                Theme.of(context).scaffoldBackgroundColor,
              ],
              stops: const [0, 0.48, 1],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                _buildHeader(asset),
                Expanded(child: _buildContent(asset)),
                _buildNavigation(asset),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(MarketAsset asset) {
    if (isLoading && currentItem == null) {
      return Center(
        child: CircularProgressIndicator(color: asset.color),
      );
    }

    if (currentItem == null) {
      return _buildError(asset);
    }

    return MarketPage(
      key: ValueKey('${asset.id}_$en'),
      item: currentItem!,
      asset: asset,
      isEnglish: en,
      onRefresh: () => loadPrice(),
      refreshFailed: hasError,
    );
  }

  Widget _buildHeader(MarketAsset asset) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 15, 22, 12),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: asset.color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: asset.color.withValues(alpha: 0.35),
              ),
            ),
            child: Icon(
              Icons.show_chart_rounded,
              color: asset.color,
              size: 27,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Felora',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  tr('بازار همیشه همراه تو', 'Markets at your fingertips'),
                  style: TextStyle(
                    color: Theme.of(context).hintColor,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: showSettings,
            style: IconButton.styleFrom(
              backgroundColor: asset.color.withValues(alpha: 0.12),
              foregroundColor: asset.color,
            ),
            icon: const Icon(Icons.settings_rounded),
            tooltip: tr('تنظیمات', 'Settings'),
          ),
          IconButton(
            onPressed: showAbout,
            icon: const Icon(Icons.info_outline_rounded),
            tooltip: tr('درباره برنامه', 'About'),
          ),
          IconButton(
            onPressed: () => loadPrice(),
            style: IconButton.styleFrom(
              backgroundColor: Theme.of(context).cardColor,
              foregroundColor: asset.color,
            ),
            icon: const Icon(Icons.refresh_rounded),
            tooltip: tr('به‌روزرسانی قیمت', 'Refresh prices'),
          ),
        ],
      ),
    );
  }

  Widget _buildError(MarketAsset asset) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 60, color: asset.color),
            const SizedBox(height: 18),
            Text(
              tr('ارتباط با بازار برقرار نشد', 'Could not connect to market'),
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              tr(
                'اتصال اینترنت خود را بررسی کنید.',
                'Please check your internet connection.',
              ),
              style: TextStyle(
                color: Theme.of(context).hintColor,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 22),
            ElevatedButton.icon(
              onPressed: () => loadPrice(showLoading: true),
              style: ElevatedButton.styleFrom(
                backgroundColor: asset.color,
                foregroundColor: Colors.black,
              ),
              icon: const Icon(Icons.refresh),
              label: Text(tr('تلاش مجدد', 'Try again')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavigation(MarketAsset asset) {
    return Container(
      margin: const EdgeInsets.fromLTRB(15, 8, 15, 12),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(marketAssets.length, (index) {
          final item = marketAssets[index];
          final selected = selectedIndex == index;
          return GestureDetector(
            onTap: () => changeAsset(index),
            behavior: HitTestBehavior.opaque,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              padding: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 9,
              ),
              decoration: BoxDecoration(
                color: selected
                    ? item.color.withValues(alpha: 0.15)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    item.icon,
                    size: 24,
                    color: selected ? item.color : Theme.of(context).hintColor,
                  ),
                  const SizedBox(height: 5),
                  Text(
                    item.symbol,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color:
                      selected ? item.color : Theme.of(context).hintColor,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class MarketPage extends StatelessWidget {
  final Map<String, dynamic> item;
  final MarketAsset asset;
  final VoidCallback onRefresh;
  final bool refreshFailed;
  final bool isEnglish;

  const MarketPage({
    super.key,
    required this.item,
    required this.asset,
    required this.onRefresh,
    required this.isEnglish,
    this.refreshFailed = false,
  });

  String tr(String fa, String en) => isEnglish ? en : fa;

  String formatPrice(dynamic value) {
    if (value is! num) return '---';
    return NumberFormat('#,##0.##', 'en_US').format(value);
  }

  String formatDate(dynamic value) {
    if (value == null) return tr('نامشخص', 'Unknown');
    final date = DateTime.tryParse(value.toString());
    if (date == null) return tr('نامشخص', 'Unknown');
    final local = date.toLocal();
    if (isEnglish) {
      return '${local.year}/${_two(local.month)}/${_two(local.day)} - ${_two(local.hour)}:${_two(local.minute)}';
    }
    final jalali = Jalali.fromDateTime(local);
    return '${jalali.year}/${_two(jalali.month)}/${_two(jalali.day)} - ${_two(local.hour)}:${_two(local.minute)}';
  }

  String _two(int value) => value.toString().padLeft(2, '0');

  @override
  Widget build(BuildContext context) {
    final price = item['price'];
    final change = (item['change_pct'] as num?)?.toDouble() ?? 0;
    final unit = item['unit']?.toString() ?? '';
    final stale = item['stale'] == true;
    final changeColor = change >= 0
        ? const Color(0xFF35D69A)
        : const Color(0xFFFF5D70);
    final displayUnit = unit == 'IRT' ? tr('تومان', 'Toman') : unit;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 25),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildTitle(context),
          const SizedBox(height: 20),
          _buildPriceCard(context, price, displayUnit, change, changeColor),
          if (refreshFailed) ...[
            const SizedBox(height: 10),
            Text(
              tr(
                'به‌روزرسانی ناموفق بود؛ آخرین اطلاعات دریافت‌شده نمایش داده می‌شود.',
                'Refresh failed; showing the last received data.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFFFFC857),
                fontSize: 11,
              ),
            ),
          ],
          const SizedBox(height: 20),
          _buildSectionTitle(context, tr('اطلاعات بازار', 'Market Information')),
          const SizedBox(height: 12),
          _buildInfoGrid(context, stale, item['updated_utc']),
          const SizedBox(height: 28),
          _buildChartTitle(context),
          const SizedBox(height: 15),
          Container(
            padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
              ),
            ),
            child: PriceChart(
              key: ValueKey('${asset.id}_$isEnglish'),
              asset: asset.id,
              accent: asset.color,
              isEnglish: isEnglish,
            ),
          ),
          const SizedBox(height: 25),
          Center(
            child: Text(
              tr(
                'اطلاعات قیمت از منبع نرخ‌آرا',
                'Price data provided by NerkhAra',
              ),
              style: TextStyle(
                color: Theme.of(context).hintColor,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTitle(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 53,
          height: 53,
          decoration: BoxDecoration(
            color: asset.color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(asset.icon, color: asset.color, size: 30),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                asset.name(isEnglish),
                style: const TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                asset.subtitle(isEnglish),
                style: TextStyle(
                  color: Theme.of(context).hintColor,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: asset.color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            asset.symbol,
            style: TextStyle(
              color: asset.color,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPriceCard(
      BuildContext context,
      dynamic price,
      String unit,
      double change,
      Color changeColor,
      ) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            asset.secondaryColor.withValues(alpha: 0.85),
            asset.color.withValues(alpha: 0.24),
            Theme.of(context).cardColor,
          ],
        ),
        border: Border.all(color: asset.color.withValues(alpha: 0.4)),
        boxShadow: [
          BoxShadow(
            color: asset.color.withValues(alpha: 0.12),
            blurRadius: 25,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                color: Colors.white70,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                tr('قیمت فعلی', 'Current Price'),
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            formatPrice(price),
            style: const TextStyle(
              fontSize: 35,
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            unit,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 25),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: changeColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Row(
                  children: [
                    Icon(
                      change >= 0
                          ? Icons.trending_up_rounded
                          : Icons.trending_down_rounded,
                      color: changeColor,
                      size: 18,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${change >= 0 ? '+' : ''}${change.toStringAsFixed(2)}%',
                      style: TextStyle(
                        color: changeColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tr('تغییرات بازار', 'Market Change'),
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 12,
                  ),
                ),
              ),
              IconButton(
                onPressed: onRefresh,
                icon: const Icon(Icons.refresh_rounded),
                color: Colors.white,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
    );
  }

  Widget _buildInfoGrid(BuildContext context, bool stale, dynamic updatedAt) {
    return Row(
      children: [
        Expanded(
          child: _infoCard(
            context,
            icon: Icons.access_time_rounded,
            title: tr('آخرین به‌روزرسانی', 'Last Updated'),
            value: formatDate(updatedAt),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _infoCard(
            context,
            icon: stale
                ? Icons.warning_amber_rounded
                : Icons.verified_rounded,
            title: tr('وضعیت اطلاعات', 'Data Status'),
            value: stale ? tr('قدیمی', 'Stale') : tr('به‌روز', 'Updated'),
            valueColor: stale
                ? const Color(0xFFFFC857)
                : const Color(0xFF35D69A),
          ),
        ),
      ],
    );
  }

  Widget _infoCard(
      BuildContext context, {
        required IconData icon,
        required String title,
        required String value,
        Color? valueColor,
      }) {
    return Container(
      height: 112,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: asset.color, size: 20),
          const Spacer(),
          Text(
            title,
            style: TextStyle(
              color: Theme.of(context).hintColor,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: TextStyle(
                color: valueColor ?? Theme.of(context).colorScheme.onSurface,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChartTitle(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.show_chart_rounded, color: asset.color, size: 23),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            tr('روند تغییرات قیمت', 'Price History'),
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        Text(
          tr('تاریخچه', 'History'),
          style: TextStyle(color: asset.color, fontSize: 12),
        ),
      ],
    );
  }
}
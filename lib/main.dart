import 'dart:async';
import 'dart:io'; 
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' hide AppState; 

import 'core/app_colors.dart';
import 'core/app_state.dart'; 
import 'tabs/lotto_tab.dart';
import 'tabs/pb_select_tab.dart';
import 'tabs/pb_sum_tab.dart';
import 'tabs/ledger_tab.dart';
import 'tabs/qr_tab.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await AppState().init();
  } catch (e) {
    print('AppState init error: $e');
  }
  MobileAds.instance.initialize();
  runApp(const AiLottoApp());
}

class AiLottoApp extends StatelessWidget {
  const AiLottoApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AI 로또 & 파워볼 엔진 프로',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.charcoal, 
        fontFamily: 'Sans',
        textTheme: const TextTheme(bodyMedium: TextStyle(color: Colors.white)),
      ),
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (_, __, ___) => const MainScreen(),
            transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
            transitionDuration: const Duration(milliseconds: 800), 
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF141414), 
      body: SizedBox(
        width: double.infinity, height: double.infinity,
        child: Image.asset('assets/icon/lotto645_icon.png', fit: BoxFit.cover),
      ),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({Key? key}) : super(key: key);
  static MainScreenState? of(BuildContext context) => context.findAncestorStateOfType<MainScreenState>();
  @override
  State<MainScreen> createState() => MainScreenState(); 
}

class MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  final PageController _pageController = PageController();
  
  // 💡 심사용 구글 공용 테스트 ID (안전한 스토어 통과용)
  final String androidBannerId = 'ca-app-pub-3940256099942544/6300978111';
  final String iosBannerId     = 'ca-app-pub-3940256099942544/2934735716';
  final String androidRewardId = 'ca-app-pub-3940256099942544/5224354917'; 
  final String iosRewardId     = 'ca-app-pub-3940256099942544/1712485313'; 

  BannerAd? _bannerAd;
  bool _isBannerAdLoaded = false;
  RewardedAd? _rewardedAd;
  bool _isRewardedAdLoaded = false;

  final List<Widget> _tabs = [
    const LottoTab(), const PbSelectTab(), const PbSumTab(), const LedgerTab(), const QrTab(), 
  ];

  @override
  void initState() {
    super.initState();
    _initBannerAd();  
    _loadRewardedAd(); 
  }

  void _initBannerAd() {
    _bannerAd = BannerAd(
      adUnitId: Platform.isAndroid ? androidBannerId : iosBannerId,
      request: const AdRequest(),
      size: AdSize.banner,
      listener: BannerAdListener(
        onAdLoaded: (ad) => setState(() => _isBannerAdLoaded = true),
        onAdFailedToLoad: (ad, err) { ad.dispose(); _isBannerAdLoaded = false; },
      ),
    )..load();
  }

  void _loadRewardedAd() {
    RewardedAd.load(
      adUnitId: Platform.isAndroid ? androidRewardId : iosRewardId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) { _rewardedAd = ad; _isRewardedAdLoaded = true; },
        onAdFailedToLoad: (err) { _isRewardedAdLoaded = false; _rewardedAd = null; },
      ),
    );
  }

  void showRewardVideo({required VoidCallback onRewardEarned, required VoidCallback onAdFailed}) {
    if (_isRewardedAdLoaded && _rewardedAd != null) {
      _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) {
          ad.dispose(); _isRewardedAdLoaded = false; _loadRewardedAd(); 
        },
        onAdFailedToShowFullScreenContent: (ad, err) {
          ad.dispose(); _isRewardedAdLoaded = false; _loadRewardedAd();
          onAdFailed(); 
        },
      );
      _rewardedAd!.show(onUserEarnedReward: (ad, reward) => onRewardEarned());
    } else {
      onAdFailed(); 
      _loadRewardedAd(); 
    }
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    _rewardedAd?.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void changeTab(int index) {
    setState(() => _currentIndex = index);
    _pageController.animateToPage(index, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        if (_currentIndex != 0) { changeTab(0); return false; }
        return true; 
      },
      child: Scaffold(
        backgroundColor: AppColors.darkBg,
        body: SafeArea(
          child: Container(
            color: AppColors.charcoal,
            child: Column(
              children: [
                Container(
                  height: 60, padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(color: Colors.black.withOpacity(0.8), border: const Border(bottom: BorderSide(color: Colors.white24))),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset('assets/icon/lotto645_icon.png', width: 28, height: 28),
                      const SizedBox(width: 10), 
                      RichText(text: const TextSpan(style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, letterSpacing: 1.5, color: Colors.white), children: [TextSpan(text: 'AI '), TextSpan(text: 'LOTTO', style: TextStyle(color: Colors.blueAccent)), TextSpan(text: ' PRO')])),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    onPageChanged: (index) => setState(() => _currentIndex = index),
                    physics: const NeverScrollableScrollPhysics(), 
                    children: _tabs,
                  ),
                ),
                // 💡 [핵심] 하단 내비게이션 바 위에 글로벌 배너 100% 안착 고정
                if (_isBannerAdLoaded && _bannerAd != null)
                  Container(
                    alignment: Alignment.center,
                    width: _bannerAd!.size.width.toDouble(),
                    height: _bannerAd!.size.height.toDouble(),
                    child: AdWidget(ad: _bannerAd!),
                  ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: Container(
          decoration: const BoxDecoration(color: Colors.black, border: Border(top: BorderSide(color: Colors.white24))),
          child: SafeArea(
            top: false, 
            child: SizedBox(
              height: 64, 
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildNavItem(0, Icons.auto_awesome, 'AI로또분석'), _buildNavItem(1, Icons.touch_app, '파워볼 선택'), _buildNavItem(2, Icons.calculate, '파워볼 숫자합'), _buildNavItem(3, Icons.receipt_long, '가계부'), _buildNavItem(4, Icons.qr_code_scanner, 'QR당첨확인'),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData iconData, String label) {
    bool isActive = _currentIndex == index;
    Color color = isActive ? Colors.blueAccent : Colors.grey; 
    return GestureDetector(
      onTap: () => changeTab(index), behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center, mainAxisSize: MainAxisSize.min,
        children: [ Icon(iconData, size: 24, color: color), const SizedBox(height: 4), Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color)) ],
      ),
    );
  }
}
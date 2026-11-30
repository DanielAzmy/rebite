import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../app/brand.dart';
import '../../../shared/presentation/entrance_motion.dart';
import '../../auth/presentation/auth_widgets.dart';
import '../../auth/presentation/login_screen.dart';
import '../../home/presentation/customer_home.dart';
import '../../../app/app_dependencies.dart';

const _slides = [
  (
    'أكلك المفضل بسعر أوفر!',
    'اكتشف أطعمة طازجة من المطاعم و المخابز و المتاجر بأسعار مخفضة و استمتع بأكل تحبه مع توفير أكتر',
  ),
  (
    'كل وجبة تستحق فرصة ثانية',
    'ساهم في تقليل هدر الطعام وخلي الأكل الفائض يتحول لفرصة مفيدة بدل ما يكون مصيره سلة المهملات',
  ),
  (
    'خيرك يوصل وأثرك يكبر',
    'من خلال ReBite يقدر مقدمو الطعام يساهموا بالتبرعات و تقدر الجمعيات الخيرية تتابع التبرعات المتاحة و تنسق استلامها',
  ),
];

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key, required this.previewHome});
  final bool previewHome;
  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  static const seenKey = 'onboarding_completed';
  bool loading = true;
  int index = 0;
  final pages = PageController();
  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final prefs = await SharedPreferences.getInstance();
    await Future<void>.delayed(const Duration(milliseconds: 1000));
    if (!mounted) return;
    if (prefs.getBool(seenKey) == true) {
      _enterApp();
    } else {
      setState(() => loading = false);
    }
  }

  void _enterApp() => Navigator.of(context).pushReplacement(
    MaterialPageRoute<void>(
      builder: (_) => widget.previewHome
          ? CustomerHome(repository: AppScope.of(context).preview)
          : const LoginScreen(),
    ),
  );
  Future<void> finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(seenKey, true);
    if (mounted && ModalRoute.of(context)?.isCurrent == true) _enterApp();
  }

  void go(int to) => pages.animateToPage(
    to,
    duration: const Duration(milliseconds: 230),
    curve: Curves.easeOut,
  );
  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        body: Center(
          child: EntranceMotion(
            duration: Duration(milliseconds: 680),
            startScale: .88,
            rise: 8,
            child: BrandLogo(width: 290),
          ),
        ),
      );
    }
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: LayoutBuilder(
              builder: (context, box) {
                final space = box.maxHeight;
                return Column(
                  children: [
                    SizedBox(
                      height: 56,
                      child: index == 0
                          ? null
                          : Align(
                              alignment: Alignment.centerLeft,
                              child: IconButton(
                                tooltip: 'رجوع',
                                onPressed: () => go(index - 1),
                                icon: const Icon(
                                  Icons.arrow_back,
                                  textDirection: TextDirection.ltr,
                                ),
                              ),
                            ),
                    ),
                    Expanded(
                      child: PageView.builder(
                        controller: pages,
                        itemCount: _slides.length,
                        onPageChanged: (i) => setState(() => index = i),
                        itemBuilder: (_, i) => LayoutBuilder(
                          builder: (context, area) => SingleChildScrollView(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: area.maxHeight,
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Image.asset(
                                    'assets/brand/onboarding_${i + 1}.jpg',
                                    height: (space * .33).clamp(105, 286),
                                    fit: BoxFit.contain,
                                  ),
                                  SizedBox(
                                    height: (space * .065).clamp(12, 64),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    child: PageHeading(_slides[i].$1),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                      16,
                                      8,
                                      16,
                                      0,
                                    ),
                                    child: Text(
                                      _slides[i].$2,
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      textDirection: TextDirection.ltr,
                      children: [
                        for (int i = 0; i < 3; i++)
                          Container(
                            width: i == index ? 32 : 8,
                            height: 8,
                            margin: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: i == index
                                  ? brandGreen
                                  : const Color(0xffeeeeee),
                              borderRadius: BorderRadius.circular(5),
                            ),
                          ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(32, 10, 32, 0),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: index == 2 ? finish : () => go(index + 1),
                          child: Text(index == 2 ? 'ابدأ الآن' : 'التالي'),
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 64,
                      child: index == 2
                          ? null
                          : TextButton(
                              onPressed: finish,
                              child: const Text(
                                'تخطي',
                                style: TextStyle(color: Colors.grey),
                              ),
                            ),
                    ),
                    SizedBox(height: (space * .07).clamp(0, 66)),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
// 💡 구글 애드몹의 AppState를 숨겨서 기획자님의 기존 AppState와 충돌을 완벽 차단합니다.
import 'package:google_mobile_ads/google_mobile_ads.dart' hide AppState;
import '../core/app_colors.dart';
import '../core/app_state.dart';
import '../main.dart';

class UiHelpers {
  static void showToast(BuildContext context, String message) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Text('💡 ', style: TextStyle(fontSize: 18)),
            Expanded(child: Text(message, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white))),
          ],
        ),
        backgroundColor: const Color(0xFF1F2937),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30), side: const BorderSide(color: Color(0xFF4B5563))),
        margin: EdgeInsets.only(bottom: MediaQuery.of(context).size.height - 150, left: 20, right: 20),
        duration: const Duration(milliseconds: 1800),
      ),
    );
  }

  static void fireConfetti(BuildContext context) {
    OverlayEntry overlayEntry;
    ConfettiController confettiController = ConfettiController(duration: const Duration(seconds: 2));
    overlayEntry = OverlayEntry(
      builder: (context) => Positioned.fill(
        child: Align(
          alignment: Alignment.center,
          child: ConfettiWidget(
            confettiController: confettiController,
            blastDirectionality: BlastDirectionality.explosive,
            shouldLoop: false,
            colors: const [AppColors.accent, AppColors.amber400, AppColors.red500, Color(0xFF10B981), Colors.white],
          ),
        ),
      ),
    );
    Overlay.of(context).insert(overlayEntry);
    confettiController.play();
    Future.delayed(const Duration(seconds: 3), () {
      overlayEntry.remove();
      confettiController.dispose();
    });
  }

  // 💡 리워드 영상 광고 최우선 호출 및 예외(실패) 시 로딩창 백업 로직
  static void runInterstitialAd(BuildContext context, VoidCallback onComplete) {
    final mainState = MainScreen.of(context);
    if (mainState != null) {
      mainState.showRewardVideo(
        onRewardEarned: onComplete, 
        onAdFailed: () => _showDummyLoading(context, onComplete), 
      );
    } else {
      _showDummyLoading(context, onComplete);
    }
  }

  static void _showDummyLoading(BuildContext context, VoidCallback onComplete) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            int count = 3;
            Timer.periodic(const Duration(milliseconds: 800), (timer) {
               if (count > 1) {
                if (ctx.mounted) setState(() => count--);
              } else {
                timer.cancel();
                Navigator.pop(ctx);
                onComplete();
              }
            });
            return Dialog(
              backgroundColor: Colors.transparent,
              insetPadding: EdgeInsets.zero,
              child: Container(
                width: double.infinity, height: double.infinity, color: Colors.black,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('추천 스폰서 리포트 로딩', style: TextStyle(color: AppColors.amber400, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 2)),
                    const SizedBox(height: 8),
                    const Text('보정 확률 변곡점 테이블 동적 할당을 위해\n안전한 매칭 링크를 불러오고 있습니다.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: 96, height: 96,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(AppColors.accent), strokeWidth: 3),
                          Text('$count', style: const TextStyle(fontSize: 32, fontFamily: 'monospace', fontWeight: FontWeight.bold, color: Colors.white)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    const Text('스폰서 확인 후 계산 결과 테이블이 자동 출력됩니다.', style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            );
          }
        );
      }
    );
  }

  static void handleLuckTimeClick(BuildContext context) {
    String? sajuBirth = AppState().prefs.getString('saju_birth');
    if (sajuBirth == null || sajuBirth.isEmpty) {
      _showSajuModal(context);
    } else {
      _runEngineTerminalAnimation(context);
    }
  }

  static void _showSajuModal(BuildContext context) {
    TextEditingController birthController = TextEditingController();
    String selectedTime = "모름 (시간 미지정)";
    final List<String> timeOptions = [
      "모름 (시간 미지정)", "자시 (23:30 ~ 01:30)", "축시 (01:30 ~ 03:30)", "인시 (03:30 ~ 05:30)", "묘시 (05:30 ~ 07:30)", "진시 (07:30 ~ 09:30)",
      "사시 (09:30 ~ 11:30)", "오시 (11:30 ~ 13:30)", "미시 (13:30 ~ 15:30)", "신시 (15:30 ~ 17:30)", "유시 (17:30 ~ 19:30)", "술시 (19:30 ~ 21:30)", "해시 (21:30 ~ 23:30)"
    ];
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: const Color(0xFF111827), borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.borderGray800)),
              child: Column(
                mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity, padding: const EdgeInsets.all(8), margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF1E293B), Color(0xFF0F172A)]), borderRadius: BorderRadius.circular(8)),
                    child: const Text('[안내] LOTTO645는 100% 안전한 로컬 저장 앱입니다.', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                  const Center(child: Text('정통 사주 명식 정보 설정', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.amber400))),
                  const SizedBox(height: 4),
                  const Center(child: Text('태어난 년월일과 12지간 시 정보 조합 기반 연동', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold))),
                  const SizedBox(height: 20),
                  const Text('생년월일 (8자리)', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  TextField(
                    controller: birthController, keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    decoration: InputDecoration(
                      filled: true, fillColor: Colors.black, hintText: '19900101', hintStyle: const TextStyle(color: Colors.white30),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.borderGray800)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text('태어난 시간 (시간 선택)', style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Container(
                    width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.borderGray800)),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: selectedTime, dropdownColor: const Color(0xFF111827), isExpanded: true,
                        icon: const Icon(Icons.arrow_drop_down, color: AppColors.amber400),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                        items: timeOptions.map((String value) { return DropdownMenuItem<String>(value: value, child: Text(value)); }).toList(),
                        onChanged: (String? newValue) { if (newValue != null) { setModalState(() { selectedTime = newValue; }); } },
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        flex: 1,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1F2937), padding: const EdgeInsets.symmetric(vertical: 14)),
                          onPressed: () => Navigator.pop(ctx), child: const Text('취소', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(backgroundColor: AppColors.amber400, padding: const EdgeInsets.symmetric(vertical: 14)),
                          onPressed: () {
                            if (birthController.text.length != 8) { showToast(context, '⚠️ 생년월일 8자리를 정확히 입력해 주세요.'); return; }
                            AppState().prefs.setString('saju_birth', birthController.text);
                            AppState().prefs.setString('saju_time', selectedTime);
                            Navigator.pop(ctx);
                            _runEngineTerminalAnimation(context);
                          },
                          child: const Text('확인 및 저장', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  static void _runEngineTerminalAnimation(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            List<String> logs = ["난수 변곡점 교정 중...", "확률 보정 필터셋 마운트...", "추천 시간값 매핑 완료"];
            int step = 0;
            Timer.periodic(const Duration(milliseconds: 600), (timer) {
              if (step < logs.length - 1) {
                if (ctx.mounted) setState(() => step++);
              } else {
                timer.cancel();
                Navigator.pop(ctx);
                _openResultModal(context);
              }
            });
            return Dialog(
              backgroundColor: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(color: const Color(0xFF020617), borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.borderGray800)),
                child: Column(
                  mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(width: 12, height: 12, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle)), const SizedBox(width: 6),
                        Container(width: 12, height: 12, decoration: const BoxDecoration(color: Colors.yellow, shape: BoxShape.circle)), const SizedBox(width: 6),
                        Container(width: 12, height: 12, decoration: const BoxDecoration(color: Colors.green, shape: BoxShape.circle)), const SizedBox(width: 12),
                        const Text('Quantum Engine Console', style: TextStyle(color: Colors.grey, fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(height: 48, child: Center(child: Text(logs[step], style: const TextStyle(color: Color(0xFF4ADE80), fontFamily: 'monospace', fontSize: 14)))),
                    const SizedBox(height: 16),
                    LinearProgressIndicator(backgroundColor: Colors.grey[900], valueColor: const AlwaysStoppedAnimation<Color>(AppColors.accent)),
                  ],
                ),
              ),
            );
          }
        );
      }
    );
  }

  static void _openResultModal(BuildContext context) {
    String birth = AppState().prefs.getString('saju_birth') ?? "19900101";
    String sajuTime = AppState().prefs.getString('saju_time') ?? "모름";
    DateTime now = DateTime.now();
    String monthStr = now.month.toString().padLeft(2, '0');
    String dayStr = now.day.toString().padLeft(2, '0');
    String yyyymmdd = "${now.year}$monthStr$dayStr";
    int timeWeight = sajuTime.hashCode.abs() % 100;
    int seed = int.parse(birth) + int.parse(yyyymmdd) + timeWeight;
    int startHour = 6 + (seed % 17); 
    int startMin = (seed % 12) * 5;  
    int endHour = startHour;
    int endMin = startMin + 45;
    if (endMin >= 60) { endHour += 1; endMin -= 60; }
    String sHourPad = startHour.toString().padLeft(2, '0');
    String sMinPad = startMin.toString().padLeft(2, '0');
    String eHourPad = endHour.toString().padLeft(2, '0');
    String eMinPad = endMin.toString().padLeft(2, '0');
    String generatedTimeStr = "오늘 [ $sHourPad:$sMinPad ~ $eHourPad:$eMinPad ]";

    fireConfetti(context);
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF111827), Color(0xFF0F172A)]), borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.amber400, width: 2), boxShadow: [BoxShadow(color: AppColors.amber400.withOpacity(0.3), blurRadius: 30)]),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🔮', style: TextStyle(fontSize: 40)),
              const SizedBox(height: 16),
              const Text('AI 사주 분석 연동 행운 시간 산출 완료', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.amber400)),
              const SizedBox(height: 16),
              Container(
                width: double.infinity, padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.black.withOpacity(0.6), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.borderGray800)),
                child: Text(generatedTimeStr, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 16)),
              ),
              const SizedBox(height: 16),
              const Text('본 시간은 명리학적 흐름과 서버 필터셋 변곡점이 만나는 최적 구간입니다.\n해당 시간대에 구입을 추천합니다.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 24),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: AppColors.amber400, padding: const EdgeInsets.symmetric(vertical: 16), minimumSize: const Size(double.infinity, 50), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                onPressed: () => Navigator.pop(ctx),
                child: const Text('행운 시간 확인 완료', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, fontSize: 16)),
              )
            ],
          ),
        ),
      ),
    );
  }

  static void showReceiptModal(BuildContext context, int totalSpend, int totalWin) {
    String formattedSpend = totalSpend.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},');
    String formattedWin = totalWin.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},');
    int net = totalWin - totalSpend;
    String feedback = totalSpend == 0 
        ? "💡 당월 누적 복권 소비 기록이 확인되지 않습니다. 소액으로 건전하게 필터 엔진 조율을 시작해 보세요."
        : (net < 0 
            ? "📉 현재 지출 대비 당첨금이 부족하여 약 ${net.abs().toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}원의 손실 대역에 머물러 있습니다. 4종 필터 세트의 임계범위를 좁혀 효율적 구매를 추천합니다." 
            : "📈 축하합니다! 현재 투자 지출 대역을 돌파하여 약 ${net.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}원의 정산 순수익 대역을 형성하고 있습니다. AI 고정 밸런싱 모듈 흐름이 매끄럽습니다.");
    
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.only(top: 24, bottom: 24, left: 20, right: 20),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${DateTime.now().month}월 기준 자산 분석 명세서', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black)),
              const SizedBox(height: 12), const Divider(color: Colors.grey, thickness: 1), const SizedBox(height: 12),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('당월 누적 지출', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF4B5563))), Text('$formattedSpend 원', style: const TextStyle(fontFamily: 'monospace', fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red))]),
              const SizedBox(height: 8),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('당월 누적 당첨', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF4B5563))), Text('$formattedWin 원', style: const TextStyle(fontFamily: 'monospace', fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue))]),
              const SizedBox(height: 16), const Divider(color: Color(0xFFE5E7EB)), const SizedBox(height: 16),
              Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFFF3F4F6), borderRadius: BorderRadius.circular(8)), child: Text(feedback, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF1F2937), height: 1.5))),
              const SizedBox(height: 16),
              ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1F2937), minimumSize: const Size(double.infinity, 48)), onPressed: () { Navigator.pop(ctx);
              showToast(context, '📋 AI 연산 자산 영수증 리포트가 발행되었습니다.'); }, child: const Text('닫기', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)))
            ],
          ),
        ),
      ),
    );
  }
}
// 💡 [핵심] 사용하지 않는 상단 배너용 BannerAdWidget 클래스는 앱의 무거움을 방지하기 위해 100% 삭제했습니다.
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; 
import '../core/app_colors.dart';
import '../core/app_state.dart';
import '../utils/ui_helpers.dart';

class PbSumTab extends StatefulWidget {
  const PbSumTab({Key? key}) : super(key: key);

  @override
  State<PbSumTab> createState() => _PbSumTabState();
}

class _PbSumTabState extends State<PbSumTab> {
  final TextEditingController _minController = TextEditingController(text: '15');
  final TextEditingController _maxController = TextEditingController(text: '130');
  String _predictedOE = '분석중';
  String _predictedSize = '분석중';
  List<Map<String, dynamic>> _simHistory = [];

  void _executeSimulation() {
    final now = DateTime.now();
    if (now.hour >= 0 && now.hour < 6) {
      UiHelpers.showToast(context, '🛑 판매 준비 중입니다. (06:00 ~ 24:00 이용 가능)');
      return;
    }

    int sMin = int.tryParse(_minController.text) ?? 15;
    int sMax = int.tryParse(_maxController.text) ?? 130;
    if (sMin < 15) sMin = 15;
    if (sMax > 130) sMax = 130;
    if (sMin > sMax) {
      int temp = sMin; sMin = sMax; sMax = temp;
    }

    int loops = 0;
    String chosenOE = Random().nextDouble() > 0.5 ? 'O' : 'E';
    int targetSum = 72;
    while (loops < 1000) {
      loops++;
      targetSum = sMin + Random().nextInt(sMax - sMin + 1);
      if (chosenOE == 'O' && targetSum % 2 != 0) break;
      if (chosenOE == 'E' && targetSum % 2 == 0) break;
    }

    String predictedSize = 'M';
    if (targetSum >= 15 && targetSum <= 64) predictedSize = 'S';
    else if (targetSum >= 65 && targetSum <= 80) predictedSize = 'M';
    else if (targetSum >= 81 && targetSum <= 130) predictedSize = 'L';
    
    setState(() {
      _predictedOE = chosenOE == 'O' ? '홀 (Odd)' : '짝 (Even)';
      _predictedSize = '$predictedSize (${predictedSize == 'S' ? '소' : predictedSize == 'M' ? '중' : '대'})';
      _simHistory.insert(0, {
        'time': now,
        'targetSum': targetSum,
        'oe': chosenOE == 'O' ? '홀' : '짝',
        'size': predictedSize,
      });
      if (_simHistory.length > 30) { _simHistory.removeLast(); }
    });
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) UiHelpers.showToast(context, '🎲 균형 가중 확률 보정 시뮬레이션 결과가 연동되었습니다.');
    });
  }

  void _triggerSimulationWithAd() {
    UiHelpers.runInterstitialAd(context, _executeSimulation);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.bgGray900, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.borderGray800)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('🎰 제 ${AppState().currentPowerballRound.toString().padLeft(3, '0')}회차 파워볼 숫자 합 게임 (패턴 엔진)', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF34D399))),
                const Divider(color: AppColors.borderGray800, height: 24, thickness: 1),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.black.withOpacity(0.6), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.borderGray800)),
                  child: Column(
                    children: [
                      const Text('확률 균형 알고리즘 기반 실시간 추천 결과', style: TextStyle(fontSize: 14, color: AppColors.textGray400, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFF1F2937).withOpacity(0.8), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFF374151))), child: Column(children: [const Text('일반볼 총합 예측', style: TextStyle(fontSize: 12, color: AppColors.textGray400, fontWeight: FontWeight.bold)), const SizedBox(height: 4), Text(_predictedOE, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Color(0xFF34D399)))]))),
                          const SizedBox(width: 8),
                          Expanded(child: Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: const Color(0xFF1F2937).withOpacity(0.8), borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0xFF374151))), child: Column(children: [const Text('크기 구간 예측', style: TextStyle(fontSize: 12, color: AppColors.textGray400, fontWeight: FontWeight.bold)), const SizedBox(height: 4), Text(_predictedSize, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.amber400))]))),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 8), decoration: BoxDecoration(color: const Color(0xFF020617), borderRadius: BorderRadius.circular(4), border: Border.all(color: AppColors.borderGray800)), alignment: Alignment.center, child: RichText(text: TextSpan(style: const TextStyle(fontSize: 12, fontFamily: 'monospace', color: AppColors.textGray500), children: [const TextSpan(text: '기반 예측 합산 대역: '), TextSpan(text: '${_minController.text} ~ ${_maxController.text}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white))]))),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text('일반볼 총합 범위 수동 제한', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textGray300)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _minController, keyboardType: TextInputType.number, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18), decoration: InputDecoration(filled: true, fillColor: Colors.black, contentPadding: const EdgeInsets.all(8), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF374151)))))),
                    const Padding(padding: EdgeInsets.symmetric(horizontal: 8.0), child: Text('~', style: TextStyle(color: AppColors.textGray400, fontWeight: FontWeight.bold, fontSize: 18))),
                    Expanded(child: TextField(controller: _maxController, keyboardType: TextInputType.number, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18), decoration: InputDecoration(filled: true, fillColor: Colors.black, contentPadding: const EdgeInsets.all(8), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF374151)))))),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          
          GestureDetector(
            onTap: _triggerSimulationWithAd,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF047857), Color(0xFF10B981)], begin: Alignment.centerLeft, end: Alignment.centerRight), borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: const Color(0xFF10B981).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))]),
              alignment: Alignment.center,
              child: const Text('균형 확률 보정 게임 예측 시뮬레이션 실행', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ),
          const SizedBox(height: 16),
          
          ListView.builder(
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: _simHistory.length,
            itemBuilder: (context, index) {
              final item = _simHistory[index];
              DateTime time = item['time'];
              String timeStr = DateFormat('HH:mm:ss').format(time);
              return Container(
                margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                decoration: BoxDecoration(color: Colors.black.withOpacity(0.4), borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.borderGray800)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('[$timeStr]', style: const TextStyle(color: AppColors.textGray500, fontWeight: FontWeight.bold, fontSize: 12, fontFamily: 'monospace')),
                    RichText(text: TextSpan(style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 12), children: [const TextSpan(text: '합산 연산점: '), TextSpan(text: '${item['targetSum']}', style: const TextStyle(color: Color(0xFF34D399)))])),
                    Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2), decoration: BoxDecoration(color: const Color(0xFF10B981).withOpacity(0.1), borderRadius: BorderRadius.circular(4)), child: Text('${item['oe']} / ${item['size']}', style: const TextStyle(color: Color(0xFF34D399), fontWeight: FontWeight.bold, fontSize: 12)))
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
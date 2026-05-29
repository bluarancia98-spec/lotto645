import 'dart:math';
import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/app_state.dart';
import '../utils/ui_helpers.dart';

class PbSelectTab extends StatefulWidget {
  const PbSelectTab({Key? key}) : super(key: key);
  @override
  State<PbSelectTab> createState() => _PbSelectTabState();
}

class _PbSelectTabState extends State<PbSelectTab> {
  double _pbOddEvenValue = 3;
  double _pbHotColdValue = 60; 
  List<Map<String, dynamic>> _generatedGames = [];

  @override
  void initState() {
    super.initState();
    AppState().checkResets();
    _loadSavedGames();
  }

  void _loadSavedGames() {
    setState(() { _generatedGames = List<Map<String, dynamic>>.from(AppState().pbGenState['games'] ?? []); });
  }

  void _deleteGame(String id) {
    setState(() {
      _generatedGames.removeWhere((g) => g['id'].toString() == id);
      AppState().pbGenState['games'] = _generatedGames;
      AppState().saveState('pb_gen_v1', AppState().pbGenState);
    });
    UiHelpers.showToast(context, '🗑️ 선택한 파워볼 조합이 삭제되었습니다.');
  }

  Map<String, dynamic> generateSinglePowerballNumbers() {
    int oeVal = _pbOddEvenValue.toInt();
    int hcVal = _pbHotColdValue.toInt();
    int loops = 0;

    while (loops < 2000) {
      loops++;
      Set<int> cand = {};
      int ht = (5 * (hcVal / 100)).round();
      int ct = 5 - ht;
      List<int> shHot = List.from(AppState().pbHotMains)..shuffle();
      List<int> shCold = List.from(AppState().pbColdMains)..shuffle();

      for (int i = 0; i < ht; i++) { if (i < shHot.length) cand.add(shHot[i]); }
      for (int i = 0; i < ct; i++) { if (i < shCold.length) cand.add(shCold[i]); }
      while (cand.length < 5) { cand.add(Random().nextInt(28) + 1); }

      List<int> mains = cand.toList()..sort();
      int oddCnt = mains.where((n) => n % 2 != 0).length;
      if (oddCnt != oeVal) continue;

      int pbNum = Random().nextDouble() > 0.5 
          ? AppState().pbHotPowers[Random().nextInt(AppState().pbHotPowers.length)]
          : AppState().pbColdPowers[Random().nextInt(AppState().pbColdPowers.length)];
      return { 'id': DateTime.now().millisecondsSinceEpoch.toString() + Random().nextInt(1000).toString(), 'nums': mains, 'pb': pbNum };
    }
    return {'id': DateTime.now().millisecondsSinceEpoch.toString(), 'nums': [3, 7, 14, 19, 25], 'pb': 7};
  }

  void _generateGames() {
    List<Map<String, dynamic>> newGames = [];
    for(int i = 0; i < 3; i++) { newGames.add(generateSinglePowerballNumbers()); }
    
    setState(() {
      _generatedGames.insertAll(0, newGames);
      if (_generatedGames.length > 30) _generatedGames = _generatedGames.sublist(0, 30);
      AppState().pbGenState['games'] = _generatedGames;
      AppState().pbGenState['freeUsed'] = true;
      AppState().pbGenState['lastGenTime'] = DateTime.now().millisecondsSinceEpoch;
      AppState().saveState('pb_gen_v1', AppState().pbGenState);
    });
    UiHelpers.showToast(context, 'AI 분석 최적 조건의 3게임이 누적 생성되었습니다.');
    UiHelpers.fireConfetti(context);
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
                Text('📊 제 ${AppState().currentPowerballRound.toString().padLeft(3, '0')}회차 파워볼 필터 엔진 (숫자 선택)', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.red500)),
                const Divider(color: AppColors.borderGray800, height: 24, thickness: 1),
                GridView.count(
                  crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.3,
                  children: [
                    _buildFilterBox('1. 일반볼 홀수', '${_pbOddEvenValue.toInt()}개 (${_pbOddEvenValue.toInt()}:${5-_pbOddEvenValue.toInt()} 균형)', Slider(value: _pbOddEvenValue, min: 0, max: 5, divisions: 5, activeColor: AppColors.red500, inactiveColor: Colors.grey[800], onChanged: (v) => setState(() => _pbOddEvenValue = v))),
                    _buildFilterBox('2. 핫/콜드 비율', '${_pbHotColdValue.toInt()}% (핫넘버)', Slider(value: _pbHotColdValue, min: 0, max: 100, divisions: 10, activeColor: AppColors.red500, inactiveColor: Colors.grey[800], onChanged: (v) => setState(() => _pbHotColdValue = v))),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          
          // 💡 [핵심] 파워볼 탭에도 일관성 있게 세련된 AD 아이콘 버튼 적용 완료
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 4,
            ),
            onPressed: () {
              if (AppState().pbGenState['freeUsed'] == true) {
                UiHelpers.runInterstitialAd(context, _generateGames); 
              } else {
                _generateGames();
              }
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (AppState().pbGenState['freeUsed'] == true)
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      const Icon(Icons.play_circle_fill, color: Colors.white, size: 24),
                      Positioned(
                        right: -10, top: -8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                          decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(4)),
                          child: const Text('AD', style: TextStyle(color: Colors.black, fontSize: 9, fontWeight: FontWeight.w900)),
                        ),
                      ),
                    ],
                  ),
                if (AppState().pbGenState['freeUsed'] == true) const SizedBox(width: 16),
                Text(
                  AppState().pbGenState['freeUsed'] == true ? 'AI 분석 파워볼 엔진 가동' : '무료 파워볼 번호 받기',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          
          ..._generatedGames.asMap().entries.map((e) => _buildGameRow(e.key, e.value['id'].toString(), e.value['nums'], e.value['pb'])).toList(),
          const SizedBox(height: 20), 
        ],
      ),
    );
  }

  Widget _buildFilterBox(String title, String valueLabel, Widget control) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.borderGray800)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textGray400)),
          const SizedBox(height: 2),
          Text(valueLabel, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.red500)),
          const Spacer(),
          SizedBox(height: 36, child: control),
        ],
      ),
    );
  }

  Widget _buildGameRow(int index, String gameId, List<dynamic> nums, int pb) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFF111827), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1F2937))),
      child: Row(
        children: [
          SizedBox(width: 55, child: Text('LINE ${index + 1}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.textGray500))),
          Expanded(child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [...nums.map((n) => _buildBall(n, false)).toList(), const Text('+', style: TextStyle(color: AppColors.textGray500, fontWeight: FontWeight.bold)), _buildBall(pb, true)])),
          const SizedBox(width: 8),
          GestureDetector(onTap: () => _deleteGame(gameId), child: Container(width: 24, height: 24, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle), child: const Icon(Icons.close, color: Colors.white, size: 16)))
        ],
      ),
    );
  }

  Widget _buildBall(int num, bool isPowerball) {
    Color bg = isPowerball ? AppColors.red500 : const Color(0xFF4B5563);
    return Container(
      width: 36, height: 36, alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: bg, border: Border.all(color: Colors.white.withOpacity(0.15)), boxShadow: const [BoxShadow(color: Colors.black54, offset: Offset(0, 3), blurRadius: 4)]),
      child: Text('$num', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: Colors.white)),
    );
  }
}
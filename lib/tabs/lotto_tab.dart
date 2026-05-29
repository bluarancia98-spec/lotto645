import 'dart:math';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/app_state.dart';
import '../utils/ui_helpers.dart';
import '../main.dart'; 

class LottoTab extends StatefulWidget {
  const LottoTab({Key? key}) : super(key: key);
  @override
  State<LottoTab> createState() => _LottoTabState();
}

class _LottoTabState extends State<LottoTab> {
  double _oddEvenValue = 3;
  RangeValues _sumRange = const RangeValues(100, 180);
  bool _avoidConsecutive = true;
  double _hotColdValue = 60;
  List<Map<String, dynamic>> _generatedGames = [];

  // 동행복권 API 연동 상태 관리
  bool _isLoadingLotto = true;
  int _latestRound = 0; 
  List<int> _latestWinNums = [0, 0, 0, 0, 0, 0]; 
  int _latestBonusNum = 0;

  @override
  void initState() {
    super.initState();
    AppState().checkResets();
    _loadSavedGames();
    _fetchLatestWinningNumbers(); // 💡 탭 진입 시 즉시 최신 당첨번호 호출
  }

  // 💡 [핵심] 동행복권 API 실시간 호출 로직 (Supabase 연동 전 즉시 사용 가능)
  Future<void> _fetchLatestWinningNumbers() async {
    try {
      // 1. 기준일(2002-12-07 1회차) 바탕으로 현재 최신 회차 역산
      DateTime firstDrawDate = DateTime(2002, 12, 7, 21, 0, 0);
      DateTime now = DateTime.now();
      int estimatedRound = now.difference(firstDrawDate).inDays ~/ 7 + 1;

      // 2. 동행복권 API 호출 (우선 예측된 최신 회차 찌르기)
      final response = await http.get(Uri.parse('https://www.dhlottery.co.kr/common.do?method=getLottoNumber&drwNo=$estimatedRound'));
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['returnValue'] == 'success') {
          setState(() {
            _latestRound = data['drwNo'];
            _latestWinNums = [data['drwtNo1'], data['drwtNo2'], data['drwtNo3'], data['drwtNo4'], data['drwtNo5'], data['drwtNo6']];
            _latestBonusNum = data['bnusNo'];
            _isLoadingLotto = false;
          });
          return;
        } else {
          // 토요일 추첨 전이라 이번 주 회차가 아직 안 나왔다면 이전 회차 호출
          final fallbackResponse = await http.get(Uri.parse('https://www.dhlottery.co.kr/common.do?method=getLottoNumber&drwNo=${estimatedRound - 1}'));
          final fallbackData = json.decode(fallbackResponse.body);
          if (fallbackData['returnValue'] == 'success') {
            setState(() {
              _latestRound = fallbackData['drwNo'];
              _latestWinNums = [fallbackData['drwtNo1'], fallbackData['drwtNo2'], fallbackData['drwtNo3'], fallbackData['drwtNo4'], fallbackData['drwtNo5'], fallbackData['drwtNo6']];
              _latestBonusNum = fallbackData['bnusNo'];
              _isLoadingLotto = false;
            });
          }
        }
      }
    } catch (e) {
      print('동행복권 API 호출 에러: $e');
      setState(() => _isLoadingLotto = false);
    }

    /* 💡 [Supabase 연동 시 아래 코드로 스위칭]
    final response = await Supabase.instance.client.from('winning_numbers').select().order('round', ascending: true).limit(1).single();
    setState(() {
      _latestRound = response['round'];
      _latestWinNums = List<int>.from(response['numbers']);
      _latestBonusNum = response['bonus'];
      _isLoadingLotto = false;
    });
    */
  }

  void _loadSavedGames() {
    setState(() { _generatedGames = List<Map<String, dynamic>>.from(AppState().lottoGenState['games'] ?? []); });
  }

  void _deleteGame(String id) {
    setState(() {
      _generatedGames.removeWhere((g) => g['id'].toString() == id);
      AppState().lottoGenState['games'] = _generatedGames;
      AppState().saveState('lotto_gen_v1', AppState().lottoGenState);
    });
    UiHelpers.showToast(context, '🗑️ 선택한 조합이 삭제되었습니다.');
  }

  Map<String, dynamic> generateSingleLottoNumbers() {
    int targetOdd = _oddEvenValue.toInt();
    int minSum = _sumRange.start.toInt(); 
    int maxSum = _sumRange.end.toInt();
    int loops = 0;
    
    while (loops < 3000) {
      loops++;
      Set<int> candidate = {};
      int hotTarget = (6 * (_hotColdValue / 100)).round(); 
      int coldTarget = 6 - hotTarget;
      
      List<int> shHot = List.from(AppState().lottoHotNums)..shuffle();
      List<int> shCold = List.from(AppState().lottoColdNums)..shuffle();

      for (int i = 0; i < hotTarget; i++) { if (i < shHot.length) candidate.add(shHot[i]); }
      for (int i = 0; i < coldTarget; i++) { if (i < shCold.length) candidate.add(shCold[i]); }
      while (candidate.length < 6) { candidate.add(Random().nextInt(45) + 1); }

      List<int> nums = candidate.toList()..sort();
      if (nums.where((n) => n % 2 != 0).length != targetOdd) continue;
      
      int sum = nums.fold(0, (a, b) => a + b);
      if (sum < minSum || sum > maxSum) continue;
      
      if (_avoidConsecutive) {
        bool hasC = false;
        for (int i = 0; i < nums.length - 1; i++) { 
          if (nums[i + 1] - nums[i] == 1) { hasC = true; break; } 
        }
        if (hasC) continue;
      }
      return {'id': DateTime.now().millisecondsSinceEpoch.toString() + Random().nextInt(1000).toString(), 'nums': nums};
    }
    return {'id': DateTime.now().millisecondsSinceEpoch.toString(), 'nums': [4, 13, 21, 29, 37, 42]};
  }

  void _generateGames() {
    List<Map<String, dynamic>> newGames = [];
    for(int i = 0; i < 3; i++) { newGames.add(generateSingleLottoNumbers()); }
    setState(() {
      _generatedGames.insertAll(0, newGames);
      if (_generatedGames.length > 30) _generatedGames = _generatedGames.sublist(0, 30);
      AppState().lottoGenState['games'] = _generatedGames;
      AppState().lottoGenState['freeUsed'] = true;
      AppState().lottoGenState['lastGenTime'] = DateTime.now().millisecondsSinceEpoch;
      AppState().saveState('lotto_gen_v1', AppState().lottoGenState);
    });
    UiHelpers.showToast(context, '✅ AI 분석 최적 조건의 3게임이 누적 생성되었습니다.');
    UiHelpers.fireConfetti(context);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildWinningNumbersBanner(),
          const SizedBox(height: 16),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppColors.bgGray900, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.borderGray800)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('📊 제 ${AppState().currentLottoRound}회차 로또 4종 필터 엔진', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.accent)),
                const Divider(color: AppColors.borderGray800, height: 24, thickness: 1),
                GridView.count(
                  crossAxisCount: 2, shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.3,
                  children: [
                    _buildFilterBox('1. 홀수/짝수 비중', '${_oddEvenValue.toInt()}개 (${_oddEvenValue.toInt()}:${6-_oddEvenValue.toInt()} 비중)', Slider(value: _oddEvenValue, min: 0, max: 6, divisions: 6, activeColor: AppColors.accent, inactiveColor: Colors.grey[800], onChanged: (v) => setState(() => _oddEvenValue = v))),
                    _buildFilterBox('2. 숫자 합계 범위', '${((_sumRange.start + _sumRange.end) / 2).toInt()} (${_sumRange.start.toInt()}~${_sumRange.end.toInt()})', RangeSlider(values: _sumRange, min: 50, max: 250, divisions: 200, activeColor: AppColors.accent, inactiveColor: Colors.grey[800], onChanged: (v) => setState(() => _sumRange = v))),
                    _buildFilterBox('3. 연속 번호 제외', _avoidConsecutive ? '제외 (on)' : '포함 (off)', Align(alignment: Alignment.center, child: Switch(value: _avoidConsecutive, activeColor: Colors.white, activeTrackColor: AppColors.accent, inactiveThumbColor: Colors.grey[400], inactiveTrackColor: Colors.grey[800], onChanged: (v) => setState(() => _avoidConsecutive = v)))),
                    _buildFilterBox('4. 핫/콜드 비중', '${_hotColdValue.toInt()}% (핫넘버)', Slider(value: _hotColdValue, min: 0, max: 100, divisions: 10, activeColor: AppColors.accent, inactiveColor: Colors.grey[800], onChanged: (v) => setState(() => _hotColdValue = v))),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          
          GestureDetector(
            onTap: () => UiHelpers.handleLuckTimeClick(context),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFFD97706), Color(0xFFF59E0B)], begin: Alignment.centerLeft, end: Alignment.centerRight), borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: AppColors.amber400.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))]),
              alignment: Alignment.center,
              child: const Text('사주 기반 행운 시간 추천 받기', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black)),
            ),
          ),
          const SizedBox(height: 12),
          
          // 💡 [핵심] (광고) 텍스트를 완벽히 제거하고 세련된 AD 아이콘 배지로 변경한 버튼
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              padding: const EdgeInsets.symmetric(vertical: 18),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 4,
            ),
            onPressed: () {
              if (AppState().lottoGenState['freeUsed'] == true) {
                UiHelpers.runInterstitialAd(context, _generateGames); 
              } else {
                _generateGames();
              }
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (AppState().lottoGenState['freeUsed'] == true)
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
                if (AppState().lottoGenState['freeUsed'] == true) const SizedBox(width: 16),
                Text(
                  AppState().lottoGenState['freeUsed'] == true ? 'AI 최적화 번호 추출 엔진 가동' : '무료 로또 번호 받기',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          
          ..._generatedGames.asMap().entries.map((e) => _buildGameRow(e.key, e.value['id'].toString(), e.value['nums'])).toList(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildWinningNumbersBanner() {
    if (_isLoadingLotto) {
      return Container(
        height: 100,
        decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF475569), width: 1.5)),
        child: const Center(child: CircularProgressIndicator(color: AppColors.accent)),
      );
    }
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF1E293B), Color(0xFF0F172A)]),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF475569), width: 1.5),
        boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 8, offset: Offset(0, 4))],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('🏆 제 $_latestRound회 당첨결과', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white)),
              const Text('동행복권 API 실시간 연동', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.accent)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              ..._latestWinNums.map((n) => _buildBall(n)).toList(),
              const Icon(Icons.add, color: AppColors.textGray400, size: 20),
              _buildBall(_latestBonusNum, isBonus: true),
            ],
          ),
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
          Text(title, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textGray400)), const SizedBox(height: 2),
          Text(valueLabel, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.accent)), const Spacer(),
          SizedBox(height: 36, child: control),
        ],
      ),
    );
  }

  Widget _buildGameRow(int index, String gameId, List<dynamic> nums) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xFF111827), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1F2937))),
      child: Row(
        children: [
          SizedBox(width: 55, child: Text('LINE ${index + 1}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: AppColors.textGray500))),
          Expanded(child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: nums.map((n) => _buildBall(n)).toList())),
          const SizedBox(width: 8),
          GestureDetector(onTap: () => _deleteGame(gameId), child: Container(width: 24, height: 24, decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle), child: const Icon(Icons.close, color: Colors.white, size: 16)))
        ],
      ),
    );
  }

  Widget _buildBall(dynamic numVal, {bool isBonus = false}) {
    int num = int.tryParse(numVal.toString()) ?? 0;
    Color bg;
    if (num <= 10) bg = const Color(0xFFFBC02D);
    else if (num <= 20) bg = const Color(0xFF1E88E5); 
    else if (num <= 30) bg = const Color(0xFFE53935);
    else if (num <= 40) bg = const Color(0xFF757575); 
    else bg = const Color(0xFF43A047);
    
    return Container(
      width: 34, height: 34, alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle, color: bg, 
        border: Border.all(color: isBonus ? AppColors.amber400 : Colors.white.withOpacity(0.15), width: isBonus ? 2 : 1), 
        boxShadow: const [BoxShadow(color: Colors.black54, offset: Offset(0, 3), blurRadius: 4)]
      ),
      child: Text('$num', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Colors.white)),
    );
  }
}
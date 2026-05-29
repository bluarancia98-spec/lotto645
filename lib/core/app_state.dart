import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class AppState {
  static final AppState _instance = AppState._internal();
  factory AppState() => _instance;
  AppState._internal();

  late SharedPreferences prefs;

  Map<String, dynamic> lottoGenState = {'lastGenTime': 0, 'freeUsed': false, 'games': []};
  Map<String, dynamic> pbGenState = {'lastGenTime': 0, 'freeUsed': false, 'games': []};
  Map<String, dynamic> ledgerState = {'records': []};
  
  final List<int> lottoHotNums = [4, 11, 13, 21, 25, 29, 32, 37, 39, 44];
  final List<int> lottoColdNums = [2, 7, 9, 15, 18, 23, 27, 30, 35, 42];
  final List<int> pbHotMains = [3, 7, 12, 16, 19, 22, 25, 28];
  final List<int> pbColdMains = [1, 5, 9, 11, 14, 18, 24, 26];
  final List<int> pbHotPowers = [2, 5, 8, 9];
  final List<int> pbColdPowers = [1, 3, 4, 7];

  Future<void> init() async {
    prefs = await SharedPreferences.getInstance();
    _loadState('lotto_gen_v1', lottoGenState);
    _loadState('pb_gen_v1', pbGenState);
    _loadState('lotto_ledger_v1', ledgerState);
    checkResets();
  }

  void _loadState(String key, Map<String, dynamic> targetState) {
    String? data = prefs.getString(key);
    if (data != null) {
      targetState.clear();
      targetState.addAll(jsonDecode(data));
    }
  }

  Future<void> saveState(String key, Map<String, dynamic> state) async {
    await prefs.setString(key, jsonEncode(state));
  }

  // 원본 HTML 동일: 로또 회차 실시간 동적 계산 식 (2002-12-07 20:45 기준)
  int get currentLottoRound {
    final firstDrawDate = DateTime.parse("2002-12-07T20:45:00+09:00");
    final now = DateTime.now();
    final difference = now.difference(firstDrawDate).inMilliseconds;
    final weekInMs = 7 * 24 * 60 * 60 * 1000;
    return (difference / weekInMs).floor() + 2;
  }

  // 원본 HTML 동일: 파워볼 회차 실시간 동적 계산 식
  int get currentPowerballRound {
    final now = DateTime.now();
    final curHour = now.hour;
    final curMin = now.minute;
    if (curHour < 6) return 216;
    int elapsedMinutes = (curHour - 6) * 60 + curMin;
    int round = (elapsedMinutes ~/ 5) + 1;
    return round > 216 ? 216 : round;
  }

  int getLottoResetPoint(DateTime now) {
    int day = now.weekday; 
    int h = now.hour;
    int m = now.minute;
    int daysToSubtract = 0;
    if (day == 6) { 
      if (h < 20 || (h == 20 && m < 45)) daysToSubtract = 7;
      else daysToSubtract = 0;
    } else {
      daysToSubtract = day == 7 ? 1 : day + 1; 
    }
    DateTime resetTime = now.subtract(Duration(days: daysToSubtract));
    return DateTime(resetTime.year, resetTime.month, resetTime.day, 20, 45, 0).millisecondsSinceEpoch;
  }

  int getPowerballResetPoint(DateTime now) {
    int minutes = (now.minute ~/ 5) * 5;
    return DateTime(now.year, now.month, now.day, now.hour, minutes, 0).millisecondsSinceEpoch;
  }

  void checkResets() {
    int nowMs = DateTime.now().millisecondsSinceEpoch;
    if ((lottoGenState['lastGenTime'] ?? 0) > 0 && lottoGenState['lastGenTime'] < getLottoResetPoint(DateTime.now())) {
      lottoGenState = {'lastGenTime': nowMs, 'freeUsed': false, 'games': []};
      saveState('lotto_gen_v1', lottoGenState);
    }
    if ((pbGenState['lastGenTime'] ?? 0) > 0 && pbGenState['lastGenTime'] < getPowerballResetPoint(DateTime.now())) {
      pbGenState = {'lastGenTime': nowMs, 'freeUsed': false, 'games': []};
      saveState('pb_gen_v1', pbGenState);
    }
  }
}
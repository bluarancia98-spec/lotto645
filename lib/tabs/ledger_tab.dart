import 'package:flutter/material.dart';
import '../core/app_colors.dart';
import '../core/app_state.dart';
import '../utils/ui_helpers.dart';

class LedgerTab extends StatefulWidget {
  const LedgerTab({Key? key}) : super(key: key);
  @override
  State<LedgerTab> createState() => _LedgerTabState();
}

class _LedgerTabState extends State<LedgerTab> {
  final TextEditingController _spendController = TextEditingController();
  final TextEditingController _winController = TextEditingController();
  List<dynamic> _records = [];

  @override
  void initState() {
    super.initState();
    _loadRecords();
  }

  void _loadRecords() {
    setState(() { _records = AppState().ledgerState['records'] ?? []; });
  }

  void _addRecord() {
    int spend = int.tryParse(_spendController.text.replaceAll(',', '').trim()) ?? 0;
    int win = int.tryParse(_winController.text.replaceAll(',', '').trim()) ?? 0;
    if (spend == 0 && win == 0) { UiHelpers.showToast(context, '⚠️ 지출이나 당첨 금액을 정확히 입력해 주세요.'); return; }

    Map<String, dynamic> newRecord = { 'id': DateTime.now().millisecondsSinceEpoch, 'date': DateTime.now().toString().split(' ')[0], 'spend': spend, 'win': win };
    setState(() { _records.insert(0, newRecord); AppState().ledgerState['records'] = _records; AppState().saveState('lotto_ledger_v1', AppState().ledgerState); });
    _spendController.clear(); _winController.clear();
    UiHelpers.showToast(context, '📈 장부에 내역이 정상적으로 등록되었습니다.');
  }

  void _deleteRecord(int index) {
    setState(() { _records.removeAt(index); AppState().ledgerState['records'] = _records; AppState().saveState('lotto_ledger_v1', AppState().ledgerState); });
    UiHelpers.showToast(context, '🗑️ 내역이 삭제되었습니다.');
  }

  void _analyzeAssets() {
    int totalSpend = 0; int totalWin = 0;
    for (var r in _records) { totalSpend += (r['spend'] as int? ?? 0); totalWin += (r['win'] as int? ?? 0); }
    UiHelpers.runInterstitialAd(context, () { UiHelpers.showReceiptModal(context, totalSpend, totalWin); }); 
  }
  
  void _resetLedger() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bgGray900,
        title: const Text('초기화', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: const Text('정말 가계부 내역을 전부 초기화하시겠습니까?', style: TextStyle(color: AppColors.textGray300)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('취소', style: TextStyle(color: AppColors.textGray400))),
          TextButton(
            onPressed: () { setState(() { _records.clear(); AppState().ledgerState['records'] = _records; AppState().saveState('lotto_ledger_v1', AppState().ledgerState); }); Navigator.pop(ctx); UiHelpers.showToast(context, '📊 누적 원장 데이터가 완전 초기화되었습니다.'); },
            child: const Text('초기화', style: TextStyle(color: AppColors.red500, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    int totalSpend = 0; int totalWin = 0;
    for (var r in _records) { totalSpend += (r['spend'] as int? ?? 0); totalWin += (r['win'] as int? ?? 0); }
    String formattedSpend = totalSpend.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},');
    String formattedWin = totalWin.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},');

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF1F2937), Color(0xFF111827)], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF374151)), boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 10, offset: Offset(0, 4))]),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('📊 누적 복권 가계부', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textGray300)),
                    GestureDetector(onTap: _resetLedger, child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), decoration: BoxDecoration(color: AppColors.red500.withOpacity(0.1), borderRadius: BorderRadius.circular(4)), child: const Text('초기화', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.red500)))),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.black.withOpacity(0.5), borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.borderGray800)), child: Column(children: [const Text('총 지출액', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textGray500)), const SizedBox(height: 4), Text('${formattedSpend}원', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: Colors.white))]))),
                    const SizedBox(width: 16),
                    Expanded(child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.black.withOpacity(0.5), borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.borderGray800)), child: Column(children: [const Text('총 당첨금', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textGray500)), const SizedBox(height: 4), Text('${formattedWin}원', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: AppColors.accent))]))),
                  ],
                ),
                const SizedBox(height: 16), const Divider(color: Color(0xFF374151), height: 1), const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: TextField(controller: _spendController, keyboardType: TextInputType.number, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold), decoration: InputDecoration(hintText: '지출 금액 (원)', hintStyle: const TextStyle(color: Colors.white30, fontSize: 13), filled: true, fillColor: Colors.black, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.borderGray800))))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: _winController, keyboardType: TextInputType.number, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold), decoration: InputDecoration(hintText: '당첨 금액 (원)', hintStyle: const TextStyle(color: Colors.white30, fontSize: 13), filled: true, fillColor: Colors.black, contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppColors.borderGray800))))),
                  ],
                ),
                const SizedBox(height: 12),
                ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, minimumSize: const Size(double.infinity, 46), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))), onPressed: _addRecord, child: const Text('내역 장부에 수동 등록', style: TextStyle(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 15)))
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          GestureDetector(
            onTap: _analyzeAssets,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF059669), Color(0xFF10B981)], begin: Alignment.centerLeft, end: Alignment.centerRight), borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: const Color(0xFF10B981).withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))]),
              alignment: Alignment.center,
              child: const Text('AI 자산 분석 리포트 보기', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
            ),
          ),
          const SizedBox(height: 16),
          
          _records.isEmpty 
              ? Container(padding: const EdgeInsets.all(32), alignment: Alignment.center, child: const Text('등록된 지출/당첨 내역이 없습니다.', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)))
              : ListView.builder(
                  shrinkWrap: true, physics: const NeverScrollableScrollPhysics(), itemCount: _records.length,
                  itemBuilder: (context, index) {
                    final item = _records[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8), padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: const Color(0xFF111827), borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.borderGray800)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item['date'] ?? '', style: const TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)), const SizedBox(height: 4),
                              Row(children: [Text('지출: ${item['spend'].toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}원', style: const TextStyle(fontSize: 14, color: Colors.red, fontWeight: FontWeight.bold)), const SizedBox(width: 12), Text('당첨: ${item['win'].toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}원', style: const TextStyle(fontSize: 14, color: Colors.blue, fontWeight: FontWeight.bold))])
                            ],
                          ),
                          IconButton(icon: const Icon(Icons.delete, color: Colors.grey, size: 20), onPressed: () => _deleteRecord(index))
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
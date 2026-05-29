import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/app_colors.dart';
import '../core/app_state.dart';
import '../utils/ui_helpers.dart';
import '../main.dart';

class QrTab extends StatefulWidget {
  const QrTab({Key? key}) : super(key: key);
  @override
  State<QrTab> createState() => _QrTabState();
}

class _QrTabState extends State<QrTab> with WidgetsBindingObserver, AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  late final MobileScannerController _scannerController;
  bool _isProcessing = false;
  bool _hasPermission = false;
  
  int _accumulatedSpend = 0; 
  int _accumulatedWin = 0; // 💡 총 당첨금 변수 추가
  int _totalGames = 0;
  
  final Set<String> _scannedUrls = {};
  String _lastScannedUrl = ''; 

  // 💡 [DB 연동 예정] 최신 당첨 번호 모의 데이터 (lotto_tab과 동일)
  final int _latestRound = 1111; 
  final List<int> _latestWinNums = [3, 13, 30, 33, 43, 45]; 
  final int _latestBonusNum = 4;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scannerController = MobileScannerController(facing: CameraFacing.back, detectionSpeed: DetectionSpeed.normal, formats: const [BarcodeFormat.qrCode], returnImage: false);
    _checkPermission();
  }

  Future<void> _checkPermission() async {
    final status = await Permission.camera.request();
    if (mounted) {
      setState(() { _hasPermission = status.isGranted; });
      if (!status.isGranted) { UiHelpers.showToast(context, '⚠️ 카메라 권한이 필요합니다. 기기 설정에서 허용해주세요.'); }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scannerController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_scannerController.value.isInitialized) return;
    if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      _scannerController.stop();
    } else if (state == AppLifecycleState.resumed && _hasPermission) {
      _scannerController.start();
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_isProcessing) return;
    final List<Barcode> barcodes = capture.barcodes;
    if (barcodes.isNotEmpty && barcodes.first.rawValue != null) {
      final String rawValue = barcodes.first.rawValue!;
      if (_scannedUrls.contains(rawValue)) {
        setState(() => _isProcessing = true);
        _scannerController.stop();
        UiHelpers.showToast(context, '⚠️ 이미 확인한 복권입니다.');
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) { setState(() => _isProcessing = false); _scannerController.start(); }
        });
        return; 
      }

      if (rawValue.contains('dhlottery.co.kr')) {
        setState(() => _isProcessing = true);
        _scannerController.stop(); 
        _processLottoQrAndCompare(rawValue); // 💡 비교 엔진으로 전달
      } else {
        setState(() => _isProcessing = true);
        _scannerController.stop();
        UiHelpers.showToast(context, '❌ 올바른 동행복권 QR코드가 아닙니다.');
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) { setState(() => _isProcessing = false); _scannerController.start(); }
        });
      }
    }
  }

  // 💡 [핵심] QR 파싱 및 DB 대조 비교 엔진
  void _processLottoQrAndCompare(String url) {
    try {
      String dataPart = url.contains('?v=') ? url.split('?v=')[1] : url;
      // 정규식을 활용하여 QR 텍스트 해독 (예: 1111m010203040506m...)
      List<String> splitData = dataPart.split(RegExp(r'[mq]')); 
      
      int qrRound = int.tryParse(splitData[0]) ?? 0;
      int currentGameCount = 0;
      int currentWinAmount = 0;

      // 회차가 최신 회차인지 판별
      bool isTargetRound = (qrRound == _latestRound);

      if (splitData.length > 1) {
        for (int i = 1; i < splitData.length; i++) {
          if (splitData[i].length >= 12) {
            currentGameCount++;
            
            // 번호 비교 로직 (해당 회차일 경우만)
            if (isTargetRound) {
              List<int> myNums = [];
              for(int j=0; j<12; j+=2) {
                myNums.add(int.parse(splitData[i].substring(j, j+2)));
              }
              int matchCount = myNums.where((n) => _latestWinNums.contains(n)).length;
              bool hasBonus = myNums.contains(_latestBonusNum);

              // 💡 임시 당첨금 세팅 (실제론 DB 연동)
              if (matchCount == 6) currentWinAmount += 2000000000;
              else if (matchCount == 5 && hasBonus) currentWinAmount += 50000000;
              else if (matchCount == 5) currentWinAmount += 1500000;
              else if (matchCount == 4) currentWinAmount += 50000;
              else if (matchCount == 3) currentWinAmount += 5000;
            }
          }
        }
      }
      
      if (currentGameCount <= 0) currentGameCount = 1;
      int currentSpend = currentGameCount * 1000;

      setState(() {
        _totalGames += currentGameCount;
        _accumulatedSpend += currentSpend;
        _accumulatedWin += currentWinAmount; // 누적 당첨금 기록
        _scannedUrls.add(url);
        _lastScannedUrl = url; 
      });

      if (isTargetRound && currentWinAmount > 0) {
        UiHelpers.fireConfetti(context);
        UiHelpers.showToast(context, '🎉 축하합니다! 당첨금 ${currentWinAmount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}원 발견!');
      } else if (!isTargetRound) {
         UiHelpers.showToast(context, '✅ $currentGameCount게임 스캔 성공 (DB 업데이트 전 회차입니다)');
      } else {
        UiHelpers.showToast(context, '✅ $currentGameCount게임 스캔 성공 (낙첨)');
      }

      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) { setState(() => _isProcessing = false); _scannerController.start(); }
      });
    } catch (e) {
      UiHelpers.showToast(context, '⚠️ QR 코드 분석 중 오류가 발생했습니다.');
      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) { setState(() => _isProcessing = false); _scannerController.start(); }
      });
    }
  }

  void _showSummaryDialog() {
    if (_totalGames == 0) { UiHelpers.showToast(context, '⚠️ 스캔된 복권이 없습니다.'); return; }
    _scannerController.stop(); 

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogCtx) {
        return WillPopScope(
          onWillPop: () async { _resumeScanning(); return true; },
          child: AlertDialog(
            backgroundColor: AppColors.bgGray900,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: AppColors.borderGray800)),
            title: const Text('✅ 복권 스캔 최종 완료', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            content: Column(
              mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('모든 스캔이 완료되었습니다.\n아래 누적 내역을 가계부에 등록하시겠습니까?', style: TextStyle(color: AppColors.textGray300, fontSize: 13, height: 1.4)),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity, padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFF1F2937))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('총 누적 스캔 데이터', style: TextStyle(color: AppColors.textGray500, fontSize: 11, fontWeight: FontWeight.bold)), const SizedBox(height: 8),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('총 확인 게임 수', style: TextStyle(color: Colors.white70, fontSize: 14)), Text('$_totalGames게임', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold))]),
                      const Divider(color: Color(0xFF374151), height: 16),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('총 누적 구매액', style: TextStyle(color: Colors.white70, fontSize: 14)), Text('${_accumulatedSpend.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}원', style: const TextStyle(color: AppColors.red500, fontSize: 18, fontWeight: FontWeight.w900))]),
                      const SizedBox(height: 8),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('총 확인 당첨금', style: TextStyle(color: Colors.white70, fontSize: 14)), Text('${_accumulatedWin.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}원', style: const TextStyle(color: Colors.blueAccent, fontSize: 18, fontWeight: FontWeight.w900))]),
                    ],
                  ),
                ),
              ],
            ),
            actionsAlignment: MainAxisAlignment.spaceEvenly,
            actions: [
              TextButton(onPressed: () { Navigator.pop(dialogCtx); _resumeScanning(); }, child: const Text('닫기 (계속스캔)', style: TextStyle(color: AppColors.textGray500, fontWeight: FontWeight.bold))),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF10B981), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
                onPressed: () {
                  _saveToLedger(_accumulatedSpend, _accumulatedWin); 
                  Navigator.pop(dialogCtx); 
                  UiHelpers.showToast(context, '💰 가계부에 자동 등록되었습니다.');
                  setState(() { _totalGames = 0; _accumulatedSpend = 0; _accumulatedWin = 0; _scannedUrls.clear(); _lastScannedUrl = ''; });
                  _scannerController.start(); 
                  final mainScreenState = context.findAncestorStateOfType<MainScreenState>();
                  if (mainScreenState != null) { mainScreenState.changeTab(3); }
                },
                child: const Text('가계부에 한 번에 등록', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      },
    );
  }

  // 💡 가계부에 당첨금까지 완벽하게 함께 저장되도록 파라미터 업데이트
  void _saveToLedger(int spendAmount, int winAmount) {
    Map<String, dynamic> newRecord = { 'id': DateTime.now().millisecondsSinceEpoch, 'date': DateTime.now().toString().split(' ')[0], 'spend': spendAmount, 'win': winAmount };
    List<dynamic> currentRecords = AppState().ledgerState['records'] ?? [];
    currentRecords.insert(0, newRecord); AppState().ledgerState['records'] = currentRecords; AppState().saveState('lotto_ledger_v1', AppState().ledgerState);
  }

  void _resumeScanning() {
    setState(() { _isProcessing = false; });
    _scannerController.start();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (!_hasPermission) {
      return Container(
        color: AppColors.charcoal,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.qr_code_scanner, size: 64, color: AppColors.textGray500), const SizedBox(height: 16),
              const Text('복권 스캔을 위해 카메라 권한이 필요합니다.', style: TextStyle(color: AppColors.textGray400, fontWeight: FontWeight.bold)), const SizedBox(height: 16),
              ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF34D399)), onPressed: _checkPermission, child: const Text('권한 허용하기', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))),
            ],
          ),
        ),
      );
    }

    return WillPopScope(
      onWillPop: () async {
        final mainScreenState = context.findAncestorStateOfType<MainScreenState>();
        if (mainScreenState != null) { mainScreenState.changeTab(0); return false; }
        return false; 
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            MobileScanner(controller: _scannerController, onDetect: _onDetect, errorBuilder: (context, error) { return const Center(child: Text('카메라 로딩 중 에러가 발생했습니다.', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold))); }),
            CustomPaint(painter: _ScannerOverlayPainter(), child: const SizedBox.expand()),
            Positioned(
              top: 60, left: 0, right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(color: Colors.black.withOpacity(0.8), borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.accent, width: 1)),
                  child: const Text('동행복권 QR코드를 사각형 안에 맞춰주세요', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
            Positioned(
              bottom: 40, left: 24, right: 24,
              child: Column(
                mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_lastScannedUrl.isNotEmpty) ...[
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 5),
                      icon: const Icon(Icons.search, color: Colors.white), label: const Text('🔍 방금 스캔한 복권 당첨확인', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                      onPressed: () async {
                        final Uri uri = Uri.parse(_lastScannedUrl);
                        if (await canLaunchUrl(uri)) { await launchUrl(uri, mode: LaunchMode.externalApplication); } else { UiHelpers.showToast(context, '⚠️ 브라우저를 열 수 없습니다.'); }
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: _totalGames > 0 ? const Color(0xFF10B981) : AppColors.borderGray800, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 5),
                    onPressed: _showSummaryDialog,
                    child: Text(_totalGames > 0 ? '⏹️ 스캔 종료 및 가계부 등록 ($_totalGames게임 누적)' : '스캔 대기 중...', style: TextStyle(color: _totalGames > 0 ? Colors.white : AppColors.textGray500, fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScannerOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.black.withOpacity(0.75);
    final scanAreaSize = size.width * 0.7;
    final rect = Rect.fromCenter(center: Offset(size.width / 2, size.height / 2), width: scanAreaSize, height: scanAreaSize);
    final path = Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height))..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(16)))..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, paint);

    final borderPaint = Paint()..color = const Color(0xFF3B82F6)..style = PaintingStyle.stroke..strokeWidth = 4.0..strokeCap = StrokeCap.round;
    const cornerLength = 30.0;
    canvas.drawLine(rect.topLeft, rect.topLeft + const Offset(cornerLength, 0), borderPaint); canvas.drawLine(rect.topLeft, rect.topLeft + const Offset(0, cornerLength), borderPaint);
    canvas.drawLine(rect.topRight, rect.topRight + const Offset(-cornerLength, 0), borderPaint); canvas.drawLine(rect.topRight, rect.topRight + const Offset(0, cornerLength), borderPaint);
    canvas.drawLine(rect.bottomLeft, rect.bottomLeft + const Offset(cornerLength, 0), borderPaint); canvas.drawLine(rect.bottomLeft, rect.bottomLeft + const Offset(0, -cornerLength), borderPaint);
    canvas.drawLine(rect.bottomRight, rect.bottomRight + const Offset(-cornerLength, 0), borderPaint); canvas.drawLine(rect.bottomRight, rect.bottomRight + const Offset(0, -cornerLength), borderPaint);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
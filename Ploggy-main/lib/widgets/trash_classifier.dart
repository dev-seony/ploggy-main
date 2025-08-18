import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:typed_data';
import '../services/trash_classification_service.dart';

class TrashClassifier extends StatefulWidget {
  @override
  State<TrashClassifier> createState() => _TrashClassifierState();
}

class _TrashClassifierState extends State<TrashClassifier> {
  XFile? _image;
  Uint8List? _imageBytes;
  TrashClassificationResult? _classificationResult;
  bool _isClassifying = false;
  final TrashClassificationService _classificationService = TrashClassificationService();

  @override
  void initState() {
    super.initState();
    _initializeService();
  }

  Future<void> _initializeService() async {
    try {
      await _classificationService.initialize();
    } catch (e) {
      print('서비스 초기화 실패: $e');
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.camera);
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() {
        _image = picked;
        _imageBytes = bytes;
        _classificationResult = null;
      });
      
      // 이미지 분류 실행
      await _classifyImage();
    }
  }

  Future<void> _classifyImage() async {
    if (_imageBytes == null) return;
    
    setState(() {
      _isClassifying = true;
    });
    
    try {
      final result = await _classificationService.classifyImage(_imageBytes!);
      
      setState(() {
        _classificationResult = result;
        _isClassifying = false;
      });
    } catch (e) {
      setState(() {
        _isClassifying = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('이미지 분류 실패: $e')),
      );
    }
  }

  Future<void> _uploadImage() async {
    // TODO: 갤러리에서 이미지 업로드 구현
  }

  String _getDisposalGuide(String label) {
    switch (label.toLowerCase()) {
      case 'glass':
        return '유리류는 깨끗이 씻은 후 투명한 봉투에 담아 배출하세요.';
      case 'metal':
        return '금속류는 깨끗이 씻은 후 압축하여 배출하세요.';
      case 'organics':
        return '음식물류는 물기를 제거하고 전용 봉투에 담아 배출하세요.';
      case 'paper':
        return '종이류는 깨끗하고 평평하게 펴서 묶어 배출하세요.';
      case 'plastic':
        return '플라스틱류는 깨끗이 씻은 후 압축하여 배출하세요.';
      case 'trash':
        return '일반쓰레기는 전용 봉투에 담아 배출하세요.';
      default:
        return '분리수거 방법을 확인해주세요.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (_image != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  _imageBytes!,
                  width: double.infinity,
                  height: 180,
                  fit: BoxFit.cover,
                ),
              )
            else
              Container(
                width: double.infinity,
                height: 180,
                decoration: BoxDecoration(
                  color: Colors.white, // 화이트톤
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey[200]!),
                ),
                child: const Center(child: Text('이미지를 촬영/업로드 해주세요', style: TextStyle(color: Colors.grey))),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: _pickImage,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.lightGreen,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                    ),
                    child: const Text('(재)촬영', style: TextStyle(color: Colors.white, fontSize: 16)),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _uploadImage,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.lightGreen,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      elevation: 0,
                    ),
                    child: const Text('업로드', style: TextStyle(color: Colors.white, fontSize: 16)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            if (_isClassifying)
              Container(
                padding: const EdgeInsets.all(16),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: Colors.lightGreen),
                    SizedBox(width: 16),
                    Text('AI가 이미지를 분석하고 있습니다...', style: TextStyle(fontSize: 16)),
                  ],
                ),
              )
            else if (_classificationResult != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Image.memory(
                          _imageBytes!,
                          width: 56,
                          height: 56,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('AI Classification Result', style: TextStyle(fontSize: 13, color: Colors.grey)),
                            const SizedBox(height: 4),
                            Text(
                              _classificationResult!.topResult.label.toUpperCase(),
                              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '신뢰도: ${_classificationResult!.topResult.confidencePercentage}',
                              style: const TextStyle(fontSize: 14, color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // 상위 3개 결과 표시
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('상위 결과:', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 8),
                        ..._classificationResult!.allResults.take(3).map((result) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(result.label, style: const TextStyle(fontSize: 14)),
                              Text('${result.confidencePercentage}', style: const TextStyle(fontSize: 14, color: Colors.grey)),
                            ],
                          ),
                        )),
                      ],
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 24),
            if (_classificationResult != null)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  children: [
                    Text(
                      '분리수거 유형: ${_classificationResult!.topResult.disposalType}',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.black87),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _getDisposalGuide(_classificationResult!.topResult.label),
                      style: const TextStyle(fontSize: 15, color: Colors.black87),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.lightGreen,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  elevation: 0,
                ),
                child: const Text('저장', style: TextStyle(color: Colors.white, fontSize: 18)),
              ),
            ),
          ],
        ),
      ),
    );
  }
} 
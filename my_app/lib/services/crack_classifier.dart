// lib/services/crack_classifier.dart
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';

class CrackClassifier {
  bool _isModelLoaded = false;
  String? _modelLoadError;

  // قائمة الفئات من ملف labels.txt
  final List<String> _labels = [
    'alligator_crack',
    'bearing',
    'cavity',
    'crack',
    'drainage',
    'efflorescence',
    'expansion_joint',
    'exposed_rebars',
    'graffiti',
    'hollowareas',
    'joint_tape',
    'protective_equipment',
    'restformwork',
    'rockpocket',
    'rust',
    'spalling',
    'unknown',
    'washouts',
    'weathering',
    'wetspot'
  ];

  bool get isModelLoaded => _isModelLoaded;
  String? get modelLoadError => _modelLoadError;

  Future<void> loadModel() async {
    try {
      // محاكاة تحميل الموديل
      await Future.delayed(Duration(seconds: 2));

      _isModelLoaded = true;
      _modelLoadError = null;

      if (kDebugMode) {
        print('✅ Model simulation loaded successfully');
        print('✅ Available classes: $_labels');
      }
    } catch (e, stackTrace) {
      _isModelLoaded = false;
      _modelLoadError = 'Error loading model: $e\n$stackTrace';
      if (kDebugMode) {
        print('❌ Exception loading model: $_modelLoadError');
      }
    }
  }

  Future<String> classifyImage(File imageFile) async {
    if (!_isModelLoaded) {
      await loadModel();
    }

    if (!_isModelLoaded) {
      throw Exception('Model not loaded: $_modelLoadError');
    }

    try {
      // محاكاة معالجة الصورة
      await Future.delayed(Duration(seconds: 3));

      // محاكاة نتيجة الموديل
      // هنا يمكنك إضافة منطق حقيقي لاحقاً

      // اختيار عشوائي (للتوضيح فقط)
      final random = Random();
      String label;
      double confidence;

      // نسبة 80% أن تكون هناك شقوق
      if (random.nextDouble() < 0.8) {
        List<String> crackTypes = ['crack', 'alligator_crack', 'spalling'];
        label = crackTypes[random.nextInt(crackTypes.length)];
        confidence = 70 + random.nextDouble() * 25; // 70-95%
      } else {
        List<String> otherTypes =
            _labels.where((l) => !l.contains('crack')).toList();
        label = otherTypes[random.nextInt(otherTypes.length)];
        confidence = 60 + random.nextDouble() * 30; // 60-90%
      }

      if (kDebugMode) {
        print(
            '✅ Simulated recognition: $label (${confidence.toStringAsFixed(2)}%)');
      }

      // تحويل النتيجة إلى Arabic
      return _translateToArabic(label);
    } catch (e, stackTrace) {
      if (kDebugMode) {
        print('❌ Error classifying image: $e\n$stackTrace');
      }
      return 'خطأ في التحليل';
    }
  }

  String _translateToArabic(String englishLabel) {
    final translations = {
      'alligator_crack': 'شقوق متشعبة',
      'crack': 'شقوق',
      'severe': 'شقوق خطيرة',
      'moderate': 'شقوق متوسطة',
      'slight': 'شقوق بسيطة',
      'none': 'لا توجد شقوق',
      'unknown': 'غير معروف',
      'spalling': 'تقشر الخرسانة',
      'rust': 'صدأ',
      'efflorescence': 'تبلور الأملاح',
      'graffiti': 'كتابات على الجدران',
      'wetspot': 'بقع رطوبة',
      'weathering': 'تآكل',
      'washouts': 'تعرية',
      'bearing': 'تحمل',
      'cavity': 'تجويف',
      'drainage': 'تصريف',
      'expansion_joint': 'مفصل تمدد',
      'exposed_rebars': 'حديد مسلح مكشوف',
      'hollowareas': 'مناطق مجوفة',
      'joint_tape': 'شريط مفاصل',
      'protective_equipment': 'معدات وقائية',
      'restformwork': 'قوالب باقية',
      'rockpocket': 'جيب صخري',
    };

    // تحويل إلى lowercase وإزالة أي فواصل إضافية
    String cleanLabel = englishLabel.toLowerCase().trim();

    return translations[cleanLabel] ?? cleanLabel;
  }

  void dispose() {
    _isModelLoaded = false;
    _modelLoadError = null;
  }
}

// بداية home_screen.dart
// في بداية الملف
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'crack_classifier.dart';
import 'welcome_screen.dart';
import 'auth_service.dart';
import 'screens/chat_screen.dart';

// باقي الكود كما هو...

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final AuthService _authService = AuthService();
  final ImagePicker _picker = ImagePicker();
  final CrackClassifier _classifier = CrackClassifier();
  Map<String, dynamic>? _userData;
  bool _isLoading = true;
  bool _isModelLoading = false;
  File? _capturedImage;
  String? _classification;
  bool _isClassifying = false;

  // تعريف الألوان المخصصة
  static const Color kPrimaryColor = Color(0xFF0D1B2A);
  static const Color kButtonColor = Color(0xFF1B5E20);
  static const Color kAccentColor = Color(0xFF389240);
  static const Color kMainColor = Color(0xFF6366F1);

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _initModel();
  }

  Future<void> _loadUserData() async {
    final currentUser = _authService.getCurrentUser();

    if (currentUser == null) {
      print('🔐 No user logged in, redirecting to WelcomeScreen');
      if (mounted) {
        await Future.delayed(Duration.zero);
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const WelcomeScreen()),
        );
      }
      return;
    }

    print('👤 User logged in: ${currentUser.uid}');

    try {
      final userData = await _authService.getUserData(currentUser.uid);

      if (userData.isEmpty) {
        print('⚠️ لا توجد بيانات للمستخدم في Firestore');
      } else {
        print('📊 تم جلب بيانات المستخدم');
      }

      setState(() {
        _userData = userData;
        _isLoading = false;
      });
    } catch (e) {
      print("Error loading user data: $e");
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _initModel() {
    setState(() {
      _isModelLoading = true;
    });
    
    _classifier.loadModel().then((_) {
      if (mounted) {
        setState(() {
          _isModelLoading = false;
        });
        
        if (!_classifier.isModelLoaded) {
          final err = _classifier.modelLoadError ?? 'Unknown error loading model';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Model load failed: ${err.split('\n').first}'),
              duration: const Duration(seconds: 6),
            ),
          );
        } else {
          debugPrint('Classifier model loaded and ready.');
        }
      }
    });
  }

  Future<void> _openCamera() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        preferredCameraDevice: CameraDevice.rear,
      );

      if (image != null && mounted) {
        await _processImage(File(image.path));
      }
    } catch (e) {
      print("Error opening camera: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطأ في فتح الكاميرا: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _openGallery() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (image != null && mounted) {
        await _processImage(File(image.path));
      }
    } catch (e) {
      print("Error picking image from gallery: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ في استيراد الصورة: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _processImage(File imageFile) async {
    try {
      setState(() {
        _capturedImage = imageFile;
        _classification = null;
        _isClassifying = true;
      });

      // Classify the image
      final result = await _classifier.classifyImage(imageFile);
      if (!mounted) return;
      
      setState(() {
        _classification = result;
        _isClassifying = false;
      });

      // عرض النتيجة
      _showPredictionResult(result, imageFile.path);

    } catch (classifyError) {
      if (mounted) {
        setState(() {
          _isClassifying = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ في تحليل الصورة: $classifyError'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Color _getClassificationColor(String classification) {
    switch (classification.toLowerCase()) {
      case 'extremely':
        return Colors.red;
      case 'severe':
        return Colors.orange;
      case 'moderate':
        return Colors.yellow.shade700;
      case 'slightly':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  void _showPredictionResult(String prediction, String imagePath) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('نتيجة تحليل التشققات'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_capturedImage != null)
              Container(
                height: 200,
                width: 200,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  image: DecorationImage(
                    image: FileImage(_capturedImage!),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _getClassificationColor(prediction).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: _getClassificationColor(prediction),
                  width: 2,
                ),
              ),
              child: Text(
                'التصنيف: ${prediction.toUpperCase()}',
                style: TextStyle(
                  fontSize: 16,
                  color: _getClassificationColor(prediction),
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'هل تريد فتح المحادثة مع الذكاء الاصطناعي لمناقشة النتيجة؟',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إغلاق'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _openChatWithImage(imagePath, prediction);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: kMainColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('فتح المحادثة'),
          ),
        ],
      ),
    );
  }

  void _openChatWithImage(String imagePath, String prediction) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatBotScreen(
          imagePath: imagePath,
        ),
      ),
    );
  }

  void _openChatBot() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ChatBotScreen(),
      ),
    );
  }

  Future<void> _signOut() async {
    try {
      await _authService.signOut();
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const WelcomeScreen()),
        );
      }
    } catch (e) {
      print("Error signing out: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('خطأ في تسجيل الخروج: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _classifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final screenWidth = MediaQuery.of(context).size.width;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLogoPlaceholder(120),
              const SizedBox(height: 40),
              const CircularProgressIndicator(color: kMainColor),
              const SizedBox(height: 40),
              const Text('جاري تحميل بياناتك...'),
              if (_isModelLoading) ...[
                const SizedBox(height: 20),
                const Text('جاري تحميل نموذج الذكاء الاصطناعي...'),
              ],
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.white,
      drawer: Drawer(
        width: 320,
        child: Container(
          color: Colors.white,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 180,
                decoration: BoxDecoration(
                  color: kMainColor.withOpacity(0.05),
                  border: Border(
                    bottom: BorderSide(color: kMainColor, width: 2),
                  ),
                ),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _buildLogoPlaceholder(80),
                      const SizedBox(height: 15),
                      const Text(
                        'Crack Vision',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF242633),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 25.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: kMainColor.withOpacity(0.1),
                      child: Icon(
                        Icons.person,
                        size: 35,
                        color: kMainColor,
                      ),
                    ),
                    const SizedBox(height: 15),
                    Text(
                      _userData?['fullName'] ?? 'المستخدم',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      _userData?['email'] ?? '',
                      style: const TextStyle(
                        fontSize: 14,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Divider(color: Colors.black26, height: 1),
              const SizedBox(height: 10),
              Column(
                children: [
                  ListTile(
                    leading: Icon(Icons.person_outline,
                        color: kMainColor, size: 26),
                    title: const Text('الملف الشخصي',
                        style: TextStyle(
                            fontSize: 16, color: Colors.black87)),
                    trailing: const Icon(Icons.arrow_forward_ios,
                        size: 16, color: Colors.grey),
                    onTap: () {},
                  ),
                  ListTile(
                    leading: Icon(Icons.photo_library,
                        color: kMainColor, size: 26),
                    title: const Text('الصور المحفوظة',
                        style: TextStyle(
                            fontSize: 16, color: Colors.black87)),
                    trailing: const Icon(Icons.arrow_forward_ios,
                        size: 16, color: Colors.grey),
                    onTap: () {},
                  ),
                  ListTile(
                    leading: Icon(Icons.assessment,
                        color: kMainColor, size: 26),
                    title: const Text('التقارير',
                        style: TextStyle(
                            fontSize: 16, color: Colors.black87)),
                    trailing: const Icon(Icons.arrow_forward_ios,
                        size: 16, color: Colors.grey),
                    onTap: () {},
                  ),
                  ListTile(
                    leading: Icon(Icons.settings,
                        color: kMainColor, size: 26),
                    title: const Text('الإعدادات',
                        style: TextStyle(
                            fontSize: 16, color: Colors.black87)),
                    trailing: const Icon(Icons.arrow_forward_ios,
                        size: 16, color: Colors.grey),
                    onTap: () {},
                  ),
                  ListTile(
                    leading: Icon(Icons.help_outline,
                        color: kMainColor, size: 26),
                    title: const Text('مساعدة',
                        style: TextStyle(
                            fontSize: 16, color: Colors.black87)),
                    trailing: const Icon(Icons.arrow_forward_ios,
                        size: 16, color: Colors.grey),
                    onTap: () {},
                  ),
                ],
              ),
              const Spacer(),
              Container(
                margin:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: ElevatedButton.icon(
                  onPressed: _signOut,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        vertical: 15, horizontal: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  icon: const Icon(Icons.logout, size: 22),
                  label: const Text(
                    'تسجيل الخروج',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 2,
        iconTheme: IconThemeData(color: kMainColor, size: 28),
        title: Row(
          children: [
            _buildLogoPlaceholder(35),
            const SizedBox(width: 10),
            const Text(
              'Crack Vision',
              style: TextStyle(
                color: Color(0xFF242633),
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        actions: [
          if (_classifier.isModelLoaded)
            Container(
              padding: const EdgeInsets.all(8),
              child: const Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 20,
              ),
            ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () {},
            color: kMainColor,
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildLogoPlaceholder(120),
                  const SizedBox(height: 40),
                  
                  // عرض حالة تحميل النموذج
                  if (_isModelLoading) ...[
                    const CircularProgressIndicator(color: kMainColor),
                    const SizedBox(height: 20),
                    const Text('جاري تحميل نموذج الذكاء الاصطناعي...'),
                    const SizedBox(height: 40),
                  ],
                  
                  // عرض حالة عدم تحميل النموذج
                  if (!_classifier.isModelLoaded && !_isModelLoading) ...[
                    Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: Colors.orange[50],
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.orange),
                      ),
                      child: const Text(
                        'النموذج غير متاح حالياً',
                        style: TextStyle(
                          color: Colors.orange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                  
                  // دائرة التصوير الرئيسية
                  if (_classifier.isModelLoaded)
                  GestureDetector(
                    onTap: _openCamera,
                    child: Container(
                      width: min(screenHeight * 0.28, 280),
                      height: min(screenHeight * 0.28, 280),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            kMainColor.withOpacity(0.2),
                            kMainColor.withOpacity(0.1),
                            Colors.transparent,
                          ],
                          stops: const [0.1, 0.3, 1.0],
                        ),
                        border: Border.all(
                            color: kMainColor, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: kMainColor.withOpacity(0.3),
                            blurRadius: 25,
                            spreadRadius: 3,
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  kMainColor,
                                  const Color(0xFF8183F4),
                                  Colors.transparent,
                                ],
                                stops: const [0.1, 0.3, 1.0],
                              ),
                            ),
                          ),
                          Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: min(screenHeight * 0.16, 160),
                                  height: min(screenHeight * 0.16, 160),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
                                      colors: [
                                        kMainColor,
                                        const Color(0xFF8183F4),
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: kMainColor.withOpacity(0.5),
                                        blurRadius: 15,
                                        spreadRadius: 5,
                                      ),
                                    ],
                                  ),
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      Opacity(
                                        opacity: 0.2,
                                        child: _buildLogoPlaceholder(70),
                                      ),
                                      const Icon(
                                        Icons.camera_alt,
                                        color: Colors.white,
                                        size: 65,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'اضغط للتصوير',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Positioned.fill(
                            child: TweenAnimationBuilder(
                              tween: Tween<double>(begin: 0, end: 2 * pi),
                              duration: const Duration(seconds: 3),
                              builder: (context, value, child) {
                                return CustomPaint(
                                  painter: _CirclePainter(value),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  // مسافة بين دائرة التصوير وزر الاستيراد
                  const SizedBox(height: 40),
                  
                  // زر استيراد الصورة من المعرض - تحت دائرة التصوير
                  Container(
                    width: 280,
                    height: 56,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: _classifier.isModelLoaded ? kMainColor : kMainColor.withOpacity(0.5),
                        width: 2,
                      ),
                      boxShadow: _classifier.isModelLoaded ? [
                        BoxShadow(
                          color: kMainColor.withOpacity(0.2),
                          blurRadius: 10,
                          spreadRadius: 2,
                          offset: const Offset(0, 3),
                        ),
                      ] : [],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(28),
                      child: InkWell(
                        onTap: _classifier.isModelLoaded ? _openGallery : null,
                        borderRadius: BorderRadius.circular(28),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.photo_library,
                              color: _classifier.isModelLoaded ? kMainColor : kMainColor.withOpacity(0.5),
                              size: 26,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _classifier.isModelLoaded ? 'استيراد صورة من المعرض' : 'انتظر تحميل النموذج',
                              style: TextStyle(
                                color: _classifier.isModelLoaded ? kMainColor : kMainColor.withOpacity(0.5),
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // عرض الصورة الملتقطة والنتيجة
                  if (_capturedImage != null) ...[
                    Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(bottom: 30),
                          child: Image.file(
                            _capturedImage!,
                            height: 180,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) => Container(
                              height: 120,
                              alignment: Alignment.center,
                              child: const Text(
                                '— خطأ بعرض الصورة —',
                                style: TextStyle(color: Colors.black26),
                              ),
                            ),
                          ),
                        ),
                        if (_isClassifying)
                          const CircularProgressIndicator()
                        else if (_classification != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: _getClassificationColor(_classification!),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              _classification!.toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                  
                  // نص توضيحي
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40.0),
                    child: Text(
                      _classifier.isModelLoaded
                          ? 'التقط صورة جديدة أو اختر صورة من معرض هاتفك لتحليل التشققات'
                          : 'جاري تحميل نموذج الذكاء الاصطناعي، يرجى الانتظار...',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: 15,
                        height: 1.5,
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 30),
                ],
              ),
            ),
            
            // زر المحادثة مع الذكاء الاصطناعي
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    kMainColor,
                    const Color(0xFF8183F4),
                  ],
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: kMainColor.withOpacity(0.3),
                    blurRadius: 15,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: _openChatBot,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Container(
                          width: 65,
                          height: 65,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.smart_toy,
                            color: Colors.white,
                            size: 32,
                          ),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'محادثة مع الذكاء الاصطناعي',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                'اسأل عن التشققات، التحليل، والحلول',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.white.withOpacity(0.9),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_forward_ios,
                            color: Colors.white,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildLogoPlaceholder(double size) {
    return Image.asset(
      'assets/logo.png',
      width: size * 1.20,
      height: size * 1.20,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: kMainColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(size / 4),
        ),
        child: const Icon(
          Icons.remove_red_eye_outlined,
          size: 60,
          color: Color(0xFF6366F1),
        ),
      ),
    );
  }
}

class _CirclePainter extends CustomPainter {
  final double angle;

  _CirclePainter(this.angle);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF6366F1).withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 5;

    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, angle, 1.0, false, paint);

    final dotPaint = Paint()
      ..color = const Color(0xFF6366F1).withOpacity(0.5)
      ..style = PaintingStyle.fill;

    for (int i = 0; i < 8; i++) {
      final dotAngle = angle + (i * (2 * pi / 8));
      final dotX = center.dx + radius * cos(dotAngle);
      final dotY = center.dy + radius * sin(dotAngle);
      canvas.drawCircle(Offset(dotX, dotY), 2, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

class ChatBotScreen extends StatefulWidget {
  final String? imagePath;

  const ChatBotScreen({super.key, this.imagePath});

  @override
  State<ChatBotScreen> createState() => _ChatBotScreenState();
}

class _ChatBotScreenState extends State<ChatBotScreen> {
  final TextEditingController _messageController = TextEditingController();
  final List<ChatMessage> _messages = [];
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = false;
  File? _capturedImage;

  @override
  void initState() {
    super.initState();
    _addWelcomeMessage();

    // إذا كان هناك صورة مرسلة من الشاشة الرئيسية
    if (widget.imagePath != null) {
      _capturedImage = File(widget.imagePath!);
      _addImageMessage();
    }
  }

  void _addWelcomeMessage() {
    _messages.add(ChatMessage(
      text:
          'مرحباً! أنا مساعد Crack Vision الذكي. يمكنني مساعدتك في:\n\n🔍 تحليل صور التشققات\n📊 تفسير نتائج التحليل\n💡 تقديم نصائح للإصلاح\n❓ الإجابة على أسئلتك التقنية\n\nكيف يمكنني مساعدتك اليوم؟',
      isUser: false,
      time: DateTime.now(),
      imageFile: null,
    ));
  }

  void _addImageMessage() {
    if (_capturedImage != null) {
      setState(() {
        _messages.add(ChatMessage(
          text: '📸 قمت بالتقاط صورة للتحليل',
          isUser: true,
          time: DateTime.now(),
          imageFile: _capturedImage,
        ));
      });
      _simulateAIResponse('لقد قمت بالتقاط صورة للتحليل');
    }
  }

  Future<void> _openCamera() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        preferredCameraDevice: CameraDevice.rear,
      );

      if (image != null && mounted) {
        setState(() {
          _capturedImage = File(image.path);
        });

        // إضافة الصورة إلى المحادثة
        _addImageMessage();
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

  void _sendMessage() {
    if (_messageController.text.trim().isEmpty) return;

    final message = _messageController.text;
    _messageController.clear();

    setState(() {
      _messages.add(ChatMessage(
        text: message,
        isUser: true,
        time: DateTime.now(),
        imageFile: null,
      ));
      _isLoading = true;
    });

    _simulateAIResponse(message);
  }

  void _simulateAIResponse(String userMessage) {
    Future.delayed(const Duration(seconds: 1), () {
      String response = _getAIResponse(userMessage);

      setState(() {
        _messages.add(ChatMessage(
          text: response,
          isUser: false,
          time: DateTime.now(),
          imageFile: null,
        ));
        _isLoading = false;
      });
    });
  }

  String _getAIResponse(String message) {
    message = message.toLowerCase();

    if (message.contains('مرحبا') || message.contains('اهلا')) {
      return 'مرحباً بك! كيف يمكنني مساعدتك في تحليل التشققات اليوم؟';
    }

    if (message.contains('تشقق') || message.contains('شرخ')) {
      if (_capturedImage != null) {
        return 'بناءً على تحليل الصورة التي التقطتها، أرى:\n\n'
            '🔴 **التشققات الخطيرة**: \n'
            '- تشققات بعرض أكبر من 3 مم\n'
            '- تشققات متقاطعة\n'
            '- تشققات في الأعمدة الأساسية\n\n'
            '🟡 **التشققات المتوسطة**:\n'
            '- تشققات بعرض 1-3 مم\n'
            '- تشققات في الجدران غير الحاملة\n'
            '- تشققات سطحية\n\n'
            '🟢 **التشققات السطحية**:\n'
            '- تشققات بعرض أقل من 1 مم\n'
            '- تشققات في طبقة البياض\n'
            '- تشققات نتيجة الانكماش\n\n'
            'الصورة التي التقطتها توضح حالة متوسطة، هل تريد تحليلاً أكثر تفصيلاً؟';
      } else {
        return 'بناءً على تحليل الصورة، يمكنني تحديد:\n\n'
            '🔴 **التشققات الخطيرة**: \n'
            '- تشققات بعرض أكبر من 3 مم\n'
            '- تشققات متقاطعة\n'
            '- تشققات في الأعمدة الأساسية\n\n'
            '🟡 **التشققات المتوسطة**:\n'
            '- تشققات بعرض 1-3 مم\n'
            '- تشققات في الجدران غير الحاملة\n'
            '- تشققات سطحية\n\n'
            '🟢 **التشققات السطحية**:\n'
            '- تشققات بعرض أقل من 1 مم\n'
            '- تشققات في طبقة البياض\n'
            '- تشققات نتيجة الانكماش\n\n'
            'ما نوع التشققات الذي ترغب في معرفة المزيد عنه؟';
      }
    }

    if (message.contains('اصلاح') || message.contains('إصلاح')) {
      return 'لإصلاح التشققات:\n\n'
          '**للشقوق الصغيرة (أقل من 1 مم)**:\n'
          '1. تنظيف التشقوق من الغبار\n'
          '2. استخدام معجون التشققات\n'
          '3. صنفرة السطح\n'
          '4. طلاء نهائي\n\n'
          '**للشقوق المتوسطة (1-3 مم)**:\n'
          '1. توسيع التشقوق بشكل حرف V\n'
          '2. تنظيف بالهواء المضغوط\n'
          '3. ملء بمونة إصلاح خاصة\n'
          '4. معالجة سطحية\n\n'
          '**للشقوق الكبيرة (أكثر من 3 مم)**:\n'
          '⛔ **يجب استشارة مهندس إنشائي**\n'
          '1. تقييم الهيكل الإنشائي\n'
          '2. حقن الإيبوكسي\n'
          '3. تقوية بالحديد أو الكربون\n'
          '4. مراقبة مستمرة\n\n'
          'هل تحتاج لمزيد من التفاصيل؟';
    }

    if (message.contains('خطير') || message.contains('خطر')) {
      return '⚠️ **علامات الخطر في التشققات**:\n\n'
          '1. **عرض التشقوق**: أكثر من 3 مم\n'
          '2. **اتساع مستمر**: يزداد عرض التشقوق مع الوقت\n'
          '3. **تشققات متقاطعة**: تشكل أنماط X أو #\n'
          '4. **في الأعمدة**: خاصة في الطوابق السفلية\n'
          '5. **في الكمرات**: فوق النوافذ والأبواب\n'
          '6. **في الأساسات**: تشققات في القواعد\n\n'
          '📞 **نصيحة**: إذا لاحظت أي من هذه العلامات، يرجى الاتصال بمهندس إنشائي فوراً.';
    }

    if (message.contains('سعر') || message.contains('تكلفة')) {
      return '**التكاليف التقريبية للإصلاح**:\n\n'
          '🟢 **إصلاحات بسيطة**: 500-2000 جنيه\n'
          '🔵 **إصلاحات متوسطة**: 2000-10000 جنيه\n'
          '🔴 **إصلاحات كبيرة**: 10000-50000+ جنيه\n\n'
          '**العوامل المؤثرة في السعر**:\n'
          '- حجم وموقع التشقوق\n'
          '- مواد الإصلاح المستخدمة\n'
          '- تكاليف العمالة\n'
          '- أدوات ومعدات خاصة\n'
          '- تكاليف التصميم الإنشائي\n\n'
          'هل لديك صورة محددة لأعطيك تقييماً أدق؟';
    }

    if (message.contains('شكرا') || message.contains('ممتاز')) {
      return 'شكراً لك! سعيد بمساعدتك. هل لديك أي استفسارات أخرى عن التشققات أو التحليل الإنشائي؟ 😊';
    }

    // رد افتراضي
    return 'أفهم أنك تريد معرفة: "$message"\n\n'
        'كمساعد الذكاء الاصطناعي لتحليل التشققات، يمكنني مساعدتك في:\n\n'
        '1. **تحليل صور التشققات**\n'
        '2. **تحديد مستوى الخطورة**\n'
        '3. **اقتراح حلول الإصلاح**\n'
        '4. **تقدير التكاليف التقريبية**\n'
        '5. **الإجابة على استفساراتك الإنشائية**\n\n'
        'هل يمكنك توضيح سؤالك أكثر أو رفع صورة للتشققات؟';
  }

  void _showQuickQuestions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'أسئلة سريعة',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                _QuickQuestionButton(
                  text: 'ما خطورة هذا التشقوق؟',
                  onTap: () {
                    Navigator.pop(context);
                    _messageController.text = 'ما خطورة هذا التشقوق؟';
                    _sendMessage();
                  },
                ),
                _QuickQuestionButton(
                  text: 'كيف أصلح التشقوق؟',
                  onTap: () {
                    Navigator.pop(context);
                    _messageController.text = 'كيف أصلح التشقوق؟';
                    _sendMessage();
                  },
                ),
                _QuickQuestionButton(
                  text: 'كم تكلفة الإصلاح؟',
                  onTap: () {
                    Navigator.pop(context);
                    _messageController.text = 'كم تكلفة الإصلاح؟';
                    _sendMessage();
                  },
                ),
                _QuickQuestionButton(
                  text: 'متى يجب استدعاء مهندس؟',
                  onTap: () {
                    Navigator.pop(context);
                    _messageController.text = 'متى يجب استدعاء مهندس؟';
                    _sendMessage();
                  },
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _copyToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم نسخ النص'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.smart_toy, color: Color(0xFF6366F1)),
            SizedBox(width: 10),
            Text(
              'Chat Vision AI',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF242633),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 1,
        actions: [
          IconButton(
            icon: const Icon(Icons.lightbulb_outline),
            onPressed: _showQuickQuestions,
            tooltip: 'أسئلة سريعة',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              reverse: false,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                return ChatBubble(
                  message: message,
                  onCopy: () => _copyToClipboard(message.text),
                );
              },
            ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  SizedBox(width: 50),
                  Text(
                    'Chat Vision AI',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  SizedBox(width: 10),
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ],
              ),
            ),
          _MessageInput(
            controller: _messageController,
            onSend: _sendMessage,
            onCamera: _openCamera,
          ),
        ],
      ),
    );
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime time;
  final File? imageFile;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.time,
    this.imageFile,
  });
}

class ChatBubble extends StatelessWidget {
  final ChatMessage message;
  final VoidCallback onCopy;

  const ChatBubble({
    super.key,
    required this.message,
    required this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        margin: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: message.isUser
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: message.isUser
                  ? MainAxisAlignment.end
                  : MainAxisAlignment.start,
              children: [
                if (!message.isUser)
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6366F1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(
                      Icons.smart_toy,
                      color: Colors.white,
                      size: 16,
                    ),
                  ),
                if (!message.isUser) const SizedBox(width: 8),
                Text(
                  message.isUser ? 'أنت' : 'Chat Vision AI',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color:
                    message.isUser ? const Color(0xFF6366F1) : Colors.grey[100],
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(20),
                  topRight: const Radius.circular(20),
                  bottomLeft: Radius.circular(message.isUser ? 20 : 0),
                  bottomRight: Radius.circular(message.isUser ? 0 : 20),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (message.imageFile != null)
                    Column(
                      children: [
                        Container(
                          height: 200,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFF6366F1).withOpacity(0.3),
                              width: 2,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.file(
                              message.imageFile!,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                color: Colors.grey[200],
                                child: const Center(
                                  child: Icon(
                                    Icons.broken_image,
                                    color: Colors.grey,
                                    size: 50,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                    ),
                  Text(
                    message.text,
                    style: TextStyle(
                      fontSize: 16,
                      color: message.isUser ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${message.time.hour}:${message.time.minute.toString().padLeft(2, '0')}',
                        style: TextStyle(
                          fontSize: 12,
                          color: message.isUser
                              ? Colors.white70
                              : Colors.grey[600],
                        ),
                      ),
                      if (!message.isUser)
                        IconButton(
                          icon: Icon(
                            Icons.content_copy,
                            size: 16,
                            color: message.isUser
                                ? Colors.white70
                                : Colors.grey[600],
                          ),
                          onPressed: onCopy,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                    ],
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

class _MessageInput extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback onCamera;

  const _MessageInput({
    required this.controller,
    required this.onSend,
    required this.onCamera,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Colors.grey[300]!),
        ),
      ),
      child: Row(
        children: [
          // زر الكاميرا - أصبح زر الكاميرا الرئيسي
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF6366F1),
              borderRadius: BorderRadius.circular(25),
            ),
            child: IconButton(
              icon: const Icon(Icons.camera_alt, color: Colors.white),
              onPressed: onCamera,
              tooltip: 'التقاط صورة',
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              decoration: InputDecoration(
                hintText: 'اكتب رسالتك هنا...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey[100],
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 15,
                ),
              ),
              maxLines: null,
              onSubmitted: (_) => onSend(),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF6366F1),
              borderRadius: BorderRadius.circular(25),
            ),
            child: IconButton(
              icon: const Icon(Icons.send, color: Colors.white),
              onPressed: onSend,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickQuestionButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;

  const _QuickQuestionButton({
    required this.text,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF6366F1).withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.3)),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: Color(0xFF6366F1),
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

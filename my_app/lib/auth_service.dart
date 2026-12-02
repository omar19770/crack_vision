import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // دالة إنشاء حساب
  Future<Map<String, dynamic>> signUpWithData({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      print('📝 محاولة إنشاء حساب: $email');
      
      if (password.length < 6) {
        return {
          'success': false,
          'message': 'كلمة المرور يجب أن تكون 6 أحرف على الأقل'
        };
      }

      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = userCredential.user;
      if (user == null) {
        return {'success': false, 'message': 'فشل في إنشاء المستخدم'};
      }

      print('✅ تم إنشاء المستخدم: ${user.uid}');

      // حفظ البيانات في Firestore
      await _firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'fullName': fullName.trim(),
        'email': email.trim(),
        'createdAt': DateTime.now().toString(),
        'lastLogin': DateTime.now().toString(),
        'profileImage': '',
      });

      print('✅ تم حفظ البيانات في Firestore');

      // الخيار 1: تسجيل الدخول تلقائياً بعد الإنشاء
      // await user.reload();
      // return {
      //   'success': true,
      //   'message': 'تم إنشاء الحساب وتسجيل الدخول تلقائياً',
      //   'user': user,
      // };

      // الخيار 2: عدم تسجيل الدخول تلقائياً
      await _auth.signOut(); // تسجيل الخروج بعد الإنشاء
      return {
        'success': true,
        'message': 'تم إنشاء الحساب بنجاح. الرجاء تسجيل الدخول',
        'user': user,
      };
      
    } on FirebaseAuthException catch (e) {
      print('🔥 Firebase Auth Exception: ${e.code} - ${e.message}');
      
      String errorMessage;
      switch (e.code) {
        case 'email-already-in-use':
          errorMessage = 'البريد الإلكتروني مستخدم بالفعل';
          break;
        case 'invalid-email':
          errorMessage = 'البريد الإلكتروني غير صالح';
          break;
        case 'weak-password':
          errorMessage = 'كلمة المرور ضعيفة';
          break;
        case 'operation-not-allowed':
          errorMessage = 'مصادقة البريد الإلكتروني غير مفعلة';
          break;
        case 'network-request-failed':
          errorMessage = 'فشل في الاتصال بالإنترنت';
          break;
        default:
          errorMessage = 'خطأ في المصادقة: ${e.message}';
      }
      
      return {'success': false, 'message': errorMessage};
      
    } catch (e) {
      print('❌ Unknown error: $e');
      return {
        'success': false,
        'message': 'حدث خطأ غير متوقع'
      };
    }
  }

  // دالة تسجيل الدخول
  Future<Map<String, dynamic>> signInWithData({
    required String email,
    required String password,
  }) async {
    try {
      print('🔑 محاولة تسجيل الدخول: $email');
      
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final user = userCredential.user;
      if (user == null) {
        return {'success': false, 'message': 'فشل في تسجيل الدخول'};
      }

      print('✅ تم تسجيل الدخول: ${user.uid}');

      // تحديث lastLogin
      try {
        await _firestore.collection('users').doc(user.uid).update({
          'lastLogin': DateTime.now().toString(),
        });
      } catch (e) {
        print('⚠️ خطأ في تحديث lastLogin: $e');
      }

      return {
        'success': true,
        'message': 'تم تسجيل الدخول بنجاح',
        'user': user,
      };
      
    } on FirebaseAuthException catch (e) {
      print('🔥 Firebase Auth Exception: ${e.code}');
      
      String errorMessage;
      switch (e.code) {
        case 'user-not-found':
          errorMessage = 'لم يتم العثور على حساب بهذا البريد';
          break;
        case 'wrong-password':
          errorMessage = 'كلمة المرور غير صحيحة';
          break;
        case 'invalid-email':
          errorMessage = 'البريد الإلكتروني غير صالح';
          break;
        case 'user-disabled':
          errorMessage = 'تم تعطيل هذا الحساب';
          break;
        case 'too-many-requests':
          errorMessage = 'تم محاولة الدخول مرات عديدة';
          break;
        default:
          errorMessage = 'خطأ في تسجيل الدخول: ${e.message}';
      }
      
      return {'success': false, 'message': errorMessage};
      
    } catch (e) {
      print('❌ Unknown error in signIn: $e');
      print('❌ Error type: ${e.runtimeType}');
      
      // إصلاح خطأ Pigeon
      if (e.toString().contains('PigeonUserDetails')) {
        print('⚠️ تجاهل خطأ Pigeon...');
        final currentUser = _auth.currentUser;
        if (currentUser != null) {
          return {
            'success': true,
            'message': 'تم تسجيل الدخول بنجاح',
            'user': currentUser,
          };
        }
      }
      
      return {
        'success': false,
        'message': 'حدث خطأ غير متوقع في تسجيل الدخول'
      };
    }
  }

  // دالة للتحقق إذا كان المستخدم مسجل دخول
  Future<bool> isLoggedIn() async {
    return _auth.currentUser != null;
  }

  User? getCurrentUser() {
    return _auth.currentUser;
  }

  Future<void> signOut() async {
    await _auth.signOut();
    print('✅ تم تسجيل الخروج');
  }

  Future<Map<String, dynamic>> getUserData(String uid) async {
    try {
      DocumentSnapshot userDoc = await _firestore.collection('users').doc(uid).get();
      if (userDoc.exists) {
        final data = userDoc.data();
        if (data != null && data is Map) {
          return Map<String, dynamic>.from(data);
        }
      }
      return {};
    } catch (e) {
      print('Error getting user data: $e');
      return {};
    }
  }
}
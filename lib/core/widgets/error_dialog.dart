import 'dart:async';

import 'package:flutter/material.dart';

import '../network/authenticated_api.dart';

String friendlyErrorMessage(Object error) {
  final raw = error is ApiException
      ? error.message
      : error is FormatException
          ? error.message
          : error.toString();
  final lower = raw.toLowerCase();

  if (error is TimeoutException || lower.contains('timeout')) {
    return 'انتهت مهلة الاتصال بالخادم. يرجى المحاولة مرة أخرى.';
  }
  if (lower.contains('socketexception') ||
      lower.contains('failed host lookup') ||
      lower.contains('connection refused') ||
      lower.contains('network')) {
    return 'تعذر الاتصال بالخادم. تأكد من اتصالك بالإنترنت ثم أعد المحاولة.';
  }
  if (lower.contains('phone') || lower.contains('الهاتف')) {
    return 'رقم الهاتف غير صحيح. يرجى إدخال رقم هاتف مكون من 10 إلى 15 رقماً.';
  }
  if (lower.contains('national_id') || lower.contains('الرقم القومي')) {
    return 'الرقم القومي غير صحيح. يرجى إدخال 14 رقماً صحيحاً.';
  }
  if (lower.contains('branch_id') || lower.contains('اختر الفرع')) {
    return 'يرجى اختيار الفرع أولاً قبل المتابعة.';
  }
  if (lower.contains('email') && lower.contains('invalid')) {
    return 'البريد الإلكتروني غير صحيح. يرجى التحقق منه.';
  }
  if (lower.contains('invalid email or password')) {
    return 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
  }
  if (error is ApiException) {
    switch (error.statusCode) {
      case 400:
      case 422:
        return 'بعض البيانات المدخلة غير صحيحة أو غير مكتملة. يرجى مراجعتها ثم المحاولة مرة أخرى.';
      case 401:
        return 'انتهت جلستك أو بيانات الدخول غير صحيحة. يرجى تسجيل الدخول مرة أخرى.';
      case 403:
        return 'ليس لديك صلاحية تنفيذ هذه العملية.';
      case 404:
        return 'العنصر المطلوب غير موجود أو تم حذفه.';
      case 409:
        return 'توجد بيانات مكررة بالفعل (مثل الكود أو البريد أو الرقم القومي).';
      default:
        if (error.statusCode >= 500) {
          return 'حدث خطأ مؤقت في الخادم. يرجى المحاولة مرة أخرى بعد قليل.';
        }
    }
  }
  if (raw.startsWith('FormatException:')) {
    return raw.replaceFirst('FormatException:', '').trim();
  }
  if (raw.contains('API request failed')) {
    return 'تعذر إتمام العملية حالياً. يرجى مراجعة البيانات والمحاولة مرة أخرى.';
  }
  return raw.isEmpty ? 'حدث خطأ غير متوقع. يرجى المحاولة مرة أخرى.' : raw;
}

Future<void> showUserErrorDialog(
  BuildContext context,
  Object error, {
  String title = 'تنبيه',
}) {
  final message = friendlyErrorMessage(error);
  return showDialog<void>(
    context: context,
    builder: (ctx) => Directionality(
      textDirection: TextDirection.rtl,
      child: AlertDialog(
        icon: const Icon(Icons.error_outline_rounded, color: Colors.red, size: 36),
        title: Text(title),
        content: Text(message),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('حسناً'),
          ),
        ],
      ),
    ),
  );
}

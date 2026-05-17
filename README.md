# قارئ العداد الميداني (Flutter)

تطبيق Android ميداني لإدخال قراءات العدادات مع دعم العمل بدون إنترنت والمزامنة مع نظام [generator-system](../generator-system) عبر Laravel Sanctum.

## المتطلبات

- Flutter SDK 3.16+ ([تثبيت Flutter](https://docs.flutter.dev/get-started/install))
- Android Studio أو SDK للمحاكي/الجهاز
- خادم Laravel يعمل (مشروع `generator-system`)

## الإعداد

```bash
cd field-meter-reader
flutter pub get
```

إذا ظهرت ملفات منصة ناقصة (أيقونة التطبيق وغيرها)، نفّذ مرة واحدة:

```bash
flutter create . --org com.generator.fieldreader --project-name field_meter_reader
```

سيُكمّل Flutter ملفات `android/` دون استبدال مجلد `lib/`.

## تشغيل التطبيق

```bash
flutter run
```

أو بناء APK:

```bash
flutter build apk --release
```

## ضبط عنوان السيرفر

1. افتح التطبيق → أيقونة **الإعدادات** (أعلى اليسار).
2. أدخل عنوان موقع Laravel **بدون** شرطة نهائية، مثل:
   - **محاكي Android:** `http://10.0.2.2:8000` (يوجّه إلى `127.0.0.1` على جهازك)
   - **جهاز حقيقي على نفس الشبكة:** `http://192.168.1.10:8000`
3. احفظ، ثم سجّل الدخول بنفس بيانات مستخدم النظام.

### تشغيل Laravel للوصول من الشبكة

```bash
cd ../generator-system
php artisan serve --host=0.0.0.0 --port=8000
```

تأكد أن جدار الحماية يسمح بالمنفذ 8000.

## الوظائف (مطابقة لتطبيق الويب `/field-app`)

| الميزة | الوصف |
|--------|--------|
| تسجيل الدخول | `POST /api/field/login` |
| تحديث الزبائن | `GET /api/field/customers` → تخزين SQLite |
| حفظ محلي | قائمة انتظار قراءات بـ `client_uuid` |
| مزامنة | `POST /api/field/readings/sync` (دفعات من 20) |
| بدون إنترنت | حفظ محلي + مزامنة تلقائية عند عودة الاتصال |

## واجهات API المستخدمة

- `POST /api/field/login`
- `GET /api/field/customers` (Bearer)
- `POST /api/field/readings/sync` (Bearer)
- `POST /api/field/logout` (اختياري من الإعدادات)

## HTTP غير المشفّر (التطوير)

ملف `android/app/src/debug/AndroidManifest.xml` يسمح بـ cleartext في وضع التطوير. للإنتاج استخدم HTTPS وأزل `usesCleartextTraffic` من الـ release إن لزم.

## هيكل المشروع

```
lib/
  main.dart
  config/app_theme.dart
  models/
  data/api/field_api_client.dart
  data/local/field_database.dart
  data/field_repository.dart
  providers/field_providers.dart
  screens/
  widgets/
```

## الاختبار

```bash
flutter test
```

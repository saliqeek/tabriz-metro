# راهنمای امضا

## ۱. وضعیت این نسخه

نسخه Release با کلید Production محلی امضا می‌شود:

| مورد | مقدار |
| --- | --- |
| پرونده کلید | `android/upload-keystore.jks` |
| نوع | JKS، RSA 2048 |
| نام مستعار (alias) | `upload` |
| اعتبار | ۱۰۰۰۰ روز |
| نام صاحب کلید | `CN=Tabriz Metro, OU=Mobile, O=irdev, L=Tabriz, ST=East Azerbaijan, C=IR` |
| اثر انگشت SHA-256 | `6dc26baf4af5b14cea4f249b81a96ea3f5ce9f4a3bd81c5863b64265bcc50c73` |
| اثر انگشت SHA-1 | `0c0efcf2fcb9f20d34f15a326690cd3a9c534c13` |

هر دو پرونده `android/upload-keystore.jks` و `android/key.properties` در `.gitignore` هستند و در مخزن گیت نمی‌روند.

## ۲. پشتیبان‌گیری (مهم)

اگر کلید یا رمز آن گم شود، دیگر نمی‌توانید برنامه را در بازار به‌روزرسانی کنید.

1. `android/upload-keystore.jks` و `android/key.properties` را با هم در یک جای امن نگه دارید (مثلاً یک پوشه رمزگذاری‌شده یا حافظه بیرونی).
2. از هر دو یک نسخه پشتیبان دوم در جای دیگر داشته باشید.
3. رمزها را در چت، ایمیل یا مخزن گیت ننویسید.
4. برای ساخت خودکار در GitHub Actions، همین مقدارها را در Secrets مخزن بگذارید: `ANDROID_KEYSTORE_PATH`، `ANDROID_KEYSTORE_PASSWORD`، `ANDROID_KEY_ALIAS`، `ANDROID_KEY_PASSWORD`. کلید باید به صورت base64 در Secret ذخیره و در گردش کار به پرونده تبدیل شود.

## ۳. چطور امضای Release کار می‌کند

فایل `android/app/build.gradle.kts` کلید را از دو منبع می‌خواند:

1. فایل `android/key.properties`
2. متغیرهای محیطی

| مقدار در key.properties | متغیر محیطی |
| --- | --- |
| `storeFile` | `ANDROID_KEYSTORE_PATH` |
| `storePassword` | `ANDROID_KEYSTORE_PASSWORD` |
| `keyAlias` | `ANDROID_KEY_ALIAS` |
| `keyPassword` | `ANDROID_KEY_PASSWORD` |

اگر هیچ کلیدی پیدا نشود، بیلد Release با امضای Debug ساخته می‌شود و برای انتشار مناسب نیست.

## ۴. ساخت کلید جدید (فقط اگر کلید فعلی از دست رفت)

```bash
keytool -genkeypair -v \
  -keystore upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias upload
```

سپس `android/key.properties` را بسازید:

```properties
storeFile=/absolute/path/upload-keystore.jks
storePassword=***
keyAlias=upload
keyPassword=***
```

## ۵. ساخت نسخه امضاشده

```bash
flutter build appbundle --release
flutter build apk --release --split-per-abi
```

## ۶. بررسی امضا

```bash
apksigner verify --print-certs build/app/outputs/flutter-apk/app-release.apk
```

باید اثر انگشت SHA-256 بالا را ببینید، نه کلید Debug. اگر `JAVA_HOME` تنظیم نیست، آن را روی پوشه JDK اندروید استودیو بگذارید.

## ۷. هشدار

هیچ فایل کلیدی در این مخزن وجود ندارد و نباید اضافه شود. کلید کلید بازار (Cafe Bazaar) را هم با کلید GitHub یکی نکنید.

## ۸. ارتباط با بازار

- به‌روزرسانی درون‌برنامه‌ای از `BazaarUpdater SDK` استفاده می‌کند. بازار فقط برای برنامه‌ای که با همین کلید امضا شده باشد به‌روزرسانی می‌دهد. پس هر نسخه‌ای که در بازار منتشر می‌شود باید با `upload` امضا شود و `versionCode` آن از نسخه قبل بیشتر باشد.
- برای بررسی درون‌برنامه‌ای، نکته‌های بازار: نسخه بازار ۲۶.۲.۰ یا بالاتر برای به‌روزرسانی خودکار و ۳۰.۱.۰ یا بالاتر برای وضعیت «دانلودشده» لازم است.

# راهنمای امضا

## ۱. وضعیت این نسخه

APK این مرحله **فقط برای QA** است و با کلید Debug امضا می‌شود. امضای Production و انتشار در فروشگاه خارج از دامنه این مرحله است.

## ۲. چطور امضای Release کار می‌کند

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

## ۳. ساختن کلید (فقط برای مرحله بعد)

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

## ۴. قواعد امنیتی

- فایل `*.jks`، `*.keystore` و `android/key.properties` در `.gitignore` هستند.
- رمزها هرگز در مخزن یا چت نوشته نمی‌شوند.
- کلید در جای امن و با نسخه پشتیبان نگهداری می‌شود.
- گم‌شدن کلید یعنی ناتوانی در به‌روزرسانی برنامه در فروشگاه.

## ۵. ساخت نسخه امضاشده (مرحله بعد)

```bash
flutter build appbundle --release
flutter build apk --release --split-per-abi
```

## ۶. بررسی امضا

```bash
keytool -printcert -jarfile app-release.apk
```

باید اثرانگشت کلید Production را ببینید، نه کلید Debug.

## ۷. هشدار

هیچ فایل کلیدی در این مخزن وجود ندارد و نباید اضافه شود.

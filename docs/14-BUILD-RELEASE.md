# ساخت و نسخه‌ها

## ۱. محیط ساخت این پروژه

| ابزار | نسخه / مسیر |
| --- | --- |
| Flutter | 3.50.4 (stable) — `C:/Users/salit/flutter-sdk/flutter` |
| Dart | 3.14.4 |
| JDK | 21 — `D:/android studio/jbr` |
| Gradle | 9.3.1 |
| Android Gradle Plugin | 9.1.1 |
| Kotlin | 2.4.0 |
| Android SDK | API 36.1 (build-tools 36.1.0) |
| NDK | 28.2.13676358 |
| CMake | 3.22.1 (افزونه `jni` به آن نیاز دارد) |

## ۲. متغیرهای محیطی لازم

```bash
export PATH="$USERPROFILE/flutter-sdk/flutter/bin:$PATH"
export JAVA_HOME="D:/android studio/jbr"
export PUB_HOSTED_URL=https://pub.flutter-io.cn
export FLUTTER_STORAGE_BASE_URL=https://storage.googleapis.com
export GRADLE_USER_HOME="$(pwd)/.gradle-home"
export ANDROID_HOME="C:/Users/salit/AppData/Local/Android/Sdk"
```

- `PUB_HOSTED_URL` برای بسته‌های Dart استفاده می‌شود، چون `pub.dev` در این شبکه قابل دسترسی نیست.
- `FLUTTER_STORAGE_BASE_URL` باید روی `storage.googleapis.com` بماند؛ mirror چینی (`storage.flutter-io.cn`) برای فایل‌های موتور Flutter خطای 522 می‌دهد.

## ۳. ساخت با mirrorهای Maven

`dl.google.com` در این شبکه پاسخ ۴۰۴ می‌دهد. بنابراین مخزن Google با mirror آلیون جایگزین می‌شود. دو تغییر لازم است:

1. در `android/settings.gradle.kts` و `android/build.gradle.kts` مخزن آلیون اول فهرست شده است.
2. یک init script محلی در `.gradle-home/init.d/aliyun.gradle.kts` مخزن‌ها را برای همه پروژه‌ها و buildscript افزونه‌ها اضافه می‌کند.

اجرای ساخت:

```bash
export GRADLE_USER_HOME="$(pwd)/.gradle-home"
flutter build apk --debug
```

پوشه `.gradle-home` در `.gitignore` است و باید فقط روی این ماشین استفاده شود.

### جارهای موتور Flutter

`download.flutter.io` در این شبکه پاسخ ۴۰۳ یا ۵۲۲ می‌دهد. به همین دلیل جارهای موتور از کش SDK (`bin/cache/artifacts/engine/android-*/flutter.jar`) در مخزن Maven محلی `.gradle-home/local-maven` بازسازی می‌شوند:

- `io.flutter:arm64_v8a_debug`، `armeabi_v7a_debug` و `x86_64_debug` فقط پوشه `lib/` (فایل `libflutter.so`) را دارند. کلاس‌های جاوا در جار `flutter_embedding_debug` هستند؛ گذاشتن کلاس‌ها در جارهای ABI باعث خطای `Duplicate class io.flutter.Build` می‌شود.
- جار `flutter_embedding_debug` از `storage.googleapis.com/download.flutter.io` گرفته می‌شود.

### CMake

افزونه `jni` (وابسته به `path_provider_android` و `shared_preferences_android`) به CMake 3.22.1 نیاز دارد. چون `dl.google.com` در دسترس نیست، بسته `cmake-3.22.1-windows.zip` از mirror تنکست (`mirrors.cloud.tencent.com/AndroidSDK`) گرفته و در `Sdk/cmake/3.22.1` باز شد.

## ۴. دستورهای استاندارد

```bash
flutter pub get
flutter gen-l10n
flutter test
dart analyze lib
flutter build apk --debug
flutter build apk --release --split-per-abi   # مرحله بعد
```

## ۴.۱. بیلد فروشگاه بازار

برای انتشار در کافه‌بازار، نسخه را با پرچم `BAZAAR_STORE` بسازید:

```bash
flutter build apk --release --dart-define=BAZAAR_STORE=true
```

در این بیلد:

- به‌روزرسان GitHub خاموش است و فقط کارت «به‌روزرسانی از بازار» می‌ماند.
- مجوز `REQUEST_INSTALL_PACKAGES` و مجوزهای رسانه‌ای حذف می‌شوند.

روی GitHub Releases همچنان بیلد پیش‌فرض (با به‌روزرسان) منتشر می‌شود.

## ۵. محل خروجی

| فایل | مسیر |
| --- | --- |
| APK دیباگ | `build/app/outputs/flutter-apk/app-debug.apk` |
| APK تفکیک‌شده | `build/app/outputs/flutter-apk/app-<abi>-release.apk` |
| بسته وب | `build/web/` |

## ۶. نکته‌های عیب‌یابی

| نشانه | علت احتمالی | راه‌حل |
| --- | --- | --- |
| `Plugin … was not found` | نبود دسترسی به Google Maven | بررسی init script و env |
| `NDK not configured` | نبود NDK 28.2 | نصب NDK در SDK |
| `Failed to find Platform SDK …android-34` | نبود پلتفرم ۳۴ برای برخی افزونه‌ها | نصب `platforms;android-34` |
| `Received status code 522` | خطای mirror موتور Flutter | تنظیم `FLUTTER_STORAGE_BASE_URL=https://storage.googleapis.com` |
| `Could not find …gradle-8.12.1.pom` | نبود mirror برای buildscript افزونه | افزودن مخزن در init script |
| `Duplicate class io.flutter.Build` | کلاس‌های embedding در جارهای ABI محلی | ساختن جار ABI فقط با پوشه `lib/` |
| `CMake '3.22.1' was not found in SDK` | نصب نبودن CMake | نصب `cmake;3.22.1` در `Sdk/cmake/3.22.1` |
| `dl.google.com/android/repository/…` هنگام configure | تلاش AGP برای واکشی فهرست بسته‌ها | non-blocking است؛ با نصب دستی CMake رفع می‌شود |

## ۷. وضعیت این مرحله

APK برای QA ساخته می‌شود و امضای آن Debug است. نتیجه واقعی ساخت در `13-TEST-REPORT.md` ثبت شده است.

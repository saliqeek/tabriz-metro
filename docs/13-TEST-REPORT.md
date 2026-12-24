# گزارش تست واقعی — نسخه QA

تاریخ اجرا: ۲ دی ۱۴۰۵ (۲۳ دسامبر ۲۰۲۶)
شاخه: `feat/ultimate-premium-metro`
نسخه: `1.1.0+2`

این گزارش فقط نتیجه کارهایی را می‌گوید که واقعاً اجرا شده‌اند. مواردی که اجرا نشده‌اند در بخش ۶ آمده است.

## ۱. محیط اجرا

| ابزار | نسخه / مسیر |
| --- | --- |
| سیستم عامل | Windows (Git Bash) |
| Flutter | 3.50.4 (stable) — `C:/Users/salit/flutter-sdk/flutter` |
| Dart | 3.14.4 |
| JDK | 21 — `D:/android studio/jbr` |
| Gradle | 9.3.1 |
| Android Gradle Plugin | 9.1.1 |
| Kotlin | 2.4.0 |
| Android SDK | compileSdk / targetSdk 36، build-tools 36.1.0 |
| NDK | 28.2.13676358 |
| CMake | 3.22.1 |

متغیرهای محیطی لازم:

```bash
export PATH="$USERPROFILE/flutter-sdk/flutter/bin:$PATH"
export JAVA_HOME="D:/android studio/jbr"
export PUB_HOSTED_URL=https://pub.flutter-io.cn
export FLUTTER_STORAGE_BASE_URL=https://storage.googleapis.com
export GRADLE_USER_HOME="$(pwd)/.gradle-home"
export ANDROID_HOME="C:/Users/salit/AppData/Local/Android/Sdk"
```

## ۲. تست‌های خودکار

دستور:

```bash
flutter test
```

نتیجه: **۱۰۳ تست پاس، ۰ تست شکست‌خورده** (زمان اجرا حدود ۱۸ ثانیه).

| فایل | تعداد تست |
| --- | --- |
| `test/core/persian_test.dart` | ۱۰ |
| `test/data/timetable_parser_test.dart` | ۹ |
| `test/data/update_repository_test.dart` | ۷ |
| `test/domain/geo_trip_test.dart` | ۱۳ |
| `test/domain/reminders_test.dart` | ۵ |
| `test/domain/schedule_engine_test.dart` | ۱۴ |
| `test/domain/simulation_engine_test.dart` | ۲۳ |
| `test/domain/update_test.dart` | ۱۴ |
| `test/widget/app_widget_test.dart` | ۴ |
| `test/widget/screens_smoke_test.dart` | ۴ (همه صفحه‌ها در دو زبان و دو پوسته در عرض ۳۶۰ پیکسل) |

### مشکلی که در همین اجرا پیدا و رفع شد

پس از اولین بیلد موفق APK، اجرای کل تست‌ها ۸ شکست در تست‌های ویجت نشان داد (۹۵ پاس، ۸ شکست). علت‌ها و اصلاح‌ها:

1. سرریز چیدمان در سربرگ «قطارهای بعدی» خانه (برچسب بلند منبع موقعیت در `SectionTitle`) → برچسب کوتاه «شبیه‌سازی» اضافه شد.
2. سرریز ۲٫۵ تا ۳٫۸ پیکسل در نوار کنترل شبیه‌سازی روی صفحه نقشه → برچسب سرعت داخل `Flexible` قرار گرفت.
3. استفاده از `ref` در `dispose()` در نوار کنترل، پیش‌نمایش خانه و نقشه شماتیک → کنترلر در `initState` ذخیره می‌شود.
4. تغییر وضعیت provider هنگام ساخت ویجت (توقف تیکر در `detach()` هنگام خروج از نقشه) → انتشار اضافی از مسیر توقف حذف شد.

پس از این اصلاح‌ها، هر ۱۰۳ تست پاس شدند و APK دوباره ساخته شد.

## ۳. تحلیل ایستا

دستور:

```bash
dart analyze lib
```

نتیجه: **۰ خطای Error، ۳۴ مورد info/warning**.

- بیشتر موارد `deprecated_member_use` برای `package:flutter/material.dart` است (راهنمای Flutter 3.50).
- سایر موارد هشدارهای سبک هستند.

نکته: `flutter analyze` روی این ماشین در ابزار Flutter crash می‌کند (`errno 1392` در `flutter/dev/snippets/lib/src/*`)؛ به همین دلیل از `dart analyze lib` استفاده شد.

## ۴. بیلد APK (Debug / QA)

دستور:

```bash
flutter build apk --debug
```

نتیجه: **موفق** — `Built build\app\outputs\flutter-apk\app-debug.apk`

| مورد | مقدار |
| --- | --- |
| مسیر فایل | `build/app/outputs/flutter-apk/app-debug.apk` |
| اندازه | ۲۲۰٬۲۱۱٬۱۹۷ بایت (حدود ۲۱۰ مگابایت) |
| SHA-256 | `d297acfef166dd3661d10ff4192b7e4e3d50e1606858610c83970a4c049f8d0a` |
| SHA-1 | `9dd8007b349b83d3ced2954d270b07a8cf291c69` |
| نام بسته | `ir.irdev.tabriz_metro` |
| versionName / versionCode | `1.0.0` / `1` |
| compileSdk / targetSdk | ۳۶ / ۳۶ |
| نام برنامه | مترو تبریز |
| Activity اصلی | `ir.irdev.tabriz_metro.MainActivity` |
| معماری‌ها | `arm64-v8a`، `armeabi-v7a`، `x86_64` |
| امضا | کلید Debug اندروید (`CN=Android Debug`) |
| اثرانگشت SHA-256 گواهی | `83228e27676ed37f673f3e9faf68920d2635beef3fe06f981573836c15fabb7e` |
| بررسی یکپارچگی ZIP | سالم (`unzip -tq` بدون خطا) |
| بررسی امضا | `apksigner verify` موفق |

این APK با کلید Debug امضا شده و **فقط برای QA** است؛ برای انتشار فروشگاهی یا Production مناسب نیست.

### مشکلات بیلد که در این مرحله رفع شد

| مشکل | راه‌حل |
| --- | --- |
| دسترسی نداشتن به `dl.google.com` (۴۰۴) | mirror آلیون در `settings.gradle.kts`، `build.gradle.kts` و `.gradle-home/init.d/aliyun.gradle.kts` |
| خطای ۴۰۳/۵۲۲ برای `download.flutter.io` | بازسازی جارهای موتور از کش SDK در `.gradle-home/local-maven` |
| `Duplicate class io.flutter.Build` | جارهای ABI فقط پوشه `lib/` را دارند؛ کلاس‌ها در `flutter_embedding_debug` می‌مانند |
| `CMake '3.22.1' was not found` (افزونه `jni`) | نصب `cmake-3.22.1-windows.zip` از mirror تنکست در `Sdk/cmake/3.22.1` |
| نبود NDK و platformهای لازم | نصب NDK 28.2.13676358 و platformهای ۳۴ و ۳۵/۳۶ |

## ۵. بررسی دستی خروجی

- ساختار APK بررسی شد: `classes*.dex`، `libflutter.so` برای سه معماری، `assets/flutter_assets` و `kernel_blob.bin` موجود است.
- بررسی امضا و بدنه ZIP با `apksigner`، `aapt2` و `unzip -tq` انجام شد.

### اجرا روی امولاتور LDPlayer

APK دیباگ روی LDPlayer 9 (اندروید ۹، API 28، ۱۰۸۰×۱۹۲۰) نصب و اجرا شد. یافته‌ها:

| بخش | نتیجه مشاهده‌شده |
| --- | --- |
| اجرا | برنامه بدون کرش بالا آمد؛ در logcat خطای مرگبار دیده نشد. |
| تم | دستگاه در حالت روشن بود؛ برنامه با `ThemeMode.system` تم روشن را نشان داد. |
| صفحه خانه | سربرگ «مترو تبریز»، کارت ایستگاه (سهند)، برچسب «جمعه و تعطیل» (۲ دی ۱۴۰۵ در `data/iran-holidays.json` تعطیل رسمی است)، نوار پیش‌نمایش شبیه‌سازی با ساعت شبیه‌سازی و کارت‌های «قطارهای بعدی». |
| قطارهای بعدی خانه | در نسخه `1.1.0+2` کارت‌ها از زمان شبیه‌سازی پیروی می‌کنند (`simulationControllerProvider.time`). در نسخه `1.0.0+1` این کارت‌ها با زمان واقعی محاسبه می‌شدند و با نوار پیش‌نمایش هم‌گام نبودند. |
| نقشه — شماتیک | خط عمودی ایستگاه‌ها، زمان رسیدن بعدی و نشانگر قطار؛ بنر «هر ۱۶ دقیقه / ۳ قطار در مسیر»؛ دکمه «تغییر جهت» ترتیب ایستگاه‌ها و زمان‌ها را برگرداند. |
| نقشه — شهر | خط مترو، ایستگاه‌ها و برگه ایستگاه ۲۹ بهمن با دکمه‌های «برنامه‌ریزی سفر» و «مسیریابی پیاده» رسم شدند. بخشی از کاشی‌های پایه CARTO به‌جای نقشه، نشان «API KEY REQUIRED ...basemaps/apikey» نشان دادند. |
| نوار کنترل | توقف، ناحیه نوار را ثابت کرد (دو اسکرین‌شات پشت‌سرهم یکسان)؛ سرعت ×۱۰ و ×۵ زمان را سریع‌تر جلو برد؛ «بازگشت به زمان اکنون» به زمان واقعی برگشت. |
| برگه «زمان شبیه‌سازی» | اسلایدر زمان را به ۰۷:۵۳ برد (ساعت و زمان‌های ایستگاه‌ها به صبح تغییر کرد)؛ دکمه +۱ دقیقه زمان را به ۰۷:۵۵ رساند؛ چیپ‌های سرعت و بخش «جهت» دیده شد. |
| کارت قطار | با لمس نشانگر قطار، برگه «قطار شبیه‌سازی‌شده» باز شد: `noor#1`، جهت، پیشرفت ۵۰٪، ۱۲ توقف باقی‌مانده، مبدأ و مقصد، منبع «شبیه‌سازی برنامه‌ای». «دنبال‌کردن این قطار» برگه را بست. |
| پایداری حالت | با رفتن به تب خانه و برگشت به نقشه، زمان ۰۷:۵۵، سرعت ×۵، توقف و جهت انتخاب‌شده حفظ شدند. |

## ۶. آنچه اجرا نشده است

- اجرا روی دستگاه واقعی انجام نشده است؛ فقط امولاتور LDPlayer (اندروید ۹) بررسی شد.
- آزمون دسترس‌پذیری با TalkBack انجام نشده است.
- اندازه‌گیری FPS و مصرف حافظه انجام نشده است.
- تست Integration وجود ندارد و اجرا نشده است.
- بیلد Release و امضای Production انجام نشده است.
- انتخاب تاریخ از «انتخاب تاریخ سرویس»، دنبال‌کردن قطار در نمای شهر و مسیریابی پیاده بررسی نشده‌اند.
- نقشه شهری به کاشی‌های اینترنتی نیاز دارد و در تست خودکار فقط رندر بدون شبکه بررسی شد؛ روی امولاتور برخی کاشی‌های CARTO نشان «API KEY REQUIRED» داشتند.

فهرست کامل محدودیت‌ها در `19-LIMITATIONS.md` است.

## ۷. تکرار بررسی

```bash
flutter test
dart analyze lib
flutter build apk --debug
sha256sum build/app/outputs/flutter-apk/app-debug.apk
```

## ۸. جمع‌بندی

نسخه QA از نظر تست خودکار (۱۰۳ تست)، تحلیل ایستا (بدون خطای Error) و ساخت APK Debug وضعیت قابل قبولی دارد. APK ساخته‌شده با کلید Debug امضا شده و روی امولاتور LDPlayer (اندروید ۹) نصب و بررسی شد: صفحه‌های خانه و نقشه (شماتیک و شهر) و کنترل‌های شبیه‌سازی (توقف/پخش، سرعت، اسلایدر و گام زمان، بازگشت به زمان اکنون، تغییر جهت، کارت قطار) کار کردند و کرشی دیده نشد. هم‌گام‌نبودن کارت «قطارهای بعدی» خانه با زمان شبیه‌سازی در نسخه `1.1.0+2` رفع شد. کاشی‌های نقشه شهر به کاشی‌های OSM تغییر کرد. یک نکته برای بررسی باقی است: نقشه پایه بدون شبکه نمایش داده نمی‌شود.

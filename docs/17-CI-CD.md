# یکپارچه‌سازی و انتشار خودکار

## ۱. گردش‌کارها

| فایل | محرک | کار |
| --- | --- | --- |
| `.github/workflows/ci.yml` | push به `main` و هر Pull Request | تحلیل، تست، بیلد وب و APK دیباگ |
| `.github/workflows/release.yml` | تگ `v*` | بیلد Release، امضا در صورت وجود رمز، ساخت Checksum و انتشار GitHub Release |

## ۲. مراحل CI

```
checkout
 → flutter pub get
 → flutter gen-l10n
 → dart format --output=none --set-exit-if-changed lib test
 → flutter analyze
 → flutter test --coverage
 → آپلود گزارش پوشش
 → build web --release
 → build apk --debug
 → آپلود artifact
```

## ۳. مراحل Release

```
checkout → Java 17 → flutter test
 → رمزگشایی کیستور از secret (اختیاری)
 → build apk --release --split-per-abi
 → build apk --release
 → build web --release
 → جمع‌آوری فایل‌ها و SHA-256
 → GitHub Release
```

## ۴. رمزهای لازم برای امضا

| نام | توضیح |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | فایل کیستور به Base64 |
| `ANDROID_KEYSTORE_PASSWORD` | رمز کیستور |
| `ANDROID_KEY_ALIAS` | نام کلید |
| `ANDROID_KEY_PASSWORD` | رمز کلید |

اگر این رمزها نباشند، گردش‌کار Release هشدار می‌دهد و APK با کلید Debug ساخته می‌شود.

## ۵. تفاوت محیط CI با این ماشین

- در GitHub Actions دسترسی به `dl.google.com` برقرار است؛ mirror آلیون لازم نیست.
- تنظیم `.gradle-home` روی این ماشین محلی است و در مخزن نیست.
- NDK در CI توسط runner نصب می‌شود.

## ۶. نکات

- `dart format` در CI سخت‌گیرانه است؛ پیش از push باید `dart format lib test` اجرا شود.
- گزارش پوشش فقط آپلود می‌شود و آستانه قبولی تعریف نشده است.
- انتشار خودکار فقط با تگ `v*` انجام می‌شود؛ این کار در این مرحله اجرا نشده است.

## ۷. کارهای باقی‌مانده

- افزودن آستانه پوشش تست.
- افزودن مرحله تحلیل داده JSON.
- افزودن تست Integration به گردش‌کار.

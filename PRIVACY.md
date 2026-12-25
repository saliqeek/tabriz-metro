# سیاست حریم خصوصی «مترو تبریز»

آخرین به‌روزرسانی: ۲۵ دسامبر ۲۰۲۶

این سند می‌گوید برنامه «مترو تبریز» با شناسه بسته `ir.irdev.tabriz_metro` چه داده‌ای را می‌گیرد و چه کاری با آن می‌کند.

## خلاصه

- برنامه حساب کاربری ندارد و ثبت‌نام نمی‌خواهد.
- برنامه هیچ داده شخصی را به سرور خود یا شخص دیگری نمی‌فرستد. سرور خودمان را هم نداریم.
- هیچ ابزار ردیابی، تبلیغات یا تحلیل رفتار کاربر در برنامه نیست.
- همه تنظیمات و یادآورها فقط روی دستگاه شما ذخیره می‌شوند.

## ۱. داده‌هایی که روی دستگاه ذخیره می‌شوند

| داده | محل ذخیره | چرا |
| --- | --- | --- |
| ایستگاه پیش‌فرض و مورد علاقه | حافظه محلی برنامه | خانه و فهرست ایستگاه‌ها |
| زبان، پوسته، اندازه متن، حالت جدول | حافظه محلی برنامه | تنظیمات |
| یادآورها | حافظه محلی برنامه و اعلان‌های گوشی | یادآوری حرکت و رسیدن |
| نسخه‌های نادیده‌گرفته‌شده و شمارنده پنجره امتیاز | حافظه محلی برنامه | جلوگیری از تکرار پرسش‌ها |

این داده‌ها روی گوشی شما می‌مانند. با حذف برنامه پاک می‌شوند. ما به آن‌ها دسترسی نداریم.

## ۲. موقعیت مکانی

برنامه برای پیدا کردن «ایستگاه نزدیک» از موقعیت مکانی استفاده می‌کند. این کار فقط بعد از اجازه شما انجام می‌شود. موقعیت فقط در حافظه گوشی و برای همان لحظه است؛ ذخیره یا ارسال نمی‌شود. اگر اجازه ندهید، برنامه بدون این قابلیت کار می‌کند.

## ۳. مجوزها

| مجوز | دلیل |
| --- | --- |
| `INTERNET` و `ACCESS_NETWORK_STATE` | نمایش نقشه شهر و بررسی نسخه جدید |
| `ACCESS_FINE_LOCATION` و `ACCESS_COARSE_LOCATION` | ایستگاه نزدیک |
| `POST_NOTIFICATIONS` | یادآور حرکت و اعلان سفر فعال |
| `RECEIVE_BOOT_COMPLETED` | بازسازی یادآورها بعد از روشن کردن گوشی |
| `VIBRATE` | لرزش یادآورها |
| `REQUEST_INSTALL_PACKAGES` | نصب نسخه جدید از GitHub یا بازار |

## ۴. ارتباط با اینترنت

برنامه در این موارد به اینترنت وصل می‌شود:

1. **نقشه شهر:** کاشی‌های نقشه از CARTO و OpenStreetMap خوانده می‌شوند. در این درخواست، نشانی اینترنتی گوشی و شماره کاشی به سرور نقشه می‌رسد. این سرورها سیاست حریم خصوصی خودشان را دارند: OpenStreetMap و CARTO.
2. **بررسی نسخه جدید:** برنامه فهرست نسخه‌های عمومی مخزن GitHub را می‌خواند. هیچ داده‌ای از شما فرستاده نمی‌شود.
3. **فروشگاه بازار:** اگر بازار روی گوشی نصب باشد، برنامه برای بررسی نسخه جدید، ثبت امتیاز و ثبت نظر با خود برنامه بازار کار می‌کند. این کار با اجازه شما و در خود بازار انجام می‌شود. داده‌ای که رد و بدل می‌شود فقط شناسه بسته این برنامه است.

بیشتر این قابلیت‌ها بدون اینترنت هم کار می‌کنند: جدول حرکت، نقشه خط، برنامه‌ریز سفر و یادآورها داخل برنامه هستند.

## ۵. چه کاری نمی‌کنیم

- داده نمی‌فروشیم و در اختیار کسی نمی‌گذاریم.
- حساب یا پروفایل نمی‌سازیم.
- تبلیغات نشان نمی‌دهیم.
- فهرست برنامه‌ها، مخاطبان، پیام‌ها یا فایل‌های گوشی را نمی‌خوانیم.
- هیچ کلید یا رمزی در برنامه نیست و هیچ سرور واسط نداریم.

## ۶. کودکان

برنامه برای همه سنین است و داده‌ای از کودکان جمع نمی‌کند.

## ۷. تغییرها

اگر این سیاست عوض شود، نسخه جدید در همین نشانی منتشر می‌شود و تاریخ بالا به‌روز می‌شود.

## ۸. تماس

پرسش، پیشنهاد یا اشکال: `dev.cfg.ir@gmail.com`

منبع کد برنامه: https://github.com/saliqeek/tabriz-metro

---

# Privacy Policy — Tabriz Metro

Last updated: 25 December 2026

This policy explains what the app **Tabriz Metro** (`ir.irdev.tabriz_metro`) does with your data.

- The app has no account and no sign-up.
- The app sends no personal data to us or to anyone else. We have no server.
- The app has no ads, no tracking and no analytics.
- Settings and reminders stay on your device only.

**Location:** used only for "nearest station", only after your permission, only in memory. It is not stored or sent.

**Internet:** city map tiles come from CARTO and OpenStreetMap; the app reads the public release list on GitHub to check for updates; and it talks to the Cafe Bazaar app on your device for updates and reviews. Nothing else is sent.

**Permissions:** internet and network state, location, notifications, boot completed (to restore reminders), vibrate, and install packages (to install an update).

**Contact:** `dev.cfg.ir@gmail.com` · Source: https://github.com/saliqeek/tabriz-metro

# دفترچه امنیت و نگهداری «مترو تبریز»

این فایل همه چیزهایی را که برای حفظ امنیت برنامه، حساب‌ها، کلیدها و کد لازم است در یک جا جمع می‌کند. این فایل **هیچ رمز واقعی ندارد**؛ نام فایل‌ها و محل نگهداری رمزها را می‌گوید. رمزها را فقط در جای امن (مدیر رمز یا فایل رمزدار روی فلش/دیسک آفلاین) نگه دارید.

## ۱. شناسنامه برنامه

| مورد | مقدار |
| --- | --- |
| نام برنامه | مترو تبریز (Tabriz Metro) |
| نام بسته (Package ID) | `ir.irdev.tabriz_metro` |
| مخزن GitHub | `https://github.com/saliqeek/tabriz-metro` |
| شاخه اصلی | `main` |
| نسخه فعلی | `1.1.4+6` (فایل `pubspec.yaml`) |
| ایمیل توسعه‌دهنده | `dev.cfg.ir@gmail.com` (در `lib/core/config/app_config.dart`) |
| صفحه برنامه در بازار | `bazaar://details?id=ir.irdev.tabriz_metro` |
| لینک وب بازار | `https://cafebazaar.ir/app/ir.irdev.tabriz_metro` |
| مجوز کد | MIT (`LICENSE`) |
| میزبان وب | Vercel (`vercel.json`، `scripts/vercel-build.sh`) |

> **توجه:** برنامه هنوز در بازار لیست نشده است. تا وقتی در کنسول توسعه‌دهندگان بازار منتشر نشود، لینک‌های بالا (از جمله دکمه امتیاز در برنامه) به صفحه ناموجود می‌روند. اول انتشار، بعد تبلیغ امتیاز.

## ۲. چه چیزهایی حساس‌اند و کجا هستند؟

| مورد | کجاست | وضعیت فعلی |
| --- | --- | --- |
| کلید امضای Release (`upload-keystore.jks`) | هنوز ساخته نشده؛ پیشنهاد: بیرون از مخزن (مثلاً پوشه `C:/keys/` با پشتیبان) | ساخته نشده |
| فایل رمز کلید (`android/key.properties`) | محلی روی همین کامپیوتر؛ در `.gitignore` | وجود ندارد |
| `android/local.properties` | محلی؛ مسیر SDK و Flutter | موجود، در `.gitignore` است (اطلاعات حساس ندارد) |
| توکن GitHub | در Windows Credential Manager همین کامپیوتر (git credential) — **هرگز** در فایل پروژه نگذارید | موجود روی سیستم |
| رازهای GitHub Actions | `Settings → Secrets and variables → Actions` در مخزن | هنوز تنظیم نشده |
| حساب توسعه‌دهنده بازار و ایمیل | حساب شخصی شما در `developers.cafebazaar.ir` | دست شماست |
| رمز عبور ایمیل `dev.cfg.ir@gmail.com` | حساب گوگل شما | دست شماست |
| فایل keystore رمزگذاری‌شده / پشتیبان رمزها | پیشنهاد: مدیر رمز عبور یا فلش آفلاین | باید بسازید |

هیچ کلید API، رمز سرور، توکن یا فایل کلیدی داخل مخزن و تاریخچه Git نیست (بررسی شد). برنامه هم هیچ کلید API ندارد و سروری ندارد.

## ۳. فایل‌های امنیتی مهم کد

| فایل | نقش امنیتی |
| --- | --- |
| `.gitignore` و `android/.gitignore` | جلوی ثبت `*.jks`، `*.keystore`، `android/key.properties`، `local.properties`، `.gradle-home` را می‌گیرند |
| `android/app/build.gradle.kts` | امضای Release را از `android/key.properties` یا متغیرهای محیطی می‌خواند؛ اگر نباشد با کلید Debug امضا می‌کند |
| `.github/workflows/ci.yml` | تحلیل، تست، بیلد؛ مجوز فقط `contents: read` |
| `.github/workflows/release.yml` | بیلد Release با تگ `v*`، رمزگشایی keystore از Secrets، ساخت SHA-256 |
| `lib/core/config/app_config.dart` | آدرس‌ها و شناسه‌ها؛ هیچ رمزی ندارد |
| `lib/core/utils/links.dart` | باز کردن لینک بازار و مسیریابی بیرونی با `url_launcher` |
| `lib/features/update/` | بررسی به‌روزرسانی و **بررسی SHA-256 و نبود checksum** پیش از نصب (امضای APK هم بررسی نمی‌شود؛ نصب با اندروید انجام می‌شود) |
| `lib/app/settings.dart` | همه داده کاربر فقط محلی در `shared_preferences`؛ شامل شمارنده‌های امتیاز |
| `lib/features/rating/rating_dialog.dart` | پنجره امتیاز بازار (فقط لینک بیرونی باز می‌کند) |
| `lib/features/automations/notification_service.dart` | اعلان‌های محلی سفر |
| `android/app/src/main/AndroidManifest.xml` | مجوزها: `INTERNET`، `ACCESS_FINE_LOCATION`، `ACCESS_COARSE_LOCATION`، `POST_NOTIFICATIONS` |
| `vercel.json` | هدرهای امنیتی وب: `nosniff`، `Referrer-Policy`، `Permissions-Policy` |

بیشتر بدانید: `docs/15-SIGNING.md` (امضا) و `docs/18-SECURITY-PRIVACY.md` (حریم خصوصی).

## ۴. ساخت و نگهداری کلید امضا (مهم‌ترین کار پیش از انتشار)

کلید امضا هویت برنامه است. اگر گم شود، دیگر نمی‌توانید در بازار به‌روزرسانی منتشر کنید. فقط یک بار بسازید و **سه نسخه پشتیبان** بگیرید (مدیر رمز + فلش آفلاین + فضای ابری رمزگذاری‌شده).

```bash
keytool -genkeypair -v \
  -keystore upload-keystore.jks \
  -keyalg RSA -keysize 2048 -validity 10000 \
  -alias upload
```

- کلید را **بیرون از پوشه پروژه** نگه دارید؛ مثلاً `C:/keys/upload-keystore.jks`.
- رمزها را طولانی و تصادفی بسازید (حداقل ۱۶ کاراکتر) و در مدیر رمز ذخیره کنید.
- فایل `android/key.properties` (فقط محلی، هرگز commit نشود):

```properties
storeFile=C:/keys/upload-keystore.jks
storePassword=<رمز کیستور>
keyAlias=upload
keyPassword=<رمز کلید>
```

- برای CI، همین چهار مقدار را به‌صورت Secrets نگه دارید:

| نام Secret | مقدار |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | خروجی `base64 -w0 upload-keystore.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | رمز کیستور |
| `ANDROID_KEY_ALIAS` | `upload` |
| `ANDROID_KEY_PASSWORD` | رمز کلید |

- پس از ساخت، امضای APK را بررسی کنید: `keytool -printcert -jarfile app-release.apk` (باید اثرانگشت کلید Release باشد، نه Debug).
- اثرانگشت SHA-256 کلید را جایی جدا یادداشت کنید؛ برای سرویس‌های بازار/گوگل لازم می‌شود.

## ۵. حفاظت از شاخه `main` در GitHub

در حال حاضر شاخه `main` محافظت نشده است (هر کسی با دسترسی نوشتن می‌تواند push اجباری کند یا شاخه را حذف کند). روش فعال‌سازی:

1. صفحه مخزن → **Settings** → **Branches** (یا **Rules → Rulesets**).
2. روی **Add branch protection rule** (یا **New ruleset → New branch ruleset**) بزنید.
3. نام الگو: `main`.
4. این گزینه‌ها را فعال کنید:
   - **Require a pull request before merging** (تغییر مستقیم روی main ممنوع).
   - **Require status checks to pass** و انتخاب `Analyze & test` از گردش‌کار CI.
   - **Do not allow bypassing the above settings** و **Include administrators**.
   - **Block force pushes** (جلوگیری از push اجباری).
   - **Restrict deletions** (جلوگیری از حذف شاخه).
5. **Create / Save**.

برای مخزن شخصی و عمومی، این قابلیت رایگان است. اگر فقط از یک حساب استفاده می‌کنید و نمی‌خواهید هر بار PR بزنید، حداقل گزینه‌های «Block force pushes» و «Restrict deletions» را فعال کنید.

روش جایگزین با GitHub CLI (نام کاربری را جایگزین کنید):

```bash
gh api -X PUT repos/saliqeek/tabriz-metro/branches/main/protection \
  -F 'required_pull_request_reviews[required_approving_review_count]=0' \
  -F 'enforce_admins=true' \
  -F 'restrictions=null' \
  -F 'allow_force_pushes=false' \
  -F 'allow_deletions=false'
```

### امنیت حساب GitHub

- ورود دو مرحله‌ای (2FA) را روشن کنید: **Settings → Password and authentication**.
- توکن‌ها را با کمترین دسترسی بسازید: توکن فقط‌خواندنی برای کارهای عادی؛ توکن push فقط برای ارسال کد. توکن‌ها را زودبه‌زود عوض کنید (**Settings → Developer settings → Personal access tokens**).
- توکن هرگز در فایل پروژه، اسکرین‌شات یا چت نوشته نشود. توکن موجود در Windows Credential Manager را در صورت لو رفتن همان‌جا حذف/عوض کنید.
- **Secret scanning** و **Dependabot alerts** را در **Settings → Code security** روشن کنید.
- `dependabot.yml` هفتگی وابستگی‌ها را بررسی می‌کند؛ PRهای آن را قبل از ادغام مرور کنید.

## ۶. چک‌لیست پیش از هر انتشار

- [ ] `dart analyze lib` بدون خطا و هشدار.
- [ ] `flutter test` سبز.
- [ ] هیچ `*.jks`، `*.keystore`، `android/key.properties` یا فایل رمزدار در `git status` نیست.
- [ ] `git log -p` رمزی ندارد.
- [ ] APK/AAB با کلید Release امضا شده (`keytool -printcert -jarfile ...`).
- [ ] `version` در `pubspec.yaml` افزایش یافته (versionCode باید از نسخه قبلی بازار بزرگ‌تر باشد).
- [ ] متن حریم خصوصی و توضیح مجوزها در صفحه بازار درست است.
- [ ] برنامه در بازار لیست شده و لینک `bazaar://details?id=ir.irdev.tabriz_metro` کار می‌کند.
- [ ] SHA-256 فایل‌های انتشار در GitHub Release ساخته شده است.

## ۷. واکنش به حادثه (لو رفتن رمز یا کلید)

| حادثه | کار فوری |
| --- | --- |
| لو رفتن توکن GitHub | توکن را در GitHub باطل کنید، توکن جدید بسازید، `git credential` ویندوز را به‌روز کنید |
| لو رفتن رمز کیستور | کلید جدید نسازید اگر هنوز قابل استفاده است؛ رمز را عوض کنید (نیاز به `keytool -storepasswd`/`-keypasswd` و به‌روزرسانی `key.properties` و Secrets) |
| لو رفتن keystore | اگر برنامه در بازار است با پشتیبانی توسعه‌دهندگان بازار تماس بگیرید؛ اگر هنوز منتشر نشده، کلید تازه بسازید |
| لو رفتن حساب بازار یا ایمیل | رمز را عوض کنید و 2FA را روشن کنید؛ نشست‌های فعال را ببندید |
| حذف یا push اشتباه روی main | از تاریخچه `git reflog` یا نسخه پشتیبان محلی برگردانید؛ پس از فعال‌سازی حفاظت شاخه این حالت ممکن نیست |

## ۸. داده کاربر و حریم خصوصی (خلاصه)

- برنامه حساب کاربری ندارد، سرور ندارد و داده‌ای جمع‌آوری یا ارسال نمی‌کند.
- همه تنظیمات و نشان‌شده‌ها فقط در `shared_preferences` دستگاه ذخیره می‌شوند.
- موقعیت مکانی فقط پس از اجازه کاربر و فقط در حافظه خوانده می‌شود؛ ذخیره نمی‌شود.
- اتصال‌های شبکه: کاشی نقشه (CARTO/OpenStreetMap)، بررسی به‌روزرسانی (GitHub Releases API)، باز کردن لینک‌های بیرونی بازار/گوگل مپ. هیچ فایل شخصی بارگذاری نمی‌شود.
- سیاست حریم خصوصی عمومی در `PRIVACY.md` نوشته شد؛ نشانی آن برای پیشخان بازار: `https://github.com/saliqeek/tabriz-metro/blob/main/PRIVACY.md`.

## ۹. محل نگهداری این فایل

این فایل در مخزن عمومی است و **هیچ رمزی ندارد**. نسخه‌ای از آن را کنار رمزها نگه ندارید؛ فقط نسخه رمزها (که اینجا نیست) باید در جای امن باشد.

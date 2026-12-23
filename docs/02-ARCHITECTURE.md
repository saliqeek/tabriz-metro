# معماری

## ۱. نمای لایه‌ها

```
lib/
  app/            مسیرها، تم، تنظیمات، providerهای سراسری
  core/           توکن‌های طراحی، ابزارها، ویجت‌های مشترک
  data/           مدل‌ها و بارگذاری داده همراه برنامه
  domain/
    schedule/     موتور جدول حرکت و تقویم تعطیلات
    simulation/   ساعت شبیه‌سازی، موتور، هندسه مسیر، Snapshot
    geo/          محاسبات جغرافیایی
  features/       صفحه‌ها و کنترلرها (home، map، simulation، ...)
  l10n/           فایل‌های ARB و کد تولیدشده
```

## ۲. قاعده اصلی

همه رندرکننده‌ها (نقشه شماتیک، نقشه شهری، پیش‌نمایش خانه، کارت اطلاعات سرویس) فقط از یک منبع می‌خوانند: `SimulationEngine`.

```
SimulationClock ──► SimulationEngine ──► SimulationSnapshot (immutable)
                                              │
        ┌──────────────┬──────────────┬───────┴────────┐
        ▼              ▼              ▼                ▼
  SchematicView   CityMapView   HomePreview    TrainInfoSheet
```

هیچ رندرکننده‌ای مختصات یا زمان را خودش حساب نمی‌کند.

## ۳. جریان داده

1. `appDataProvider` داده JSON را یک بار بارگذاری می‌کند.
2. `simulationEngineProvider` موتور را با `ScheduleEngine` و هندسه مسیر می‌سازد.
3. `SimulationController` یک `SimulationClock` را با `Ticker` جلو می‌برد.
4. در هر فریم، `snapshotAt(time)` یک `SimulationSnapshot` تازه می‌سازد و در `ValueNotifier` می‌گذارد.
5. ویجت‌ها با `ValueListenableBuilder` فقط لایه متحرک را بازسازی می‌کنند.

## ۴. مدیریت وضعیت

- Riverpod 3 برای وابستگی‌ها و وضعیت پایدار.
- `simulationControllerProvider` وضعیت پخش (زمان، سرعت، جهت، سرویس انتخابی) را نگه می‌دارد.
- `SimulationSnapshot` تغییرناپذیر (immutable) است و بین همه مصرف‌کننده‌ها مشترک.

## ۵. چرخه عمر تیک

`attach()` و `detach()` تعداد بیننده‌ها را می‌شمارند:

- تیک فقط وقتی اجرا می‌شود که حداقل یک بیننده وصل باشد.
- در پس‌زمینه (`AppLifecycleListener`) تیک متوقف می‌شود.
- در بازگشت به پیش‌زمینه یک Snapshot تازه منتشر می‌شود.

## ۶. زمان

- `tehranNow()` زمان تهران (UTC+3:30، بدون ساعت تابستانی) را مستقل از منطقه زمانی دستگاه برمی‌گرداند.
- محاسبات جدول حرکت با «دقیقه از نیمه‌شب» انجام می‌شود تا از خطای تاریخ عبور کند.
- تقویم شمسی با تبدیل داخلی (`JalaliDate`) و بدون وابستگی به `intl` محاسبه می‌شود.

## ۷. نقشه

- نقشه جغرافیایی: `flutter_map` روی کاشی‌های CARTO/OpenStreetMap.
- نقشه شماتیک: ویجت بومی Flutter با فاصله ثابت ردیف‌ها.
- قطارها با `MarkerLayer` یا `Stack` روی همین نقشه‌ها رسم می‌شوند.

## ۸. وابستگی‌های کلیدی

| بسته | کاربرد |
| --- | --- |
| flutter_riverpod | مدیریت وضعیت |
| go_router | مسیرها |
| flutter_map / latlong2 | نقشه جغرافیایی |
| geolocator | موقعیت کاربر |
| flutter_local_notifications / timezone | یادآورها |
| shared_preferences | تنظیمات محلی |
| lucide_icons_flutter | آیکن‌ها |

## ۹. آنچه در این نسخه نیست

- Filament و محیط سه‌بعدی Native.
- MapLibre به‌عنوان موتور اصلی نقشه (فعلاً flutter_map).
- پایگاه داده یا بک‌اند.

جزئیات در `19-LIMITATIONS.md`.

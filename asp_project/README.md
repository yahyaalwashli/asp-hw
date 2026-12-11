# AspHwApi (واجب الأسبوع الخامس)

مشروع **ASP.NET Core Web API** متكامل باستخدام `.NET 10` و **SQL Server**، يتضمن:
- **ASP.NET Core Identity**: تسجيل حساب جديد (`POST /api/auth/register`) وتسجيل الدخول (`POST /api/auth/login`).
- **JWT Authentication**: توليد التوكن وحماية النقاط عبر `[Authorize]`.
- **Swagger UI**: مُفعّل في جميع البيئات (بما فيها الإنتاج) مع زر **`Authorize`**.
- **Products CRUD**: عمليات `GET`, `GET/{id}`, `POST`, `PUT/{id}`, `DELETE/{id}` مرتبطة بقاعدة البيانات عبر Entity Framework Core.

---

## 1. استعادة الحزم وإنشاء الـ Migration (بعد توفر الاتصال بـ NuGet)

من داخل مجلد `backend`:

```powershell
cd d:\flutter_hw\asp_hw\backend
dotnet restore --source https://www.nuget.org/api/v2
dotnet build
```

لإنشاء الـ Migration وتطبيقه على SQL Server المحلي:

```powershell
dotnet tool install --global dotnet-ef
dotnet ef migrations add InitialCreate
dotnet ef database update
```

> ملاحظة: عند تشغيل التطبيق (`dotnet run`)، يقوم `Program.cs` تلقائياً بتطبيق أي Migrations معلّقة (أو إنشاء الجداول عبر `EnsureCreated()` إذا لم توجد Migrations)، مما يسهّل النشر على الاستضافة مباشرة.

---

## 2. التشغيل والاختبار محلياً عبر Swagger

```powershell
dotnet run
```

1. افتح رابط Swagger الظاهر في الطرفية (مثلاً `https://localhost:xxxx/swagger`).
2. جرّب **`POST /api/auth/register`** لإنشاء مستخدم جديد (أو **`POST /api/auth/login`**)، وانسخ قيمة `token` من الرد.
3. اضغط على زر **`Authorize`** أعلى الصفحة، الصق التوكن مباشرة (بدون كتابة `Bearer`)، ثم اضغط **Authorize**.
4. جرّب جميع عمليات **`/api/products`** (`POST`, `GET`, `GET/{id}`, `PUT/{id}`, `DELETE/{id}`).

---

## 3. النشر أونلاين (MonsterASP.NET / RunASP.NET / Somee)

1. أنشئ قاعدة بيانات **MS SQL Server** من لوحة تحكم الاستضافة وانسخ **Connection String** الخاص بها.
2. حدّث `ConnectionStrings:DefaultConnection` في `appsettings.json` (أو عبر إعدادات البيئة في الاستضافة)، وغيّر `Jwt:Key` إلى مفتاح سري قوي.
3. أنشئ نسخة النشر:
   ```powershell
   dotnet publish -c Release -o ./publish
   ```
4. ارفع محتويات مجلد `publish` إلى الاستضافة عبر **FTP / File Manager** أو **Web Deploy** من Visual Studio.
5. افتح رابط موقعك على `/swagger` من أي متصفح للتأكد من عمله.

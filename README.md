# U'y JAY

Qoraqalpog'iston uy-joy e'lonlari ilovasi: Android, Flutter va Supabase asosida.

## Ilova nimalar qila oladi (1-bosqich)

- Google orqali kirish. Faqat ism saqlanadi, pochta ko'rsatilmaydi.
- Uch tilda ishlaydi: o'zbekcha, qoraqalpoqcha, ruscha. Kunduzgi va tungi rejim bor.
- Lenta Instagram kabi: layk, fikr, ulashish va saqlash. Ko'p layk va fikr olgan e'lonlar tepaga chiqadi.
- Sotuv va ijara bo'limlari. Tuman bo'yicha tez filtr.
- E'lon joylash: 3–5 ta rasm, narx, xonalar soni, tuman, MPY/APY, ko'cha, uy raqami, xaritada joylashuv va tavsif.
- Tariflar:
  - Sotuv: 1 oy 300 000, 2 oy 500 000, 3 oy 700 000 so'm.
  - Ijara: 1 oy 59 000, 2 oy 99 000, 3 oy 139 000 so'm.
  - Bepul rejimni admin yoqib-o'chiradi.
- To'lov Telegram bot bergan kod orqali tasdiqlanadi.
- E'lon tekshiruvga tushadi va admin tasdiqlagach lentada chiqadi.
- Qidiruv: tuman, xonalar soni, narx oralig'i va matn bo'yicha.
- Chat: faqat matn. Bloklash, shikoyat qilish, suhbatni "faqat o'zimdan" yoki "ikki tomondan" o'chirish mumkin.
- Profil: mening e'lonlarim (tahrirlash, uzaytirish, o'chirish), ism, til, tungi rejim, yordam.
- **Demo rejim:** server ulanmagan bo'lsa, ilova namuna ma'lumotlar bilan ishlaydi.

## APK qayerdan olinadi

Har safar kod `main` tarmog'iga yuklanganda GitHub Actions APK'ni avtomatik yig'adi. Tayyor APK repozitoriyning **Releases** bo'limida turadi (o'ng tomonda "Releases").

## Serverni ulash (bir marta qilinadi)

### 1. Supabase loyihasi

1. https://supabase.com saytida GitHub hisobi bilan ro'yxatdan o'ting.
2. **New project** tugmasini bosing. Nom: `uy-jay`, region: **Frankfurt (eu-central-1)**. Parolni yozib qo'ying.
3. Chap menyuda **SQL Editor → New query** ni oching. `supabase/schema.sql` faylining hammasini nusxalab joylashtiring va **Run** bosing.
4. **Project Settings → API** sahifasidan ikkita qiymatni oling: **Project URL** va **anon public** kalit.

### 2. GitHub o'zgaruvchilari

Repozitoriyda **Settings → Secrets and variables → Actions → Variables** bo'limiga kiring va **New repository variable** orqali quyidagilarni qo'shing:

| Nomi | Qiymati |
|---|---|
| `SUPABASE_URL` | Supabase "Project URL" |
| `SUPABASE_ANON_KEY` | Supabase "anon public" kaliti |
| `GOOGLE_WEB_CLIENT_ID` | Google'dagi "Web" turidagi Client ID (3-qadam) |
| `TELEGRAM_BOT` | Telegram bot nomi, masalan `UyJayBot` |

Qo'shib bo'lgach, **Actions → "APK yig'ish" → Run workflow** tugmasini bosing.

### 3. Google orqali kirish

1. https://console.cloud.google.com saytida yangi loyiha oching.
2. **OAuth consent screen** bo'limini to'ldiring: ilova nomi U'y JAY, turi "External".
3. **Credentials → Create credentials → OAuth client ID** orqali ikkita client yarating:
   - **Web application**. Uning Client ID va Client secret qiymatlari Supabase'ga kiritiladi.
   - **Android**. Package name: `uz.uyjay.uy_jay`. SHA-1: ilovani imzolovchi kalitning SHA-1 kodi.
4. Supabase'da **Authentication → Sign In / Providers → Google** bo'limini oching. Uni yoqing, Web Client ID va Secret'ni kiriting va saqlang.

### 4. Admin bo'lish

Ilovaga Google orqali bir marta kiring. Keyin Supabase **SQL Editor**'da quyidagini ishga tushiring:

```sql
update profiles set is_admin = true
where id = (select id from auth.users where email = 'SIZNING_POCHTANGIZ@gmail.com');
```

### Kundalik boshqaruv (admin panel tayyor bo'lguncha)

```sql
-- Tekshiruvdagi e'lonlar
select id, district, price, created_at from listings where status = 'pending';

-- E'lonni tasdiqlash (muddat shu paytdan hisoblanadi)
select approve_listing('E''LON-ID');

-- To'lov kodi yaratish (bot tayyor bo'lguncha qo'lda)
insert into payment_codes (code, kind, months, purpose) values ('UJ-1234', 'sale', 1, 'new');

-- Bepul rejimni o'chirish (pullik rejimga o'tish)
update app_settings set value = 'false' where key = 'free_mode';
```

## Keyingi bosqichlar

- Admin panel (veb): e'lonlarni tasdiqlash, shikoyatlar, foydalanuvchini bloklash, narx va bepul rejimni sozlash.
- Telegram bot: to'lov kodlari va AI yordamchi, hal qilinmagan savollar adminga yuboriladi.
- Bildirishnomalar: yangi xabar, layk, fikr va e'lon tugashidan 1 kun oldingi eslatma.
- Play Market'ga joylash: doimiy imzo kaliti, maxfiylik siyosati va foydalanish shartlari.

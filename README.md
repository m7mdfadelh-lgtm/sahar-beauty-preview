# Sahar Beauty — אתר תדמית והזמנות

אב־טיפוס רספונסיבי בשלוש שפות: English, العربية, עברית. שם המותג מוצג באנגלית. המראה משתמש בפלטת הקרם, סנד, טוסט, מוקה וקקאו מלוחות ההשראה שצורפו.

## מה כלול באב־טיפוס

- עמודי אודות, שירותים, גלריה, קורסים עתידיים, המלצה לדוגמה ויצירת קשר.
- טופס תור שבו הלקוחה בוחרת מתי תרצה להיות מוכנה; שעת תחילת האיפור מחושבת לפי משך השירות.
- ניהול שירותים בדאשבורד: הוספה, עריכת שמות ותיאורים בשלוש שפות, קביעת משך, והסרה או החזרה לאתר. שירות שהוסר נשאר בהיסטוריית התורים.
- באתר הציבורי רשימת השירותים נפתחת ונסגרת, וטופס ההזמנה מציג רק שירותים פעילים.
- עורך טקסטים בדאשבורד מציג את האתר בשפה נבחרת ומאפשר לערוך טקסטים ישירות בתצוגה, ולשמור אותם לאתר בשלוש השפות.
- עורך הודעות WhatsApp בדאשבורד מאפשר לערוך טיוטות בערבית, לצפות בתצוגה מקדימה ולשמור; משתני שם, תאריך, שעות ופרטי חשבון נשארים דינמיים.
- אפשרויות תשלום בטופס: Bit, העברה בנקאית ומזומן. כרטיס אשראי ו־Apple Pay אינם מוצגים.
- בתשלום Bit, מספר הטלפון 0538800769 מוצג עם כפתור העתקה, והלקוחה מתבקשת לצרף צילום מסך.
- הצגת עירבון של 100 ₪ ויתרה ליום התור.
- ממשק הניהול מופרד מהאתר הציבורי. הכניסה הרגילה מיועדת לשם משתמש וסיסמה; כתובת בעלת העסק נשמרת בהגדרה פרטית ב‑Supabase, ופונקציית Edge מתווכת בין שם המשתמש לבין התחברות Supabase בלי לחשוף את האימייל בקוד הציבורי. לאחר הכניסה ניתן להגדיר סיסמה.
- מעבר שפה ויישור RTL לעברית ולערבית.

## צפייה והתקנה

פתחו את `index.html` בדפדפן. אפשר להוסיף את דף הניהול למסך הבית מתוך הדפדפן; במכשירים נתמכים מופיע חלון התקנה, ובמכשירי iPhone/iPad יש לבחור בתפריט השיתוף „הוספה למסך הבית”.

## חשוב לפני פרסום

פרויקט Supabase, הטבלאות וכללי RLS הוגדרו. כדי להפעיל כניסה בשם משתמש וסיסמה יש לפרוס את `supabase/functions/admin-login` ולהגדיר ב‑Supabase Secrets את `ADMIN_LOGIN_EMAIL`, `ADMIN_LOGIN_USERNAME` (ברירת מחדל: `sahar`) ו־`PUBLIC_API_KEY`; ‏`SUPABASE_URL` מוגדר אוטומטית ב‑Supabase. האימייל נשאר בסודות שרת ובהגדרות הפרטיות, לא בקובץ ציבורי. בכניסה הראשונה או בשחזור נשלח קישור חד־פעמי לאימייל בעלת העסק; אחרי כניסה יש להגדיר סיסמה בדאשבורד. אין להכניס פרטי לקוחות לפני השלמת חיבור ההתחברות ובדיקתו. עדיין אין חיבור אוטומטי אמיתי ל־Bit, מניעת התנגשות בין תורים, הודעות אישור או תזכורות. כפתור Bit משתמש בקישור עסקי שהתקבל מספק התשלום; מספר טלפון לבדו אינו תחליף לקישור התשלום של העסק.

תמונות הגלריה והביקורת הן להמחשה ויש להחליף אותן בעבודות ובחוות דעת אמיתיות של Sahar Beauty. יש לעדכן גם קישורי WhatsApp ו־Instagram ופרטי קשר.

## קובצי ניהול

- `admin.html` — מסך ניהול נפרד, שאינו מקושר מהאתר הרגיל.
- `admin-config.js` — כתובת פרויקט Supabase ומפתח publishable ציבורי בלבד. כתובת בעלת העסק נשמרת ב־Supabase ולא נחשפת בקבצים הציבוריים. אין להוסיף כאן service-role key.
- `supabase-setup.sql` — טבלאות, הרשאות RLS ו־bucket פרטי לצילומי תשלום.
- `services-migration.sql` — יש להריץ פעם אחת ב‑Supabase SQL Editor לפני פרסום הקבצים המעודכנים; הוא מוסיף את קטלוג השירותים והרשאותיו.
- `site-texts-migration.sql` — יש להריץ פעם אחת ב‑Supabase SQL Editor כדי לאפשר שמירה של טקסטים ערוכים באתר.
- `whatsapp-messages-migration.sql` — יש להריץ פעם אחת ב‑Supabase SQL Editor כדי להוסיף עריכת הודעות WhatsApp; הודעת בקשת החשבון הציבורית נשמרת בהגדרה הציבורית, ותבניות פרטי הבנק ואישור התור נשמרות בהגדרות הפרטיות.
- ppointment-delete-migration.sql — להריץ פעם אחת ב‑Supabase כדי לאפשר לבעלת העסק למחוק תור ולמחוק יחד איתו אסמכתת תשלום פרטית.
- `supabase/functions/admin-login` — תיווך שרת מאובטח לכניסה בשם משתמש וסיסמה ולהגדרה ראשונית.
- `admin.webmanifest` ואייקוני `admin-icon-*` — התקנת דף הניהול במסך הבית.

## Manual deposit workflow

After a client submits an appointment request, the admin dashboard can send an Arabic WhatsApp message containing a one-time link for that appointment. The client must enter the same name and phone number, choose Bit or bank transfer, and upload a payment screenshot. The proof is stored privately and linked to that appointment. The owner reviews it in the dashboard, opens the proof, and confirms receipt before the appointment is approved.

Before publishing the matching site files, run `payment-workflow-migration.sql` once in the Sahar Beauty Supabase SQL Editor. Then publish the repository so `payment.html` is available next to `admin.html` and `index.html`.

## Admin usability update

The admin appointment screen now includes clickable summary cards, search and status/date filters, and mobile-friendly appointment cards sorted with payment proofs needing review first. Private admin settings also include weekly working hours (default 12:00–19:00) and date exceptions. These hours are not displayed to clients and do not block or hide booking requests.

For an existing Supabase project, run `admin-usability-migration.sql` once in the Supabase SQL Editor before deploying the updated admin page. New projects get the same private columns through `supabase-setup.sql`.

## Mobile alerts and appointment request editing

The admin PWA can receive background Web Push alerts for a new booking request and for a newly uploaded payment proof. In the admin account area, the owner enables notifications from a user gesture and may send a test alert. On iPhone, the admin page must first be added to the Home Screen and notifications allowed. The site also refreshes the visible appointment queue every 30 seconds.

The admin can edit a request's customer name, phone, service, date, and requested ready time before approving it. The makeup start time is recalculated from the service duration. The public Instagram link points to `@11saharbeauty`.

For an existing Supabase project, run `appointment-admin-push-migration.sql` once in SQL Editor. Deploy the `admin-push` Edge Function from `supabase/functions/admin-push/index.ts` with the included `supabase/config.toml` setting. Its VAPID key pair is generated on first owner setup and saved in a service-role-only table. Then publish the website files and enable notifications from the admin page on the phone.

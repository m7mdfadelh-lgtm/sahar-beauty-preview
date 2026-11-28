-- WhatsApp message templates for Sahar Beauty.
-- Public booking page reads only the customer request draft. Admin-only templates stay private.
alter table public.business_public_config
  add column if not exists whatsapp_messages_public jsonb not null default '{"bankRequest":"مرحباً سهر، أرجو إرسال تفاصيل الحساب البنكي لتحويل العربون بقيمة 100 ₪ لحجز موعد المكياج. اسمي {name}، وأرغب بأن أكون جاهزة الساعة {ready} يوم {date}. شكرًا لكِ."}'::jsonb;
alter table public.business_private_settings
  add column if not exists whatsapp_messages jsonb not null default '{"bankDetails":"مرحبًا {name}، لتأكيد موعد المكياج، يُرجى تحويل عربون بقيمة 100 ₪ إلى الحساب التالي:\\n{bankDetails}\\nبعد التحويل، أرسلي صورة إثبات الدفع عبر WhatsApp. سأراجع التحويل وأؤكد حجزكِ. شكرًا لكِ، سهر | Sahar Beauty","approval":"مرحبًا {name}، تم تأكيد موعدكِ للمكياج بتاريخ {date}. يبدأ المكياج الساعة {start}، وستكونين جاهزة بحلول الساعة {ready}. أتطلع إلى لقائكِ! سهر | Sahar Beauty"}'::jsonb;
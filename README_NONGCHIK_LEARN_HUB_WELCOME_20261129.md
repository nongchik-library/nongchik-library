# NONGCHIK LEARN HUB – Welcome Page Update
วันที่ปรับปรุง: 29 พฤศจิกายน 2569

## รายการปรับปรุง
- เปลี่ยนชื่อหน้าแรกเป็น NONGCHIK LEARN HUB
- เพิ่มชื่อภาษาไทย "คลังความรู้และแหล่งเรียนรู้หนองจิก"
- เพิ่มข้อความ "ศูนย์กลางการเรียนรู้ตลอดชีวิต"
- เพิ่มชื่อหน่วยงาน "ศูนย์ส่งเสริมการเรียนรู้ระดับอำเภอหนองจิก"
- เพิ่มคำขวัญ "KNOWLEDGE • WISDOM • LIFELONG LEARNING"
- ปรับข้อความหัวเรื่องเป็นสีขาว และคำขวัญเป็นสีทองเพื่อให้อ่านชัด
- เพิ่มภาพพื้นหลังบรรยากาศหนองจิกที่มีวัดไทย มัสยิด วัดจีน ทะเล ภูเขา และทุ่งนา พร้อมชั้นสีกรมท่าโปร่งแสง
- คงปุ่มเข้าชมสำหรับประชาชน/ผู้เรียน และเข้าสู่ระบบสำหรับผู้ดูแลระบบ/เจ้าหน้าที่ พร้อมเส้นทางการทำงานเดิม

## ไฟล์ที่เปลี่ยน
- `lib/pages/welcome_page.dart`
- `pubspec.yaml`
- เพิ่ม `assets/nongchik_learn_hub_background.jpg`

## วิธีทดสอบ
จากโฟลเดอร์โปรเจกต์ รัน:
```powershell
flutter pub get
flutter analyze
flutter run -d chrome --web-port 8080 --dart-define=SUPABASE_URL=$env:SUPABASE_URL --dart-define=SUPABASE_PUBLISHABLE_KEY=$env:SUPABASE_PUBLISHABLE_KEY
```

หมายเหตุ: ยังไม่ได้ทดสอบ Flutter Analyze/Build ในสภาพแวดล้อมนี้ และยังไม่ได้ Deploy หรือแก้ไขฐานข้อมูล/ข้อมูล Google Drive ใด ๆ

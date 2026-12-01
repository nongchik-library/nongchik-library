# Mobile Performance Optimization – Nongchik Library

การปรับปรุงชุดนี้ทำบนฐาน `nongchik-library-v1.4-ebook-analytics-fix-random-range` โดยมุ่งลดภาระการวาดหน้าจอและการใช้หน่วยความจำภาพบนมือถือ/แท็บเล็ต

## รายการที่ปรับ
- จำกัด decoded image cache ไว้ที่ 120 รายการ / 64 MiB เพื่อควบคุมการใช้หน่วยความจำระหว่างเลื่อนหน้าที่มีภาพจำนวนมาก
- เปลี่ยน splash effect จาก InkSparkle เป็น InkRipple ซึ่งมีภาระการวาดเบากว่า
- ลด elevation และ shadow ของ Card, AppBar, ปุ่ม และ FloatingActionButton ในธีมส่วนกลาง
- กำหนด cacheWidth/cacheHeight ให้ภาพ thumbnail ที่มีขนาดแสดงผลชัดเจน เพื่อลดการเก็บภาพความละเอียดเกินจำเป็น

## สิ่งที่ไม่ได้เปลี่ยน
- ไม่แก้ schema, table, view, policy หรือ function ใน Supabase
- ไม่เปลี่ยนการเชื่อมต่อหรือโครงสร้างไฟล์ Google Drive
- ไม่เปลี่ยนเส้นทางเมนู สิทธิ์ผู้ใช้ หรือ logic การบันทึกข้อมูล
- คงธีมสีและองค์ประกอบหน้าจอหลักไว้

## วิธีทดสอบบนเครื่อง Windows
จากโฟลเดอร์โปรเจกต์ ให้รัน:

```powershell
flutter pub get
flutter analyze
flutter run -d chrome --dart-define-from-file=config.json
```

สำหรับการทดสอบบนมือถือจริง ให้ build/release และทดสอบด้วยเครื่อง Android/iOS จริง เพราะความลื่นไหลต่างจาก Chrome บนคอมพิวเตอร์ และควรเปรียบเทียบในโหมด profile/release ไม่ใช่ debug เพียงอย่างเดียว

หมายเหตุ: สภาพแวดล้อมที่จัดทำไฟล์นี้ไม่มี Flutter SDK จึงยังไม่ได้รัน `flutter analyze` หรือ build ยืนยันผล ต้องรันทดสอบตามขั้นตอนด้านบนก่อนนำขึ้นใช้งานจริง

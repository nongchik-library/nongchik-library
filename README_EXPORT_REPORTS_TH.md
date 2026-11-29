# เพิ่มการพิมพ์และส่งออกรายงานโครงการพัฒนาอาชีพชุมชน

## สิ่งที่เพิ่ม
- ปุ่ม **พิมพ์รายงาน** เปิดหน้าต่างพิมพ์ของเบราว์เซอร์ผ่าน PDF
- ปุ่ม **PDF** ดาวน์โหลดรายงาน PDF พร้อมภาพกิจกรรมจาก Google Drive
- ปุ่ม **Word** ดาวน์โหลดเอกสาร Word-compatible `.doc` พร้อมภาพกิจกรรม (เปิดและแก้ไขต่อใน Microsoft Word ได้)
- ปุ่ม **Excel** ดาวน์โหลดไฟล์ SpreadsheetML `.xls` มีเฉพาะข้อความและตัวเลข ไม่มีภาพกิจกรรม

## วิธีติดตั้งและรัน
1. เปิดโฟลเดอร์โปรเจกต์นี้ด้วย VS Code
2. รัน `flutter pub get`
3. รันคำสั่งเดิมที่ใช้เปิดเว็บ โดยส่ง `SUPABASE_PUBLISHABLE_KEY` ด้วย `--dart-define` เช่น
   `flutter run -d chrome --web-port 8080 --dart-define=SUPABASE_PUBLISHABLE_KEY="YOUR_EXISTING_PUBLISHABLE_KEY"`
4. เปิดเมนูโครงการพัฒนาอาชีพชุมชน แล้วคลิกการ์ดเพื่อเข้าหน้ารายละเอียด
5. ใช้ปุ่มพิมพ์ / PDF / Word / Excel ด้านบนรายละเอียด

หมายเหตุ: ไฟล์ Word เป็น `.doc` แบบ HTML ที่ Microsoft Word เปิดได้ ไม่ใช่แพ็กเกจ `.docx` แบบ OOXML; Excel เป็น `.xls` แบบ SpreadsheetML ซึ่ง Excel เปิดได้ ข้อมูล Excel ไม่รวมภาพตามที่กำหนด

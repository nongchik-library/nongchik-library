# ห้องสมุดเคลื่อนที่สำหรับชาวตลาด — รูปภาพ พิกัด และการอนุมัติ

## สิ่งที่เพิ่ม
- เลือกรูปภาพหลายภาพจากเครื่อง และอัปโหลดผ่าน Supabase Edge Function `drive-upload` ไปยัง Google Drive
- เก็บรหัสไฟล์ Drive ใน `photo_drive_ids` ของข้อมูลตลาด
- บันทึกละติจูด/ลองจิจูดได้เอง หรือใช้ปุ่ม GPS เพื่ออ่านตำแหน่งปัจจุบัน
- ข้อมูลใหม่และข้อมูลที่แก้ไขจะเป็น `pending` เสมอ
- เฉพาะ Admin เท่านั้นที่อนุมัติ/ไม่อนุมัติได้ผ่าน RPC
- Public View แสดงเฉพาะรายการ `approved`; ภาพจะแสดงในหน้ารายละเอียดสาธารณะ
- แชร์ลิงก์หน้ารวม/รายตลาดยังคงใช้ `share_table` และ `share_record`

## ขั้นตอนฐานข้อมูล
หลังจาก SQL เดิม `SQL_MOBILE_MARKET_LIBRARY.sql` ถูกติดตั้งแล้ว ให้รันไฟล์นี้ใน Supabase SQL Editor:
`SQL_MOBILE_MARKET_LIBRARY_APPROVAL_PHOTOS_GPS.sql`

ไฟล์ migration นี้เพิ่มคอลัมน์รูปภาพ/พิกัด/สถานะ, trigger ป้องกันครูเปลี่ยนสถานะอนุมัติเอง, RPC สำหรับ Admin และปรับ Public View ให้แสดงเฉพาะรายการอนุมัติแล้ว

## ทดสอบในเครื่อง
จากโฟลเดอร์ที่มี `pubspec.yaml`:
```powershell
flutter pub get
flutter run -d chrome --dart-define-from-file=config.json
```

## หมายเหตุ
- การใช้ GPS ในเว็บต้องเปิดผ่าน localhost หรือ HTTPS และอนุญาต Location ใน Chrome
- Edge Function `drive-upload` และ `drive-image` ที่ใช้อยู่ต้อง deploy/ทำงานได้ และ Google Drive OAuth/credentials ต้องพร้อม
- รูปภาพถูกอัปโหลดจริงเมื่อกดบันทึก; หากบันทึกฐานข้อมูลล้มเหลวอาจต้องตรวจสอบไฟล์ orphan บน Drive
- ต้องให้ Admin อนุมัติข้อมูลเดิมที่ยังมีสถานะ `pending` ก่อนจึงจะปรากฏในหน้าประชาชน/ผู้เรียน
- ยังไม่ควร deploy เว็บไซต์จริงจนกว่าจะทดสอบอัปโหลดรูปภาพ, GPS, อนุมัติ และการแสดงผลสาธารณะครบถ้วน

# V17 – แก้ไขฟอนต์ PDF หน้าประชาชน

- คง Noto Sans Thai เป็นฟอนต์หลักสำหรับอักษรภาษาไทย
- เพิ่ม DejaVu Sans และ DejaVu Sans Bold เป็นฟอนต์สำรองสำหรับอักษรละติน ตัวเลข และเครื่องหมายที่ไม่มีในไฟล์ Noto Sans Thai แบบ subset
- แก้เฉพาะการสร้าง PDF ใน `lib/services/public_export_service.dart`
- ไม่เปลี่ยนระบบเผยแพร่ข้อมูล, Supabase, Google Drive, Word หรือ Excel

วิธีใช้งาน: แตก ZIP, เปิดโฟลเดอร์ด้วย VS Code, รัน `flutter pub get` แล้วทดสอบส่งออก PDF ใหม่

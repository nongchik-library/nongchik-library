# Nongchik Library V138

## สิ่งที่เพิ่มใน V138

- เพิ่มเมนูหลัก **มุมหนังสือหมู่บ้าน**
- ใช้โครงสร้างการเพิ่ม/แก้ไข/อนุมัติข้อมูลแบบเดียวกับ 7 เมนูเดิม
- ใช้ Supabase ตารางใหม่ `village_book_corners`
- ใช้ Google Drive โครงสร้างเดียวกับเมนูอื่น โดยอ้างอิงชื่อเมนู `มุมหนังสือหมู่บ้าน`
- เพิ่ม Sidebar เมนูหลักด้านซ้าย
- เพิ่ม Dashboard แสดงความก้าวหน้ารายตำบล
- แสดงจำนวนข้อมูลรายเมนูและรายตำบล
- เพิ่มปุ่มพิมพ์รายงาน
- เพิ่มดาวน์โหลด PDF
- เพิ่มดาวน์โหลด Word
- เพิ่มช่องข้อมูลความจุรองรับผู้เรียนรู้และที่จอดรถ (ใช้ `ADD COLUMN IF NOT EXISTS`)

## SQL ที่ต้องรันใน Supabase

เปิด Supabase Dashboard → SQL Editor แล้วรันไฟล์:

`supabase_v138_village_book_corners.sql`

ต้องรัน SQL ให้สำเร็จก่อนเปิดทดสอบเมนู **มุมหนังสือหมู่บ้าน**

## การติดตั้งแพ็กเกจ

ในโฟลเดอร์โปรเจกต์รัน:

```powershell
flutter pub get
```

จากนั้นทดสอบแบบปลอดภัยโดยไม่ต้องสร้าง `config.json`:

```powershell
.\tools\run_v138.ps1
```

สคริปต์จะถาม `SUPABASE_PUBLISHABLE_KEY` แบบซ่อนการพิมพ์ และส่งค่าให้ Flutter ผ่าน `--dart-define` โดยไม่บันทึก Key ลงไฟล์โปรเจกต์

ถ้า PowerShell ป้องกันการรันสคริปต์ ให้ใช้:

```powershell
Set-ExecutionPolicy -Scope Process Bypass
.\tools\run_v138.ps1
```

## Google Drive

V138 ไม่เปลี่ยน Edge Function หรือ OAuth secret เดิม และไม่เปลี่ยนโครงสร้าง Drive เดิมของ 7 เมนู

## GitHub Pages

Workflow เดิมยังใช้ `/nongchik-library/` และ Supabase secrets เดิม


## การ Build Web ในเครื่อง

ใช้:

```powershell
.\tools\build_v138.ps1
```

ไม่จำเป็นต้องมี `config.json` ในเครื่อง และไม่ต้องใส่ Publishable Key ลง Git

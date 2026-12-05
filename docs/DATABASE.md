# Struktur Database LindungiKita

Database: **MySQL / MariaDB** (Laragon), nama database `lindungikita`, charset `utf8mb4`.
Skema dan data awal ada di `backend/database.sql`.

Skema ini sengaja **tanpa FOREIGN KEY** agar impor tidak gagal di semua versi MySQL/MariaDB Laragon. Relasi antartabel dijaga oleh kode API (`backend/index.php`).

> Peringatan: `database.sql` menghapus (`DROP`) lalu membuat ulang semua tabel. Mengimpornya ulang akan **menghapus seluruh data**.

## Ringkasan tabel

| Tabel | Fungsi |
|---|---|
| `users` | Akun pelapor, petugas, dan admin |
| `reports` | Laporan kasus (anonim atau bernama) |
| `evidence` | Metadata berkas bukti (isi berkas terenkripsi di disk) |
| `messages` | Chat antara pelapor dan petugas pada satu kasus |
| `trusted_contacts` | Kontak tepercaya milik pelapor (untuk SOS) |
| `emergency_events` | Catatan SOS yang dikirim pelapor |
| `resources` | Daftar lembaga bantuan |
| `audit_logs` | Jejak aksi penting |

## Relasi (logis)

```
users 1 ──< reports            (reports.user_id, NULL jika pelapor tanpa akun)
users 1 ──< reports            (reports.petugas_id, petugas penanggung jawab)
reports 1 ──< evidence         (evidence.report_id)
reports 1 ──< messages         (messages.report_id)
users 1 ──< trusted_contacts   (trusted_contacts.user_id)
users 1 ──< emergency_events   (emergency_events.user_id)
users 1 ──< audit_logs         (audit_logs.user_id, NULL untuk aksi tanpa login)
```

## Detail tabel

### users
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | INT UNSIGNED, PK, auto increment | |
| nama | VARCHAR(100) | |
| email | VARCHAR(150), UNIQUE | |
| password_hash | VARCHAR(255) | hash bcrypt, bukan kata sandi asli |
| role | ENUM('pelapor','petugas','admin') | default `pelapor` |
| no_hp | VARCHAR(25), NULL | |
| instansi | VARCHAR(150), NULL | untuk petugas dan admin |
| wilayah | VARCHAR(80), NULL | |
| aktif | TINYINT(1) | 1 aktif, 0 dinonaktifkan |
| created_at | TIMESTAMP | |

### reports
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | INT UNSIGNED, PK | |
| case_no | VARCHAR(30), UNIQUE | nomor kasus, mis. `LK-261117-4B6BB` |
| access_hash | VARCHAR(255) | hash kode akses (kode asli hanya tampil sekali ke pelapor) |
| user_id | INT UNSIGNED, NULL | NULL jika pelapor tanpa akun, atau laporan anonim |
| anonim | TINYINT(1) | default 1 |
| kategori | ENUM('seksual','kdrt','perundungan','lainnya') | |
| judul | VARCHAR(150) | |
| deskripsi | TEXT | kronologi |
| lokasi, wilayah | VARCHAR, NULL | |
| tanggal_kejadian | DATE, NULL | |
| urgensi | ENUM('rendah','sedang','tinggi','kritis') | default `sedang`; dinilai otomatis dari kategori dan kata kunci, dapat diubah petugas |
| status | ENUM('diterima','diverifikasi','ditangani','selesai') | default `diterima` |
| petugas_id | INT UNSIGNED, NULL | petugas pertama yang mengubah kasus |
| catatan_petugas | TEXT, NULL | keterangan petugas, **terlihat oleh pelapor** |
| created_at, updated_at | TIMESTAMP | |

Indeks: `status`, `wilayah`, `kategori`.
Catatan tampilan: nilai `ditangani` di database ditampilkan sebagai "Sedang diproses" di aplikasi.

### evidence
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | INT UNSIGNED, PK | |
| report_id | INT UNSIGNED | laporan pemilik bukti |
| nama_asli | VARCHAR(200) | nama berkas dari pelapor |
| stored_name | VARCHAR(80) | nama acak di disk (berkas terenkripsi AES-256-GCM) |
| mime | VARCHAR(100) | jenis berkas |
| ukuran | INT UNSIGNED | ukuran dalam byte |
| sha256 | CHAR(64) | hash berkas asli, diperiksa setiap berkas dibuka |
| iv, tag | VARCHAR(40) | parameter enkripsi AES-GCM per berkas |
| uploaded_at | TIMESTAMP | stempel waktu |

### messages
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | INT UNSIGNED, PK | |
| report_id | INT UNSIGNED | kasus tempat chat berlangsung |
| sender | ENUM('pelapor','petugas') | |
| sender_id | INT UNSIGNED, NULL | id pengirim (NULL untuk pelapor tanpa akun) |
| isi | TEXT | |
| created_at | TIMESTAMP | |

### trusted_contacts
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | INT UNSIGNED, PK | |
| user_id | INT UNSIGNED | pemilik kontak (maksimal 5 per pelapor, dijaga oleh API) |
| nama | VARCHAR(100) | |
| no_hp | VARCHAR(25) | |

### emergency_events
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | INT UNSIGNED, PK | |
| user_id | INT UNSIGNED | pelapor yang menekan SOS |
| lat, lng | DECIMAL(10,7), NULL | koordinat lokasi |
| created_at | TIMESTAMP | |

### resources
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | INT UNSIGNED, PK | |
| nama | VARCHAR(150) | nama lembaga |
| kategori | VARCHAR(50) | mis. Layanan Nasional, Darurat |
| kontak | VARCHAR(100) | nomor atau kontak |
| deskripsi | VARCHAR(255), NULL | |

Data awal: SAPA 129, WhatsApp SAPA 129, Komnas Perempuan, LPSK, KPAI, Polisi 110, Ambulans 119.

### audit_logs
| Kolom | Tipe | Keterangan |
|---|---|---|
| id | INT UNSIGNED, PK | |
| user_id | INT UNSIGNED, NULL | pelaku aksi |
| aksi | VARCHAR(60) | mis. login, perubahan kasus, pembukaan bukti, SOS |
| detail | VARCHAR(255), NULL | |
| ip | VARCHAR(45), NULL | |
| created_at | TIMESTAMP | |

Indeks: `aksi`.

## Data awal akun demo

| Peran | Email | Kata sandi |
|---|---|---|
| admin | admin@lindungikita.id | Admin123! |
| petugas | petugas@lindungikita.id | Petugas123! |
| pelapor | pelapor@lindungikita.id | Pelapor123! |

Kata sandi di database tersimpan sebagai hash bcrypt. Ganti kata sandi akun demo sebelum aplikasi dibuka ke publik.

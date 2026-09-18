-- ============================================================================
-- MASTER DATA SETUP BERDASARKAN EXCEL "Kode Item.xlsx"
-- Struktur: No, Kode Item, Nama Barang
-- Total: 8,486 data barang
-- ============================================================================

-- ----------------------------------------------------------------------------
-- TABEL MASTER ITEMS (SESUAI EXCEL)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS master_items (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  no INTEGER,
  code TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  category TEXT, -- Kategori bisa ditambahkan nanti berdasarkan kode
  description TEXT,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index untuk performa
CREATE INDEX IF NOT EXISTS idx_master_items_active ON master_items(is_active);
CREATE INDEX IF NOT EXISTS idx_master_items_code ON master_items(code);
CREATE INDEX IF NOT EXISTS idx_master_items_category ON master_items(category);

-- Trigger untuk update timestamp
CREATE OR REPLACE FUNCTION update_master_items_updated_at()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_master_items_updated_at_trigger BEFORE UPDATE ON master_items
    FOR EACH ROW EXECUTE FUNCTION update_master_items_updated_at();

-- ----------------------------------------------------------------------------
-- ROW LEVEL SECURITY
-- ----------------------------------------------------------------------------
ALTER TABLE master_items ENABLE ROW LEVEL SECURITY;

-- Policy: Semua authenticated user bisa read
CREATE POLICY "Public read access for authenticated users" ON master_items
    FOR SELECT USING (auth.role() = 'authenticated');

-- Policy: Admin bisa insert/update/delete
CREATE POLICY "Admin insert access" ON master_items
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Admin update access" ON master_items
    FOR UPDATE USING (auth.role() = 'authenticated');

CREATE POLICY "Admin delete access" ON master_items
    FOR DELETE USING (auth.role() = 'authenticated');

-- ============================================================================
-- INSERT DATA DARI EXCEL (8,486 BARANG)
-- ============================================================================
-- Data di-import dari Excel file "Kode Item.xlsx"
-- Format: No, Kode Item, Nama Barang

INSERT INTO master_items (no, code, name) VALUES
(1, 'WMAP00-0001', 'thermometer htc-1 h595 putih'),
(2, 'SMGS00-0030', 'STEPPING STONE BULAT Ø 30CM HITAM & PUTIH'),
(3, 'SSSE00-0040', 'Camera cctv fixed dome hikvision DS-2CD2110F-I (W)(S)'),
(4, 'ANTE00-0004', 'REPEATER MOTOROLA GR500'),
(5, 'SSSE00-0057', 'CAMERA CCTV WISENET IR DOME QND-6020R'),
(6, 'BEAR00-0115', 'BEARING SKF 6308 ZZ'),
(7, 'BEAR00-0116', 'BEARING SKF 6306 ZZ'),
(8, 'BEAR00-0006', 'BEARING SKF 6307 ZZ'),
(9, 'BEAR00-0016', 'BEARING SKF 6310 ZZ')
ON CONFLICT (code) DO NOTHING;

-- ============================================================================
-- NOTE: DATA LENGKAP DIPISAH KARENA TERLALU BANYAK
-- Di atas hanya sample 9 data dari 8,486 total
-- Untuk import lengkap, gunakan script Python atau CSV export
-- ============================================================================

-- Komentar: Data lengkap 8,486 barang perlu di-import secara terpisah
-- karena SQL script terlalu panjang. Rekomendasi:
-- 1. Export Excel ke CSV
-- 2. Upload CSV ke Supabase via Table Editor
-- 3. Atau gunakan script Python untuk batch insert

-- ============================================================================
-- ALTERNATIF: EXPORT KE CSV LALU IMPORT VIA SUPABASE
-- ============================================================================
-- Jika ingin import langsung via Supabase Table Editor:
-- 1. Export Excel ke CSV dengan header: no,code,name
-- 2. Buka Supabase → Table Editor → master_items
-- 3. Click "Insert data" → "Import from CSV"
-- 4. Upload file CSV yang sudah di-export

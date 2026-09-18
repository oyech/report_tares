-- ============================================================================
-- MASTER DATA SETUP FOR REPORT ENG
-- Supabase SQL Script untuk membuat tabel master data
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. MASTER LOCATIONS (Lokasi Pekerjaan)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS master_locations (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  area TEXT,
  code TEXT UNIQUE,
  description TEXT,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index untuk performa
CREATE INDEX IF NOT EXISTS idx_master_locations_active ON master_locations(is_active);
CREATE INDEX IF NOT EXISTS idx_master_locations_area ON master_locations(area);

-- ----------------------------------------------------------------------------
-- 2. MASTER JOBS (Jenis Pekerjaan)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS master_jobs (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  code TEXT UNIQUE,
  category TEXT,
  description TEXT,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index untuk performa
CREATE INDEX IF NOT EXISTS idx_master_jobs_active ON master_jobs(is_active);
CREATE INDEX IF NOT EXISTS idx_master_jobs_category ON master_jobs(category);

-- ----------------------------------------------------------------------------
-- 3. MASTER CATEGORIES (Kategori Pekerjaan/Barang)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS master_categories (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  code TEXT UNIQUE,
  description TEXT,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index untuk performa
CREATE INDEX IF NOT EXISTS idx_master_categories_active ON master_categories(is_active);

-- ----------------------------------------------------------------------------
-- 4. MASTER PRIORITIES (Prioritas Pekerjaan)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS master_priorities (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  code TEXT UNIQUE,
  level INTEGER DEFAULT 0, -- 1=Low, 2=Medium, 3=High, 4=Critical
  color TEXT, -- Hex color code untuk UI
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index untuk performa
CREATE INDEX IF NOT EXISTS idx_master_priorities_active ON master_priorities(is_active);
CREATE INDEX IF NOT EXISTS idx_master_priorities_level ON master_priorities(level);

-- ----------------------------------------------------------------------------
-- 5. MASTER ITEMS (Barang/Material)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS master_items (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  code TEXT UNIQUE,
  category_id UUID REFERENCES master_categories(id) ON DELETE SET NULL,
  unit TEXT, -- satuan (pcs, kg, meter, dll)
  description TEXT,
  specifications TEXT, -- spesifikasi teknis
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index untuk performa
CREATE INDEX IF NOT EXISTS idx_master_items_active ON master_items(is_active);
CREATE INDEX IF NOT EXISTS idx_master_items_category ON master_items(category_id);
CREATE INDEX IF NOT EXISTS idx_master_items_code ON master_items(code);

-- ----------------------------------------------------------------------------
-- 6. MASTER EQUIPMENT (Peralatan)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS master_equipment (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  code TEXT UNIQUE,
  category TEXT,
  description TEXT,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index untuk performa
CREATE INDEX IF NOT EXISTS idx_master_equipment_active ON master_equipment(is_active);

-- ----------------------------------------------------------------------------
-- 7. MASTER SUPERVISORS (Supervisor/Penanggung Jawab)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS master_supervisors (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  area TEXT,
  department TEXT,
  contact TEXT,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Index untuk performa
CREATE INDEX IF NOT EXISTS idx_master_supervisors_active ON master_supervisors(is_active);
CREATE INDEX IF NOT EXISTS idx_master_supervisors_area ON master_supervisors(area);

-- ----------------------------------------------------------------------------
-- TRIGGER UNTUK UPDATED_AT
-- ----------------------------------------------------------------------------
-- Function untuk update timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Trigger untuk setiap tabel master
CREATE TRIGGER update_master_locations_updated_at BEFORE UPDATE ON master_locations
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_master_jobs_updated_at BEFORE UPDATE ON master_jobs
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_master_categories_updated_at BEFORE UPDATE ON master_categories
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_master_priorities_updated_at BEFORE UPDATE ON master_priorities
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_master_items_updated_at BEFORE UPDATE ON master_items
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_master_equipment_updated_at BEFORE UPDATE ON master_equipment
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_master_supervisors_updated_at BEFORE UPDATE ON master_supervisors
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- ============================================================================
-- SAMPLE DATA (Data Contoh)
-- ============================================================================

-- Sample Locations
INSERT INTO master_locations (name, area, code, description) VALUES
('Elektronik (NOC)', 'Tower A', 'LOC-001', 'Network Operations Center'),
('Server Room', 'Tower A', 'LOC-002', 'Server dan Storage'),
('Power Plant', 'Tower B', 'LOC-003', 'Pembangkit Listrik'),
('Mechanical Room', 'Tower B', 'LOC-004', 'Sistem HVAC dan Plumbing'),
('Parking Area', 'Tower C', 'LOC-005', 'Area Parkir Kendaraan')
ON CONFLICT (code) DO NOTHING;

-- Sample Jobs
INSERT INTO master_jobs (name, code, category, description) VALUES
('Laporan Elektronik NOC', 'JOB-001', 'Electronics', 'Monitoring dan maintenance sistem elektronik'),
('Server Maintenance', 'JOB-002', 'IT', 'Maintenance server rutin'),
('Power System Check', 'JOB-003', 'Electrical', 'Pengecekan sistem kelistrikan'),
('HVAC Maintenance', 'JOB-004', 'Mechanical', 'Maintenance sistem pendingin'),
('Security Check', 'JOB-005', 'Security', 'Pengecekan keamanan area')
ON CONFLICT (code) DO NOTHING;

-- Sample Categories
INSERT INTO master_categories (name, code, description) VALUES
('Electronics', 'CAT-001', 'Peralatan elektronik'),
('IT Equipment', 'CAT-002', 'Peralatan IT dan jaringan'),
('Electrical', 'CAT-003', 'Sistem kelistrikan'),
('Mechanical', 'CAT-004', 'Sistem mekanikal'),
('Security', 'CAT-005', 'Keamanan')
ON CONFLICT (code) DO NOTHING;

-- Sample Priorities
INSERT INTO master_priorities (name, code, level, color) VALUES
('Low', 'PRI-001', 1, '#4CAF50'),
('Medium', 'PRI-002', 2, '#2196F3'),
('High', 'PRI-003', 3, '#FF9800'),
('Critical', 'PRI-004', 4, '#F44336')
ON CONFLICT (code) DO NOTHING;

-- Sample Items
INSERT INTO master_items (name, code, category_id, unit, description) VALUES
('Server Rack 42U', 'ITEM-001', (SELECT id FROM master_categories WHERE code = 'CAT-002'), 'unit', 'Rack server 42U'),
('UPS 5KVA', 'ITEM-002', (SELECT id FROM master_categories WHERE code = 'CAT-003'), 'unit', 'Uninterruptible Power Supply'),
('Fire Extinguisher', 'ITEM-003', (SELECT id FROM master_categories WHERE code = 'CAT-001'), 'unit', 'Alat pemadam api'),
('CCTV Camera', 'ITEM-004', (SELECT id FROM master_categories WHERE code = 'CAT-005'), 'unit', 'Kamera CCTV'),
('Network Switch', 'ITEM-005', (SELECT id FROM master_categories WHERE code = 'CAT-002'), 'unit', 'Switch jaringan')
ON CONFLICT (code) DO NOTHING;

-- Sample Equipment
INSERT INTO master_equipment (name, code, category, description) VALUES
('Multimeter Digital', 'EQ-001', 'Electrical', 'Alat ukur elektrik'),
('Thermal Camera', 'EQ-002', 'Electronics', 'Kamera thermal'),
('Cable Tester', 'EQ-003', 'IT', 'Alat test kabel'),
('Power Analyzer', 'EQ-004', 'Electrical', 'Analisis daya listrik')
ON CONFLICT (code) DO NOTHING;

-- Sample Supervisors
INSERT INTO master_supervisors (name, area, department, contact) VALUES
('Ahmad Supriadi', 'Tower A', 'IT', 'ahmad@company.com'),
('Budi Santoso', 'Tower B', 'Facility', 'budi@company.com'),
('Citra Dewi', 'Tower C', 'Security', 'citra@company.com')
ON CONFLICT DO NOTHING;

-- ============================================================================
-- ROW LEVEL SECURITY (RLS) SETUP
-- ============================================================================

-- Enable RLS untuk semua tabel master
ALTER TABLE master_locations ENABLE ROW LEVEL SECURITY;
ALTER TABLE master_jobs ENABLE ROW LEVEL SECURITY;
ALTER TABLE master_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE master_priorities ENABLE ROW LEVEL SECURITY;
ALTER TABLE master_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE master_equipment ENABLE ROW LEVEL SECURITY;
ALTER TABLE master_supervisors ENABLE ROW LEVEL SECURITY;

-- Policy: Semua user yang authenticated bisa read data master
CREATE POLICY "Public read access for authenticated users" ON master_locations
    FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "Public read access for authenticated users" ON master_jobs
    FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "Public read access for authenticated users" ON master_categories
    FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "Public read access for authenticated users" ON master_priorities
    FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "Public read access for authenticated users" ON master_items
    FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "Public read access for authenticated users" ON master_equipment
    FOR SELECT USING (auth.role() = 'authenticated');

CREATE POLICY "Public read access for authenticated users" ON master_supervisors
    FOR SELECT USING (auth.role() = 'authenticated');

-- Policy: Hanya admin yang bisa insert/update/delete (adjust sesuai kebutuhan)
CREATE POLICY "Admin insert access" ON master_locations
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Admin update access" ON master_locations
    FOR UPDATE USING (auth.role() = 'authenticated');

CREATE POLICY "Admin delete access" ON master_locations
    FOR DELETE USING (auth.role() = 'authenticated');

-- Policy serupa untuk tabel lain (sederhana untuk sekarang)
CREATE POLICY "Admin insert access" ON master_jobs
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Admin update access" ON master_jobs
    FOR UPDATE USING (auth.role() = 'authenticated');

CREATE POLICY "Admin delete access" ON master_jobs
    FOR DELETE USING (auth.role() = 'authenticated');

-- (Lanjutkan untuk tabel lain sesuai kebutuhan)
CREATE POLICY "Admin insert access" ON master_categories
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Admin update access" ON master_categories
    FOR UPDATE USING (auth.role() = 'authenticated');

CREATE POLICY "Admin delete access" ON master_categories
    FOR DELETE USING (auth.role() = 'authenticated');

CREATE POLICY "Admin insert access" ON master_priorities
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Admin update access" ON master_priorities
    FOR UPDATE USING (auth.role() = 'authenticated');

CREATE POLICY "Admin delete access" ON master_priorities
    FOR DELETE USING (auth.role() = 'authenticated');

CREATE POLICY "Admin insert access" ON master_items
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Admin update access" ON master_items
    FOR UPDATE USING (auth.role() = 'authenticated');

CREATE POLICY "Admin delete access" ON master_items
    FOR DELETE USING (auth.role() = 'authenticated');

CREATE POLICY "Admin insert access" ON master_equipment
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Admin update access" ON master_equipment
    FOR UPDATE USING (auth.role() = 'authenticated');

CREATE POLICY "Admin delete access" ON master_equipment
    FOR DELETE USING (auth.role() = 'authenticated');

CREATE POLICY "Admin insert access" ON master_supervisors
    FOR INSERT WITH CHECK (auth.role() = 'authenticated');

CREATE POLICY "Admin update access" ON master_supervisors
    FOR UPDATE USING (auth.role() = 'authenticated');

CREATE POLICY "Admin delete access" ON master_supervisors
    FOR DELETE USING (auth.role() = 'authenticated');

-- ============================================================================
-- DONE
-- ============================================================================
-- Script ini akan membuat 7 tabel master data:
-- 1. master_locations - Lokasi pekerjaan
-- 2. master_jobs - Jenis pekerjaan
-- 3. master_categories - Kategori
-- 4. master_priorities - Prioritas
-- 5. master_items - Barang/material
-- 6. master_equipment - Peralatan
-- 7. master_supervisors - Supervisor
--
-- Setiap tabel memiliki:
-- - UUID primary key
-- - Code unik untuk referensi
-- - Timestamp tracking (created_at, updated_at)
-- - Soft delete dengan field is_active
-- - Index untuk performa
-- - RLS untuk security
-- -- Sample data untuk testing

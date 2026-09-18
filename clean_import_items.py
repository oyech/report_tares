#!/usr/bin/env python3
"""
Script untuk clean dan import data barang dari Excel ke Supabase
Menangani duplikat data dengan strategi yang lebih baik
"""

import pandas as pd
import sys
import os

# Baca Excel file
excel_file = '/Users/soleh/Downloads/Kode Item.xlsx'
df = pd.read_excel(excel_file, header=1)

# Clean data - remove header row if included
df = df[df['Kode Item'].notna() & (df['Kode Item'] != 'Kode Item')]

print(f"Original data: {len(df)} rows")
print(f"Unique codes: {df['Kode Item'].nunique()}")
print(f"Duplicates: {len(df) - df['Kode Item'].nunique()}")

# Strategy untuk handle duplikat:
# 1. Keep first occurrence untuk duplikat persis
# 2. Tandai duplikat dengan nama berbeda untuk review manual

# Check duplikat dengan nama berbeda
dup_with_diff_names = df[df.duplicated(subset=['Kode Item'], keep=False)].groupby('Kode Item').agg({
    'Nama Barang': ['nunique', lambda x: list(x)]
})
dup_with_diff_names.columns = ['unique_names', 'all_names']
conflicts = dup_with_diff_names[dup_with_diff_names['unique_names'] > 1]

print(f"\n=== CONFLICTS ({len(conflicts)} codes with different names) ===")
for code, row in conflicts.head(10).iterrows():
    print(f"\nCode: {code}")
    print(f"  Different names: {row['unique_names']}")
    print(f"  All names: {row['all_names']}")

if len(conflicts) > 10:
    print(f"\n... and {len(conflicts) - 10} more conflicts")

# Save conflicts untuk review manual
conflicts_file = '/Users/soleh/report-eng/duplicate_conflicts.csv'
conflicts.reset_index().to_csv(conflicts_file, index=False)
print(f"\nConflicts saved to: {conflicts_file}")

# Clean data - remove duplikat (keep first)
df_clean = df.drop_duplicates(subset=['Kode Item'], keep='first')

print(f"\n=== CLEANED DATA ===")
print(f"Original: {len(df)} rows")
print(f"After removing duplicates: {len(df_clean)} rows")
print(f"Removed: {len(df) - len(df_clean)} duplicates")

# Convert to Supabase-compatible format
supabase_data = []
for _, row in df_clean.iterrows():
    item = {
        'no': int(row['No']) if pd.notna(row['No']) else None,
        'code': str(row['Kode Item']).strip(),
        'name': str(row['Nama Barang']).strip(),
        'is_active': True
    }
    supabase_data.append(item)

# Export to CSV
csv_file = '/Users/soleh/report-eng/master_items_clean.csv'
df_clean_export = pd.DataFrame(supabase_data)
df_clean_export.to_csv(csv_file, index=False)
print(f"\nCleaned CSV exported to: {csv_file}")

# Generate SQL INSERT statements (batch of 500 per file)
batch_size = 500
total_batches = (len(supabase_data) + batch_size - 1) // batch_size

for i in range(total_batches):
    start_idx = i * batch_size
    end_idx = min((i + 1) * batch_size, len(supabase_data))
    batch = supabase_data[start_idx:end_idx]
    
    sql_file = f'/Users/soleh/report-eng/master_items_clean_batch_{i+1}.sql'
    with open(sql_file, 'w') as f:
        f.write(f"-- Batch {i+1}/{total_batches}\n")
        f.write(f"-- Items {start_idx+1} to {end_idx}\n")
        f.write(f"-- Total unique items: {len(supabase_data)}\n\n")
        f.write("INSERT INTO master_items (no, code, name, is_active) VALUES\n")
        
        values = []
        for item in batch:
            no = item['no']
            code = item['code'].replace("'", "''")  # Escape single quotes
            name = item['name'].replace("'", "''")  # Escape single quotes
            values.append(f"({no}, '{code}', '{name}', true)")
        
        f.write(",\n".join(values))
        f.write("\nON CONFLICT (code) DO NOTHING;\n")
    
    print(f"SQL batch {i+1}/{total_batches} exported to: {sql_file}")

print("\n=== SUMMARY ===")
print(f"Total unique items: {len(supabase_data)}")
print(f"Conflicts to review: {len(conflicts)}")
print(f"Cleaned CSV: {csv_file}")
print(f"SQL batches: {total_batches} files")
print(f"Conflicts file: {conflicts_file}")

print("\n=== RECOMMENDATION ===")
print("1. Review duplicate_conflicts.csv untuk resolve konflik nama")
print("2. Import cleaned data via Supabase Table Editor atau SQL batches")
print("3. Setelah import, manual edit untuk resolve conflicts jika diperlukan")

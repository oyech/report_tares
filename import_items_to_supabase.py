#!/usr/bin/env python3
"""
Script untuk import data barang dari Excel ke Supabase
Berdasarkan file "Kode Item.xlsx"
"""

import pandas as pd
import sys
import os

# Baca Excel file
excel_file = '/Users/soleh/Downloads/Kode Item.xlsx'
df = pd.read_excel(excel_file, header=1)

# Clean data - remove header row if included
df = df[df['Kode Item'].notna() & (df['Kode Item'] != 'Kode Item')]

# Convert to Supabase-compatible format
supabase_data = []
for _, row in df.iterrows():
    item = {
        'no': int(row['No']) if pd.notna(row['No']) else None,
        'code': str(row['Kode Item']).strip(),
        'name': str(row['Nama Barang']).strip(),
        'is_active': True
    }
    supabase_data.append(item)

print(f"Total items to import: {len(supabase_data)}")

# Export to CSV for manual import
csv_file = '/Users/soleh/report-eng/master_items.csv'
df_clean = pd.DataFrame(supabase_data)
df_clean.to_csv(csv_file, index=False)
print(f"CSV exported to: {csv_file}")

# Generate SQL INSERT statements (batch of 1000 per file)
batch_size = 1000
total_batches = (len(supabase_data) + batch_size - 1) // batch_size

for i in range(total_batches):
    start_idx = i * batch_size
    end_idx = min((i + 1) * batch_size, len(supabase_data))
    batch = supabase_data[start_idx:end_idx]
    
    sql_file = f'/Users/soleh/report-eng/master_items_batch_{i+1}.sql'
    with open(sql_file, 'w') as f:
        f.write(f"-- Batch {i+1}/{total_batches}\n")
        f.write(f"-- Items {start_idx+1} to {end_idx}\n\n")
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

print("\n=== Import Options ===")
print("1. Manual import via Supabase Table Editor:")
print(f"   Upload: {csv_file}")
print("\n2. SQL Import (execute batch files in order):")
for i in range(total_batches):
    print(f"   master_items_batch_{i+1}.sql")
print("\n3. Direct Python import (requires supabase-py):")
print("   Install: pip install supabase")
print("   Run: python3 import_items_to_supabase_direct.py")

"""Complete the existing NOC report from the supplied September 8 PDF."""
import argparse
import copy
import hashlib
import json
import plistlib
import uuid
from pathlib import Path

import requests
from pypdf import PdfReader
from pypdf.generic import ContentStream

from import_extracted_reports import ROOT, check, dart_default

OUT = ROOT / 'output/import/elektronik_noc_08_sep_2026'
SOURCE = Path('/Users/soleh/Downloads/Elektronik__NOC_.pdf')
PREFS = Path('/Users/soleh/Library/Preferences/com.example.reportTares.plist')
REPORT_ID = '1788834914207'
OWNER_ID = 'b26d7629-4403-4c71-8f16-8b7e036fae29'
PIC = 'Tubagus Erwan | Risnandar'
GROUPS = [
    ('Tower E', 'Perbaikan pintu akses yang tidak lock di B1', 'Masalah di switch sering tidak lock, repair switch.', 'done', 5),
    ('Server room', 'Pemeriksaan dan Registrasi akses', 'Akses teregistrasi hari ini 13608', 'done', 3),
    ('Tower A B1', 'Pengecekan cctv mati.', 'setelah di cek kondisi ONT tidak dapat berkomunikasi (rusak).', 'berlanjut', 5),
    ('Tower E lantai B1', 'Complain tenan switch open door tidak berfungsi.', 'Hasil pengecekan kondisi switch korosi, sementara ditukar dengan push button milik noc.', 'done', 5),
    ('Tower A', 'Complain tenan akses lost.', 'Setelah di cek lost karen switch bypass on, matikan switch bypass dan tes fungsi akses sudah normal.', 'done', 4),
    ('UPS Elektronik', 'Pengecekan Harian UPS', 'Untuk UPS C/D di off, dikarenakan Capasitor UPS lemah hasil pemeriksaan dari vendor PT. MSC. Harus segera dilakukan pergantian.', 'berlanjut', 4),
    ('NOC', 'Pengecekan Sound Paging, Car Call, Billing Listrik, dan Elink.', 'Semua equipment berjalan dengan baik.', 'done', 5),
    ('Control Room', 'Fire Alarm', 'Fire alarm (Fire 90, Supervissory 11, Trouble 60)', 'done', 1),
    ('Tower E', 'PM Wallmount Rack Elsktronik', 'Lantai 18 sampai dengan lantai 26', 'done', 5),
]

def connection():
    config = ROOT / 'lib/config/supabase_config.dart'
    url = dart_default(config, 'url').rstrip('/')
    key = dart_default(config, 'anonKey')
    prefs = plistlib.loads(PREFS.read_bytes())
    session = json.loads(next(v for k, v in prefs.items() if k.startswith('flutter.sb-') and k.endswith('-auth-token')))
    return url, {'apikey': key, 'Authorization': 'Bearer ' + session['access_token']}

def read_report(url, headers):
    rows = check(requests.get(url + '/rest/v1/report_eng', headers=headers,
                 params={'id': 'eq.' + REPORT_ID, 'select': '*'}, timeout=30), 'Read report').json()
    assert len(rows) == 1
    row = rows[0]
    assert row['user_id'] == OWNER_ID and row['area_kerja'] == 'Elektronik (NOC)'
    assert row['created_date'].startswith('2026-09-08')
    return row

def save(name, data):
    (OUT / name).write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n')

def prepare():
    OUT.mkdir(parents=True, exist_ok=True)
    photos = OUT / 'photos'
    photos.mkdir(exist_ok=True)
    url, headers = connection()
    row = read_report(url, headers)
    assert len(row['report_items']) == 2, 'Reassess current contents before preparing again'
    save('before.json', row)
    reader = PdfReader(SOURCE)
    filenames = []
    for page in reader.pages:
        for args, op in ContentStream(page.get_contents(), reader).operations:
            if op != b'Do':
                continue
            obj = page['/Resources']['/XObject'][args[0]].get_object()
            assert obj['/Subtype'] == '/Image'
            photo = page.images[args[0]]
            filename = f'noc_08_{len(filenames) + 1:03d}' + Path(photo.name).suffix
            (photos / filename).write_bytes(photo.data)
            filenames.append(filename)
    assert len(filenames) == 37
    items, cursor = [], 0
    for index, (location, job, notes, status, count) in enumerate(GROUPS):
        if index < 2:
            item = copy.deepcopy(row['report_items'][index])
            assert item['location'] == location and len(item['imagePaths']) == count
        else:
            item = {
                'id': str(uuid.uuid5(uuid.NAMESPACE_URL, f'report-eng:noc:2026-09-08:{index + 1}')),
                'date': '2026-09-08T05:00:00Z',
                'imagePaths': [],
            }
        item.update(location=location, job=job, description=job, notes=notes,
                    status='ProgressStatus.' + status, assignedTo=PIC)
        item['imageFiles'] = filenames[cursor:cursor + count]
        cursor += count
        items.append(item)
    planned = {'pic': PIC, 'report_items': items}
    save('prepared.json', planned)
    save('source.json', {'source_pdf': str(SOURCE), 'sha256': hashlib.sha256(SOURCE.read_bytes()).hexdigest(),
                         'report_id': REPORT_ID, 'owner_id': OWNER_ID, 'photo_counts': [g[-1] for g in GROUPS]})
    print(json.dumps({'prepared_items': len(items), 'photos': cursor, 'new_photos_to_upload': 29}))

def apply():
    url, headers = connection()
    before = json.loads((OUT / 'before.json').read_text())
    current = read_report(url, headers)
    assert current == before, 'Report changed since preparation; merge needed'
    profile = check(requests.get(url + '/rest/v1/profiles', headers=headers,
                    params={'id': 'eq.' + OWNER_ID, 'select': 'display_name,area_kerja'}, timeout=30), 'Read owner').json()
    assert profile == [{'display_name': 'Tubagus Erwan', 'area_kerja': 'Elektronik (NOC)'}]
    planned = json.loads((OUT / 'prepared.json').read_text())
    state_file = OUT / '.upload_state.json'
    state = json.loads(state_file.read_text()) if state_file.exists() else {}
    private_key = dart_default(ROOT / 'lib/config/imagekit_config.dart', 'privateKey')
    for item in planned['report_items']:
        files = item.pop('imageFiles')
        if item['imagePaths']:
            continue
        for name in files:
            if name not in state:
                with (OUT / 'photos' / name).open('rb') as stream:
                    result = check(requests.post('https://upload.imagekit.io/api/v1/files/upload',
                        auth=(private_key, ''), files={'file': (name, stream, 'image/jpeg')},
                        data={'fileName': name, 'folder': '/report-eng/elektronik-noc/2026-09-08',
                              'useUniqueFileName': 'false', 'overwriteFile': 'false'}, timeout=60), 'Upload ' + name).json()
                state[name] = result['url']
                save('.upload_state.json', state)
                print('Uploaded ' + name, flush=True)
            item['imagePaths'].append(state[name])
    assert [len(i['imagePaths']) for i in planned['report_items']] == [g[-1] for g in GROUPS]
    save('submitted.json', planned)
    updated = check(requests.patch(url + '/rest/v1/report_eng',
        headers={**headers, 'Content-Type': 'application/json', 'Prefer': 'return=representation'},
        params={'id': 'eq.' + REPORT_ID, 'updated_at': 'eq.' + before['updated_at']},
        json=planned, timeout=60), 'Update report').json()
    assert len(updated) == 1, 'Report changed concurrently; update not applied'
    actual = read_report(url, headers)
    assert actual['report_items'] == planned['report_items'] and actual['pic'] == PIC
    assert actual['user_id'] == before['user_id'] and actual['created_date'] == before['created_date']
    save('verified.json', actual)
    print(json.dumps({'verified': True, 'report_id': REPORT_ID, 'owner': 'Tubagus Erwan',
                      'pic': PIC, 'items': len(actual['report_items']), 'photos': 37, 'done': 7, 'berlanjut': 2}))

if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('mode', choices=['prepare', 'apply'])
    args = parser.parse_args()
    prepare() if args.mode == 'prepare' else apply()

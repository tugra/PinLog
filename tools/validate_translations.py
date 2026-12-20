import json
from pathlib import Path

EXPECTED = 55
p = Path('assets/i18n/translations.json')
data = json.loads(p.read_text(encoding='utf-8'))
assert len(data) == EXPECTED, f'expected {EXPECTED} locales, got {len(data)}'
keys = set(data['en'])
for locale, values in data.items():
    assert set(values) == keys, f'{locale}: translation keys differ from English'
print(f'OK: {len(data)} locales, {len(keys)} keys each')

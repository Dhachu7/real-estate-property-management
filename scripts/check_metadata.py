"""Offline checks only; this is not Salesforce schema validation or org testing."""
from pathlib import Path
import xml.etree.ElementTree as E
import json
root=Path(__file__).resolve().parents[1]
base=root/'force-app/main/default'
ns={'m':'http://soap.sforce.com/2006/04/metadata'}
def get(e,t):return e.findtext('m:'+t,namespaces=ns)
def parse(p):return E.parse(p).getroot()
files=list(base.rglob('*.xml'))
for p in files:parse(p)
parse(root/'manifest/package.xml')
assert json.loads((root/'sfdx-project.json').read_text())['packageDirectories'][0]['path']=='force-app'
objs={p.parent.name:parse(p) for p in base.glob('objects/*/*.object-meta.xml')}
assert len(objs)==5
fields={}
for p in base.glob('objects/*/fields/*.field-meta.xml'):
    e=parse(p);assert p.name==get(e,'fullName')+'.field-meta.xml'
    fields[p.parent.parent.name+'.'+get(e,'fullName')]=e
assert len(fields)==26
lookups={k:get(v,'referenceTo') for k,v in fields.items() if get(v,'type')=='Lookup'}
assert len(lookups)==5 and set(lookups.values())<=set(objs)
rules=list(base.glob('objects/*/validationRules/*.xml'))
assert len(rules)==6
for p in rules:
    e=parse(p);assert get(e,'active')=='true'
    assert p.parent.parent.name+'.'+get(e,'errorDisplayField') in fields
assert len(list(base.glob('objects/*/listViews/*.xml')))==5
assert len(list(base.glob('layouts/*.xml')))==5
tabs={p.name.replace('.tab-meta.xml','') for p in base.glob('tabs/*.xml')}
assert tabs==set(objs)
app=parse(base/'applications/Real_Estate_Management.app-meta.xml')
assert {e.text for e in app.findall('m:tabs',ns)}==tabs
for p in base.glob('permissionsets/*.xml'):
    e=parse(p)
    assert {get(x,'object') for x in e.findall('m:objectPermissions',ns)}==set(objs)
    for f in e.findall('m:fieldPermissions',ns):
        k=get(f,'field');assert k in fields and get(fields[k],'required')!='true'
    assert {get(x,'tab') for x in e.findall('m:tabSettings',ns)}==tabs
assert len(list(base.glob('permissionsets/*.xml')))==2
print(f'PASS: {len(files)} parsed metadata files; 5 objects, 26 fields, 5 lookups, 6 rules, 5 views, 5 layouts, 5 tabs, 1 app, 2 permission sets.')
print('Limit: checks XML well-formedness and selected internal references only; target-org validation is still required.')

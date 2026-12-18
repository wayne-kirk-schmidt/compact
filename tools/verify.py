"""Check the dependency pin, contract and synthetic Helm output."""
from pathlib import Path
import hashlib, json, subprocess, sys
import yaml

root = Path(__file__).resolve().parents[1]
lock = json.loads((root/'chassis.lock.json').read_text())
for path, sha in lock['sha256'].items():
    if hashlib.sha256((root/path).read_bytes()).hexdigest() != sha:
        raise SystemExit('Dependency changed: ' + path)
sys.path.insert(0, str(root/'vendor/sdk'))
import chassis_runtime as sdk
module = sdk.validate(yaml.safe_load((root/'module.yaml').read_text()))
chart = yaml.safe_load((root/'chart/Chart.yaml').read_text())
assert sdk.VERSION == lock['version'] == chart['dependencies'][0]['version'] == '0.2.1'
assert chart['name'] == module['name']
assert chart['version'] == module['version'] == (root/'VERSION').read_text().strip()
assert [w['name'] for w in module['workloads']] == ['application-intake', 'document-worker']
subprocess.run(['helm','lint','chart','-f','module.yaml'], cwd=root, check=True)
cmd = ['helm','template','pilot','chart','-f','module.yaml','--namespace','pilot']
def render(*args):
    return subprocess.run(cmd+list(args), cwd=root, text=True, capture_output=True)
off = render()
assert off.returncode == 0 and not off.stdout.strip()
blocked = render('--set','enabled=true')
assert blocked.returncode and 'demo=true' in blocked.stderr
result = render('--set','enabled=true,demo=true')
result.check_returncode()
docs = [x for x in yaml.safe_load_all(result.stdout) if x]
assert {x['metadata']['name'] for x in docs if x['kind']=='Deployment'} == {
    'pilot-'+w['name'] for w in module['workloads']}
assert all(x['metadata']['namespace']=='pilot' for x in docs)
print('PASS', module['name'], 'CHASSIS', sdk.VERSION)

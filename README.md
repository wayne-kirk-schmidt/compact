# COMPACT

<img src="assets/logo.png" alt="COMPACT module with interlocking documents inside the CHASSIS frame" width="300">

**Loan application and document processing** · v0.1.0 · CHASSIS 0.2.1 · chassis/v1

The [module contract](module.yaml) registers two proposed services. The first stage is **application-intake** and the second is **document-worker**. Both currently use the same synthetic health server. No business transactions, persistence or external integrations are implemented.

## Check locally

Use Python 3.11+ and Helm 3.17.3. From this repository root run

```sh
python3 -m venv .venv
. .venv/bin/activate
python -m pip install -r requirements.txt
python tools/verify.py
helm template pilot chart -f module.yaml --namespace pilot --set enabled=true,demo=true
```

The verifier checks the [dependency lock](chassis.lock.json), validates the contract and tests disabled, blocked and demo rendering. Expect two Deployments in the pilot namespace. No cluster is needed. The SDK and library chart are bundled. Python dependencies and Helm must be available separately.

## Optional local container exercise

```sh
podman build -t chassis-demo:0.1.0 -f demo/Containerfile demo
podman run --rm -p 127.0.0.1:8080:8080 -e CHASSIS_MODULE=compact -e CHASSIS_ROLE=application-intake chassis-demo:0.1.0
```

In a second terminal run `curl -fsS http://127.0.0.1:8080/readyz`. Expect the selected role and demo status. Stop the container with Ctrl+C.

See the [validation checklist](VALIDATION.md). Review licensing before publication. Update bundled dependencies and their hashes together after compatibility testing.

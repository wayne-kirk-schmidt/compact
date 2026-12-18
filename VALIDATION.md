# COMPACT validation

Record date, OS, CPU, Python and Helm versions, commands, results and unresolved issues.

## Release checks

- [ ] Extract into an empty directory and confirm README shows the interlocking documents inside the shared frame.
- [ ] Run `python tools/verify.py` from the repository root. Expect PASS compact CHASSIS 0.2.1.
- [ ] Confirm disabled rendering returns no workloads and enabling without demo mode fails.
- [ ] Inspect the two demo Deployments for application-intake and document-worker and the pilot namespace.
- [ ] In a disposable copy change a bundled SDK file. Confirm the verifier reports dependency drift.
- [ ] Run both roles separately with Podman. Check /healthz and /readyz return the requested role and /unknown returns 404.
- [ ] Review repository visibility, secrets, licenses and image provenance before publishing.

## Future engine acceptance

These checks require business logic beyond this demo.

- [ ] Submit a fictitious loan application and check for missing documents.
- [ ] Test duplicate submissions, version history and access restrictions with synthetic records.

#!/usr/bin/env python3
"""Validate registered module contracts; emit plans, values or demo manifests."""
import argparse,json,re,subprocess,sys
from pathlib import Path
import jsonschema,yaml
VERSION='0.2.1'
CONTRACT_VERSION='chassis/v1'
SCHEMA=Path(__file__).with_name('module.schema.json')

def quantity(value):
    if value.endswith('m'):return int(value[:-1])/1000
    if value.endswith('Mi'):return int(value[:-2])*1024**2
    if value.endswith('Gi'):return int(value[:-2])*1024**3
    return int(value)

def validate(module):
    jsonschema.Draft202012Validator(json.loads(SCHEMA.read_text())).validate(module)
    seen=set()
    for w in module['workloads']:
        if w['name'] in seen:raise ValueError('Duplicate workload name')
        seen.add(w['name'])
        s=w['scaling'];r=w['resiliency']
        if s['min']>s['max']:raise ValueError('Scaling minimum exceeds maximum')
        if s['enabled'] and not s['min']<=w['replicas']<=s['max']:raise ValueError('Replicas outside scaling bounds')
        if w['kind']=='DaemonSet' and s['enabled']:raise ValueError('DaemonSet cannot use HPA')
        floor=s['min'] if s['enabled'] else w['replicas']
        if w['kind']=='Deployment' and r['minAvailable']>=floor:raise ValueError('Disruption budget blocks all voluntary evictions')
        for k in ('cpu','memory'):
            if quantity(w['resources']['requests'][k])>quantity(w['resources']['limits'][k]):raise ValueError('Resource request exceeds limit')
        labels=w['placement']['nodeSelector']
        if any(k.startswith('kubernetes.io/') for k in labels):raise ValueError('OS and architecture must use requirements, not nodeSelector')
    return module

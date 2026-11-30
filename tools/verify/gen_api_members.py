#!/usr/bin/env python3
"""Regenerates roblox-api-members.json (class -> superclass + scriptable members) from a Roblox Full-API-Dump.json.

Usage: gen_api_members.py Full-API-Dump.json > roblox-api-members.json
Dump source: https://github.com/MaximumADHD/Roblox-Client-Tracker (branch `roblox`).
"""
import json
import sys

dump = json.load(open(sys.argv[1]))
out = {}
for cls in dump["Classes"]:
    members = {}
    for member in cls["Members"]:
        security = member.get("Security")
        if isinstance(security, dict):
            hidden = security.get("Read") != "None"
        else:
            hidden = security not in ("None", None)
        if hidden:
            continue
        kind = member["MemberType"]
        if kind == "Property":
            value_type = member["ValueType"]
            read_only = "ReadOnly" in member.get("Tags", []) or (
                isinstance(security, dict) and security.get("Write") != "None"
            )
            entry = ["P", value_type["Category"][0] + ":" + value_type["Name"], 1 if read_only else 0]
            default = member.get("Default")
            if default is not None and value_type["Category"] in ("Primitive", "Enum"):
                entry.append(default)
            members[member["Name"]] = entry
        else:
            members[member["Name"]] = kind[0]
    record = {"s": cls["Superclass"], "m": members}
    if "NotCreatable" in cls.get("Tags", []):
        record["nc"] = 1
    if "Service" in cls.get("Tags", []):
        record["svc"] = 1
    out[cls["Name"]] = record
sys.stdout.write(json.dumps(out, separators=(",", ":")))

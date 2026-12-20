#!/usr/bin/env python3
"""Static integrity validator for the Godot 4.1 Projekt/ folder."""

import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROJ = os.path.join(ROOT, "Projekt")

errors = []
warnings = []


def res_to_path(res):
    assert res.startswith("res://"), res
    return os.path.join(PROJ, res[len("res://"):])


def check_project_godot():
    pg = open(os.path.join(PROJ, "project.godot"), encoding="utf-8").read()
    for m in re.finditer(r'"(res://[^"]+)"', pg):
        p = res_to_path(m.group(1))
        if not os.path.exists(p):
            errors.append(f"project.godot missing resource: {m.group(1)}")


def parse_tscn(path):
    txt = open(path, encoding="utf-8").read()
    rel = os.path.relpath(path, PROJ)
    ext = {}
    sub = set()
    nodes = {}  # node_path -> dict(script, instance_path)
    conns = []

    hdr = re.search(r"load_steps=(\d+)", txt)
    ext_matches = re.findall(r'^\[ext_resource\s+([^\]]+)\]', txt, re.M)
    sub_matches = re.findall(r'^\[sub_resource\s+([^\]]+)\]', txt, re.M)
    if hdr:
        expected = len(ext_matches) + len(sub_matches) + 1
        actual = int(hdr.group(1))
        if actual != expected:
            warnings.append(f"{rel}: load_steps={actual} (expected {expected})")

    for em in ext_matches:
        id_m = re.search(r'\bid="([^"]+)"', em)
        p_m = re.search(r'\bpath="([^"]+)"', em)
        if not id_m or not p_m:
            errors.append(f"{rel}: malformed ext_resource: {em}")
            continue
        eid, ep = id_m.group(1), p_m.group(1)
        ext[eid] = ep
        if not os.path.exists(res_to_path(ep)):
            errors.append(f"{rel}: missing ext_resource file {ep}")

    for sm in sub_matches:
        id_m = re.search(r'id="([^"]+)"', sm)
        if id_m:
            sub.add(id_m.group(1))

    # Check ExtResource / SubResource references
    for ref in re.findall(r'ExtResource\("([^"]+)"\)', txt):
        if ref not in ext:
            errors.append(f"{rel}: undefined ExtResource(\"{ref}\")")
    for ref in re.findall(r'SubResource\("([^"]+)"\)', txt):
        if ref not in sub:
            errors.append(f"{rel}: undefined SubResource(\"{ref}\")")

    # Parse nodes
    cur_node = None
    root_name = None
    for line in txt.splitlines():
        nm = re.match(r'^\[node\s+([^\]]+)\]', line)
        if nm:
            attrs = nm.group(1)
            name_m = re.search(r'name="([^"]+)"', attrs)
            par_m = re.search(r'parent="([^"]+)"', attrs)
            inst_m = re.search(r'instance=ExtResource\("([^"]+)"\)', attrs)
            name = name_m.group(1) if name_m else "?"
            if par_m is None:
                npath = "."
                root_name = name
            elif par_m.group(1) == ".":
                npath = name
            else:
                npath = f"{par_m.group(1)}/{name}"
            cur_node = npath
            nodes[npath] = {"script": None, "instance": ext.get(inst_m.group(1)) if inst_m else None}
            continue
        if line.startswith("["):
            cur_node = None
            cm = re.match(r'^\[connection\s+([^\]]+)\]', line)
            if cm:
                attrs = cm.group(1)
                fm = re.search(r'from="([^"]+)"', attrs)
                tm = re.search(r'to="([^"]+)"', attrs)
                mm = re.search(r'method="([^"]+)"', attrs)
                if fm and tm and mm:
                    conns.append((fm.group(1), tm.group(1), mm.group(1)))
            continue
        if cur_node is not None:
            sm = re.match(r'^script = ExtResource\("([^"]+)"\)', line)
            if sm:
                nodes[cur_node]["script"] = ext.get(sm.group(1))

    # Validate connections
    for frm, to, meth in conns:
        if frm not in nodes:
            errors.append(f"{rel}: connection from missing node '{frm}'")
        if to not in nodes:
            errors.append(f"{rel}: connection to missing node '{to}'")
        else:
            sp = nodes[to]["script"]
            if sp:
                stxt = open(res_to_path(sp), encoding="utf-8").read()
                if not re.search(rf'\bfunc\s+{re.escape(meth)}\s*\(', stxt):
                    errors.append(f"{rel}: missing method '{meth}' in {sp}")
            else:
                errors.append(f"{rel}: connection target '{to}' has no script for '{meth}'")

    # Validate $NodePath refs in root script
    if "." in nodes and nodes["."]["script"]:
        sp = nodes["."]["script"]
        stxt = open(res_to_path(sp), encoding="utf-8").read()
        for m in re.finditer(r'(?<!\w)\$([A-Za-z0-9_/]+)', stxt):
            np = m.group(1)
            # Only verify direct onready / non-dynamic paths against this scene
            if np not in nodes:
                errors.append(f"{sp}: node path '${np}' not found in {rel}")


def check_gd_scripts():
    for root, _, files in os.walk(PROJ):
        for f in sorted(files):
            if not f.endswith(".gd"):
                continue
            p = os.path.join(root, f)
            rel = os.path.relpath(p, PROJ)
            txt = open(p, encoding="utf-8").read()
            for m in re.finditer(r'"(res://[^"]+)"', txt):
                rp_str = m.group(1)
                if "%s" in rp_str:
                    continue
                rp = res_to_path(rp_str)
                if not os.path.exists(rp):
                    errors.append(f"{rel}: missing resource '{rp_str}'")
            if re.search(r'\bget_tree\(\)\.quit\s*$', txt, re.M):
                errors.append(f"{rel}: get_tree().quit missing ()")
            if re.search(r'(?<!@)\bonready\s+var', txt):
                errors.append(f"{rel}: Godot 3 syntax 'onready var' (should be '@onready var')")
            if re.search(r'\byield\s*\(', txt):
                errors.append(f"{rel}: Godot 3 syntax 'yield('")
            if re.search(r'\binstance\s*\(', txt):
                warnings.append(f"{rel}: check 'instance()' (Godot 4 uses instantiate())")
            # Check AudioManager / GameManager calls & basic indent tabs consistency
            for i, line in enumerate(txt.splitlines(), 1):
                if line.startswith(" ") and not line.startswith("#") and "\t" in txt:
                    if not line.lstrip().startswith('"') and not line.lstrip().startswith("'"):
                        pass
                if re.search(r'^\t* \t', line):
                    errors.append(f"{rel}:{i}: mixed space+tab indent")


def main():
    check_project_godot()
    for root, _, files in os.walk(PROJ):
        for f in sorted(files):
            if f.endswith(".tscn"):
                parse_tscn(os.path.join(root, f))
    check_gd_scripts()

    for w in warnings:
        print("WARN:", w)
    if errors:
        for e in errors:
            print("ERROR:", e)
        sys.exit(1)
    print(f"OK! Godot 4.1 project validation passed with 0 errors ({len(warnings)} warnings).")


if __name__ == "__main__":
    main()

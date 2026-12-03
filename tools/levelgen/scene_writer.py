"""Small helper for writing Godot 4 .tscn level scenes from Python layout data.

Graybox phase only: once a level moves to the art pass it is edited in the
Godot editor and this generator is no longer re-run for it.
"""


def _fmt(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, float):
        return f"{v}"
    if isinstance(v, int):
        return str(v)
    if isinstance(v, (tuple, list)) and len(v) == 2:
        return f"Vector2({float(v[0])}, {float(v[1])})"
    if isinstance(v, str) and (v.startswith(("Vector2(", "Color(", "ExtResource(", "SubResource(", "NodePath(", "PackedStringArray(", "PackedVector2Array(", "Array[", "Vector3("))):
        return v
    if isinstance(v, str):
        return '"' + v.replace('"', '\\"') + '"'
    raise TypeError(f"Cannot format {v!r}")


class SceneWriter:
    def __init__(self):
        self.ext = []        # (type, path, id)
        self.subs = []       # raw text blocks
        self.nodes = []      # raw text blocks

    def ext_resource(self, rtype, path, rid):
        self.ext.append((rtype, path, rid))
        return f'ExtResource("{rid}")'

    def sub_resource(self, text):
        self.subs.append(text.strip() + "\n")

    def node(self, name, ntype=None, parent=None, instance=None, node_paths=None, **props):
        head = f'[node name="{name}"'
        if ntype:
            head += f' type="{ntype}"'
        if parent is not None:
            head += f' parent="{parent}"'
        if node_paths:
            head += ' node_paths=PackedStringArray(' + ", ".join(f'"{p}"' for p in node_paths) + ')'
        if instance:
            head += f" instance={instance}"
        head += "]"
        lines = [head]
        for k, v in props.items():
            lines.append(f"{k.replace('__', '/')} = {_fmt(v)}")
        self.nodes.append("\n".join(lines) + "\n")

    def text(self):
        out = ["[gd_scene format=3]\n"]
        for t, p, i in self.ext:
            out.append(f'[ext_resource type="{t}" path="{p}" id="{i}"]')
        out.append("")
        out.extend(self.subs)
        out.extend(self.nodes)
        return "\n".join(out)

    def save(self, path):
        with open(path, "w") as f:
            f.write(self.text())

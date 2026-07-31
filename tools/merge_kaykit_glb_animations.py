from __future__ import annotations

import json
import struct
from pathlib import Path
from typing import Any


JSON_CHUNK = 0x4E4F534A
BIN_CHUNK = 0x004E4942
GLB_MAGIC = 0x46546C67
GLB_VERSION = 2


ROOT = Path(__file__).resolve().parents[1]
ANIM_ROOT = ROOT / "external_assets" / "kaykit_character_animations" / "KayKit_Character_Animations_1.1" / "Animations" / "gltf" / "Rig_Medium"
CHAR_ROOT = ROOT / "external_assets" / "kaykit_adventurers" / "KayKit_Adventurers_2.0_FREE" / "Characters" / "gltf"
OUT_ROOT = ROOT / "assets" / "kaykit" / "animated_characters"

ANIMATION_FILES = [
    "Rig_Medium_General.glb",
    "Rig_Medium_MovementBasic.glb",
    "Rig_Medium_MovementAdvanced.glb",
    "Rig_Medium_CombatRanged.glb",
    "Rig_Medium_CombatMelee.glb",
    "Rig_Medium_Simulation.glb",
    "Rig_Medium_Special.glb",
    "Rig_Medium_Tools.glb",
]

CHARACTER_FILES = [
    "Ranger.glb",
    "Rogue.glb",
    "Rogue_Hooded.glb",
    "Knight.glb",
    "Mage.glb",
    "Barbarian.glb",
]


def align4(data: bytearray, fill: bytes = b"\x00") -> None:
    padding = (-len(data)) % 4
    if padding:
        data.extend(fill * padding)


def read_glb(path: Path) -> tuple[dict[str, Any], bytes]:
    data = path.read_bytes()
    magic, version, _length = struct.unpack_from("<III", data, 0)
    if magic != GLB_MAGIC or version != GLB_VERSION:
        raise ValueError(f"{path} is not a GLB v2 file")

    offset = 12
    doc: dict[str, Any] | None = None
    binary = b""
    while offset < len(data):
        chunk_length, chunk_type = struct.unpack_from("<II", data, offset)
        offset += 8
        chunk = data[offset:offset + chunk_length]
        offset += chunk_length
        if chunk_type == JSON_CHUNK:
            doc = json.loads(chunk.decode("utf-8"))
        elif chunk_type == BIN_CHUNK:
            binary = chunk

    if doc is None:
        raise ValueError(f"{path} has no JSON chunk")
    return doc, binary


def write_glb(path: Path, doc: dict[str, Any], binary: bytes) -> None:
    json_bytes = json.dumps(doc, separators=(",", ":")).encode("utf-8")
    json_chunk = bytearray(json_bytes)
    align4(json_chunk, b" ")

    bin_chunk = bytearray(binary)
    align4(bin_chunk, b"\x00")

    total_length = 12 + 8 + len(json_chunk) + 8 + len(bin_chunk)
    out = bytearray()
    out.extend(struct.pack("<III", GLB_MAGIC, GLB_VERSION, total_length))
    out.extend(struct.pack("<II", len(json_chunk), JSON_CHUNK))
    out.extend(json_chunk)
    out.extend(struct.pack("<II", len(bin_chunk), BIN_CHUNK))
    out.extend(bin_chunk)

    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(out)


def merge_animation_file(target_doc: dict[str, Any], target_bin: bytearray, source_path: Path, existing_names: set[str]) -> int:
    source_doc, source_bin = read_glb(source_path)

    target_nodes = {
        node.get("name"): index
        for index, node in enumerate(target_doc.get("nodes", []))
        if node.get("name")
    }
    source_nodes = source_doc.get("nodes", [])
    source_accessors = source_doc.get("accessors", [])
    source_buffer_views = source_doc.get("bufferViews", [])

    accessor_map: dict[int, int] = {}
    buffer_view_map: dict[int, int] = {}

    def copy_buffer_view(source_index: int) -> int:
        if source_index in buffer_view_map:
            return buffer_view_map[source_index]

        source_view = source_buffer_views[source_index]
        source_offset = source_view.get("byteOffset", 0)
        source_length = source_view["byteLength"]

        align4(target_bin)
        target_offset = len(target_bin)
        target_bin.extend(source_bin[source_offset:source_offset + source_length])

        target_view = dict(source_view)
        target_view["buffer"] = 0
        target_view["byteOffset"] = target_offset

        target_doc.setdefault("bufferViews", []).append(target_view)
        target_index = len(target_doc["bufferViews"]) - 1
        buffer_view_map[source_index] = target_index
        return target_index

    def copy_accessor(source_index: int) -> int:
        if source_index in accessor_map:
            return accessor_map[source_index]

        source_accessor = source_accessors[source_index]
        target_accessor = dict(source_accessor)
        if "bufferView" in target_accessor:
            target_accessor["bufferView"] = copy_buffer_view(target_accessor["bufferView"])

        target_doc.setdefault("accessors", []).append(target_accessor)
        target_index = len(target_doc["accessors"]) - 1
        accessor_map[source_index] = target_index
        return target_index

    merged = 0
    for source_animation in source_doc.get("animations", []):
        name = source_animation.get("name") or f"{source_path.stem}_{merged}"
        if name in existing_names:
            continue

        sampler_map: dict[int, int] = {}
        target_samplers: list[dict[str, Any]] = []
        target_channels: list[dict[str, Any]] = []

        for source_channel in source_animation.get("channels", []):
            source_node_index = source_channel.get("target", {}).get("node")
            if source_node_index is None or source_node_index >= len(source_nodes):
                continue

            source_node_name = source_nodes[source_node_index].get("name")
            if source_node_name not in target_nodes:
                continue

            source_sampler_index = source_channel["sampler"]
            if source_sampler_index not in sampler_map:
                source_sampler = source_animation["samplers"][source_sampler_index]
                target_sampler = dict(source_sampler)
                target_sampler["input"] = copy_accessor(target_sampler["input"])
                target_sampler["output"] = copy_accessor(target_sampler["output"])
                target_samplers.append(target_sampler)
                sampler_map[source_sampler_index] = len(target_samplers) - 1

            target_channel = {
                "sampler": sampler_map[source_sampler_index],
                "target": {
                    "node": target_nodes[source_node_name],
                    "path": source_channel["target"]["path"],
                },
            }
            target_channels.append(target_channel)

        if not target_channels:
            print(f"Skipped {name} from {source_path.name}: no matching target bones")
            continue

        target_doc.setdefault("animations", []).append({
            "name": name,
            "samplers": target_samplers,
            "channels": target_channels,
        })
        existing_names.add(name)
        merged += 1

    return merged


def main() -> None:
    OUT_ROOT.mkdir(parents=True, exist_ok=True)

    for character_file in CHARACTER_FILES:
        character_path = CHAR_ROOT / character_file
        target_doc, binary = read_glb(character_path)
        target_bin = bytearray(binary)
        target_doc["animations"] = []
        target_doc.setdefault("buffers", [{"byteLength": 0}])
        target_doc["buffers"][0]["byteLength"] = len(target_bin)

        existing_names: set[str] = set()
        total = 0
        for animation_file in ANIMATION_FILES:
            source_path = ANIM_ROOT / animation_file
            total += merge_animation_file(target_doc, target_bin, source_path, existing_names)

        align4(target_bin)
        target_doc["buffers"][0]["byteLength"] = len(target_bin)
        output_path = OUT_ROOT / character_file.replace(".glb", "_Animated.glb")
        write_glb(output_path, target_doc, bytes(target_bin))
        print(f"Wrote {output_path.relative_to(ROOT)} with {total} animations")


if __name__ == "__main__":
    main()

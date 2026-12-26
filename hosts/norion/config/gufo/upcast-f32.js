// Losslessly upcasts Zapdev-Labs's NemoChonk-Nano MXFP4_MOE GGUFs so they match Gufo's
// nemochonk_weights.cpp contract: `hc_{attn,ffn}_mix.weight` (F16 -> F32, 3x3) and
// `indexer.proj.weight` (Q8_0 -> F32, 3072x4). Appends ~445 KiB of 32-byte-aligned F32
// tensors at EOF and updates only those tensors' type + offset in the GGUF header.
import fs from "node:fs";

function f16ToF32(h) {
  const s = (h & 0x8000) >> 15;
  const e = (h & 0x7c00) >> 10;
  const f = h & 0x03ff;
  if (e === 0) return (s ? -1 : 1) * Math.pow(2, -14) * (f / 1024);
  if (e === 31) return f ? NaN : s ? -Infinity : Infinity;
  return (s ? -1 : 1) * Math.pow(2, e - 15) * (1 + f / 1024);
}

function upcastGguf(filePath) {
  const fd = fs.openSync(filePath, "r+");
  const st = fs.fstatSync(fd);
  const hdrSize = Math.min(st.size, 33554432);
  const buf = Buffer.alloc(hdrSize);
  fs.readSync(fd, buf, 0, hdrSize, 0);
  const dv = new DataView(buf.buffer, buf.byteOffset, buf.byteLength);
  let off = 4;

  const u32 = () => {
    const v = dv.getUint32(off, true);
    off += 4;
    return v;
  };
  const u64 = () => {
    const v = dv.getBigUint64(off, true);
    off += 8;
    return v;
  };
  const str = () => {
    const n = Number(u64());
    const s = buf.toString("utf8", off, off + n);
    off += n;
    return s;
  };
  const skipVal = (t) => {
    switch (t) {
      case 0:
      case 1:
      case 7:
        off += 1;
        return;
      case 2:
      case 3:
        off += 2;
        return;
      case 4:
      case 5:
      case 6:
        off += 4;
        return;
      case 10:
      case 11:
      case 12:
        off += 8;
        return;
      case 8: {
        const n = Number(u64());
        off += n;
        return;
      }
      case 9: {
        const et = u32();
        const n = Number(u64());
        for (let i = 0; i < n; i++) skipVal(et);
        return;
      }
      default:
        throw new Error(`unknown GGUF kv type ${t}`);
    }
  };

  let alignment = 32;
  u32(); // version
  const nTensors = Number(u64());
  const nKv = Number(u64());
  for (let i = 0; i < nKv; i++) {
    const k = str();
    const t = u32();
    if (k === "general.alignment" && t === 4) alignment = u32();
    else skipVal(t);
  }

  const toPatch = [];
  for (let i = 0; i < nTensors; i++) {
    const name = str();
    const ndims = u32();
    let nelem = 1;
    for (let d = 0; d < ndims; d++) nelem *= Number(u64());
    const typePos = off;
    const typ = u32();
    const toff = Number(u64());
    const leaf = name.replace(/^blk\.\d+\./, "");
    if ((leaf === "hc_attn_mix.weight" || leaf === "hc_ffn_mix.weight") && typ === 1) {
      toPatch.push({ nelem, typ, typePos, toff });
    } else if (leaf === "indexer.proj.weight" && typ === 8) {
      toPatch.push({ nelem, typ, typePos, toff });
    }
  }

  if (toPatch.length === 0) {
    fs.closeSync(fd);
    return;
  }

  const dataStart = Math.ceil(off / alignment) * alignment;
  let appendPos = Math.ceil(st.size / alignment) * alignment;
  if (appendPos > st.size) {
    fs.writeSync(fd, Buffer.alloc(appendPos - st.size), 0, appendPos - st.size, st.size);
  }

  for (const item of toPatch) {
    const srcPos = dataStart + item.toff;
    const out = Buffer.alloc(item.nelem * 4);
    const odv = new DataView(out.buffer, out.byteOffset, out.byteLength);
    if (item.typ === 1) {
      const raw = Buffer.alloc(item.nelem * 2);
      fs.readSync(fd, raw, 0, raw.length, srcPos);
      const rdv = new DataView(raw.buffer, raw.byteOffset, raw.byteLength);
      for (let i = 0; i < item.nelem; i++) {
        odv.setFloat32(i * 4, f16ToF32(rdv.getUint16(i * 2, true)), true);
      }
    } else {
      const nBlocks = item.nelem / 32;
      const raw = Buffer.alloc(nBlocks * 34);
      fs.readSync(fd, raw, 0, raw.length, srcPos);
      const rdv = new DataView(raw.buffer, raw.byteOffset, raw.byteLength);
      for (let b = 0; b < nBlocks; b++) {
        const boff = b * 34;
        const d = f16ToF32(rdv.getUint16(boff, true));
        for (let j = 0; j < 32; j++) {
          odv.setFloat32((b * 32 + j) * 4, d * rdv.getInt8(boff + 2 + j), true);
        }
      }
    }

    const newRelOff = BigInt(appendPos - dataStart);
    fs.writeSync(fd, out, 0, out.length, appendPos);
    const endPos = appendPos + out.length;
    appendPos = Math.ceil(endPos / alignment) * alignment;
    if (appendPos > endPos) {
      fs.writeSync(fd, Buffer.alloc(appendPos - endPos), 0, appendPos - endPos, endPos);
    }

    const patch = Buffer.alloc(12);
    patch.writeUInt32LE(0, 0); // GGML_TYPE_F32
    patch.writeBigUInt64LE(newRelOff, 4);
    fs.writeSync(fd, patch, 0, 12, item.typePos);
  }

  fs.closeSync(fd);
  console.log(`Upcast ${toPatch.length} tensors to F32 in ${filePath}`);
}

for (const f of process.argv.slice(2)) upcastGguf(f);

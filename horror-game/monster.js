// Murkhide, rebuilt for the browser. Each body part is a signed distance field
// (smoothly blended cones and balls) turned into a mesh with surface nets.
window.buildMurkhide = function () {
  const T = THREE, { sqrt, max, min, abs, sin, cos, exp, log } = Math;
  const smin = (a, b, k) => { const h = max(k - abs(a - b), 0) / k; return min(a, b) - h * h * k * 0.25; };
  const smax = (a, b, k) => -smin(-a, -b, k);
  // prim: [ax,ay,az, bx,by,bz, ra, rb, blend, carve]
  const field = prims => (x, y, z) => {
    let d = 9;
    for (const p of prims) {
      const ux = p[3] - p[0], uy = p[4] - p[1], uz = p[5] - p[2], px = x - p[0], py = y - p[1], pz = z - p[2];
      const l = ux * ux + uy * uy + uz * uz, t = l ? max(0, min(1, (px * ux + py * uy + pz * uz) / l)) : 0;
      const e = sqrt((px - ux * t) ** 2 + (py - uy * t) ** 2 + (pz - uz * t) ** 2) - p[6] - (p[7] - p[6]) * t;
      d = p[9] ? smax(d, -e, p[8]) : smin(d, e, p[8]);
    }
    return d + (sin(x * 61 + sin(y * 37) * 2) * sin(y * 53 + z * 21) * sin(z * 57)) * 0.005;
  };
  const skin = new T.MeshStandardMaterial({ vertexColors: true, roughness: 0.42, metalness: 0.05 });
  const horn = new T.MeshStandardMaterial({ color: 0x3b3024, roughness: 0.55 });
  const bone = new T.MeshStandardMaterial({ color: 0x8f7c56, roughness: 0.35 });
  const flesh = new T.MeshStandardMaterial({ color: 0x3a0b0a, roughness: 0.25, side: T.DoubleSide });
  const glow = new T.MeshBasicMaterial({ color: 0xff9333, fog: false, toneMapped: false });

  function nets(f, prims, h) {
    const lo = [9, 9, 9], hi = [-9, -9, -9];
    for (const p of prims) if (!p[9]) for (const o of [0, 3]) for (let i = 0; i < 3; i++) { const r = p[o ? 7 : 6] + 0.03; lo[i] = min(lo[i], p[o + i] - r); hi[i] = max(hi[i], p[o + i] + r); }
    const n = lo.map((l, i) => Math.ceil((hi[i] - l) / h) + 3), sx = n[0], sxy = n[0] * n[1], v = new Float32Array(sxy * n[2]);
    for (let k = 0, q = 0; k < n[2]; k++) for (let j = 0; j < n[1]; j++) for (let i = 0; i < n[0]; i++) v[q++] = f(lo[0] + (i - 1) * h, lo[1] + (j - 1) * h, lo[2] + (k - 1) * h);
    const id = new Int32Array(v.length).fill(-1), pos = [], nor = [], col = [], idx = [];
    const E = []; for (let a = 0; a < 8; a++) for (const b of [1, 2, 4]) if (!(a & b)) E.push([a, a | b]);
    const off = a => (a & 1) + (a & 2 ? sx : 0) + (a & 4 ? sxy : 0);
    for (let k = 0; k < n[2] - 1; k++) for (let j = 0; j < n[1] - 1; j++) for (let i = 0; i < n[0] - 1; i++) {
      const q = i + j * sx + k * sxy; let c = 0, X = 0, Y = 0, Z = 0;
      for (const [a, b] of E) {
        const va = v[q + off(a)], vb = v[q + off(b)]; if ((va < 0) === (vb < 0)) continue;
        const t = va / (va - vb), m = (bit) => (a & bit ? 1 : 0) + ((b & bit ? 1 : 0) - (a & bit ? 1 : 0)) * t; X += m(1); Y += m(2); Z += m(4); c++;
      }
      if (!c) continue;
      const x = lo[0] + (i - 1 + X / c) * h, y = lo[1] + (j - 1 + Y / c) * h, z = lo[2] + (k - 1 + Z / c) * h, e = h * 0.6;
      const gx = f(x + e, y, z) - f(x - e, y, z), gy = f(x, y + e, z) - f(x, y - e, z), gz = f(x, y, z + e) - f(x, y, z - e), l = sqrt(gx * gx + gy * gy + gz * gz) || 1;
      id[q] = pos.length / 3; pos.push(x, y, z); nor.push(gx / l, gy / l, gz / l);
      const w = 4 * h, ao = max(0.25, min(1, f(x + gx / l * w, y + gy / l * w, z + gz / l * w) / w)), s = (0.75 + 0.35 * sin(x * 23 + sin(z * 17) * 2) * sin(y * 19 + z * 9)) * ao;
      col.push(0.15 * s, 0.11 * s, 0.092 * s);
    }
    const quad = (a, b, c, d, flip) => { if (min(a, b, c, d) < 0) return; flip ? idx.push(a, c, b, a, d, c) : idx.push(a, b, c, a, c, d); };
    for (let k = 1; k < n[2] - 1; k++) for (let j = 1; j < n[1] - 1; j++) for (let i = 1; i < n[0] - 1; i++) {
      const q = i + j * sx + k * sxy, s = v[q] < 0;
      if (s !== v[q + 1] < 0) quad(id[q - sx - sxy], id[q - sxy], id[q], id[q - sx], !s);
      if (s !== v[q + sx] < 0) quad(id[q - 1 - sxy], id[q - 1], id[q], id[q - sxy], !s);
      if (s !== v[q + sxy] < 0) quad(id[q - 1 - sx], id[q - sx], id[q], id[q - 1], !s);
    }
    const g = new T.BufferGeometry();
    g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new T.Float32BufferAttribute(nor, 3)); g.setAttribute('color', new T.Float32BufferAttribute(col, 3)); g.setIndex(idx);
    const m = new T.Mesh(g, skin); m.castShadow = true; return m;
  }
  const mirror = ps => ps.concat(ps.map(p => { const q = p.slice(); q[0] = -q[0]; q[3] = -q[3]; return q; }));
  const ball = (x, y, z, r, k, carve) => [x, y, z, x, y, z, r, r, k, carve];
  const part = (prims, h) => nets(field(prims), prims, h);
  function spike(parent, a, b, c, r, mat, rings = 10) { // curved, tapering to a point
    const A = new T.Vector3(...a), curve = new T.QuadraticBezierCurve3(A, new T.Vector3(...b), new T.Vector3(...c)), g = new T.TubeGeometry(curve, rings, r, 7), p = g.attributes.position, v = new T.Vector3();
    for (let i = 0; i <= rings; i++) { const t = i / rings, o = curve.getPoint(t), s = (1 - t) * (mat === horn ? 1 + 0.13 * (i % 2) : 1) + 0.02; for (let j = 0; j < 8; j++) { const q = i * 8 + j; v.fromBufferAttribute(p, q).sub(o).multiplyScalar(s).add(o); p.setXYZ(q, v.x, v.y, v.z); } }
    g.computeVertexNormals(); const m = new T.Mesh(g, mat); m.castShadow = true; parent.add(m);
  }
  const joint = (parent, x, y, z) => { const g = new T.Group(); g.position.set(x, y, z); parent.add(g); return g; };

  const root = new T.Group(), body = joint(root, 0, 0, 0);
  // torso: pelvis, arched spine, ribs
  const torso = [[0, 1.3, -0.6, 0, 1.62, -0.2, 0.15, 0.13, 0.2], [0, 1.62, -0.2, 0, 1.85, 0.25, 0.17, 0.2, 0.2], [0, 1.85, 0.25, 0, 1.9, 0.5, 0.17, 0.12, 0.15]];
  torso.push(...mirror([ball(0.13, 1.27, -0.6, 0.12, 0.12), [0.05, 1.98, 0.15, 0.36, 1.9, 0.28, 0.1, 0.12, 0.12], [0.08, 1.7, 0.45, 0.33, 1.85, 0.32, 0.1, 0.08, 0.12]]));
  for (let i = 0; i < 5; i++) { const z = -0.12 + i * 0.1, y = 1.72 + i * 0.045, w = 0.22 + 0.02 * i; torso.push(...mirror([[0.05, y + 0.06, z, w, y - 0.1, z + 0.05, 0.035, 0.03, 0.035], [w, y - 0.1, z + 0.05, 0.07, y - 0.3, z + 0.13, 0.03, 0.024, 0.035]])); }
  body.add(part(torso, 0.024));
  for (let i = 0; i < 8; i++) { const t = i / 7, y = 1.45 + 0.62 * sin(t * 1.5), z = -0.6 + t * 0.95, L = 0.14 + 0.14 * sin(t * 3); spike(body, [0, y, z], [0, y + L * 0.7, z], [0, y + L, z - 0.14], 0.035, horn, 6); }

  // head, built looking down +Z
  const head = joint(body, 0, 1.9, 0.55);
  const skull = [[0, 0.02, -0.18, 0, 0.05, 0.06, 0.12, 0.12, 0.1], ball(0, 0.07, 0.14, 0.17, 0.1), ball(0, 0.06, 0.24, 0.14, 0.1), [0, 0.02, 0.3, 0, -0.03, 0.58, 0.105, 0.062, 0.08]];
  skull.push(...mirror([[0.05, 0.13, 0.4, 0.17, 0.17, 0.26, 0.035, 0.045, 0.05], [0.15, -0.02, 0.2, 0.075, -0.04, 0.47, 0.055, 0.03, 0.05], [0.13, 0.12, 0.05, 0.19, 0.06, 0.16, 0.05, 0.03, 0.05],
    ball(0.095, 0.075, 0.395, 0.046, 0.025, 1), ball(0.17, 0.09, 0.265, 0.034, 0.02, 1), ball(0.033, 0.01, 0.645, 0.018, 0.015, 1), [0.13, -0.03, 0.34, 0.07, -0.045, 0.5, 0.012, 0.012, 0.02, 1]]));
  skull.push([0, -0.13, 0.28, 0, -0.13, 0.62, 0.07, 0.055, 0.03, 1]);
  head.add(part(skull, 0.0125));
  const jaw = joint(head, 0, -0.05, 0.1);
  jaw.add(part([...mirror([[0.12, 0, 0, 0.085, -0.06, 0.25, 0.045, 0.034, 0.04], [0.085, -0.06, 0.25, 0.03, -0.05, 0.44, 0.034, 0.03, 0.04]]), [0, -0.075, 0.1, 0, -0.07, 0.38, 0.045, 0.03, 0.06]], 0.0125));
  const tongue = new T.Mesh(new T.SphereGeometry(0.045, 12, 8), flesh); tongue.scale.set(0.75, 0.3, 3.3); tongue.position.set(0, -0.03, 0.24); jaw.add(tongue);
  const gullet = new T.Mesh(new T.SphereGeometry(0.1, 12, 8), new T.MeshBasicMaterial({ color: 0x0a0202 })); gullet.position.set(0, -0.04, 0.12); head.add(gullet);
  for (const s of [-1, 1]) {
    for (let i = 0; i < 8; i++) { const t = i / 7, x = s * (0.03 + 0.085 * t), z = 0.6 - 0.3 * t, L = (i === 1 ? 0.15 : 0.07 + 0.045 * ((i * 7) % 3) / 2); spike(head, [x, -0.055 + 0.01 * t, z], [x * 1.1, -0.06 - L * 0.5, z + 0.02], [x * 1.0, -0.06 - L, z - 0.01], 0.013, bone, 4); }
    for (let i = 0; i < 7; i++) { const t = i / 6, x = s * (0.02 + 0.07 * t), z = 0.45 - 0.24 * t, L = (i === 1 ? 0.13 : 0.06 + 0.03 * (i % 2)); spike(jaw, [x, -0.045, z], [x * 1.15, -0.04 + L * 0.5, z + 0.02], [x * 1.1, -0.04 + L, z], 0.012, bone, 4); }
    spike(head, [s * 0.1, 0.17, 0.06], [s * 0.34, 0.42, 0.04], [s * 0.26, 0.56, -0.36], 0.05, horn, 18);
    spike(head, [s * 0.15, 0.1, 0.05], [s * 0.4, 0.1, 0], [s * 0.38, -0.02, -0.26], 0.034, horn, 14);
    spike(head, [s * 0.1, 0.17, 0.27], [s * 0.15, 0.25, 0.26], [s * 0.16, 0.28, 0.16], 0.022, horn, 8);
    for (const [x, y, z, r] of [[0.092, 0.073, 0.375, 0.026], [0.163, 0.088, 0.258, 0.018]]) { const e = new T.Mesh(new T.SphereGeometry(r, 12, 10), glow); e.position.set(s * x, y, z); head.add(e); const p = new T.Mesh(new T.SphereGeometry(r * 0.5, 8, 10), new T.MeshBasicMaterial({ color: 0x120200 })); p.position.set(s * (x - r * 0.1), y - r * 0.05, z + r * 0.84); p.scale.set(0.28, 1.25, 0.5); head.add(p); }
  }
  // limbs hang down -Y from their joints
  const limb = { arms: [], legs: [], tail: [] };
  for (const s of [-1, 1]) {
    const sh = joint(body, s * 0.38, 1.88, 0.28); sh.add(part([[0, 0, 0, 0, -0.3, 0, 0.1, 0.085, 0.08], [0, -0.3, 0, 0, -0.78, 0, 0.075, 0.05, 0.08]], 0.022));
    spike(sh, [s * 0.03, 0.06, 0], [s * 0.1, 0.2, 0], [s * 0.14, 0.27, -0.12], 0.03, horn, 6);
    const el = joint(sh, 0, -0.78, 0); el.add(part([[0, 0, 0, 0, -0.25, 0.01, 0.06, 0.066, 0.06], [0, -0.25, 0.01, 0, -0.78, 0, 0.06, 0.036, 0.06], [0, -0.78, 0, 0, -0.9, 0.04, 0.05, 0.05, 0.04]], 0.018));
    const ha = joint(el, 0, -0.86, 0.03);
    for (let i = 0; i < 4; i++) { const x = (i - 1.5) * 0.045; ha.add(part([[x, 0, 0, x * 2, -0.06, 0.13, 0.024, 0.021, 0.02], [x * 2, -0.06, 0.13, x * 2.4, -0.15, 0.2, 0.021, 0.015, 0.02]], 0.011)); spike(ha, [x * 2.4, -0.14, 0.19], [x * 2.6, -0.2, 0.27], [x * 2.6, -0.3, 0.28], 0.016, bone, 5); }
    limb.arms.push([sh, el, ha, s]);
    const hip = joint(body, s * 0.17, 1.28, -0.6); hip.add(part([[0, 0, 0, 0, -0.55, 0, 0.13, 0.065, 0.1]], 0.024));
    const kn = joint(hip, 0, -0.55, 0); kn.add(part([[0, 0, 0, 0, -0.5, 0, 0.07, 0.036, 0.06]], 0.018));
    const an = joint(kn, 0, -0.5, 0); an.add(part([[0, 0, 0, 0, -0.34, 0, 0.042, 0.04, 0.04], [0, -0.34, 0, 0, -0.4, 0.16, 0.042, 0.026, 0.04], [0, -0.34, 0, 0.07, -0.4, 0.13, 0.03, 0.02, 0.03], [0, -0.34, 0, -0.07, -0.4, 0.13, 0.03, 0.02, 0.03]], 0.014));
    for (const x of [-0.08, 0, 0.08]) spike(an, [x, -0.39, 0.14], [x, -0.37, 0.24], [x, -0.43, 0.27], 0.014, bone, 4);
    limb.legs.push([hip, kn, an, s]);
  }
  let t = body, r = 0.085; for (let i = 0; i < 6; i++) { const j = joint(t, 0, i ? 0 : 1.33, i ? -0.26 : -0.68); j.add(part([[0, 0, 0, 0, 0, -0.27, r, r * 0.8, 0.05]], 0.016)); r *= 0.79; limb.tail.push(j); t = j; }

  let ph = 0;
  // speed in m/s drives the gait; jaw 0..1; look = head yaw
  root.userData.pose = (time, dt, speed, jawOpen, look = 0) => {
    ph += dt * (1.5 + speed * 2.1); const w = min(1, speed / 1.2), run = min(1, max(0, speed - 2) / 2), br = sin(time * 1.7);
    for (const [sh, el, ha, s] of limb.arms) { const a = ph + (s > 0 ? 0 : Math.PI); sh.rotation.set(-0.28 + sin(a) * (0.42 + 0.25 * run) * w, 0, s * (0.16 + 0.03 * br)); el.rotation.x = -0.5 - max(0, cos(a)) * 0.6 * w; ha.rotation.x = 0.45 - sin(a) * 0.3 * w; }
    for (const [hip, kn, an, s] of limb.legs) { const a = ph + (s > 0 ? Math.PI : 0); hip.rotation.x = -0.62 + sin(a) * 0.45 * w; kn.rotation.x = 1.15 + max(0, cos(a)) * 0.5 * w; an.rotation.x = -0.58 - sin(a) * 0.25 * w; }
    limb.tail.forEach((j, i) => j.rotation.set(-0.12 + 0.07 * sin(time * 1.3 - i * 0.7), 0.16 * sin(time * 1.9 - i * 0.8), 0));
    body.position.y = -0.05 + 0.018 * br + abs(sin(ph)) * 0.05 * w; body.rotation.z = sin(ph) * 0.045 * w; body.rotation.x = 0.1 * run;
    head.rotation.set(0.12 + 0.05 * sin(time * 1.1) - 0.1 * run, look, 0.1 * sin(time * 0.8)); jaw.rotation.x = 0.12 + 0.03 * br + jawOpen * 0.75;
  };
  root.userData.head = head; root.userData.pose(0, 0, 0, 0);
  return root;
};

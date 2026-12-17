/* 이야기용 3D 제주 섬 (로우폴리 미니어처 스타일). 외부 3D 모델 없이 three.js(r128)만 써요.
   - 지형: 동서로 길쭉하고 불규칙한 해안선, 높낮이가 있는 초지, 정상에 분화구가 있는 한라산, 크기가 다른 오름들
   - 제주 느낌: 현무암 바위·돌담, 감귤나무, 유채꽃밭, 초가집, 돌하르방, 구불구불한 산책로
   - 바다: 해안은 에메랄드 → 먼바다는 짙은 파랑, 해안선 하얀 파도, 잔잔한 물결
   - 이야기 장(0~4)에 맞춰 장면이 바뀌어요. three.js 가 없거나 3D 가 안 되면 null → 앱이 그림으로 대신해요 */
window.Island3D = (function () {
  let last = 0;
  const AX = 4.7, AZ = 2.5;
  const S = p => 1 + 0.10 * Math.sin(3 * p + 1) + 0.07 * Math.sin(5 * p + 2) + 0.05 * Math.sin(8 * p + 0.5);
  const mask = (x, z) => { const u = x / AX, v = z / AZ; return 1 - Math.hypot(u, v) / S(Math.atan2(v, u)); };
  const sm = t => t <= 0 ? 0 : t >= 1 ? 1 : t * t * (3 - 2 * t);
  const nz = (x, z) => Math.sin(x * 1.7 + z * 0.9) * 0.5 + Math.sin(x * 3.1 - z * 2.3) * 0.3 + Math.sin(z * 4.1 + x * 0.7) * 0.2;
  const HAL = [-0.8, -0.15];
  const OR = [[2.9, -0.5, 0.55, 0.36], [1.6, -1.1, 0.5, 0.28], [0.5, -1.3, 0.4, 0.24], [-2.4, 1.1, 0.6, 0.38], [-3.3, -0.3, 0.45, 0.26], [0.1, 1.3, 0.45, 0.2], [3.6, 0.7, 0.35, 0.2]];
  function H(x, z) {
    const m = mask(x, z);
    if (m <= 0) return Math.max(-0.5, 0.12 + m * 6);
    let h = 0.12 + 0.45 * sm(m / 0.5);
    h += 0.09 * nz(x, z) * sm(m / 0.3);
    const r2 = (x - HAL[0]) ** 2 + (z - HAL[1]) ** 2;
    h += 2.0 * Math.exp(-r2 / 1.7) * sm(m / 0.2) - 0.4 * Math.exp(-r2 / 0.06);
    for (const [ox, oz, sg, hh] of OR) { const q = (x - ox) ** 2 + (z - oz) ** 2; h += hh * Math.exp(-q / (sg * sg)) * sm(m / 0.15) - hh * 0.25 * Math.exp(-q / (sg * sg * 0.12)); }
    return h;
  }
  const PATH = [[-3.1, 1.5], [-2.0, 1.15], [-1.0, 1.35], [0.0, 0.95], [0.9, 0.55], [1.8, 0.2], [2.6, 0.35]];
  const GAP = [1.8, 0.45], FIELD = [1.9, 1.55];
  function mount(el, stage) {
    if (!window.THREE) return null;
    const T = THREE; let renderer;
    try { renderer = new T.WebGLRenderer({ antialias: true, alpha: true }); } catch (e) { return null; }
    const w = el.clientWidth || 340, h = el.clientHeight || 260;
    renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 1.75)); renderer.setSize(w, h);
    renderer.shadowMap.enabled = true; renderer.shadowMap.type = T.PCFSoftShadowMap;
    renderer.domElement.setAttribute('aria-hidden', 'true'); renderer.domElement.style.cssText = 'width:100%;height:100%;display:block';
    el.textContent = ''; el.appendChild(renderer.domElement);
    const scene = new T.Scene(), cam = new T.PerspectiveCamera(38, w / h, 0.1, 100);
    scene.add(new T.HemisphereLight(0xfff6e0, 0x9ed0e8, 0.8));
    const sun = new T.DirectionalLight(0xfff0cf, 0.95); sun.position.set(6, 9, 5); sun.castShadow = true;
    sun.shadow.mapSize.set(1024, 1024); Object.assign(sun.shadow.camera, { left: -8, right: 8, top: 6, bottom: -6, near: 1, far: 30 }); sun.shadow.bias = -0.0008;
    scene.add(sun);
    const G = new T.Group(); scene.add(G);
    const mat = (c, o) => new T.MeshLambertMaterial(Object.assign({ color: c }, o || {}));
    const mesh = (geo, c, x, y, z, parent, shadow) => { const m = new T.Mesh(geo, mat(c)); m.position.set(x, y, z); m.castShadow = shadow !== false; m.receiveShadow = true; (parent || G).add(m); return m; };
    let seed = 7; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;

    /* --- 지형: 꼭짓점을 변형한 격자, 면마다 색 (로우폴리) --- */
    const tg = new T.PlaneGeometry(12.4, 7.4, 104, 62); tg.rotateX(-Math.PI / 2);
    const tp = tg.attributes.position;
    for (let i = 0; i < tp.count; i++) tp.setY(i, H(tp.getX(i), tp.getZ(i)));
    const ng = tg.toNonIndexed(); ng.computeVertexNormals();
    const pos = ng.attributes.position, col = new Float32Array(pos.count * 3), C = new T.Color();
    const sand = new T.Color(0xeadcb0), bed = new T.Color(0xcdd8b0), g1 = new T.Color(0xaedc72), g2 = new T.Color(0x78b552), g3 = new T.Color(0x4d8e45), g4 = new T.Color(0x62804a);
    for (let i = 0; i < pos.count; i += 3) {
      const cx = (pos.getX(i) + pos.getX(i + 1) + pos.getX(i + 2)) / 3, cz = (pos.getZ(i) + pos.getZ(i + 1) + pos.getZ(i + 2)) / 3, hh = (pos.getY(i) + pos.getY(i + 1) + pos.getY(i + 2)) / 3;
      if (hh < 0.0) C.copy(bed); else if (hh < 0.1) C.copy(sand);
      else { const t = Math.min(1, (hh - 0.1) / 2.0); if (t < 0.25) C.copy(g1).lerp(g2, t / 0.25); else if (t < 0.7) C.copy(g2).lerp(g3, (t - 0.25) / 0.45); else C.copy(g3).lerp(g4, (t - 0.7) / 0.3); }
      const v = 0.94 + ((Math.sin(cx * 12.9898 + cz * 78.233) * 43758.5453) % 1 + 1) % 1 * 0.1; C.multiplyScalar(v);
      for (let k = 0; k < 3; k++) { col[(i + k) * 3] = C.r; col[(i + k) * 3 + 1] = C.g; col[(i + k) * 3 + 2] = C.b; }
    }
    ng.setAttribute('color', new T.BufferAttribute(col, 3));
    const land = new T.Mesh(ng, new T.MeshLambertMaterial({ vertexColors: true })); land.receiveShadow = true; land.castShadow = true; G.add(land);

    /* --- 바다: 해안 에메랄드 → 먼바다 짙은 파랑, 물결 --- */
    const sg = new T.PlaneGeometry(40, 28, 60, 42); sg.rotateX(-Math.PI / 2);
    const sp = sg.attributes.position, sc = new Float32Array(sp.count * 3), e1 = new T.Color(0x3fd8c4), e2 = new T.Color(0x2aa9d8), e3 = new T.Color(0x1b66ae);
    const base = new Float32Array(sp.count);
    for (let i = 0; i < sp.count; i++) {
      const m = mask(sp.getX(i), sp.getZ(i)), d = Math.max(0, -m);
      if (d < 0.25) C.copy(e1).lerp(e2, d / 0.25); else C.copy(e2).lerp(e3, Math.min(1, (d - 0.25) / 0.9));
      sc[i * 3] = C.r; sc[i * 3 + 1] = C.g; sc[i * 3 + 2] = C.b; base[i] = sp.getX(i) * 0.9 + sp.getZ(i) * 1.3;
    }
    sg.setAttribute('color', new T.BufferAttribute(sc, 3));
    const sea = new T.Mesh(sg, new T.MeshLambertMaterial({ vertexColors: true, transparent: true, opacity: 0.93 })); sea.position.y = 0.035; sea.receiveShadow = true; G.add(sea);
    /* 해안선을 따라 부드러운 하얀 파도 */
    const foam = (k0, k1, op) => {
      const N = 160, v = [], idx = [];
      for (let i = 0; i <= N; i++) { const p = i / N * Math.PI * 2, s = S(p); for (const k of [k0, k1]) v.push(Math.cos(p) * AX * s * k, 0.05, Math.sin(p) * AZ * s * k); if (i < N) { const a = i * 2; idx.push(a, a + 1, a + 2, a + 1, a + 3, a + 2); } }
      const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(v, 3)); g.setIndex(idx);
      const m = new T.Mesh(g, new T.MeshBasicMaterial({ color: 0xffffff, transparent: true, opacity: op, side: T.DoubleSide, depthWrite: false })); m.renderOrder = 2; G.add(m); return m;
    };
    const f1 = foam(1.02, 1.075, 0.7), f2 = foam(1.1, 1.13, 0.4);

    /* --- 현무암 바위 (해안) --- */
    const rg = new T.DodecahedronGeometry(0.1, 0), rockMat = mat(0x2b2b31);
    for (let i = 0; i < 46; i++) {
      const p = rnd() * Math.PI * 2, k = 0.97 + rnd() * 0.07, x = Math.cos(p) * AX * S(p) * k, z = Math.sin(p) * AZ * S(p) * k;
      const m = new T.Mesh(rg, rockMat); const sc2 = 0.6 + rnd() * 1.1; m.scale.set(sc2, sc2 * (0.55 + rnd() * 0.4), sc2 * (0.8 + rnd() * 0.5));
      m.position.set(x, Math.max(0.03, H(x, z)) + 0.02, z); m.rotation.set(rnd() * 3, rnd() * 3, rnd() * 3); m.castShadow = true; m.receiveShadow = true; G.add(m);
    }
    const place = (x, z, fn, minM) => { if (mask(x, z) < (minM || 0.2)) return null; return fn(x, H(x, z), z); };

    /* --- 제주 소품 (이야기 1장부터 나타나요) --- */
    const props = new T.Group(); G.add(props);
    // 돌담 + 유채꽃밭
    const wallM = mat(0x34343a); const wb = new T.BoxGeometry(0.11, 0.09, 0.09);
    const rect = [[FIELD[0] - 0.7, FIELD[1] - 0.45], [FIELD[0] + 0.7, FIELD[1] - 0.45], [FIELD[0] + 0.7, FIELD[1] + 0.45], [FIELD[0] - 0.7, FIELD[1] + 0.45]];
    for (let e = 0; e < 4; e++) { const a = rect[e], b = rect[(e + 1) % 4], n = Math.round(Math.hypot(b[0] - a[0], b[1] - a[1]) / 0.1); for (let i = 0; i < n; i++) { const t = i / n, x = a[0] + (b[0] - a[0]) * t + (rnd() - 0.5) * 0.02, z = a[1] + (b[1] - a[1]) * t; if (mask(x, z) < 0.12) continue; const m = new T.Mesh(wb, wallM); m.position.set(x, H(x, z) + 0.05, z); m.rotation.y = rnd() * 1.2; m.scale.set(0.8 + rnd() * 0.5, 0.8 + rnd() * 0.6, 1); m.castShadow = true; props.add(m); } }
    const yel = new T.TetrahedronGeometry(0.05, 0), ym = [mat(0xffd84a), mat(0xffc93a), mat(0xfff0a0)];
    for (let i = 0; i < 120; i++) { const x = FIELD[0] + (rnd() - 0.5) * 1.3, z = FIELD[1] + (rnd() - 0.5) * 0.82; if (mask(x, z) < 0.12) continue; const m = new T.Mesh(yel, ym[i % 3]); m.position.set(x, H(x, z) + 0.04, z); m.rotation.set(rnd() * 3, rnd() * 3, rnd() * 3); props.add(m); }
    // 감귤나무 (주황 열매)
    const trunk = new T.CylinderGeometry(0.025, 0.04, 0.22, 6), canopy = new T.IcosahedronGeometry(0.17, 1), fruit = new T.IcosahedronGeometry(0.035, 0);
    const tree = (x, y, z) => { const g = new T.Group(); g.position.set(x, y, z);
      mesh(trunk, 0x7a5636, 0, 0.11, 0, g); const c = mesh(canopy, 0x4f9a46, 0, 0.32, 0, g); c.scale.set(1.15, 0.85, 1.05);
      for (let i = 0; i < 7; i++) { const p = rnd() * 6.28, q = 0.9 + rnd() * 0.4; mesh(fruit, 0xff8f1f, Math.cos(p) * 0.17 * q, 0.3 + (rnd() - 0.3) * 0.18, Math.sin(p) * 0.17 * q, g, false); }
      g.scale.setScalar(0.9 + rnd() * 0.4); props.add(g); return g; };
    [[-2.7, 0.2], [-2.2, -0.4], [-1.5, 1.9], [0.7, 1.9], [2.9, 1.3], [3.2, 0.1], [-3.5, 0.9], [0.0, 2.0], [1.0, -0.3]].forEach(([x, z]) => place(x, z, tree, 0.15));
    // 초가집 + 돌하르방
    const house = (x, y, z) => { const g = new T.Group(); g.position.set(x, y, z); g.rotation.y = -0.4;
      mesh(new T.BoxGeometry(0.42, 0.2, 0.3), 0xefe0b4, 0, 0.1, 0, g);
      const r = mesh(new T.CylinderGeometry(0.03, 0.34, 0.22, 4), 0xcaa65e, 0, 0.3, 0, g); r.rotation.y = Math.PI / 4; r.scale.set(1.15, 1, 0.8);
      mesh(new T.BoxGeometry(0.07, 0.11, 0.02), 0x6b4a2b, 0, 0.06, 0.155, g); props.add(g); return g; };
    place(-2.3, 1.75, house, 0.2); place(-1.7, 2.05, house, 0.2);
    const hareubang = (x, y, z) => { const g = new T.Group(); g.position.set(x, y, z);
      mesh(new T.CylinderGeometry(0.07, 0.09, 0.2, 8), 0x6e6e72, 0, 0.1, 0, g); mesh(new T.SphereGeometry(0.075, 10, 8), 0x7a7a7e, 0, 0.26, 0, g);
      mesh(new T.CylinderGeometry(0.055, 0.1, 0.05, 8), 0x58585c, 0, 0.33, 0, g); g.scale.setScalar(0.9); props.add(g); return g; };
    place(-2.95, 1.55, hareubang, 0.2); place(-2.85, 1.2, hareubang, 0.2);
    // 구불구불한 산책로 (리본)
    const curve = new T.CatmullRomCurve3(PATH.map(([x, z]) => new T.Vector3(x, 0, z))), pts = curve.getSpacedPoints(90), pv = [], pi = [];
    pts.forEach((p, i) => { const q = pts[Math.min(pts.length - 1, i + 1)], d = new T.Vector3().subVectors(q, pts[Math.max(0, i - 1)]).normalize(), nx = -d.z * 0.055, nz = d.x * 0.055;
      pv.push(p.x + nx, H(p.x + nx, p.z + nz) + 0.025, p.z + nz, p.x - nx, H(p.x - nx, p.z - nz) + 0.025, p.z - nz); if (i < pts.length - 1) { const a = i * 2; pi.push(a, a + 1, a + 2, a + 1, a + 3, a + 2); } });
    const pgeo = new T.BufferGeometry(); pgeo.setAttribute('position', new T.Float32BufferAttribute(pv, 3)); pgeo.setIndex(pi); pgeo.computeVertexNormals();
    const pathM = new T.Mesh(pgeo, new T.MeshLambertMaterial({ color: 0xf4e7bd, side: T.DoubleSide })); pathM.receiveShadow = true; props.add(pathM);

    /* --- 이야기 장치: 비어 있는 한 조각, 발자국, 내 오름, 할망 --- */
    const gy = H(GAP[0], GAP[1]);
    const ring = new T.Mesh(new T.TorusGeometry(0.34, 0.035, 8, 36), new T.MeshBasicMaterial({ color: 0xffc46b })); ring.rotation.x = Math.PI / 2; ring.position.set(GAP[0], gy + 0.05, GAP[1]); G.add(ring);
    const piece = mesh(new T.BoxGeometry(0.34, 0.34, 0.12), 0xffc23a, GAP[0], gy + 1.3, GAP[1]); piece.material.emissive = new T.Color(0x553300);
    const mine = mesh(new T.SphereGeometry(0.38, 18, 10, 0, Math.PI * 2, 0, Math.PI / 2), 0xff9a2e, GAP[0], gy, GAP[1]); mine.scale.set(1, 0.01, 1);
    const steps = []; for (let i = 0; i < 9; i++) { const p = curve.getPoint(i / 8 * 0.97), m = mesh(new T.SphereGeometry(0.06, 8, 6), 0xffffff, p.x, H(p.x, p.z) + 0.07, p.z, G, false); m.scale.setScalar(0.01); steps.push(m); }
    const hal = new T.Group(); const hx = PATH[0][0] - 0.1, hz = PATH[0][1] + 0.1; hal.position.set(hx, H(hx, hz), hz); G.add(hal);
    const body = mesh(new T.CylinderGeometry(0.1, 0.24, 0.5, 14), 0x6a58a0, 0, 0.25, 0, hal), head = mesh(new T.IcosahedronGeometry(0.15, 1), 0xffd9b8, 0, 0.62, 0, hal), bun = mesh(new T.IcosahedronGeometry(0.075, 1), 0xf3f0f6, 0, 0.8, -0.03, hal);
    hal.scale.setScalar(1.1);
    /* 돌콩이: 아기 현무암 동료 (둥글게 눌린 돌 + 눈 + 볼터치) */
    const dol = new T.Group(); const dx = PATH[1][0] + 0.25, dz = PATH[1][1] - 0.18; dol.position.set(dx, H(dx, dz), dz); G.add(dol);
    const dbody = mesh(new T.IcosahedronGeometry(0.17, 1), 0x3b3640, 0, 0.16, 0, dol); dbody.scale.set(1.15, 0.9, 1);
    [-0.065, 0.065].forEach(x => { mesh(new T.SphereGeometry(0.032, 10, 8), 0xffffff, x, 0.2, 0.15, dol, false); mesh(new T.SphereGeometry(0.016, 8, 6), 0x1f1b24, x, 0.2, 0.18, dol, false); mesh(new T.SphereGeometry(0.025, 8, 6), 0xff9aa8, x * 1.7, 0.14, 0.14, dol, false); });
    dol.scale.setScalar(1.1);

    const lk = (x, z) => [x, z];
    const cams = [[0, 8.2, 10.4, 0, 0.1], [0.4, 7.8, 10, 0, 0.2], [3.0, 7.0, 9.4, 1.0, 0.2], [-1.0, 6.0, 8.6, 0, 0.3], [4.0, 4.9, 5.6, 1.9, 0.5]];
    const cur = { cx: 0, cy: 7, cz: 10, tx: 0, ty: 0.1, pr: 0, ps: 0, ss: 0, ms: 0 };
    let tgt = {}, raf = 0, dead = false, t0 = performance.now(), fr = 0;
    function setStage(n) { n = Math.max(0, Math.min(4, n | 0)); last = n; const c = cams[n]; tgt = { cx: c[0], cy: c[1], cz: c[2], tx: c[3], ty: c[4], pr: n >= 1 ? 1 : 0, ps: n >= 2 && n < 4 ? 1 : 0, ss: n >= 3 ? 1 : 0, ms: n >= 4 ? 1 : 0 }; }
    const from = last; setStage(from); Object.assign(cur, tgt); if (stage != null) setStage(stage);
    const L = (a, b, k) => a + (b - a) * k;
    function frame(now) {
      if (dead) return; raf = requestAnimationFrame(frame); if (document.hidden) return;
      const t = (now - t0) / 1000; fr++;
      for (const k of Object.keys(tgt)) cur[k] = L(cur[k], tgt[k], 0.055);
      cam.position.set(cur.cx, cur.cy, cur.cz); cam.lookAt(cur.tx, cur.ty, 0.0 + (cur.tx > 1 ? 0.5 : 0));
      for (let i = 0; i < sp.count; i++) sp.setY(i, Math.sin(base[i] + t * 1.1) * 0.025 + Math.sin(base[i] * 1.7 - t * 0.8) * 0.015);
      sp.needsUpdate = true; if (fr % 3 === 0) sg.computeVertexNormals();
      f1.material.opacity = 0.55 + Math.sin(t * 1.3) * 0.2; f2.material.opacity = 0.3 + Math.sin(t * 1.3 + 1.5) * 0.15;
      f1.scale.set(1 + Math.sin(t * 1.3) * 0.006, 1, 1 + Math.sin(t * 1.3) * 0.01);
      const pr = Math.max(0.001, cur.pr); props.scale.setScalar(1); props.visible = cur.pr > 0.02; props.children.forEach(c => { if (!c.userData.y0) c.userData.y0 = c.position.y; });
      props.position.y = (1 - cur.pr) * -0.5;
      ring.visible = piece.visible = cur.ps > 0.02 || cur.ms > 0.02; ring.scale.setScalar(1 + Math.sin(t * 3) * 0.08);
      piece.position.y = L(gy + 1.1 + Math.sin(t * 2) * 0.08, gy + 0.2, cur.ms); piece.rotation.y = t * 1.3 * (1 - cur.ms); piece.scale.setScalar(Math.max(0.01, 1 - cur.ms * 0.5));
      steps.forEach((m, i) => m.scale.setScalar(Math.max(0.01, Math.min(1, cur.ss * 10 - i * 1.0))));
      mine.scale.set(1, Math.max(0.01, cur.ms * 1.1), 1);
      dol.position.y = H(dx, dz) + Math.abs(Math.sin(t * 2.1 + 1)) * 0.05; dol.rotation.y = Math.sin(t * 0.9) * 0.6;
      hal.rotation.y = Math.sin(t * 0.7) * 0.5; hal.position.y = H(hx, hz) + Math.abs(Math.sin(t * 1.4)) * 0.02;
      renderer.render(scene, cam);
    }
    raf = requestAnimationFrame(frame);
    return { setStage, dispose() { dead = true; cancelAnimationFrame(raf); try { renderer.dispose(); } catch (e) { } if (renderer.domElement.parentNode) renderer.domElement.parentNode.removeChild(renderer.domElement); } };
  }
  return { mount, get last() { return last; } };
})();

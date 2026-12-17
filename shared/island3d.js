/* 이야기용 3D 섬: 이야기 장(0~4)에 맞춰 섬이 바뀌어요. three.js(r128)가 없으면 null 을 돌려줘서 앱이 그림(이모지)으로 대신해요.
   0 한라산이 쌓여요 · 1 오름이 생겨요 · 2 비어 있는 한 조각 · 3 발자국이 모여요 · 4 조각이 맞춰지고 내 오름이 솟아요 */
window.Island3D = (function () {
  let last = 0;
  function mount(el, stage) {
    if (!window.THREE) return null;
    let renderer;
    try { renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true }); } catch (e) { return null; }
    const w = el.clientWidth || 340, h = el.clientHeight || 230;
    renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 2)); renderer.setSize(w, h);
    renderer.domElement.setAttribute('aria-hidden', 'true'); renderer.domElement.style.cssText = 'width:100%;height:100%;display:block';
    el.textContent = ''; el.appendChild(renderer.domElement);
    const scene = new THREE.Scene(), cam = new THREE.PerspectiveCamera(40, w / h, 0.1, 100);
    scene.add(new THREE.HemisphereLight(0xffffff, 0xb7d4ff, 0.95));
    const sun = new THREE.DirectionalLight(0xfff1d6, 0.85); sun.position.set(5, 8, 4); scene.add(sun);
    const M = c => new THREE.MeshLambertMaterial({ color: c }), G = new THREE.Group(); scene.add(G);
    const add = (geo, col, x, y, z) => { const m = new THREE.Mesh(geo, M(col)); m.position.set(x, y, z); G.add(m); return m; };
    add(new THREE.CylinderGeometry(9, 9, 0.3, 48), 0x8ed0f0, 0, -0.45, 0);
    add(new THREE.CylinderGeometry(3.7, 3.9, 0.5, 40), 0xf3e2b3, 0, -0.1, 0);
    add(new THREE.CylinderGeometry(3.3, 3.5, 0.6, 40), 0x8dcb70, 0, 0.05, 0);
    const halla = add(new THREE.ConeGeometry(1.55, 2.5, 28), 0x6fb35a, -0.5, 1.3, -0.5);
    const snow = add(new THREE.ConeGeometry(0.42, 0.55, 28), 0xf4fbff, -0.5, 2.35, -0.5);
    const oreums = [[-2.1, -0.9, .5], [1.7, -1.4, .42], [2.1, 0.3, .36], [-1.2, 1.5, .4], [0.2, -2.3, .44], [-2.5, 0.5, .32]].map(([x, z, r]) => {
      const m = add(new THREE.SphereGeometry(r, 18, 10, 0, Math.PI * 2, 0, Math.PI / 2), 0x9bd67e, x, 0.35, z); m.scale.setScalar(0.01); m.userData.r = r; return m; });
    const gx = 1.3, gz = 1.1;
    add(new THREE.CylinderGeometry(0.62, 0.62, 0.06, 28), 0xe7d9bd, gx, 0.37, gz);
    const ring = add(new THREE.TorusGeometry(0.7, 0.05, 8, 40), 0xffc46b, gx, 0.42, gz); ring.rotation.x = Math.PI / 2;
    const piece = add(new THREE.BoxGeometry(0.62, 0.62, 0.2), 0xffc46b, gx, 2.4, gz); piece.userData.s = 0;
    const mine = add(new THREE.ConeGeometry(0.62, 1.1, 24), 0xff9a2e, gx, 0.4, gz); mine.scale.set(1, 0.01, 1);
    const steps = Array.from({ length: 9 }, (_, i) => { const t = i / 8; const m = add(new THREE.SphereGeometry(0.1, 10, 8), 0xffffff, -2.4 + t * 3.2, 0.4, 2 - t * 0.7 + Math.sin(t * 6) * 0.15); m.scale.setScalar(0.01); return m; });
    const hal = new THREE.Group(); G.add(hal); hal.position.set(-2.2, 0.35, 1.1);
    const body = new THREE.Mesh(new THREE.ConeGeometry(0.5, 1.05, 20), M(0x5a4a78)); body.position.y = 0.52; hal.add(body);
    const head = new THREE.Mesh(new THREE.SphereGeometry(0.3, 16, 12), M(0xffd9b8)); head.position.y = 1.2; hal.add(head);
    const bun = new THREE.Mesh(new THREE.SphereGeometry(0.15, 12, 10), M(0xf3f0f6)); bun.position.set(0, 1.5, -0.02); hal.add(bun);
    const cams = [[0.2, 3.8, 11.5, 0, 0.9], [0.2, 3.6, 11, 0, 0.5], [3.2, 3.5, 10, 0.8, 0.6], [-1.2, 3.4, 10.5, 0, 0.5], [2.8, 3.2, 9, 1, 0.7]];
    const cur = { cx: 0, cy: 3, cz: 8, tx: 0, ty: 0.8, hs: 0, os: 0, ps: 0, ss: 0, ms: 0, py: 2.4 };
    let tgt = {}, ang = -0.4, raf = 0, dead = false, t0 = performance.now();
    function setStage(n) {
      n = Math.max(0, Math.min(4, n | 0)); last = n; const c = cams[n];
      tgt = { cx: c[0], cy: c[1], cz: c[2], tx: c[3], ty: c[4], hs: n === 0 ? 0.45 : 1, os: n >= 1 ? 1 : 0, ps: n >= 2 && n < 4 ? 1 : 0, ss: n >= 3 ? 1 : 0, ms: n >= 4 ? 1 : 0, py: n >= 4 ? 0.9 : 2.4 };
    }
    const from = last; setStage(from); Object.assign(cur, tgt); // 이전 장의 모습에서 시작해서
    if (stage != null) setStage(stage); // 이번 장으로 부드럽게 바뀌어요
    const L = (a, b, k) => a + (b - a) * k;
    function frame(now) {
      if (dead) return; raf = requestAnimationFrame(frame);
      if (document.hidden) return;
      const k = 0.06, t = (now - t0) / 1000;
      for (const key of Object.keys(tgt)) cur[key] = L(cur[key], tgt[key], k);
      G.rotation.y = ang + t * 0.12;
      cam.position.set(cur.cx, cur.cy, cur.cz); cam.lookAt(cur.tx, cur.ty, 0);
      halla.scale.set(1, Math.max(0.05, cur.hs), 1); halla.position.y = 0.05 + 1.25 * Math.max(0.05, cur.hs); snow.visible = cur.hs > 0.8; snow.position.y = 0.05 + 2.5 * Math.max(0.05, cur.hs) - 0.15;
      oreums.forEach((m, i) => m.scale.setScalar(Math.max(0.01, cur.os * (0.8 + 0.2 * Math.sin(t * 2 + i)))));
      piece.visible = cur.ps > 0.02 || cur.ms > 0.02; piece.position.y = L(2.4 + Math.sin(t * 2) * 0.12, 0.55, cur.ms); piece.rotation.y = t * 1.2 * (1 - cur.ms); piece.scale.setScalar(Math.max(0.01, 1 - cur.ms * 0.4));
      ring.material.opacity = 1; ring.scale.setScalar(1 + Math.sin(t * 3) * 0.05);
      steps.forEach((m, i) => m.scale.setScalar(Math.max(0.01, Math.min(1, cur.ss * 9 - i * 0.9)) * 1.0));
      mine.scale.y = Math.max(0.01, cur.ms); mine.position.y = 0.4 + 0.55 * cur.ms;
      hal.rotation.y = Math.sin(t * 0.7) * 0.4; hal.position.y = 0.35 + Math.abs(Math.sin(t * 1.4)) * 0.03;
      renderer.render(scene, cam);
    }
    raf = requestAnimationFrame(frame);
    return { setStage, dispose() { dead = true; cancelAnimationFrame(raf); try { renderer.dispose(); } catch (e) { } if (renderer.domElement.parentNode) renderer.domElement.parentNode.removeChild(renderer.domElement); } };
  }
  return { mount, get last() { return last; } };
})();

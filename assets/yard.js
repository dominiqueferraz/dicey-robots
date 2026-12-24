// The yard: flat backdrop, camera, and comic-style impacts. Everything is drawn on one 2D canvas.
const Yard = (() => {
const { die, INK } = Robots;
const PI = Math.PI,
  rn = (k) => (Math.random() - 0.5) * 2 * k;
function make(el, robots) {
  const c = el.getContext('2d'),
    view = { x: 0, y: 1.9, zoom: 1, shake: 0 },
    home = { x: 0, y: 1.9, zoom: 1 };
  let W = 1,
    H = 1,
    D = 1,
    unit = 50,
    time = 0,
    base = 1;
  function size() {
    D = Math.min(window.devicePixelRatio || 1, 2.5);
    W = el.clientWidth || 1;
    H = el.clientHeight || 1;
    el.width = Math.round(W * D);
    el.height = Math.round(H * D);
    unit = Math.min(W / 7.85, H / 5.6, Math.max(10, (H - 76) / 4.72));
    const extra = Math.max(0, H - 76 - 4.72 * unit);
    base = H + .14 * unit - Math.min(.65 * unit, extra * .48);
    if (!view.busy) Object.assign(view, home);
  }
  // world point to page pixels
  function cam() {
    const s = unit * view.zoom,
      sx = Math.sin(time * 71) * view.shake * unit,
      sy = Math.sin(time * 87) * view.shake * unit;
    return {
      s,
      x: W / 2 - view.x * s + sx,
      y: base + (view.y - 1.9) * s * 1 + (view.zoom - 1) * unit * 1.1 + sy,
    };
  }
  // lean toward one robot, only as far as keeps both in the frame
  const lean = (x, k) => {
    const room = Math.max(0, Math.min(1, (W / unit - 7.6) / 2.5));
    return { x: x * (0.1 + 0.45 * room) * k, y: 1.9, zoom: 1 + (0.05 + 0.17 * room) * k };
  };
  const toPage = (p) => {
    const v = cam();
    return { x: v.x + p.x * v.s, y: v.y - p.y * v.s };
  };

  // ---------- effects ----------
  let bits = [],
    air = [];
  const line = { on: false },
    add = (b) => {
      if (bits.length < 260) bits.push(Object.assign({ t: 0, vx: 0, vy: 0, g: 0, drag: 0, a: 0, w: 0 }, b));
    };
  const fx = {
    star(p, k) {
      add({ kind: 'star', x: p.x, y: p.y, d: 0.24, s: k, a: rn(1) });
      add({ kind: 'ring', x: p.x, y: p.y, d: 0.3, s: k * 1.3 });
    },
    sparks(p, n, k) {
      for (let i = 0; i < n; i++) {
        const q = Math.random() * PI * 2,
          v = (2.5 + Math.random() * 5) * k;
        add({
          kind: 'spark',
          x: p.x,
          y: p.y,
          vx: Math.cos(q) * v,
          vy: Math.sin(q) * v + 1.6,
          g: 12,
          d: 0.3 + Math.random() * 0.35,
          s: 0.05 + Math.random() * 0.05,
          f: Math.random() > 0.4 ? '#ffc72e' : '#ffffff',
        });
      }
    },
    smoke(p, n, k, f) {
      for (let i = 0; i < n; i++)
        add({
          kind: 'puff',
          x: p.x + rn(0.25 * k),
          y: p.y + rn(0.2 * k),
          vx: rn(0.9 * k),
          vy: 0.6 + Math.random() * 0.8 * k,
          drag: 1.5,
          d: 0.5 + Math.random() * 0.5,
          s: (0.16 + Math.random() * 0.16) * k,
          f: f || '#ffffff',
        });
    },
    dust(p, n, k) {
      for (let i = 0; i < n; i++) {
        const s = i % 2 ? 1 : -1;
        add({
          kind: 'puff',
          x: p.x + s * 0.4,
          y: 0.1 + Math.random() * 0.1,
          vx: s * (1 + Math.random() * 3) * k,
          vy: 0.3 + Math.random() * 0.7,
          drag: 3,
          d: 0.35 + Math.random() * 0.4,
          s: (0.12 + Math.random() * 0.16) * k,
          f: '#e9f7f2',
        });
      }
    },
    debris(p, n, k, f) {
      for (let i = 0; i < n; i++)
        add({
          kind: 'chunk',
          x: p.x,
          y: p.y,
          vx: rn(4 * k),
          vy: 2 + Math.random() * 5 * k,
          g: 14,
          d: 1.1 + Math.random() * 0.5,
          s: 0.08 + Math.random() * 0.12,
          a: rn(3),
          w: rn(10),
          f: f || '#8fa3a8',
        });
    },
    line(a, b, w, f) {
      Object.assign(line, { on: !!a, a, b, w, f });
    },
    clear() {
      bits = [];
      air = [];
      line.on = false;
    },
    // spent dice tumble out and bounce
    dice(p, vals, look, k) {
      vals.forEach((v, i) =>
        add({
          kind: 'die',
          v,
          look,
          x: p.x,
          y: p.y,
          vx: rn(2.2) + (i - (vals.length - 1) / 2) * 1.5,
          vy: 4.5 + Math.random() * 2.5,
          g: 15,
          d: 1.15 + Math.random() * 0.2,
          s: 0.52 * (k || 1),
          a: rn(3),
          w: (Math.random() < 0.5 ? -1 : 1) * (5 + Math.random() * 6),
        }),
      );
    },
    // a die the battle code moves itself: change x, y, s, a, then drop it
    hold(o) {
      air.push(o);
      return o;
    },
    drop(o) {
      air = air.filter((q) => q !== o);
    },
  };
  function star(x, y, r1, r2, n, a) {
    c.beginPath();
    for (let i = 0; i < n * 2; i++) {
      const r = i % 2 ? r2 : r1 * (i % 4 ? 0.78 : 1),
        q = a + (i * PI) / n;
      c.lineTo(x + Math.cos(q) * r, -y + Math.sin(q) * r);
    }
    c.closePath();
  }
  function effects() {
    c.lineJoin = 'round';
    if (line.on) {
      c.lineCap = 'round';
      for (const [w, f] of [
        [line.w + 0.2, INK],
        [line.w, line.f],
        [line.w * 0.45, '#ffffff'],
      ]) {
        c.beginPath();
        c.moveTo(line.a.x, -line.a.y);
        c.lineTo(line.b.x, -line.b.y);
        c.lineWidth = w;
        c.strokeStyle = f;
        c.stroke();
      }
    }
    for (const b of bits) {
      const k = b.t / b.d;
      c.lineWidth = 0.065;
      c.strokeStyle = INK;
      if (b.kind === 'puff') {
        const r = b.s * (k < 0.25 ? 0.5 + k * 2 : 1 - (k - 0.25) * 1.2);
        if (r > 0.01) {
          c.beginPath();
          c.arc(b.x, -b.y, r, 0, PI * 2);
          c.fillStyle = b.f;
          c.fill();
          c.stroke();
        }
      } else if (b.kind === 'spark') {
        const l = 0.07 * (1 - k);
        c.lineCap = 'round';
        c.beginPath();
        c.moveTo(b.x, -b.y);
        c.lineTo(b.x - b.vx * l, -(b.y - b.vy * l));
        c.lineWidth = b.s + 0.07;
        c.stroke();
        c.lineWidth = b.s;
        c.strokeStyle = b.f;
        c.stroke();
      } else if (b.kind === 'die') die(c, b.x, b.y, b.s * Math.min(1, (1 - k) * 6), b.v, b.look, b.a);
      else if (b.kind === 'chunk') {
        c.save();
        c.translate(b.x, -b.y);
        c.rotate(b.a);
        c.scale(Math.min(1, (1 - k) * 5), Math.min(1, (1 - k) * 5));
        c.beginPath();
        c.rect(-b.s, -b.s * 0.7, b.s * 2, b.s * 1.4);
        c.fillStyle = b.f;
        c.fill();
        c.stroke();
        c.restore();
      }
    }
    for (const b of bits) {
      const k = b.t / b.d;
      if (b.kind === 'star') {
        const g = b.s * (k < 0.3 ? 0.6 + k * 1.6 : 1.08 - (k - 0.3) * 0.5);
        c.lineWidth = 0.08;
        c.strokeStyle = INK;
        star(b.x, b.y, g, g * 0.5, 9, b.a);
        c.fillStyle = '#ffc72e';
        c.fill();
        c.stroke();
        star(b.x, b.y, g * 0.62, g * 0.34, 9, b.a + 0.2);
        c.fillStyle = '#ffffff';
        c.fill();
      } else if (b.kind === 'ring') {
        c.beginPath();
        c.arc(b.x, -b.y, b.s * (0.5 + k), 0, PI * 2);
        c.lineWidth = 0.14 * (1 - k);
        c.strokeStyle = '#ffffff';
        c.stroke();
      }
    }
    for (const o of air) if (o.s > 0.02) die(c, o.x, o.y, o.s, o.v, o.look, o.a);
  }

  // ---------- backdrop, in world units so that it moves with the camera ----------
  const rect = (x, y, w, h, f) => {
    c.fillStyle = f;
    c.fillRect(x, -y - h, w, h);
  };
  // Generate the skyline once. Nearer towers move farther during camera pans.
  function skyline(seed, width, height) {
    const rand = () => ((seed = (seed * 16807) % 2147483647) / 2147483647);
    // Cache world-space geometry so every camera frame needs just two fills.
    const buildings = new Path2D(), windows = new Path2D();
    buildings.rect(-24,0,48,3);
    for (let x = -20; x < 20;) {
      const w = width * (.45 + rand()), h = height * (.25 + rand() ** 2);
      buildings.rect(x,-h,w,h+.01);
      if (rand() < .18) buildings.rect(x+w*.4,-h-.13,.014,.14);
      const lights = Math.floor(rand()*256);
      for (let i=0;i<8;i++) {
        if (lights & (1<<i)) windows.rect(x+w*(.22+.46*(i%2)),-h+.019+.062*(i>>1),.023,.029);
      }
      x += w + rand()*.04;
    }
    return { buildings, windows };
  }
  const distant = skyline(97,.21,.66), near = skyline(19,.15,.48),
    towers = skyline(61,.29,.88), roofs = skyline(39,.27,.72);
  function city(v, row, depth, bottom, color) {
    c.save();
    c.translate(W/2 + (v.x-W/2)*depth, bottom);
    c.scale(v.s,v.s);
    c.fillStyle = color;
    c.fill(row.buildings);
    c.fillStyle = '#ffd894';
    c.fill(row.windows);
    c.restore();
  }
  function back(v) {
    const sky = c.createLinearGradient(0,0,0,H);
    sky.addColorStop(0,'#34374d');
    sky.addColorStop(.34,'#71657a');
    sky.addColorStop(.72,'#f4bc92');
    sky.addColorStop(1,'#ffda9a');
    c.fillStyle = sky;
    c.fillRect(0,0,W,H);
    c.save();
    c.translate(W/2 + (v.x-W/2)*.15,v.y);
    c.scale(v.s,v.s);
    c.fillStyle = '#cb917c';
    c.beginPath();
    c.moveTo(-24,4);
    for(let i=-14;i<=14;i++) c.lineTo(i*1.65,-.53-.27*Math.cos(i*2.7+2));
    c.lineTo(24,4);
    c.fill();
    // Patrol aircraft give the viewer a human scale high above the roofline.
    for(const [x,y] of [[.05,3.69],[.53,3.98]]) {
      rect(x-.08,y,.18,.043,'#282636');
      rect(x-.04,y+.038,.09,.025,'#282636');
      rect(x-.09,y+.081,.2,.012,'#282636');
      rect(x+.085,y+.015,.027,.026,'#ff7555');
    }
    c.restore();
    city(v,distant,.38,v.y-.42*v.s,'#ae766b');
    city(v,near,.68,v.y-.21*v.s,'#76505a');
  }
  function foreground(v) {
    // The fight happens inside the city. Close rooftops occlude the shins
    // and scroll faster than the distant blocks during a camera pan.
    const haze = c.createLinearGradient(0,v.y-1.25*v.s,0,v.y);
    haze.addColorStop(0,'rgba(250,176,133,0)');
    haze.addColorStop(1,'rgba(250,176,133,.68)');
    c.fillStyle = haze;
    c.fillRect(0,v.y-1.25*v.s,W,H);
    city(v,towers,1.12,v.y-.13*v.s,'#573e50');
    city(v,roofs,1.28,v.y+.28*v.s,'#302635');
    city(v,near,1.4,H+.08*v.s,'#211f30');
  }
  function step(dt) {
    time += dt;
    view.shake *= Math.max(0, 1 - 7 * dt);
    for (const b of bits) {
      b.t += dt;
      const f = Math.max(0, 1 - b.drag * dt);
      b.vx *= f;
      b.vy = b.vy * f - b.g * dt;
      b.x += b.vx * dt;
      b.y += b.vy * dt;
      b.a += b.w * dt;
      if ((b.kind === 'chunk' || b.kind === 'die') && b.y < b.s * 0.5) {
        b.y = b.s * 0.5;
        b.vy *= -0.4;
        b.vx *= 0.6;
        b.w *= 0.4;
      }
    }
    bits = bits.filter((b) => b.t < b.d);
  }
  function draw() {
    c.setTransform(D, 0, 0, D, 0, 0);
    const v = cam();
    back(v);
    c.translate(v.x, v.y);
    c.scale(v.s, v.s);
    const dv = { x: v.x * D, y: v.y * D, s: v.s * D };
    for (const m of robots.list) m.draw(c, dv);
    c.save();
    c.setTransform(D, 0, 0, D, 0, 0);
    foreground(v);
    c.restore();
    effects();
    c.setTransform(1, 0, 0, 1, 0, 0);
  }
  return { view, home, fx, size, step, draw, toPage, lean, left: () => view.x - W / 2 / (unit * view.zoom) };
}
return { make };
})();

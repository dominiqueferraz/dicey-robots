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
    // Reserve space for both the intent bubbles and the lip of the deck.
    unit = Math.min(W / 7.85, H / 5.6, Math.max(10, (H - 72) / 4.93));
    const extra = Math.max(0, H - 72 - 4.93 * unit);
    base = H - .36 * unit - Math.min(.48 * unit, extra * .4);
    if(robots.stage){
      unit=Math.min(W/7.85,H/5.36);
      base=H*.94;
      if(robots.stage==='hangar'||robots.stage==='gantry'){
        unit=Math.min(W/7.3,H/5.17);
        base=H*.91;
      }
    }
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
  function chapter(v) {
    const {stage,elapsed:t} = robots;
    if (!stage) return;
    c.save();
    c.translate(v.x,v.y);
    c.scale(v.s,v.s);
    const top=v.y/v.s;
    const ring=(x,y,r,stroke,width,flat=1)=>{
      c.beginPath();
      c.ellipse(x,-y,r,r*flat,0,0,2*PI);
      c.strokeStyle=stroke;
      c.lineWidth=width;
      c.stroke();
    };
    function bird(x,y,s) {
      c.save();c.translate(x,-y);c.scale(s,s);
      c.fillStyle=INK;c.beginPath();c.ellipse(0,0,.16,.105,-.25,0,2*PI);c.fill();
      c.beginPath();c.arc(.12,-.09,.082,0,2*PI);c.fill();
      rect(.19,.07,.073,.027,'#ffba44');
      rect(.14,.102,.02,.02,'#fffbd9');
      c.rotate(.42);rect(-.3,-.03,.25,.056,INK);c.restore();
    }
    if (['lake','orbit','archive','city'].includes(stage)) {
      const y=top*.61;
      if(stage==='orbit'||stage==='archive'){
        const x=stage==='archive'?0:Math.max(0,3-t*1.3);
        ring(x,y,2.43,INK,.43,.22);
        ring(x,y,2.35,'#ff7555',.055,.22);
        for(let i=-4;i<=4;i++)rect(x+i*.57,y-.81+.02*i*i,.12,.24,INK);
        if(stage==='archive'){
          for(let i=-2;i<=2;i++)ring(i*1.6,top*.82+Math.sin(i)*.32,.42,INK,.13,.24);
          rect(-.04,0,.08,y,'#ff744c');
        }
      }
      c.save();
      if(stage==='city') {
        for(let i=-5;i<=4&&i<t*4-4;i++)rect(i,top*.28,.12,.05,'#ffe398');
      }
      c.translate(0,3.4-top*.43);
      rect(-2.1,-4,.11,7.07,INK);
      rect(-2.23,2.62,.36,.72,INK);
      for(let i=0;i<3;i++)ring(-2.05,2.78+i*.2,.055,'#bc8268',.06);
      bird(-2.05,3.44,1);
    } else if(['signal','nest','override'].includes(stage)){
      const lift=stage==='override'?Math.min(t,1)*.56:0;
      for(let i=0;i<top/.64;i++){
        rect(-1.2,1.55+i*.64+lift,4.3,.638,'#354e51');
        rect(-1.2,2.16+i*.64+lift,4.3,.016,'#879281');
      }
      c.font='bold 1.1px sans-serif';c.fillStyle='#f7c489';c.fillText('03',.18,-2.63-lift);
      rect(-1.2,1.45+lift,4.3,.1,'#ffad58');
      rect(-1.2,.89,4.3,.16,INK);
      for(let i=0;i<8;i++)rect(.62+i*.043,1.03+i*.025,.64,.046,i%2?INK:'#985742');
      const flight=stage==='override'?Math.min(2,t):0;
      bird(1.07+flight,1.29+flight*.32,.85);
    } else if(stage==='lens'){
      for(let i=0;i<3;i++)ring(0,top*.52,1.2-i*.32,i%2?'#ff7756':INK,.15,.71+.2*Math.sin(t+i));
      ring(0,top*.52,.18,'#fff4bb',.32);

    }
    c.restore();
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
    drawLocation(c,robots,v,W,H,time);
    if (!robots.stage || (robots.place && robots.list.length === 2)) {
      drawBattleDeck(c,robots.place,v,W,H);
    }
    chapter(v);
    const dv = { x: v.x * D, y: v.y * D, s: v.s * D };
    if(robots.stage==='hangar') drawHangar(c,robots,v,W,H,dv);
    c.translate(v.x, v.y);
    c.scale(v.s, v.s);
    for (const m of robots.list) if(!m.rear) m.draw(c, dv);
    effects();
    c.setTransform(1, 0, 0, 1, 0, 0);
  }
  return { view, home, fx, size, step, draw, toPage, lean, left: () => view.x - W / 2 / (unit * view.zoom) };
}
return { make };
})();

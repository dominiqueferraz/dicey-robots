const Robots = (() => {
// The two robots as flat jointed puppets, seen from the side and facing right.
// Units: one robot is about 4.2 tall. x is forward, y is up.
const PI = Math.PI,
  INK = '#181925',
  LINE = 0.032;
const rgb = (h) => [1, 3, 5].map((i) => parseInt(h.slice(i, i + 2), 16)),
  cache = {};
function mix(a, b, k) {
  const id = a + b + k;
  if (cache[id]) return cache[id];
  const p = rgb(a),
    q = rgb(b);
  return (cache[id] =
    '#' +
    p
      .map((v, i) =>
        Math.round(v + (q[i] - v) * k)
          .toString(16)
          .padStart(2, '0'),
      )
      .join(''));
}

let c = null,
  far = 0,
  white = 0; // current canvas, far-side tint, hit flash
const tone = (f) => (white ? mix(f, '#ffffff', white) : far ? mix(f, '#1b3a44', 0.34) : f);
function path(pts, r) {
  const n = pts.length;
  c.beginPath();
  const a = pts[n - 1],
    b = pts[0];
  c.moveTo((a[0] + b[0]) / 2, -(a[1] + b[1]) / 2);
  for (let i = 0; i < n; i++) {
    const p = pts[i],
      q = pts[(i + 1) % n];
    c.arcTo(p[0], -p[1], (p[0] + q[0]) / 2, -(p[1] + q[1]) / 2, r);
  }
  c.closePath();
}
// Project the sunset onto the local plate. The lit edge stays on top even
// when a forearm turns over or the entire rig faces the opposite direction.
function part(pts, fill, r = .024) {
  const base = tone(fill), t = c.getTransform(), scale = Math.hypot(t.b,t.d);
  const dx = t.b / scale, dy = t.d / scale;
  let lo = Infinity, hi = -Infinity;
  for (const [x,y] of pts) {
    const z = x*dx-y*dy;
    lo = Math.min(lo,z);
    hi = Math.max(hi,z);
  }
  const paint = c.createLinearGradient(dx*lo,dy*lo,dx*hi,dy*hi);
  paint.addColorStop(0,mix(base,'#ffe6bb',.58));
  paint.addColorStop(Math.min(.22,.043/(hi-lo)),mix(base,'#fff3df',.13));
  paint.addColorStop(.42,base);
  paint.addColorStop(.87,mix(base,'#151330',.21));
  paint.addColorStop(1,mix(base,INK,.53));
  path(pts,r);
  c.fillStyle = paint;
  c.fill();
  c.lineWidth = LINE;
  c.strokeStyle = INK;
  c.lineJoin = 'round';
  c.stroke();
}
const box = (x, y, w, h) => [
  [x, y],
  [x + w, y],
  [x + w, y + h],
  [x, y + h],
];
function disc(x, y, r, fill, line) {
  c.beginPath();
  c.arc(x, -y, r, 0, PI * 2);
  c.fillStyle = tone(fill);
  c.fill();
  if (line !== 0) {
    c.lineWidth = line || LINE;
    c.strokeStyle = INK;
    c.stroke();
  }
}
function bar(x1, y1, x2, y2, w, fill) {
  c.lineCap = 'round';
  c.beginPath();
  c.moveTo(x1, -y1);
  c.lineTo(x2, -y2);
  c.lineWidth = w + LINE * 2;
  c.strokeStyle = INK;
  c.stroke();
  c.lineWidth = w;
  c.strokeStyle = tone(fill);
  c.stroke();
}
function ink(pts, w, color) {
  c.lineCap = 'round';
  c.beginPath();
  pts.forEach((p, i) => (i ? c.lineTo(p[0], -p[1]) : c.moveTo(p[0], -p[1])));
  c.lineWidth = w || 0.06;
  c.strokeStyle = color || INK;
  c.stroke();
}
function fillIn(pts, fill, r) {
  path(pts, r || 0.02);
  c.fillStyle = tone(fill);
  c.fill();
}
const DOTS = {
  1: [[0, 0]],
  2: [
    [-1, 1],
    [1, -1],
  ],
  3: [
    [-1, 1],
    [0, 0],
    [1, -1],
  ],
  4: [
    [-1, 1],
    [1, 1],
    [-1, -1],
    [1, -1],
  ],
  5: [
    [-1, 1],
    [1, 1],
    [0, 0],
    [-1, -1],
    [1, -1],
  ],
  6: [
    [-1, 1],
    [1, 1],
    [-1, 0],
    [1, 0],
    [-1, -1],
    [1, -1],
  ],
};
function die(g, x, y, s, v, look, turn) {
  const [f, dot] = { me: ['#ffffff', INK], foe: ['#ffc72e', INK], gold: ['#f2632a', '#ffffff'] }[
      look || 'me'
    ],
    h = s / 2,
    r = s * 0.2;
  g.save();
  g.translate(x, -y);
  if (turn) g.rotate(turn);
  const sq = (k, dy) => {
    g.beginPath();
    g.moveTo(-k + r, -k + dy);
    g.arcTo(k, -k + dy, k, k + dy, r);
    g.arcTo(k, k + dy, -k, k + dy, r);
    g.arcTo(-k, k + dy, -k, -k + dy, r);
    g.arcTo(-k, -k + dy, k, -k + dy, r);
    g.closePath();
  };
  g.lineJoin = 'round';
  g.strokeStyle = INK;
  g.lineWidth = Math.min(LINE, s * 0.16);
  sq(h, 0);
  g.fillStyle = v ? mix(f, INK, 0.2) : '#2a343a';
  g.fill();
  if (v) {
    g.save();
    g.clip();
    sq(h, -s * 0.1);
    g.fillStyle = f;
    g.fill();
    g.restore();
    g.fillStyle = dot;
    for (const p of DOTS[v]) {
      g.beginPath();
      g.arc(p[0] * s * 0.26, -p[1] * s * 0.26 - s * 0.03, s * 0.1, 0, PI * 2);
      g.fill();
    }
  }
  sq(h, 0);
  g.stroke();
  g.restore();
}
// Loaded dice are parts of the limb, not stickers. d is { v, t }; t counts up from loading, so a new die snaps in with a bounce.
const loaded = (list) => (list || []).filter((d) => d.t >= 0);
function cube(d, x, y, s, look) {
  die(c, x, y, s * (d.t < 0.2 ? 1.35 - d.t * 1.75 : 1), d.v, look);
}
function at(x, y, turn, draw) {
  c.save();
  c.translate(x, -y);
  c.rotate(turn);
  draw();
  c.restore();
} // turn is clockwise, as in the pose numbers

function rig(o) {
  const zero = {
    fwd: 0,
    jump: 0,
    crouch: 0,
    stride: 0,
    phase: 0,
    twist: 0,
    bend: 0,
    tilt: 0,
    headX: 0,
    armLx: 0,
    foreLx: 0,
    armRx: 0,
    foreRx: 0,
    fist: 0,
    gun: 0,
    shield: 0,
    guardArm: 0,
    life: 1,
    hurt: 0,
    flash: 0,
    squash: 0,
  };
  const rest = Object.assign({}, zero, o.rest),
    m = {
      dice: {},
      big: null,
      p: Object.assign({}, rest),
      rest,
      reach: o.reach,
      broken: false,
      x: 0,
      dir: 1,
      t: 0,
      spots: {},
    };
  // remembers where a joint is in the world, for sparks and shells
  const mark = (n, x, y) => {
    const q = c.getTransform().transformPoint({ x: x || 0, y: -(y || 0) }),
      v = m.view;
    m.spots[n] = { x: (q.x - v.x) / v.s, y: -(q.y - v.y) / v.s };
  };
  m.draw = (ctx, view) => {
    c = ctx;
    m.view = view;
    white = m.p.flash;
    const p = m.p,
      breath = Math.sin(m.t * 2.2) * p.life;
    c.save();
    c.translate(m.x + p.fwd * m.dir, 0);
    c.scale(m.dir, 1);
    const legs = [
      [-1, PI],
      [1, 0],
    ].map(([s, ph]) => {
      const sw = Math.sin(p.phase + ph) * p.stride,
        up = Math.max(0, Math.cos(p.phase + ph)) * p.stride,
        th = -p.crouch * 0.75 - s * o.stance - sw,
        kn = p.crouch * 1.35 + up * 1.2 + 0.1;
      return { th, kn, low: o.l1 * Math.cos(th) + o.l2 * Math.cos(th + kn) };
    });
    const hip = Math.max(legs[0].low, legs[1].low) + o.foot + p.jump,
      sq = 1 + p.squash * 0.12 + breath * 0.008;
    mark('root', 0, 0);
    const leg = (q, x) =>
      at(x, hip, q.th, () => {
        o.thigh();
        at(0, -o.l1, q.kn, () => {
          o.shin();
          at(0, -o.l2, -q.th - q.kn, o.shoe);
        });
      });
    // The far hip recedes along the same axis as the far shoulder.
    // Scale around the socket, keeping the knee and ankle in joint space.
    far = 1;
    c.save();
    c.translate(.23,-hip+.045);
    c.scale(.88,.925);
    c.translate(0,hip);
    leg(legs[1], 0);
    c.restore();
    far = 0;
    c.save();
    c.translate(p.twist * 0.1, -hip);
    c.rotate(p.bend + p.tilt);
    c.scale(1 / Math.sqrt(sq), sq);
    far = 1;
    // Shoulder offset is projected across the chest, not along the arm.
    const shoulder = o.farX - p.twist * .24;
    at(shoulder, o.sy, 0, () => {
      if (o.shieldPose) {
        const [x,y] = o.shieldPose(p);
        o.armL(p,x-shoulder,y-o.sy);
      } else {
        c.scale(.88,.91);
        c.rotate(p.armLx - p.bend*.5 + breath*.02);
        o.armL(p,mark,m);
      }
    });
    far = 0;
    c.restore();
    leg(legs[0], -0.2);
    c.save();
    c.translate(p.twist * 0.1, -hip);
    c.rotate(p.bend + p.tilt);
    c.scale(1 / Math.sqrt(sq), sq);
    o.body(p, m, mark);
    mark('torso', 0.3, 0.9);
    at(o.hx, o.hy + breath * 0.02, p.headX - p.bend * 0.5, () => {
      o.head(p, m);
      mark('head', 0, 0.48);
    });
    if (o.over) o.over(p, m, mark);
    at(o.sx + p.twist * 0.3, o.sy, p.armRx - p.bend * 0.5 - breath * 0.02, () => o.armR(p, m, mark));
    if (o.front) o.front(p, m, mark);
    c.restore();
    c.restore();
    white = 0;
  };
  return m;
}


function pack(g, x, y, sizes) {
  const per = g.length < 3 ? g.length : g.length < 5 ? 2 : 3,
    rows = Math.ceil(g.length / per),
    s = sizes[rows > 1 ? 1 : 0];
  g.forEach((d, i) => {
    const row = Math.floor(i / per),
      n = Math.min(per, g.length - row * per);
    cube(d, x + ((i % per) - (n - 1) / 2) * s, y + ((rows - 1) / 2 - row) * s, s, 'foe');
  });
}
// Armor outlines share a coordinate system with the rig. Each pair is a
// vertex in local joint space, so the bevels rotate with their plates.
const steel = '#515365', joint = '#2c2b3a', ivory = '#f2e5ce', amber = '#ffbc43';
function vertices(coords) {
  const points = [];
  for (let i = 0; i < coords.length; i += 2) points.push([coords[i], coords[i+1]]);
  return points;
}
const plate = (color, ...coords) => part(vertices(coords), color, .016);
const facet = (color, ...coords) => fillIn(vertices(coords), color, .008);
const seam = (color, ...coords) => ink(vertices(coords), .022, color);

function bearing(x,y,r,core) {
  disc(x,y,r,steel,.024);
  disc(x,y,r*.65,INK,0);
  disc(x,y,r*.36,core,0);
  ink([[x-r*.72,y+r*.33],[x-r*.34,y+r*.73],[x+r*.22,y+r*.77]],.018,ivory);
}

function beacon(x,y,r,color) {
  const glow = c.createRadialGradient(x,-y,0,x,-y,r);
  glow.addColorStop(0,color+'af');
  glow.addColorStop(1,color+'00');
  c.fillStyle = glow;
  c.fillRect(x-r,-y-r,2*r,2*r);
}

function magpie() {
  const red = '#ed5225', shadow = '#ad9991', light = '#72faff';
  return rig({
    l1: .96, l2: 1.08, foot: .17, stance: .29,
    sx: -.33, farX: .34, sy: 1.14, hx: .29, hy: 1.59, reach: 3.55,
    rest: { crouch: .32, bend: .11, armLx: -1.23, foreLx: -.61, armRx: .21, foreRx: -1.87 },
    thigh() {
      plate(joint, -.18,.08, .21,0, .21,-.54, .1,-.97, -.12,-.97, -.24,-.46);
      facet(steel, .06,-.07, .2,-.1, .19,-.53, .07,-.78);
      plate(ivory, -.27,.05, .15,.02, .22,-.27, .02,-.51, -.23,-.32);
      seam(shadow, -.21,-.26, .04,-.41, .18,-.25);
      facet(shadow,-.25,.02,-.16,-.01,-.08,-.33,-.21,-.28);
      seam(red,.03,-.09,.12,-.1,.16,-.21);
      seam('#9aaabc',-.12,-.46,-.07,-.83);
    },
    shin() {
      disc(0,0,.145,steel);
      plate(ivory, -.2,-.1, .05,.19, .18,.13, .22,-.07, .08,-.9, .12,-1.08, -.13,-1.08, -.15,-.67);
      facet(shadow, .04,.13, .18,-.04, .05,-.94, -.05,-.92, -.09,-.3);
      seam(INK, -.15,-.37, .02,-.23, .05,.09);
      facet(red, -.18,-.11, -.14,-.08, -.12,-.3, -.16,-.32);
    },
    shoe() {
      plate(steel, -.16,.07, .09,.11, .25,-.01, .49,-.11, .48,-.17, -.21,-.17);
      facet(ivory, .1,.07, .45,-.11, .24,-.09);
    },
    body(p,m,mark) {
      // Swept stabilizer and narrow articulated waist.
      plate(joint, -.2,1.42, -.61,1.16, -1.38,-.42, -1,-.14, -.37,.6);
      facet(red, -.96,.46, -.54,1.25, -.43,1.12);
      plate(steel, -.33,.06, -.17,.81, .31,.8, .19,.24, .34,.05, .04,-.22);
      for (let y=.23; y<.64; y+=.14) seam(INK,-.26,y+.09,.22,y);
      plate(joint, -.43,1.21, -.18,1.5, .39,1.36, .64,1.08, .34,.58, .08,.46, -.34,.69);
      plate(ivory, .04,1.41, .36,1.54, .67,1.1, .45,.76, .15,.88);
      facet(shadow, .18,.89, .62,1.13, .44,.78);
      seam(INK,.15,.9,.62,1.14);
      facet('#fffbea',.06,1.4,.32,1.5,.23,1.21,.15,.95);
      plate(joint,.21,1.33,.44,1.36,.54,1.2,.21,1.06);
      facet(p.life?light:steel,.24,1.28,.44,1.3,.48,1.24,.24,1.18);
      seam(steel,-.14,.77,.02,.69,.25,.78);
      seam(steel,-.15,.66,.02,.58,.21,.68);
      plate(steel, .08,1.36, .23,1.69, .42,1.65, .46,1.39);
      if (!m.broken) {
        plate(ivory, -.98,1.61, -.38,1.56, .02,1.36, .11,.99, -.2,.76, -.58,.93);
        facet(shadow, -.5,.95, -.05,1.36, .08,1, -.21,.79);
        plate(red, -.49,1.54, -.32,1.49, -.28,.82, -.46,.89);
        facet('#fff9db',-.93,1.586,-.52,1.53,-.53,1.43,-.79,1.45);
        facet('#9c3727',-.46,1.22,-.33,1.34,-.31,.87,-.43,.91);
        seam(shadow,-.8,1.41,-.56,1.37,-.53,1.04);
        facet(joint,-.27,1.43,-.05,1.33,.035,1.09,-.23,1.19);
        for(let i=0;i<3;i++) seam(steel,-.23+i*.066,1.36-i*.025,-.2+i*.066,1.24-i*.024);
      }
      plate(joint,-.32,.15,.05,.23,.34,.1,.29,-.09,.01,-.2,-.33,-.05);
      facet(shadow,-.27,.13,.05,.19,.02,.03,-.22,-.005);
      facet(ivory,.06,.18,.31,.09,.25,-.04,.04,.025);
      const a = p.shield;
      at(-.97 + 2.4*a, .09 + Math.sin(a*PI)*.72 + a*.63, .2*(1-a), () => {
        c.transform(.86+.14*a,.10*(1-a),0,1,0,0);
        plate(steel,-.23,-1.11,.29,-.25,.27,.64,.41,.46,.39,-.28,-.1,-1.04);
        plate(ivory, -.27,.58, -.05,.83, .28,.64, .29,-.28, -.24,-1.12);
        facet(shadow, -.2,-.93, .25,-.23, .24,.15, -.17,-.37);
        plate(red, -.28,.57, -.46,.92, .05,.7, -.06,.52);
        seam(INK,-.21,-.91,.19,-.23,.2,.19);
        facet(joint,-.17,-.73,-.18,-.44,.1,-.21);
        facet(red,-.13,-.61,-.13,-.5,-.02,-.38);
        seam('#fff8d9',-.25,.45,-.23,-.93);
        const g = loaded(m.dice.shield);
        g.forEach((d,i) => cube(d,0,.32-i*.46,.43));
        mark('shield',0,.11);
      });
    },
    head(p) {
      plate(red, -.13,.13, -.83,.51, .13,.26, .39,.15);
      plate(steel, -.19,.04, -.62,.18, -.13,.18, .08,.06);
      plate(joint, -.21,.18, .03,.3, .36,.23, .64,.06, .32,-.1, -.13,-.08);
      facet(ivory, -.19,.19, .02,.285, .35,.215, .61,.06, .28,.15);
      plate(ivory, .09,.014, .59,.06, .31,-.12, .14,-.13);
      facet(p.life ? (p.hurt > .3 ? ivory : light) : steel, .02,.19, .39,.105, .24,.045, .02,.06);
      facet('#ffb551',-.71,.46,-.11,.26,-.02,.27);
      bearing(-.105,.084,.087,red);
      seam(shadow,.18,-.04,.3,-.06,.44,-.01);
      if(p.life){
        beacon(.2,.115,.23,light);
        seam('#edffff',.055,.146,.28,.108);
      }
    },
    armL(p,mark,m) {
      plate(ivory,-.28,.07,-.18,.39,.12,.45,.37,.1,.16,-.18);
      bar(0,0,0,-.8,.26,steel);
      at(0,-.8,p.foreLx, () => at(0,p.gun,0, () => {
        plate(joint, -.24,.04, .18,.08, .3,-.12, .28,-.9, .13,-1.07, -.24,-.98, -.32,-.27);
        part(box(-.13,-1.35,.26,.36),steel);
        part(box(-.175,-1.4,.35,.16),red);
        seam(ivory,.22,-.13,.23,-.81,.1,-.97);
        facet(steel,-.2,-.03,-.24,-.31,-.2,-.92,-.12,-.95,-.12,-.16);
        seam(INK,-.13,-1.15,.13,-1.15);
        facet('#ffba75',-.14,-1.27,.14,-1.27,.14,-1.31,-.14,-1.31);
        // End cap faces the opponent, showing the bore on its narrow plane.
        c.save();
        c.translate(0,1.4);
        c.scale(1,.46);
        disc(0,0,.174,steel,.032);
        disc(0,0,.12,INK,0);
        disc(0,0,.062,amber,0);
        c.restore();
        for(let i=0;i<3;i++) seam(steel,-.16,-.27-i*.17,.13,-.35-i*.17);
        loaded(m.dice.cannon).forEach((d,i) => cube(d,0,-.74+i*.45,.43));
        mark('muzzle',0,-1.4);
        mark('cannon',0,-.52);
      }));
    },
    armR(p,m,mark) {
      mark('armR',0,0);
      bar(0,0,0,-.71,.23,joint);
      plate(steel,-.13,-.05,.13,-.14,.16,-.51,-.09,-.63,-.19,-.48);
      bearing(0,0,.155,red);
      seam('#9eafbe',-.09,-.21,-.1,-.48);
      seam(INK,.04,-.2,.06,-.49);
      at(0,-.71,p.foreRx, () => {
        c.scale(1.04,.95);
        bar(0,0,0,-.77-p.fist,.24,steel);
        at(0,-p.fist,0, () => {
          plate(steel,-.18,-1.04,.18,-1.04,.17,-1.29,.04,-1.39,-.2,-1.31);
          seam(INK,-.05,-1.17,-.06,-1.35);
          plate(ivory,-.16,.1,.26,-.04,.31,-.88,.19,-1.13,-.19,-1.1,-.32,-.2);
          facet(shadow,-.16,.06,-.28,-.21,-.17,-1.07,-.1,-.98);
          plate(joint,-.18,-.16,.21,-.2,.23,-.95,-.15,-1);
          facet(red,.14,-.2,.21,-.23,.21,-.77,.13,-.58);
          seam(INK,-.21,-.34,-.16,-.99,.18,-1.04);
          for(let i=0;i<3;i++) seam('#8d96a2',-.095+i*.083,-1.16,-.1+i*.083,-1.29);
          facet('#715e62',-.29,-.22,-.17,-1.08,.18,-1.12,.13,-1.19,-.23,-1.13);
          seam(ivory,.22,-.09,.283,-.85);
          bearing(0,-.025,.084,steel);
          if (m.big) die(c,0,-1.18,m.big.s,m.big.v,'gold');
          else loaded(m.dice.fist).forEach((d,i) => cube(d,0,-.34-i*.45,.43));
          mark('fist',0,-1.34);
        });
      });
    },
  });
}

function anvil() {
  const blue = '#365890', navy = '#26385c', edge = '#7097c6';
  return rig({
    l1: .87, l2: .94, foot: .21, stance: .32,
    sx: -.49, farX: .62, sy: 1.22, hx: .42, hy: 1.57, reach: 3.45,
    rest: { crouch: .27, bend: .035, armLx: -1.06, foreLx: -.7, armRx: .5, foreRx: -1.3 },
    thigh() {
      plate(navy,-.28,.05,.27,.03,.28,-.7,.11,-.96,-.24,-.85);
      plate(blue,-.34,.04,.29,.09,.31,-.52,.18,-.85,-.25,-.69);
      facet(navy,-.31,.01,-.17,-.56,.21,-.79,-.26,-.66);
      seam(edge,-.25,.01,.24,.055);
      plate(navy,-.26,-.06,.02,-.04,.13,-.34,-.18,-.54);
      for(let i=0;i<3;i++) seam(edge,-.18,-.15-i*.1,.01,-.12-i*.1);
      facet(edge,.15,.045,.26,.048,.27,-.44);
    },
    shin() {
      plate(navy,-.29,-.09,-.18,.15,.23,.16,.32,-.07,.23,-.42,.37,-.97,-.36,-.97);
      facet(blue,-.15,-.25,.2,-.14,.16,-.53,.28,-.88,-.18,-.88);
      plate(ivory,-.18,.08,.04,.21,.21,.12,.18,-.16,.02,-.29,-.15,-.18);
      facet('#b6a599',-.14,-.12,.16,.03,.14,-.16,.02,-.26);
      for(let i=0;i<3;i++) seam(INK,-.12,-.51-i*.09,.1,-.49-i*.09);
    },
    shoe() {
      plate(steel,-.37,.07,.27,.1,.55,-.08,.59,-.21,-.39,-.21);
      seam(ivory,.25,.07,.5,-.08,.52,-.15);
    },
    body(p,m,mark) {
      plate(navy,-.46,.18,.48,.19,.55,-.21,-.55,-.24);
      part(box(-.35,.05,.69,.7),steel);
      for(let y=.16;y<.6;y+=.12) seam(INK,-.33,y,.33,y);
      plate(blue,-.92,1.34,-.51,1.82,.35,1.69,.98,1.27,.73,.64,.28,.36,-.38,.39,-.78,.7);
      facet(navy,-.76,.72,-.37,.41,.24,.39,.52,.84,-.81,1.03);
      seam(INK,-.82,1.05,.45,.91);
      facet(edge,-.52,1.79,.33,1.66,.18,1.56,-.31,1.59);
      plate(navy,-.36,1.52,.15,1.48,.04,1.29,-.35,1.31);
      for(let i=0;i<4;i++) seam(edge,-.24+i*.09,1.47,-.28+i*.09,1.35);
      facet('#152340',-.14,.94,-.03,1.21,.11,1.05,.04,.54,-.05,.48);
      seam(edge,-.08,.89,-.04,.62,.06,.51);
      plate(navy,-.32,.18,.32,.18,.23,-.1,-.22,-.1);
      seam(edge,-.24,.105,.24,.105);
      facet(blue,.12,.16,.32,.18,.23,-.1,.12,-.09);
      seam(INK,.12,.16,.12,-.09);
      for(let i=0;i<3;i++) seam(INK,-.56+i*.06,.87-i*.1,-.18,.84-i*.1);
      plate(navy,.19,1.35,.98,1.25,.77,.66,.35,.36,.11,.43,-.03,1);
      // The front plate is oblique. Project the bezel, fasteners and lamp
      // together so all three share the same elliptical cross section.
      c.save();
      c.translate(.51,-.91);
      c.transform(.74,-.085,0,1,0,0);
      c.translate(-.54,.91);
      disc(.54,.91,.28,INK);
      disc(.54,.91,.235,navy,0);
      disc(.54,.91,.206,steel,0);
      for(let i=0;i<8;i++) {
        const a=i*PI/4;
        disc(.54+.258*Math.cos(a),.91+.258*Math.sin(a),.022,edge,0);
      }
      disc(.54,.91,.172,p.life ? amber : joint,0);
      disc(.56,.92,.105,p.life ? '#fff1b0' : steel,0);
      if(p.life) beacon(.54,.91,.36,amber);
      c.restore();
      facet(edge,.22,1.3,.82,1.24,.37,1.19,.16,1.12);
      seam(edge,.23,.65,.36,.5,.62,.62);
      seam(ivory,.21,1.36,.98,1.26,.77,.68);
      if (loaded(m.dice.gun).length || p.gun) {
        at(-.48-p.gun,1.98,0, () => {
          part(box(-.4,-.2,1.64,.43),steel);
          part(box(1.09,-.255,.25,.53),amber);
          part(box(-.5,-.32,1.14,.68),navy);
          pack(loaded(m.dice.gun),.05,.02,[.49,.35]);
          mark('muzzle',1.34,.01);
        });
      }
    },
    head(p) {
      plate(amber,.04,.35,.27,.77,.16,.29);
      plate(navy,-.29,.08,-.18,.36,.13,.41,.34,.18,.32,-.07,.09,-.14,-.26,-.08);
      facet(blue,-.17,.34,.12,.39,.32,.18,-.17,.12);
      seam(ivory,-.14,.36,.13,.4,.32,.18);
      facet(navy,.19,.3,.33,.18,.32,-.054,.18,-.105);
      plate(INK,-.15,.14,.37,.19,.31,.02,-.04,-.01);
      facet(p.life ? '#ff5335' : steel,.013,.118,.34,.165,.31,.065,.08,.04);
      facet(joint,.21,.013,.31,.028,.29,-.057,.19,-.09);
      bearing(-.174,.15,.09,edge);
      seam(edge,-.19,-.035,.065,-.087,.26,-.036);
      if(p.life){
        beacon(.22,.105,.19,'#ff4224');
        seam('#ffd2a1',.14,.103,.3,.127);
      }
    },
    shieldPose(p) {
      const g = p.guardArm;
      return [1.32+.34*g,.13+.54*g,-.095+.07*g];
    },
    armL(_,x,y) {
      // Solve the elbow behind the shield from two equal rigid links.
      const length = Math.hypot(x,y);
      const offset = Math.sqrt(Math.max(0,.79**2-length**2/4))/length;
      const ex = x/2 + y*offset, ey = y/2 - x*offset;
      bar(0,0,ex,ey,.32,joint);
      bar(ex,ey,x,y,.31,steel);
      bearing(ex,ey,.2,edge);
      plate(blue,-.21,.36,.12,.41,.45,.19,.46,-.1,.1,-.32,-.23,-.19);
      seam(edge,.1,.37,.41,.16,.42,-.08);
    },
    armR(p,m,mark) {
      mark('armR',0,0);
      bar(0,0,0,-.83,.35,steel);
      at(0,-.83,p.foreRx, () => {
        bar(0,0,0,-.9-p.fist,.34,steel);
        at(0,-p.fist,0, () => {
          part(box(-.31,-1.59,.62,.56),steel,.11);
          for(let i=0;i<3;i++) seam(INK,-.1,-1.24-i*.13,.29,-1.24-i*.13);
          seam(ivory,-.29,-1.23,-.29,-1.49,-.18,-1.57,.22,-1.57);
          plate(blue,-.26,.06,.29,.03,.42,-.3,.41,-1.04,.31,-1.17,-.33,-1.17,-.42,-.85,-.38,-.24);
          part(box(-.36,-1.19,.73,.14),ivory);
          part(box(-.255,-1,.51,.9),navy);
          seam(edge,-.32,-.18,-.36,-.77,-.29,-1.03);
          seam(INK,.31,-.26,.31,-.9);
          bearing(0,-.01,.114,amber);
          const dice = loaded(m.dice.arm);
          if (dice.length <= 2) {
            dice.forEach((d,i) => cube(d,0,-.45-i*.44,.415,'foe'));
          } else {
            pack(dice,0,-.61,[.44,.32]);
          }
          mark('fist',0,-1.58);
        });
      });
      if (!m.broken) at(0,0,-p.armRx, () => {
        plate(blue,-.37,.32,-.06,.53,.36,.28,.22,-.25,-.18,-.36,-.4,-.01);
        plate(ivory,-.39,.03,-.18,-.21,.25,-.17,.19,-.36,-.2,-.42,-.41,-.09);
        seam(ivory,-.35,.32,-.06,.5,.29,.3);
        facet(edge,-.33,.29,-.06,.48,.28,.27,-.07,.34);
        facet(navy,-.36,.23,-.13,.08,.29,.14,.22,-.15,-.18,-.19,-.36,.01);
        seam(INK,-.35,.15,-.12,.01,.27,.08);
        for(let i=0;i<3;i++) seam(ivory,-.13+i*.09,.24,-.09+i*.09,.14);
      });
    },
    front(p,m,mark) {
      at(...this.shieldPose(p), () => {
        c.transform(.84+.08*p.guardArm,-.095,0,.96,0,0);
        plate(joint,-.6,.81,-.36,1.14,-.09,1.23,.02,-1.27,-.32,-1.15,-.56,-.81);
        facet(steel,-.55,.78,-.35,1.08,-.34,.44,-.54,.28);
        seam(steel,-.54,-.5,-.37,-.61);
        plate(steel,-.4,.97,-.22,1.22,.22,1.22,.39,1,.39,-.8,.16,-1.28,-.17,-1.28,-.4,-.91);
        plate(ivory,-.29,1.03,-.14,1.23,.26,1.23,.43,.96,.43,-.87,.21,-1.28,-.09,-1.28,-.29,-.89);
        plate(blue,-.19,.94,-.09,1.1,.2,1.1,.31,.92,.31,-.82,.14,-1.15,0,-1.15,-.19,-.82);
        facet(navy,-.17,-.81,-.17,.16,.28,.49,.27,-.81,.12,-1.11,.01,-1.11);
        facet(edge,-.15,.9,-.063,1.06,.16,1.06,.24,.93,.01,.98);
        seam(INK,-.16,.53,.06,.37,.28,.55);
        seam(edge,-.15,-.41,.06,-.56,.27,-.39);
        for(let i=0;i<3;i++) seam(INK,-.096,-.6-i*.085,.19,-.6-i*.085);
        seam('#fff7d8',.29,1.08,.397,.93,.397,-.76);
        facet(amber,.002,-.85,.112,-.85,.055,-1.035);
        const wall = loaded(m.dice.wall);
        wall.forEach((d,i)=>cube(d,.055,((wall.length-1)/2-i)*.45,.42,'foe'));
        mark('shield',.055,0);
      });
    },
  });
}
return { magpie, anvil, die, mix, INK };
})();

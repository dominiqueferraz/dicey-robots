const Robots = (() => {
// Articulated units, seen from the side and facing right.
// Units: one robot is about 4.2 tall. x is forward, y is up.
const PI = Math.PI,
  INK = '#101d20',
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
  // Hard ink separations keep the lit plane readable at combat scale.
  const rim = Math.min(.16,.034/(hi-lo));
  paint.addColorStop(0,mix(base,'#ffe3b5',.62));
  paint.addColorStop(rim,mix(base,'#ffe3b5',.62));
  paint.addColorStop(rim,base);
  paint.addColorStop(.69,base);
  paint.addColorStop(.69,mix(base,INK,.24));
  paint.addColorStop(1,mix(base,INK,.24));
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
// Keep a two-socket mount aligned with the tray, even with the first
// socket empty. Enemy charges follow their firing order.
function seated(list,index) {
  if(!list)return;
  return list.find((d,i)=>(d.seat ?? i)===index);
}

// Seated faces share the joint transform and stay inside the socket lip
// while loading. Projectiles and combo effects keep their free-standing form.
function socket(d,x,y,size,style,enemy=false) {
  const round=style==='rotor', organic=style==='seed';
  const cut=organic ? .27 : style==='claw' ? .18 : .09;
  const live=d && d.t>=0;
  const rim=organic?'#bc6842':round?'#78c6b0':style==='claw'?'#cd7543':'#86a5a4';
  at(x,y,0,()=>{
    c.scale(size,size);
    function outline(r) {
      if(round) {
        c.beginPath();
        c.arc(0,0,r,0,2*PI);
      } else {
        const k=r*(1-cut*2);
        path([[-k,r],[k,r],[r,k],[r,-k],[k,-r],[-k,-r],[-r,-k],[-r,k]],organic ? .13 : .04);
      }
    }
    function layer(r,color) {
      outline(r);
      c.fillStyle=color;
      c.fill();
    }
    layer(.5,INK);
    layer(.452,tone(live?rim:steel));
    layer(.404,INK);
    if(!live) {
      layer(.346,tone(joint));
      if(round) {
        disc(0,0,.215,INK,0);
        disc(0,0,.115,steel,0);
        ink([[-.214,.189],[0,.265],[.205,.192]],.049,'#699a90');
      } else {
        for(const y of [-.11,.11]) {
          ink([[-.21,y-.045],[.21,y+.045]],.085,INK);
          ink([[-.17,y+.02],[.17,y+.09]],.026,steel);
        }
      }
      return;
    }
    // A bright edge and a shaded sill recess the pip surface into the bezel.
    const face=enemy?'#ffc751':round?'#d4f7e7':'#fff1cf';
    const r=.378*Math.min(1,.62+3*d.t);
    layer(r,face);
    c.save();
    c.clip();
    const v=c.getTransform();
    c.rotate(Math.atan2(-v.b,v.d));
    c.fillStyle=enemy?'#ffe79a':'#ffffff';
    c.fillRect(-.5,-.4,1,.11);
    c.fillStyle=enemy?'#d98439':round?'#86b7aa':'#c5af91';
    c.fillRect(-.5,.289,1,.12);
    c.restore();
    const pitch=round ? .49 : .514;
    for(const [dx,dy] of DOTS[d.v]) {
      disc(dx*r*pitch,dy*r*pitch,r*(d.v===1 ? .355 : .214),INK,0);
    }
  });
}

// The strike volume can grow each cycle. Fit additional rows into the
// same piece of armor rather than widening it beyond its joints.
function magazine(list,x,y,w,h,style,maxSize) {
  if(!list.length)return;
  let cols=1, size=0;
  for(let n=1;n<=list.length;n++) {
    const fit=Math.min(w/n,h/Math.ceil(list.length/n),maxSize);
    if(fit>size) {size=fit;cols=n;}
  }
  const rows=Math.ceil(list.length/cols);
  list.forEach((d,i)=>{
    const row=Math.floor(i/cols), count=Math.min(cols,list.length-row*cols);
    socket(d,x+(i%cols-(count-1)/2)*size,y+((rows-1)/2-row)*size,size,style,true);
  });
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
    if(m.scale)c.scale(m.scale,m.scale);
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
    // Project each sole onto the deck, fading the contact
    // shadow as the leg lifts. The far foot sits one tread farther back.
    const ground = hip - p.jump;
    const stride = Math.min(1, Math.abs(p.stride)*2);
    function footprint(x,y,rx,ry,alpha) {
      c.beginPath();
      c.ellipse(x,y,rx,ry,0,0,2*PI);
      c.fillStyle = 'rgba(11,23,24,'+alpha+')';
      c.fill();
    }
    footprint(.1,-.065,1.21,.155,.38/(1+p.jump));
    for(const [i,q] of legs.entries()) {
      const length = q.low + o.foot;
      q.lift = (ground-length)*stride;
      q.stretch = (ground-q.lift-(i ? .13 : 0))/length;
      const toe = -o.l1*Math.sin(q.th)-o.l2*Math.sin(q.th+q.kn);
      const x = i ? .23+.88*toe : -.2+toe;
      footprint(x+.1,i ? -.13 : 0,.52,.069,.78/(1+6*(q.lift+p.jump)));
    }
    const leg = (q, x) => {
      c.save();
      c.translate(x,-hip);
      c.scale(1,q.stretch);
      at(0, 0, q.th, () => {
        o.thigh();
        at(0, -o.l1, q.kn, () => {
          o.shin();
          at(0, -o.l2, -q.th - q.kn, () => {
            mark(far ? 'farSole' : 'nearSole', 0, -o.foot);
            o.shoe();
          });
        });
      });
      c.restore();
    };
    // The far hip recedes along the same axis as the far shoulder.
    far = 1;
    c.save();
    c.translate(.23,0);
    c.scale(.88,1);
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
    if(m.kit==='plate'){
      plate(steel,-.31,.18,.02,.23,.32,.18,.25,-.055,.04,-.14,-.26,-.045);
      seam(ivory,-.22,.135,.01,.17,.23,.125);
      bearing(0,.05,.097,amber);
    }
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


// Armor outlines share a coordinate system with the rig. Each pair is a
// vertex in local joint space, so the bevels rotate with their plates.
const steel = '#48595a', joint = '#243336', ivory = '#f4d6a5', amber = '#ffbc43';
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

// Replacement equipment shares the original joint and die coordinates.
// Draw the collar in local arm space so it follows punch extension and recoil.
function drillTip(m,y) {
  if (m.kit!=='drill') return;
  at(0,y,0,()=>{
    plate(steel,-.22,.015,.22,.015,0,-.44);
    facet(ivory,-.14,-.02,0,-.39,.015,-.06);
    for(let i=0;i<3;i++) {
      const r=.22-i*.052,h=-.11*i;
      plate(steel,-r,h-.025,r,h+.045,r-.035,h-.063,-r+.035,h-.11);
      seam(ivory,-r+.025,h-.04,r-.025,h+.026);
    }
    part(box(-.255,.01,.51,.14),joint,.03);
    seam(amber,-.2,.073,.2,.073);
  });
}
function barrelSleeve(m,x,y,rotation) {
  if (m.kit!=='light') return;
  at(x,y,rotation,()=>{
    plate(ivory,-.24,.05,-.18,.36,.18,.36,.24,.05,.18,-.03,-.18,-.03);
    part(box(-.16,.055,.32,.19),joint,.02);
    for(let i=0;i<2;i++)seam('#ffb657',-.1,.1+i*.075,.1,.1+i*.075);
  });
}
function magpie() {
  const red = '#b35431', shadow = '#b28c69', light = '#ffb657';
  function channel(dice,x,y) {
    at(x,y,0,()=>{
      plate(joint,-.26,.36,-.14,.51,.2,.48,.255,.32,.255,-.39,.12,-.51,-.22,-.48,-.26,-.31);
      facet(red,-.29,.34,-.23,.43,-.23,-.4,-.31,-.23);
      seam('#f6c38a',.24,.31,.24,-.32,.12,-.46);
      for(let i=0;i<2;i++)socket(seated(dice,i),0,.226-i*.452,.446,'claw');
    });
  }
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
      // Calf housing locks into the ankle fork beneath the white greave.
      plate(joint,-.15,-.52,-.08,-.95,-.15,-1.09,-.24,-.72);
      bar(-.155,-.46,-.16,-.85,.065,steel);
      disc(0,0,.145,steel);
      plate(ivory, -.2,-.1, .05,.19, .18,.13, .22,-.07, .08,-.9, .12,-1.08, -.13,-1.08, -.15,-.67);
      facet(shadow, .04,.13, .18,-.04, .05,-.94, -.05,-.92, -.09,-.3);
      seam(INK, -.15,-.37, .02,-.23, .05,.09);
      plate(red,-.2,-.11,.015,.145,.145,.07,-.02,-.29,-.145,-.43);
      facet('#ff9a52',-.15,-.12,.02,.1,.09,.06,-.09,-.17);
      bearing(-.06,-.08,.104,joint);
      seam(shadow,-.12,-.75,.08,-.84);
    },
    shoe() {
      plate(joint,-.24,-.17,-.2,.04,.13,.11,.51,-.08,.52,-.17);
      plate(ivory,-.12,.02,.08,.15,.34,.04,.48,-.08,.13,-.06);
      plate(red,-.28,-.12,-.23,.13,-.12,.18,-.075,-.095);
      seam(steel,.19,-.12,.45,-.12);
      bearing(-.01,.03,.105,red);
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
      // A travelling hinge ties the feather-shaped guard to the spine.
      const a = p.shield;
      const hingeX=-1.04+2.47*a, hingeY=.09+Math.sin(a*PI)*.72+a*.63;
      bar(-.43,1.06,hingeX,hingeY+.32,.19,joint);
      bar(-.42,.92,hingeX,hingeY+.17,.085,steel);
      bearing(-.43,1.06,.138,red);
      at(hingeX,hingeY, .2*(1-a), () => {
        c.transform(.86+.14*a,.10*(1-a),0,1,0,0);
        // The feather's central spar doubles as the shield receiver.
        plate(steel,-.38,.62,.11,.88,.43,.55,.37,-.38,-.29,-1.36,-.17,-.6);
        plate(ivory,-.38,.63,.01,.82,.32,.55,.28,-.4,-.34,-1.3,-.27,-.43);
        facet(shadow,-.28,-1.14,.21,-.46,-.14,-.35);
        plate(red,-.35,.48,-.56,.99,.13,.71,.21,.43);
        seam(light,-.45,.87,-.1,.67);
        bearing(.02,.555,.114,steel);
        channel(m.dice.shield,-.015,-.035);
        plate(red,-.29,-.45,.24,-.48,-.26,-.85,-.19,-.61);
        seam(INK,-.26,-1.02,.19,-.57);
        if(m.kit==='armour'){
          plate(steel,.24,.55,.44,.34,.4,-.42,-.27,-1.36,.28,-.34);
          seam(light,.34,.24,.33,-.32);
        }
        mark('shield',0,.11);
      });
    },
    head(p) {
      // Split ceramic crest and the swept counterweight from the cover.
      bar(-.15,-.22,.02,.25,.12,joint);
      bar(.13,-.2,-.08,.19,.065,steel);
      plate(joint,-.65,.22,.16,.38,.38,.27,.36,-.35,-.08,-.08);
      plate(red,-.76,.26,-.04,.4,-.16,.19,-.52,.15);
      facet('#e18b58',-.66,.26,-.08,.38,-.15,.32);
      seam(INK,-.38,.18,-.21,.31);
      plate(ivory,.26,.38,.43,.29,.4,-.32,.32,.05);
      plate(ivory,-.32,.23,-.12,.32,.16,.59,.18,.06,.36,-.38,-.22,-.01);
      facet(shadow,-.22,-.01,-.28,.14,.12,-.13,.32,-.34);
      plate(joint,-.2,.22,.105,.27,.1,-.05,-.075,-.01);
      for(const [x,y] of [[-.122,.176],[.057,.194],[-.021,.11],[-.055,.04],[.054,.023]]){
        disc(x,y,.026,ivory,0);
      }
      const lens=p.life ? light : steel;
      bar(.224,.26,.226,.082,.043,lens);
      bar(.303,.106,.31,-.086,.043,lens);
      if(p.life) beacon(.25,.1,.16,light);
    },
    armL(p,mark,m) {
      plate(ivory,-.28,.07,-.18,.39,.12,.45,.37,.1,.16,-.18);
      bar(0,0,0,-.8,.26,steel);
      plate(red,-.17,-.18,.15,-.26,.17,-.54,-.11,-.66);
      bearing(0,-.8,.18,red);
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
        plate(ivory,-.35,-.04,-.22,.13,.24,.11,.36,-.12,.28,-.92,.16,-1.08,-.26,-.99);
        channel(m.dice.cannon,0,-.51);
        plate(red,-.32,-.1,-.27,.09,.21,.12,.29,-.05,.12,-.01,-.17,-.02);
        barrelSleeve(m,0,-1.34,0);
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
          plate(red,-.36,-.19,-.18,-.07,-.16,-1.04,-.31,-.89);
          channel(m.dice.fist,0,-.585);
          for(let i=0;i<3;i++) seam('#8d96a2',-.095+i*.083,-1.16,-.1+i*.083,-1.29);
          facet('#715e62',-.29,-.22,-.17,-1.08,.18,-1.12,.13,-1.19,-.23,-1.13);
          seam(ivory,.22,-.09,.283,-.85);
          plate(red,.22,-.87,.31,-.94,.28,-1.38,.1,-1.48,.17,-1.31,.14,-1.05);
          plate(ivory,-.21,-.99,-.14,-1.13,-.14,-1.29,-.06,-1.46,-.24,-1.34,-.29,-1.08);
          bearing(0,-.025,.118,steel);
          drillTip(m,-1.35);
          if (m.big) die(c,0,-1.18,m.big.s,m.big.v,'gold');
          mark('fist',0,-1.34);
        });
      });
    },
  });
}

// Spark's circular capacitor, turbine joints and segmented gold fairings
// share the same cross section from the helmet down to the ankle drives.
function spark() {
  const gold = '#e3a03c', goldShade = '#a6592b', trim = '#fee0a5',
    carbon = '#243537', violet = '#61716b', arc = '#92dbbf';
  function turbine(x,y,r,lit) {
    disc(x,y,r,carbon);
    disc(x,y,r*.78,violet,0);
    disc(x,y,r*.61,INK,0);
    disc(x,y,r*.42,lit?arc:steel,0);
    disc(x,y,r*.22,lit?'#eaffff':carbon,0);
    ink([[x-r*.76,y+r*.2],[x-r*.48,y+r*.6],[x,y+r*.77]],.018,trim);
  }
  function coil(dice) {
    // Twin windings run under the glove and the induction barrel.
    part(box(-.278,-1.13,.556,.995),carbon,.155);
    for(let side of [-1,1]) {
      seam(arc,side*.274,-.34,side*.3,-.59,side*.269,-.88);
      facet(goldShade,side*.25,-.49,side*.34,-.63,side*.25,-.72);
    }
    for(let i=0;i<2;i++)socket(seated(dice,i),0,-.38-i*.48,.484,'rotor');
  }
  return rig({
    l1:.83,l2:1.04,foot:.19,stance:.48,
    sx:-.25,farX:.34,sy:.91,hx:.33,hy:1.38,reach:3.28,
    rest:{crouch:.56,bend:.18,armLx:-1.06,foreLx:-.88,armRx:.78,foreRx:-1.94},
    thigh() {
      bar(0,0,0,-.83,.26,carbon);
      part([[-.18,.04],[.17,.12],[.26,-.24],[.12,-.65],[-.14,-.62],[-.25,-.21]],gold,.1);
      facet(goldShade,-.22,-.21,-.07,-.38,.12,-.58,-.13,-.6);
      seam(trim,.14,.04,.21,-.22,.13,-.42);
      turbine(0,-.08,.15,true);
      seam(INK,-.15,-.34,.08,-.46,.18,-.4);
    },
    shin() {
      bar(0,0,0,-1.04,.2,steel);
      bar(-.1,-.18,-.19,-.86,.075,violet);
      part([[-.16,.02],[.13,.16],[.26,-.07],[.09,-.72],[-.1,-.58],[-.24,-.27]],carbon,.08);
      plate(gold,-.21,-.21,-.34,-.04,-.04,-.11,.24,-.04,.17,-.39,.01,-.62,-.12,-.4);
      facet(goldShade,-.19,-.23,.03,-.34,.15,-.29,.01,-.57);
      seam(trim,.05,-.16,.2,-.1,.16,-.26);
      turbine(0,0,.135,true);
      plate(carbon,-.22,-.74,.12,-.64,.18,-1.03,-.19,-1.11,-.29,-.93);
      seam(arc,-.18,-.83,.06,-.77);
    },
    shoe() {
      plate(carbon,-.26,-.19,-.23,.08,.05,.12,.55,-.075,.58,-.19);
      plate(gold,.01,.07,.18,.07,.51,-.05,.48,-.12,.16,-.09);
      seam(arc,.12,-.145,.43,-.16);
      turbine(-.065,.015,.126,true);
    },
    body(p,m,mark) {
      const charge=p.life?arc:steel;
      // The capacitor rides a two-link boom. Its inner hub holds the
      // shield dice even while the unit folds it forward to block.
      const a=p.shield, x=-1.1+2.45*a, y=.83+.52*Math.sin(PI*a);
      const ex=(x-.31)/2, ey=.39-.19*Math.sin(PI*a);
      bar(-.31,.9,ex,ey,.18,steel);
      bar(ex,ey,x,y,.14,carbon);
      turbine(ex,ey,.115,p.life);
      at(x,y,0,()=>{
        disc(0,0,.73,carbon);
        if(m.kit==='armour')disc(0,0,.845,steel);
        disc(0,0,.64,charge,0);
        disc(0,0,.58,INK,0);
        for(let i=0;i<6;i++)at(0,0,i*PI/3,()=>{
          part([[-.29,.66],[-.16,.81],[.22,.78],[.34,.61],[.23,.55],[-.21,.58]],gold,.055);
          facet(trim,-.22,.68,-.14,.765,.16,.74,.04,.7);
          facet(goldShade,-.16,.6,.24,.64,.21,.57);
        });
        // Two opposing cells rotate around the capacitor bearing.
        at(0,0,-.16+a*.55,()=>{
          part(box(-.286,-.574,.572,1.148),violet,.22);
          for(let i=0;i<2;i++)socket(seated(m.dice.shield,i),0,.299-i*.598,.51,'rotor');
          turbine(0,0,.082,p.life);
        });
        mark('shield',0,0);
      });
      part([[-.42,.14],[-.29,.86],[.31,1.03],[.29,.23],[.12,-.2],[-.26,-.17]],carbon,.125);
      for(let j=0;j<3;j++)seam(violet,-.24,.22+j*.11,.14,.16+j*.11,.27,.26+j*.11);
      plate(gold,-.41,.18,-.18,.245,.19,.2,.38,.08,.16,-.11,-.18,-.15);
      facet(goldShade,-.36,.12,.27,.085,.14,-.08,-.18,-.13);
      bar(.12,1.04,.34,1.48,.35,steel);
      part([[-.5,1.02],[-.18,1.35],[.41,1.26],[.74,.96],[.51,.56],[.19,.37],[-.29,.49]],carbon,.18);
      part([[-.29,1.23],[.25,1.33],[.71,1.09],[.69,.74],[.26,.48],[.03,.68]],gold,.12);
      facet(goldShade,.13,.75,.67,.91,.65,.75,.26,.53);
      seam(trim,.12,1.26,.37,1.22,.63,1.08);
      plate(carbon,.16,1.12,.63,1,.57,.86,.28,.81);
      seam(charge,.29,1.02,.53,.96,.38,.91);
    },
    head(p) {
      // A single recessed optic under a continuous helmet rim.
      part([[-.52,.1],[-.39,.46],[-.1,.63],[.32,.59],[.58,.39],[.54,.015],[.17,-.17],[-.28,-.12]],carbon,.18);
      part([[-.57,.12],[-.42,.51],[-.19,.7],[.23,.66],[.54,.46],[.65,.29],[.05,.37],[-.17,.16]],gold,.14);
      facet(trim,-.42,.46,-.16,.63,.2,.61,.36,.5,-.09,.55);
      facet(goldShade,-.5,.18,-.06,.34,.39,.36,-.04,.41,-.47,.33);
      part([[.02,.26],[.57,.24],[.48,-.01],[.21,-.095],[-.05,.03]],INK,.1);
      at(.33,.115,0,()=>{
        c.scale(.74,1);
        disc(0,0,.14,p.life?arc:steel,0);
        disc(0,0,.081,carbon,0);
        disc(.024,.02,.05,ivory,0);
        if(p.life)beacon(0,0,.31,arc);
      });
      turbine(-.254,.12,.217,p.life);
      seam(gold,-.01,-.07,.17,-.125,.33,-.09);
    },
    armL(p,mark,m) {
      bar(0,0,0,-.71,.32,carbon);
      plate(gold,-.17,.03,.15,.05,.2,-.36,.11,-.69,-.13,-.65,-.22,-.23);
      seam(arc,-.08,-.29,-.035,-.56);
      turbine(0,0,.25,p.life);
      at(0,-.71,p.foreLx,()=>{
        bar(0,0,0,-.95,.26,violet);
        at(0,p.gun,0,()=>{
          part([[-.3,.09],[.24,.11],[.38,-.31],[.32,-1.1],[.12,-1.27],[-.34,-1.12],[-.38,-.3]],gold,.1);
          coil(m.dice.cannon);
          part(box(-.258,-1.39,.516,.27),carbon,.055);
          for(let i=0;i<3;i++)part(box(-.233,-1.19-.075*i,.466,.042),arc,.01);
          barrelSleeve(m,0,-1.47,0);
          mark('muzzle',0,-1.4);mark('cannon',0,-.63);
        });
        turbine(0,0,.16,p.life);
      });
    },
    armR(p,m,mark) {
      mark('armR',0,0);
      bar(0,0,0,-.72,.26,carbon);
      plate(violet,-.17,-.17,.13,-.2,.14,-.49,-.1,-.59);
      at(0,-.72,p.foreRx,()=>{
        bar(0,0,0,-.83-p.fist,.23,steel);
        at(0,-p.fist,0,()=>{
          part([[-.3,.06],[.28,.12],[.39,-.42],[.25,-1.03],[-.27,-1.07],[-.4,-.48]],gold,.15);
          facet(goldShade,-.36,-.42,-.2,-.25,-.21,-.93,-.27,-.99);
          seam(trim,.26,-.11,.33,-.42,.25,-.78);
          coil(m.dice.fist);
          part(box(-.29,-1.33,.58,.24),carbon,.07);
          for(let j=0;j<3;j++)part(box(-.24+j*.16,-1.4,.15,.24),violet,.04);
          seam(arc,-.24,-1.14,.24,-1.14);
          drillTip(m,-1.4);
          if(m.big)die(c,0,-1.26,m.big.s,m.big.v,'gold');
          mark('fist',0,-1.4);
        });
        turbine(0,0,.15,p.life);
      });
      if(!m.broken)disc(0,0,.36,gold);
      turbine(0,0,.269,p.life);
    },
  });
}

function anvil(player=false) {
  const blue = '#406773', navy = '#253f4a', edge = '#849da0';
  function cassette(dice,x,y,across=false) {
    at(x,y,across?-PI/2:0,()=>{
      part(box(-.284,-.534,.568,1.068),navy,.085);
      for(const side of [-1,1]){
        seam(edge,.251*side,.42,.251*side,-.42);
        facet(ivory,-.192,.49*side,.191,.49*side,.139,.438*side,-.139,.438*side);
      }
      for(let i=0;i<2;i++)socket(seated(dice,i),0,.223-i*.446,.44,'steel',!player);
    });
  }
  return rig({
    l1: .83, l2: .94, foot: .23, stance: .39,
    sx: -.49, farX: .62, sy: 1.22, hx: .42, hy: 1.57, reach: 3.45,
    rest: { crouch: .38, bend: .035, armLx: -1.06, foreLx: -.7, armRx: .46, foreRx: -1.49 },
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
      bar(-.29,-.12,-.33,-.8,.146,steel);
      plate(blue,-.31,.02,-.48,-.19,-.45,-.82,-.28,-.91,-.15,-.62);
      seam(edge,-.42,-.24,-.41,-.73);
      plate(navy,-.29,-.09,-.18,.15,.23,.16,.32,-.07,.23,-.42,.37,-.97,-.36,-.97);
      facet(blue,-.15,-.25,.2,-.14,.16,-.53,.28,-.88,-.18,-.88);
      plate(ivory,-.18,.08,.04,.21,.21,.12,.18,-.16,.02,-.29,-.15,-.18);
      facet('#b6a599',-.14,-.12,.16,.03,.14,-.16,.02,-.26);
      for(let i=0;i<3;i++) seam(INK,-.12,-.51-i*.09,.1,-.49-i*.09);
    },
    shoe() {
      plate(steel,-.37,.07,.27,.1,.55,-.08,.59,-.21,-.39,-.21);
      part(box(-.43,-.23,1.04,.115),joint,.035);
      for(let i=0;i<5;i++)seam(steel,-.35+i*.2,-.15,-.31+i*.2,-.215);
      plate(blue,-.35,-.105,-.3,.13,.08,.19,.48,.03,.55,-.12);
      seam(edge,.15,.12,.46,.005);
      bearing(-.11,.025,.13,amber);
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
      // A trunnion rises from the rear of the cuirass. Only the barrel
      // recoils, leaving the feed block seated above the shoulder.
      const rounds=m.dice[player?'cannon':'gun'] || [];
      plate(navy,-1.03,.97,-1.07,1.89,-.73,2.14,-.21,1.87,-.12,1.44,-.43,1.03);
      plate(blue,-1.08,1.27,-1.03,1.83,-.81,2.02,-.33,1.67,-.57,1.34);
      seam(edge,-1,1.45,-.96,1.79,-.83,1.89);
      bearing(-.72,1.66,.205,amber);
      at(-.65,2.16,-.20,()=>{
        at(-p.gun,0,0,()=>{
          plate(steel,.11,.17,1.08,.17,1.19,.11,1.19,-.13,.08,-.16);
          facet(joint,.42,-.055,1.11,-.055,1.11,-.14,.46,-.14);
          for(let i=0;i<3;i++)part(box(.5+i*.125,-.18,.072,.375),navy,.018);
          plate(blue,.92,.21,1.26,.21,1.38,.126,1.38,-.15,1.26,-.22,.92,-.22);
          seam(edge,.97,.15,1.23,.15,1.32,.085);
          part(box(1.06,-.21,.095,.41),amber,.015);
          part(box(1.30,-.125,.13,.245),joint,.025);
          part(box(1.38,-.073,.045,.149),amber,.01);
          barrelSleeve(m,1.13,0,-PI/2);
          mark('muzzle',1.43,0);
        });
        plate(navy,-.73,.21,-.57,.38,.31,.38,.52,.18,.52,-.18,.28,-.37,-.58,-.37,-.73,-.21);
        plate(blue,-.69,.22,-.55,.34,.32,.34,.42,.2,-.58,.2);
        facet(amber,-.706,.2,-.62,.26,-.62,-.26,-.706,-.16);
        if(rounds.length>2) {
          part(box(-.665,-.416,1.05,.832),navy,.11);
          magazine(rounds,-.14,0,.98,.774,'steel',.44);
        } else cassette(rounds,-.12,0,true);
        mark('cannon',0,0);
      });
    },
    head(p) {
      plate(navy,-.34,-.08,-.35,.24,-.16,.43,.27,.39,.46,.16,.33,-.09);
      facet(edge,-.27,.27,-.14,.4,.24,.35,.32,.26);
      plate(amber,-.18,.29,-.13,.404,.09,.39,.12,.27);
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
      const g = player ? p.shield : p.guardArm;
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
          const dice=m.dice[player?'fist':'arm'] || [];
          drillTip(m,-1.55);
          if(m.big) die(c,0,-1.27,m.big.s,m.big.v,'gold');
          else if (dice.length>2) {
            part(box(-.4,-1.084,.8,.985),navy,.09);
            magazine(dice,0,-.596,.756,.92,'steel',.42);
          } else cassette(dice,0,-.574);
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
        plate(navy,-.29,.49,.055,.75,.39,.51,.39,-.5,.055,-.77,-.29,-.5);
        for(const side of [-1,1]){
          seam(edge,-.236,.48*side,.055,.65*side,.32,.48*side);
          bearing(.055,.814*side,.109,amber);
        }
        if(m.kit==='armour'){
          for(let i=0;i<4;i++)part(box(.21,.48-i*.38,.19,.34),steel,.035);
          seam('#ffb657',.32,.78,.32,-.61);
        }
        cassette(m.dice[player?'shield':'wall'] || [],.055,0);
        mark('shield',.055,0);
      });
    },
  });
}
// Invaders use the same pose channels, impact anchors and projected plate
// highlights as the human rigs. Their lower links hover clear of the ground.
function invader(kind) {
  const collector=kind==='collector', needle=kind==='needle', siphon=kind==='siphon';
  const shell=collector?'#643b38':needle?'#404956':siphon?'#275c63':'#644c51',
    edge=collector?'#e78960':siphon?'#8bc5af':'#c9997a', lens='#ff6d48';
  function blade(length) {
    plate(shell,-.14,.12,.17,.03,.21,-length*.53,-.14,-length,-.04,-length*.54);
    facet(edge,.12,-.04,.18,-length*.53,-.11,-length*.92,.06,-length*.49);
    seam(INK,-.06,-.09,.1,-length*.48);
    bearing(0,0,.11,lens);
  }
  return rig({
    l1:.87,l2:.84,foot:.38,stance:.33,sx:-.48,sy:1.02,farX:.43,hx:.16,hy:1.51,reach:3.45,
    rest:{crouch:.36,bend:.04,armLx:-1.02,foreLx:-.51,armRx:.5,foreRx:-1.3},
    thigh(){blade(.91)},
    shin(){blade(.78)},
    shoe(){
      // Articulated talons continue the blade shins down to the deck.
      plate(joint,-.13,.2,.1,.13,.16,-.22,-.17,-.21);
      plate(shell,-.19,-.12,.08,-.05,.43,-.38,.14,-.38,-.04,-.24,-.18,-.38,-.32,-.38);
      facet(edge,.04,-.12,.13,-.15,.33,-.34,.17,-.31);
      bearing(-.03,-.14,.097,lens);
    },
    body(p,m,mark) {
      const y=.74, t=m.t*p.life;
      if(collector) {
        disc(0,y,1.25,joint);
        disc(0,y,1.16,shell);
        disc(0,y,.98,INK);
        for(let i=0;i<12;i++) {
          if(m.broken && (i===2||i===7))continue;
          at(0,y,PI*i/6+t*.14,()=>{
            plate(shell,-.23,1.01,-.3,1.31,.08,1.5,.29,1.17,.19,1.02);
            facet(edge,-.25,1.29,.08,1.46,.17,1.32,-.13,1.2);
            seam(lens,-.2,1.04,.18,1.07);
          });
        }
      }
      const blades=siphon?6:3;
      for(let i=0;i<blades;i++){
        at(-.32,y,1.15+i*3.6/blades+.14*Math.sin(t*2+i),()=>blade(needle?.92:1.32));
      }
      plate(shell,-.69,y+.13,-.18,y+.67,.57,y+.48,.81,y,.08,y-.87,-.61,y-.38);
      facet(edge,-.65,y+.14,-.18,y+.63,.53,y+.46,-.09,y+.42);
      facet(joint,.73,y,.12,y-.74,-.14,y-.1);
      disc(.22,y,.47,INK);
      disc(.22,y,.34,edge);
      disc(.27,y,.29,joint);
      disc(.32,y,.18,lens);
      beacon(.33,y,.57,lens);
      // A dorsal launcher straddles the back ridge, clear of the eye and guard.
      at(-.76-p.gun,1.98,0,()=>{
        const rounds=m.dice.gun || [];
        if(rounds.length || p.gun){
          bar(.24,-.61,-.075,-.14,.21,steel);
          bearing(.11,-.42,.135,lens);
          plate(joint,-.73,.06,-.48,.35,.33,.34,.81,.13,1.62,.1,1.55,-.08,.45,-.09,.19,-.34,-.45,-.34);
          plate(shell,-.76,.02,-.46,.37,.3,.35,.72,.14,.32,-.29,-.48,-.33);
          facet(edge,-.62,.16,-.43,.31,.26,.3,.51,.19,-.45,.22);
          for(const side of [-1,1]){
            plate(shell,.48,.08*side,.74,.238*side,1.71,.084*side,.93,.038*side);
            seam(edge,.7,.168*side,1.45,.082*side);
          }
          seam(lens,.99,0,1.54,0);
          if(rounds.length===1){
            for(const side of [-1,1]) {
              const x=-.04+side*.3;
              seam(edge,x+side*.065,.15,x,0,x+side*.065,-.15);
              seam(INK,x+side*.15,.115,x+side*.09,0,x+side*.15,-.115);
            }
          }
          if(rounds.length>2){
            plate(shell,-.686,.04,-.48,.462,.32,.456,.568,.15,.462,-.36,.16,-.48,-.48,-.438);
            seam(edge,-.52,.338,-.436,.41,.26,.403);
          }
          magazine(rounds,-.04,.005,.96,rounds.length>2 ? .748 : .5,'seed',.472);
        }
        mark('muzzle',1.65,0);
      });
    },
    head(){
      plate(shell,-.51,.46,.13,.18,.63,-.1,-.21,-.13);
      facet(edge,-.47,.41,.13,.15,.22,.08,-.11,.12);
      seam(lens,.05,.01,.44,-.05);
    },
    armL(p){blade(.94);at(0,-.88,p.foreLx,()=>blade(.96))},
    armR(p,m,mark){
      mark('armR',0,0);
      blade(.95);
      at(0,-.85,p.foreRx,()=>{
        bar(0,0,0,-.95-p.fist,.22,steel);
        at(0,-p.fist,0,()=>{
          const strike=m.dice.arm || [];
          // Recess the amber cells between two load-bearing mandibles.
          plate(joint,-.22,.015,.24,.015,.456,-.352,.425,-.91,.21,-1.26,-.26,-1.24,-.458,-.77,-.43,-.28);
          for(const side of [-1,1]){
            at(side*.27,-1.085,side*(needle ? .22 : .36),()=>blade(needle ? .83 : .67));
            plate(shell,side*.16,.055,side*.35,-.045,side*.535,-.48,side*.423,-.97,side*.275,-1.02,side*.354,-.51);
            facet(edge,side*.286,-.012,side*.49,-.49,side*.412,-.69,side*.38,-.39);
            seam(lens,side*.423,-.59,side*.36,-.894);
          }
          if(strike.length===1){
            for(const dir of [-1,1]){
              const y=-.57+dir*.32;
              facet(shell,-.31,y+dir*.18,0,y,.31,y+dir*.18,.15,y+dir*.24,-.15,y+dir*.24);
              seam(edge,-.21,y+dir*.17,0,y+dir*.067,.21,y+dir*.17);
            }
          }
          if(strike.length>2)magazine(strike,0,-.576,.792,.928,'seed',.39);
          else if(strike.length)magazine(strike,0,-.57,.565,.938,'seed',.531);
          else bearing(0,-.57,.235,lens);
          mark('fist',0,-1.58);
        });
      });
    },
    front(p,m,mark){
      const wall=m.dice.wall || [];
      at(1.055+.455*p.guardArm,.44+.16*p.guardArm,0,()=>{
        if(wall.length){
          // The guard grows from the chest on an articulated rib.
          bar(-.58,-.132,-.31,.083,.13,joint);
          bearing(-.56,-.117,.083,edge);
          const span=collector ? .54 : needle ? .385 : .48;
          plate(joint,-.34,.69,0,1.015,.353,.63,.33,-.55,0,-.994,-.334,-.58);
          for(const side of [-1,1]){
            plate(shell,0,.916,side*span,.574,side*(span-.05),-.59,0,-.98,side*.29,-.492,side*.29,.502);
            seam(edge,side*.08,.794,side*(span-.042),.543,side*(span-.072),-.32);
            if(kind==='clasp'){
              plate(shell,side*.32,.27,side*.68,.72,side*.45,-.24,side*.32,-.46);
              seam(edge,side*.36,.15,side*.579,.493);
            }else if(siphon){
              bar(side*.39,-.34,side*.45,.27,.088,steel);
              seam(edge,side*.39,-.32,side*.45,.25);
            }else if(collector){
              for(const y of [-.34,0,.34]){
                plate(shell,side*.35,y+.11,side*.611,y+.208,side*.493,y-.11,side*.38,y-.16);
                seam(edge,side*.4,y+.074,side*.55,y+.14);
              }
            }
          }
          seam(lens,-.145,.593,0,.693,.145,.593);
          seam(lens,-.132,-.563,0,-.692,.132,-.563);
          if(wall.length===1){
            for(const side of [-1,1]){
              facet(shell,-.208,side*.55,0,side*.644,.209,side*.55,0,side*.27);
              seam(edge,-.14,side*.437,0,side*.34,.14,side*.437);
            }
          }
          magazine(wall,0,.012,.56,1.024,'seed',.52);
        }
        mark('shield',0,0);
      });
    },
  });
}
function chassis(name) {
  return name==='anvil' ? anvil(true) : name==='spark' ? spark() : magpie();
}
return { magpie, anvil, chassis, invader, die, mix, INK };

})();

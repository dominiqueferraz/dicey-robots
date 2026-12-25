// Choreography only. Flutter decides every outcome before playback.
const Battle = (() => {
function asDice(n) {
  return Array.from({length: Math.ceil(n / 6)}, (_, i) => Math.min(6, n - i * 6));
}
const PI = Math.PI;

// ---------- timeline ----------
const jobs = new Set();
let speed = 1;
const E = {
  out: (t) => 1 - Math.pow(1 - t, 3),
  in: (t) => t * t * t,
  io: (t) => (t < 0.5 ? 4 * t * t * t : 1 - Math.pow(-2 * t + 2, 3) / 2),
  lin: (t) => t,
  back: (t) => 1 + 2.7 * Math.pow(t - 1, 3) + 1.7 * Math.pow(t - 1, 2),
};
function tw(o, to, ms, ease) {
  const from = {};
  for (const k in to) from[k] = o[k];
  return new Promise((done) =>
    jobs.add({
      t: 0,
      d: ms / 1000,
      f(k) {
        k = E[ease || 'io'](k);
        for (const q in to) o[q] = from[q] + (to[q] - from[q]) * k;
      },
      done,
    }),
  );
}
function wait(ms) {
  return new Promise((done) => jobs.add({ t: 0, d: ms / 1000, f() {}, done }));
}
function during(ms, f) {
  return new Promise((done) => jobs.add({ t: 0, d: ms / 1000, f, done }));
}
function tick(dt) {
  for (const j of [...jobs]) {
    j.t += dt;
    const k = Math.min(1, j.t / j.d);
    j.f(k);
    if (k >= 1) {
      jobs.delete(j);
      j.done();
    }
  }
}

function make(A, ui, me, it) {
  const still = matchMedia('(prefers-reduced-motion: reduce)'),
    GAP = 4.2;
  me.x = -GAP / 2;
  it.x = GAP / 2;
  it.dir = -1;
  const fx = A.fx,
    at = (m, n) => Object.assign({ x: m.x, y: 1.5 }, m.spots[n]),
    other = (m) => (m === me ? it : me);
  const front = (m) => {
    const p = at(m, 'torso');
    return { x: p.x + m.dir * 0.75, y: p.y };
  };
  const shake = (k) => {
    A.view.shake = still.matches ? 0 : Math.max(A.view.shake, k);
  };
  const camTo = (m, k, ms) => {
    if (still.matches) return wait(1);
    A.view.busy = true;
    return tw(A.view, A.lean(m.x, k), ms || 380);
  };
  const camHome = (ms) =>
    still.matches
      ? wait(1)
      : tw(A.view, A.home, ms || 480).then(() => {
          A.view.busy = false;
          Object.assign(A.view, A.home);
        });
  const relax = (m, ms, lowerGuard = false) =>
    tw(
      m.p,
      Object.assign({}, m.rest, {
        shield: lowerGuard ? 0 : m.p.shield,
        guardArm: lowerGuard ? 0 : m.p.guardArm,
        life: m.p.life,
        hurt: m.p.hurt,
        flash: m.p.flash,
      }),
      ms || 380,
    );
  async function run(m, fwd, ms) {
    const n = Math.max(1, Math.round(Math.abs(fwd - m.p.fwd) / 0.8));
    let last = 0;
    await Promise.all([
      tw(m.p, { fwd }, ms),
      during(ms, (k) => {
        m.p.phase = k * PI * n;
        m.p.stride = 0.7 * Math.sin(Math.min(1, k * 1.02) * PI);
        if (Math.floor(k * n) > last) {
          last++;
          fx.dust(at(m, 'root'), 3, 0.7);
        }
      }),
    ]);
    m.p.stride = 0;
    m.p.phase = 0;
  }

  // the struck robot flashes white, squashes and rocks back
  function knock(m, k) {
    shake(0.05 + k * 0.06);
    m.p.hurt = 1;
    m.p.flash = 0.85;
    tw(m.p, { flash: 0 }, 190, 'lin');
    tw(m.p, { hurt: 0 }, 750, 'in');
    tw(
      m.p,
      { fwd: -0.4 * k, bend: m.rest.bend - 0.34 * k, headX: -0.25 * k, squash: -1.2 * k },
      80,
      'out',
    ).then(() => tw(m.p, { fwd: 0, bend: m.rest.bend, headX: 0, squash: 0 }, 480, 'back'));
  }
  function land(m, p, dmg, k, word) {
    if (dmg > 0) {
      knock(m, k);
      fx.star(p, 0.7 + k * 0.5);
      fx.sparks(p, Math.round(6 + 6 * k), 0.8 + k * 0.3);
      fx.debris(p, Math.round(1 + 2 * k), 0.8, m === it ? '#3b7de0' : '#f2632a');
      ui.pop(m, dmg);
    } else {
      shake(0.03);
      fx.sparks(p, 10, 0.8);
      fx.star(p, 0.45);
      tw(m.p, { fwd: -0.16 }, 70, 'out').then(() => tw(m.p, { fwd: 0 }, 240));
      if (word !== null) ui.pop(m, word || 'Blocked', true);
    }
  }
  // the dice in a weapon fly out where it lands
  const vals = (m, slot) => (m.dice[slot] || []).map((d) => d.v),
    arm = (m) => (m === me ? 'fist' : 'arm'),
    look = (m) => (m === me ? 'me' : 'foe');
  function spill(m, slot, p) {
    const v = vals(m, slot);
    if (v.length) fx.dice(p, v, look(m));
    m.dice[slot] = [];
  }
  const put = (m, slot, list) => {
    m.dice[slot] = list.map((v) => ({ v, t: 1 }));
  };
  // short freeze on contact, so hits have weight
  async function stop(ms) {
    const s = speed;
    speed = 0.06;
    await wait(ms * 0.06);
    speed = s;
  }

  async function punch(m, dmg, k, word) {
    const o = other(m),
      reach = GAP - m.reach + 0.15;
    camTo(o, 0.9, 460);
    await Promise.all([
      run(m, reach * 0.5, 360),
      tw(m.p, { armRx: 1.15, foreRx: -1.9, armLx: -1.1, bend: -0.12, crouch: 0.6 }, 340),
    ]);
    await tw(m.p, { armRx: 1.4, crouch: 0.85, twist: -0.7, bend: -0.2 }, 120, 'out');
    await Promise.all([
      tw(m.p, { fwd: reach, armRx: -1.55, foreRx: 0, bend: 0.26, twist: 0.8, crouch: 0.45 }, 100, 'in'),
      tw(m.p, { fist: 0.5 }, 110, 'in'),
    ]);
    land(o, dmg > 0 ? front(o) : { x: front(o).x + o.dir * 0.3, y: front(o).y }, dmg, k, word);
    spill(m, arm(m), front(o));
    if (o === it) spill(it, 'wall', at(it, 'shield'));
    else if (o.p.shield) spill(me, 'shield', at(me, 'shield'));
    await stop(80);
    await wait(170);
    tw(m.p, { fist: 0 }, 240);
  }
  async function back(m) {
    relax(m, 380);
    await run(m, 0, 380);
  }
  // Each loaded die is a shell. soak is what a shield takes before damage gets through.
  async function shell(m, soak, onHit) {
    const o = other(m),
      slot = m === me ? 'cannon' : 'gun',
      list = vals(m, slot);
    camTo(m, 0.4, 300);
    if (m === me) await tw(m.p, { armLx: -1.5, foreLx: 0, bend: 0, crouch: 0.5, armRx: 0.7 }, 280);
    else await tw(m.p, { bend: 0, crouch: 0.7 }, 280);
    await wait(90);
    camTo(o, 0.6, 300);
    let left = soak,
      dealt = 0;
    for (let i = 0; i < list.length; i++) {
      const v = list[i],
        a = at(m, 'muzzle'),
        b = front(o),
        dmg = Math.max(0, v - left);
      left = Math.max(0, left - v);
      b.y += i % 2 ? -0.3 : 0.2;
      if (!dmg) b.x += o.dir * 0.35;
      m.dice[slot] = m.dice[slot].slice(1);
      fx.star(a, 0.7);
      fx.smoke(a, 4, 0.9);
      shake(0.04);
      tw(m.p, { gun: 0.3, bend: -0.14, fwd: -0.14 }, 60, 'out').then(() =>
        tw(m.p, { gun: 0, bend: m.rest.bend, fwd: 0 }, 260, 'back'),
      );
      const d = fx.hold({ x: a.x, y: a.y, v, s: 0.62, a: 0, look: look(m) });
      await during(230, (t) => {
        const p = mid(a, b, t);
        d.x = p.x;
        d.y = p.y;
        d.a = t * 7 * m.dir;
        fx.line(mid(a, b, Math.max(0, t - 0.3)), p, 0.2, m === me ? '#ffffff' : '#ffc72e');
      });
      fx.line(null);
      fx.drop(d);
      const n = onHit(dmg);
      dealt += n;
      land(o, b, n, 0.5 + n / 12, dealt || i < list.length - 1 ? null : 'Blocked');
      fx.dice(b, [v], look(m));
      if (!dmg && o === me && !left) spill(me, 'shield', at(me, 'shield'));
      await stop(60);
      await wait(i < list.length - 1 ? 150 : 300);
    }
    if (soak && o === me) spill(me, 'shield', at(me, 'shield'));
  }
  // the dice of a pattern line up overhead, turn gold and drop into the weapon
  async function lineup(list, spot) {
    const y = 4.25,
      x0 = Math.max(me.x + 0.1, A.left() + list.length * 0.33 + 0.12),
      all = [];
    for (let i = 0; i < list.length; i++) {
      const d = fx.hold({
        x: x0 + (i - (list.length - 1) / 2) * 0.66,
        y,
        v: list[i],
        s: 0,
        a: 0,
        look: 'gold',
      });
      all.push(d);
      tw(d, { s: 0.62 }, 170, 'back');
      await wait(75);
    }
    await wait(330);
    const p = at(me, spot);
    await Promise.all(
      all.map((d, i) => wait(i * 30).then(() => tw(d, { x: p.x, y: p.y, s: 0.3, a: 5 }, 190, 'in'))),
    );
    all.forEach(fx.drop);
    fx.star(p, 0.8);
  }
  const mid = (a, b, t) => ({ x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t });
  async function rail(dmg, list) {
    const m = me,
      o = it;
    camTo(m, 0.5, 420);
    await tw(m.p, { armLx: -1.5, foreLx: 0, crouch: 0.95, bend: 0.02, armRx: 0.8 }, 360);
    await during(560, (t) => {
      const p = at(m, 'muzzle');
      if (Math.random() < 0.5) fx.sparks(p, 1, 0.3);
      shake(0.02 * t);
      m.p.flash = 0.25 * t * (Math.sin(t * 60) > 0 ? 1 : 0);
    });
    m.p.flash = 0;
    camTo(o, 0.3, 200);
    const a = at(m, 'muzzle'),
      b = { x: a.x + 14, y: a.y };
    shake(0.16);
    fx.star(a, 1.2);
    land(o, front(o), dmg, 1.2);
    tw(m.p, { fwd: -0.5, bend: -0.16, gun: 0.35 }, 120, 'out');
    const ride = list.map((v) => fx.hold({ x: a.x, y: a.y, v, s: 0.66, a: 0, look: 'gold' }));
    await during(520, (t) => {
      fx.line(a, b, 0.6 * (1 - t * t) + 0.01, '#74f0ff');
      ride.forEach((d, i) => {
        d.x = a.x + Math.max(0, t * 1.5 - i * 0.14) * 11;
        d.a = t * 9;
      });
      if (Math.random() < 0.5) fx.sparks(front(o), 2, 1);
    });
    fx.line(null);
    ride.forEach(fx.drop);
    await wait(260);
  }
  async function jabs(dmg, list) {
    const m = me,
      o = it,
      reach = GAP - m.reach + 0.15;
    camTo(o, 1, 340);
    await Promise.all([run(m, reach, 340), tw(m.p, { armRx: 1.1, foreRx: -1.8, crouch: 0.6 }, 320)]);
    const a = Math.floor(dmg / 3),
      part = [a, a, dmg - 2 * a];
    for (let i = 0; i < 3; i++) {
      m.big = { v: list[i], s: 0.92 };
      await Promise.all([
        tw(m.p, { armRx: -1.4 - i * 0.16, foreRx: 0, bend: 0.22, twist: 0.7 }, 60, 'in'),
        tw(m.p, { fist: 0.5 }, 65, 'in'),
      ]);
      const f = front(o);
      f.y += (i - 1) * 0.4;
      land(o, f, part[i], 0.45 + i * 0.3);
      fx.dice(f, [list[i]], 'gold', 1.15);
      m.big = null;
      await stop(45);
      if (i < 2) await tw(m.p, { armRx: 0.9, foreRx: -1.7, fist: 0, bend: 0, twist: -0.4 }, 110, 'out');
    }
    await wait(200);
    tw(m.p, { fist: 0 }, 200);
  }
  async function bash(dmg, list) {
    const m = me,
      o = it,
      reach = GAP - 2.55;
    camTo(o, 0.8, 360);
    await tw(m.p, { shield: 1, crouch: 0.8, bend: 0.1 }, 240);
    await run(m, reach * 0.55, 260);
    await tw(m.p, { fwd: reach, bend: 0.3, crouch: 0.4 }, 100, 'in');
    land(o, front(o), dmg, 1.2);
    fx.dice(front(o), list, 'gold');
    await stop(90);
    await wait(260);
  }
  async function leap(m, dmg, k, word, list) {
    const o = other(m),
      reach = GAP - m.reach + 0.35;
    camTo(o, 0.35, 380);
    if (list) {
      m.big = { v: list[0], s: 0.8 };
      tw(m.big, { s: 1.5 }, 420, 'back');
    }
    await tw(m.p, { crouch: 1.15, bend: 0.22, armRx: 0.7, foreRx: -0.6, squash: -1 }, 300);
    fx.dust(at(m, 'root'), 8, 1);
    tw(m.p, { crouch: 0.2, armRx: -3, foreRx: -0.5, armLx: -2.4, bend: -0.25, squash: 0.8 }, 240, 'out');
    await Promise.all([
      tw(m.p, { fwd: reach }, 560, 'lin'),
      tw(m.p, { jump: list ? 1.15 : 1.5 }, 300, 'out').then(() => tw(m.p, { jump: 0 }, 260, 'in')),
      wait(410).then(() =>
        tw(m.p, { armRx: -1.15, foreRx: -0.1, armLx: -0.8, bend: 0.4, crouch: 0.9, squash: -0.8 }, 150, 'in'),
      ),
    ]);
    shake(0.2);
    fx.dust(at(m, 'root'), 18, 1.8);
    land(o, front(o), dmg, k, word);
    if (list) {
      m.big = null;
      fx.dice(front(o), list, 'gold', 1.2);
    } else {
      spill(m, arm(m), front(o));
      if (o === me && me.p.shield) spill(me, 'shield', at(me, 'shield'));
    }
    await stop(120);
    tw(m.p, { squash: 0 }, 200);
    await wait(360);
  }
  async function overdrive(dmg, list) {
    const a = Math.floor(dmg * 0.3);
    await jabs(a, list);
    await back(me);
    await rail(a, list);
    relax(me, 240);
    await wait(240);
    await leap(me, dmg - a * 2, 1.6, '', list);
  }
  async function stagger(m) {
    ui.pop(m, 'Loses its move', true);
    m.p.hurt = 1;
    for (let i = 0; i < 4; i++) {
      fx.sparks(at(m, 'head'), 3, 0.5);
      await tw(m.p, { tilt: i % 2 ? 0.12 : -0.12, crouch: 0.7 }, 130);
    }
    m.p.hurt = 0;
    await relax(m, 280);
  }
  async function ruin(m) {
    // falls to its knees
    m.p.hurt = 1;
    camTo(m, 0.9, 600);
    for (let i = 0; i < 4; i++) {
      const q = at(m, 'torso'),
        p = { x: q.x + (Math.random() - 0.5) * 1.6, y: q.y + (Math.random() - 0.5) * 1.4 };
      fx.star(p, 0.8);
      fx.smoke(p, 3, 1.2, '#566268');
      m.p.flash = 0.7;
      tw(m.p, { flash: 0 }, 120);
      shake(0.06);
      await wait(170);
    }
    const p = at(m, 'torso');
    m.p.life = 0;
    shake(0.24);
    fx.star(p, 2.4);
    fx.sparks(p, 30, 1.7);
    fx.debris(p, 14, 1.4, m === it ? '#3b7de0' : '#f2632a');
    fx.smoke(p, 16, 2, '#566268');
    await tw(
      m.p,
      {
        crouch: 1.5,
        bend: 0.5,
        headX: 0.4,
        armRx: -0.35,
        armLx: -0.4,
        foreRx: -0.1,
        foreLx: -0.1,
        shield: 0,
        guardArm: 0,
      },
      620,
      'in',
    );
    fx.dust(at(m, 'root'), 14, 1.4);
    shake(0.08);
  }
  function shed(m) {
    if (m.broken) return;
    m.broken = true;
    const p = at(m, 'armR');
    fx.debris(p, 9, 1.2, m === it ? '#3b7de0' : '#f2632a');
    fx.star(p, 1);
    fx.smoke(p, 5, 1.2, '#566268');
  }

  // r: result from Rules.preview; before: { hp, foe }
  async function play(r, before) {
    let foe = before.foe,
      hp = before.hp;
    if (r.repair) {
      hp += r.repair;
      ui.hp(hp, foe);
    }
    const hurt = (n) => {
      foe = Math.max(0, foe - n);
      ui.hp(hp, foe);
      if (foe > 0 && foe < it.maxHull/2) shed(it);
    };
    const guard = r.guard > 0 ? tw(it.p, { guardArm: 1, armLx: -1.3, foreLx: -0.2 }, 280, 'back') : null;
    if (r.shield || r.combos.some(f => f.blocks)) {
      tw(me.p, { shield: 1 }, 380);
    }
    if (guard) await guard;
    if (r.punch) {
      const n = Math.min(foe, r.punchHit);
      await punch(me, n, 0.5 + n / 16, 'Guarded');
      hurt(n);
      if (foe || r.shot || r.combos.length) await back(me);
    }
    if (r.shot && foe) {
      await shell(me, 0, (d) => {
        const n = Math.min(foe, d);
        hurt(n);
        return n;
      });
      relax(me, 280);
      if (r.combos.length) await wait(200);
    }
    if (r.bonus && foe) {
      const n = Math.min(foe,r.bonus);
      land(it,front(it),n,.65);
      hurt(n);
      await wait(260);
    }
    for (const fin of r.combos) {
      if (!foe) break;
      const list = fin.faces;
      const n = Math.min(foe, fin.dmg);
      ui.call(fin.name);
      await lineup(list, { straight: 'cannon', large: 'cannon', fives: 'cannon', house: 'shield', ones: 'shield', twos: 'shield', threes: 'shield' }[fin.id] || 'fist');
      await {
        ones: () => wait(180),
        twos: () => wait(180),
        threes: () => wait(180),
        fours: () => wait(180),
        fives: rail,
        sixes: (d) => punch(me, d, 1.25, ''),
        triple: jabs,
        large: rail,
        chance: overdrive,
        three: jabs,
        straight: rail,
        house: bash,
        four: (d, l) => leap(me, d, 1.4, '', l),
        five: overdrive,
      }[fin.id](n, list);
      hurt(n);
      ui.call('');
      await back(me);
    }
    if (!foe) {
      relax(me, 360);
      await ruin(it);
      tw(me.p, { armRx: -3.55, foreRx: 0.05, crouch: 0.08, bend: -0.06 }, 480, 'back');
      await camHome(600);
      await wait(300);
      return { hp, foe };
    }
    if (guard && r.move.id !== 'brace')
      await tw(it.p, { guardArm: 0, armLx: it.rest.armLx, foreLx: it.rest.foreLx }, 240);
    if (r.cancelled) await stagger(it);
    else if (r.move.hit) {
      const n = r.take,
        k = 0.5 + n / 16,
        hitMe = (d) => {
          const q = d === undefined ? n : Math.min(hp, d);
          hp = Math.max(0, hp - q);
          ui.hp(hp, foe);
          if (hp > 0 && hp < me.maxHull/2) shed(me);
          return q;
        };
      if (r.move.id === 'cannon') await shell(it, r.block, hitMe);
      else if (r.move.id === 'slam') {
        await leap(it, n, k);
        hitMe();
        await back(it);
      } else {
        await punch(it, n, k);
        hitMe();
        await back(it);
      }
      if (!hp) {
        relax(it, 360);
        await ruin(me);
        tw(it.p, { armRx: -2.9, foreRx: -0.2, crouch: 0.1 }, 480, 'back');
        await camHome(600);
        return { hp, foe };
      }
    }
    // Return both shields with the rest of the pose in a single tween.
    await Promise.all([relax(me, 380, true), relax(it, 380, true), camHome(480)]);
    return { hp, foe };
  }
  function reset(hp, foe) {
    jobs.clear();
    for (const m of [me, it]) {
      S0 = false;
      Object.assign(m.p, m.rest);
      m.big = null;
      m.dice = {};
    }
    it.broken = foe < it.maxHull/2;
    me.broken = hp < me.maxHull/2;
    fx.clear();
    A.view.busy = false;
    Object.assign(A.view, A.home);
  }
  // Shows what is loaded. Dice keep their identity, so only new ones snap in.
  let S0 = false;
  function show(loads, move) {
    for (const slot of ['fist', 'cannon', 'shield']) {
      const old = me.dice[slot] || [];
      me.dice[slot] = loads[slot].map((d) => {
        const was = old.find((q) => q.i === d.i);
        return { i: d.i, v: d.v, seat: d.seat, t: was ? was.t : still.matches ? 1 : -0.2 };
      });
    }
    const hit = asDice(move ? move.hit : 0),
      gun = move && move.id === 'cannon';
    put(it, 'arm', gun ? [] : hit);
    put(it, 'gun', gun ? hit : []);
    put(it, 'wall', asDice(move ? move.guard : 0));
    const up = move && (move.id === 'punch' || move.id === 'slam'),
      arm = up ? { armRx: 1.25, foreRx: -4.26 } : { armRx: 0.5, foreRx: -1.3 }; // hammer raised when a strike is coming
    if (it.rest.armRx !== arm.armRx) {
      Object.assign(it.rest, arm);
      if (S0) tw(it.p, arm, 320, 'back');
      else Object.assign(it.p, arm);
    }
    S0 = true;
  }
  let puff = 0;
  function step(dt, hp, foe) {
    dt *= Math.min(speed, 3.5);
    me.t += dt;
    it.t += dt;
    puff += dt;
    for (const slot in me.dice) for (const d of me.dice[slot]) d.t += dt;
    if (puff > 0.22) {
      puff = 0;
      for (const [m, v, max] of [
        [me, hp, me.maxHull],
        [it, foe, it.maxHull],
      ])
        if (v < max * 0.45 && Math.random() < 0.7) {
          const p = at(m, 'torso');
          fx.smoke(
            { x: p.x - m.dir * 0.9, y: p.y + 0.9 },
            1,
            v < max * 0.22 ? 1.2 : 0.8,
            v < max * 0.22 ? '#566268' : '#ffffff',
          );
        }
    }
    A.step(dt);
  }
  return {
    me,
    it,
    play,
    reset,
    show,
    spot: (n) => at(me, n),
    step(dt, hp, foe) {
      tick(dt * speed);
      step(dt, hp, foe);
    },
    head: (m) => at(m, 'head'),
  };
}
function fast(on) {
  speed = on ? 3.5 : 1;
}
return { make, fast };
})();

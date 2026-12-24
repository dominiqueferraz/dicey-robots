// Each sheet has four equal panels. Keep a small bleed inside the ink border.
const scenery = {
  lake: 0, orbit: 0, archive: 1, city: 2, duel: 3,
  hangar: 0, gantry: 0, shutter: 0, shaft: 1, conduit: 2, reactor: 3,
};
function drawLocation(c, cast, view, width, height, time) {
  const place = cast.place || cast.stage || 'duel';
  const img = document.getElementById(cast.place ? 'interiors' : 'exteriors');
  if (!img.naturalWidth) return;
  const panel = scenery[place], cell = img.naturalWidth / 2;
  const x = (panel % 2) * cell + 6, y = Math.floor(panel / 2) * cell + 6;
  const side = cell - 12;
  // Keep the bridge and signal visible on tall phones. Crop the upper wall
  // in wide arenas so the deck stays beneath the feet during camera moves.
  const w = Math.max(width, height * .77);
  const h = Math.max(height, width * .83);
  const drift = (view.x - width / 2) * .2;
  const bleed = Math.abs(drift);
  const top = cast.place ? Math.min(0,view.y - .95*h) : (height-h)*.54;
  c.save();
  c.drawImage(img,x,y,side,side,(width-w)/2-bleed+drift,top,w+2*bleed,h);
  // Compress the scenery's contrast without dimming the actors and effects.
  const lineup = cast.stage === 'hangar';
  const haze = {
    shaft: '#b68b6b', reactor: '#9f7961', conduit: '#577e80',
    duel: '#ad8972', archive: '#995d49', city: '#204245',
  }[place] || '#85958a';
  c.fillStyle = haze;
  c.globalAlpha = lineup ? .32 : (cast.place || !cast.stage) ? .45 : .12;
  c.fillRect(0,0,width,height);
  c.globalAlpha = 1;
  if (cast.place) {
    const floor = Math.min(height-2, view.y);
    const clock = cast.reduced ? 0 : time;
    if (place === 'conduit') {
      c.fillStyle = '#eee2b870';
      for(let j=0;j<14;j++){
        c.fillRect(width*(.5+.47*Math.sin(j*72)) + 5*Math.sin(clock+j),
          top+h*(.8+.09*Math.cos(j*325)),width*.035,1);
      }
    }
    if(place === 'reactor'){
      c.fillStyle = 'rgba(255,218,134,'+(.09+.06*Math.sin(clock*2))+')';
      c.fillRect(width*.48+drift,top+.22*h,width*.04,.55*h);
    }
    // The workshop's hoists frame the salvage preview.
    if (place === 'gantry') {
      for (const direction of [-1,1]) {
        c.save();
        c.translate(width/2,0);
        c.scale(direction,1);
        c.strokeStyle = '#142528';
        c.lineWidth = 3;
        const hook = width*.32, drop = height*.35;
        c.beginPath();
        c.moveTo(hook,0); c.lineTo(hook,drop);
        c.arc(hook,drop+9,9,-Math.PI/2,Math.PI*.8); c.stroke();
        c.fillStyle='#b36540';
        c.fillRect(hook-8,drop-19,16,18);
        c.strokeRect(hook-8,drop-19,16,18);
        c.restore();
      }
    }
    // Extend the deck below the painting during camera shake.
    c.fillStyle = '#334345';
    c.fillRect(0,top+h,width,height);
    if (place === 'gantry') drawPlatform(c,width,floor,view.s);
  }
  c.restore();
}

function drawPlatform(c,width,floor,unit) {
  const r = unit*1.84;
  for(const [dy,ry,color] of [[6, .136,'#102528'],[2,.13,'#dfa962'],[0,.12,'#344445']]){
    c.fillStyle=color;
    c.beginPath();
    c.ellipse(width/2,floor+dy,r,r*ry,0,0,Math.PI*2);
    c.fill();
  }
}

// The back row stands farther up the same floor. Draw the atmospheric
// layer once over both rigs so their overlapping armor stays opaque.
function drawHangar(c,cast,v,width,height,dv) {
  const rear = v.y - .93*v.s;
  const back = rear - .24*v.s;
  c.save();
  const floor = c.createLinearGradient(0,back,0,height);
  floor.addColorStop(0,'#546966');
  floor.addColorStop(1,'#273839');
  c.fillStyle = floor;
  c.fillRect(0,back,width,height-back);
  c.strokeStyle = '#192e30';
  c.lineWidth = 1.4;
  c.beginPath();
  c.moveTo(0,back); c.lineTo(width,back);
  for(let i=-4;i<=4;i++){
    c.moveTo(v.x+i*v.s*.84,back);
    c.lineTo(v.x+i*v.s*1.38,height);
  }
  c.stroke();
  for(const m of cast.list){
    if(!m.rear) continue;
    c.save();
    c.translate(v.x,rear);
    c.scale(v.s,v.s);
    c.fillStyle = '#152628';
    c.beginPath();
    c.ellipse(m.x,0,.97,.127,0,0,2*Math.PI);
    c.fill();
    m.draw(c,dv);
    c.restore();
  }
  const mist = c.createLinearGradient(0,0,0,height);
  mist.addColorStop(0,'#78918c5c');
  mist.addColorStop(rear/height,'#93aaa285');
  mist.addColorStop(1,'#93aaa200');
  c.fillStyle = mist;
  c.fillRect(0,0,width,height);
  drawPlatform(c,width,v.y,v.s);
  c.restore();
}

// One continuous fighting surface in world coordinates. The vanishing
// point and expansion joints travel with the same camera as the fighters.
function drawBattleDeck(c,place,v,width,height) {
  const [rim, surface, edge] = ({
    hangar: ['#d6c796','#65736e','#374944'],
    conduit: ['#a1c6bb','#476971','#223d43'],
    reactor: ['#ffd289','#85614d','#442f2c'],
    shaft: ['#e5b278','#836a55','#443b33'],
  })[place] || ['#efbb81','#88736a','#473f40'];
  c.save();
  c.translate(v.x,v.y);
  c.scale(v.s,v.s);
  const span = (width+Math.abs(v.x))/v.s;
  const bottom = Math.max(.5,(height-v.y)/v.s);
  const band = (y,h,color) => {
    c.fillStyle = color;
    c.fillRect(-span,y,span*2,h);
  };
  band(-.65,bottom+1,'#172528');
  band(-.61,.055,rim);
  band(-.55,.09,edge);
  const panels=c.createLinearGradient(0,-.46,0,.42);
  panels.addColorStop(0,surface);
  panels.addColorStop(1,edge);
  band(-.46,.93,panels);
  c.lineWidth=.022;
  c.strokeStyle='#182122a8';
  for(let i=-Math.ceil(span);i<=span;i++){
    c.beginPath();
    c.moveTo(i*1.08,-.46);
    c.lineTo(i*1.67,.47);
    c.stroke();
    c.fillStyle=rim;
    c.fillRect(i*1.08+.04,-.435,.14,.032);
  }
  band(.22,.022,'#172425aa');
  band(.26,.015,'#ffe5bb4d');
  band(.47,.035,rim);
  c.restore();
}

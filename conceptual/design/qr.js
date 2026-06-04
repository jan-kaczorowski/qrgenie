/* ============================================================
   QR Genie — homepage interactions
   (QR engine lives in qr-engine.js, loaded first)
   ============================================================ */

// ---------- Builder state ----------
const builderState = { type:'url', fg:'gradient', style:'square', seed:7 };
function renderBuilderQR(){
  const el = document.getElementById('qrFrame');
  if(el) el.innerHTML = qrSVG({seed: builderState.seed, fg: builderState.fg, style: builderState.style, N:25});
}

const typeFieldLabels = {
  url:   {label:'Destination URL', value:'qrgenie.io/spring-menu'},
  menu:  {label:'Menu page link', value:'qrgenie.io/cafe-lumiere'},
  vcard: {label:'Full name', value:'Marta Kowalska'},
  wifi:  {label:'Network name (SSID)', value:'Cafe-Lumiere-Guest'},
  pdf:   {label:'PDF document', value:'spring-menu-2025.pdf'},
};

function initBuilder(){
  renderBuilderQR();
  // tabs
  document.querySelectorAll('#builderTabs .btab').forEach(tab=>{
    tab.addEventListener('click', ()=>{
      document.querySelectorAll('#builderTabs .btab').forEach(t=>t.classList.remove('is-active'));
      tab.classList.add('is-active');
      const t = tab.dataset.type;
      builderState.type = t;
      builderState.seed = 7 + Object.keys(typeFieldLabels).indexOf(t)*13;
      const meta = typeFieldLabels[t];
      document.getElementById('field1Label').textContent = meta.label;
      document.getElementById('field1Input').value = meta.value;
      renderBuilderQR();
    });
  });
  // swatches
  document.querySelectorAll('#swatches .swatch').forEach(s=>{
    s.addEventListener('click', ()=>{
      document.querySelectorAll('#swatches .swatch').forEach(x=>x.classList.remove('is-active'));
      s.classList.add('is-active');
      builderState.fg = s.dataset.fg;
      renderBuilderQR();
    });
  });
  // style chips
  document.querySelectorAll('#styleRow .style-chip').forEach(s=>{
    s.addEventListener('click', ()=>{
      document.querySelectorAll('#styleRow .style-chip').forEach(x=>x.classList.remove('is-active'));
      s.classList.add('is-active');
      builderState.style = s.dataset.style;
      renderBuilderQR();
    });
  });
}

// ---------- Type grid ----------
const QR_TYPES = [
  {name:'Website / URL', icon:'link', tag:'Link to any page', dynamic:true},
  {name:'PDF document', icon:'file-text', tag:'Menus, manuals, specs', dynamic:true},
  {name:'Restaurant menu', icon:'utensils', tag:'Hosted, editable page', dynamic:true},
  {name:'vCard', icon:'contact', tag:'Save-to-contacts card', dynamic:true},
  {name:'WiFi', icon:'wifi', tag:'One-tap join', dynamic:false},
  {name:'WhatsApp', icon:'message-circle', tag:'Start a chat', dynamic:false},
  {name:'Event', icon:'calendar', tag:'Details + add to calendar', dynamic:true},
  {name:'Link page', icon:'layout-list', tag:'Link-in-bio style', dynamic:true},
  {name:'Payment', icon:'banknote', tag:'Bank transfer QR', dynamic:false},
  {name:'Plain text', icon:'type', tag:'Any short message', dynamic:false},
];
function initTypeGrid(){
  const grid = document.getElementById('typeGrid');
  if(!grid) return;
  grid.innerHTML = QR_TYPES.map(t=>(
    '<div class="type-card'+(t.dynamic?' is-dynamic':'')+'">'+
      (t.dynamic?'<span class="type-pill">Dynamic</span>':'')+
      '<div class="type-card__ic"><i data-lucide="'+t.icon+'" class="ic"></i></div>'+
      '<div class="type-card__name">'+t.name+'</div>'+
      '<div class="type-card__tag">'+t.tag+'</div>'+
    '</div>'
  )).join('');
}

// ---------- Misc QR placements ----------
function initStaticQRs(){
  const edit = document.getElementById('editQr');
  if(edit) edit.innerHTML = qrSVG({seed:42, fg:'gradient', style:'rounded', N:25});
  const pay = document.getElementById('payQr');
  if(pay) pay.innerHTML = qrSVG({seed:88, fg:'#030A17', style:'square', N:25});
}

// ---------- Hero / decor system map ----------
function systemMapSVG(){
  return '<svg viewBox="0 0 520 520" width="520" height="520" xmlns="http://www.w3.org/2000/svg">'+
  '<defs><linearGradient id="dec" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#01B5B1"/><stop offset="1" stop-color="#0066F8"/></linearGradient></defs>'+
  '<g fill="none" stroke="url(#dec)" stroke-width="1.4">'+
  '<circle cx="120" cy="120" r="8"/><circle cx="380" cy="80" r="8"/><circle cx="260" cy="240" r="8"/><circle cx="120" cy="400" r="8"/><circle cx="420" cy="380" r="8"/>'+
  '<path d="M128 122 L252 238"/><path d="M388 86 L268 238"/><path d="M260 248 L120 392"/><path d="M260 248 L412 374"/><path d="M128 400 L412 380"/>'+
  '<rect x="80" y="80" width="80" height="80" rx="10"/><rect x="340" y="40" width="80" height="80" rx="10"/><rect x="220" y="200" width="80" height="80" rx="10"/><rect x="80" y="360" width="80" height="80" rx="10"/><rect x="380" y="340" width="80" height="80" rx="10"/>'+
  '</g></svg>';
}
function initDecor(){
  ['heroDecor','darkDecor','finalDecor'].forEach(id=>{const el=document.getElementById(id); if(el) el.innerHTML=systemMapSVG();});
}

// ---------- Analytics chart ----------
function initChart(){
  const c = document.getElementById('chart');
  if(!c) return;
  const vals = [38,46,41,58,52,67,61,74,69,82,77,90,85,98];
  c.innerHTML = vals.map(v=>'<span class="chart__bar" style="height:'+v+'%"></span>').join('');
}

// ---------- FAQ ----------
function initFAQ(){
  document.querySelectorAll('#faq .faq__item').forEach(item=>{
    const q = item.querySelector('.faq__q');
    const a = item.querySelector('.faq__a');
    const setOpen = (open)=>{ item.classList.toggle('is-open', open); a.style.maxHeight = open ? a.scrollHeight+'px' : '0px'; };
    if(item.classList.contains('is-open')) requestAnimationFrame(()=>setOpen(true));
    q.addEventListener('click', ()=>{
      const willOpen = !item.classList.contains('is-open');
      document.querySelectorAll('#faq .faq__item').forEach(o=>{ if(o!==item){o.classList.remove('is-open'); o.querySelector('.faq__a').style.maxHeight='0px';} });
      setOpen(willOpen);
    });
  });
}

// ---------- Scroll reveal ----------
function initReveal(){
  const io = new IntersectionObserver((entries)=>{
    entries.forEach(e=>{ if(e.isIntersecting){ e.target.classList.add('in'); io.unobserve(e.target); } });
  }, {threshold:0.12});
  document.querySelectorAll('.reveal').forEach(el=>io.observe(el));
}

// ---------- boot ----------
document.addEventListener('DOMContentLoaded', ()=>{
  initBuilder();
  initTypeGrid();
  initStaticQRs();
  initDecor();
  initChart();
  initFAQ();
  initReveal();
  if(window.lucide) window.lucide.createIcons();
});

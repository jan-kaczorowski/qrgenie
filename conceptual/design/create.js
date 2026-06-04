/* ============================================================
   QR Genie — generator page logic
   (QR engine lives in qr-engine.js, loaded first)
   ============================================================ */

const TYPES = [
  {id:'url',   name:'URL',      icon:'link',           dynamic:true},
  {id:'menu',  name:'Menu',     icon:'utensils',       dynamic:true},
  {id:'vcard', name:'vCard',    icon:'contact',        dynamic:true},
  {id:'wifi',  name:'WiFi',     icon:'wifi',           dynamic:false},
  {id:'pdf',   name:'PDF',      icon:'file-text',      dynamic:true},
  {id:'wa',    name:'WhatsApp', icon:'message-circle', dynamic:false},
  {id:'event', name:'Event',    icon:'calendar',       dynamic:true},
  {id:'links', name:'Link page',icon:'layout-list',    dynamic:true},
  {id:'pay',   name:'Payment',  icon:'banknote',       dynamic:false},
  {id:'text',  name:'Text',     icon:'type',           dynamic:false},
];

// content field schemas per type
function fieldsFor(type){
  switch(type){
    case 'url':   return [{label:'Destination URL', value:'https://qrgenie.io/spring', ph:'https://…'}];
    case 'menu':  return [{label:'Restaurant name', value:'Café Lumière'},{label:'Menu link or PDF', value:'qrgenie.io/cafe-lumiere'}];
    case 'vcard': return [{label:'Full name', value:'Marta Kowalska'},{label:'Phone', value:'+48 600 120 340'},{label:'Email', value:'marta@northbridge.co'}];
    case 'wifi':  return [{label:'Network name (SSID)', value:'Cafe-Lumiere-Guest'},{label:'Password', value:'lumiere2025'},{label:'Security', value:'WPA2', select:['WPA2','WPA3','WEP','None']}];
    case 'pdf':   return [{label:'Document name', value:'spring-menu-2025.pdf'},{label:'Hosted at', value:'qrgenie.io/d/9f2a1'}];
    case 'wa':    return [{label:'WhatsApp number', value:'+48 600 120 340'},{label:'Pre-filled message', value:'Hi! I scanned your code.', area:true}];
    case 'event': return [{label:'Event title', value:'Spring Launch Night'},{label:'Date & time', value:'Jun 14, 2025 · 19:00'},{label:'Location', value:'Northbridge Studio, Warsaw'}];
    case 'links': return [{label:'Page title', value:'Northbridge Studio'},{label:'Links (one per line)', value:'Website — northbridge.co\nInstagram — @northbridge\nBook a call — cal.com/north', area:true}];
    case 'pay':   return [{label:'Payee', value:'Northbridge Studio'},{label:'IBAN', value:'PL61 1090 1014 0000 0712 1981 4321'},{label:'Amount (EUR)', value:'128.00'},{label:'Reference', value:'INV-0418'}];
    case 'text':  return [{label:'Text content', value:'Thanks for scanning! Show this at the counter for 10% off.', area:true}];
    default:      return [{label:'Content', value:''}];
  }
}

const state = {
  mode: 'static',   // static | dynamic
  type: 'url',
  fg: 'gradient',
  style: 'square',
  frame: 'SCAN ME',
  logo: false,
  seed: 7,
};

function seedForType(t){ return 7 + TYPES.findIndex(x=>x.id===t)*13; }

// ---------- render type chooser ----------
function renderTypes(){
  const wrap = document.getElementById('typeChoose');
  wrap.innerHTML = TYPES.map(t=>(
    '<div class="tchip'+(t.id===state.type?' is-active':'')+'" data-type="'+t.id+'">'+
      (t.dynamic?'<span class="tchip__dyn" title="Supports dynamic"></span>':'')+
      '<span class="tchip__ic"><i data-lucide="'+t.icon+'"></i></span>'+
      '<span class="tchip__name">'+t.name+'</span>'+
    '</div>'
  )).join('');
  wrap.querySelectorAll('.tchip').forEach(c=>{
    c.addEventListener('click', ()=>{
      state.type = c.dataset.type;
      state.seed = seedForType(state.type);
      const tdef = TYPES.find(x=>x.id===state.type);
      // if a static-only type is picked while dynamic, drop back to static
      if(state.mode==='dynamic' && !tdef.dynamic){ setMode('static'); }
      renderTypes();
      renderContent();
      renderPreview();
      if(window.lucide) window.lucide.createIcons();
    });
  });
}

// ---------- render content fields ----------
function renderContent(){
  const form = document.getElementById('contentForm');
  const hint = document.getElementById('contentHint');
  const tdef = TYPES.find(x=>x.id===state.type);
  hint.textContent = tdef.name;
  const fields = fieldsFor(state.type);
  form.innerHTML = fields.map((f,i)=>{
    let control;
    if(f.select){
      control = '<select class="field__input">'+f.select.map(o=>'<option'+(o===f.value?' selected':'')+'>'+o+'</option>').join('')+'</select>';
    } else if(f.area){
      control = '<textarea class="field__input" spellcheck="false" rows="3">'+f.value+'</textarea>';
    } else {
      control = '<input class="field__input" value="'+f.value.replace(/"/g,'&quot;')+'" spellcheck="false"'+(f.ph?' placeholder="'+f.ph+'"':'')+'>';
    }
    return '<div class="field"><label class="field__label">'+f.label+'</label>'+control+(f.help?'<span class="field__help">'+f.help+'</span>':'')+'</div>';
  }).join('');
  // re-render preview when content changes (seed nudges so the matrix feels responsive)
  form.querySelectorAll('input,textarea,select').forEach(inp=>{
    inp.addEventListener('input', ()=>{
      let h=0; const v=inp.value; for(let k=0;k<v.length;k++){h=(h*31+v.charCodeAt(k))>>>0;}
      state.seed = seedForType(state.type) + (h % 97);
      renderPreview();
    });
  });
}

// ---------- preview ----------
function renderPreview(){
  const N = state.mode==='dynamic' ? 25 : 29;
  const svg = qrSVG({seed: state.seed, fg: state.fg, style: state.style, N});
  const host = document.getElementById('previewQr');
  host.innerHTML = svg;
  // center logo
  if(state.logo){
    const s = host.querySelector('svg');
    if(s){
      const vb = N;
      const ls = vb*0.26, lp = (vb-ls)/2;
      const overlay = '<rect x="'+(lp-0.6)+'" y="'+(lp-0.6)+'" width="'+(ls+1.2)+'" height="'+(ls+1.2)+'" rx="1.4" fill="#fff"/>'+
        '<image href="assets/qr-mark.svg" x="'+lp+'" y="'+lp+'" width="'+ls+'" height="'+ls+'"/>';
      s.insertAdjacentHTML('beforeend', overlay);
    }
  }
  // frame label
  const fl = document.getElementById('previewFrame');
  if(state.frame.trim()){ fl.textContent = state.frame; fl.style.display=''; }
  else { fl.style.display='none'; }
}

// ---------- mode ----------
function setMode(mode){
  state.mode = mode;
  document.querySelectorAll('#modeToggle .mode-toggle__opt').forEach(o=>o.classList.toggle('is-active', o.dataset.mode===mode));
  const tag = document.getElementById('metaTag');
  const txt = document.getElementById('metaText');
  const upsell = document.getElementById('dynUpsell');
  const uTitle = document.getElementById('upsellTitle');
  const uText = document.getElementById('upsellText');
  const uBtn = document.getElementById('upsellBtn');
  if(mode==='dynamic'){
    tag.className='tag-live'; tag.textContent='Dynamic';
    txt.textContent='Editable destination · scan tracking on';
    upsell.classList.add('is-on');
    uTitle.innerHTML='<i data-lucide="check-circle-2" class="ic" style="color:#4ddfa9"></i> Dynamic mode is on';
    uText.textContent='You can change where this code points any time, schedule redirects, and watch scans roll in — all without reprinting.';
    uBtn.textContent='Save to dashboard';
  } else {
    tag.className='tag-static'; tag.textContent='Static';
    txt.textContent='Encoded once · never expires';
    upsell.classList.remove('is-on');
    uTitle.innerHTML='<i data-lucide="refresh-cw" class="ic"></i> Make it editable after printing';
    uText.textContent='Switch to a dynamic code to change the destination any time, track scans, and never reprint. The printed code stays the same.';
    uBtn.textContent='Make it dynamic';
  }
  renderPreview();
  if(window.lucide) window.lucide.createIcons();
}

// ---------- design controls ----------
function initDesign(){
  document.querySelectorAll('#colorPresets .cpreset').forEach(c=>{
    c.addEventListener('click', ()=>{
      document.querySelectorAll('#colorPresets .cpreset').forEach(x=>x.classList.remove('is-active'));
      c.classList.add('is-active');
      state.fg = c.dataset.fg;
      renderPreview();
    });
  });
  document.querySelectorAll('#styleGrid .style-opt').forEach(s=>{
    s.addEventListener('click', ()=>{
      document.querySelectorAll('#styleGrid .style-opt').forEach(x=>x.classList.remove('is-active'));
      s.classList.add('is-active');
      state.style = s.dataset.style;
      renderPreview();
    });
  });
  const frame = document.getElementById('frameInput');
  frame.addEventListener('input', ()=>{ state.frame = frame.value; renderPreview(); });
  const logoToggle = document.getElementById('logoToggle');
  const logoSwitch = document.getElementById('logoSwitch');
  logoToggle.addEventListener('click', ()=>{
    state.logo = !state.logo;
    logoSwitch.classList.toggle('is-on', state.logo);
    renderPreview();
  });
}

// ---------- mode toggle wiring ----------
function initModeToggle(){
  document.querySelectorAll('#modeToggle .mode-toggle__opt').forEach(o=>{
    o.addEventListener('click', ()=>{
      const m = o.dataset.mode;
      if(m==='dynamic'){
        const tdef = TYPES.find(x=>x.id===state.type);
        if(!tdef.dynamic){
          // pick first dynamic-capable type
          const first = TYPES.find(x=>x.dynamic);
          state.type = first.id; state.seed = seedForType(first.id);
          renderTypes(); renderContent();
        }
      }
      setMode(m);
    });
  });
  document.getElementById('upsellBtn').addEventListener('click', ()=>{
    if(state.mode==='static') setMode('dynamic');
  });
}

// ---------- boot ----------
document.addEventListener('DOMContentLoaded', ()=>{
  renderTypes();
  renderContent();
  initDesign();
  initModeToggle();
  renderPreview();
  if(window.lucide) window.lucide.createIcons();
});

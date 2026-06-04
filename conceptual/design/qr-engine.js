/* ============================================================
   QR Genie — shared placeholder QR engine
   A believable visual QR matrix generator (not a real encoder).
   ============================================================ */

function mulberry32(a){return function(){a|=0;a=a+0x6D2B79F5|0;let t=Math.imul(a^a>>>15,1|a);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296;};}

function buildMatrix(seed, N){
  const rng = mulberry32(seed);
  const m = Array.from({length:N},()=>Array(N).fill(false));
  const res = Array.from({length:N},()=>Array(N).fill(false));
  function finder(r,c){
    for(let i=-1;i<=7;i++)for(let j=-1;j<=7;j++){const rr=r+i,cc=c+j;if(rr<0||cc<0||rr>=N||cc>=N)continue;res[rr][cc]=true;}
    for(let i=0;i<7;i++)for(let j=0;j<7;j++){const on=(i===0||i===6||j===0||j===6)||(i>=2&&i<=4&&j>=2&&j<=4);if(on){m[r+i][c+j]=true;}}
  }
  finder(0,0); finder(0,N-7); finder(N-7,0);
  const a=N-9;
  for(let i=0;i<5;i++)for(let j=0;j<5;j++){const on=(i===0||i===4||j===0||j===4)||(i===2&&j===2);m[a+i][a+j]=on;res[a+i][a+j]=true;}
  for(let i=8;i<N-8;i++){ if(!res[6][i]){m[6][i]=i%2===0;res[6][i]=true;} if(!res[i][6]){m[i][6]=i%2===0;res[i][6]=true;} }
  for(let r=0;r<N;r++)for(let c=0;c<N;c++){ if(!res[r][c]) m[r][c]=rng()<0.48; }
  return m;
}

function qrSVG(opts){
  opts = opts||{};
  const N = opts.N||25;
  const seed = opts.seed||7;
  const style = opts.style||'square';
  const fg = opts.fg||'#030A17';
  const useGrad = fg==='gradient';
  const gid = 'qg'+Math.floor(Math.random()*1e6);
  const m = buildMatrix(seed, N);
  const fill = useGrad ? 'url(#'+gid+')' : fg;
  let cells = '';
  for(let r=0;r<N;r++)for(let c=0;c<N;c++){
    if(!m[r][c]) continue;
    if(style==='dots'){
      cells += '<circle cx="'+(c+0.5)+'" cy="'+(r+0.5)+'" r="0.42" fill="'+fill+'"/>';
    } else {
      const rx = style==='rounded' ? 0.28 : 0;
      cells += '<rect x="'+(c+0.06)+'" y="'+(r+0.06)+'" width="0.88" height="0.88" rx="'+rx+'" fill="'+fill+'"/>';
    }
  }
  const grad = useGrad ? '<defs><linearGradient id="'+gid+'" x1="0" y1="0" x2="'+N+'" y2="'+N+'" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#01B5B1"/><stop offset="1" stop-color="#0066F8"/></linearGradient></defs>' : '';
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 '+N+' '+N+'" shape-rendering="'+(style==='square'?'crispEdges':'geometricPrecision')+'">'+grad+cells+'</svg>';
}

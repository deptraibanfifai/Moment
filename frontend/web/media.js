// Local browser adapter. No network requests, storage or microphone.
(() => {
  let stream, view, generation = 0, onDrop;
  const stop = () => {
    generation++;
    stream?.getTracks().forEach(track => track.stop());
    if (view) view.srcObject = null;
    view = stream = null;
  };
  const attach = element => {
    view = element;
    element.muted = true;
    element.autoplay = true;
    element.playsInline = true;
    element.style.cssText = 'width:100%;height:100%;object-fit:cover;pointer-events:none';
    element.srcObject = stream || null;
  };
  async function start(front) {
    stop();
    const ticket = generation;
    if (!window.isSecureContext) return 'secure';
    if (!navigator.mediaDevices?.getUserMedia) return 'unsupported';
    try {
      const next = await navigator.mediaDevices.getUserMedia({
        audio:false, video:{ facingMode:{ideal: front ? 'user' : 'environment'},
          width:{ideal:1600}, height:{ideal:1600} }
      });
      if (ticket !== generation || document.hidden) {
        next.getTracks().forEach(t => t.stop());
        return 'cancel';
      }
      stream = next;
      const track = stream.getVideoTracks()[0];
      // Device enumeration is optional after capture permission is granted.
      const devices = await navigator.mediaDevices.enumerateDevices?.().catch(() => []) || [];
      const modes = ['ready'];
      if (devices.filter(d=>d.kind==='videoinput').length>1) modes.push('switch');
      if (track.getCapabilities?.().torch) modes.push('torch');
      return ticket === generation ? modes.join(' ') : 'cancel';
    } catch (e) {
      if(ticket === generation) stop();
      return ({NotAllowedError:'denied',SecurityError:'denied',NotFoundError:'none',
        OverconstrainedError:'none',NotReadableError:'busy',AbortError:'busy'})[e.name] || 'unsupported';
    }
  }
  async function torch(on) {
    try { await stream.getVideoTracks()[0].applyConstraints({advanced:[{torch:on}]}); return true; }
    catch (_) { return false; }
  }
  async function encode(source,w,h,limit) {
    if (!w || !h || w*h>20000000) throw Error('size');
    const scale = Math.min(1,limit/Math.max(w,h));
    const canvas = document.createElement('canvas');
    canvas.width = Math.max(1,Math.round(w*scale));
    canvas.height = Math.max(1,Math.round(h*scale));
    const context = canvas.getContext('2d');
    context.fillStyle = '#181820';
    context.fillRect(0,0,canvas.width,canvas.height);
    context.drawImage(source,0,0,canvas.width,canvas.height);
    const blob = await new Promise(resolve=>canvas.toBlob(resolve,'image/jpeg',.94));
    canvas.width = canvas.height = 0;
    return new Uint8Array(await blob.arrayBuffer());
  }
  async function decode(file,avatar) {
    if(!file || file.size>10*1024*1024 || !/^image\/(jpeg|png|webp)$/.test(file.type)) throw Error('type');
    const data = new Uint8Array(await file.arrayBuffer());
    const sig = new DataView(data.buffer);
    const png = sig.getUint32(0)===0x89504e47;
    const webp = sig.getUint32(0)===0x52494646 && sig.getUint32(8)===0x57454250;
    if (!png && !webp && sig.getUint16(0)!==0xffd8) throw Error('type');
    if (png || webp) {
      for(let i=png?8:12;i+8<=data.length;){
        const kind = sig.getUint32(i+(png?4:0));
        if(kind===0x6163544c || kind===0x414e494d) throw Error('animated');
        const size = sig.getUint32(i+(png?0:4),webp);
        i += (png?12:8)+size+(webp?size%2:0);
      }
    }
    const image = new Image();
    const url = URL.createObjectURL(file);
    try {
      image.src=url;
      await image.decode();
      return await encode(image,image.naturalWidth,image.naturalHeight,avatar?480:2400);
    } finally { URL.revokeObjectURL(url); }
  }
  function pick(avatar) {
    return new Promise((resolve,reject)=>{
      const input=document.createElement('input');
      input.type='file'; input.accept='image/jpeg,image/png,image/webp';
      input.onchange=()=>decode(input.files[0],avatar).then(resolve,reject);
      input.oncancel=()=>resolve(null);
      input.click();
    });
  }
  window.addEventListener('pagehide',stop);
  window.addEventListener('popstate',stop);
  document.addEventListener('visibilitychange',()=>{if(document.hidden)stop();});
  window.addEventListener('dragover',e=>{if(onDrop)e.preventDefault()});
  window.addEventListener('drop',async e=>{
    if(!onDrop)return;
    e.preventDefault();
    const listener=onDrop;
    try{listener(await decode(e.dataTransfer.files[0],false),null);}
    catch(_){listener(null,'invalid');}
  });
  window.momentMedia = {start,stop,attach,torch,pick,
    snapshot:()=>encode(view,view.videoWidth,view.videoHeight,1600),
    drop: fn=>{onDrop=fn;},
    online: fn=>{window.ononline=()=>fn(true);window.onoffline=()=>fn(false);queueMicrotask(()=>fn(navigator.onLine));}
  };
})();

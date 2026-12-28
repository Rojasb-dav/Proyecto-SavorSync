// Camera frames never leave this browser. Manual entry works independently.
window.savorCanScan = !!(navigator.mediaDevices?.getUserMedia && window.BarcodeDetector);
window.scanSavorTicket = async function () {
  if (!window.savorCanScan || document.querySelector('#savor-reader')) return null;
  const dialog = document.createElement('dialog');
  dialog.id = 'savor-reader';
  const video = document.createElement('video');
  video.width = Math.min(360, innerWidth - 90);
  video.playsInline = true;
  video.muted = true;
  const cancel = document.createElement('button');
  cancel.textContent = 'Cancelar lectura';
  cancel.onclick = () => dialog.close();
  dialog.append(video, document.createElement('br'), cancel);
  document.body.append(dialog);
  dialog.showModal();
  let stream;
  const timeout = setTimeout(() => dialog.close(), 25000);
  try {
    const scanner = new BarcodeDetector({formats:['qr_code']});
    const closed = new Promise(resolve=>dialog.onclose=()=>resolve(null));
    stream = await Promise.race([closed, navigator.mediaDevices.getUserMedia({
      video:{facingMode:{ideal:'environment'}}, audio:false
    }).then(s=>{if(!dialog.open)s.getTracks().forEach(t=>t.stop());return s;})]);
    if (!stream || !dialog.open) return null;
    video.srcObject=stream;
    await video.play();
    while(dialog.open) {
      const found=await scanner.detect(video);
      const entry=found.find(r=>/^[A-F0-9]{20}$/.test(r.rawValue));
      if(entry && dialog.open)return entry.rawValue;
      await new Promise(r=>setTimeout(r,180));
    }
  } catch (_) { return null; }
  finally {
    clearTimeout(timeout);
    stream?.getTracks().forEach(t=>t.stop());
    dialog.remove();
  }
  return null;
};

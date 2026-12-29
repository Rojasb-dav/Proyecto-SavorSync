// Camera frames never leave this browser. Manual entry works independently.
// Devuelve el código leído, un mensaje que explica por qué no hubo lectura, o null si se canceló.
window.savorTicketCode = /^[A-F0-9]{20}$/;

// Lector nativo cuando existe; si no, jsQR (web/jsqr.js), como en Chrome de Windows.
async function savorQrReader() {
  if (window.BarcodeDetector) {
    try {
      if ((await BarcodeDetector.getSupportedFormats()).includes('qr_code')) {
        const native = new BarcodeDetector({formats: ['qr_code']});
        return async video => (await native.detect(video)).map(r => r.rawValue);
      }
    } catch (_) { /* Se usa jsQR. */ }
  }
  if (!window.jsQR) return null;
  const canvas = document.createElement('canvas');
  const pixels = canvas.getContext('2d', {willReadFrequently: true});
  return async video => {
    if (!video.videoWidth) return [];
    const scale = Math.min(1, 800 / video.videoWidth);
    canvas.width = Math.round(video.videoWidth * scale);
    canvas.height = Math.round(video.videoHeight * scale);
    pixels.drawImage(video, 0, 0, canvas.width, canvas.height);
    const frame = pixels.getImageData(0, 0, canvas.width, canvas.height);
    const found = jsQR(frame.data, frame.width, frame.height);
    return found ? [found.data] : [];
  };
}

function savorCameraIssue(error) {
  switch (error?.name) {
    case 'NotAllowedError':
    case 'SecurityError':
      return 'El navegador no tiene permiso para usar la cámara. Actívalo junto a la dirección de la página o escribe el código.';
    case 'NotFoundError':
    case 'OverconstrainedError':
      return 'No se encontró una cámara en este equipo. Escribe el código.';
    case 'NotReadableError':
    case 'AbortError':
      return 'Otra aplicación está usando la cámara. Ciérrala e inténtalo de nuevo, o escribe el código.';
    default:
      return 'No se pudo usar la cámara. Escribe el código.';
  }
}

window.scanSavorTicket = async function () {
  if (document.querySelector('#savor-reader')) return null;
  if (!navigator.mediaDevices?.getUserMedia) {
    return 'Este navegador no permite usar la cámara. Escribe el código.';
  }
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
  let stream, expired = false;
  const timeout = setTimeout(() => { expired = true; dialog.close(); }, 25000);
  const ended = () => expired ? 'No se leyó ningún código. Acércalo a la cámara con buena luz o escríbelo.' : null;
  try {
    const closed = new Promise(resolve => dialog.onclose = () => resolve(null));
    stream = await Promise.race([closed, navigator.mediaDevices.getUserMedia({
      video: {facingMode: {ideal: 'environment'}}, audio: false
    }).then(s => { if (!dialog.open) s.getTracks().forEach(t => t.stop()); return s; })]);
    if (!stream || !dialog.open) return ended();
    video.srcObject = stream;
    await video.play();
    const read = await savorQrReader();
    if (!read) return 'No se pudo cargar el lector. Escribe el código.';
    while (dialog.open) {
      const entry = (await read(video)).find(text => window.savorTicketCode.test(text));
      if (entry && dialog.open) return entry;
      await new Promise(r => setTimeout(r, 180));
    }
  } catch (error) { return dialog.open ? savorCameraIssue(error) : ended(); }
  finally {
    clearTimeout(timeout);
    stream?.getTracks().forEach(t => t.stop());
    dialog.remove();
  }
  return ended();
};

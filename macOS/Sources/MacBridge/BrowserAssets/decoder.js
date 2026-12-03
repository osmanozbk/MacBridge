"use strict";
let socket, decoder, context, canvas, pending, expected=0n, configured=false, ended=false, received=0, shown=0;
function end(message) {
  if(ended) return; ended=true;
  socket?.close(); if(decoder && decoder.state!=="closed") decoder.close();
  postMessage({type:"end", message:`${message} · Gelen ${received} / Gösterilen ${shown}`});
}
function codec(bytes) {
  for(let i=0;i+7<bytes.length;i++) if(bytes[i]===0 && bytes[i+1]===0 && bytes[i+2]===0 && bytes[i+3]===1 && (bytes[i+4]&31)===7) return "avc1."+[bytes[i+5],bytes[i+6],bytes[i+7]].map(x=>x.toString(16).padStart(2,"0")).join("");
  throw Error("İlk karede H.264 yapılandırması eksik.");
}
onmessage = async ({data}) => {
  if(data.stop) {end("Bağlantı durduruldu");return;}
  try {
    canvas=data.canvas;context=canvas.getContext("2d",{alpha:false});
    if(!context) throw Error("Görüntü yüzeyi açılamadı.");
    decoder=new VideoDecoder({error:e=>end(e.message),output:frame=>{
      try {
        if(!pending) throw Error("Beklenmeyen decoder çıktısı.");
        if(canvas.width!==frame.displayWidth) canvas.width=frame.displayWidth;
        if(canvas.height!==frame.displayHeight) canvas.height=frame.displayHeight;
        context.drawImage(frame,0,0);shown++;
        const ack=new Uint8Array(12);ack.set([77,66,65,49]);new DataView(ack.buffer).setBigUint64(4,pending.sequence);
        pending=null;socket.send(ack);
        if(shown===1) postMessage({type:"frame"});
      } catch(e) {end(e.message);} finally {frame.close();}
    }});
    socket=new WebSocket(data.url,["macbridge-v1","auth."+data.token]);socket.binaryType="arraybuffer";
    socket.onopen=()=>socket.send(new TextEncoder().encode("MBV1"));
    socket.onerror=()=>end("Güvenli bağlantı kurulamadı");
    socket.onclose=()=>end("Video tamamlandı");
    socket.onmessage=async event=>{
      try {
        const bytes=new Uint8Array(event.data),view=new DataView(event.data);
        if(bytes.length<37 || bytes.length>2097184 || view.getUint32(0)!==0x4d424631 || view.getUint32(4)!==bytes.length-32 || pending || view.getBigUint64(8)!==expected || bytes[24]>1 || bytes.slice(25,32).some(x=>x!==0)) throw Error("Geçersiz video paketi/sırası.");
        const sequence=view.getBigUint64(8),timestamp=Number(view.getBigUint64(16));
        if(!Number.isSafeInteger(timestamp)) throw Error("Geçersiz kare zamanı.");
        const payload=bytes.subarray(32);
        if(!configured) {
          if(bytes[24]!==1) throw Error("Anahtar kare gerekli.");
          const config={codec:codec(payload),optimizeForLatency:true,hardwareAcceleration:"prefer-hardware"};
          if(!(await VideoDecoder.isConfigSupported(config)).supported) throw Error("Bu cihaz H.264 profilini desteklemiyor.");
          decoder.configure(config);configured=true;
        }
        if(ended) return;
        pending={sequence};expected++;received++;
        decoder.decode(new EncodedVideoChunk({type:bytes[24]===1?"key":"delta",timestamp,data:payload}));
      } catch(e) {end(e.message);}
    };
  } catch(e) {end(e.message);}
};

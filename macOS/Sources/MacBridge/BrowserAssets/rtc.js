"use strict";
export async function connectRTC(config, token, status) {
  if(!window.RTCPeerConnection || !HTMLVideoElement.prototype.requestVideoFrameCallback) throw Error("Güncel Chrome/Edge ve WebRTC görüntü desteği gerekli.");
  const video=document.createElement("video");
  video.autoplay=true;video.muted=true;video.playsInline=true;
  video.style.cssText="display:block;width:100vw;height:100vh;object-fit:contain;background:#000";
  document.body.append(video);
  const pc=new RTCPeerConnection({iceServers:[],bundlePolicy:"max-bundle"});
  const socket=new WebSocket(config.socketURL,["macbridge-v1","auth."+token]);
  socket.binaryType="arraybuffer";
  let control, ended=false, shown=0, lastTimestamp, callback;
  const stop=(message="Bağlantı durduruldu")=>{
    if(ended)return;ended=true;
    if(callback)video.cancelVideoFrameCallback(callback);
    socket.close();pc.close();video.srcObject=null;video.remove();
    document.body.classList.remove("connected");status.textContent=message+(config.diagnostics ? " · Gösterilen "+shown : "");
    window.removeEventListener("pagehide",pagehide);document.removeEventListener("visibilitychange",visibility);
  };
  const pagehide=()=>stop(),visibility=()=>{if(document.hidden)stop("Sekme arka plana geçti; paylaşım durduruldu");};
  window.addEventListener("pagehide",pagehide);document.addEventListener("visibilitychange",visibility);
  document.querySelector("#stop").onclick=()=>stop();
  pc.onconnectionstatechange=()=>{if(["failed","closed","disconnected"].includes(pc.connectionState))stop("Görüntü bağlantısı kapandı");};
  pc.ondatachannel=event=>{
    control=event.channel;
    if(control.label!=="display-credit"){stop("Beklenmeyen kontrol kanalı");return;}
    control.onclose=()=>stop("Kontrol bağlantısı kapandı");
  };
  const onFrame=(_,meta)=>{
    if(ended)return;
    if(typeof meta.rtpTimestamp!=="number"){stop("Tarayıcı RTP kare onayını desteklemiyor");return;}
    if(meta.rtpTimestamp!==lastTimestamp && control?.readyState==="open") {
      lastTimestamp=meta.rtpTimestamp;shown++;
      const bytes=new ArrayBuffer(4);new DataView(bytes).setUint32(0,meta.rtpTimestamp);control.send(bytes);
      if(shown===1){video.style.display="block";document.body.classList.add("connected");document.querySelector("#screen").style.display="none";}
    }
    callback=video.requestVideoFrameCallback(onFrame);
  };
  pc.ontrack=event=>{
    if(event.track.kind!=="video"){stop("Beklenmeyen medya türü");return;}
    video.srcObject=new MediaStream([event.track]);
    document.body.classList.add("connected");document.querySelector("#screen").style.display="none";
    callback=video.requestVideoFrameCallback(onFrame);
    video.play().catch(error=>stop(error.message));
  };
  socket.onopen=()=>{socket.send(new TextEncoder().encode("MBV1"));status.textContent="Mac’te bağlantıyı onayla…";};
  socket.onerror=()=>stop("Yerel bağlantı kurulamadı");socket.onclose=()=>stop("Video tamamlandı");
  socket.onmessage=async event=>{
    try {
      if(typeof event.data!=="string" || event.data.length>65536)throw Error("Geçersiz bağlantı yanıtı");
      const offer=JSON.parse(event.data);
      if(offer.type!=="offer" || typeof offer.sdp!=="string" || pc.remoteDescription)throw Error("Beklenmeyen WebRTC teklifi");
      await pc.setRemoteDescription(offer);
      for(const receiver of pc.getReceivers()) if("jitterBufferTarget" in receiver) receiver.jitterBufferTarget=0;
      await pc.setLocalDescription(await pc.createAnswer());
      if(pc.iceGatheringState!=="complete") await new Promise((resolve,reject)=>{
        const timeout=setTimeout(()=>{pc.removeEventListener("icegatheringstatechange",check);reject(Error("Yerel ağ bağlantı hazırlığı tamamlanamadı"));},10000);
        const check=()=>{if(pc.iceGatheringState==="complete"){clearTimeout(timeout);pc.removeEventListener("icegatheringstatechange",check);resolve();}};
        pc.addEventListener("icegatheringstatechange",check);check();
      });
      if(ended)return;
      socket.send(JSON.stringify({type:"answer",sdp:pc.localDescription.sdp}));status.textContent="İkinci ekran hazırlanıyor…";
    }catch(error){stop(error.message);}
  };
  return stop;
}

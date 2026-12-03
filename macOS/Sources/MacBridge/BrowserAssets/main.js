"use strict";
const status = document.querySelector("#status");
const button = document.querySelector("#connect");
const token = location.hash.slice(1);
history.replaceState(null, "", location.pathname);
let worker;
button.onclick = async () => {
  button.disabled = true;
  try {
    if (!/^(?:[a-f0-9]{64}|[0-9]{6})$/.test(token)) throw Error("MacBridge’in verdiği oturum bağlantısını aç.");
    const config = await (await fetch("/config.json", {cache:"no-store"})).json();
    if(config.rtc) {
      const {connectRTC}=await import("./rtc.js");
      await connectRTC(config, token, status);return;
    }
    if (!isSecureContext || !window.VideoDecoder || !HTMLCanvasElement.prototype.transferControlToOffscreen) throw Error("Bu tarayıcıda güvenli WebCodecs/OffscreenCanvas desteği gerekli. Güncel Chrome/Edge kullan.");
    const canvas = document.querySelector("#screen").transferControlToOffscreen();
    worker = new Worker("/decoder.js");
    worker.onmessage = ({data}) => {
      if (data.type === "frame") document.body.classList.add("connected");
      if (data.type === "end") {document.body.classList.remove("connected"); status.textContent = data.message; worker.terminate();}
    };
    worker.onerror = () => {document.body.classList.remove("connected");status.textContent="Tarayıcı decoder’ı durdu.";worker.terminate();};
    worker.postMessage({canvas, token, url:config.socketURL}, [canvas]);
    status.textContent = "Mac bekleniyor…";
  } catch (error) {status.textContent=error.message;}
};
document.querySelector("#stop").onclick = () => worker?.postMessage({stop:true});
window.addEventListener("pagehide", () => {worker?.terminate();});
document.addEventListener("visibilitychange", () => {if(document.hidden) worker?.postMessage({stop:true});});
document.addEventListener("keydown", event => {if(event.key === "F11") return; if(event.key === "Escape") worker?.postMessage({stop:true});});

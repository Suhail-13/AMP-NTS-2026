const { contextBridge, ipcRenderer } = require("electron");

let desktopInfo = { platform: "Windows", computerName: "" };
try {
  const res = ipcRenderer.sendSync("amp-desktop-info-sync");
  if (res && typeof res === "object") desktopInfo = res;
} catch (e) {}

contextBridge.exposeInMainWorld("ampDesktop", desktopInfo);

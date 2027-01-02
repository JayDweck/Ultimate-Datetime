// Let people install the page as an app, which also works without the internet.  Only the web page has this.
import { libraryVersion } from "./ultimate-datetime/index.js";

const place = document.querySelector("nav .foot:last-child"), installed = matchMedia("(display-mode: standalone)").matches || navigator.standalone;

// The version of the library that the page is using, so that people can see whether an installed app is up to date
place.append(`, version ${libraryVersion}`);

// Chrome, Edge and Android's browsers say when they can install it
addEventListener("beforeinstallprompt", event => {
  event.preventDefault();
  document.getElementById("install")?.remove();
  const button = Object.assign(document.createElement("button"), { id: "install", textContent: "Install as an app" });
  button.addEventListener("click", () => {
    button.remove();
    event.prompt();
  });
  place.before(button);
});
addEventListener("appinstalled", () => document.getElementById("install")?.remove());

// An iPhone or iPad does not, and an iPad says that it is a Mac
if (!installed && (/iPhone|iPad/.test(navigator.userAgent) || navigator.platform === "MacIntel" && navigator.maxTouchPoints > 1)) {
  place.before(Object.assign(document.createElement("p"), { className: "foot", textContent: "To install this as an app, select Share, then Add to Home Screen." }));
}

// Some browsers refuse this in a private window.  The page works without it.
navigator.serviceWorker?.register("sw.js").catch(() => {});

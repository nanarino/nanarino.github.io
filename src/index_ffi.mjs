function resolve(path) {
  return new URL(path, document.baseURI)
}

function fetchText(url) {
  return fetch(url, { cache: "no-store" }).then(response => response.text())
}

export function fetchMarkdown(path, callback) {
  void fetchText(resolve(path)).then(callback)
}

function loadStylesheet(href, parent, fresh) {
  return new Promise(done => {
    const url = resolve(href)
    if (fresh) url.searchParams.set("_", String(Date.now()))

    const existing = [...document.querySelectorAll("link[data-stylesheet]")].find(
      element => element.dataset.stylesheet === href,
    )
    if (existing) existing.remove()

    const link = document.createElement("link")
    link.rel = "stylesheet"
    link.dataset.stylesheet = href
    link.href = url.href
    link.addEventListener("load", () => done(), { once: true })
    link.addEventListener("error", () => done(), { once: true })
    parent.append(link)
  })
}

function fontFamily() {
  return getComputedStyle(document.documentElement)
    .getPropertyValue("--font-family-base")
    .trim()
    .replace(/^["']+|["']+$/g, "")
}

async function waitForFont() {
  const family = fontFamily()
  if (!family || !document.fonts || !document.fonts.load) return

  const spec = `1em "${family}"`
  for (let attempt = 0; attempt < 20; attempt++) {
    try {
      const faces = await document.fonts.load(spec, family)
      if (faces.length > 0) return
    } catch {
      return
    }
    await new Promise(resolveDelay => setTimeout(resolveDelay, 50))
  }
}

export function injectStylesheets(stylusHref, indexHref) {
  const sheets = []
  if (stylusHref) sheets.push(loadStylesheet(stylusHref, document.head, false))
  // After #app, so index.css wins ties against the primary <style> inside it.
  if (indexHref) sheets.push(loadStylesheet(indexHref, document.body, true))

  void Promise.all(sheets)
    .then(() => waitForFont())
    .finally(() => {
      if (!customElements.get("await-assets")) {
        customElements.define("await-assets", class extends HTMLElement {})
      }
    })
}

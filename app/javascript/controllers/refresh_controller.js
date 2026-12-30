import { Controller } from "@hotwired/stimulus"

// Fetches the other person's changes when you come back to the app,
// unless you're in the middle of something.
export default class extends Controller {
  run() {
    if (document.visibilityState !== "visible" || this.busy) return
    Turbo.visit(location.href, { action: "replace" })
  }

  get busy() {
    if (document.querySelector("dialog[open], [data-busy]")) return true
    return [...document.querySelectorAll("textarea, input:not([type=hidden])")].some(f => f.value !== f.defaultValue)
  }
}

import { Controller } from "@hotwired/stimulus"

// Shows an image larger. Without this, or with a modifier key, it opens in a new tab.
export default class extends Controller {
  static targets = ["box", "image", "link"]

  open(event) {
    if (event.metaKey || event.ctrlKey || event.shiftKey) return
    event.preventDefault()
    const { href, dataset } = event.currentTarget
    this.imageTarget.src = href
    this.imageTarget.alt = dataset.name
    this.linkTarget.href = href
    this.boxTarget.showModal()
  }

  outside({ target }) { if (target === this.boxTarget) this.close() }
  close() { this.boxTarget.close() }
  clear() { this.imageTarget.removeAttribute("src") }
}

import { Controller } from "@hotwired/stimulus"

// Submits a form when a field changes, or shortly after typing stops.
export default class extends Controller {
  submit() { this.element.requestSubmit() }

  later() {
    clearTimeout(this.timer)
    this.timer = setTimeout(() => this.submit(), 250)
  }

  // Keeps a search box from being overwritten while someone is typing in it.
  hold({ target }) { target.setAttribute("data-turbo-permanent", "") }
  release({ target }) { target.removeAttribute("data-turbo-permanent") }

  disconnect() { clearTimeout(this.timer) }
}

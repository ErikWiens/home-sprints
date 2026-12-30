import { Controller } from "@hotwired/stimulus"

// Closes the board menu when you click elsewhere or press Escape.
export default class extends Controller {
  outside({ target }) { if (!this.element.contains(target)) this.element.open = false }
  close() { this.element.open = false; this.element.querySelector("summary").focus() }
}

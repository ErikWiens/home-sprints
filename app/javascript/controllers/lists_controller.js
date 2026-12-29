import { Controller } from "@hotwired/stimulus"
import Sortable from "sortablejs"

// Drag and drop between lists or columns, plus moving down the list while pointing.
export default class extends Controller {
  static targets = ["list", "points"]

  connect() {
    this.advance = this.advance.bind(this)
    document.addEventListener("turbo:render", this.advance)
  }

  disconnect() { document.removeEventListener("turbo:render", this.advance) }

  listTargetConnected(list) {
    list.sortable = Sortable.create(list, {
      group: "stories", draggable: "[data-story]", filter: "select, button, input", preventOnFilter: false,
      delay: 180, delayOnTouchOnly: true, animation: 120, onEnd: event => this.drop(event)
    })
  }

  listTargetDisconnected(list) { list.sortable?.destroy() }

  async drop({ item, to, from, oldIndex, newIndex }) {
    if (to === from && oldIndex === newIndex) return
    const previous = item.previousElementSibling?.dataset.story, next = item.nextElementSibling?.dataset.story
    const body = new FormData()
    body.set("to", previous ? `after:${previous}` : next ? `before:${next}` : to.dataset.list)
    if (to.dataset.status) body.set("status", to.dataset.status)
    const token = document.querySelector("meta[name=csrf-token]")?.content
    try {
      await fetch(`/stories/${item.dataset.story}/move`, {
        method: "PATCH", body, redirect: "manual", headers: token ? { "X-CSRF-Token": token } : {}
      })
    } finally {
      // Reload in place, so the page always shows what was really saved.
      Turbo.visit(location.href, { action: "replace" })
    }
  }

  remember({ target }) { this.index = this.pointsTargets.indexOf(target); this.id = target.id }

  // With the Unpointed filter on, a story leaves the list once it has points.
  // Focus then goes to the story that took its place.
  advance() {
    if (this.index == null || this.index < 0) return
    if (!document.getElementById(this.id)) {
      this.pointsTargets[Math.min(this.index, this.pointsTargets.length - 1)]?.focus({ preventScroll: true })
    }
    this.index = null
  }
}

import { Controller } from "@hotwired/stimulus"
import { shrink } from "shrink"

const MAX_SIZE = 25 * 1024 * 1024
const MAX_COUNT = 10
const TYPES = /^(image\/(jpeg|png|gif|webp)|application\/pdf)$/

// Collects chosen or dropped files, shrinks photos, and adds the files to the
// form when it's sent. With `now`, the form is sent as soon as they're ready.
export default class extends Controller {
  static targets = ["input", "list", "text", "submit"]
  static values = { now: Boolean }

  connect() {
    this.files = []
    this.problems = []
    this.working = false
  }

  // A phone hides the page while the camera is open. Being busy stops the page
  // from refreshing itself, and losing the photo, on the way back.
  hold() { this.element.dataset.busy = "" }
  release() { if (!this.files.length && !this.working) delete this.element.dataset.busy }

  choose() {
    const chosen = [...this.inputTarget.files]
    this.inputTarget.value = ""
    this.take(chosen)
  }

  over(event) {
    if (!event.dataTransfer?.types.includes("Files")) return
    event.preventDefault()
    this.element.classList.add("over")
  }

  leave(event) { if (!this.element.contains(event.relatedTarget)) this.element.classList.remove("over") }

  drop(event) {
    if (!event.dataTransfer?.files.length) return
    event.preventDefault()
    this.element.classList.remove("over")
    this.take([...event.dataTransfer.files])
  }

  async take(chosen) {
    if (this.working) return
    this.working = true
    this.problems = []
    this.hold()
    this.render()
    for (const file of chosen) {
      if (this.files.length >= MAX_COUNT) {
        this.problems.push(`Only ${MAX_COUNT} files can be added at a time.`)
        break
      }
      try {
        const ready = await shrink(file)
        if (!TYPES.test(ready.type)) this.problems.push(`${file.name} isn't an image or PDF.`)
        else if (ready.size > MAX_SIZE) this.problems.push(`${file.name} is over 25 MB.`)
        else this.files.push(ready)
      } catch {
        this.problems.push(`This browser can't read ${file.name}. Try a JPG or PNG copy.`)
      }
    }
    this.working = false
    this.render()
    this.release()
    if (this.nowValue && this.files.length) this.element.requestSubmit()
  }

  attach({ formData }) { this.files.forEach(file => formData.append("files[]", file, file.name)) }

  sent({ detail }) {
    if (detail.success) this.files = []
    else this.problems = ["That didn't upload. Check your connection and try again."]
    this.render()
    this.release()
  }

  drop_one({ params }) {
    this.files.splice(params.index, 1)
    this.render()
    this.release()
  }

  render() {
    this.listTarget.replaceChildren()
    if (this.working) this.line("Preparing files…")
    this.files.forEach((file, index) => {
      const button = document.createElement("button")
      button.type = "button"
      button.className = "quiet"
      button.textContent = "Remove"
      button.setAttribute("aria-label", `Remove ${file.name}`)
      button.dataset.action = "upload#drop_one"
      button.dataset.uploadIndexParam = index
      this.line(file.name).append(button)
    })
    this.problems.forEach(problem => { this.line(problem).className = "problem" })
    if (this.nowValue && this.files.length && this.problems.length) {
      const again = document.createElement("button")
      again.textContent = "Upload"
      this.listTarget.append(again)
    }
    if (this.hasTextTarget) this.textTarget.required = !this.files.length
    if (this.hasSubmitTarget) this.submitTarget.disabled = this.working
  }

  line(text) {
    const row = document.createElement("div")
    const label = document.createElement("span")
    label.textContent = text
    row.append(label)
    this.listTarget.append(row)
    return row
  }
}

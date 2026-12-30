import "@hotwired/turbo-rails"
import "controllers"

// A refresh can land just after a dialog opens. Updating the dialog would hide it
// but leave the page locked behind it, so leave it alone until it's closed.
document.addEventListener("turbo:before-morph-element", event => {
  if (event.target.matches("dialog[open]")) event.preventDefault()
})

// Files are waiting to be sent, and the server doesn't know about them.
document.addEventListener("turbo:before-morph-attribute", event => {
  if (event.detail.attributeName === "data-busy") event.preventDefault()
})

// A dialog closes once its own form has been sent.
document.addEventListener("turbo:submit-end", ({ target, detail }) => {
  if (detail.success) target.closest("dialog[open]")?.close()
})
